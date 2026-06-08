import SwiftUI

struct PerchMainWindow: View {
    @ObservedObject var controller: PerchMenuBarController

    @State private var tab: PerchMainTab = .overview
    @State private var query = ""
    private var accent: Color { controller.accent.base }
    private var theme: PerchTheme { controller.background.isLight ? .light : .dark }

    var body: some View {
        ZStack {
            VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
                .ignoresSafeArea()
            LinearGradient(
                colors: controller.background.colors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            HStack(spacing: 0) {
                sidebar
                Rectangle()
                    .fill(theme.separator)
                    .frame(width: 0.5)
                content
            }
        }
        .foregroundStyle(primaryText)
        .perchTheme(controller.background.isLight ? .light : .dark)
        .perchAccent(controller.accent)
    }

    private var primaryText: Color {
        theme.text
    }

    private var secondaryText: Color {
        theme.textSecondary
    }

    private var tertiaryText: Color {
        theme.textTertiary
    }

    private var subtleFill: Color {
        controller.background.isLight ? Color(hex: 0xF8F5EF, opacity: 0.72) : Color.black.opacity(0.12)
    }

    private var sidebarSelectedFill: Color {
        theme.rowFillSelected
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                WindowBrandMark(size: 32)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("Perch")
                            .font(.system(size: 15, weight: .semibold))
                        Text("v 2.3")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(tertiaryText)
                    }
                    Text(controller.activeScene.title)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(secondaryText)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 18)
            .padding(.bottom, 10)

            ForEach(PerchMainTab.allCases) { item in
                Button {
                    tab = item
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: item.symbol)
                            .font(.system(size: 13, weight: .semibold))
                            .frame(width: 18)
                        Text(item.title)
                            .font(.system(size: 12.5, weight: tab == item ? .semibold : .medium))
                        Spacer()
                        if let count = badgeCount(for: item) {
                            Text("\(count)")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(tab == item ? accent : tertiaryText)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .foregroundStyle(tab == item ? primaryText : secondaryText)
                    .background(
                        tab == item ? sidebarSelectedFill : Color.clear,
                        in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            Spacer()

            VStack(alignment: .leading, spacing: 8) {
                statusLine(title: "隐藏区", value: controller.isCollapsed ? "收起" : "展开", color: controller.isCollapsed ? tertiaryText : accent)
                statusLine(title: "快捷键冲突", value: "\(controller.shortcutConflictCount)", color: controller.shortcutConflictCount > 0 ? Color(hex: 0xFF9F0A) : tertiaryText)
            }
            .padding(12)
            .background(sidebarSelectedFill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .padding(.horizontal, 10)

            Button {
                controller.quit()
            } label: {
                Label("退出 Perch", systemImage: "power")
                    .font(.system(size: 11.5, weight: .medium))
            }
            .buttonStyle(.plain)
            .foregroundStyle(secondaryText)
            .padding(.horizontal, 14)
            .padding(.bottom, 14)
        }
        .frame(width: 204)
        .background(subtleFill)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 16) {
            header

            switch tab {
            case .overview:
                OverviewTab(controller: controller, accent: accent)
            case .apps:
                AppsTab(controller: controller, query: $query, accent: accent)
            case .shortcuts:
                ShortcutsTab(controller: controller, accent: accent)
            case .scenes:
                ScenesTab(controller: controller, accent: accent)
            case .automation:
                AutomationTab(controller: controller, accent: accent)
            case .settings:
                SettingsTab(controller: controller, accent: accent)
            }
        }
        .padding(24)
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text(tab.title)
                    .font(.system(size: 24, weight: .bold))
                Text(tab.subtitle)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(secondaryText)
            }

            Spacer()
        }
    }

    private func badgeCount(for item: PerchMainTab) -> Int? {
        switch item {
        case .apps:
            controller.shortcutItems.count
        case .shortcuts:
            controller.shortcuts.count + 2
        default:
            nil
        }
    }

    private func statusLine(title: String, value: String, color: Color) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(theme.textTertiary)
            Spacer()
            Text(value)
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
        }
    }
}

private enum PerchMainTab: String, CaseIterable, Identifiable {
    case overview
    case apps
    case shortcuts
    case scenes
    case automation
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: "总览"
        case .apps: "应用"
        case .shortcuts: "快捷键"
        case .scenes: "情景"
        case .automation: "自动化"
        case .settings: "设置"
        }
    }

    var subtitle: String {
        switch self {
        case .overview: "当前状态、异常和高频操作"
        case .apps: "管理应用、快捷键和置顶"
        case .shortcuts: "集中查看和修改 Perch 的全部快捷键"
        case .scenes: "为不同工作状态配置菜单栏行为"
        case .automation: "按时间规则自动切换情景"
        case .settings: "外观、启动、重置和维护"
        }
    }

    var symbol: String {
        switch self {
        case .overview: "rectangle.grid.2x2"
        case .apps: "menubar.rectangle"
        case .shortcuts: "keyboard"
        case .scenes: "sparkles"
        case .automation: "clock.arrow.circlepath"
        case .settings: "gearshape"
        }
    }
}

