import SwiftUI

/// Choices people make once. Everything used day to day is in the menu.
struct SettingsView: View {
    static let width: CGFloat = 460

    let hyperKey: HyperKey
    let keepAwake: KeepAwake
    var onHeightChange: (CGFloat) -> Void = { _ in }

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
        .onGeometryChange(for: CGFloat.self, of: \.size.height, action: onHeightChange)
        .frame(width: Self.width)
        .frame(maxHeight: .infinity, alignment: .top)
    }
}
