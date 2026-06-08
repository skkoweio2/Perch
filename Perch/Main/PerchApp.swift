import AppKit

@main
@MainActor
enum PerchApplication {
    private static let appDelegate = PerchAppDelegate()

    static func main() {
        let app = NSApplication.shared
        app.delegate = appDelegate
        app.run()
    }
}
