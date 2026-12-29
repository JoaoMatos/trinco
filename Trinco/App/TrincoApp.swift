import SwiftUI

@main
struct TrincoApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        MenuBarExtra("Trinco", systemImage: delegate.symbol) {
            MenuView(hyperKey: delegate.hyperKey, keepAwake: .shared)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(hyperKey: delegate.hyperKey, keepAwake: .shared)
        }
        .windowResizability(.contentSize)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let hyperKey = HyperKey()
    private var signals: [DispatchSourceSignal] = []

    var symbol: String {
        switch hyperKey.status {
        case .needsPermission, .failed: "exclamationmark.triangle"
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
        hyperKey.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        hyperKey.shutDown()
    }
}
