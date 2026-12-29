import SwiftUI

struct KeepAwakeSection: View {
    @Bindable var keepAwake: KeepAwake

    var body: some View {
        FeatureSection("Keep Awake", subtitle: subtitle, isOn: $keepAwake.isOn) {
            HStack {
                Text("Duration").accessibilityHidden(true)
                Spacer()
                Picker("Duration", selection: $keepAwake.duration) {
                    Text("30 minutes").tag(KeepAwakeDuration.halfHour)
                    Text("1 hour").tag(KeepAwakeDuration.oneHour)
                    Text("2 hours").tag(KeepAwakeDuration.twoHours)
                    Text("5 hours").tag(KeepAwakeDuration.fiveHours)
                    Divider()
                    Text("No limit").tag(KeepAwakeDuration.unlimited)
                }
                .labelsHidden()
                .fixedSize()
            }
            .controlSize(.small)
        }
    }

    private var subtitle: Text {
        switch keepAwake.status {
        case .off: Text("This Mac sleeps as usual")
        case .on(until: nil): Text("On until you turn it off")
        case let .on(until: end?): Text("On until \(end, format: .dateTime.hour().minute())")
        case .failed: Text("macOS did not allow it. Try again.")
        }
    }
}
