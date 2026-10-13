import SwiftUI

struct DesignSystemRadioCatalogView: View {
    @State private var selection = Option.standard
    @State private var isGroupEnabled = true
    @State private var firstAccountSelected = false
    @State private var secondAccountSelected = true
    @State private var iconOnlyAccountSelected = false
    @State private var longLabelSelected = false

    private enum Option: String, CaseIterable, Identifiable {
        case standard = "Standard"
        case priority = "Priority"
        case custom = "Custom"

        var id: Self { self }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("States")
                        .font(.headline)

                    AppRadio("Not selected", isOn: .constant(false))
                    AppRadio("Disabled - not selected", isOn: .constant(false))
                        .disabled(true)
                    AppRadio("Selected", isOn: .constant(true))
                    AppRadio("Disabled - selected", isOn: .constant(true))
                        .disabled(true)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Independent selection")
                        .font(.headline)
                    AppRadio("First account", isOn: $firstAccountSelected)
                    Toggle("Second account", isOn: $secondAccountSelected)
                        .toggleStyle(.appRadio)
                    AppRadio("Third account - icon only", isOn: $iconOnlyAccountSelected)
                        .labelStyle(.iconOnly)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Long label")
                        .font(.headline)
                    AppRadio(
                        "Select this archived account to restore it to your wallet. Its balance and transaction history will appear in the account list again after you confirm your selection.",
                        isOn: $longLabelSelected
                    )
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Single selection example")
                        .font(.headline)
                    Toggle("Enable group", isOn: $isGroupEnabled)

                    RadioGroupExample("Fee options", selection: $selection, items: Option.allCases) { option in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(option.rawValue)
                            if option == .custom {
                                Text("A multiline label that wraps with larger text sizes and narrow layouts.")
                                    .font(.caption)
                                    .foregroundStyle(.text.subtle)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .disabled(!isGroupEnabled)

                    Text("Selection: \(selection.rawValue)")
                        .font(.caption)
                        .foregroundStyle(.text.subtle)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(.surface.canvas)
    }
}

private struct RadioGroupExample<Item: Identifiable, Label: View>: View {
    @Binding private var selection: Item.ID

    private let title: String
    private let items: [Item]
    private let label: (Item) -> Label

    init(
        _ title: String,
        selection: Binding<Item.ID>,
        items: [Item],
        @ViewBuilder label: @escaping (Item) -> Label
    ) {
        self.title = title
        self._selection = selection
        self.items = items
        self.label = label
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(items) { item in
                AppRadio(isOn: binding(for: item.id)) { label(item) }
                    .accessibilityRepresentation {
                        Button {
                            select(item.id)
                        } label: {
                            label(item)
                        }
                        .accessibilityAddTraits(selection == item.id ? .isSelected : [])
                    }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }

    private func binding(for id: Item.ID) -> Binding<Bool> {
        Binding(
            get: { selection == id },
            set: { isOn in
                if isOn { select(id) }
            }
        )
    }

    private func select(_ id: Item.ID) {
        guard selection != id else { return }
        selection = id
    }
}

#Preview {
    DesignSystemRadioCatalogView()
}
