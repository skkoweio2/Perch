import Foundation
import StoreKit

enum PerchEntitlementState: Equatable {
    case internalBeta
    case trial(daysRemaining: Int, expiresAt: Date)
    case trialExpired
    case pro

    var hasProAccess: Bool {
        switch self {
        case .internalBeta, .trial, .pro:
            return true
        case .trialExpired:
            return false
        }
    }

    var title: String {
        switch self {
        case .internalBeta:
            return "内测中"
        case .trial:
            return "Pro 试用中"
        case .trialExpired:
            return "Free"
        case .pro:
            return "Pro Lifetime"
        }
    }

    var subtitle: String {
        switch self {
        case .internalBeta:
            return "当前内测版已开放全部功能。"
        case let .trial(daysRemaining, expiresAt):
            let dayText = daysRemaining <= 0 ? "今天到期" : "剩余 \(daysRemaining) 天"
            return "14 天全功能试用，\(dayText) · \(Self.dateFormatter.string(from: expiresAt)) 到期"
        case .trialExpired:
            return "试用已结束，买断 Pro 可永久解锁全部功能"
        case .pro:
            return "已通过 App Store 永久解锁全部功能"
        }
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()
}

@MainActor
final class PerchCommerceManager: ObservableObject {
    static let isInternalBeta = true
    static let lifetimeProductID = "com.perch.app.pro.lifetime"

    private enum DefaultsKey {
        static let trialStartDate = "perch.commerce.trialStartDate"
        static let debugProOverride = "perch.commerce.debugProOverride"
    }

    private enum Trial {
        static let days = 14
    }

    @Published private(set) var entitlement: PerchEntitlementState
    @Published private(set) var lifetimeProduct: Product?
    @Published private(set) var isLoading = false
    @Published private(set) var statusMessage: String?

    private var updatesTask: Task<Void, Never>?
    var onChange: (() -> Void)?

    init() {
        if Self.isInternalBeta {
            self.entitlement = .internalBeta
            return
        }
        self.entitlement = Self.makeEntitlement(
            hasLifetimePurchase: Self.hasDebugProOverride,
            trialStartDate: Self.loadOrCreateTrialStartDate()
        )
        updatesTask = listenForTransactions()
        Task { await refreshProductsAndEntitlements() }
    }

    deinit {
        updatesTask?.cancel()
    }

    var hasProAccess: Bool {
        entitlement.hasProAccess
    }

    var priceText: String {
        lifetimeProduct?.displayPrice ?? "App Store 配置后显示价格"
    }

    func refreshProductsAndEntitlements() async {
        isLoading = true
        defer {
            isLoading = false
            publishChange()
        }

        do {
            let products = try await Product.products(for: [Self.lifetimeProductID])
            lifetimeProduct = products.first
            await refreshEntitlements()
        } catch {
            statusMessage = "暂时无法读取 App Store 商品：\(error.localizedDescription)"
            await refreshEntitlements()
        }
    }

    func purchaseLifetimePro() async {
        guard let product = lifetimeProduct else {
            statusMessage = "还没有读取到 Pro 买断商品。请确认 App Store Connect 已创建内购。"
            await refreshProductsAndEntitlements()
            return
        }

        isLoading = true
        defer {
            isLoading = false
            publishChange()
        }

        do {
            let result = try await product.purchase()
            switch result {
            case let .success(verification):
                let transaction = try Self.verifiedTransaction(from: verification)
                await transaction.finish()
                await refreshEntitlements()
                statusMessage = "已解锁 Pro Lifetime。"
            case .pending:
                statusMessage = "购买正在等待确认。"
            case .userCancelled:
                statusMessage = nil
            @unknown default:
                statusMessage = "购买未完成。"
            }
        } catch {
            statusMessage = "购买失败：\(error.localizedDescription)"
        }
    }

    func restorePurchases() async {
        isLoading = true
        defer {
            isLoading = false
            publishChange()
        }

        do {
            try await AppStore.sync()
            await refreshEntitlements()
            statusMessage = hasProAccess ? "已恢复 Pro 购买。" : "没有找到可恢复的 Pro 购买。"
        } catch {
            statusMessage = "恢复购买失败：\(error.localizedDescription)"
        }
    }

    #if DEBUG
    func enableDebugPro() {
        UserDefaults.standard.set(true, forKey: DefaultsKey.debugProOverride)
        entitlement = .pro
        statusMessage = "已在本地 Debug 构建中临时启用 Pro。"
        publishChange()
    }
    #endif

    private func refreshEntitlements() async {
        var hasLifetimePurchase = Self.hasDebugProOverride
        for await result in Transaction.currentEntitlements {
            guard let transaction = try? Self.verifiedTransaction(from: result) else { continue }
            if transaction.productID == Self.lifetimeProductID {
                hasLifetimePurchase = true
            }
        }
        entitlement = Self.makeEntitlement(
            hasLifetimePurchase: hasLifetimePurchase,
            trialStartDate: Self.loadOrCreateTrialStartDate()
        )
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task { [weak self] in
            for await result in Transaction.updates {
                guard let self else { return }
                guard let transaction = try? Self.verifiedTransaction(from: result) else { continue }
                await transaction.finish()
                await self.refreshEntitlements()
                self.publishChange()
            }
        }
    }

    private func publishChange() {
        onChange?()
    }

    private static var hasDebugProOverride: Bool {
        UserDefaults.standard.bool(forKey: DefaultsKey.debugProOverride)
    }

    private static func makeEntitlement(hasLifetimePurchase: Bool, trialStartDate: Date) -> PerchEntitlementState {
        if hasLifetimePurchase {
            return .pro
        }

        let expiresAt = Calendar.current.date(byAdding: .day, value: Trial.days, to: trialStartDate) ?? trialStartDate
        let remainingSeconds = expiresAt.timeIntervalSinceNow
        guard remainingSeconds > 0 else {
            return .trialExpired
        }

        let daysRemaining = max(0, Int(ceil(remainingSeconds / 86_400)))
        return .trial(daysRemaining: daysRemaining, expiresAt: expiresAt)
    }

    private static func verifiedTransaction(from result: VerificationResult<Transaction>) throws -> Transaction {
        switch result {
        case let .verified(transaction):
            return transaction
        case let .unverified(_, error):
            throw error
        }
    }

    private static func loadOrCreateTrialStartDate() -> Date {
        if let stored = UserDefaults.standard.object(forKey: DefaultsKey.trialStartDate) as? Date {
            return stored
        }
        let now = Date()
        UserDefaults.standard.set(now, forKey: DefaultsKey.trialStartDate)
        return now
    }
}
