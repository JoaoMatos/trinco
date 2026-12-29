import ServiceManagement
import SwiftUI

struct OpenAtLoginToggle: View {
    @State private var isOn = SMAppService.mainApp.status == .enabled
    @State private var failed = false

    var body: some View {
        Toggle(isOn: Binding(get: { isOn }, set: { set($0) })) {
            Text("Open at login")
            if failed {
                Text("Turn this on in System Settings › General › Login Items.")
            }
        }
        // It can also be changed in System Settings.
        .onAppear { isOn = SMAppService.mainApp.status == .enabled }
    }

    private func set(_ newValue: Bool) {
        do {
            if newValue {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {}
        isOn = SMAppService.mainApp.status == .enabled
        failed = isOn != newValue
    }
}