private struct OverviewTab: View {
    @ObservedObject var controller: PerchMenuBarController
    let accent: Color

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                    StatCard(title: "当前情景", value: controller.activeScene.title, note: controller.isCollapsed ? "隐藏区已收起" : "隐藏区已展开", color: accent, systemImage: "circle.lefthalf.filled")
                    StatCard(title: "应用", value: "\(controller.shortcutItems.count)", note: "可绑定快捷键", color: Color(hex: 0x64D2FF), systemImage: "app.badge")
                    StatCard(title: "快捷键", value: "\(controller.shortcuts.count + 2)", note: "\(controller.shortcutConflictCount) 个冲突", color: controller.shortcutConflictCount > 0 ? Color(hex: 0xFF9F0A) : Color(hex: 0x30D158), systemImage: "keyboard")
                }

                SectionHeader(title: "快速操作", count: nil)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 2), spacing: 12) {
                    QuickActionCard(icon: "eye.slash", title: "隐藏菜单栏图标", subtitle: controller.effectiveToggleHiddenShortcut.stringValue) {
                        controller.isCollapsed = true
                    }
                    QuickActionCard(icon: "eye", title: "显示隐藏区", subtitle: controller.effectiveToggleHiddenShortcut.stringValue) {
                        controller.isCollapsed = false
                    }
                    QuickActionCard(icon: "circle.lefthalf.filled", title: "切到专注", subtitle: "应用专注情景") {
                        controller.selectScene(.focus)
                    }
                    QuickActionCard(icon: "keyboard", title: "管理快捷键", subtitle: "应用与全局快捷键") {
                        controller.openMainWindow()
                    }
                }

                SectionHeader(title: "置顶应用", count: controller.sortedShortcutItems.filter { controller.isPinned($0) }.count)
                let pinnedItems = controller.sortedShortcutItems.filter { controller.isPinned($0) }
                if pinnedItems.isEmpty {
                    EmptyHint(text: "还没有置顶应用")
                } else {
                    ForEach(pinnedItems.prefix(5)) { item in
                        CompactAppRow(item: item, metric: controller.shortcut(for: item)?.stringValue ?? "未设置")
                    }
                }
            }
            .padding(.bottom, 8)
        }
    }
}

private struct AppsTab: View {
    @ObservedObject var controller: PerchMenuBarController
    @Binding var query: String
    let accent: Color

    private var filteredItems: [PerchAppShortcutItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return controller.sortedShortcutItems }
        return controller.sortedShortcutItems.filter { item in
            item.title.localizedCaseInsensitiveContains(trimmed) ||
                item.bundleIdentifier.localizedCaseInsensitiveContains(trimmed) ||
                (controller.shortcut(for: item)?.stringValue.localizedCaseInsensitiveContains(trimmed) ?? false)
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            SearchBox(text: $query)

            SectionHeader(title: "应用", count: filteredItems.count)

            ScrollView {
                LazyVStack(spacing: 4) {
                    if filteredItems.isEmpty {
                        EmptyHint(text: "没有匹配的应用")
                    } else {
                        ForEach(filteredItems) { item in
                            AppManagementRow(item: item, controller: controller, accent: accent)
                        }
                    }
                }
                .padding(.bottom, 8)
            }
        }
    }
}

private struct ShortcutsTab: View {
    @ObservedObject var controller: PerchMenuBarController
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if controller.shortcutConflictCount > 0 {
                WarningBanner(text: "\(controller.shortcutConflictCount) 个快捷键冲突", detail: "Perch 会继续注册，但系统或其他 app 可能先响应。")
            }

            SectionHeader(title: "Perch 全局快捷键", count: 2)
            VStack(spacing: 6) {
                GlobalShortcutRow(
                    title: "隐藏菜单栏图标",
                    subtitle: "显示或收起 Perch 分隔线左侧图标",
                    shortcut: controller.effectiveToggleHiddenShortcut,
                    clearEnabled: controller.toggleHiddenShortcut != nil,
                    onChange: controller.setToggleHiddenShortcut,
                    onClear: { controller.setToggleHiddenShortcut(nil) }
                )
                GlobalShortcutRow(
                    title: "呼出工具栏",
                    subtitle: "打开 Perch 工具栏",
                    shortcut: controller.effectiveShowPanelShortcut,
                    clearEnabled: controller.showPanelShortcut != nil,
                    onChange: controller.setShowPanelShortcut,
                    onClear: { controller.setShowPanelShortcut(nil) }
                )
            }

