import IOKit.hidsystem
import TrincoCore

/// Turns Caps Lock into F18 while Trinco is running. macOS forgets the mapping on restart.
enum KeyRemapper {
    private static var property: CFString { "UserKeyMapping" as CFString }

    static func enable() -> Bool {
        update(KeyMapping.addingHyperKey)
    }

    @discardableResult
    static func disable() -> Bool {
        update(KeyMapping.removingHyperKey)
    }

    private static func update(_ change: ([KeyMapping.Entry]) -> [KeyMapping.Entry]) -> Bool {
        let client = IOHIDEventSystemClientCreateSimpleClient(kCFAllocatorDefault)
        let current = KeyMapping.entries(in: IOHIDEventSystemClientCopyProperty(client, property))
        return IOHIDEventSystemClientSetProperty(client, property, change(current) as CFArray)
    }
}
