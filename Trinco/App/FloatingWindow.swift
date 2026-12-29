import AppKit
import SwiftUI

/// A floating window in the style of Spotlight. It takes the keyboard without bringing Trinco to the front,
/// so the app in use stays in use, and it closes as soon as something else is clicked.
@MainActor
class FloatingWindow: NSObject, NSWindowDelegate {
    // Fixed, for the same reason as in `SettingsWindow`.
    private let size: NSSize
    private let title: String
    private(set) var panel: NSPanel?

    var isOpen: Bool { panel?.isVisible ?? false }

    init(title: String, size: NSSize) {
        self.title = title
        self.size = size
    }

    /// Override to give the window its content.
    func makeContent() -> AnyView { AnyView(EmptyView()) }

    func present() {
        let panel = panel ?? makePanel()
        self.panel = panel
        if !panel.isVisible, let area = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame {
            panel.setFrameOrigin(NSPoint(
                x: (area.midX - size.width / 2).rounded(),
                y: (area.minY + (area.height - size.height) * 0.65).rounded()
            ))
        }
        panel.makeKeyAndOrderFront(nil)
    }

    func close() { panel?.orderOut(nil) }

    func windowDidResignKey(_ notification: Notification) { close() }

    private func makePanel() -> NSPanel {
        let panel = KeyPanel(
            contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: true
        )
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        let view = NSHostingView(rootView: makeContent()
            .frame(width: size.width, height: size.height)
            .glassEffect(.regular, in: shape)
            .clipShape(shape))
        view.sizingOptions = []
        panel.contentView = view
        panel.title = title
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

/// A button in the footer of a floating window, with the keys that do the same.
struct FooterButton: View {
    let title: Text
    let keys: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                title.lineLimit(1)
                Text(verbatim: keys).foregroundStyle(.secondary)
            }
        }
        .buttonStyle(.accessoryBar)
    }
}
