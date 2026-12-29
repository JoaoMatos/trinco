import IOKit
import IOKit.hidsystem

/// Reads and changes the real Caps Lock state, which the remapped key can no longer reach.
enum CapsLock {
    static func toggle() {
        withConnection { connection in
            var isOn = false
            guard IOHIDGetModifierLockState(connection, Int32(kIOHIDCapsLockState), &isOn) == KERN_SUCCESS else { return }
            IOHIDSetModifierLockState(connection, Int32(kIOHIDCapsLockState), !isOn)
        }
    }

    static func turnOff() {
        withConnection { IOHIDSetModifierLockState($0, Int32(kIOHIDCapsLockState), false) }
    }

    private static func withConnection(_ body: (io_connect_t) -> Void) {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching(kIOHIDSystemClass))
        guard service != 0 else { return }
        defer { IOObjectRelease(service) }
        var connection: io_connect_t = 0
        guard IOServiceOpen(service, mach_task_self_, UInt32(kIOHIDParamConnectType), &connection) == KERN_SUCCESS else { return }
        defer { IOServiceClose(connection) }
        body(connection)
    }
}
