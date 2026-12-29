import SwiftUI

/// A standard settings window that can also be opened from outside SwiftUI, for example when
/// someone opens Trinco again after hiding its menu bar icon.
@MainActor
final class SettingsWindow {
    private let hyperKey: HyperKey
    private let keepAwake: KeepAwake
    private var window: NSWindow?

    init(hyperKey: HyperKey, keepAwake: KeepAwake) {
        self.hyperKey = hyperKey
        self.keepAwake = keepAwake
    }

    func show() {
        let window = window ?? makeWindow()
        self.window = window
        window.makeKeyAndOrderFront(nil)
        // Menu bar apps are never in front, so the window would open behind others.
        NSApp.activate()
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: SettingsView.width, height: 400),
            styleMask: [.titled, .closable], backing: .buffered, defer: true
        )
        window.title = String(localized: "Trinco Settings")
        window.isReleasedWhenClosed = false

        let view = SettingsView(hyperKey: hyperKey, keepAwake: keepAwake) { [weak self] height in
            self?.fit(height)
        }
        let host = NSHostingView(rootView: view)
        // Automatic sizing can loop forever on Retina displays, where heights may end in half a
        // point, and AppKit then stops the app. `fit` sets whole-point sizes instead.
        host.sizingOptions = []
        window.contentView = host
        window.setContentSize(NSSize(width: SettingsView.width, height: host.fittingSize.height.rounded(.up)))
        window.center()
        return window
    }

    private func fit(_ height: CGFloat) {
        // Wait for the current layout pass to end before starting another.
        DispatchQueue.main.async { [self] in
            guard let window, height > 0 else { return }
            let target = window.frameRect(forContentRect: NSRect(x: 0, y: 0, width: SettingsView.width, height: height.rounded(.up)))
            guard abs(target.height - window.frame.height) >= 1 else { return }
            // Keep the title bar where it is, as System Settings does.
            var frame = window.frame
            frame.origin.y += frame.height - target.height
            frame.size = target.size
            window.setFrame(frame, display: true)
        }
    }
}
