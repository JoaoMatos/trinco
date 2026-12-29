import SwiftUI

/// How every feature looks in the panel: a card with an icon that lights up, its state, and a switch,
/// in the style of Control Center.
struct FeatureCard<Content: View>: View {
    let title: LocalizedStringKey
    let status: Text
    let symbol: String
    let color: Color
    /// Lit only when the feature is really working.
    let isLit: Bool
    @Binding var isOn: Bool
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle(isOn: $isOn) {
                HStack(spacing: 10) {
                    Image(systemName: symbol)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(isLit ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
                        .frame(width: 34, height: 34)
                        .background(isLit ? AnyShapeStyle(color.gradient) : AnyShapeStyle(.fill.secondary), in: .circle)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(title).font(.system(size: 13, weight: .semibold))
                        status.font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .toggleStyle(.switch)
            .controlSize(.small)
            .animation(.smooth(duration: 0.2), value: isLit)
            content
        }
        .padding(12)
        .background(.fill.quaternary, in: .rect(cornerRadius: PanelMetrics.cardRadius, style: .continuous))
    }
}

enum PanelMetrics {
    static let width: CGFloat = 316
    static let padding: CGFloat = 10
    static let cardRadius: CGFloat = 16
}

/// A clickable row inside a card, highlighted under the pointer.
struct CardRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Row(configuration: configuration)
    }

    private struct Row: View {
        let configuration: Configuration
        @State private var isHovered = false

        var body: some View {
            configuration.label
                .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
                .padding(.horizontal, 6)
                .background(
                    .fill.opacity(configuration.isPressed ? 1 : isHovered ? 0.6 : 0),
                    in: .rect(cornerRadius: 8, style: .continuous)
                )
                .contentShape(.rect)
                .onHover { isHovered = $0 }
        }
    }
}
