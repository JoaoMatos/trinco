import AppIntents

struct CopyTextIntent: AppIntent {
    static let title: LocalizedStringResource = "Copy Text from Screen"
    static let description = IntentDescription("Copies the text in a part of the screen that you select.")

    @MainActor
    func perform() async throws -> some IntentResult {
        // Let Spotlight get out of the way first.
        try await Task.sleep(for: .milliseconds(400))
        ScreenText.copy()
        return .result()
    }
}

struct PickColorIntent: AppIntent {
    static let title: LocalizedStringResource = "Pick Color"
    static let description = IntentDescription("Copies the code of a color anywhere on the screen.")

    @MainActor
    func perform() async throws -> some IntentResult {
        try await Task.sleep(for: .milliseconds(400))
        ColorPicker.pick()
        return .result()
    }
}
