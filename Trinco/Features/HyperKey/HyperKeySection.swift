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
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            case .active, .off:
                EmptyView()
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
            Text("To change Caps Lock, allow Trinco in System Settings › Privacy & Security › \(Self.settingName). It never records or sends what you type.")
                .foregroundStyle(.secondary)
            Button("Give Permission…", action: request)
                .controlSize(.small)
        }
        .font(.subheadline)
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
