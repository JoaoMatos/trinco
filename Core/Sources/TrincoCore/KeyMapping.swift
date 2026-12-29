import Foundation

/// Edits the system's key mapping list without disturbing entries that other tools added.
public enum KeyMapping {
    public typealias Entry = [String: UInt64]

    static let source = "HIDKeyboardModifierMappingSrc"
    static let destination = "HIDKeyboardModifierMappingDst"
    static let capsLock: UInt64 = 0x7_0000_0039
    static let f18: UInt64 = 0x7_0000_006D

    public static func addingHyperKey(to entries: [Entry]) -> [Entry] {
        entries.filter { $0[source] != capsLock } + [[source: capsLock, destination: f18]]
    }

    public static func removingHyperKey(from entries: [Entry]) -> [Entry] {
        entries.filter { !($0[source] == capsLock && $0[destination] == f18) }
    }

    /// Finds mapping entries at any depth: macOS 27 may report one list per keyboard instead of a single one.
    public static func entries(in value: Any?) -> [Entry] {
        var found: [Entry] = []
        func visit(_ value: Any?) {
            if let dictionary = value as? [String: Any] {
                if let from = (dictionary[source] as? NSNumber)?.uint64Value,
                   let to = (dictionary[destination] as? NSNumber)?.uint64Value {
                    let entry = [source: from, destination: to]
                    if !found.contains(entry) { found.append(entry) }
                } else {
                    dictionary.values.forEach(visit)
                }
            } else if let array = value as? [Any] {
                array.forEach(visit)
            }
        }
        visit(value)
        return found
    }
}
