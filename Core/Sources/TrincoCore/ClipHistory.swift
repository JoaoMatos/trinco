import CryptoKit
import Foundation

/// One thing that was copied. What to paste is kept apart, in `ClipArchive`, because it can be large.
public struct Clip: Codable, Identifiable, Sendable, Equatable {
    public enum Kind: String, Codable, Sendable { case text, image, files }

    public let id: UUID
    public var date: Date
    public let kind: Kind
    /// The text, or the paths of the files. Shortened when very long: only for showing and searching.
    public let text: String
    /// The app it came from.
    public var appName: String?
    public var appPath: String?
    let fingerprint: String

    public static let longestText = 10_000
}

/// What goes back on the clipboard: for each item, its data by type.
public typealias ClipContents = [[String: Data]]

/// The list of copied things, newest first, and its files on disk.
public struct ClipArchive: Sendable {
    public private(set) var clips: [Clip] = []
    public static let limit = 300
    private let folder: URL

    public init(folder: URL) {
        self.folder = folder
        clips = (try? JSONDecoder().decode([Clip].self, from: Data(contentsOf: index))) ?? []
    }

    /// Copying the same thing again moves it to the top instead of listing it twice.
    public mutating func add(
        _ kind: Clip.Kind, text: String, contents: ClipContents, appName: String?, appPath: String?, at date: Date = .now
    ) throws {
        let fingerprint = Self.fingerprint(kind, text, contents)
        let existing = clips.firstIndex { $0.fingerprint == fingerprint }.map { clips.remove(at: $0) }
        var clip = Clip(
            id: existing?.id ?? UUID(), date: date, kind: kind, text: String(text.prefix(Clip.longestText)),
            appName: appName, appPath: appPath, fingerprint: fingerprint
        )
        if let existing {
            // Pasting from the history copies it again, from whichever app is in front. Keep the real origin.
            clip.appName = existing.appName
            clip.appPath = existing.appPath
        }
        try prepareFolder()
        try write(PropertyListEncoder().encode(contents), to: file(clip.id))
        clips.insert(clip, at: 0)
        for old in clips.dropFirst(Self.limit) { try? FileManager.default.removeItem(at: file(old.id)) }
        clips = Array(clips.prefix(Self.limit))
        try save()
    }

    public func contents(of id: Clip.ID) -> ClipContents? {
        (try? Data(contentsOf: file(id))).flatMap { try? PropertyListDecoder().decode(ClipContents.self, from: $0) }
    }

    public mutating func remove(_ id: Clip.ID) {
        clips.removeAll { $0.id == id }
        try? FileManager.default.removeItem(at: file(id))
        try? save()
    }

    public mutating func removeAll(before date: Date) {
        let old = clips.filter { $0.date < date }
        guard !old.isEmpty else { return }
        clips.removeAll { $0.date < date }
        old.forEach { try? FileManager.default.removeItem(at: file($0.id)) }
        try? save()
    }

    public mutating func clear() {
        clips = []
        try? FileManager.default.removeItem(at: folder)
    }

    public func search(_ query: String) -> [Clip] {
        let query = query.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return clips }
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        return clips.filter {
            $0.text.range(of: query, options: options) != nil || $0.appName?.range(of: query, options: options) != nil
        }
    }

    private var index: URL { folder.appending(path: "index.json") }
    private func file(_ id: Clip.ID) -> URL { folder.appending(path: "\(id.uuidString).plist") }

    private func save() throws {
        try prepareFolder()
        try write(JSONEncoder().encode(clips), to: index)
    }

    /// Only the user can read these files, and they stay out of backups, where they would outlive the history.
    private func prepareFolder() throws {
        guard !FileManager.default.fileExists(atPath: folder.path) else { return }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        var folder = folder
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
    }

    private func write(_ data: Data, to url: URL) throws {
        try data.write(to: url, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }

    private static func fingerprint(_ kind: Clip.Kind, _ text: String, _ contents: ClipContents) -> String {
        var hash = SHA256()
        hash.update(data: Data(kind.rawValue.utf8))
        if kind == .image {
            for item in contents { for key in item.keys.sorted() { hash.update(data: item[key]!) } }
        } else {
            // The same text with other formatting is the same thing to the person who copied it.
            hash.update(data: Data(text.utf8))
        }
        return hash.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
