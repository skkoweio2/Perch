import AppKit

struct PerchAppShortcutItem: Identifiable, Hashable {
    let stableKey: String
    let title: String
    let bundleIdentifier: String
    let icon: NSImage?

    var id: String { stableKey }
}
