import AppIntents

extension KeepAwakeDuration: AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Duration"
    static let caseDisplayRepresentations: [KeepAwakeDuration: DisplayRepresentation] = [
        .halfHour: "30 minutes",
        .oneHour: "1 hour",
        .twoHours: "2 hours",
        .fiveHours: "5 hours",
        .unlimited: "No limit",
    ]
}

struct KeepAwakeIntent: AppIntent {
    static let title: LocalizedStringResource = "Keep Awake"
    static let description = IntentDescription("Stops this Mac from sleeping for a while.")

    @Parameter(title: "Duration", default: .oneHour)
    var duration: KeepAwakeDuration

    static var parameterSummary: some ParameterSummary {
        Summary("Keep awake: \(\.$duration)")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        KeepAwake.shared.duration = duration
        KeepAwake.shared.start()
        guard KeepAwake.shared.isOn else { throw KeepAwakeError.refused }
        return .result()
    }
}

struct AllowSleepIntent: AppIntent {
    static let title: LocalizedStringResource = "Allow Sleep"
    static let description = IntentDescription("Lets this Mac sleep as usual again.")

    @MainActor
    func perform() async throws -> some IntentResult {
        KeepAwake.shared.stop()
        return .result()
    }
}

enum KeepAwakeError: Error, CustomLocalizedStringResourceConvertible {
    case refused
    var localizedStringResource: LocalizedStringResource { "macOS did not allow it. Try again." }
}
