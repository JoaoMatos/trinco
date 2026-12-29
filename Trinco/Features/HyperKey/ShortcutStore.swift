import AppKit
import Observation

/// Something that Hyper plus a key opens: an app, a file or a folder.
struct Shortcut: Codable, Identifiable, Equatable {
    var id = UUID()
    var url: URL
    /// Lets an app be found again after it moves.
    var bundleID: String?
    var key: Int64?
}

@MainActor @Observable
final class ShortcutStore {
    private(set) var items: [Shortcut] {
        didSet {
            defaults.set(try? JSONEncoder().encode(items), forKey: Self.defaultsKey)
            onChange?()
        }
    }
    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var last: (id: Shortcut.ID, shown: Bool, at: Date)?
    private static let defaultsKey = "hyperKey.shortcuts"

    init(defaults: UserDefaults) {
        self.defaults = defaults
        items = defaults.data(forKey: Self.defaultsKey)
            .flatMap { try? JSONDecoder().decode([Shortcut].self, from: $0) } ?? []
    }

    var keys: Set<Int64> { Set(items.compactMap(\.key)) }

    /// Adds an item, or returns the one that already opens the same thing.
    func add(_ url: URL) -> Shortcut.ID {
        if let existing = items.first(where: { $0.url == url }) { return existing.id }
        let new = Shortcut(url: url, bundleID: url.pathExtension == "app" ? Bundle(url: url)?.bundleIdentifier : nil)
        items.append(new)
        return new.id
    }

    func remove(_ id: Shortcut.ID) {
        items.removeAll { $0.id == id }
    }

    func owner(of key: Int64, except id: Shortcut.ID) -> Shortcut? {
        items.first { $0.key == key && $0.id != id }
    }

    func setKey(_ key: Int64?, for id: Shortcut.ID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].key = key
    }

    /// Opens the item, or hides its app when that app is already in front, so one key goes back and forth.
    func run(key: Int64) {
        guard let item = items.first(where: { $0.key == key }) else { return }
        let app = item.bundleID.flatMap { NSRunningApplication.runningApplications(withBundleIdentifier: $0).first }
        if let app, isShowing(app, item) {
            log.notice("shortcut: hide")
            last = (item.id, false, .now)
            app.hide()
        } else {
            log.notice("shortcut: open")
            last = (item.id, true, .now)
            open(item)
        }
    }

    /// Apps take a moment to appear and hide, and until then macOS still reports the old state. For
    /// quick presses in a row, trust what the previous press asked for.
    private func isShowing(_ app: NSRunningApplication, _ item: Shortcut) -> Bool {
        if let last, last.id == item.id, Date.now.timeIntervalSince(last.at) < 0.7 { return last.shown }
        return NSWorkspace.shared.frontmostApplication?.processIdentifier == app.processIdentifier
            && Self.hasVisibleWindow(app)
    }

    /// An app can be in front with every window closed or minimised. Opening it again then brings a
    /// window back, which is more useful than hiding nothing.
    private static func hasVisibleWindow(_ app: NSRunningApplication) -> Bool {
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[CFString: Any]]
        return windows?.contains {
            $0[kCGWindowOwnerPID] as? pid_t == app.processIdentifier && $0[kCGWindowLayer] as? Int == 0
        } ?? true
    }

    func open(_ item: Shortcut) {
        guard let url = location(of: item) else {
            NSSound.beep()
            return
        }
        NSWorkspace.shared.open(url, configuration: NSWorkspace.OpenConfiguration())
    }

    func location(of item: Shortcut) -> URL? {
        if FileManager.default.fileExists(atPath: item.url.path) { return item.url }
        return item.bundleID.flatMap { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) }
    }

    func name(of item: Shortcut) -> String {
        let name = FileManager.default.displayName(atPath: (location(of: item) ?? item.url).path)
        return name.hasSuffix(".app") ? String(name.dropLast(4)) : name
    }

    func icon(of item: Shortcut) -> NSImage {
        // Safari is a link to another volume. Following it avoids the alias arrow on its icon.
        NSWorkspace.shared.icon(forFile: (location(of: item) ?? item.url).resolvingSymlinksInPath().path)
    }
}
