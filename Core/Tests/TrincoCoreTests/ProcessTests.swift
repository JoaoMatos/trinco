import Darwin
import Foundation
import Testing
@testable import TrincoCore

struct ProcessSearchTests {
    private func entry(_ pid: pid_t, _ name: String, ports: [UInt16] = [], cpu: Double = 0, folder: String? = nil) -> ProcessEntry {
        ProcessEntry(id: .init(pid: pid, started: 1), path: "/bin/\(name)", folder: folder, ports: ports, memory: 0, cpu: cpu)
    }
    private var all: [ProcessEntry] {
        [
            entry(10, "node", ports: [3000], folder: "/Users/me/shop"), entry(11, "node", ports: [30001, 9229], cpu: 0.1),
            entry(3000, "zsh"), entry(12, "Dia", cpu: 0.9), entry(13, "postgres", ports: [5432], cpu: 0.2),
        ]
    }
    private func pids(_ query: String, portsOnly: Bool = false) -> [pid_t] {
        ProcessSearch.results(in: all, query: query, portsOnly: portsOnly, name: \.name).map(\.pid)
    }

    @Test func busiestFirstWithoutAQuery() { #expect(pids("").prefix(3) == [12, 13, 11]) }
    @Test func portsAreSortedByNumber() { #expect(pids("", portsOnly: true) == [10, 13, 11]) }
    @Test func exactPortComesFirst() { #expect(pids("3000") == [10, 11, 3000]) }
    @Test func colonMeansPortOnly() {
        #expect(pids(":3000") == [10, 11])
        #expect(pids(":") == [10, 13, 11])
    }
    @Test func findsByNameAndFolder() {
        #expect(pids("NODE") == [11, 10])
        #expect(pids("shop") == [10])
        #expect(pids("nothing").isEmpty)
    }
}

struct ProcessSamplerTests {
    /// Uses a real child process, listening on a port.
    @Test func findsAListeningProcessAndQuitsIt() throws {
        let port = UInt16.random(in: 42000...48000)
        let child = Process()
        child.executableURL = URL(filePath: "/usr/bin/nc")
        child.arguments = ["-l", "127.0.0.1", String(port)]
        child.currentDirectoryURL = URL(filePath: "/private/tmp")
        try child.run()
        defer { if child.isRunning { child.terminate() } }

        var sampler = ProcessSampler()
        var found: ProcessEntry?
        for _ in 0..<50 where found == nil {
            usleep(50_000)
            found = sampler.sample().first { $0.ports == [port] }
        }
        let entry = try #require(found)
        #expect(entry.pid == child.processIdentifier)
        #expect(entry.name == "nc")
        #expect(entry.folder == "/private/tmp")
        #expect(entry.memory > 0)
        #expect(sampler.sample().first { $0.id == entry.id }?.cpu != nil)

        // The same number with another start time is another process, and must survive.
        #expect(ProcessSampler.quit(.init(pid: entry.pid, started: entry.id.started + 1), force: true) == .gone)
        #expect(child.isRunning)
        #expect(ProcessSampler.quit(entry.id, force: false) == .sent)
        child.waitUntilExit()
        #expect(ProcessSampler.quit(entry.id, force: false) == .gone)
    }

    @Test func leavesOutWhatMustNotBeQuit() {
        var sampler = ProcessSampler()
        let entries = sampler.sample()
        #expect(!entries.isEmpty)
        #expect(!entries.contains { $0.pid == getpid() || $0.pid == 1 || $0.name == "loginwindow" })
    }
}
