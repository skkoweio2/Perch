import AppKit
import ServiceManagement
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class PerchMenuBarController: NSObject, ObservableObject {
    private enum DefaultsKey {
        static let isCollapsed = "perch.spacer.isCollapsed"
        static let hasShownSetup = "perch.spacer.hasShownSetup"
        static let launchAtLogin = "perch.launchAtLogin"
        static let rulePresentationCollapses = "perch.rules.presentationCollapses"
        static let separatorsHidden = "perch.hiddenBar.separatorsHidden"
        static let autoCollapse = "perch.hiddenBar.autoCollapse"
        static let toggleHiddenShortcut = "perch.toggleHiddenShortcut"
        static let showPanelShortcut = "perch.showPanelShortcut"
        static let pinnedApps = "perch.pinnedApps"
        static let activeScene = "perch.activeScene"
        static let sceneCollapsedStates = "perch.sceneCollapsedStates"
        static let scenePinnedApps = "perch.scenePinnedApps"
        static let accent = "perch.appearance.accent"
        static let background = "perch.appearance.background"
    }

    private enum Layout {
        static let separatorLength: CGFloat = 20
        static let collapsedExtraLength: CGFloat = 200
        static let statusItemLength: CGFloat = NSStatusItem.variableLength
    }

    private enum AutosaveName {
        static let main = "PerchMain"
        static let spacer = "PerchSpacer"
    }

    private struct SettingsBackup: Codable {
        let schemaVersion: Int
        let exportedAt: Date
        let isCollapsed: Bool
        let launchAtLogin: Bool
        let rulePresentationCollapses: Bool
        let autoCollapse: Bool
        let toggleHiddenShortcut: KeyCombination?
        let showPanelShortcut: KeyCombination?
        let shortcuts: [String: KeyCombination]
        let accent: String
        let background: String
        let activeScene: String
        let sceneCollapsedStates: [String: Bool]
        let scenePinnedAppKeys: [String: [String]]
    }

    @Published private(set) var snapshots: [PerchMenuBarItemSnapshot] = []
    @Published private(set) var shortcutItems: [PerchAppShortcutItem] = []
    @Published private(set) var shortcuts: [String: KeyCombination]
    @Published private(set) var permissionRefreshToken = UUID()
    @Published var toggleHiddenShortcut: KeyCombination?
    @Published var showPanelShortcut: KeyCombination?
    @Published var accent: Accent {
        didSet { UserDefaults.standard.set(accent.rawValue, forKey: DefaultsKey.accent) }
    }
    @Published var background: PerchBackground {
        didSet { UserDefaults.standard.set(background.rawValue, forKey: DefaultsKey.background) }
    }
    @Published private(set) var activeScene: PerchScene
    @Published private(set) var pinnedAppKeys: Set<String>
    @Published var isCollapsed: Bool {
        didSet {
            if !isRestoring {
                if !isApplyingScene {
                    sceneCollapsedStates[activeScene.rawValue] = isCollapsed
                    saveSceneCollapsedStates()
                }
                UserDefaults.standard.set(isCollapsed, forKey: DefaultsKey.isCollapsed)
            }
            if !isCollapsed {
                autoCollapseTimer?.invalidate()
            }
            applyCollapsedState(animated: true)
        }
    }
    @Published var launchAtLogin: Bool {
        didSet {
            UserDefaults.standard.set(launchAtLogin, forKey: DefaultsKey.launchAtLogin)
            applyLaunchAtLogin()
        }
    }
    @Published var rulePresentationCollapses: Bool {
        didSet { UserDefaults.standard.set(rulePresentationCollapses, forKey: DefaultsKey.rulePresentationCollapses) }
    }
    @Published var autoCollapse: Bool {
        didSet { UserDefaults.standard.set(autoCollapse, forKey: DefaultsKey.autoCollapse) }
    }
    let commerce = PerchCommerceManager()

    private var mainItem: NSStatusItem?
    private var separatorItem: NSStatusItem?
    private var panel: NSPanel?
    private var mainWindow: NSWindow?
    private var onboardingWindow: NSWindow?
    private var refreshTimer: Timer?
    private var ruleTimer: Timer?
    private var autoCollapseTimer: Timer?
    private var isRestoring = false
    private var isToggling = false
    private var isApplyingScene = false
    private var sceneCollapsedStates: [String: Bool]
    private var scenePinnedAppKeys: [String: Set<String>]
    let defaultToggleHiddenShortcut = KeyCombination(key: .space, modifiers: [.control, .option, .command])
    let defaultShowPanelShortcut = KeyCombination(key: .p, modifiers: [.control, .option, .command])
    private lazy var hotKeyController = PerchHotKeyController(id: 1) { [weak self] in
        self?.toggleCollapsedFromHotKey()
    }
    private lazy var panelHotKeyController = PerchHotKeyController(id: 2, shortcut: defaultShowPanelShortcut) { [weak self] in
        self?.showPanelFromHotKey()
    }
    private let shortcutController = PerchShortcutController()

    override init() {
        if UserDefaults.standard.object(forKey: DefaultsKey.isCollapsed) == nil {
            UserDefaults.standard.set(true, forKey: DefaultsKey.isCollapsed)
        }
        if UserDefaults.standard.object(forKey: DefaultsKey.autoCollapse) == nil {
            UserDefaults.standard.set(false, forKey: DefaultsKey.autoCollapse)
        }
        let initialScene = PerchScene(rawValue: UserDefaults.standard.string(forKey: DefaultsKey.activeScene) ?? "") ?? .normal
        var sceneStates = Self.loadSceneCollapsedStates()
        if sceneStates.isEmpty {
            sceneStates = PerchScene.defaultCollapsedStates(fallback: UserDefaults.standard.bool(forKey: DefaultsKey.isCollapsed))
        }
        self.activeScene = initialScene
        self.sceneCollapsedStates = sceneStates
        self.isCollapsed = sceneStates[initialScene.rawValue] ?? UserDefaults.standard.bool(forKey: DefaultsKey.isCollapsed)
        self.shortcuts = PerchShortcutStore.load()
        self.toggleHiddenShortcut = Self.loadShortcut(forKey: DefaultsKey.toggleHiddenShortcut)
        self.showPanelShortcut = Self.loadShortcut(forKey: DefaultsKey.showPanelShortcut)
        self.accent = Accent(rawValue: UserDefaults.standard.string(forKey: DefaultsKey.accent) ?? "") ?? .purple
        self.background = PerchBackground(rawValue: UserDefaults.standard.string(forKey: DefaultsKey.background) ?? "") ?? .midnight
        var scenePins = Self.loadScenePinnedAppKeys()
        if scenePins.isEmpty {
            let legacyPins = Set(UserDefaults.standard.stringArray(forKey: DefaultsKey.pinnedApps) ?? [])
            if !legacyPins.isEmpty {
                scenePins[initialScene.rawValue] = legacyPins
                UserDefaults.standard.removeObject(forKey: DefaultsKey.pinnedApps)
            }
        }
        self.scenePinnedAppKeys = scenePins
        self.pinnedAppKeys = scenePins[initialScene.rawValue] ?? []
        self.launchAtLogin = UserDefaults.standard.bool(forKey: DefaultsKey.launchAtLogin)
        self.rulePresentationCollapses = UserDefaults.standard.bool(forKey: DefaultsKey.rulePresentationCollapses)
        self.autoCollapse = UserDefaults.standard.bool(forKey: DefaultsKey.autoCollapse)
        super.init()
        commerce.onChange = { [weak self] in
            self?.objectWillChange.send()
        }
        registerAppShortcuts()
        registerToggleHiddenShortcut()
        registerShowPanelShortcut()
    }

    func install() {
        guard mainItem == nil, separatorItem == nil else { return }
        installSeparatorItem()
        installMainItem()
        separatorItem?.length = Layout.separatorLength
        updateMainButtonImage()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            self?.applyCollapsedState(animated: false)
        }
        hotKeyController.register()
        panelHotKeyController.register()
        startRefreshTimer()
        startRuleTimer()
        installActivationObserver()
        refreshSnapshots()

        if !UserDefaults.standard.bool(forKey: DefaultsKey.hasShownSetup) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                self?.showOnboarding()
            }
        }
    }

    func restore() {
        isRestoring = true
        isCollapsed = false
        isRestoring = false
        hotKeyController.unregister()
        panelHotKeyController.unregister()
        shortcutController.unregisterAll()
        refreshTimer?.invalidate()
        ruleTimer?.invalidate()
        autoCollapseTimer?.invalidate()
        NotificationCenter.default.removeObserver(self)
    }

    var menuItems: [PerchMenuBarItemSnapshot] {
        snapshots
    }

    var panelWidth: CGFloat { 560 }
    var panelHeight: CGFloat { 740 }

    var sortedShortcutItems: [PerchAppShortcutItem] {
        shortcutItems.sorted { lhs, rhs in
            let lhsPinned = pinnedAppKeys.contains(lhs.stableKey)
            let rhsPinned = pinnedAppKeys.contains(rhs.stableKey)
            if lhsPinned != rhsPinned { return lhsPinned }
            return lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
        }
    }

    var shortcutConflictCount: Int {
        let grouped = Dictionary(grouping: shortcuts.values, by: \.stringValue)
        return grouped.values.filter { $0.count > 1 }.count
    }

    var accessibilityTrusted: Bool {
        AXIsProcessTrusted()
    }

    var screenCaptureTrusted: Bool {
        CGPreflightScreenCaptureAccess()
    }

    var appBundlePath: String {
        Bundle.main.bundleURL.path
    }

    func refreshPermissionStatus() {
        permissionRefreshToken = UUID()
        objectWillChange.send()
    }

    func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
            self?.refreshPermissionStatus()
        }
    }

    func requestScreenCapturePermission() {
        _ = CGRequestScreenCaptureAccess()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
            self?.refreshPermissionStatus()
        }
    }

    func restart() {
        let bundleURL = Bundle.main.bundleURL
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: bundleURL, configuration: configuration) { _, error in
            if let error {
                Logger.perchCore.warning("Failed to relaunch Perch: \(error)")
            }
            NSApp.terminate(nil)
        }
    }

    func refreshSnapshots() {
        snapshots = PerchMenuBarItemSnapshot.snapshots(spacerWindowID: spacerWindowID)
        refreshShortcutItems()
    }

    func openApplication(for item: PerchAppShortcutItem) {
        openApplication(bundleIdentifier: item.bundleIdentifier)
    }

    func shortcut(for item: PerchAppShortcutItem) -> KeyCombination? {
        shortcuts[item.stableKey]
    }

    func setShortcut(_ shortcut: KeyCombination?, for item: PerchAppShortcutItem) {
        if shortcut != nil,
           shortcuts[item.stableKey] == nil,
           !commerce.hasProAccess,
           shortcuts.count >= 3 {
            showUpgradePrompt(reason: "Free 版最多可设置 3 个应用快捷键。买断 Pro 后可无限添加。")
            return
        }
        shortcuts[item.stableKey] = shortcut
        PerchShortcutStore.save(shortcuts)
        registerAppShortcuts()
    }

    func setToggleHiddenShortcut(_ shortcut: KeyCombination?) {
        toggleHiddenShortcut = shortcut
        Self.saveShortcut(shortcut, forKey: DefaultsKey.toggleHiddenShortcut)
        registerToggleHiddenShortcut()
    }

    var effectiveToggleHiddenShortcut: KeyCombination {
        toggleHiddenShortcut ?? defaultToggleHiddenShortcut
    }

    func setShowPanelShortcut(_ shortcut: KeyCombination?) {
        showPanelShortcut = shortcut
        Self.saveShortcut(shortcut, forKey: DefaultsKey.showPanelShortcut)
        registerShowPanelShortcut()
    }

    var effectiveShowPanelShortcut: KeyCombination {
        showPanelShortcut ?? defaultShowPanelShortcut
    }

    func selectScene(_ scene: PerchScene) {
        guard scene != activeScene else { return }
        guard commerce.hasProAccess || scene == .normal else {
            showUpgradePrompt(reason: "多情景模式属于 Pro 功能。买断 Pro 后可使用专注、会议和演示情景。")
            return
        }
        sceneCollapsedStates[activeScene.rawValue] = isCollapsed
        scenePinnedAppKeys[activeScene.rawValue] = pinnedAppKeys
        activeScene = scene
        UserDefaults.standard.set(scene.rawValue, forKey: DefaultsKey.activeScene)
        saveSceneCollapsedStates()
        saveScenePinnedAppKeys()
        pinnedAppKeys = scenePinnedAppKeys[scene.rawValue] ?? []

        isApplyingScene = true
        isCollapsed = sceneCollapsedStates[scene.rawValue] ?? scene.defaultIsCollapsed
        isApplyingScene = false
    }

    func isPinned(_ item: PerchAppShortcutItem) -> Bool {
        pinnedAppKeys.contains(item.stableKey)
    }

    func togglePinned(_ item: PerchAppShortcutItem) {
        if pinnedAppKeys.contains(item.stableKey) {
            pinnedAppKeys.remove(item.stableKey)
        } else {
            if !commerce.hasProAccess, pinnedAppKeys.count >= 5 {
                showUpgradePrompt(reason: "Free 版最多可置顶 5 个应用。买断 Pro 后可在每个情景中无限置顶。")
                return
            }
            pinnedAppKeys.insert(item.stableKey)
        }
        scenePinnedAppKeys[activeScene.rawValue] = pinnedAppKeys
        saveScenePinnedAppKeys()
    }

    func resetStatusItemPositions() {
        UserDefaults.standard.set(0, forKey: "NSStatusItem Preferred Position \(AutosaveName.main)")
        UserDefaults.standard.set(1, forKey: "NSStatusItem Preferred Position \(AutosaveName.spacer)")

        if let mainItem { NSStatusBar.system.removeStatusItem(mainItem) }
        if let separatorItem { NSStatusBar.system.removeStatusItem(separatorItem) }
        mainItem = nil
        separatorItem = nil
        install()
    }

    private var spacerWindowID: CGWindowID? {
        guard let windowNumber = separatorItem?.button?.window?.windowNumber,
              windowNumber >= 0,
              windowNumber <= Int(CGWindowID.max)
        else {
            return nil
        }
        return CGWindowID(windowNumber)
    }

    private func installMainItem() {
        setDefaultPreferredPosition(0, autosaveName: AutosaveName.main)
        let item = NSStatusBar.system.statusItem(withLength: Layout.statusItemLength)
        item.autosaveName = AutosaveName.main
        if let button = item.button {
            button.image = makePerchStatusImage()
            button.imagePosition = .imageOnly
            button.target = self
            button.action = #selector(mainItemPressed)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        mainItem = item
    }

    private func installSeparatorItem() {
        setDefaultPreferredPosition(1, autosaveName: AutosaveName.spacer)
        let item = NSStatusBar.system.statusItem(withLength: Layout.separatorLength)
        item.autosaveName = AutosaveName.spacer
        if let button = item.button {
            button.imagePosition = .imageOnly
            button.image = makeBoundaryImage()
            button.target = self
            button.action = #selector(separatorPressed)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        separatorItem = item
    }

    @objc private func separatorPressed() {
        // Boundary item intentionally has no click behavior. Hold Command and drag it.
    }

    @objc private func mainItemPressed() {
        guard let event = NSApp.currentEvent else { return }
        if event.type == .rightMouseUp {
            if let mainItem { popUpMenu(makeMainMenu(), for: mainItem) }
            return
        }
        showPanel()
    }

    private func applyCollapsedState(animated: Bool) {
        guard let separatorItem else { return }
        let length = isCollapsed ? collapsedSeparatorLength() : Layout.separatorLength
        let update = {
            separatorItem.length = length
            self.updateMainButtonImage()
        }
        if animated {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.18
                update()
            }
        } else {
            update()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            self?.refreshSnapshots()
        }
        scheduleAutoCollapseIfNeeded()
    }

    private func updateMainButtonImage() {
        mainItem?.button?.image = makePerchStatusImage()
    }

    private func collapsedSeparatorLength() -> CGFloat {
        let screenWidth = NSScreen.main?.visibleFrame.width ?? 1728
        return max(500, min(screenWidth + Layout.collapsedExtraLength, 4_000))
    }

    func toggleCollapsed() {
        guard !isToggling else { return }
        isToggling = true
        isCollapsed.toggle()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.isToggling = false
        }
    }

    private func toggleSeparatorVisibility() {
        let hidden = UserDefaults.standard.bool(forKey: DefaultsKey.separatorsHidden)
        UserDefaults.standard.set(!hidden, forKey: DefaultsKey.separatorsHidden)
        if !isCollapsed {
            separatorItem?.length = hidden ? Layout.separatorLength : 1
        }
    }

    private func startRefreshTimer() {
        refreshTimer?.invalidate()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refreshSnapshots()
            }
        }
    }

    private func startRuleTimer() {
        ruleTimer?.invalidate()
        ruleTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.evaluateRules() }
        }
    }

    private func installActivationObserver() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(applicationDidBecomeActive),
            name: NSApplication.didBecomeActiveNotification,
            object: nil
        )
    }

    @objc private func applicationDidBecomeActive() {
        refreshPermissionStatus()
        registerAppShortcuts()
        registerToggleHiddenShortcut()
        registerShowPanelShortcut()
    }

    private func evaluateRules() {
        guard rulePresentationCollapses else { return }
        let frontmost = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""
        if frontmost.contains("Keynote") || frontmost.contains("Powerpoint") {
            isCollapsed = true
        }
    }

    private func scheduleAutoCollapseIfNeeded() {
        autoCollapseTimer?.invalidate()
        guard false, autoCollapse, !isCollapsed else { return }
        autoCollapseTimer = Timer.scheduledTimer(withTimeInterval: 10, repeats: false) { [weak self] _ in
            Task { @MainActor in
                if self?.autoCollapse == true {
                    self?.isCollapsed = true
                }
            }
        }
    }

    private func applyLaunchAtLogin() {
        do {
            if launchAtLogin {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            Logger.perchCore.warning("Launch at login update failed: \(error)")
        }
    }

    private func setDefaultPreferredPosition(_ position: CGFloat, autosaveName: String) {
        let key = "NSStatusItem Preferred Position \(autosaveName)"
        guard UserDefaults.standard.object(forKey: key) == nil else { return }
        UserDefaults.standard.set(position, forKey: key)
    }

    private func showPanel() {
        refreshSnapshots()
        let window = panel ?? makePanel()
        panel = window
        window.contentView = NSHostingView(rootView: PerchControlPanel(controller: self))

        if let button = mainItem?.button, let screen = button.window?.screen {
            let buttonFrame = button.window?.convertToScreen(button.frame) ?? .zero
            let size = NSSize(width: panelWidth, height: panelHeight)
            let x = min(max(buttonFrame.midX - size.width / 2, screen.visibleFrame.minX + 12), screen.visibleFrame.maxX - size.width - 12)
            let y = screen.visibleFrame.maxY - size.height - 24
            window.setFrame(NSRect(origin: NSPoint(x: x, y: y), size: size), display: false)
        }

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func makePanel() -> NSPanel {
        let root = PerchControlPanel(controller: self)
        let hosting = NSHostingView(rootView: root)
        hosting.frame = NSRect(x: 0, y: 0, width: panelWidth, height: panelHeight)

        let panel = PerchPanel(contentRect: hosting.frame, styleMask: [.borderless, .fullSizeContentView], backing: .buffered, defer: false)
        panel.level = .statusBar + 1
        panel.collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle]
        panel.hasShadow = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.contentView = hosting
        panel.isReleasedWhenClosed = false
        panel.delegate = self
        panel.hidesOnDeactivate = true
        return panel
    }

    private func registerAppShortcuts() {
        shortcutController.replaceAll(shortcuts) { [weak self] stableKey in
            guard let self else { return }
            self.toggleApplicationFromShortcut(stableKey: stableKey)
        }
    }

    private func registerToggleHiddenShortcut() {
        hotKeyController.setShortcut(effectiveToggleHiddenShortcut)
        hotKeyController.register()
    }

    private func registerShowPanelShortcut() {
        panelHotKeyController.setShortcut(effectiveShowPanelShortcut)
        panelHotKeyController.register()
    }

    private func openApplication(stableKey: String) {
        if stableKey.hasPrefix("bundle|") {
            openApplication(bundleIdentifier: String(stableKey.dropFirst("bundle|".count)))
            return
        }
        if let item = shortcutItems.first(where: { $0.stableKey == stableKey }) {
            openApplication(for: item)
        }
    }

    private func toggleApplicationFromShortcut(stableKey: String) {
        if stableKey.hasPrefix("bundle|") {
            toggleApplicationFromShortcut(bundleIdentifier: String(stableKey.dropFirst("bundle|".count)))
            return
        }
        if let item = shortcutItems.first(where: { $0.stableKey == stableKey }) {
            toggleApplicationFromShortcut(bundleIdentifier: item.bundleIdentifier)
        }
    }

    private func refreshShortcutItems() {
        var itemsByBundleID: [String: PerchAppShortcutItem] = [:]

        for snapshot in snapshots {
            itemsByBundleID[snapshot.bundleIdentifier] = PerchAppShortcutItem(
                stableKey: "bundle|\(snapshot.bundleIdentifier)",
                title: snapshot.title,
                bundleIdentifier: snapshot.bundleIdentifier,
                icon: snapshot.appIcon
            )
        }

        let runningApps = NSWorkspace.shared.runningApplications
            .filter { app in
                app.activationPolicy == .regular &&
                    app.bundleIdentifier != nil &&
                    app.isTerminated == false &&
                    app.bundleIdentifier != Bundle.main.bundleIdentifier
            }

        for app in runningApps {
            guard let bundleID = app.bundleIdentifier else { continue }
            itemsByBundleID[bundleID] = PerchAppShortcutItem(
                stableKey: "bundle|\(bundleID)",
                title: app.localizedName ?? bundleID,
                bundleIdentifier: bundleID,
                icon: app.icon
            )
        }

        shortcutItems = Array(itemsByBundleID.values)
    }

    private func openApplication(bundleIdentifier: String) {
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier)
            .first { !$0.isTerminated }
        guard let appURL = running?.bundleURL ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) else {
            Logger.perchApplicationOpen.warning("Application URL not found for \(bundleIdentifier)")
            NSSound.beep()
            return
        }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.openApplication(at: appURL, configuration: configuration) { app, error in
            if let error {
                Logger.perchApplicationOpen.warning("Failed to open \(bundleIdentifier): \(error.localizedDescription)")
                DispatchQueue.main.async {
                    let fallback = running ?? NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier).first
                    if fallback?.activate(options: [.activateAllWindows, .activateIgnoringOtherApps]) != true {
                        NSSound.beep()
                    }
                }
                return
            }
            Logger.perchApplicationOpen.info("Activated \(app?.bundleIdentifier ?? bundleIdentifier)")
        }
    }

    private func toggleApplicationFromShortcut(bundleIdentifier: String) {
        let frontmost = NSWorkspace.shared.frontmostApplication
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier)
            .first { !$0.isTerminated }

        if frontmost?.bundleIdentifier == bundleIdentifier,
           let appToHide = running ?? frontmost {
            if appToHide.hide() {
                Logger.perchApplicationOpen.info("Hidden \(bundleIdentifier) from shortcut")
            } else {
                Logger.perchApplicationOpen.warning("Failed to hide \(bundleIdentifier) from shortcut")
                NSSound.beep()
            }
            return
        }

        openApplication(bundleIdentifier: bundleIdentifier)
    }

    private func makeMainMenu() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(withTitle: "打开 Perch", action: #selector(openFromMenu), keyEquivalent: "").target = self
        menu.addItem(withTitle: "打开主窗口", action: #selector(openMainWindowFromMenu), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "刷新图标列表", action: #selector(refreshFromMenu), keyEquivalent: "").target = self
        menu.addItem(withTitle: "重置 Perch 图标位置", action: #selector(resetFromMenu), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "退出 Perch", action: #selector(quitFromMenu), keyEquivalent: "q").target = self
        return menu
    }

    private func popUpMenu(_ menu: NSMenu, for item: NSStatusItem) {
        guard let button = item.button else { return }
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 4), in: button)
    }

    @objc private func openFromMenu() { showPanel() }
    @objc private func openMainWindowFromMenu() { openMainWindow() }
    @objc private func resetFromMenu() { resetStatusItemPositions() }
    @objc private func refreshFromMenu() { refreshSnapshots() }
    @objc private func quitFromMenu() { NSApp.terminate(nil) }
    private func toggleCollapsedFromHotKey() { isCollapsed.toggle() }
    private func showPanelFromHotKey() { showPanel() }

    func openMainWindow() {
        panel?.orderOut(nil)
        refreshSnapshots()
        let defaultSize = NSSize(width: 1080, height: 720)
        let window: NSWindow
        if let existing = mainWindow {
            window = existing
            window.contentView = NSHostingView(rootView: PerchMainWindow(controller: self))
            configureMainWindowChrome(window)
            if window.frame.width < defaultSize.width || window.frame.height < defaultSize.height {
                window.setContentSize(defaultSize)
                window.center()
            }
        } else {
            let hosting = NSHostingView(rootView: PerchMainWindow(controller: self))
            hosting.frame = NSRect(origin: .zero, size: defaultSize)
            window = NSWindow(
                contentRect: hosting.frame,
                styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            window.title = "Perch"
            configureMainWindowChrome(window)
            window.isReleasedWhenClosed = false
            window.contentView = hosting
            window.minSize = NSSize(width: 960, height: 640)
            window.center()
            mainWindow = window
        }
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func showOnboarding() {
        if let onboardingWindow {
            onboardingWindow.makeKeyAndOrderFront(nil)
            NSApp.setActivationPolicy(.regular)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let screenFrame = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1280, height: 800)
        let size = NSSize(width: 720, height: min(500, max(420, screenFrame.height - 80)))
        let hosting = NSHostingView(rootView: PerchOnboardingWindow(controller: self))
        hosting.frame = NSRect(origin: .zero, size: size)

        let window = NSWindow(
            contentRect: hosting.frame,
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "欢迎使用 Perch"
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 680, height: 420)
        window.maxSize = NSSize(width: 840, height: max(420, screenFrame.height - 40))
        window.contentView = hosting
        window.center()
        onboardingWindow = window

        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func configureMainWindowChrome(_ window: NSWindow) {
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isOpaque = false
        window.backgroundColor = .clear
    }

    func quit() {
        NSApp.terminate(nil)
    }

    func copyDiagnosticsToClipboard() {
        let report = makeDiagnosticsReport()
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(report, forType: .string)
        showInfo("诊断已复制", message: "可以直接粘贴给支持人员。")
    }

    func exportDiagnosticsReport() {
        let panel = NSSavePanel()
        panel.title = "导出 Perch 诊断报告"
        panel.nameFieldStringValue = "Perch-Diagnostics-\(Self.timestampForFilename()).txt"
        panel.allowedContentTypes = [.plainText]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try makeDiagnosticsReport().write(to: url, atomically: true, encoding: .utf8)
            showInfo("诊断已导出", message: url.lastPathComponent)
        } catch {
            showError("导出诊断失败", error: error)
        }
    }

    func exportSettingsBackup() {
        let panel = NSSavePanel()
        panel.title = "导出 Perch 设置"
        panel.nameFieldStringValue = "Perch-Settings-\(Self.timestampForFilename()).json"
        panel.allowedContentTypes = [.json]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            try encoder.encode(makeSettingsBackup()).write(to: url, options: .atomic)
            showInfo("设置已导出", message: url.lastPathComponent)
        } catch {
            showError("导出设置失败", error: error)
        }
    }

    func importSettingsBackup() {
        let panel = NSOpenPanel()
        panel.title = "导入 Perch 设置"
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.json]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let backup = try decoder.decode(SettingsBackup.self, from: data)
            applySettingsBackup(backup)
            showInfo("设置已导入", message: "Perch 已应用新的配置。")
        } catch {
            showError("导入设置失败", error: error)
        }
    }

    func openPrivacyDocument() {
        openRepositoryDocument(named: "PRIVACY.md")
    }

    func openReleaseChecklist() {
        openRepositoryDocument(named: "RELEASE_CHECKLIST.md")
    }

    func openAccessibilitySettings() {
        openSystemSettingsPane("x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
    }

    func openScreenRecordingSettings() {
        openSystemSettingsPane("x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")
    }

    func purchaseLifetimePro() {
        Task { await commerce.purchaseLifetimePro() }
    }

    func restorePurchases() {
        Task { await commerce.restorePurchases() }
    }

    func refreshCommerceStatus() {
        Task { await commerce.refreshProductsAndEntitlements() }
    }

    #if DEBUG
    func enableDebugPro() {
        commerce.enableDebugPro()
    }
    #endif

    func completeOnboarding(openPanel: Bool) {
        UserDefaults.standard.set(true, forKey: DefaultsKey.hasShownSetup)
        onboardingWindow?.close()
        onboardingWindow = nil
        if openPanel {
            showPanel()
        } else {
            openMainWindow()
        }
    }

    func resetAllSettings() {
        [
            DefaultsKey.isCollapsed,
            DefaultsKey.hasShownSetup,
            DefaultsKey.launchAtLogin,
            DefaultsKey.rulePresentationCollapses,
            DefaultsKey.separatorsHidden,
            DefaultsKey.autoCollapse,
            DefaultsKey.toggleHiddenShortcut,
            DefaultsKey.showPanelShortcut,
            DefaultsKey.pinnedApps,
            DefaultsKey.activeScene,
            DefaultsKey.sceneCollapsedStates,
            DefaultsKey.scenePinnedApps,
            DefaultsKey.accent,
            DefaultsKey.background
        ].forEach { UserDefaults.standard.removeObject(forKey: $0) }

        shortcuts = [:]
        PerchShortcutStore.save(shortcuts)
        toggleHiddenShortcut = nil
        showPanelShortcut = nil
        accent = .purple
        background = .midnight
        activeScene = .normal
        sceneCollapsedStates = PerchScene.defaultCollapsedStates(fallback: true)
        scenePinnedAppKeys = [:]
        pinnedAppKeys = []
        isApplyingScene = true
        isCollapsed = true
        isApplyingScene = false
        launchAtLogin = false
        rulePresentationCollapses = false
        autoCollapse = false

        saveSceneCollapsedStates()
        saveScenePinnedAppKeys()
        registerAppShortcuts()
        registerToggleHiddenShortcut()
        registerShowPanelShortcut()
        resetStatusItemPositions()
        refreshSnapshots()
    }

    private func makeSettingsBackup() -> SettingsBackup {
        SettingsBackup(
            schemaVersion: 1,
            exportedAt: Date(),
            isCollapsed: isCollapsed,
            launchAtLogin: launchAtLogin,
            rulePresentationCollapses: rulePresentationCollapses,
            autoCollapse: autoCollapse,
            toggleHiddenShortcut: toggleHiddenShortcut,
            showPanelShortcut: showPanelShortcut,
            shortcuts: shortcuts,
            accent: accent.rawValue,
            background: background.rawValue,
            activeScene: activeScene.rawValue,
            sceneCollapsedStates: sceneCollapsedStates,
            scenePinnedAppKeys: scenePinnedAppKeys.mapValues { Array($0).sorted() }
        )
    }

    private func applySettingsBackup(_ backup: SettingsBackup) {
        isApplyingScene = true
        isCollapsed = backup.isCollapsed
        isApplyingScene = false
        launchAtLogin = backup.launchAtLogin
        rulePresentationCollapses = backup.rulePresentationCollapses
        autoCollapse = backup.autoCollapse
        toggleHiddenShortcut = backup.toggleHiddenShortcut
        showPanelShortcut = backup.showPanelShortcut
        shortcuts = backup.shortcuts
        accent = Accent(rawValue: backup.accent) ?? .purple
        background = PerchBackground(rawValue: backup.background) ?? .midnight
        activeScene = PerchScene(rawValue: backup.activeScene) ?? .normal
        sceneCollapsedStates = backup.sceneCollapsedStates.isEmpty ? PerchScene.defaultCollapsedStates(fallback: isCollapsed) : backup.sceneCollapsedStates
        scenePinnedAppKeys = backup.scenePinnedAppKeys.mapValues { Set($0) }
        pinnedAppKeys = scenePinnedAppKeys[activeScene.rawValue] ?? []

        UserDefaults.standard.set(isCollapsed, forKey: DefaultsKey.isCollapsed)
        UserDefaults.standard.set(activeScene.rawValue, forKey: DefaultsKey.activeScene)
        Self.saveShortcut(toggleHiddenShortcut, forKey: DefaultsKey.toggleHiddenShortcut)
        Self.saveShortcut(showPanelShortcut, forKey: DefaultsKey.showPanelShortcut)
        PerchShortcutStore.save(shortcuts)
        saveSceneCollapsedStates()
        saveScenePinnedAppKeys()
        registerAppShortcuts()
        registerToggleHiddenShortcut()
        registerShowPanelShortcut()
        refreshSnapshots()
    }

    private func makeDiagnosticsReport() -> String {
        let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "dev"
        let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "local"
        let processInfo = ProcessInfo.processInfo
        let shortcutSummary = shortcuts
            .sorted { $0.key < $1.key }
            .map { "- \($0.key): \($0.value.stringValue)" }
            .joined(separator: "\n")

        return """
        Perch Diagnostics
        Generated: \(ISO8601DateFormatter().string(from: Date()))

        App
        - Version: \(appVersion) (\(buildNumber))
        - Bundle: \(Bundle.main.bundleIdentifier ?? "unknown")
        - Active scene: \(activeScene.title) [\(activeScene.rawValue)]
        - Hidden area: \(isCollapsed ? "collapsed" : "expanded")
        - Launch at login: \(launchAtLogin)
        - Presentation rule: \(rulePresentationCollapses)
        - Auto collapse: \(autoCollapse)
        - Accent: \(accent.rawValue)
        - Background: \(background.rawValue)

        System
        - macOS: \(processInfo.operatingSystemVersionString)
        - Host: \(Host.current().localizedName ?? "unknown")
        - Accessibility trusted: \(accessibilityTrusted)
        - Screen capture trusted: \(screenCaptureTrusted)
        - Main screen: \(NSScreen.main?.frame.debugDescription ?? "unknown")

        Menu Bar
        - Snapshots: \(snapshots.count)
        - Managed apps: \(shortcutItems.count)
        - Pinned apps in active scene: \(pinnedAppKeys.count)
        - Shortcut conflicts: \(shortcutConflictCount)
        - Toggle shortcut: \(effectiveToggleHiddenShortcut.stringValue)
        - Panel shortcut: \(effectiveShowPanelShortcut.stringValue)

        App Shortcuts
        \(shortcutSummary.isEmpty ? "- none" : shortcutSummary)
        """
    }

    private func openRepositoryDocument(named fileName: String) {
        var candidates = [
            Bundle.main.resourceURL?.appendingPathComponent(fileName),
            URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent(fileName)
        ].compactMap { $0 }
        #if DEBUG
        let sourceRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        candidates.append(sourceRoot.appendingPathComponent(fileName))
        #endif
        guard let url = candidates.first(where: { FileManager.default.fileExists(atPath: $0.path) }) else {
            NSSound.beep()
            return
        }
        NSWorkspace.shared.open(url)
    }

    private func openSystemSettingsPane(_ rawURL: String) {
        guard let url = URL(string: rawURL) else {
            NSSound.beep()
            return
        }
        NSWorkspace.shared.open(url)
    }

    private func showInfo(_ title: String, message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.alertStyle = .informational
        alert.runModal()
    }

    private func showUpgradePrompt(reason: String) {
        let alert = NSAlert()
        alert.messageText = "解锁 Perch Pro"
        alert.informativeText = "\(reason)\n\nPerch Pro 通过 App Store 一次性买断，购买后永久解锁。"
        alert.alertStyle = .informational
        alert.addButton(withTitle: "查看 Pro")
        alert.addButton(withTitle: "稍后")
        if alert.runModal() == .alertFirstButtonReturn {
            openMainWindow()
        }
    }

    private func showError(_ title: String, error: Error) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = error.localizedDescription
        alert.alertStyle = .warning
        alert.runModal()
    }

    private static func timestampForFilename() -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return formatter.string(from: Date())
    }

    private static func loadShortcut(forKey key: String) -> KeyCombination? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(KeyCombination.self, from: data)
    }

    private static func saveShortcut(_ shortcut: KeyCombination?, forKey key: String) {
        guard let shortcut else {
            UserDefaults.standard.removeObject(forKey: key)
            return
        }
        guard let data = try? JSONEncoder().encode(shortcut) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }

    private static func loadSceneCollapsedStates() -> [String: Bool] {
        guard let states = UserDefaults.standard.dictionary(forKey: DefaultsKey.sceneCollapsedStates) as? [String: Bool] else {
            return [:]
        }
        return states
    }

    private func saveSceneCollapsedStates() {
        UserDefaults.standard.set(sceneCollapsedStates, forKey: DefaultsKey.sceneCollapsedStates)
    }

    private static func loadScenePinnedAppKeys() -> [String: Set<String>] {
        guard let raw = UserDefaults.standard.dictionary(forKey: DefaultsKey.scenePinnedApps) as? [String: [String]] else {
            return [:]
        }
        return raw.mapValues { Set($0) }
    }

    private func saveScenePinnedAppKeys() {
        let raw = scenePinnedAppKeys.mapValues { Array($0).sorted() }
        UserDefaults.standard.set(raw, forKey: DefaultsKey.scenePinnedApps)
    }

}

