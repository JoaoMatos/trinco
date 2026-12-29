import SwiftUI

@main
struct TrincoApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        MenuBarExtra("Trinco", systemImage: delegate.symbol) {
            PanelView(hyperKey: delegate.hyperKey, keepAwake: .shared, showSettings: delegate.settings.show)
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let hyperKey = HyperKey()
    private(set) lazy var settings = SettingsWindow(hyperKey: hyperKey, keepAwake: .shared)
    private var signals: [DispatchSourceSignal] = []

    var symbol: String {
        switch hyperKey.status {
        case .needsPermission, .failed, .refused: "exclamationmark.triangle"
        case _ where KeepAwake.shared.isOn: "cup.and.saucer.fill"
        case .active: "capslock.fill"
        case .off: "capslock"
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Quit cleanly when asked from outside, so Caps Lock is always given back.
        signals = [SIGTERM, SIGINT].map { number in
            signal(number, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: number, queue: .main)
            source.setEventHandler { NSApp.terminate(nil) }
            source.resume()
            return source
        }
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        log.notice("started, build \(build, privacy: .public)")
        hyperKey.start()
        ClipboardHistory.shared.start()
        // Without this, a first launch would show nothing but a small icon.
        if hyperKey.status == .needsPermission { settings.show(.general) }
    }

    /// Opening Trinco again is the way in when its menu bar icon is hidden.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        settings.show()
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        hyperKey.shutDown()
    }
}
