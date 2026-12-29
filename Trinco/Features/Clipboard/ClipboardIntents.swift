import AppIntents

struct ShowClipboardIntent: AppIntent {
    static let title: LocalizedStringResource = "Clipboard History"
    static let description = IntentDescription("Finds something you copied before, to paste it again.")

    @MainActor
    func perform() async throws -> some IntentResult {
        // Let Spotlight close first, so the app behind it is the one that gets the paste.
        try await Task.sleep(for: .milliseconds(400))
        ClipboardWindow.shared.show()
        return .result()
    }
}
