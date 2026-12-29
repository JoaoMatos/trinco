import SwiftUI

struct MenuView: View {
    let hyperKey: HyperKey
    let keepAwake: KeepAwake

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HyperKeySection(hyperKey: hyperKey)
            Divider()
            KeepAwakeSection(keepAwake: keepAwake)
            Divider()
            OpenAtLoginToggle()
            Button("Quit Trinco") { NSApp.terminate(nil) }
                .keyboardShortcut("q")
        }
        .padding(16)
        .frame(width: 300)
    }
}
