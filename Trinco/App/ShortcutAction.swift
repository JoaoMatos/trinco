import Foundation

/// What a shortcut can do besides opening something. The raw values are saved, so never change them.
enum ShortcutAction: String, Codable, CaseIterable, Identifiable {
    case fullScreen, fill, processes, ports

    /// macOS covers other window positions in Window › Move & Resize.
    static let forWindows: [Self] = [.fullScreen, .fill]
    static let tools: [Self] = [.processes, .ports]

    var id: Self { self }

    var name: String {
        switch self {
        case .fullScreen: String(localized: "Full Screen")
        case .fill: String(localized: "Fill Screen")
        case .processes: String(localized: "Processes")
        case .ports: String(localized: "Ports")
        }
    }

    var symbol: String {
        switch self {
        case .fullScreen: "arrow.up.left.and.arrow.down.right"
        case .fill: "macwindow"
        case .processes: "gauge.with.dots.needle.67percent"
        case .ports: "network"
        }
    }

    @MainActor func perform() {
        switch self {
        case .fullScreen: AppWindow.changeFront { $0.toggleFullScreen() }
        case .fill: AppWindow.changeFront { $0.toggleFill() }
        case .processes: ProcessesWindow.shared.toggle(.processes)
        case .ports: ProcessesWindow.shared.toggle(.ports)
        }
    }
}
