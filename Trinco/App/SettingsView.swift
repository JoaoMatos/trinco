import SwiftUI

/// Choices people make once. Everything used day to day is in the menu.
struct SettingsView: View {
    let hyperKey: HyperKey
    let keepAwake: KeepAwake

    var body: some View {
        Form {
            HyperKeySettings(hyperKey: hyperKey)
            KeepAwakeSettings(keepAwake: keepAwake)
            Section("General") {
                OpenAtLoginToggle()
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .fixedSize(horizontal: false, vertical: true)
        .frame(width: 460)
    }
}
