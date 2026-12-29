import SwiftUI

struct KeepAwakeCard: View {
    @Bindable var keepAwake: KeepAwake

    var body: some View {
        FeatureCard(
            title: "Keep Awake", status: status, symbol: "cup.and.saucer.fill", color: .orange,
            isLit: keepAwake.isOn, isOn: $keepAwake.isOn
        ) {
            // Choosing a duration also starts it. Nothing is selected while the Mac may sleep.
            Picker("Duration", selection: Binding(
                get: { keepAwake.isOn ? keepAwake.duration : nil },
                set: { if let new = $0 { keepAwake.start(for: new) } }
            )) {
                ForEach(KeepAwakeDuration.allCases, id: \.self) { duration in
                    Text(verbatim: duration.shortName)
                        .accessibilityLabel(duration == .unlimited ? Text("No limit") : Text(verbatim: duration.shortName))
                        .tag(duration as KeepAwakeDuration?)
                }
            }
            .pickerStyle(.segmented)
            .buttonSizing(.flexible)
            .labelsHidden()
        }
    }

    private var status: Text {
        switch keepAwake.status {
        case .off: Text("Off")
        case .on(until: nil): Text("Until you turn it off")
        case let .on(until: end?): Text("Until \(end, format: .dateTime.hour().minute())")
        case .failed: Text("macOS did not allow it. Try again.")
        }
    }
}

extension KeepAwakeDuration {
    /// "30 min", "1 h", written the way the current language does.
    fileprivate var shortName: String {
        guard let seconds else { return "∞" }
        return Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes], width: .narrow))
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
