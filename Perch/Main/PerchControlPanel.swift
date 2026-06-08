import SwiftUI

struct PerchControlPanel: View {
    @ObservedObject var controller: PerchMenuBarController

    @State private var query = ""
    @State private var searchFocusTrigger = UUID()

    private var accent: Color { controller.accent.base }
    private var theme: PerchTheme { controller.background.isLight ? .light : .dark }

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
        ZStack {
            VisualEffectView(material: .popover, blendingMode: .behindWindow)
            LinearGradient(
                colors: controller.background.colors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(spacing: 10) {
                header
                sceneStrip
                controls
                guide
                sortBar
                searchField
                appList
                footer
            }
            .padding(12)
        }
        .foregroundStyle(theme.text)
        .frame(width: controller.panelWidth, height: controller.panelHeight)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(theme.panelBorder, lineWidth: 0.5)
        )
        .shadow(color: .black.opacity(0.55), radius: 30, x: 0, y: 18)
        .perchTheme(controller.background.isLight ? .light : .dark)
        .perchAccent(controller.accent)
    }

    private var header: some View {
        HStack(spacing: 9) {
            PerchBrandMark(size: 26)
            Text("Perch")
                .font(.system(size: 14, weight: .semibold))
                .tracking(-0.2)
            Text("v 2.3")
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(theme.textTertiary)
            Spacer()
            Button {
                controller.openMainWindow()
            } label: {
                Label("主窗口", systemImage: "arrow.up.forward")
                    .font(.system(size: 11.5, weight: .semibold))
            }
            .buttonStyle(PerchMiniPrimaryButtonStyle(accent: accent))
        }
        .foregroundStyle(theme.text)
    }

    private var searchField: some View {
        HStack(spacing: 7) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(theme.textTertiary)
            PerchPanelSearchField(
                text: $query,
                focusTrigger: searchFocusTrigger,
                placeholder: "搜索应用 / 快捷键"
            )
            .frame(height: 18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1)
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 11, weight: .semibold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(theme.textTertiary)
                .help("清空搜索")
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(theme.field, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        .onTapGesture {
            searchFocusTrigger = UUID()
        }
    }

    private var sceneStrip: some View {
        HStack(spacing: 4) {
            ForEach(PerchScene.allCases) { item in
                Button {
                    controller.selectScene(item)
                } label: {
                    VStack(spacing: 1) {
                        Text(item.symbol)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(controller.activeScene == item ? accent : theme.textTertiary)
                        Text(item.title)
                            .font(.system(size: 11.5, weight: controller.activeScene == item ? .semibold : .medium))
                    }
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .padding(.vertical, 6)
                    .foregroundStyle(controller.activeScene == item ? theme.text : theme.textSecondary)
                    .background(controller.activeScene == item ? theme.rowFillSelected : .clear, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)
            }
        }
        .padding(4)
        .background(theme.controlFill, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var controls: some View {
        HStack(spacing: 10) {
            controlCard(
                symbol: controller.isCollapsed ? "eye.slash" : "eye",
                title: "隐藏菜单栏图标",
                shortcut: controller.effectiveToggleHiddenShortcut,
                clearEnabled: controller.toggleHiddenShortcut != nil,
                onShortcut: controller.setToggleHiddenShortcut,
                onClear: { controller.setToggleHiddenShortcut(nil) }
            ) {
                PerchSwitch(isOn: $controller.isCollapsed)
            }

            controlCard(
                symbol: "rectangle.on.rectangle",
                title: "呼出工具栏",
                shortcut: controller.effectiveShowPanelShortcut,
                clearEnabled: controller.showPanelShortcut != nil,
                onShortcut: controller.setShowPanelShortcut,
                onClear: { controller.setShowPanelShortcut(nil) }
            ) {
                EmptyView()
            }
        }
    }

    private var guide: some View {
        HStack(spacing: 8) {
            Image(systemName: "command")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(accent)
            Text("按住 Command 拖动菜单栏图标到 Perch 分隔线左侧；上方开关控制隐藏区显示。")
                .font(.system(size: 11))
                .foregroundStyle(theme.textSecondary)
                .lineLimit(2)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(theme.rowFill, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    private var sortBar: some View {
        HStack(spacing: 8) {
            Text("应用")
                .font(.system(size: 10, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(theme.textTertiary)
            Text("\(filteredItems.count)")
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundStyle(theme.textTertiary)
            Spacer()
        }
    }

    private var appList: some View {
        ScrollView(showsIndicators: true) {
            LazyVStack(spacing: 2) {
                if filteredItems.isEmpty {
                    emptyState
                } else {
                    ForEach(filteredItems) { item in
                        appRow(item)
                    }
                }
            }
            .padding(.horizontal, 2)
            .padding(.bottom, 2)
        }
    }

    private var emptyState: some View {
        Text("没有匹配的应用")
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(theme.textTertiary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 22)
    }

    private var footer: some View {
        HStack(spacing: 8) {
            if controller.shortcutConflictCount > 0 {
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xFF9F0A))
                Text("\(controller.shortcutConflictCount) 个快捷键冲突")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xFF9F0A))
            } else {
                Text("快捷键可使用 Shift / Control / Option / Command 组合")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(theme.textTertiary)
            }
            Spacer()
            Button {
                controller.quit()
            } label: {
                Label("退出", systemImage: "power")
                    .font(.system(size: 11, weight: .semibold))
            }
            .buttonStyle(PerchTextButtonStyle(color: theme.textSecondary))
        }
        .padding(.top, 2)
    }

    private func controlCard<Trailing: View>(
        symbol: String,
        title: String,
        shortcut: KeyCombination,
        clearEnabled: Bool,
        onShortcut: @escaping (KeyCombination?) -> Void,
        onClear: @escaping () -> Void,
        @ViewBuilder trailing: () -> Trailing
    ) -> some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: symbol)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(accent)
                        .frame(width: 18)
                    Text(title)
                        .font(.system(size: 12, weight: .semibold))
                        .fixedSize(horizontal: true, vertical: false)
                }
                .frame(minWidth: 150, alignment: .leading)
                .layoutPriority(2)
                shortcutControl(label: shortcut.stringValue, shortcut: shortcut, width: 122, onChange: onShortcut)
            }
            .layoutPriority(2)
            Spacer(minLength: 4)
            trailing()
            clearButton(isEnabled: clearEnabled, action: onClear)
        }
        .foregroundStyle(theme.text)
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(theme.rowFill, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(theme.panelBorder, lineWidth: 0.5)
        )
    }

    private func appRow(_ item: PerchAppShortcutItem) -> some View {
        HStack(spacing: 10) {
            icon(for: item)
                .frame(width: 28, height: 28)
                .padding(4)
                .background(Color.black.opacity(0.18), in: RoundedRectangle(cornerRadius: 7, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(item.title)
                        .font(.system(size: 13, weight: .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.88)
                    if controller.isPinned(item) {
                        Image(systemName: "pin.fill")
                            .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(accent)
                    }
                }
                Text(item.bundleIdentifier)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(theme.textTertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.86)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                controller.togglePinned(item)
            } label: {
                Image(systemName: controller.isPinned(item) ? "pin.fill" : "pin")
                    .font(.system(size: 12, weight: .semibold))
            }
            .buttonStyle(.plain)
            .foregroundStyle(controller.isPinned(item) ? accent : theme.textSecondary)
            .help(controller.isPinned(item) ? "取消置顶" : "置顶应用")

            shortcutControl(
                label: shortcutLabel(for: item),
                shortcut: controller.shortcut(for: item),
                width: 102,
                onChange: { shortcut in
                    controller.setShortcut(shortcut, for: item)
                }
            )

            clearButton(isEnabled: controller.shortcut(for: item) != nil) {
                controller.setShortcut(nil, for: item)
            }
            .help("清除快捷键")

            Button {
                controller.openApplication(for: item)
            } label: {
                Image(systemName: "arrow.up.forward.app")
                    .font(.system(size: 12, weight: .semibold))
            }
            .buttonStyle(.plain)
            .foregroundStyle(theme.textSecondary)
            .help("打开应用")
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .background(Color.clear, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    private func shortcutLabel(for item: PerchAppShortcutItem) -> String {
        controller.shortcut(for: item)?.stringValue ?? "+ 快捷键"
    }

    private func clearButton(isEnabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: "xmark.circle")
                .font(.system(size: 12, weight: .semibold))
        }
        .buttonStyle(.plain)
        .foregroundStyle(isEnabled ? theme.textSecondary : theme.textTertiary.opacity(0.45))
        .disabled(!isEnabled)
    }

    private func shortcutControl(label: String, shortcut: KeyCombination?, width: CGFloat, onChange: @escaping (KeyCombination?) -> Void) -> some View {
        ZStack {
            PerchShortcutField(
                shortcut: shortcut,
                onChange: onChange
            )
            KeyCapRow(label: label, compact: true)
                .allowsHitTesting(false)
        }
        .frame(width: width, height: 26)
    }

    @ViewBuilder
    private func icon(for item: PerchAppShortcutItem) -> some View {
        if let icon = item.icon {
            Image(nsImage: icon)
                .resizable()
                .scaledToFit()
        } else {
            Image(systemName: "app")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.secondary)
        }
    }
}

