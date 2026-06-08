import SwiftUI

enum PerchMaterial {
    static func panel() -> some View {
        VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
    }

    static func menu() -> some View {
        VisualEffectView(material: .menu, blendingMode: .behindWindow)
    }

    static func popover() -> some View {
        VisualEffectView(material: .popover, blendingMode: .behindWindow)
    }
}

struct VibrancyPanel<Content: View>: View {
    @Environment(\.perchTheme) private var theme
    let content: Content

    init(@ViewBuilder _ content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .background(PerchMaterial.panel())
            .background(theme.panel)
            .overlay(
                RoundedRectangle(cornerRadius: PerchTokens.Radius.panel, style: .continuous)
                    .strokeBorder(theme.panelBorder, lineWidth: 0.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: PerchTokens.Radius.panel, style: .continuous))
            .perchShadow(PerchTokens.Shadows.panel)
    }
}

struct GroupCard<Content: View>: View {
    @Environment(\.perchTheme) private var theme
    var padding: CGFloat = PerchTokens.Space.m
    let content: Content

    init(padding: CGFloat = PerchTokens.Space.m, @ViewBuilder _ content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .background(theme.card)
            .overlay(
                RoundedRectangle(cornerRadius: PerchTokens.Radius.card, style: .continuous)
                    .strokeBorder(theme.cardBorder, lineWidth: 0.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: PerchTokens.Radius.card, style: .continuous))
    }
}
