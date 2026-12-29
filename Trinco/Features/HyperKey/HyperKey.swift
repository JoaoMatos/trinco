import AppKit
import Carbon.HIToolbox
import Observation
import TrincoCore

/// Turns the Hyper Key on and off, and keeps it healthy while the permission comes and goes.
@MainActor @Observable
final class HyperKey {
    enum Status: Equatable {
        case off, active, needsPermission, failed
        /// The keyboard would not let Caps Lock be changed.
        case refused(keyboard: String)
    }

    private(set) var status = Status.off

    var isEnabled: Bool {
        didSet { save(isEnabled, "hyperKey.enabled"); refresh(); configure() }
    }
    var tapAction: TapAction {
        didSet { save(tapAction.rawValue, "hyperKey.tapAction"); configure() }
    }
    var includesShift: Bool {
        didSet { save(includesShift, "hyperKey.includesShift"); configure() }
    }

    let shortcuts: ShortcutStore
    /// Shortcut keys that macOS would not register, normally because another app owns them.
    private(set) var refusedKeys: Set<Int64> = []
    /// Set while choosing a key, so that pressing one that is in use does not open anything.
    @ObservationIgnored var pausesShortcuts = false {
        didSet { if pausesShortcuts != oldValue { configure() } }
    }

    @ObservationIgnored private lazy var globalShortcuts = GlobalShortcuts { [weak self] in self?.run($0, from: .hotkey) }
    @ObservationIgnored private var tap: KeyboardTap?
    @ObservationIgnored private var presses = PressFilter()
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var ticks = 0
    @ObservationIgnored private var wasSecure = false
    @ObservationIgnored private let keyboards = KeyboardWatcher()

    init(defaults: UserDefaults = .standard) {
        isEnabled = defaults.object(forKey: "hyperKey.enabled") as? Bool ?? true
        includesShift = defaults.object(forKey: "hyperKey.includesShift") as? Bool ?? true
        tapAction = defaults.string(forKey: "hyperKey.tapAction").flatMap(TapAction.init) ?? .nothing
        shortcuts = ShortcutStore(defaults: defaults)
        shortcuts.onChange = { [weak self] in self?.configure() }
    }

    func start() {
        // macOS has no public notification for permission changes, so check now and then.
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        timer.tolerance = 0.5
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.reapply() }
        }
        keyboards.onConnect = { [weak self] in self?.reapply() }
        keyboards.start()
        refresh()
        configure()
    }

    /// Gives Caps Lock back. Called when quitting.
    func shutDown() {
        timer?.invalidate()
        turnOff()
    }

    func requestPermission() {
        // The value of kAXTrustedCheckOptionPrompt, which Swift 6 cannot import safely.
        AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    }

    private func refresh() {
        guard isEnabled else {
            turnOff()
            setStatus(.off)
            return
        }
        // Without permission Caps Lock must keep working normally, so undo the remap too.
        guard AXIsProcessTrusted() else {
            turnOff()
            setStatus(.needsPermission)
            return
        }
        if let tap, !tap.keepRunning() {
            log.error("tap would not turn back on, starting a new one")
            turnOff()
        }
        if let tap {
            globalShortcuts.endForgottenHold()
            // Password fields hide key-ups from us, so Hyper could stay "held" after one. Reset once, when
            // the field is left. Some apps keep this on for hours, and resetting all that time would drop
            // a Hyper key that really is held.
            let isSecure = IsSecureEventInputEnabled()
            if wasSecure != isSecure { log.notice("secure input \(isSecure ? "on, by \(Self.secureInputApp)" : "off", privacy: .public)") }
            if wasSecure && !isSecure { tap.reset(reason: "secure input ended") }
            wasSecure = isSecure
            // Looking at every keyboard costs a few milliseconds, so not on every tick.
            ticks += 1
            if ticks.isMultiple(of: 3) { remap() }
            return
        }
        turnOn()
    }

    private func run(_ key: Int64, from route: PressFilter.Route) {
        guard presses.accepts(key, from: route, at: ProcessInfo.processInfo.systemUptime) else {
            log.notice("shortcut: same press again (\(route.rawValue, privacy: .public)), ignored")
            return
        }
        log.notice("shortcut from \(route.rawValue, privacy: .public)")
        shortcuts.run(key: key)
    }

    private func turnOn() {
        guard let tap = KeyboardTap.start(
            includesShift: includesShift, tapAction: tapAction, shortcutKeys: activeKeys,
            onShortcut: { [weak self] in self?.run($0, from: .tap) },
            // The hotkeys miss the release if secure input ends while Caps Lock is down.
            onHyperUp: { [weak self] in self?.globalShortcuts.endHold() }
        ) else {
            setStatus(.failed)
            return
        }
        self.tap = tap
        CapsLock.turnOff()
        remap()
        globalShortcuts.listenForHyper(true)
    }

    /// Makes sure every keyboard has the mapping, and shows it when one does not.
    private func remap() {
        switch KeyRemapper.apply() {
        case let .applied(changed):
            // Caps Lock may have been left on while it still worked normally.
            if changed {
                log.notice("mapping written to a keyboard")
                CapsLock.turnOff()
            }
            setStatus(.active)
        case let .refused(keyboard):
            setStatus(.refused(keyboard: keyboard))
        }
    }

    private func turnOff() {
        guard let tap else { return }
        globalShortcuts.listenForHyper(false)
        KeyRemapper.remove()
        tap.stop()
        self.tap = nil
    }

    private func reapply() {
        guard let tap else { return }
        tap.reset(reason: "wake or new device")
        remap()
    }

    private func configure() {
        tap?.configure(includesShift: includesShift, tapAction: tapAction, shortcutKeys: activeKeys)
        refusedKeys = globalShortcuts.update(keys: activeKeys, includesShift: includesShift)
    }

    private var activeKeys: Set<Int64> {
        isEnabled && !pausesShortcuts ? shortcuts.keys : []
    }

    private static var secureInputApp: String {
        let session = CGSessionCopyCurrentDictionary() as? [String: Any]
        guard let pid = session?["kCGSSessionSecureInputPID"] as? Int32 else { return "unknown" }
        return NSRunningApplication(processIdentifier: pid)?.localizedName ?? "process \(pid)"
    }

    private func setStatus(_ new: Status) {
        guard status != new else { return }
        status = new
        log.notice("status: \(String(describing: new), privacy: .public)")
    }

    private func save(_ value: Any, _ key: String) {
        UserDefaults.standard.set(value, forKey: key)
    }
}
