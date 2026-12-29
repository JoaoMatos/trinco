import SwiftUI

/// Choices people make once. Everything used day to day stays in the menu.
struct SettingsView: View {
    @Bindable var hyperKey: HyperKey
    @Bindable var keepAwake: KeepAwake

    var body: some View {
        Form {
            Section {
                OpenAtLoginToggle()
            }
            Section("Hyper Key") {
                Picker("Tapped alone", selection: $hyperKey.tapAction) {
                    Text("Escape").tag(TapAction.escape)
                    Text("Caps Lock").tag(TapAction.capsLock)
                    Text("Nothing").tag(TapAction.nothing)
                }
                Toggle("Include Shift", isOn: $hyperKey.includesShift)
            }
            Section("Keep Awake") {
                Toggle("Keep display on", isOn: $keepAwake.keepsDisplayOn)
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .fixedSize(horizontal: false, vertical: true)
        .frame(width: 420)
    }
}
