import SwiftUI

struct DesignSystemSearchFieldCatalogView: View {
    @State private var interactiveText = ""
    @State private var isInteractiveEnabled = true
    @State private var lastSubmittedSearch = ""
    @FocusState private var isInteractiveFocused: Bool

    @State private var emptyText = ""
    @State private var filledText = "bitcoin"
    @State private var disabledEmptyText = ""
    @State private var disabledFilledText = "bitcoin"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                interactiveSection
                statesSection
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(.surface.canvas)
        .navigationTitle("Search Field")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var interactiveSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Interactive")
                .font(.headline)

            AppSearchField(
                text: $interactiveText,
                placeholder: "Search Asset",
                focused: $isInteractiveFocused,
                onSubmit: {
                    lastSubmittedSearch = interactiveText
                }
            )
            .disabled(!isInteractiveEnabled)

            if !lastSubmittedSearch.isEmpty {
                Text("Submitted search: \(lastSubmittedSearch)")
                    .font(.caption)
                    .foregroundStyle(.text.subtle)
            }

            Toggle("Enabled", isOn: $isInteractiveEnabled)

            HStack(spacing: 12) {
                Button(isInteractiveFocused ? "Unfocus" : "Focus") {
                    isInteractiveFocused.toggle()
                }
                .disabled(!isInteractiveEnabled)

                Button("Fill \"bitcoin\"") {
                    interactiveText = "bitcoin"
                }

                Button("Clear") {
                    interactiveText = ""
                }
            }
            .buttonStyle(.bordered)
        }
    }

    private var statesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("States")
                .font(.headline)

            labeledField("Empty (Default)") {
                AppSearchField(
                    text: $emptyText,
                    placeholder: "Search Asset"
                )
            }

            labeledField("Filled") {
                AppSearchField(
                    text: $filledText,
                    placeholder: "Search Asset"
                )
            }

            labeledField("Disabled - Empty") {
                AppSearchField(
                    text: $disabledEmptyText,
                    placeholder: "Search Asset"
                )
                .disabled(true)
            }

            labeledField("Disabled - Filled") {
                AppSearchField(
                    text: $disabledFilledText,
                    placeholder: "Search Asset"
                )
                .disabled(true)
            }
        }
    }

    private func labeledField<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.text.subtle)

            content()
        }
    }
}

#Preview {
    DesignSystemSearchFieldCatalogView()
}
