import SwiftUI

struct AppCheckboxStyle: ToggleStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            Label {
                configuration.label
            } icon: {
                checkbox(isOn: configuration.isOn)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func checkbox(isOn: Bool) -> some View {
        return RoundedRectangle(cornerRadius: 2)
            .strokeBorder(isEnabled ? .border.brand : .border.bold, lineWidth: 1)
            .frame(width: 20, height: 20)
            .overlay {
                Image(.Icons.checkBold)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 12, height: 12)
                    .foregroundStyle(isEnabled ? .border.brand : .border.bold)
                    .opacity(isOn ? 1 : 0)
                    .scaleEffect(isOn ? 1 : 0.5)
                    .animation(
                        reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.6),
                        value: isOn
                    )
            }
    }
}

extension ToggleStyle where Self == AppCheckboxStyle {
    static var appCheckbox: AppCheckboxStyle {
        AppCheckboxStyle()
    }
}

struct AppCheckbox<Label: View>: View {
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
            .toggleStyle(.appCheckbox)
    }
}

extension AppCheckbox where Label == Text {
    init(_ title: LocalizedStringKey, isOn: Binding<Bool>) {
        self.init(isOn: isOn) { Text(title) }
    }
}
