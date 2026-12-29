import AppKit
import SwiftUI
import TrincoCore

struct ShortcutsPane: View {
    let hyperKey: HyperKey
    @State private var recording: Shortcut.ID?
    @State private var conflict: String?

    private var store: ShortcutStore { hyperKey.shortcuts }

    var body: some View {
        Form {
            Section {
                ForEach(store.items) { item in
                    ShortcutRow(
                        icon: ShortcutIcon(item: item, store: store, size: 28), name: store.name(of: item), key: item.key,
                        isRecording: recording == item.id,
                        record: { conflict = nil; recording = recording == item.id ? nil : item.id },
                        remove: { store.remove(item.id) }
                    )
                }
                if store.items.isEmpty {
                    ContentUnavailableView {
                        Label("No Shortcuts", systemImage: "command")
                    } description: {
                        Text("Add an app, then choose the key that opens it together with Caps Lock.")
                    }
                    .frame(maxWidth: .infinity)
                }
            } header: {
                Text("Hold Caps Lock and press a key")
            } footer: {
                HStack(alignment: .firstTextBaseline) {
                    if let conflict {
                        Text("\(conflict) already uses that key.").foregroundStyle(.red)
                    } else if let key = hyperKey.refusedKeys.first {
                        Text("Another app is already using \(KeyName.of(key)).").foregroundStyle(.red)
                    } else if hyperKey.status != .active {
                        Text("Shortcuts work when Hyper Key is on.")
                    }
                    Spacer()
                    Menu("Add Other") {
                        Button("File or Folder…") { choose(apps: false) }
                        Section("Window in front") { actions(ShortcutAction.forWindows) }
                        Section("Find and quit") { actions(ShortcutAction.tools) }
                    }
                    .fixedSize()
                    Button("Add App…") { choose(apps: true) }
                        .buttonStyle(.borderedProminent)
                }
            }
        }
        .formStyle(.grouped)
        .background(KeyRecorder(isActive: recording != nil, onKey: recorded))
        .onChange(of: recording) { hyperKey.pausesShortcuts = recording != nil }
        .onDisappear { recording = nil; hyperKey.pausesShortcuts = false }
    }

    private func actions(_ actions: [ShortcutAction]) -> some View {
        ForEach(actions) { action in
            Button(action.name, systemImage: action.symbol) { chooseKey(for: store.add(action)) }
        }
    }

    private func recorded(_ key: Int64?) {
        guard let id = recording else { return }
        guard let key else {
            recording = nil
            return
        }
        if let owner = store.owner(of: key, except: id) {
            conflict = store.name(of: owner)
            NSSound.beep()
            return
        }
        store.setKey(key, for: id)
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
        chooseKey(for: store.add(url))
    }

    /// Go straight to choosing the key, which is always the next step after adding.
    private func chooseKey(for id: Shortcut.ID) {
        conflict = nil
        recording = id
    }
}

private struct ShortcutRow: View {
    let icon: ShortcutIcon
    let name: String
    let key: Int64?
    let isRecording: Bool
    let record: () -> Void
    let remove: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            icon
            Text(name).lineLimit(1).truncationMode(.middle)
            Spacer()
            Button(action: record) {
                if isRecording {
                    Text("Press a key…").foregroundStyle(.tint)
                } else if let key {
                    Text(verbatim: "⇪ \(KeyName.of(key))")
                } else {
                    Text("Choose Key")
                }
            }
            .help("Change the key")
            Button("Remove", systemImage: "minus.circle", action: remove)
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
        }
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
