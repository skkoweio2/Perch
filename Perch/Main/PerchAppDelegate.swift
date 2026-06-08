import AppKit

@MainActor
final class PerchAppDelegate: NSObject, NSApplicationDelegate {
    private let menuBarController = PerchMenuBarController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        hideApplicationMenu()
        menuBarController.install()
    }

    func applicationWillTerminate(_ notification: Notification) {
        menuBarController.restore()
    }

    private func hideApplicationMenu() {
        guard let mainMenu = NSApp.mainMenu else { return }
        for item in mainMenu.items {
            item.isHidden = true
        }
    }
}
