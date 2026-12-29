import SwiftUI

/// Two half-width tiles in the panel, so the window can be opened without a shortcut.
struct ProcessesTiles: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        HStack(spacing: 8) {
            tile(.processes, color: .indigo)
            tile(.ports, color: .teal)
        }
    }

    private func tile(_ action: ShortcutAction, color: Color) -> some View {
        Button { dismiss(); action.perform() } label: {
            HStack(spacing: 10) {
                Image(systemName: action.symbol)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(color.gradient, in: .circle)
                    .accessibilityHidden(true)
                Text(action.name).font(.system(size: 13, weight: .semibold)).lineLimit(1)
            }
        }
        .buttonStyle(TileStyle())
        .help("Find and quit by name or port")
    }
}

/// The background of a `FeatureCard` for something that opens instead of turning on.
private struct TileStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Tile(configuration: configuration)
    }

    private struct Tile: View {
        let configuration: Configuration
        @State private var isHovered = false

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: PanelMetrics.cardRadius, style: .continuous)
            configuration.label
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(.fill.quaternary, in: shape)
                .background(.fill.opacity(configuration.isPressed ? 1 : isHovered ? 0.5 : 0), in: shape)
                .contentShape(shape)
                .onHover { isHovered = $0 }
        }
    }
}
