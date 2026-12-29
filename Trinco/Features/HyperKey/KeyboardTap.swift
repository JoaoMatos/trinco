import ApplicationServices
import Foundation
import TrincoCore

enum TapAction: String, CaseIterable, Sendable {
    case escape, capsLock, nothing
}

/// The only code in Trinco that sees keystrokes. It changes events in place and keeps no record of them.
///
/// It runs on its own thread so that a busy interface can never slow down typing.
final class KeyboardTap: @unchecked Sendable {
    private let lock = NSLock()
    // Guarded by `lock`.
    private var handler: HyperKeyEventHandler
    private var tapAction: TapAction

    private let onShortcut: @MainActor @Sendable (Int64) -> Void
    private let onHyperUp: @MainActor @Sendable () -> Void
    private let port: CFMachPort
    private let runLoop: CFRunLoop

    /// Returns nil when macOS refuses, normally because the permission is missing.
    static func start(
        includesShift: Bool, tapAction: TapAction, shortcutKeys: Set<Int64>,
        onShortcut: @escaping @MainActor @Sendable (Int64) -> Void,
        onHyperUp: @escaping @MainActor @Sendable () -> Void
    ) -> KeyboardTap? {
        let events: [CGEventType] = [.keyDown, .keyUp, .flagsChanged]
        let mask = events.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
        let box = Box()
        guard let port = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: { proxy, type, event, context in
                guard let context else { return Unmanaged.passUnretained(event) }
                let box = Unmanaged<Box>.fromOpaque(context).takeUnretainedValue()
                return box.tap?.process(proxy, type, event) ?? Unmanaged.passUnretained(event)
            },
            userInfo: Unmanaged.passUnretained(box).toOpaque()
        ) else { return nil }

        // The thread owns `box`, so it outlives every callback.
        nonisolated(unsafe) var loop: CFRunLoop?
        nonisolated(unsafe) let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, 0)
        let ready = DispatchSemaphore(value: 0)
        let go = DispatchSemaphore(value: 0)
        let thread = Thread {
            loop = CFRunLoopGetCurrent()
            CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
            ready.signal()
            go.wait()
            CFRunLoopRun()
            withExtendedLifetime(box) {}
        }
        thread.name = "Trinco keyboard"
        thread.qualityOfService = .userInteractive
        thread.start()
        ready.wait()
        let tap = KeyboardTap(
            port: port, runLoop: loop!, tapAction: tapAction, onShortcut: onShortcut, onHyperUp: onHyperUp
        )
        tap.configure(includesShift: includesShift, tapAction: tapAction, shortcutKeys: shortcutKeys)
        box.tap = tap
        go.signal()
        return tap
    }

    private init(
        port: CFMachPort, runLoop: CFRunLoop, tapAction: TapAction,
        onShortcut: @escaping @MainActor @Sendable (Int64) -> Void,
        onHyperUp: @escaping @MainActor @Sendable () -> Void
    ) {
        self.port = port
        self.runLoop = runLoop
        self.handler = HyperKeyEventHandler()
        self.tapAction = tapAction
        self.onShortcut = onShortcut
        self.onHyperUp = onHyperUp
    }

    func configure(includesShift: Bool, tapAction: TapAction, shortcutKeys: Set<Int64>) {
        lock.withLock {
            handler.includesShift = includesShift
            handler.shortcutKeys = shortcutKeys
            self.tapAction = tapAction
        }
    }

    /// Forgets held keys, for when a key-up may have been missed.
    func reset(reason: StaticString) {
        lock.withLock { handler.reset() }
        log.notice("held keys forgotten: \(reason, privacy: .public)")
    }

    /// macOS can turn a tap off without telling it. Returns false when it stays off.
    func keepRunning() -> Bool {
        if CGEvent.tapIsEnabled(tap: port) { return true }
        reset(reason: "tap was off")
        CGEvent.tapEnable(tap: port, enable: true)
        return CGEvent.tapIsEnabled(tap: port)
    }

    func stop() {
        CGEvent.tapEnable(tap: port, enable: false)
        CFMachPortInvalidate(port)
        CFRunLoopStop(runLoop)
    }

    private func process(_ proxy: CGEventTapProxy, _ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
        let original = Unmanaged.passUnretained(event)
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            reset(reason: type == .tapDisabledByTimeout ? "tap timed out" : "tap disabled by macOS")
            // Turning the tap back on without permission can freeze the keyboard.
            if AXIsProcessTrusted() { CGEvent.tapEnable(tap: port, enable: true) }
            return original
        }

        let (result, action) = lock.withLock {
            (handler.handle(type, event, at: ProcessInfo.processInfo.systemUptime), tapAction)
        }
        if event.getIntegerValueField(.keyboardEventKeycode) == HyperKeyEventHandler.hyperKeyCode,
           event.getIntegerValueField(.keyboardEventAutorepeat) == 0 {
            log.notice("Caps Lock \(type == .keyDown ? "down" : "up", privacy: .public)")
            if type == .keyUp { DispatchQueue.main.async { [onHyperUp] in onHyperUp() } }
        }
        switch result {
        case .deliver:
            return original
        case .swallow:
            return nil
        case .swallowAndTap:
            perform(action, proxy)
            return nil
        case let .runShortcut(code):
            DispatchQueue.main.async { [onShortcut] in onShortcut(code) }
            return nil
        }
    }

    private func perform(_ action: TapAction, _ proxy: CGEventTapProxy) {
        switch action {
        case .escape:
            for isDown in [true, false] {
                let event = CGEvent(keyboardEventSource: nil, virtualKey: 0x35, keyDown: isDown)
                event?.flags = []
                event?.tapPostEvent(proxy)
            }
        case .capsLock:
            // Talks to a driver, so keep it out of the typing path.
            DispatchQueue.global(qos: .userInteractive).async { CapsLock.toggle() }
        case .nothing:
            break
        }
    }

    private final class Box: @unchecked Sendable {
        var tap: KeyboardTap?
    }
}
