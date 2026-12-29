import SwiftUI

/// What opens from the menu bar: one card per feature.
///
/// Anything here that opens something else must call `dismiss` first. The panel does not always close by itself.
struct PanelView: View {
    let hyperKey: HyperKey
    let keepAwake: KeepAwake
    let showSettings: (SettingsPane?) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 8) {
            HyperKeyCard(hyperKey: hyperKey, showSettings: { dismiss(); showSettings($0) })
            KeepAwakeCard(keepAwake: keepAwake)
            ToolsCard(store: hyperKey.shortcuts)
            HStack {
                Button("Settings…") { dismiss(); showSettings(nil) }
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
