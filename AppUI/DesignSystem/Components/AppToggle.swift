import SwiftUI

private struct AppToggleBody: View {
    let configuration: ToggleStyleConfiguration

    var body: some View {
        Toggle(configuration)
            .toggleStyle(.switch)
            .labelsHidden()
            .tint(.action.primary)
    }
}

struct AppToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        LabeledContent {
            AppToggleBody(configuration: configuration)
        } label: {
            configuration.label
        }
    }
}

extension ToggleStyle where Self == AppToggleStyle {
    static var appSwitch: AppToggleStyle {
        AppToggleStyle()
    }
}

struct AppToggle<Label: View>: View {
    @Binding private var isOn: Bool

    private let label: Label

    init(
        isOn: Binding<Bool>,
        @ViewBuilder label: () -> Label
    ) {
        _isOn = isOn
        self.label = label()
    }

    var body: some View {
        Toggle(isOn: $isOn) { label }
            .toggleStyle(.appSwitch)
    }
}

extension AppToggle where Label == Text {
    init(_ title: LocalizedStringKey, isOn: Binding<Bool>) {
        self.init(isOn: isOn) { Text(title) }
    }
}