            SectionHeader(title: "应用快捷键", count: controller.sortedShortcutItems.count)
            ScrollView {
                LazyVStack(spacing: 4) {
                    ForEach(controller.sortedShortcutItems) { item in
                        AppShortcutRow(item: item, controller: controller, accent: accent)
                    }
                }
                .padding(.bottom, 8)
            }
        }
    }
}

private struct ScenesTab: View {
    @ObservedObject var controller: PerchMenuBarController
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4), spacing: 12) {
                ForEach(PerchScene.allCases) { scene in
                    SceneCard(scene: scene, isActive: controller.activeScene == scene, accent: accent) {
                        controller.selectScene(scene)
                    }
                }
            }

            SectionHeader(title: "\(controller.activeScene.title) 配置", count: nil)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 2), spacing: 12) {
                ConfigCard(
                    icon: controller.isCollapsed ? "eye.slash" : "eye",
                    title: "隐藏菜单栏图标",
                    value: controller.isCollapsed ? "收起" : "展开",
                    tint: accent
                ) {
                    controller.isCollapsed.toggle()
                }
                ConfigCard(
                    icon: "pin",
                    title: "置顶应用",
                    value: "\(controller.sortedShortcutItems.filter { controller.isPinned($0) }.count)",
                    tint: Color(hex: 0x64D2FF)
                ) {}
                ConfigCard(
                    icon: "keyboard",
                    title: "快捷键",
                    value: "\(controller.shortcuts.count)",
                    tint: Color(hex: 0xFF9F0A)
                ) {}
            }

            InfoBlock(text: "当前阶段已实现情景独立的隐藏状态和置顶应用。下一阶段会把自动化规则和应用白名单也纳入情景配置。")

            SectionHeader(title: "当前情景置顶应用", count: controller.sortedShortcutItems.filter { controller.isPinned($0) }.count)
            ScrollView {
                LazyVStack(spacing: 4) {
                    let pinnedItems = controller.sortedShortcutItems.filter { controller.isPinned($0) }
                    if pinnedItems.isEmpty {
                        EmptyHint(text: "这个情景还没有置顶应用")
                    } else {
                        ForEach(pinnedItems) { item in
                            CompactAppRow(item: item, metric: controller.shortcut(for: item)?.stringValue ?? "未设置")
                        }
                    }
                }
            }
        }
    }
}

private struct AutomationTab: View {
    @ObservedObject var controller: PerchMenuBarController
    let accent: Color
    @AppStorage("perch.automation.workdayFocus") private var workdayFocus = true
    @AppStorage("perch.automation.eveningDefault") private var eveningDefault = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            InfoBlock(text: "自动化先保留安全可控的时间规则。前台应用检测、日历、Focus、Dock 控制不作为当前核心能力。")
            AutomationRuleRow(time: "工作日 09:00", action: "切换到专注情景", enabled: $workdayFocus, accent: accent)
            AutomationRuleRow(time: "每天 18:30", action: "切回默认情景", enabled: $eveningDefault, accent: accent)
            SectionHeader(title: "手动验证", count: nil)
            HStack(spacing: 10) {
                SettingsActionButton(icon: "circle.lefthalf.filled", title: "应用专注", tint: accent) {
                    controller.selectScene(.focus)
                }
                SettingsActionButton(icon: "circle", title: "应用默认", tint: accent) {
                    controller.selectScene(.normal)
                }
                SettingsActionButton(icon: "eye.slash", title: "收起隐藏区", tint: accent) {
                    controller.isCollapsed = true
                }
            }
            Spacer()
        }
    }
}

