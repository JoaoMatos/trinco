import SwiftUI

/// The shared look of every feature in the menu: a title, a switch, and optional settings below.
struct FeatureSection<Settings: View>: View {
    private let title: LocalizedStringKey
    private let subtitle: Text
    @Binding private var isOn: Bool
    private let settings: Settings

    init(
        _ title: LocalizedStringKey, subtitle: Text, isOn: Binding<Bool>,
        @ViewBuilder settings: () -> Settings
    ) {
        self.title = title
        self.subtitle = subtitle
        _isOn = isOn
        self.settings = settings()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle(isOn: $isOn) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    subtitle.font(.callout).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(.switch)
            settings.toggleStyle(FullWidthCheckbox())
        }
    }
}

/// A small switch aligned with the main one.
private struct FullWidthCheckbox: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Toggle(isOn: configuration.$isOn) {
            configuration.label.frame(maxWidth: .infinity, alignment: .leading)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
    }
}

/// A menu of choices with its label on the left and the menu on the right, in line with the switches.
struct ChoiceRow<Value: Hashable, Options: View>: View {
    let title: LocalizedStringKey
    @Binding var selection: Value
    @ViewBuilder let options: Options

    var body: some View {
        HStack {
            Text(title).accessibilityHidden(true)
            Spacer()
            Picker(title, selection: $selection) { options }
                .labelsHidden()
                .fixedSize()
        }
    }
}
