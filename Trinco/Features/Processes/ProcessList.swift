import AppKit
import Observation
import TrincoCore
import UniformTypeIdentifiers

/// The processes on screen. It only looks at them while the window is open.
@MainActor @Observable
final class ProcessList {
    enum Mode: Hashable { case processes, ports }

    var mode = Mode.processes { didSet { if mode != oldValue { update(selectFirst: true) } } }
    var query = "" { didSet { if query != oldValue { update(selectFirst: true) } } }
    var selection: ProcessEntry.ID?
    private(set) var results: [ProcessEntry] = []
    private(set) var hasLoaded = false
    /// Asked to quit, but still running.
    private(set) var quitting: Set<ProcessEntry.ID> = []
    private(set) var refused: String?

    @ObservationIgnored private var entries: [ProcessEntry] = []
    @ObservationIgnored private var apps: [pid_t: NSRunningApplication] = [:]
    @ObservationIgnored private var icons: [String: NSImage] = [:]
    @ObservationIgnored private var updates: Task<Void, Never>?
    @ObservationIgnored private let worker = Worker()

    private actor Worker {
        private var sampler = ProcessSampler()
        func sample() -> [ProcessEntry] { sampler.sample() }
    }

    func start(_ mode: Mode) {
        stop()
        self.mode = mode
        query = ""
        selection = nil
        updates = Task { [weak self] in
            // Processor use needs two measurements, so take the second one soon.
            var pause = Duration.milliseconds(400)
            while !Task.isCancelled {
                await self?.refresh()
                try? await Task.sleep(for: pause)
                pause = .seconds(2)
            }
        }
    }

    func stop() {
        updates?.cancel()
        updates = nil
        entries = []
        results = []
        apps = [:]
        quitting = []
        refused = nil
        hasLoaded = false
    }

    func quitSelected(force: Bool) {
        guard let entry = results.first(where: { $0.id == selection }), force || !quitting.contains(entry.id) else { return }
        refused = nil
        // Quitting an app the normal way lets it ask about unsaved changes.
        if !force, let app = apps[entry.pid], app.activationPolicy == .regular, app.terminate() {
            quitting.insert(entry.id)
        } else {
            switch ProcessSampler.quit(entry.id, force: force) {
            case .sent: quitting.insert(entry.id)
            case .gone: break
            case .refused: refused = name(of: entry)
            }
        }
        log.notice("process: \(force ? "force quit" : "quit", privacy: .public)")
        Task {
            try? await Task.sleep(for: .milliseconds(250))
            await refresh()
        }
    }

    func moveSelection(by step: Int) {
        guard !results.isEmpty else { return }
        guard let index = results.firstIndex(where: { $0.id == selection }) else {
            selection = results.first?.id
            return
        }
        selection = results[min(max(index + step, 0), results.count - 1)].id
    }

    func name(of entry: ProcessEntry) -> String { apps[entry.pid]?.localizedName ?? entry.name }

    /// Where a command runs says more than its name: there may be five called `node`.
    func detail(of entry: ProcessEntry) -> String {
        let pid = "PID \(entry.pid)"
        guard let folder = entry.folder, !entry.path.contains(".app/"), !folder.contains("/Library/") else { return pid }
        return "\((folder as NSString).abbreviatingWithTildeInPath)  ·  \(pid)"
    }

    func icon(of entry: ProcessEntry) -> NSImage {
        let key = entry.path.range(of: ".app/").map { String(entry.path[..<$0.lowerBound]) + ".app" } ?? ""
        if let icon = icons[key] { return icon }
        let icon = key.isEmpty ? NSWorkspace.shared.icon(for: .unixExecutable) : NSWorkspace.shared.icon(forFile: key)
        icons[key] = icon
        return icon
    }

    private func refresh() async {
        let new = await worker.sample()
        guard updates != nil else { return }
        entries = new
        apps = Dictionary(
            NSWorkspace.shared.runningApplications.map { ($0.processIdentifier, $0) }, uniquingKeysWith: { first, _ in first }
        )
        quitting.formIntersection(new.map(\.id))
        update(selectFirst: !hasLoaded)
        hasLoaded = true
    }

    private func update(selectFirst: Bool) {
        results = ProcessSearch.results(in: entries, query: query, portsOnly: mode == .ports, name: name)
        if selectFirst {
            // Without a search nothing is chosen yet, so Return must not quit whatever happens to be on top.
            selection = query.isEmpty ? nil : results.first?.id
        } else if !results.contains(where: { $0.id == selection }) {
            // Do not move on to the next one: a second Return would quit something nobody chose.
            selection = nil
        }
    }
}
