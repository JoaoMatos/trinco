import AppKit
import Observation
import TrincoCore

/// Remembers what was copied, only after it has been turned on. Everything stays on this Mac.
@MainActor @Observable
final class ClipboardHistory {
    static let shared = ClipboardHistory()
    static let choicesOfDays = [1, 7, 30]

    private(set) var isOn: Bool
    var days: Int { didSet { defaults.set(days, forKey: "clipboard.days"); expire() } }
    private(set) var archive: ClipArchive
    /// macOS can stop apps from reading the clipboard. Then nothing would be recorded, without any message.
    private(set) var isBlocked = false

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let pasteboard: NSPasteboard
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var lastChange = 0
    @ObservationIgnored private var ticks = 0

    init(defaults: UserDefaults = .standard, pasteboard: NSPasteboard = .general, folder: URL? = nil) {
        self.defaults = defaults
        self.pasteboard = pasteboard
        isOn = defaults.bool(forKey: "clipboard.enabled")
        days = defaults.object(forKey: "clipboard.days") as? Int ?? 7
        archive = ClipArchive(folder: folder ?? .applicationSupportDirectory
            .appending(path: Bundle.main.bundleIdentifier ?? "Trinco").appending(path: "Clipboard"))
    }

    /// Continues after a restart, if it was on.
    func start() {
        guard isOn, timer == nil else { return }
        expire()
        lastChange = pasteboard.changeCount
        // macOS does not announce copies. Comparing one number twice a second costs next to nothing.
        let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.check() }
        }
        timer.tolerance = 0.2
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        updateAccess()
    }

    func turnOn() {
        isOn = true
        defaults.set(true, forKey: "clipboard.enabled")
        start()
    }

    /// Also deletes the history: nobody expects copies to stay behind after turning this off.
    func turnOff() {
        isOn = false
        defaults.set(false, forKey: "clipboard.enabled")
        timer?.invalidate()
        timer = nil
        archive.clear()
    }

    func clear() { archive.clear() }
    func remove(_ id: Clip.ID) { archive.remove(id) }

    /// Puts something from the history back on the clipboard.
    func copy(_ clip: Clip) -> Bool {
        guard let contents = archive.contents(of: clip.id) else { return false }
        pasteboard.clearContents()
        return pasteboard.writeObjects(contents.map { types in
            let item = NSPasteboardItem()
            for (type, data) in types { item.setData(data, forType: .init(type)) }
            return item
        })
    }

    func updateAccess() {
        isBlocked = pasteboard.accessBehavior == .ask || pasteboard.accessBehavior == .alwaysDeny
    }

    func check() {
        guard isOn else { return }
        ticks += 1
        if ticks.isMultiple(of: 1200) { expire() }
        guard pasteboard.changeCount != lastChange else { return }
        lastChange = pasteboard.changeCount
        updateAccess()
        // Reading now would show a question from macOS after every copy.
        guard !isBlocked else { return }
        record(from: NSWorkspace.shared.frontmostApplication)
    }

    private func record(from app: NSRunningApplication?) {
        let types = Set((pasteboard.types ?? []).map(\.rawValue))
        guard types.isDisjoint(with: Self.privateMarks), !Self.passwordApps.contains(app?.bundleIdentifier ?? "") else { return }
        guard let (kind, text, contents) = read() else { return }
        guard contents.reduce(0, { $0 + $1.values.reduce(0) { $0 + $1.count } }) <= Self.largest else { return }
        do {
            try archive.add(kind, text: text, contents: contents, appName: app?.localizedName, appPath: app?.bundleURL?.path)
        } catch {
            log.error("clipboard: could not save (\(error.localizedDescription, privacy: .public))")
        }
    }

    private func read() -> (Clip.Kind, String, ClipContents)? {
        let items = pasteboard.pasteboardItems ?? []
        let files = items.compactMap { $0.string(forType: .fileURL).flatMap(URL.init(string:)) }
        if !files.isEmpty {
            return (.files, files.map(\.path).joined(separator: "\n"), files.map { [NSPasteboard.PasteboardType.fileURL.rawValue: $0.dataRepresentation] })
        }
        let text = items.compactMap { $0.string(forType: .string) }.joined(separator: "\n")
        if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            // Keep the formatting too, so pasting gives the same result as the first time.
            var types = [NSPasteboard.PasteboardType.string.rawValue: Data(text.utf8)]
            if items.count == 1 {
                for type in [NSPasteboard.PasteboardType.rtf, .html] { types[type.rawValue] = items[0].data(forType: type) }
            }
            return (.text, text, [types])
        }
        if let item = items.first, let png = item.data(forType: .png) ?? item.data(forType: .tiff)
            .flatMap({ NSBitmapImageRep(data: $0)?.representation(using: .png, properties: [:]) }) {
            return (.image, "", [[NSPasteboard.PasteboardType.png.rawValue: png]])
        }
        return nil
    }

    private func expire() {
        archive.removeAll(before: .now.addingTimeInterval(-Double(days) * 86400))
    }

    private static let largest = 20_000_000
    /// How apps mark passwords and other things that must not be kept. See nspasteboard.org.
    private static let privateMarks: Set<String> = [
        "org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType", "org.nspasteboard.AutoGeneratedType",
        "com.agilebits.onepassword",
    ]
    /// In case one of these forgets the mark.
    private static let passwordApps: Set<String> = [
        "com.apple.Passwords", "com.apple.keychainaccess", "com.1password.1password", "com.agilebits.onepassword7",
        "com.bitwarden.desktop", "org.keepassxc.keepassxc", "com.dashlane.dashlanephonefinal", "me.proton.pass.electron",
    ]
}
