import AppIntents

struct ShowProcessesIntent: AppIntent {
    static let title: LocalizedStringResource = "Show Processes"
    static let description = IntentDescription("Finds a running process by name or port, to quit it.")

    @MainActor
    func perform() async throws -> some IntentResult {
        ProcessesWindow.shared.show(.processes)
        return .result()
    }
}

struct ShowPortsIntent: AppIntent {
    static let title: LocalizedStringResource = "Show Ports"
    static let description = IntentDescription("Shows which processes have a port open, to quit them.")

    @MainActor
    func perform() async throws -> some IntentResult {
        ProcessesWindow.shared.show(.ports)
        return .result()
    }
}
