import Foundation
import IOKit.hidsystem
import TrincoCore

/// Turns Caps Lock into F18 on every connected keyboard while Trinco is running.
///
/// macOS keeps the mapping in each keyboard, not in one place. A keyboard that connects or wakes up
/// later starts without it, and another app may clear it at any time. So this works per keyboard,
/// reads back what it wrote, and is meant to be called again and again.
enum KeyRemapper {
    enum Result: Equatable {
        /// `changed` is true when at least one keyboard was missing the mapping.
        case applied(changed: Bool)
        case refused(keyboard: String)
    }

    static func apply() -> Result {
        let client = IOHIDEventSystemClientCreateSimpleClient(kCFAllocatorDefault)
        return apply(to: services(client).filter(isKeyboard))
    }

    /// Exposed separately so it can be tried on a device other than a keyboard.
    static func apply(to services: [IOHIDServiceClient]) -> Result {
        var changed = false
        var working = 0
        var refusedBy: String?
        for service in services {
            let current = mapping(of: service)
            let wanted = KeyMapping.addingHyperKey(to: current)
            if Set(current) != Set(wanted) {
                IOHIDServiceClientSetProperty(service, property, wanted as CFArray)
                guard Set(mapping(of: service)) == Set(wanted) else {
                    refusedBy = name(of: service)
                    continue
                }
                changed = true
            }
            working += 1
        }
        // Some virtual devices call themselves keyboards but refuse mappings. Ignore them if a real one works.
        if let refusedBy, working == 0 { return .refused(keyboard: refusedBy) }
        return .applied(changed: changed)
    }

    static func remove() {
        let client = IOHIDEventSystemClientCreateSimpleClient(kCFAllocatorDefault)
        remove(from: services(client))
    }

    static func remove(from services: [IOHIDServiceClient]) {
        for service in services {
            let current = mapping(of: service)
            let wanted = KeyMapping.removingHyperKey(from: current)
            if current.count != wanted.count {
                IOHIDServiceClientSetProperty(service, property, wanted as CFArray)
            }
        }
    }

    private static var property: CFString { "UserKeyMapping" as CFString }

    private static func services(_ client: IOHIDEventSystemClient) -> [IOHIDServiceClient] {
        IOHIDEventSystemClientCopyServices(client) as? [IOHIDServiceClient] ?? []
    }

    private static func isKeyboard(_ service: IOHIDServiceClient) -> Bool {
        IOHIDServiceClientConformsTo(service, UInt32(kHIDPage_GenericDesktop), UInt32(kHIDUsage_GD_Keyboard)) != 0
    }

    private static func mapping(of service: IOHIDServiceClient) -> [KeyMapping.Entry] {
        KeyMapping.entries(in: IOHIDServiceClientCopyProperty(service, property))
    }

    private static func name(of service: IOHIDServiceClient) -> String {
        IOHIDServiceClientCopyProperty(service, kIOHIDProductKey as CFString) as? String ?? "keyboard"
    }
}
