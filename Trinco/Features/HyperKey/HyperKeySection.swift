import SwiftUI

struct HyperKeySection: View {
    @Bindable var hyperKey: HyperKey

    var body: some View {
        FeatureSection("Hyper Key", subtitle: subtitle, isOn: $hyperKey.isEnabled) {
            switch hyperKey.status {
            case .needsPermission:
                PermissionNotice(request: hyperKey.requestPermission)
            case .failed:
                Text("macOS refused access to the keyboard. Quit Trinco and open it again.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            case .active, .off:
                EmptyView()
            }
            if hyperKey.isEnabled {
                ChoiceRow(title: "Tapped alone", selection: $hyperKey.tapAction) {
                    Text("Escape").tag(TapAction.escape)
                    Text("Caps Lock").tag(TapAction.capsLock)
                    Text("Nothing").tag(TapAction.nothing)
                }
                Toggle("Include Shift", isOn: $hyperKey.includesShift)
            }
        }
    }

    private var subtitle: Text {
        Text("Caps Lock → \(hyperKey.includesShift ? "⌃⌥⇧⌘" : "⌃⌥⌘")")
    }
}

private struct PermissionNotice: View {
    let request: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Trinco needs your permission to change what Caps Lock does. It never records or sends what you type.")
            Text("In System Settings › Privacy & Security, allow Trinco under “\(Self.settingName)”.")
                .foregroundStyle(.secondary)
            Button("Give Permission…", action: request)
        }
        .font(.callout)
        .fixedSize(horizontal: false, vertical: true)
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
