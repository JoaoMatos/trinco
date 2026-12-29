import SwiftUI

enum SettingsPane: Int {
    case shortcuts, general
}

/// A standard Mac settings window: one toolbar button per pane, and the title follows the pane.
/// It can also be opened from outside SwiftUI, for example when someone opens Trinco again after
/// hiding its menu bar icon.
@MainActor
final class SettingsWindow {
    // Fixed on purpose. Sizing a window to SwiftUI content can loop forever on Retina displays,
    // where heights may end in half a point, and AppKit then stops the app. Long panes scroll.
    private static let size = NSSize(width: 480, height: 460)

    private let hyperKey: HyperKey
    private let keepAwake: KeepAwake
    private var window: NSWindow?
    private let tabs = NSTabViewController()

    init(hyperKey: HyperKey, keepAwake: KeepAwake) {
        self.hyperKey = hyperKey
        self.keepAwake = keepAwake
    }

    func show(_ pane: SettingsPane? = nil) {
        let window = window ?? makeWindow()
        self.window = window
        if let pane { tabs.selectedTabViewItemIndex = pane.rawValue }
        window.makeKeyAndOrderFront(nil)
        // Menu bar apps are never in front, so the window would open behind others.
        NSApp.activate()
    }

    private func makeWindow() -> NSWindow {
        tabs.tabStyle = .toolbar
        tabs.addTabViewItem(item(String(localized: "Shortcuts"), "command", ShortcutsPane(hyperKey: hyperKey)))
        tabs.addTabViewItem(item(String(localized: "General"), "gearshape", GeneralPane(hyperKey: hyperKey, keepAwake: keepAwake)))
        let window = NSWindow(contentViewController: tabs)
        window.styleMask = [.titled, .closable]
        window.toolbarStyle = .preference
        window.isReleasedWhenClosed = false
        window.setContentSize(Self.size)
        window.center()
        return window
    }

    private func item(_ title: String, _ symbol: String, _ view: some View) -> NSTabViewItem {
        let controller = NSHostingController(rootView: view.frame(width: Self.size.width, height: Self.size.height))
        controller.sizingOptions = []
        controller.preferredContentSize = Self.size
        controller.title = title
        let item = NSTabViewItem(viewController: controller)
        item.label = title
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: title)
        return item
    }
}