enum PerchScene: String, CaseIterable, Identifiable {
    case normal
    case focus
    case meeting
    case demo

    var id: String { rawValue }

    var title: String {
        switch self {
        case .normal: "默认"
        case .focus: "专注"
        case .meeting: "会议"
        case .demo: "演示"
        }
    }

    var symbol: String {
        switch self {
        case .normal: "◐"
        case .focus: "◉"
        case .meeting: "◎"
        case .demo: "◍"
        }
    }

    var defaultIsCollapsed: Bool {
        switch self {
        case .normal:
            true
        case .focus, .meeting, .demo:
            true
        }
    }

    static func defaultCollapsedStates(fallback: Bool) -> [String: Bool] {
        [
            PerchScene.normal.rawValue: fallback,
            PerchScene.focus.rawValue: true,
            PerchScene.meeting.rawValue: true,
            PerchScene.demo.rawValue: true
        ]
    }
}

private struct PerchPanelSearchField: NSViewRepresentable {
    @Environment(\.perchTheme) private var theme
    @Binding var text: String
    let focusTrigger: UUID
    let placeholder: String

    func makeNSView(context: Context) -> SearchTextField {
        let field = SearchTextField()
        field.isBordered = false
        field.isBezeled = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.isEditable = true
        field.isSelectable = true
        field.usesSingleLineMode = true
        field.placeholderString = placeholder
        field.font = NSFont.systemFont(ofSize: 12)
        field.textColor = NSColor.labelColor
        field.placeholderTextColor = NSColor.placeholderTextColor
        field.delegate = context.coordinator
        field.onEscape = { text = "" }
        return field
    }

