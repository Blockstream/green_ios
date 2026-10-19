import SwiftUI

struct DesignSystemProgressRingCatalogView: View {
    @State private var completed = 1
    @State private var isIndeterminate = false

    private let total = 3

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Figma states")
                        .font(.title.sSemiBold)
                    HStack(spacing: 24) {
                        AppProgressRing(completed: 1, total: 2)
                            .accessibilityLabel("Step progress")
                        AppProgressRing()
                            .accessibilityLabel("Loading")
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Steps")
                        .font(.title.sSemiBold)
                    ForEach(0...total, id: \.self) { step in
                        HStack(spacing: 16) {
                            AppProgressRing(completed: step, total: total)
                                .accessibilityHidden(true)
                            Text("Step \(step) of \(total)")
                                .font(.label.m)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Interactive example")
                        .font(.title.sSemiBold)
                    AppProgressRing(completed: isIndeterminate ? nil : completed, total: total)
                        .accessibilityLabel("Setup progress")
                    Stepper("Step \(completed) of \(total)", value: $completed, in: 0...total)
                        .disabled(isIndeterminate)
                    AppToggle("Indeterminate", isOn: $isIndeterminate)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Native ProgressView with app style")
                        .font(.label.m)
                    ProgressView(value: Double(completed), total: Double(total)) {
                        EmptyView()
                    } currentValueLabel: {
                        Text("\(completed)/\(total)")
                            .font(.label.smSemiBold)
                            .foregroundStyle(.text.subtle)
                    }
                    .progressViewStyle(.appProgressRing)
                    .accessibilityLabel("Native progress ring")
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(.surface.canvas)
    }
}

#Preview {
    DesignSystemProgressRingCatalogView()
}
