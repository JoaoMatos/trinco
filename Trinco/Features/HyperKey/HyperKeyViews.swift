import SwiftUI

struct HyperKeyCard: View {
    @Bindable var hyperKey: HyperKey
    let showSettings: (SettingsPane?) -> Void
    @Environment(\.dismiss) private var dismiss

    private var store: ShortcutStore { hyperKey.shortcuts }
    /// Tools have a list of their own in the panel.
    private var items: [Shortcut] { store.items.filter { !ShortcutAction.tools.map(Optional.some).contains($0.action) } }
    /// Longer lists scroll, so the panel always fits on screen.
    private static let visibleRows = 8

    var body: some View {
        FeatureCard(
            title: "Hyper Key", status: status, symbol: "capslock.fill", color: .accentColor,
            isLit: hyperKey.status == .active, isOn: $hyperKey.isEnabled
        ) {
            if hyperKey.status == .needsPermission {
                Button("Give Permission…") { showSettings(.general) }
                    .buttonStyle(.borderedProminent)
                    .frame(maxWidth: .infinity)
            }
            VStack(spacing: 0) {
                if items.count > Self.visibleRows {
                    ScrollView { rows }.frame(height: CGFloat(Self.visibleRows) * 30)
                } else {
                    rows
                }
                Button { showSettings(.shortcuts) } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus").frame(width: 20)
                        Text("Add Shortcut…")
                    }
                    .foregroundStyle(.secondary)
                }
            }
            .buttonStyle(CardRowStyle())
            .padding(.horizontal, -4)
            .padding(.bottom, -4)
        }
    }

    private var rows: some View {
        VStack(spacing: 0) {
            ForEach(items) { item in
                Button { dismiss(); store.open(item) } label: {
                    HStack(spacing: 8) {
                        ShortcutIcon(item: item, store: store, size: 20)
                        Text(store.name(of: item)).lineLimit(1).truncationMode(.middle)
                        Spacer()
                        if let key = item.key { KeyCap(key: key) }
                    }
                }
            }
        }
    }

    private var status: Text {
        switch hyperKey.status {
        case .active: Text("Caps Lock is \(hyperKey.includesShift ? "⌃⌥⇧⌘" : "⌃⌥⌘")")
        case .off: Text("Off")
        case .needsPermission: Text("Needs permission")
        case .failed: Text("Not working")
        case let .refused(keyboard): Text("Not working on \(keyboard)")
        }
    }
}

/// A shortcut drawn as two keys.
struct KeyCap: View {
    let key: Int64

    var body: some View {
        HStack(spacing: 3) {
            cap("⇪")
            cap(KeyName.of(key))
        }
        .accessibilityElement(children: .combine)
    }

    private func cap(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(.secondary)
            .frame(minWidth: 12)
            .padding(.horizontal, 4)
            .frame(height: 20)
            .background(.fill.tertiary, in: .rect(cornerRadius: 5, style: .continuous))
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

            if case let .refused(keyboard) = hyperKey.status {
                Warning(title: "Not working", detail: "\(keyboard) does not let Trinco change Caps Lock. Check for another app that remaps keys.")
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