private struct ProAccessCard: View {
    @Environment(\.perchTheme) private var theme
    @ObservedObject var controller: PerchMenuBarController
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: controller.commerce.hasProAccess ? "checkmark.seal.fill" : "seal")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(controller.commerce.hasProAccess ? Color(hex: 0x30D158) : accent)
                    .frame(width: 42, height: 42)
                    .background((controller.commerce.hasProAccess ? Color(hex: 0x30D158) : accent).opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(controller.commerce.entitlement.title)
                        .font(.system(size: 16, weight: .bold))
                    Text(controller.commerce.entitlement.subtitle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(theme.textSecondary)
                    Text("App Store 买断 · \(controller.commerce.priceText)")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(theme.textTertiary)
                }

                Spacer()
            }

            HStack(spacing: 10) {
                Button {
                    controller.purchaseLifetimePro()
                } label: {
                    Label(controller.commerce.hasProAccess ? "已解锁" : "买断 Pro", systemImage: "cart")
                        .font(.system(size: 12.5, weight: .bold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(ProPrimaryButtonStyle(color: accent))
                .disabled(controller.commerce.hasProAccess || controller.commerce.isLoading)

                Button {
                    controller.restorePurchases()
                } label: {
                    Label("恢复购买", systemImage: "arrow.clockwise")
                        .font(.system(size: 12.5, weight: .bold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(ProSecondaryButtonStyle())
                .disabled(controller.commerce.isLoading)

                #if DEBUG
                Button {
                    controller.enableDebugPro()
                } label: {
                    Label("Debug Pro", systemImage: "hammer")
                        .font(.system(size: 12.5, weight: .bold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(ProSecondaryButtonStyle())
                #endif
            }

            if let message = controller.commerce.statusMessage {
                Text(message)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(theme.textSecondary)
            }
        }
        .padding(14)
        .background(theme.rowFill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(controller.commerce.hasProAccess ? Color(hex: 0x30D158).opacity(0.35) : accent.opacity(0.35), lineWidth: 0.8)
        )
    }
}

private struct ProLockedState: View {
    @Environment(\.perchTheme) private var theme
    let title: String
    let subtitle: String
    @ObservedObject var controller: PerchMenuBarController
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: "lock.fill")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(accent)
            Text(title)
                .font(.system(size: 18, weight: .bold))
            Text(subtitle)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(theme.textSecondary)
            Button {
                controller.purchaseLifetimePro()
            } label: {
                Label("买断 Pro", systemImage: "cart")
                    .font(.system(size: 12.5, weight: .bold))
            }
            .buttonStyle(ProPrimaryButtonStyle(color: accent))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(theme.rowFill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct SettingsTab: View {
    @Environment(\.perchTheme) private var theme
    @ObservedObject var controller: PerchMenuBarController
    let accent: Color

    private var licenseActionTitle: String? {
        controller.commerce.hasProAccess ? nil : "恢复购买"
    }

    private var licenseAction: (() -> Void)? {
        if controller.commerce.hasProAccess {
            return nil
        }
        return { controller.restorePurchases() }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if !PerchCommerceManager.isInternalBeta {
                    SectionHeader(title: "Perch Pro", count: nil)
                    ProAccessCard(controller: controller, accent: accent)
                }

                SectionHeader(title: "外观", count: nil)
                VStack(alignment: .leading, spacing: 10) {
                    Text("主题颜色")
                        .font(.system(size: 13, weight: .semibold))
                    HStack(spacing: 10) {
                        ForEach(Accent.allCases) { item in
                            Button {
                                controller.accent = item
                            } label: {
                                Circle()
                                    .fill(item.base)
                                    .frame(width: 28, height: 28)
                                    .overlay {
                                        if controller.accent == item {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundStyle(.white)
                                        }
                                    }
                                    .overlay(Circle().strokeBorder(theme.panelBorder.opacity(controller.accent == item ? 1 : 0.6), lineWidth: 1.5))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    Text("背景色")
                        .font(.system(size: 13, weight: .semibold))
                        .padding(.top, 6)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                        ForEach(PerchBackground.allCases) { item in
                            Button {
                                controller.background = item
                            } label: {
                                HStack(spacing: 9) {
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: item.colors,
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .frame(width: 32, height: 24)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .strokeBorder(theme.panelBorder, lineWidth: 0.6)
                                        )
                                    Text(item.title)
                                        .font(.system(size: 12, weight: .semibold))
                                    Spacer()
                                    if controller.background == item {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(controller.accent.base)
                                    }
                                }
                                .padding(.horizontal, 10)
                                .frame(height: 42)
                                .background(controller.background == item ? theme.rowFillSelected : theme.rowFill, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(14)
                .background(theme.rowFill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                SectionHeader(title: "启动与行为", count: nil)
                VStack(spacing: 8) {
                    SettingsToggleRow(title: "登录时启动 Perch", subtitle: "随 macOS 登录后自动运行", isOn: $controller.launchAtLogin)
                    SettingsToggleRow(title: "演示应用在前台时自动隐藏", subtitle: "检测 Keynote / PowerPoint 时收起隐藏区", isOn: $controller.rulePresentationCollapses)
                }

                SectionHeader(title: "维护", count: nil)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 2), spacing: 12) {
                    SettingsActionButton(icon: "arrow.clockwise", title: "刷新应用列表", tint: accent) {
                        controller.refreshSnapshots()
                    }
                    SettingsActionButton(icon: "menubar.rectangle", title: "重置菜单栏位置", tint: accent) {
                        controller.resetStatusItemPositions()
                    }
                    SettingsActionButton(icon: "eye.slash", title: "收起隐藏区", tint: accent) {
                        controller.isCollapsed = true
                    }
                    SettingsActionButton(icon: "power", title: "退出 Perch", tint: Color(hex: 0xFF453A)) {
                        controller.quit()
                    }
                }

                SectionHeader(title: "诊断与备份", count: nil)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 2), spacing: 12) {
                    SettingsActionButton(icon: "doc.on.clipboard", title: "复制诊断报告", tint: Color(hex: 0x64D2FF)) {
                        controller.copyDiagnosticsToClipboard()
                    }
                    SettingsActionButton(icon: "square.and.arrow.down", title: "导出诊断报告", tint: Color(hex: 0x64D2FF)) {
                        controller.exportDiagnosticsReport()
                    }
                    SettingsActionButton(icon: "tray.and.arrow.up", title: "导出设置备份", tint: accent) {
                        controller.exportSettingsBackup()
                    }
                    SettingsActionButton(icon: "tray.and.arrow.down", title: "导入设置备份", tint: accent) {
                        controller.importSettingsBackup()
                    }
                }

                SectionHeader(title: "权限与分发", count: nil)
                VStack(spacing: 8) {
                    SettingsStatusRow(
                        title: "辅助功能权限",
                        subtitle: "用于识别菜单栏项目和管理隐藏区",
                        isHealthy: controller.accessibilityTrusted,
                        actionTitle: "打开设置",
                        action: controller.openAccessibilitySettings
                    )
                    SettingsStatusRow(
                        title: "屏幕录制权限",
                        subtitle: "用于读取菜单栏快照；Perch 不保存屏幕内容",
                        isHealthy: controller.screenCaptureTrusted,
                        actionTitle: "打开设置",
                        action: controller.openScreenRecordingSettings
                    )
                    if !PerchCommerceManager.isInternalBeta {
                        SettingsStatusRow(
                            title: "授权状态",
                            subtitle: controller.commerce.entitlement.subtitle,
                            isHealthy: controller.commerce.hasProAccess,
                            actionTitle: licenseActionTitle,
                            action: licenseAction
                        )
                    }
                }

                SectionHeader(title: "危险操作", count: nil)
                VStack(alignment: .leading, spacing: 8) {
                    Text("重置会清空快捷键、情景置顶、隐藏状态和主题色，并恢复默认工具栏位置。")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(theme.textSecondary)
                    Button {
                        controller.resetAllSettings()
                    } label: {
                        Label("重置 Perch 全部设置", systemImage: "trash")
                            .font(.system(size: 12.5, weight: .semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(SettingsDangerButtonStyle())
                }
                .padding(14)
                .background(Color(hex: 0xFF453A, opacity: 0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .padding(.bottom, 10)
        }
    }
}

private struct AppManagementRow: View {
    @Environment(\.perchTheme) private var theme
    let item: PerchAppShortcutItem
    @ObservedObject var controller: PerchMenuBarController
    let accent: Color

    var body: some View {
        HStack(spacing: 12) {
            AppIconView(item: item, size: 36)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 7) {
                    Text(item.title)
                        .font(.system(size: 13.5, weight: .semibold))
                    if controller.isPinned(item) {
                        Image(systemName: "pin.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(accent)
                    }
                }
                Text(item.bundleIdentifier)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(theme.textTertiary)
                    .lineLimit(1)
            }
            Spacer()
            Button {
                controller.togglePinned(item)
            } label: {
                Image(systemName: controller.isPinned(item) ? "pin.fill" : "pin")
                    .font(.system(size: 13, weight: .semibold))
            }
            .buttonStyle(.plain)
            .foregroundStyle(controller.isPinned(item) ? accent : theme.textSecondary)
            WindowShortcutControl(
                label: controller.shortcut(for: item)?.stringValue ?? "+ 快捷键",
                shortcut: controller.shortcut(for: item),
                width: 126,
                onChange: { controller.setShortcut($0, for: item) }
            )
            ClearShortcutButton(enabled: controller.shortcut(for: item) != nil) {
                controller.setShortcut(nil, for: item)
            }
            Button {
                controller.openApplication(for: item)
            } label: {
                Image(systemName: "arrow.up.forward.app")
                    .font(.system(size: 13, weight: .semibold))
            }
            .buttonStyle(.plain)
            .foregroundStyle(theme.textSecondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(theme.rowFill, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
    }
}

private struct AppShortcutRow: View {
    @Environment(\.perchTheme) private var theme
    let item: PerchAppShortcutItem
    @ObservedObject var controller: PerchMenuBarController
    let accent: Color

    var body: some View {
        HStack(spacing: 12) {
            AppIconView(item: item, size: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.system(size: 13, weight: .semibold))
                Text("应用快捷键")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(theme.textTertiary)
            }
            Spacer()
            WindowShortcutControl(
                label: controller.shortcut(for: item)?.stringValue ?? "+ 快捷键",
                shortcut: controller.shortcut(for: item),
                width: 134,
                onChange: { controller.setShortcut($0, for: item) }
            )
            ClearShortcutButton(enabled: controller.shortcut(for: item) != nil) {
                controller.setShortcut(nil, for: item)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(theme.rowFill, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
    }
}

private struct GlobalShortcutRow: View {
    @Environment(\.perchTheme) private var theme
    let title: String
    let subtitle: String
    let shortcut: KeyCombination
    let clearEnabled: Bool
    let onChange: (KeyCombination?) -> Void
    let onClear: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "keyboard")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color(hex: 0xBF5AF2))
                .frame(width: 32, height: 32)
                .background(theme.rowFillSelected, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                Text(subtitle)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(theme.textTertiary)
            }
            Spacer()
            WindowShortcutControl(label: shortcut.stringValue, shortcut: shortcut, width: 142, onChange: onChange)
            ClearShortcutButton(enabled: clearEnabled, action: onClear)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(theme.rowFill, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
    }
}

private struct CompactAppRow: View {
    @Environment(\.perchTheme) private var theme
    let item: PerchAppShortcutItem
    let metric: String

    var body: some View {
        HStack(spacing: 10) {
            AppIconView(item: item, size: 28)
            Text(item.title)
                .font(.system(size: 12.5, weight: .semibold))
            Spacer()
            Text(metric)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(theme.textSecondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(theme.rowFill, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

private struct SceneCard: View {
    @Environment(\.perchTheme) private var theme
    let scene: PerchScene
    let isActive: Bool
    let accent: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Text(scene.symbol)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(isActive ? .white : accent)
                Text(scene.title)
                    .font(.system(size: 14, weight: .semibold))
                Text(scene.defaultIsCollapsed ? "默认收起隐藏区" : "默认显示隐藏区")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(isActive ? .white.opacity(0.82) : theme.textTertiary)
            }
            .frame(maxWidth: .infinity, minHeight: 112)
            .background(
                isActive ? accent.opacity(0.62) : theme.rowFill,
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(isActive ? accent.opacity(0.80) : theme.panelBorder, lineWidth: 0.7)
            )
        }
        .buttonStyle(.plain)
    }
}

private struct ConfigCard: View {
    @Environment(\.perchTheme) private var theme
    let icon: String
    let title: String
    let value: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 34, height: 34)
                    .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 12.5, weight: .semibold))
                    Text(value)
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.textSecondary)
                }
                Spacer()
            }
            .padding(12)
            .background(theme.rowFill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct SettingsToggleRow: View {
    @Environment(\.perchTheme) private var theme
    let title: String
    let subtitle: String
    @Binding var isOn: Bool
    @Environment(\.perchAccent) private var accent

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 13, weight: .semibold))
                    Text(subtitle)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(theme.textTertiary)
                }
                Spacer()
                MiniToggle(isOn: isOn, accent: accent.base)
            }
            .padding(12)
            .background(theme.rowFill, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct SettingsStatusRow: View {
    @Environment(\.perchTheme) private var theme
    @Environment(\.perchAccent) private var accent
    let title: String
    let subtitle: String
    let isHealthy: Bool
    let actionTitle: String?
    let action: (() -> Void)?

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: isHealthy ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(isHealthy ? Color(hex: 0x30D158) : Color(hex: 0xFF9F0A))
                .frame(width: 30, height: 30)
                .background((isHealthy ? Color(hex: 0x30D158) : Color(hex: 0xFF9F0A)).opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                Text(subtitle)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(theme.textTertiary)
            }
            Spacer()
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.system(size: 11, weight: .bold))
                    .buttonStyle(.plain)
                    .foregroundStyle(accent.base)
                    .padding(.horizontal, 9)
                    .frame(height: 24)
                    .background(theme.field, in: Capsule())
            } else {
                Text(isHealthy ? "正常" : "待处理")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(isHealthy ? Color(hex: 0x30D158) : Color(hex: 0xFF9F0A))
                    .padding(.horizontal, 9)
                    .frame(height: 24)
                    .background(theme.field, in: Capsule())
            }
        }
        .padding(12)
        .background(theme.rowFill, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
    }
}

private struct SettingsActionButton: View {
    @Environment(\.perchTheme) private var theme
    let icon: String
    let title: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 28, height: 28)
                    .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text(title)
                    .font(.system(size: 12.5, weight: .semibold))
                    .lineLimit(1)
                Spacer()
            }
            .padding(12)
            .background(theme.rowFill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct MiniToggle: View {
    let isOn: Bool
    let accent: Color

    var body: some View {
        Capsule()
            .fill(isOn ? accent : Color(hex: 0x787880, opacity: 0.32))
            .frame(width: 36, height: 21)
            .overlay(alignment: isOn ? .trailing : .leading) {
                Circle()
                    .fill(.white)
                    .frame(width: 17, height: 17)
                    .shadow(color: .black.opacity(0.24), radius: 2, y: 1)
                    .padding(2)
            }
            .animation(.spring(response: 0.22, dampingFraction: 0.82), value: isOn)
    }
}

private struct SettingsDangerButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 12)
            .frame(height: 38)
            .foregroundStyle(.white)
            .background(Color(hex: 0xFF453A).opacity(configuration.isPressed ? 0.72 : 0.92), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

private struct ProPrimaryButtonStyle: ButtonStyle {
    let color: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .frame(height: 34)
            .background(color.opacity(configuration.isPressed ? 0.72 : 0.95), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .opacity(configuration.isPressed ? 0.86 : 1)
    }
}

private struct ProSecondaryButtonStyle: ButtonStyle {
    @Environment(\.perchTheme) private var theme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(theme.text)
            .padding(.horizontal, 12)
            .frame(height: 34)
            .background(theme.field, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(theme.panelBorder, lineWidth: 0.6)
            )
            .opacity(configuration.isPressed ? 0.78 : 1)
    }
}

private struct AutomationRuleRow: View {
    @Environment(\.perchTheme) private var theme
    let time: String
    let action: String
    @Binding var enabled: Bool
    let accent: Color

    var body: some View {
        Button {
            enabled.toggle()
        } label: {
            HStack(spacing: 12) {
            Circle()
                .fill(enabled ? accent : theme.textTertiary.opacity(0.45))
                .frame(width: 9, height: 9)
            VStack(alignment: .leading, spacing: 2) {
                Text(time)
                    .font(.system(size: 13, weight: .semibold))
                Text(action)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(theme.textTertiary)
            }
            Spacer()
                MiniToggle(isOn: enabled, accent: accent)
            }
            .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(12)
        .background(enabled ? theme.rowFillSelected : theme.rowFill, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
    }
}

private struct StatCard: View {
    @Environment(\.perchTheme) private var theme
    let title: String
    let value: String
    let note: String
    let color: Color
    let systemImage: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: systemImage)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(color)
                Spacer()
            }
            Text(value)
                .font(.system(size: 22, weight: .bold))
                .minimumScaleFactor(0.8)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(theme.textSecondary)
                Text(note)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(theme.textTertiary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 116, alignment: .leading)
        .background(theme.rowFill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(theme.panelBorder, lineWidth: 0.5)
        )
    }
}

private struct QuickActionCard: View {
    @Environment(\.perchAccent) private var accent
    @Environment(\.perchTheme) private var theme
    let icon: String
    let title: String
    let subtitle: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(accent.base)
                    .frame(width: 34, height: 34)
                    .background(accent.base.opacity(0.14), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 13, weight: .semibold))
                Text(subtitle)
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(theme.textTertiary)
                }
                Spacer()
            }
            .padding(12)
            .background(theme.rowFill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct SectionHeader: View {
    @Environment(\.perchTheme) private var theme
    let title: String
    let count: Int?

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 10.5, weight: .bold))
                .tracking(0.6)
                .foregroundStyle(theme.textTertiary)
            if let count {
                Text("\(count)")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(theme.textTertiary)
            }
            Spacer()
        }
    }
}

private struct SearchBox: View {
    @Environment(\.perchTheme) private var theme
    @Binding var text: String
    var placeholder = "搜索应用 / 快捷键"

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(theme.textTertiary)
            TextField(placeholder, text: $text)
                .textFieldStyle(.plain)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(theme.text)
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 12, weight: .semibold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(theme.textTertiary)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 36)
        .background(theme.field, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(theme.panelBorder, lineWidth: 0.6)
        )
    }
}

