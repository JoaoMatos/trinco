import SwiftUI
import TrincoCore

struct ProcessesView: View {
    @Bindable var list: ProcessList
    let close: () -> Void
    @FocusState private var isSearching: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").font(.title2).foregroundStyle(.secondary).accessibilityHidden(true)
                TextField("Name or port", text: $list.query)
                    .textFieldStyle(.plain)
                    .font(.title2)
                    .focused($isSearching)
                    .onKeyPress(.downArrow) { list.moveSelection(by: 1); return .handled }
                    .onKeyPress(.upArrow) { list.moveSelection(by: -1); return .handled }
                    .onKeyPress(.escape) { close(); return .handled }
                    // Only a new press counts, so that holding Return cannot quit twice.
                    .onKeyPress(keys: [.return], phases: .down) { press in
                        list.quitSelected(force: press.modifiers.contains(.option))
                        return .handled
                    }
                Picker("Show", selection: $list.mode) {
                    Text("Processes").tag(ProcessList.Mode.processes)
                    Text("Ports").tag(ProcessList.Mode.ports)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }
            .padding(.horizontal, 18)
            .frame(height: 56)
            Divider()
            rows
            Divider()
            footer
        }
        .frame(width: ProcessesWindow.size.width, height: ProcessesWindow.size.height)
        .glassEffect(.regular, in: .rect(cornerRadius: 26, style: .continuous))
        .clipShape(.rect(cornerRadius: 26, style: .continuous))
        .onAppear { isSearching = true }
        .onChange(of: list.mode) { isSearching = true }
    }

    private var rows: some View {
        ScrollViewReader { scroll in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(list.results) { entry in
                        ProcessRow(
                            icon: list.icon(of: entry), name: list.name(of: entry), detail: list.detail(of: entry),
                            entry: entry, isSelected: list.selection == entry.id, isQuitting: list.quitting.contains(entry.id)
                        )
                        .onTapGesture { list.selection = entry.id }
                    }
                }
                .padding(8)
            }
            .overlay {
                if list.hasLoaded && list.results.isEmpty {
                    if list.query.isEmpty {
                        ContentUnavailableView("No Open Ports", systemImage: "network")
                    } else {
                        ContentUnavailableView.search(text: list.query)
                    }
                }
            }
            .onChange(of: list.selection) { _, new in
                if let new { scroll.scrollTo(new) }
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 14) {
            if let refused = list.refused {
                Text("macOS did not allow quitting \(refused).").foregroundStyle(.red)
            }
            Spacer()
            Button { list.quitSelected(force: true) } label: { hint("Force Quit", "⌥↩") }
            Button { list.quitSelected(force: false) } label: { hint("Quit", "↩") }
        }
        .font(.callout)
        .buttonStyle(.accessoryBar)
        .disabled(list.selection == nil)
        .padding(.horizontal, 12)
        .frame(height: 40)
    }

    private func hint(_ title: LocalizedStringKey, _ keys: String) -> some View {
        HStack(spacing: 6) {
            Text(title)
            Text(verbatim: keys).foregroundStyle(.secondary)
        }
    }
}

private struct ProcessRow: View {
    let icon: NSImage
    let name: String
    let detail: String
    let entry: ProcessEntry
    let isSelected: Bool
    let isQuitting: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(nsImage: icon).resizable().frame(width: 28, height: 28).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: name).lineLimit(1)
                Text(verbatim: detail).font(.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
            }
            Spacer(minLength: 8)
            if isQuitting {
                Text("Quitting…").foregroundStyle(.secondary)
            } else {
                Text(verbatim: ports).fontWeight(.medium).lineLimit(1).truncationMode(.tail)
                    .frame(maxWidth: 220, alignment: .trailing).fixedSize(horizontal: entry.ports.count < 5, vertical: false)
                Text(verbatim: cpu).foregroundStyle(.secondary).frame(width: 48, alignment: .trailing)
                    .help("Processor use")
                Text(verbatim: memory).foregroundStyle(.secondary).frame(width: 64, alignment: .trailing)
                    .help("Memory")
            }
        }
        .monospacedDigit()
        .padding(.horizontal, 10)
        .frame(height: 44)
        .background(isSelected ? AnyShapeStyle(.tint.opacity(0.25)) : AnyShapeStyle(.clear), in: .rect(cornerRadius: 12, style: .continuous))
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var ports: String { entry.ports.map { ":\($0)" }.joined(separator: " ") }
    private var cpu: String { entry.cpu.map { $0.formatted(.percent.precision(.fractionLength(0))) } ?? "–" }
    private var memory: String { Int64(entry.memory).formatted(.byteCount(style: .memory, allowedUnits: [.mb, .gb])) }
}
