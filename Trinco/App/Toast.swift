import AppKit
import SwiftUI

/// A short message for actions that have no window, so it is clear that they worked. It never takes a click.
@MainActor
enum Toast {
    enum Icon {
        case symbol(String)
        case color(Color)
    }

    private static var panel: NSPanel?
    private static var hiding: Task<Void, Never>?

    static func show(_ title: String, detail: String? = nil, icon: Icon) {
        hiding?.cancel()
        let view = NSHostingView(rootView: ToastView(title: title, detail: detail, icon: icon))
        let size = view.fittingSize
        let panel = panel ?? makePanel()
        self.panel = panel
        panel.contentView = view
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        if let area = screen?.visibleFrame {
            panel.setFrame(NSRect(
                x: (area.midX - size.width / 2).rounded(), y: (area.minY + 70).rounded(),
                width: size.width.rounded(.up), height: size.height.rounded(.up)
            ), display: true)
        }
        panel.alphaValue = 1
        panel.orderFrontRegardless()
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested, userInfo: [
            .announcement: [title, detail].compactMap(\.self).joined(separator: ". "),
            .priority: NSAccessibilityPriorityLevel.high.rawValue,
        ])
        hiding = Task {
            try? await Task.sleep(for: .seconds(detail == nil ? 1.6 : 2.4))
            guard !Task.isCancelled else { return }
            await NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.25
                panel.animator().alphaValue = 0
            }
            if !Task.isCancelled { panel.orderOut(nil) }
        }
    }

    private static func makePanel() -> NSPanel {
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        return panel
    }
}

private struct ToastView: View {
    let title: String
    let detail: String?
    let icon: Toast.Icon

    var body: some View {
        HStack(spacing: 12) {
            switch icon {
            case let .symbol(name):
                Image(systemName: name).font(.title2).foregroundStyle(.secondary)
            case let .color(color):
                Circle().fill(color).stroke(.primary.opacity(0.2)).frame(width: 26, height: 26)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).font(.headline)
                if let detail {
                    Text(verbatim: detail).font(.callout).foregroundStyle(.secondary).lineLimit(2)
                        .frame(maxWidth: 360, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .glassEffect(.regular, in: .rect(cornerRadius: 22, style: .continuous))
        // Room for the shadow of the glass.
        .padding(12)
    }
}