private struct AppIconView: View {
    let item: PerchAppShortcutItem
    let size: CGFloat

    var body: some View {
        Group {
            if let icon = item.icon {
                Image(nsImage: icon)
                    .resizable()
                    .scaledToFit()
            } else {
                Image(systemName: "app")
                    .font(.system(size: size * 0.52, weight: .semibold))
            }
        }
        .frame(width: size, height: size)
        .padding(5)
        .background(Color.black.opacity(0.18), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

private struct EmptyHint: View {
    @Environment(\.perchTheme) private var theme
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(theme.textTertiary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 26)
            .background(theme.rowFill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct InfoBlock: View {
    @Environment(\.perchTheme) private var theme
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "info.circle")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color(hex: 0xBF5AF2))
            Text(text)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(theme.textSecondary)
                .lineSpacing(2)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(theme.rowFill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct WarningBanner: View {
    @Environment(\.perchTheme) private var theme
    let text: String
    let detail: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color(hex: 0xFF9F0A))
            VStack(alignment: .leading, spacing: 2) {
                Text(text)
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(Color(hex: 0xFFB340))
                Text(detail)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(theme.textSecondary)
            }
            Spacer()
        }
        .padding(12)
        .background(Color(hex: 0xFF9F0A, opacity: 0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct ClearShortcutButton: View {
    @Environment(\.perchTheme) private var theme
    let enabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark.circle")
                .font(.system(size: 13, weight: .semibold))
        }
        .buttonStyle(.plain)
        .foregroundStyle(enabled ? theme.textSecondary : theme.textTertiary.opacity(0.45))
        .disabled(!enabled)
    }
}

private struct WindowShortcutControl: View {
    @Environment(\.perchTheme) private var theme
    let label: String
    let shortcut: KeyCombination?
    let width: CGFloat
    let onChange: (KeyCombination?) -> Void

    var body: some View {
        ZStack {
            WindowShortcutField(shortcut: shortcut, onChange: onChange)
            Text(label)
                .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                .foregroundStyle(label.hasPrefix("+") ? theme.textSecondary : theme.text)
                .allowsHitTesting(false)
        }
        .frame(width: width, height: 30)
        .background(theme.field, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(theme.panelBorder, lineWidth: 0.6)
        )
    }
}

private struct WindowShortcutField: NSViewRepresentable {
    let shortcut: KeyCombination?
    let onChange: (KeyCombination?) -> Void

    func makeNSView(context: Context) -> WindowShortcutCaptureView {
        let view = WindowShortcutCaptureView()
        view.shortcut = shortcut
        view.onChange = onChange
        return view
    }

    func updateNSView(_ nsView: WindowShortcutCaptureView, context: Context) {
        nsView.shortcut = shortcut
        nsView.onChange = onChange
    }
}

private final class WindowShortcutCaptureView: NSView {
    var shortcut: KeyCombination?
    var onChange: ((KeyCombination?) -> Void)?
    private var monitor: Any?
    private var isFocused = false

    override var acceptsFirstResponder: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        toolTip = "点击后按快捷键，Esc 清空。"
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
    }

    override func becomeFirstResponder() -> Bool {
        isFocused = true
        startMonitor()
        updateStyle()
        return true
    }

    override func resignFirstResponder() -> Bool {
        isFocused = false
        stopMonitor()
        updateStyle()
        return true
    }

    override func removeFromSuperview() {
        stopMonitor()
        super.removeFromSuperview()
    }

    override func keyDown(with event: NSEvent) {
        handle(event)
    }

    private func startMonitor() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.isFocused else { return event }
            self.handle(event)
            return nil
        }
    }

    private func stopMonitor() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
    }

