import SwiftUI

struct HyperKeyMenu: View {
    let hyperKey: HyperKey
    let showSettings: () -> Void

    var body: some View {
        // The checkmark means "working now", not just "wanted".
        Toggle(isOn: Binding(get: { hyperKey.status == .active }, set: { set($0) })) {
            Text("Hyper Key")
            switch hyperKey.status {
            case .needsPermission: Text("Needs permission")
            case .failed: Text("Not working")
            case .active, .off: EmptyView()
            }
        }
    }

    private func set(_ isOn: Bool) {
        hyperKey.isEnabled = isOn
        if isOn && hyperKey.status != .active { showSettings() }
    }
}

struct HyperKeySettings: View {
    @Bindable var hyperKey: HyperKey

    var body: some View {
        Section {
            Toggle(isOn: $hyperKey.isEnabled) {
                Text("Hyper Key")
                Text("Hold Caps Lock with another key for \(hyperKey.includesShift ? "⌃⌥⇧⌘" : "⌃⌥⌘").")
            }
            .controlSize(.regular)

            if hyperKey.status == .needsPermission {
                LabeledContent {
                    Button("Give Permission…", action: hyperKey.requestPermission)
                } label: {
                    Warning(
                        title: "Permission needed",
                        detail: "Allow Trinco in Privacy & Security › \(Self.settingName). It never records or sends what you type."
                    )
                }
            }
            if hyperKey.status == .failed {
                Warning(title: "Not working", detail: "macOS refused access to the keyboard. Quit Trinco and open it again.")
            }

            Picker("When tapped alone", selection: $hyperKey.tapAction) {
                Text("Escape").tag(TapAction.escape)
                Text("Caps Lock").tag(TapAction.capsLock)
                Divider()
                Text("Do nothing").tag(TapAction.nothing)
            }
            .disabled(!hyperKey.isEnabled)
            Toggle("Include Shift", isOn: $hyperKey.includesShift)
                .disabled(!hyperKey.isEnabled)
        }
    }

    /// Apple has renamed this setting twice. These are the English names.
    private static var settingName: String {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return switch (version.majorVersion, version.minorVersion) {
        case (...26, _): "Accessibility"
        case (27, ..<3): "Device Control and Data Access"
        default: "System & App Protection Override"
        }
    }
}

private struct Warning: View {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Image(systemName: "exclamationmark.triangle.fill")
                .symbolRenderingMode(.multicolor)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }
}
