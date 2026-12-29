import SwiftUI

/// What opens from the menu bar: one card per feature.
struct PanelView: View {
    let hyperKey: HyperKey
    let keepAwake: KeepAwake
    let showSettings: (SettingsPane?) -> Void

    var body: some View {
        VStack(spacing: 8) {
            HyperKeyCard(hyperKey: hyperKey, showSettings: showSettings)
            KeepAwakeCard(keepAwake: keepAwake)
            ProcessesTiles()
            HStack {
                Button("Settings…") { showSettings(nil) }
                    .keyboardShortcut(",")
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }
                    .keyboardShortcut("q")
            }
            .buttonStyle(.accessoryBar)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 4)
        }
        .padding(PanelMetrics.padding)
        .frame(width: PanelMetrics.width)
    }
}
