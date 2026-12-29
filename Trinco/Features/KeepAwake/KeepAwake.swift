import Foundation
import IOKit.pwr_mgt
import Observation

enum KeepAwakeDuration: Int, CaseIterable, Sendable {
    case halfHour = 30, oneHour = 60, twoHours = 120, fiveHours = 300, unlimited = 0

    var seconds: TimeInterval? {
        self == .unlimited ? nil : TimeInterval(rawValue * 60)
    }
}

/// Stops the Mac from sleeping when idle, like the `caffeinate` command. Closing the lid still puts it to sleep.
@MainActor @Observable
final class KeepAwake {
    enum Status: Equatable {
        case off, on(until: Date?), failed
    }

    /// Shared because Spotlight actions run outside the menu.
    static let shared = KeepAwake()

    private(set) var status = Status.off

    var isOn: Bool {
        get { if case .on = status { true } else { false } }
        set { if newValue { start() } else { stop() } }
    }
    /// The last one chosen, used again by the next `start()`.
    private(set) var duration: KeepAwakeDuration {
        didSet { UserDefaults.standard.set(duration.rawValue, forKey: "keepAwake.duration") }
    }
    var keepsDisplayOn: Bool {
        didSet {
            UserDefaults.standard.set(keepsDisplayOn, forKey: "keepAwake.display")
            // Swap the assertion without restarting the countdown.
            if case let .on(end) = status { begin(until: end) }
        }
    }

    @ObservationIgnored private var assertion: IOPMAssertionID?
    @ObservationIgnored private var expiry: Timer?

    private init() {
        let defaults = UserDefaults.standard
        duration = (defaults.object(forKey: "keepAwake.duration") as? Int).flatMap(KeepAwakeDuration.init) ?? .unlimited
        keepsDisplayOn = defaults.object(forKey: "keepAwake.display") as? Bool ?? true
    }

    func start(for newDuration: KeepAwakeDuration) {
        duration = newDuration
        start()
    }

    func start() {
        begin(until: duration.seconds.map { Date.now.addingTimeInterval($0) })
    }

    func stop() {
        release()
        status = .off
    }

    private func begin(until end: Date?) {
        release()
        let remaining = end?.timeIntervalSinceNow
        if let remaining, remaining <= 0 {
            status = .off
            return
        }
        let type = keepsDisplayOn ? kIOPMAssertPreventUserIdleDisplaySleep : kIOPMAssertPreventUserIdleSystemSleep
        var id: IOPMAssertionID = 0
        // macOS drops the assertion by itself at the timeout, and also if Trinco stops running.
        let result = IOPMAssertionCreateWithDescription(
            type as CFString, "Trinco: Keep Awake" as CFString, nil, nil, nil,
            remaining ?? 0, kIOPMAssertionTimeoutActionRelease as CFString, &id
        )
        guard result == kIOReturnSuccess else {
            status = .failed
            return
        }
        assertion = id
        status = .on(until: end)
        if let end {
            let timer = Timer(fire: end, interval: 0, repeats: false) { [weak self] _ in
                MainActor.assumeIsolated { self?.stop() }
            }
            RunLoop.main.add(timer, forMode: .common)
            expiry = timer
        }
    }

    private func release() {
        expiry?.invalidate()
        expiry = nil
        if let assertion { IOPMAssertionRelease(assertion) }
        assertion = nil
    }
}
