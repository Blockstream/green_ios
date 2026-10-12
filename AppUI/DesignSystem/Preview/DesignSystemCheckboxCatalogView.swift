import SwiftUI

// Checkbox preview only and does not require review
struct DesignSystemCheckboxCatalogView: View {
    @State private var isSelected = false
    @State private var isDisabled = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("States")
                        .font(.headline)
                    AppCheckbox("Empty", isOn: .constant(false))
                    AppCheckbox("Checked", isOn: .constant(true))
                    AppCheckbox("Disabled - empty", isOn: .constant(false))
                        .disabled(true)
                    AppCheckbox("Disabled - checked", isOn: .constant(true))
                        .disabled(true)
                }

                Divider()

                VStack(alignment: .leading, spacing: 12) {
                    Text("Interactive")
                        .font(.headline)
                    HStack(spacing: 8) {
                        AppCheckbox("Example checkbox", isOn: $isSelected)
                            .labelStyle(.iconOnly)
                            .disabled(isDisabled)
                        Text(isSelected ? "Checked" : "Unchecked")

                    }
                    AppCheckbox(isOn: $isSelected) {
                        Text("Checkbox with label")
                            .font(.label.lSemiBold)
                    }
                    .disabled(isDisabled)
                    AppCheckbox(isOn: $isSelected) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Custom label")
                            Text("Additional description")
                                .font(.caption)
                                .foregroundStyle(Color.text.subtle)
                        }
                    }
                    .labelStyle(CheckboxPreviewLabelStyle(spacing: 16))
                    .disabled(isDisabled)
                    Toggle("Disable checkbox", isOn: $isDisabled)
                    Toggle("Selection from parent", isOn: $isSelected)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct CheckboxPreviewLabelStyle: SwiftUI.LabelStyle {
    let spacing: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: spacing) {
            configuration.icon
            configuration.title
        }
    }
}

#Preview {
    DesignSystemCheckboxCatalogView()
}
