import SwiftUI

/// What a shortcut can do besides opening something. The raw values are saved, so never change them.
enum ShortcutAction: String, Codable, CaseIterable, Identifiable {
    case fullScreen, fill, processes, ports, clipboard, copyText, pickColor

    /// Always listed in the panel, with or without a shortcut.
    static let tools: [Self] = [.clipboard, .copyText, .pickColor, .processes, .ports]
    /// macOS covers other window positions in Window › Move & Resize.
    static let forWindows: [Self] = [.fullScreen, .fill]

    var id: Self { self }

    var name: String {
        switch self {
        case .fullScreen: String(localized: "Full Screen")
        case .fill: String(localized: "Fill Screen")
        case .processes: String(localized: "Processes")
        case .ports: String(localized: "Ports")
        case .clipboard: String(localized: "Clipboard History")
        case .copyText: String(localized: "Copy Text from Screen")
        case .pickColor: String(localized: "Pick Color")
        }
    }

    var symbol: String {
        switch self {
        case .fullScreen: "arrow.up.left.and.arrow.down.right"
        case .fill: "macwindow"
        case .processes: "gauge.with.dots.needle.67percent"
        case .ports: "network"
        case .clipboard: "list.clipboard"
        case .copyText: "text.viewfinder"
        case .pickColor: "eyedropper"
        }
    }

    var color: Color {
        switch self {
        case .fullScreen, .fill: .blue
        case .processes: .indigo
        case .ports: .teal
        case .clipboard: .orange
        case .copyText: .green
        case .pickColor: .pink
        }
    }

    @MainActor func perform() {
        switch self {
        case .fullScreen: AppWindow.changeFront { $0.toggleFullScreen() }
        case .fill: AppWindow.changeFront { $0.toggleFill() }
        case .processes: ProcessesWindow.shared.toggle(.processes)
        case .ports: ProcessesWindow.shared.toggle(.ports)
        case .clipboard: ClipboardWindow.shared.toggle()
        case .copyText: ScreenText.copy()
        case .pickColor: ColorPicker.pick()
        }
    }
}
