import Carbon.HIToolbox

/// Registers Hyper plus a key with macOS, which calls back only for those exact combinations.
///
/// Because macOS does the matching, shortcuts also work when the keys do not come from this Mac's own
/// keyboard, for example over Screen Sharing or from a keyboard with its own Hyper key.
@MainActor
final class GlobalShortcuts {
    private static let signature: OSType = 0x54524E43 // "TRNC"

    private let onPress: (Int64) -> Void
    private var handler: EventHandlerRef?
    private var registered: [Int64: EventHotKeyRef] = [:]
    private var includesShift = true

    init(onPress: @escaping (Int64) -> Void) {
        self.onPress = onPress
        var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetEventDispatcherTarget(), { _, event, context in
            var id = EventHotKeyID()
            let status = GetEventParameter(
                event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                nil, MemoryLayout<EventHotKeyID>.size, nil, &id
            )
            guard status == noErr, id.signature == GlobalShortcuts.signature, let context else {
                return OSStatus(eventNotHandledErr)
            }
            let shortcuts = Unmanaged<GlobalShortcuts>.fromOpaque(context).takeUnretainedValue()
            let key = Int64(id.id)
            MainActor.assumeIsolated { shortcuts.onPress(key) }
            return noErr
        }, 1, &pressed, Unmanaged.passUnretained(self).toOpaque(), &handler)
    }

    isolated deinit {
        registered.values.forEach { UnregisterEventHotKey($0) }
        if let handler { RemoveEventHandler(handler) }
    }

    /// Makes the registered shortcuts match `keys`. Returns the keys macOS refused.
    @discardableResult
    func update(keys: Set<Int64>, includesShift: Bool) -> Set<Int64> {
        for (key, reference) in registered where !keys.contains(key) || includesShift != self.includesShift {
            UnregisterEventHotKey(reference)
            registered[key] = nil
        }
        self.includesShift = includesShift
        let modifiers = controlKey | optionKey | cmdKey | (includesShift ? shiftKey : 0)
        var refused: Set<Int64> = []
        for key in keys where registered[key] == nil {
            var reference: EventHotKeyRef?
            let id = EventHotKeyID(signature: Self.signature, id: UInt32(key))
            let status = RegisterEventHotKey(UInt32(key), UInt32(modifiers), id, GetEventDispatcherTarget(), 0, &reference)
            if status == noErr, let reference { registered[key] = reference } else { refused.insert(key) }
        }
        return refused
    }
}
