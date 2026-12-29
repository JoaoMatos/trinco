import CoreGraphics
import Foundation

/// Applies `HyperKeyMachine` decisions to real keyboard events.
public struct HyperKeyEventHandler: Sendable {
    /// Caps Lock is remapped to F18, which almost no keyboard has.
    public static let hyperKeyCode: Int64 = 0x4F

    public enum Result {
        case deliver
        case swallow
        case swallowAndTap
        case runShortcut(code: Int64)
    }

    public var includesShift: Bool
    public var shortcutKeys: Set<Int64> {
        get { machine.shortcutKeys }
        set { machine.shortcutKeys = newValue }
    }
    private var machine = HyperKeyMachine()

    public init(includesShift: Bool = true) {
        self.includesShift = includesShift
    }

    public mutating func handle(_ type: CGEventType, _ event: CGEvent, at time: TimeInterval) -> Result {
        guard let input = Self.input(for: type, event) else { return .deliver }
        switch machine.handle(input, at: time) {
        case .pass:
            return .deliver
        case .addModifiers:
            event.flags.formUnion(Self.modifiers(includingShift: includesShift))
            return .deliver
        case .swallow:
            return .swallow
        case .swallowAndTap:
            return .swallowAndTap
        case let .runShortcut(code):
            return .runShortcut(code: code)
        }
    }

    public mutating func reset() {
        machine.reset()
    }

    private static func input(for type: CGEventType, _ event: CGEvent) -> HyperKeyMachine.Input? {
        let code = event.getIntegerValueField(.keyboardEventKeycode)
        switch type {
        case .keyDown where code == hyperKeyCode:
            return .hyperDown
        case .keyUp where code == hyperKeyCode:
            return .hyperUp
        case .keyDown:
            return .keyDown(code: code, isRepeat: event.getIntegerValueField(.keyboardEventAutorepeat) != 0)
        case .keyUp:
            return .keyUp(code: code)
        case .flagsChanged:
            return .modifierChanged
        default:
            return nil
        }
    }

    public static func modifiers(includingShift: Bool) -> CGEventFlags {
        // The second value of each pair is the "left-hand key" bit (NX_DEVICEL…KEYMASK).
        // Some apps look at it instead of the generic flag.
        var flags: CGEventFlags = [
            .maskControl, CGEventFlags(rawValue: 0x01),
            .maskAlternate, CGEventFlags(rawValue: 0x20),
            .maskCommand, CGEventFlags(rawValue: 0x08),
        ]
        if includingShift {
            flags.formUnion([.maskShift, CGEventFlags(rawValue: 0x02)])
        }
        return flags
    }
}
