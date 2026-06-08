import SwiftUI

struct PerchOnboardingWindow: View {
    @ObservedObject var controller: PerchMenuBarController
    @State private var step = 0
    private let permissionRefreshTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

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

            VStack(spacing: 0) {
                header
                ScrollView {
                    content
                }
                .scrollIndicators(.automatic)
                footer
            }
            .padding(22)
        }
        .foregroundStyle(theme.text)
        .perchTheme(controller.background.isLight ? .light : .dark)
        .perchAccent(controller.accent)
        .onReceive(permissionRefreshTimer) { _ in
            if step == 1 {
                controller.refreshPermissionStatus()
            }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            OnboardingBrandMark(size: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text("欢迎使用 Perch")
                    .font(.system(size: 18, weight: .bold))
                Text("先完成三步设置，菜单栏会安静很多。")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(theme.textSecondary)
            }
            Spacer()
            HStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { index in
                    Capsule()
                        .fill(index == step ? accent : theme.textTertiary.opacity(0.35))
                        .frame(width: index == step ? 22 : 7, height: 7)
                }
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        VStack(alignment: .leading, spacing: 18) {
            Spacer(minLength: 8)

            switch step {
            case 0:
                onboardingPage(
                    icon: "sparkles",
                    title: "Perch 内测版",
                    subtitle: controller.commerce.entitlement.subtitle,
                    rows: [
                        ("infinity", "内测期间开放全部功能"),
                        ("keyboard", "可测试应用快捷键、显隐切换和隐藏区"),
                        ("tray.full", "反馈体验问题后会继续打磨正式版")
                    ]
                )
            case 1:
                permissionsPage
                    .id(controller.permissionRefreshToken)
            default:
                onboardingPage(
                    icon: "menubar.rectangle",
                    title: "把分隔线当作隐藏边界",
                    subtitle: "按住 Command 拖动菜单栏图标到 Perch 分隔线左侧，再用开关或快捷键隐藏/显示。",
                    rows: [
                        ("keyboard", "默认隐藏区快捷键：\(controller.effectiveToggleHiddenShortcut.stringValue)"),
                        ("rectangle.on.rectangle", "默认工具栏快捷键：\(controller.effectiveShowPanelShortcut.stringValue)"),
                        ("pin", "内测版可使用情景、置顶、自动化和无限快捷键")
                    ]
                )
            }

            Spacer(minLength: 8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear {
            controller.refreshPermissionStatus()
        }
    }

    private var permissionsPage: some View {
        VStack(alignment: .leading, spacing: 12) {
            pageTitle(icon: "hand.raised", title: "授予必要权限", subtitle: "Perch 需要读取菜单栏窗口信息来识别项目；屏幕录制只用于生成菜单栏快照，不保存屏幕内容。")
            VStack(spacing: 8) {
                permissionRow(
                    title: "辅助功能权限",
                    subtitle: "用于识别菜单栏项目和管理隐藏区",
                    isHealthy: controller.accessibilityTrusted,
                    primaryTitle: "请求授权",
                    primaryAction: controller.requestAccessibilityPermission,
                    secondaryAction: controller.openAccessibilitySettings
                )
                permissionRow(
                    title: "屏幕录制权限",
                    subtitle: "用于读取菜单栏项目图像",
                    isHealthy: controller.screenCaptureTrusted,
                    primaryTitle: "请求授权",
                    primaryAction: controller.requestScreenCapturePermission,
                    secondaryAction: controller.openScreenRecordingSettings
                )
            }
            VStack(alignment: .leading, spacing: 5) {
                Text("正在检测")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(theme.textTertiary)
                Text(controller.appBundlePath)
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(2)
                    .textSelection(.enabled)
            }
            .padding(10)
            .background(theme.rowFill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            HStack(spacing: 10) {
                if !controller.accessibilityTrusted || !controller.screenCaptureTrusted {
                    Button {
                        controller.restart()
                    } label: {
                        Label("授权后重启", systemImage: "power")
                            .font(.system(size: 12.5, weight: .bold))
                    }
                    .buttonStyle(OnboardingSecondaryButtonStyle())
                }
                Button {
                    controller.refreshPermissionStatus()
                } label: {
                    Label("重新检查", systemImage: "arrow.clockwise")
                        .font(.system(size: 12.5, weight: .bold))
                }
                .buttonStyle(OnboardingSecondaryButtonStyle())
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 10) {
            Button {
                controller.completeOnboarding(openPanel: false)
            } label: {
                Text("跳过")
                    .font(.system(size: 12.5, weight: .semibold))
            }
            .buttonStyle(OnboardingSecondaryButtonStyle())

            Spacer()

            if step > 0 {
                Button {
                    step -= 1
                } label: {
                    Text("上一步")
                        .font(.system(size: 12.5, weight: .semibold))
                }
                .buttonStyle(OnboardingSecondaryButtonStyle())
            }

            Button {
                if step < 2 {
                    step += 1
                } else {
                    controller.completeOnboarding(openPanel: true)
                }
            } label: {
                Label(step < 2 ? "继续" : "打开工具栏", systemImage: step < 2 ? "arrow.right" : "rectangle.on.rectangle")
                    .font(.system(size: 12.5, weight: .bold))
            }
            .buttonStyle(OnboardingPrimaryButtonStyle(color: accent))
        }
    }

    private func onboardingPage(icon: String, title: String, subtitle: String, rows: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            pageTitle(icon: icon, title: title, subtitle: subtitle)
            VStack(spacing: 8) {
                ForEach(rows, id: \.1) { item in
                    HStack(spacing: 12) {
                        Image(systemName: item.0)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(accent)
                            .frame(width: 30, height: 30)
                            .background(accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                        Text(item.1)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(theme.text)
                        Spacer()
                    }
                    .padding(10)
                    .background(theme.rowFill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
    }

    private func pageTitle(icon: String, title: String, subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 50, height: 50)
                .background(accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 24, weight: .bold))
                Text(subtitle)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func permissionRow(
        title: String,
        subtitle: String,
        isHealthy: Bool,
        primaryTitle: String,
        primaryAction: @escaping () -> Void,
        secondaryAction: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: isHealthy ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(isHealthy ? Color(hex: 0x30D158) : Color(hex: 0xFF9F0A))
                .frame(width: 32, height: 32)
                .background((isHealthy ? Color(hex: 0x30D158) : Color(hex: 0xFF9F0A)).opacity(0.14), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                Text(subtitle)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(theme.textTertiary)
            }
            Spacer()
            if isHealthy {
                Text("已开启")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(Color(hex: 0x30D158))
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .background(theme.field, in: Capsule())
            } else {
                HStack(spacing: 8) {
                    Button(primaryTitle, action: primaryAction)
                        .font(.system(size: 11.5, weight: .bold))
                        .buttonStyle(.plain)
                        .foregroundStyle(accent)
                        .padding(.horizontal, 10)
                        .frame(height: 28)
                        .background(theme.field, in: Capsule())
                    Button("打开设置", action: secondaryAction)
                        .font(.system(size: 11.5, weight: .bold))
                        .buttonStyle(.plain)
                        .foregroundStyle(theme.textSecondary)
                        .padding(.horizontal, 10)
                        .frame(height: 28)
                        .background(theme.field, in: Capsule())
                }
            }
        }
        .padding(10)
        .background(theme.rowFill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct OnboardingPrimaryButtonStyle: ButtonStyle {
    let color: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .frame(height: 38)
            .background(color.opacity(configuration.isPressed ? 0.72 : 0.95), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

private struct OnboardingSecondaryButtonStyle: ButtonStyle {
    @Environment(\.perchTheme) private var theme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(theme.textSecondary)
            .padding(.horizontal, 14)
            .frame(height: 38)
            .background(theme.field, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

private struct OnboardingBrandMark: View {
    let size: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [Color(hex: 0xA78BFA), Color(hex: 0x6D5DF7)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: size, height: size)
            .overlay {
                Image(systemName: "key.horizontal.fill")
                    .font(.system(size: size * 0.44, weight: .bold))
                    .foregroundStyle(.white)
            }
            .shadow(color: Color(hex: 0x8B5CF6, opacity: 0.35), radius: 10, y: 4)
    }
}
