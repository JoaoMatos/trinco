import AppKit
import Observation
import SwiftUI
import TrincoCore

@MainActor @Observable
final class ClipboardWindow: FloatingWindow {
    static let shared = ClipboardWindow(history: .shared)

    let history: ClipboardHistory
    var query = "" { didSet { if query != oldValue { selection = results.first?.id } } }
    var selection: Clip.ID?
    /// The app that was in use, and gets the paste.
    private(set) var target: NSRunningApplication?
    /// Changes every time the window opens, to start again at the top with the keyboard in the search field.
    private(set) var opened = 0
    @ObservationIgnored private let images = NSCache<NSUUID, NSImage>()

    init(history: ClipboardHistory) {
        self.history = history
        super.init(title: String(localized: "Clipboard History"), size: NSSize(width: 760, height: 480))
    }

    override func makeContent() -> AnyView { AnyView(ClipboardView(window: self, history: history)) }

    var results: [Clip] { history.archive.search(query) }
    var selected: Clip? { results.first { $0.id == selection } }

    func toggle() { if isOpen { close() } else { show() } }

    func show() {
        let front = NSWorkspace.shared.frontmostApplication
        target = front == .current ? nil : front
        history.check()
        history.updateAccess()
        query = ""
        selection = results.first?.id
        opened += 1
        present()
    }

    func moveSelection(by step: Int) {
        let results = results
        guard !results.isEmpty else { return }
        let index = results.firstIndex { $0.id == selection } ?? (step > 0 ? -1 : results.count)
        selection = results[min(max(index + step, 0), results.count - 1)].id
    }

    /// Pastes into the app that was in use, like choosing Edit › Paste there.
    func pasteSelected() {
        guard let selected, history.copy(selected) else { return }
        let target = target
        close()
        guard let target, AXIsProcessTrusted() else {
            Toast.show(String(localized: "Copied"), icon: .symbol("checkmark.circle.fill"))
            return
        }
        Task {
            // The keyboard goes back to the other app a moment after the window closes.
            try? await Task.sleep(for: .milliseconds(120))
            guard NSWorkspace.shared.frontmostApplication == target else { return }
            let key = CGKeyCode(KeyName.code(for: "V") ?? 9)
            for isDown in [true, false] {
                let event = CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: isDown)
                event?.flags = .maskCommand
                event?.post(tap: .cgSessionEventTap)
            }
        }
    }

    func copySelected() {
        guard let selected, history.copy(selected) else { return }
        close()
        Toast.show(String(localized: "Copied"), icon: .symbol("checkmark.circle.fill"))
    }

    func deleteSelected() {
        let results = results
        guard let index = results.firstIndex(where: { $0.id == selection }) else { return }
        // Stay in the same place in the list, to clean up several in a row.
        selection = index + 1 < results.count ? results[index + 1].id : index > 0 ? results[index - 1].id : nil
        images.removeObject(forKey: results[index].id as NSUUID)
        history.remove(results[index].id)
    }

    func image(of clip: Clip) -> NSImage? {
        if let image = images.object(forKey: clip.id as NSUUID) { return image }
        guard let data = history.archive.contents(of: clip.id)?.first?[NSPasteboard.PasteboardType.png.rawValue],
              let image = NSImage(data: data) else { return nil }
        images.setObject(image, forKey: clip.id as NSUUID)
        return image
    }
}
