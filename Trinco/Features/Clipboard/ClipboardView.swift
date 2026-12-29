import SwiftUI
import TrincoCore

struct ClipboardView: View {
    @Bindable var window: ClipboardWindow
    let history: ClipboardHistory
    @FocusState private var isSearching: Bool

    var body: some View {
        if history.isOn { list } else { introduction }
    }

    /// Recording what someone copies is their decision, so ask before the first time.
    private var introduction: some View {
        ContentUnavailableView {
            Label("Clipboard History", systemImage: "list.clipboard")
        } description: {
            Text("Find and paste things you copied before. They stay on this Mac for \(history.days) days, and passwords copied from password apps are left out.")
                .frame(maxWidth: 380)
        } actions: {
            Button("Turn On") { history.turnOn(); window.show() }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
            Button("Not Now") { window.close() }
                .buttonStyle(.borderless)
                .keyboardShortcut(.cancelAction)
        }
    }

    private var list: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").font(.title2).foregroundStyle(.secondary).accessibilityHidden(true)
                TextField("Search what you copied", text: $window.query)
                    .textFieldStyle(.plain)
                    .font(.title2)
                    .focused($isSearching)
                    .onKeyPress(.downArrow) { window.moveSelection(by: 1); return .handled }
                    .onKeyPress(.upArrow) { window.moveSelection(by: -1); return .handled }
                    .onKeyPress(.escape) { window.close(); return .handled }
                    .onKeyPress(keys: [.return], phases: .down) { press in
                        if press.modifiers.contains(.command) { window.copySelected() } else { window.pasteSelected() }
                        return .handled
                    }
                    // The Delete key sends U+007F, which is not what `.delete` stands for.
                    .onKeyPress(keys: [.delete, "\u{7F}"], phases: .down) { press in
                        // While searching, ⌘⌫ clears the search as in any text field.
                        guard press.modifiers.contains(.command), window.query.isEmpty else { return .ignored }
                        window.deleteSelected()
                        return .handled
                    }
            }
            .padding(.horizontal, 18)
            .frame(height: 56)
            Divider()
            if history.isBlocked { blocked }
            if window.results.isEmpty { empty } else {
                HStack(spacing: 0) {
                    rows.frame(width: 310)
                    Divider()
                    if let clip = window.selected {
                        ClipPreview(clip: clip, image: clip.kind == .image ? window.image(of: clip) : nil)
                    } else {
                        Color.clear
                    }
                }
            }
            Divider()
            footer
        }
        .onAppear { isSearching = true }
        .onChange(of: window.opened) { isSearching = true }
    }

    private var blocked: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill").symbolRenderingMode(.multicolor).accessibilityHidden(true)
            Text("macOS is not letting Trinco see what you copy. Set Trinco to Allow under Paste from Other Apps.")
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            Button("Open System Settings") {
                window.close()
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Pasteboard") {
                    NSWorkspace.shared.open(url)
                }
            }
        }
        .font(.callout)
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
    }

    @ViewBuilder private var empty: some View {
        if window.query.isEmpty {
            ContentUnavailableView(
                "Nothing Copied Yet", systemImage: "list.clipboard", description: Text("What you copy from now on appears here.")
            )
        } else {
            ContentUnavailableView.search(text: window.query)
        }
    }

    private var rows: some View {
        ScrollViewReader { scroll in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(window.results) { clip in
                        ClipRow(
                            clip: clip, image: clip.kind == .image ? window.image(of: clip) : nil,
                            isSelected: window.selection == clip.id
                        )
                        .onTapGesture(count: 2) { window.selection = clip.id; window.pasteSelected() }
                        .simultaneousGesture(TapGesture().onEnded { window.selection = clip.id })
                    }
                }
                .padding(8)
            }
            .onChange(of: window.selection) { _, new in if let new { scroll.scrollTo(new) } }
            .onChange(of: window.opened) { if let first = window.selection { scroll.scrollTo(first, anchor: .bottom) } }
        }
    }

    private var footer: some View {
        HStack(spacing: 14) {
            FooterButton(title: Text("Delete"), keys: "⌘⌫") { window.deleteSelected() }
            Spacer()
            if let name = window.target?.localizedName {
                FooterButton(title: Text("Copy"), keys: "⌘↩") { window.copySelected() }
                FooterButton(title: Text("Paste to \(name)"), keys: "↩") { window.pasteSelected() }
            } else {
                FooterButton(title: Text("Copy"), keys: "↩") { window.copySelected() }
            }
        }
        .font(.callout)
        .disabled(window.selected == nil)
        .padding(.horizontal, 12)
        .frame(height: 40)
    }
}

