import SwiftUI

/// How every feature looks in the menu: a title, a switch, and optional controls below,
/// like the Wi-Fi and Bluetooth menus.
struct FeatureSection<Controls: View>: View {
    private let title: LocalizedStringKey
    private let subtitle: Text
    @Binding private var isOn: Bool
    private let controls: Controls

    init(
        _ title: LocalizedStringKey, subtitle: Text, isOn: Binding<Bool>,
        @ViewBuilder controls: () -> Controls = { EmptyView() }
    ) {
        self.title = title
        self.subtitle = subtitle
        _isOn = isOn
        self.controls = controls()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(isOn: $isOn) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).fontWeight(.semibold)
                    subtitle.font(.subheadline).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(.switch)
            .controlSize(.small)
            controls
        }
        .padding(.horizontal, MenuMetrics.inset)
    }
}

enum MenuMetrics {
    static let width: CGFloat = 280
    static let inset: CGFloat = 14
    /// Gap between the panel edge and the highlight of a hovered row.
    static let highlightInset: CGFloat = 5
}

/// A command at the bottom of the menu, highlighted under the pointer like a menu item.
struct MenuRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Row(configuration: configuration)
    }

    private struct Row: View {
        let configuration: Configuration
        @State private var isHovered = false

        var body: some View {
            configuration.label
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, MenuMetrics.inset - MenuMetrics.highlightInset)
                .padding(.vertical, 4)
                .background(
                    .primary.opacity(configuration.isPressed ? 0.16 : isHovered ? 0.1 : 0),
                    in: .rect(cornerRadius: 7, style: .continuous)
                )
                .contentShape(.rect)
                .onHover { isHovered = $0 }
                .padding(.horizontal, MenuMetrics.highlightInset)
        }
    }
}
