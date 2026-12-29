import Foundation

/// Decides what happens to each key event. Pure logic: no system calls, nothing is stored or logged
/// beyond the key codes that are physically held down right now.
public struct HyperKeyMachine: Sendable {
    public enum Input: Equatable, Sendable {
        case hyperDown
        case hyperUp
        case keyDown(code: Int64, isRepeat: Bool)
        case keyUp(code: Int64)
        case modifierChanged
    }

    public enum Output: Equatable, Sendable {
        case pass
        case swallow
        case addModifiers
        /// Swallow the event and perform the "tapped alone" action.
        case swallowAndTap
        /// Swallow the event and run the shortcut assigned to this key.
        case runShortcut(code: Int64)
    }

    /// Longest press that still counts as a tap.
    public static let tapWindow: TimeInterval = 0.25

    /// Keys that run a shortcut when pressed with Hyper. Apps never see them.
    public var shortcutKeys: Set<Int64> = []

    private var heldSince: TimeInterval?
    private var usedWithOtherKey = false
    /// Keys pressed while Hyper was held. Their key-up gets the same modifiers, even if Hyper is
    /// released first, so apps always see a matching pair.
    private var hyperKeys: Set<Int64> = []
    /// Shortcut keys still held down, whose repeats and key-up must be swallowed too.
    private var runningKeys: Set<Int64> = []

    public init() {}

    public var isHeld: Bool { heldSince != nil }

    public mutating func handle(_ input: Input, at time: TimeInterval) -> Output {
        switch input {
        case .hyperDown:
            if heldSince == nil {
                heldSince = time
                usedWithOtherKey = false
            }
            return .swallow

        case .hyperUp:
            defer { heldSince = nil }
            guard let heldSince, !usedWithOtherKey, time - heldSince <= Self.tapWindow else {
                return .swallow
            }
            return .swallowAndTap

        case let .keyDown(code, isRepeat):
            if isRepeat {
                if runningKeys.contains(code) { return .swallow }
                // A key that was already down before Hyper keeps repeating as itself.
                return hyperKeys.contains(code) ? .addModifiers : .pass
            }
            runningKeys.remove(code)
            guard isHeld else {
                hyperKeys.remove(code)
                return .pass
            }
            usedWithOtherKey = true
            if shortcutKeys.contains(code) {
                runningKeys.insert(code)
                return .runShortcut(code: code)
            }
            hyperKeys.insert(code)
            return .addModifiers

        case let .keyUp(code):
            if runningKeys.remove(code) != nil { return .swallow }
            return hyperKeys.remove(code) != nil ? .addModifiers : .pass

        case .modifierChanged:
            if isHeld { usedWithOtherKey = true }
            return .pass
        }
    }

    /// Forgets held keys. Shortcuts stay.
    public mutating func reset() {
        let shortcutKeys = shortcutKeys
        self = HyperKeyMachine()
        self.shortcutKeys = shortcutKeys
    }
}
