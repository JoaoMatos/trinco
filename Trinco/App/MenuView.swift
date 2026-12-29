import SwiftUI

struct MenuView: View {
    let hyperKey: HyperKey
    let keepAwake: KeepAwake
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HyperKeySection(hyperKey: hyperKey)
            separator
            KeepAwakeSection(keepAwake: keepAwake)
            separator
            VStack(spacing: 0) {
                Button("Settings…") {
                    openSettings()
                    // Menu bar apps are never in front, so the window would open behind others.
                    NSApp.activate()
                }
                .keyboardShortcut(",")
                Button("Quit Trinco") { NSApp.terminate(nil) }
                    .keyboardShortcut("q")
            }
            .buttonStyle(MenuRowStyle())
            .padding(.vertical, -4)
        }
        .padding(.top, 12)
        .padding(.bottom, 9)
        .frame(width: MenuMetrics.width)
    }

    private var separator: some View {
        Divider().padding(.horizontal, MenuMetrics.inset)
    }
}