    func updateNSView(_ nsView: SearchTextField, context: Context) {
        if nsView.stringValue != text {
            nsView.stringValue = text
        }
        nsView.textColor = theme.text.nsColor
        nsView.placeholderTextColor = theme.textTertiary.nsColor
        context.coordinator.text = $text
        context.coordinator.focus(nsView, trigger: focusTrigger)
        nsView.onEscape = { text = "" }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var text: Binding<String>
        private var lastFocusTrigger: UUID?

        init(text: Binding<String>) {
            self.text = text
        }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            text.wrappedValue = field.stringValue
        }

        func focus(_ field: NSTextField, trigger: UUID) {
            guard lastFocusTrigger != trigger else { return }
            lastFocusTrigger = trigger
            DispatchQueue.main.async {
                field.window?.makeKey()
                field.window?.makeFirstResponder(field)
            }
        }
    }
}

private final class SearchTextField: NSTextField {
    var onEscape: (() -> Void)?

    var placeholderTextColor: NSColor = .placeholderTextColor {
        didSet { updatePlaceholder() }
    }

    override var placeholderString: String? {
        didSet { updatePlaceholder() }
    }

    override var acceptsFirstResponder: Bool { true }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        super.mouseDown(with: event)
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {
            onEscape?()
            return
        }
        super.keyDown(with: event)
    }

    private func updatePlaceholder() {
        guard let placeholderString else { return }
        placeholderAttributedString = NSAttributedString(
            string: placeholderString,
            attributes: [
                .foregroundColor: placeholderTextColor,
                .font: font ?? NSFont.systemFont(ofSize: 12)
            ]
        )
    }
}

private struct PerchShortcutField: NSViewRepresentable {
    let shortcut: KeyCombination?
    let onChange: (KeyCombination?) -> Void

    func makeNSView(context: Context) -> ShortcutCaptureView {
        let field = ShortcutCaptureView()
        field.onChange = onChange
        field.shortcut = shortcut
        return field
    }

    func updateNSView(_ nsView: ShortcutCaptureView, context: Context) {
        nsView.onChange = onChange
        nsView.shortcut = shortcut
    }
}

private final class ShortcutCaptureView: NSView {
    var shortcut: KeyCombination?
    var onChange: ((KeyCombination?) -> Void)?
    private var isFocused = false
    private var monitor: Any?

