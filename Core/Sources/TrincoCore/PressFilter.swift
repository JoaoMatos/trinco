import Foundation

/// Two routes can report the same key press: the event tap and macOS's hotkeys. Running a shortcut twice
/// would hide an app and bring it straight back, so only the first report of a press counts.
public struct PressFilter: Sendable {
    public enum Route: String, Sendable {
        case tap, hotkey
    }

    /// How far apart two reports of one press can be. Repeats on the same route are always real presses.
    static let window: TimeInterval = 0.3

    private var last: (key: Int64, route: Route, time: TimeInterval)?

    public init() {}

    public mutating func accepts(_ key: Int64, from route: Route, at time: TimeInterval) -> Bool {
        if let last, last.key == key, last.route != route, time - last.time < Self.window { return false }
        last = (key, route, time)
        return true
    }
}
