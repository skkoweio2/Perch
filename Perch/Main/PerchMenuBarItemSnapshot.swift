import AppKit

struct PerchMenuBarItemSnapshot: Identifiable, Hashable {
    enum Section: String {
        case hidden
        case visible
    }

    let id: CGWindowID
    let windowID: CGWindowID
    let stableKey: String
    let title: String
    let subtitle: String
    let bundleIdentifier: String
    let processIdentifier: pid_t
    let frame: CGRect
    let section: Section
    let appIcon: NSImage?
    let nativeImage: NSImage?

    static func snapshots(spacerWindowID: CGWindowID?) -> [PerchMenuBarItemSnapshot] {
        guard let spacerWindowID else { return [] }
        guard let spacerFrame = Bridging.getWindowFrame(for: spacerWindowID) else { return [] }

        return MenuBarItem
            .getMenuBarItems(onScreenOnly: false, activeSpaceOnly: true)
            .filter { item in
                item.windowID != spacerWindowID &&
                    item.owningApplication?.bundleIdentifier != Bundle.main.bundleIdentifier
            }
            .map { item in
                let bundleID = item.owningApplication?.bundleIdentifier ?? item.info.namespace.rawValue
                let stableKey = "\(bundleID)|\(item.displayName)"
                let nativeImage = captureNativeImage(windowID: item.windowID, frame: item.frame)
                return PerchMenuBarItemSnapshot(
                    id: item.windowID,
                    windowID: item.windowID,
                    stableKey: stableKey,
                    title: item.displayName,
                    subtitle: bundleID,
                    bundleIdentifier: bundleID,
                    processIdentifier: item.ownerPID,
                    frame: item.frame,
                    section: item.frame.maxX <= spacerFrame.minX ? .hidden : .visible,
                    appIcon: item.owningApplication?.icon,
                    nativeImage: nativeImage
                )
            }
            .sorted { lhs, rhs in
                return lhs.frame.minX < rhs.frame.minX
            }
    }

    private static func captureNativeImage(windowID: CGWindowID, frame: CGRect) -> NSImage? {
        guard let cgImage = ScreenCapture.captureWindow(windowID, option: [.boundsIgnoreFraming, .bestResolution]) else {
            return nil
        }

        let targetHeight = max(18, min(NSStatusBar.system.thickness, frame.height))
        let targetWidth = max(18, frame.width * targetHeight / max(1, frame.height))
        return NSImage(cgImage: cgImage, size: NSSize(width: targetWidth, height: targetHeight))
    }
}
