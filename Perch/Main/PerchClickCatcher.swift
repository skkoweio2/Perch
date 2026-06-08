import AppKit
import SwiftUI

struct PerchClickCatcher: NSViewRepresentable {
    var onClick: (CGMouseButton) -> Void

    func makeNSView(context: Context) -> ClickView {
        let view = ClickView()
        view.onClick = onClick
        return view
    }

    func updateNSView(_ nsView: ClickView, context: Context) {
        nsView.onClick = onClick
    }

    final class ClickView: NSView {
        var onClick: ((CGMouseButton) -> Void)?

        override func mouseDown(with event: NSEvent) {
        }

        override func mouseUp(with event: NSEvent) {
            onClick?(.left)
        }

        override func rightMouseDown(with event: NSEvent) {
            onClick?(.right)
        }
    }
}
