import SwiftUI

@main
struct TrincoApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        MenuBarExtra("Trinco", systemImage: delegate.symbol) {
            MenuView(hyperKey: delegate.hyperKey)
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let hyperKey = HyperKey()
    private var signals: [DispatchSourceSignal] = []

    var symbol: String {
        switch hyperKey.status {
        case .active: "capslock.fill"
        case .off: "capslock"
        case .needsPermission, .failed: "exclamationmark.triangle"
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
