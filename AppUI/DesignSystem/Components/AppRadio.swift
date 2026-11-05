import SwiftUI

struct AppRadioStyle: ToggleStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            Label {
                configuration.label
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                indicator(isOn: configuration.isOn)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(isEnabled ? .text.primary : .text.disabled)
    }

    private func indicator(isOn: Bool) -> some View {
        let showsSelectedAppearance = isEnabled && isOn
        let shape = Circle()

        let strokeColor: Color = showsSelectedAppearance ? .border.brand : .border.bold
        let strokeWidth: CGFloat = showsSelectedAppearance ? 10.0 / 3.0 : 1

        let fillColor: Color
        if isEnabled {
            fillColor = isOn ? .surface.overlay : .surface.base
        } else {
            fillColor = .clear
        }

        return shape
            .fill(fillColor)
            .overlay {
                shape.strokeBorder(strokeColor, lineWidth: strokeWidth)
            }
            .frame(width: 20, height: 20)
            .accessibilityHidden(true)
    }
}

extension ToggleStyle where Self == AppRadioStyle {
    static var appRadio: AppRadioStyle {
        AppRadioStyle()
    }
}

struct AppRadio<Label: View>: View {
    @Binding private var isOn: Bool
    private let label: Label

    init(isOn: Binding<Bool>, @ViewBuilder label: () -> Label) {
        self._isOn = isOn
        self.label = label()
    }

    var body: some View {
        Toggle(isOn: $isOn) {
            label
        }
        .toggleStyle(.appRadio)
    }
}

extension AppRadio where Label == Text {
    init(_ title: LocalizedStringResource, isOn: Binding<Bool>) {
        self.init(isOn: isOn) {
            Text(title)
        }
    }
}
