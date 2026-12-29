import Carbon.HIToolbox
import TrincoCore

/// Registers Hyper plus a key with macOS, which calls back only for those exact combinations.
///
/// This covers keys that do not come from this Mac's own keyboard, for example over Screen Sharing or
/// from a keyboard with its own Hyper key. For Caps Lock on a connected keyboard, `KeyboardTap` runs the
/// shortcut first and swallows the key, so the app in front never sees it and never plays the alert sound.
///
/// It also stands in for `KeyboardTap` during secure input, which password fields and some terminals turn on
/// and which hides every key from the tap. Caps Lock (F18) is registered as a hotkey of its own, and while
/// it is down the shortcut keys are registered without modifiers.
@MainActor
final class GlobalShortcuts {
    private static let signature: OSType = 0x54524E43 // "TRNC"
    private static let hyperKey = HyperKeyEventHandler.hyperKeyCode
    /// Added to a key code to tell the hotkeys without modifiers apart.
    private static let bareOffset: Int64 = 0x1000
    /// While held, the shortcut keys cannot be typed. This limits the damage if the release is never seen.
    private static let longestHold: TimeInterval = 10

    private let onPress: (Int64) -> Void
    private var handler: EventHandlerRef?
    private var registered: [Int64: EventHotKeyRef] = [:]
    private var includesShift = true
    private var hyper: EventHotKeyRef?
    private var bare: [EventHotKeyRef] = []
    private var lastPress = Date.distantPast

    init(onPress: @escaping (Int64) -> Void) {
        self.onPress = onPress
        let events = [kEventHotKeyPressed, kEventHotKeyReleased].map {
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32($0))
        }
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
            let code = Int64(id.id)
            let isDown = GetEventKind(event) == UInt32(kEventHotKeyPressed)
            MainActor.assumeIsolated { shortcuts.handle(code, isDown: isDown) }
            return noErr
        }, events.count, events, Unmanaged.passUnretained(self).toOpaque(), &handler)
    }

    isolated deinit {
        (Array(registered.values) + bare + [hyper].compactMap(\.self)).forEach { UnregisterEventHotKey($0) }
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
            if let reference = register(key, modifiers: modifiers, id: key) {
                registered[key] = reference
            } else {
                refused.insert(key)
            }
        }
        return refused
    }

    /// Starts or stops listening for Caps Lock itself. Only while it is mapped to F18.
    func listenForHyper(_ isOn: Bool) {
        if isOn, hyper == nil {
            hyper = register(Self.hyperKey, modifiers: 0, id: Self.hyperKey)
            if hyper == nil { log.error("macOS refused the Caps Lock hotkey") }
        } else if !isOn, let hyper {
            endHold()
            UnregisterEventHotKey(hyper)
            self.hyper = nil
        }
    }

    /// Makes the shortcut keys type normally again.
    func endHold() {
        bare.forEach { UnregisterEventHotKey($0) }
        bare = []
    }

    func endForgottenHold() {
        guard !bare.isEmpty, Date.now.timeIntervalSince(lastPress) > Self.longestHold else { return }
        log.notice("hold ended: no release seen")
        endHold()
    }

    private func handle(_ code: Int64, isDown: Bool) {
        if code == Self.hyperKey {
            log.notice("Caps Lock \(isDown ? "down" : "up", privacy: .public) (hotkey)")
            endHold()
            guard isDown else { return }
            lastPress = .now
            bare = registered.keys.compactMap { register($0, modifiers: 0, id: $0 + Self.bareOffset) }
        } else if isDown {
            lastPress = .now
            onPress(code >= Self.bareOffset ? code - Self.bareOffset : code)
        }
    }

    private func register(_ key: Int64, modifiers: Int, id: Int64) -> EventHotKeyRef? {
        var reference: EventHotKeyRef?
        let id = EventHotKeyID(signature: Self.signature, id: UInt32(id))
        let status = RegisterEventHotKey(UInt32(key), UInt32(modifiers), id, GetEventDispatcherTarget(), 0, &reference)
        return status == noErr ? reference : nil
    }
}
