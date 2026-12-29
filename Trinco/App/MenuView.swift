import SwiftUI

struct MenuView: View {
    let hyperKey: HyperKey

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HyperKeySection(hyperKey: hyperKey)
            Divider()
            OpenAtLoginToggle()
            Button("Quit Trinco") { NSApp.terminate(nil) }
                .keyboardShortcut("q")
        }
        .padding(16)
        .frame(width: 300)
    }
}