    override var acceptsFirstResponder: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: NSRect(origin: .zero, size: NSSize(width: 102, height: 26)))
        wantsLayer = true
        layer?.cornerRadius = 6
        layer?.masksToBounds = true
        toolTip = "点击后按快捷键，Esc 清空。"
        updateStyle()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var intrinsicContentSize: NSSize {
        NSSize(width: 102, height: 26)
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
        layer?.backgroundColor = (isFocused ? NSColor.controlAccentColor.withAlphaComponent(0.18) : NSColor.clear).cgColor
        layer?.borderColor = (isFocused ? NSColor.controlAccentColor : NSColor.clear).cgColor
        layer?.borderWidth = isFocused ? 1.2 : 0
    }
}

private struct KeyCapRow: View {
    @Environment(\.perchTheme) private var theme
    let label: String
    var compact = false

    private var pieces: [String] {
        if label.hasPrefix("+") {
            return [label]
        }
        var result: [String] = []
        var rest = label
        for symbol in ["⌃", "⌥", "⇧", "⌘"] where rest.contains(symbol) {
            result.append(symbol)
            rest = rest.replacingOccurrences(of: symbol, with: "")
        }
        if !rest.isEmpty { result.append(rest) }
        return result.isEmpty ? [label] : result
    }

    var body: some View {
        HStack(spacing: compact ? 2 : 3) {
            ForEach(pieces, id: \.self) { piece in
                Text(piece)
                    .font(.system(size: compact ? 10.5 : 11.5, weight: .semibold, design: .monospaced))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .foregroundStyle(label.hasPrefix("+") ? theme.textSecondary : theme.text)
                    .frame(minWidth: compact ? 22 : 24, minHeight: compact ? 22 : 24)
                    .padding(.horizontal, label.hasPrefix("+") ? 9 : 0)
                    .background(theme.field, in: RoundedRectangle(cornerRadius: compact ? 5 : 6, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: compact ? 5 : 6, style: .continuous)
                            .strokeBorder(theme.panelBorder, lineWidth: 0.5)
                    )
            }
        }
    }
}

private struct PerchBrandMark: View {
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
                    PerchGlyph()
                        .stroke(.white, style: StrokeStyle(lineWidth: max(1.5, size * 0.07), lineCap: .round, lineJoin: .round))
                        .frame(width: glyphSize, height: glyphSize)
                    Circle()
                        .fill(.white)
                        .frame(width: glyphSize * 0.12, height: glyphSize * 0.12)
                        .offset(x: glyphSize * 0.65, y: glyphSize * 0.25)
                }
                .frame(width: glyphSize, height: glyphSize)
            }
            .overlay(alignment: .topTrailing) {
                Circle()
                    .fill(Color(hex: 0x30D158))
                    .frame(width: size * 0.22, height: size * 0.22)
                    .offset(x: size * 0.13, y: -size * 0.12)
            }
            .shadow(color: Color(hex: 0x8F6AF7, opacity: 0.35), radius: 6, y: 2)
    }
}

private struct PerchGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height

        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + w * x / 24, y: rect.minY + h * y / 24)
        }

        path.move(to: p(4, 9))
        path.addCurve(
            to: p(9.5, 10.5),
            control1: p(6, 9),
            control2: p(7.5, 10.5)
        )
        path.addCurve(
            to: p(16, 9),
            control1: p(11.5, 10.5),
            control2: p(13, 9)
        )
        path.addCurve(to: p(20, 12), control1: p(18, 9), control2: p(20, 10))

        path.move(to: p(9, 11))
        path.addLine(to: p(9, 17))
        path.move(to: p(13, 13))
        path.addLine(to: p(13, 17))
        return path
    }
}

private struct PerchSwitch: View {
    @Environment(\.perchAccent) private var accent
    @Binding var isOn: Bool

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            Capsule()
                .fill(isOn ? accent.base : Color(hex: 0x787880, opacity: 0.34))
                .frame(width: 34, height: 20)
                .overlay(alignment: isOn ? .trailing : .leading) {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 16, height: 16)
                        .shadow(color: .black.opacity(0.22), radius: 2, y: 1)
                        .padding(2)
                }
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.22, dampingFraction: 0.82), value: isOn)
    }
}

private struct PerchMiniPrimaryButtonStyle: ButtonStyle {
    let accent: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.white)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(
                LinearGradient(
                    colors: [accent, Color(hex: 0x8C4CE8)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 6, style: .continuous)
            )
            .shadow(color: accent.opacity(configuration.isPressed ? 0.20 : 0.34), radius: 6, y: 2)
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

private struct PerchTextButtonStyle: ButtonStyle {
    let color: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(configuration.isPressed ? Color.white.opacity(0.08) : .clear, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
    }
}

private struct PerchMark: View {
    var body: some View {
        PerchBrandMark(size: 26)
    }
}
