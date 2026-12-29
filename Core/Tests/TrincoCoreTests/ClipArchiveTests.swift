import Foundation
import Testing
@testable import TrincoCore

struct ClipArchiveTests {
    private let folder = FileManager.default.temporaryDirectory.appending(path: "trinco-test-\(UUID().uuidString)")
    private func contents(_ text: String) -> ClipContents { [["public.utf8-plain-text": Data(text.utf8)]] }
    private func add(_ text: String, to archive: inout ClipArchive, app: String = "Dia", at date: Date = .now) throws {
        try archive.add(.text, text: text, contents: contents(text), appName: app, appPath: nil, at: date)
    }

    @Test func newestFirstAndStillThereAfterReopening() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        var archive = ClipArchive(folder: folder)
        try add("one", to: &archive)
        try add("two", to: &archive)
        let again = ClipArchive(folder: folder)
        #expect(again.clips.map(\.text) == ["two", "one"])
        #expect(again.contents(of: again.clips[1].id) == contents("one"))
    }

    @Test func copyingAgainMovesToTheTopAndKeepsTheOrigin() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        var archive = ClipArchive(folder: folder)
        try add("one", to: &archive, app: "Dia")
        try add("two", to: &archive)
        try add("one", to: &archive, app: "Terminal")
        #expect(archive.clips.map(\.text) == ["one", "two"])
        #expect(archive.clips[0].appName == "Dia")
    }

    @Test func removingDeletesTheFilesToo() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        var archive = ClipArchive(folder: folder)
        try add("old", to: &archive, at: .now.addingTimeInterval(-10 * 86400))
        try add("new", to: &archive)
        try add("mistake", to: &archive)
        archive.removeAll(before: .now.addingTimeInterval(-7 * 86400))
        archive.remove(archive.clips[0].id)
        #expect(archive.clips.map(\.text) == ["new"])
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).count == 2)
        archive.clear()
        #expect(!FileManager.default.fileExists(atPath: folder.path))
    }

    @Test func keepsALimitedNumber() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        var archive = ClipArchive(folder: folder)
        for number in 0..<(ClipArchive.limit + 5) { try add("clip \(number)", to: &archive) }
        #expect(archive.clips.count == ClipArchive.limit)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).count == ClipArchive.limit + 1)
    }

    @Test func onlyTheUserCanReadIt() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        var archive = ClipArchive(folder: folder)
        try add("private", to: &archive)
        func mode(_ path: String) throws -> Int? { try FileManager.default.attributesOfItem(atPath: path)[.posixPermissions] as? Int }
        #expect(try mode(folder.path) == 0o700)
        for file in try FileManager.default.contentsOfDirectory(atPath: folder.path) {
            #expect(try mode(folder.appending(path: file).path) == 0o600)
        }
    }

    @Test func searchesTextAndApp() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        var archive = ClipArchive(folder: folder)
        try add("Definição", to: &archive)
        try add("npm run dev", to: &archive, app: "Terminal")
        #expect(archive.search("definicao").map(\.text) == ["Definição"])
        #expect(archive.search("terminal").map(\.text) == ["npm run dev"])
        #expect(archive.search(" ").count == 2)
    }
}