extension PerchMenuBarController: NSWindowDelegate {
    func windowDidResignKey(_ notification: Notification) {
        panel?.orderOut(nil)
    }
}

private final class PerchPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

private extension Logger {
    static let perchCore = Logger(category: "PerchCore")
    static let perchApplicationOpen = Logger(category: "PerchApplicationOpen")
}

private func makeBoundaryImage() -> NSImage {
    let size = NSSize(width: 18, height: 18)
    let image = NSImage(size: size)
    image.lockFocus()
    NSColor.labelColor.withAlphaComponent(0.9).setFill()
    let rect = NSRect(x: 8, y: 2, width: 2, height: 14)
    NSBezierPath(roundedRect: rect, xRadius: 1, yRadius: 1).fill()
    image.unlockFocus()
    image.isTemplate = true
    image.accessibilityDescription = "Perch boundary"
    return image
}

private func makePerchStatusImage() -> NSImage {
    let size = NSSize(width: 22, height: 22)
    let image = NSImage(size: size)
    image.lockFocus()

    NSColor.black.setStroke()
    let glyphRect = NSRect(x: 2.2, y: 3.8, width: 17.6, height: 14.4)
    let glyph = NSBezierPath()
    glyph.lineWidth = 1.5
    glyph.lineCapStyle = .round
    glyph.lineJoinStyle = .round

    func point(_ x: CGFloat, _ y: CGFloat) -> NSPoint {
        NSPoint(
            x: glyphRect.minX + glyphRect.width * x / 24,
            y: glyphRect.minY + glyphRect.height * (1 - y / 24)
        )
    }

    glyph.move(to: point(4, 9))
    glyph.curve(to: point(9.5, 10.5), controlPoint1: point(6, 9), controlPoint2: point(7.5, 10.5))
    glyph.curve(to: point(16, 9), controlPoint1: point(11.5, 10.5), controlPoint2: point(13, 9))
    glyph.curve(to: point(20, 12), controlPoint1: point(18, 9), controlPoint2: point(20, 10))
    glyph.move(to: point(9, 11))
    glyph.line(to: point(9, 17))
    glyph.move(to: point(13, 13))
    glyph.line(to: point(13, 17))
    glyph.stroke()

    NSColor.black.setFill()
    let dotCenter = point(17, 7.5)
    let dotRadius = glyphRect.width * 1.4 / 24
    NSBezierPath(ovalIn: NSRect(
        x: dotCenter.x - dotRadius,
        y: dotCenter.y - dotRadius,
        width: dotRadius * 2,
        height: dotRadius * 2
    )).fill()

    image.unlockFocus()
    image.isTemplate = true
    image.accessibilityDescription = "Perch"
    return image
}
