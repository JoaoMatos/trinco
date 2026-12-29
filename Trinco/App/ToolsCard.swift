import SwiftUI

/// Everything Trinco can open or do on request, each with its shortcut if it has one.
struct ToolsCard: View {
    let store: ShortcutStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            ForEach(ShortcutAction.tools) { action in
                Button { dismiss(); action.perform() } label: {
                    HStack(spacing: 8) {
                        ActionIcon(action: action, size: 22)
                        Text(verbatim: action.name).lineLimit(1)
                        Spacer()
                        if let key = store.key(for: action) { KeyCap(key: key) }
                    }
                }
            }
        }
        .buttonStyle(CardRowStyle())
        .padding(8)
        .background(.fill.quaternary, in: .rect(cornerRadius: PanelMetrics.cardRadius, style: .continuous))
    }
}

struct ActionIcon: View {
    let action: ShortcutAction
    let size: CGFloat

    var body: some View {
        // App icons have an empty margin, so match the size they appear to have.
        RoundedRectangle(cornerRadius: size * 0.2, style: .continuous)
            .fill(action.color.gradient)
            .overlay {
                Image(systemName: action.symbol)
                    .font(.system(size: size * 0.42, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .padding(size * 0.09)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
