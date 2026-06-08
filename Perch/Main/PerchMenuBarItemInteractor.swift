import AppKit

@MainActor
final class PerchMenuBarItemInteractor {
    static let shared = PerchMenuBarItemInteractor()

    private init() {}

    func invoke(windowID: CGWindowID, button: CGMouseButton) {
        guard let frame = Bridging.getWindowFrame(for: windowID) else { return }
        let system = AXUIElementCreateSystemWide()
        var element: AXUIElement?
        guard AXUIElementCopyElementAtPosition(system, Float(frame.midX), Float(frame.midY), &element) == .success,
              let element
        else { return }

        let action = button == .right ? kAXShowMenuAction : kAXPressAction
        AXUIElementPerformAction(element, action as CFString)
    }
}
