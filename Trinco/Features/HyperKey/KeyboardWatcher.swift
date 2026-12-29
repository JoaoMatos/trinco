import Foundation
import IOKit
import IOKit.hid

/// Reports when an input device is connected, because a new keyboard may start without the remap.
/// It never opens the device, so it cannot read from it.
@MainActor
final class KeyboardWatcher {
    var onConnect: (() -> Void)?
    private var port: IONotificationPortRef?
    private var iterator: io_iterator_t = 0
    private var pending: Task<Void, Never>?

    func start() {
        guard port == nil, let port = IONotificationPortCreate(kIOMainPortDefault) else { return }
        self.port = port
        IONotificationPortSetDispatchQueue(port, .main)
        IOServiceAddMatchingNotification(
            port, kIOFirstMatchNotification, IOServiceMatching(kIOHIDDeviceKey),
            { context, iterator in
                guard let context else { return }
                let watcher = Unmanaged<KeyboardWatcher>.fromOpaque(context).takeUnretainedValue()
                MainActor.assumeIsolated {
                    watcher.drain(iterator)
                    watcher.scheduleCallback()
                }
            },
            Unmanaged.passUnretained(self).toOpaque(), &iterator
        )
        // The notification only fires again once the devices already present have been read.
        drain(iterator)
    }

    private func drain(_ iterator: io_iterator_t) {
        while case let service = IOIteratorNext(iterator), service != 0 {
            IOObjectRelease(service)
        }
    }

    private func scheduleCallback() {
        pending?.cancel()
        pending = Task {
            try? await Task.sleep(for: .seconds(1))
            if !Task.isCancelled { onConnect?() }
        }
    }
}