    private func handle(_ event: NSEvent) {
        let combination = KeyCombination(event: event)
        if combination.key == .escape || combination.key == .delete {
            onChange?(nil)
            window?.makeFirstResponder(nil)
            return
        }
        guard combination.modifiers.intersection([.shift, .control, .option, .command]).isEmpty == false else {
            NSSound.beep()
            return
        }
        guard !combination.isReservedBySystem else {
            NSSound.beep()
            return
        }
        onChange?(combination)
        window?.makeFirstResponder(nil)
    }

    private func updateStyle() {
        layer?.cornerRadius = 8
        layer?.borderWidth = isFocused ? 1.4 : 0
        layer?.borderColor = NSColor.controlAccentColor.cgColor
        layer?.backgroundColor = isFocused ? NSColor.controlAccentColor.withAlphaComponent(0.16).cgColor : NSColor.clear.cgColor
    }
}

private struct WindowBrandMark: View {
    let size: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [Color(hex: 0x8F6AF7), Color(hex: 0x6B50D8)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: size, height: size)
            .overlay {
                let glyphSize = size * 0.62
                ZStack(alignment: .topLeading) {
                    WindowPerchGlyph()
                        .stroke(.white, style: StrokeStyle(lineWidth: max(1.5, size * 0.07), lineCap: .round, lineJoin: .round))
                        .frame(width: glyphSize, height: glyphSize)
                    Circle()
                        .fill(.white)
                        .frame(width: glyphSize * 0.12, height: glyphSize * 0.12)
                        .offset(x: glyphSize * 0.65, y: glyphSize * 0.25)
                }
                .frame(width: glyphSize, height: glyphSize)
            }
    }
}

private struct WindowPerchGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height

        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + w * x / 24, y: rect.minY + h * y / 24)
        }

        path.move(to: p(4, 9))
        path.addCurve(to: p(9.5, 10.5), control1: p(6, 9), control2: p(7.5, 10.5))
        path.addCurve(to: p(16, 9), control1: p(11.5, 10.5), control2: p(13, 9))
        path.addCurve(to: p(20, 12), control1: p(18, 9), control2: p(20, 10))
        path.move(to: p(9, 11))
        path.addLine(to: p(9, 17))
        path.move(to: p(13, 13))
        path.addLine(to: p(13, 17))
        return path
    }
}