private struct ClipRow: View {
    let clip: Clip
    let image: NSImage?
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 10) {
            Group {
                if let image {
                    Image(nsImage: image).resizable().scaledToFill().frame(width: 28, height: 28).clipShape(.rect(cornerRadius: 5))
                } else if clip.kind == .files {
                    Image(nsImage: fileIcon(clip.files.first ?? "")).resizable()
                } else if let color = clip.color {
                    Circle().fill(color).stroke(.primary.opacity(0.2)).padding(3)
                } else if let path = clip.appPath {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: path)).resizable()
                } else {
                    Image(systemName: "text.alignleft").foregroundStyle(.secondary)
                }
            }
            .frame(width: 28, height: 28)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                title.lineLimit(1)
                Text(clip.date, format: .relative(presentation: .named)).font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .frame(height: 44)
        .background(isSelected ? AnyShapeStyle(.tint.opacity(0.25)) : AnyShapeStyle(.clear), in: .rect(cornerRadius: 12, style: .continuous))
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var title: Text {
        switch clip.kind {
        case .text: Text(verbatim: clip.text.split(whereSeparator: \.isNewline).lazy.map { $0.trimmingCharacters(in: .whitespaces) }.first { !$0.isEmpty } ?? "")
        case .image: Text("Image")
        case .files where clip.files.count > 1: Text("\(clip.files.count) files")
        case .files: Text(verbatim: (clip.text as NSString).lastPathComponent)
        }
    }
}

private struct ClipPreview: View {
    let clip: Clip
    let image: NSImage?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Group {
                switch clip.kind {
                case .text:
                    ScrollView {
                        Text(verbatim: clip.text)
                            .font(.system(size: 12, design: .monospaced))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                    }
                case .image:
                    if let image {
                        Image(nsImage: image).resizable().scaledToFit()
                            .frame(maxWidth: image.size.width, maxHeight: image.size.height)
                            .padding(16)
                    }
                case .files:
                    ScrollView {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(clip.files, id: \.self) { path in
                                Label {
                                    Text(verbatim: (path as NSString).abbreviatingWithTildeInPath).lineLimit(2).truncationMode(.middle)
                                } icon: {
                                    Image(nsImage: fileIcon(path)).resizable().frame(width: 20, height: 20)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            HStack(spacing: 4) {
                if let app = clip.appName { Text("From \(app)") }
                Spacer()
                detail
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 16)
            .frame(height: 28)
        }
    }

    @ViewBuilder private var detail: some View {
        switch clip.kind {
        case .text where clip.text.count >= Clip.longestText: Text("Only the start is shown")
        case .text: Text("\(clip.text.count) characters")
        case .image: if let size = image?.representations.first { Text(verbatim: "\(size.pixelsWide) × \(size.pixelsHigh)") }
        case .files: EmptyView()
        }
    }
}

extension Clip {
    fileprivate var files: [String] { text.split(separator: "\n").map(String.init) }

    /// For text that is only a color code, such as `#3A7BFF`.
    fileprivate var color: Color? {
        let code = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard kind == .text, code.count == 7, code.first == "#", let value = Int(code.dropFirst(), radix: 16) else { return nil }
        return Color(.sRGB, red: Double(value >> 16) / 255, green: Double(value >> 8 & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
    }
}

/// Follows links first, which avoids the alias arrow.
@MainActor private func fileIcon(_ path: String) -> NSImage {
    NSWorkspace.shared.icon(forFile: (path as NSString).resolvingSymlinksInPath)
}

struct ClipboardSettings: View {
    @Bindable var history: ClipboardHistory
    @State private var isConfirming = false

    var body: some View {
        Section {
            Toggle(isOn: Binding(
                get: { history.isOn },
                set: { on in
                    if on { history.turnOn() } else if history.archive.clips.isEmpty { history.turnOff() } else { isConfirming = true }
                }
            )) {
                Text("Clipboard History")
                Text("Remembers what you copy, only on this Mac.")
            }
            .confirmationDialog("Turn off Clipboard History?", isPresented: $isConfirming) {
                Button("Turn Off and Delete", role: .destructive) { history.turnOff() }
            } message: {
                Text("This also deletes what it remembers.")
            }
            if history.isOn {
                Picker("Keep for", selection: $history.days) {
                    ForEach(ClipboardHistory.choicesOfDays, id: \.self) { Text("\($0) days").tag($0) }
                }
                LabeledContent {
                    Button("Clear") { history.clear() }.disabled(history.archive.clips.isEmpty)
                } label: {
                    Text("\(history.archive.clips.count) items")
                }
            }
        }
    }
}
