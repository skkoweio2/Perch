import Carbon
import Foundation

@MainActor
final class PerchShortcutController {
    private static let signature = OSType(
        (UInt32(Character("P").asciiValue!) << 24) |
        (UInt32(Character("S").asciiValue!) << 16) |
        (UInt32(Character("H").asciiValue!) << 8) |
        UInt32(Character("T").asciiValue!)
    )

    private struct Registration {
        let stableKey: String
        let combination: KeyCombination
        let handler: @MainActor () -> Void
        var ref: EventHotKeyRef?
    }

    private var handlerRef: EventHandlerRef?
    private var registrations: [UInt32: Registration] = [:]
    private var nextID: UInt32 = 1

    func replaceAll(_ shortcuts: [String: KeyCombination], handler: @escaping @MainActor (String) -> Void) {
        unregisterAll()
        nextID = 1
        for (stableKey, combination) in shortcuts {
            register(stableKey: stableKey, combination: combination) {
                handler(stableKey)
            }
        }
        Logger.perchShortcut.info("Registered \(self.registrations.count) app shortcuts")
    }

    private func installHandlerIfNeeded() -> Bool {
        guard handlerRef == nil else { return true }
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData in
                guard let event, let userData else { return OSStatus(eventNotHandledErr) }
                let controller = Unmanaged<PerchShortcutController>.fromOpaque(userData).takeUnretainedValue()
                return controller.handle(event)
            },
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &handlerRef
        )
        if status != noErr {
            Logger.perchShortcut.warning("Failed to install app shortcut handler, status \(status)")
            handlerRef = nil
        }
        return status == noErr
    }

    private func register(stableKey: String, combination: KeyCombination, handler: @escaping @MainActor () -> Void) {
        guard installHandlerIfNeeded() else { return }
        let id = nextID
        nextID += 1

        var ref: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(signature: Self.signature, id: id)
        let status = RegisterEventHotKey(
            UInt32(combination.key.rawValue),
            UInt32(combination.modifiers.carbonFlags),
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &ref
        )
        guard status == noErr, let ref else {
            Logger.perchShortcut.warning("Shortcut registration failed for \(stableKey), status \(status)")
            return
        }
        Logger.perchShortcut.info("Registered app shortcut \(stableKey): \(combination.stringValue)")
        registrations[id] = Registration(stableKey: stableKey, combination: combination, handler: handler, ref: ref)
    }

    func unregisterAll() {
        for registration in registrations.values {
            if let ref = registration.ref {
                UnregisterEventHotKey(ref)
            }
        }
        registrations.removeAll()
        if let handlerRef {
            RemoveEventHandler(handlerRef)
            self.handlerRef = nil
        }
    }

    private func handle(_ event: EventRef) -> OSStatus {
        var hotKeyID = EventHotKeyID()
        let status = GetEventParameter(
            event,
            EventParamName(kEventParamDirectObject),
            EventParamType(typeEventHotKeyID),
            nil,
            MemoryLayout<EventHotKeyID>.size,
            nil,
            &hotKeyID
        )
        guard status == noErr,
              hotKeyID.signature == Self.signature,
              let registration = registrations[hotKeyID.id]
        else {
            return OSStatus(eventNotHandledErr)
        }
        Task { @MainActor in
            Logger.perchShortcut.info("Triggered app shortcut \(registration.stableKey): \(registration.combination.stringValue)")
            registration.handler()
        }
        return noErr
    }
}

private extension Logger {
    static let perchShortcut = Logger(category: "PerchShortcut")
}
