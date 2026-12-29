import SwiftUI

@MainActor
final class ProcessesWindow: FloatingWindow {
    static let shared = ProcessesWindow()
    let list = ProcessList()

    private init() {
        super.init(title: String(localized: "Processes"), size: NSSize(width: 620, height: 440))
    }

    override func makeContent() -> AnyView {
        AnyView(ProcessesView(list: list, close: { [weak self] in self?.close() }))
    }

    /// The same shortcut opens and closes it. The other one switches between processes and ports.
    func toggle(_ mode: ProcessList.Mode) {
        if isOpen, list.mode == mode { close() } else { show(mode) }
    }

    func show(_ mode: ProcessList.Mode) {
        if isOpen { list.mode = mode } else { list.start(mode) }
        present()
    }

    override func close() {
        list.stop()
        super.close()
    }
}
