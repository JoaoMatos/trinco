import ServiceManagement
import SwiftUI

struct OpenAtLoginToggle: View {
    @State private var isOn = SMAppService.mainApp.status == .enabled
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle(isOn: Binding(get: { isOn }, set: { set($0) })) {
                Text("Open at login").frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(.switch)
            .controlSize(.mini)
            if failed {
                Text("Turn this on in System Settings › General › Login Items.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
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
            failed = false
        } catch {
            failed = true
        }
        isOn = SMAppService.mainApp.status == .enabled
        if newValue && !isOn { failed = true }
    }
}
