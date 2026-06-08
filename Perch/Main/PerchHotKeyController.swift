import Carbon
import Foundation

final class PerchHotKeyController {
    private static let signature = OSType(
        (UInt32(Character("P").asciiValue!) << 24) |
        (UInt32(Character("E").asciiValue!) << 16) |
        (UInt32(Character("R").asciiValue!) << 8) |
        UInt32(Character("C").asciiValue!)
    )

    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?
    private let action: @MainActor () -> Void
    private let id: UInt32
    private var shortcut: KeyCombination

    init(id: UInt32 = 1, shortcut: KeyCombination = KeyCombination(key: .space, modifiers: [.control, .option, .command]), action: @escaping @MainActor () -> Void) {
        self.id = id
        self.shortcut = shortcut
        self.action = action
    }

    deinit {
        unregister()
    }

    @discardableResult
    func register() -> Bool {
        guard hotKeyRef == nil, handlerRef == nil else { return true }

        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let selfPointer = Unmanaged.passUnretained(self).toOpaque()

        let handlerStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData in
                guard let userData else { return OSStatus(eventNotHandledErr) }
                let controller = Unmanaged<PerchHotKeyController>.fromOpaque(userData).takeUnretainedValue()
                guard controller.matches(event: event) else { return OSStatus(eventNotHandledErr) }
                Task { @MainActor in
                    controller.action()
                }
                return noErr
            },
            1,
            &eventType,
            selfPointer,
            &handlerRef
        )

        guard handlerStatus == noErr else {
            Logger.perchHotKey.warning("Failed to install hotkey handler for id \(self.id), status \(handlerStatus)")
            handlerRef = nil
            return false
        }

        let hotKeyID = EventHotKeyID(signature: Self.signature, id: id)
        let status = RegisterEventHotKey(
            UInt32(shortcut.key.rawValue),
            UInt32(shortcut.modifiers.carbonFlags),
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )

        if status != noErr {
            Logger.perchHotKey.warning("Failed to register hotkey id \(self.id), status \(status)")
            unregister()
            return false
        }
        Logger.perchHotKey.info("Registered hotkey id \(self.id): \(self.shortcut.stringValue)")
        return true
    }

    func unregister() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }

        if let handlerRef {
            RemoveEventHandler(handlerRef)
            self.handlerRef = nil
        }
    }

    func setShortcut(_ shortcut: KeyCombination) {
        self.shortcut = shortcut
        if hotKeyRef != nil || handlerRef != nil {
            unregister()
            register()
        }
    }

    private func matches(event: EventRef?) -> Bool {
        guard let event else { return false }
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
        guard status == noErr else { return false }
        return hotKeyID.signature == Self.signature && hotKeyID.id == id
    }
}

private extension Logger {
    static let perchHotKey = Logger(category: "PerchHotKey")
}
