import AppIntents

/// What Spotlight, Siri and Shortcuts offer without any setup.
struct TrincoShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: KeepAwakeIntent(),
            phrases: ["Keep my Mac awake with \(.applicationName)"],
            shortTitle: "Keep Awake",
            systemImageName: "cup.and.saucer.fill"
        )
        AppShortcut(
            intent: AllowSleepIntent(),
            phrases: ["Let my Mac sleep with \(.applicationName)"],
            shortTitle: "Allow Sleep",
            systemImageName: "moon.zzz"
        )
        AppShortcut(
            intent: ShowProcessesIntent(),
            phrases: ["Show processes with \(.applicationName)"],
            shortTitle: "Processes",
            systemImageName: "gauge.with.dots.needle.67percent"
        )
        AppShortcut(
            intent: ShowPortsIntent(),
            phrases: ["Show ports with \(.applicationName)"],
            shortTitle: "Ports",
            systemImageName: "network"
        )
    }
}
