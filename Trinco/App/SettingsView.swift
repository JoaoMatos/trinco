import SwiftUI

/// Choices people make once. Everything used day to day is in the panel.
struct GeneralPane: View {
    let hyperKey: HyperKey
    let keepAwake: KeepAwake

    var body: some View {
        Form {
            HyperKeySettings(hyperKey: hyperKey)
            ClipboardSettings(history: .shared)
            KeepAwakeSettings(keepAwake: keepAwake)
            Section("Trinco") {
                OpenAtLoginToggle()
            }
        }
        .formStyle(.grouped)
    }
}
