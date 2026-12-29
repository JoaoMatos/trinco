import AppKit
import SwiftUI
import TrincoCore

struct ShortcutsPane: View {
    let hyperKey: HyperKey
    @State private var recording: Target?
    /// What already uses the key that was just tried.
    @State private var conflict: String?

    private enum Target: Equatable {
        case item(Shortcut.ID), action(ShortcutAction)
    }

    private var store: ShortcutStore { hyperKey.shortcuts }

    var body: some View {
        Form {
            Section {
                ForEach(store.opens) { item in
                    row(.item(item.id), name: store.name(of: item), key: item.key, removeHelp: "Remove", remove: { store.remove(item.id) }) {
                        ShortcutIcon(item: item, store: store, size: 28)
                    }
                }
                if store.opens.isEmpty {
                    Text("Add an app, then choose the key that opens it together with Caps Lock.").foregroundStyle(.secondary)
                }
            } header: {
                Text("Hold Caps Lock and press a key")
            } footer: {
                HStack(alignment: .firstTextBaseline) {
                    if let key = hyperKey.refusedKeys.first {
                        Text("Another app is already using \(KeyName.of(key)).").foregroundStyle(.red)
                    } else if hyperKey.status != .active {
                        Text("Shortcuts work when Hyper Key is on.")
                    }
                    Spacer()
                    Button("Add File or Folder…") { choose(apps: false) }
                    Button("Add App…") { choose(apps: true) }
                        .buttonStyle(.borderedProminent)
                }
            }
            Section("Tools") { actions(ShortcutAction.tools) }
            Section("Window in front") { actions(ShortcutAction.forWindows) }
        }
        .formStyle(.grouped)
        .background(KeyRecorder(isActive: recording != nil, onKey: recorded))
        .onChange(of: recording) { hyperKey.pausesShortcuts = recording != nil }
        .onDisappear { recording = nil; hyperKey.pausesShortcuts = false }
    }

    private func actions(_ actions: [ShortcutAction]) -> some View {
        ForEach(actions) { action in
            row(.action(action), name: action.name, key: store.key(for: action), removeHelp: "Remove the key", remove: store.key(for: action) == nil ? nil : { store.setKey(nil, for: action) }) {
                ActionIcon(action: action, size: 28)
            }
        }
    }

    private func row(
        _ target: Target, name: String, key: Int64?, removeHelp: LocalizedStringKey, remove: (() -> Void)?,
        @ViewBuilder icon: () -> some View
    ) -> some View {
        let isRecording = recording == target
        return HStack(spacing: 10) {
            icon()
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: name).lineLimit(1).truncationMode(.middle)
                if isRecording, let conflict {
                    Text("\(conflict) already uses that key.").font(.caption).foregroundStyle(.red)
                }
            }
            Spacer()
            Button { conflict = nil; recording = isRecording ? nil : target } label: {
                if isRecording {
                    Text("Press a key…").foregroundStyle(.tint)
                } else if let key {
                    Text(verbatim: "⇪ \(KeyName.of(key))")
                } else {
                    Text("Choose Key")
                }
            }
            .help("Change the key")
            Button("Remove", systemImage: "minus.circle") { if isRecording { recording = nil }; remove?() }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .help(removeHelp)
                // Keeps the keys aligned.
                .opacity(remove == nil ? 0 : 1)
                .disabled(remove == nil)
                .accessibilityHidden(remove == nil)
        }
    }

    private func recorded(_ key: Int64?) {
        guard let target = recording else { return }
        guard let key else {
            recording = nil
            return
        }
        let owner = store.items.first { $0.key == key }
        let isSame = switch target {
        case let .item(id): owner?.id == id
        case let .action(action): owner?.action == action
        }
        if let owner, !isSame {
            conflict = store.name(of: owner)
            NSSound.beep()
            return
        }
        switch target {
        case let .item(id): store.setKey(key, for: id)
        case let .action(action): store.setKey(key, for: action)
        }
        conflict = nil
        recording = nil
    }

    private func choose(apps: Bool) {
        let panel = NSOpenPanel()
        panel.prompt = String(localized: "Add")
        panel.canChooseDirectories = !apps
        if apps {
            panel.allowedContentTypes = [.application]
            panel.directoryURL = URL(filePath: "/Applications")
        }
        guard panel.runModal() == .OK, let url = panel.url else { return }
        // Go straight to choosing the key, which is always the next step after adding.
        conflict = nil
        recording = .item(store.add(url))
    }
}

/// Reads one key press while the settings window is in front. Escape cancels.
private struct KeyRecorder: NSViewRepresentable {
    let isActive: Bool
    let onKey: (Int64?) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeNSView(context: Context) -> NSView { NSView() }

    func updateNSView(_ view: NSView, context: Context) {
        context.coordinator.onKey = onKey
        context.coordinator.setActive(isActive)
    }

    static func dismantleNSView(_ view: NSView, coordinator: Coordinator) {
        coordinator.setActive(false)
    }

    @MainActor final class Coordinator {
        var onKey: ((Int64?) -> Void)?
        private var monitor: Any?

        func setActive(_ active: Bool) {
            if active, monitor == nil {
                monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                    let code = Int64(event.keyCode)
                    if !event.isARepeat, code != HyperKeyEventHandler.hyperKeyCode {
                        MainActor.assumeIsolated { self?.onKey?(code == 0x35 ? nil : code) }
                    }
                    return nil
                }
            } else if !active, let monitor {
                NSEvent.removeMonitor(monitor)
                self.monitor = nil
            }
        }
    }
}
