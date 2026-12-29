import SwiftUI

/// A real macOS menu, so the system decides how it looks and behaves.
struct MenuView: View {
    let hyperKey: HyperKey
    let keepAwake: KeepAwake
    let showSettings: () -> Void

    var body: some View {
        HyperKeyMenu(hyperKey: hyperKey, showSettings: showSettings)
        Divider()
        KeepAwakeMenu(keepAwake: keepAwake)
        Divider()
        Button("Settings…", action: showSettings)
            .keyboardShortcut(",")
        Button("Quit Trinco") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}
