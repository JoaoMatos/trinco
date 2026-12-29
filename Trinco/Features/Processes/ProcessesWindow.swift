import AppKit
import SwiftUI

/// A floating window in the style of Spotlight. It takes the keyboard without bringing Trinco to the front,
/// and closes as soon as something else is clicked.
@MainActor
final class ProcessesWindow: NSObject, NSWindowDelegate {
    static let shared = ProcessesWindow()
    // Fixed, for the same reason as in `SettingsWindow`.
    static let size = NSSize(width: 620, height: 440)

    let list = ProcessList()
    private(set) var panel: NSPanel?

    /// The same shortcut opens and closes it. The other one switches between processes and ports.
    func toggle(_ mode: ProcessList.Mode) {
        if let panel, panel.isVisible, list.mode == mode { close() } else { show(mode) }
    }

    func show(_ mode: ProcessList.Mode) {
        if let panel, panel.isVisible {
            list.mode = mode
            panel.makeKeyAndOrderFront(nil)
            return
        }
        let panel = panel ?? makePanel()
        self.panel = panel
        list.start(mode)
        if let area = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame {
            panel.setFrameOrigin(NSPoint(
                x: (area.midX - Self.size.width / 2).rounded(),
                y: (area.minY + (area.height - Self.size.height) * 0.65).rounded()
            ))
        }
        panel.makeKeyAndOrderFront(nil)
    }

    func close() {
        list.stop()
        panel?.orderOut(nil)
    }

    func windowDidResignKey(_ notification: Notification) { close() }

    private func makePanel() -> NSPanel {
        let panel = KeyPanel(
            contentRect: NSRect(origin: .zero, size: Self.size), styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: true
        )
        let view = NSHostingView(rootView: ProcessesView(list: list, close: { [weak self] in self?.close() }))
        view.sizingOptions = []
        panel.contentView = view
        panel.title = String(localized: "Processes")
        panel.level = .floating
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.isMovableByWindowBackground = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.delegate = self
        return panel
    }

    private final class KeyPanel: NSPanel {
        // Windows without a title bar refuse the keyboard by default.
        override var canBecomeKey: Bool { true }
    }
}
