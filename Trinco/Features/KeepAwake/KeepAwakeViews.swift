import SwiftUI

struct KeepAwakeMenu: View {
    @Bindable var keepAwake: KeepAwake

    var body: some View {
        Toggle(isOn: $keepAwake.isOn) {
            Text("Keep Awake")
            switch keepAwake.status {
            case let .on(until: end?): Text("Until \(end, format: .dateTime.hour().minute())")
            case .failed: Text("macOS did not allow it. Try again.")
            case .off, .on(until: nil): EmptyView()
            }
        }
        Menu("Duration") {
            // Choosing a duration also starts it. Nothing is checked while the Mac may sleep.
            Picker("Duration", selection: Binding(
                get: { keepAwake.isOn ? keepAwake.duration : nil },
                set: { if let new = $0 { keepAwake.start(for: new) } }
            )) {
                Text("30 minutes").tag(KeepAwakeDuration.halfHour as KeepAwakeDuration?)
                Text("1 hour").tag(KeepAwakeDuration.oneHour as KeepAwakeDuration?)
                Text("2 hours").tag(KeepAwakeDuration.twoHours as KeepAwakeDuration?)
                Text("5 hours").tag(KeepAwakeDuration.fiveHours as KeepAwakeDuration?)
                Divider()
                Text("No limit").tag(KeepAwakeDuration.unlimited as KeepAwakeDuration?)
            }
            .pickerStyle(.inline)
            .labelsHidden()
        }
    }
}

struct KeepAwakeSettings: View {
    @Bindable var keepAwake: KeepAwake

    var body: some View {
        Section("Keep Awake") {
            Toggle(isOn: $keepAwake.keepsDisplayOn) {
                Text("Keep display on")
                Text("Uses more battery. Closing the lid always puts a laptop to sleep.")
            }
        }
    }
}
