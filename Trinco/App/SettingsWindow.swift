import SwiftUI

/// A standard settings window that can also be opened from outside SwiftUI, for example when
/// someone opens Trinco again after hiding its menu bar icon.
@MainActor
final class SettingsWindow {
    private let content: () -> SettingsView
    private var window: NSWindow?

    init(content: @escaping () -> SettingsView) {
        self.content = content
    }

    func show() {
        let window = window ?? makeWindow()
        self.window = window
        window.makeKeyAndOrderFront(nil)
        // Menu bar apps are never in front, so the window would open behind others.
        NSApp.activate()
    }

    private func makeWindow() -> NSWindow {
        let controller = NSHostingController(rootView: content())
        controller.sizingOptions = .preferredContentSize
        let window = NSWindow(contentViewController: controller)
        window.title = String(localized: "Trinco Settings")
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }
}
