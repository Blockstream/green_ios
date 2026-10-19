import SwiftUI

struct DesignSystemProgressBarCatalogView: View {
    @State private var progress = 0.5
    @State private var isIndeterminate = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Figma states")
                        .font(.title.sSemiBold)
                    AppProgressBar(value: 0.5)
                        .accessibilityLabel("Determinate progress")
                    AppProgressBar()
                        .accessibilityLabel("Indeterminate progress")
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Empty and complete")
                        .font(.title.sSemiBold)
                    AppProgressBar(value: 0)
                        .accessibilityLabel("Empty progress")
                    AppProgressBar(value: 1)
                        .accessibilityLabel("Complete progress")
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Interactive example")
                        .font(.title.sSemiBold)
                    AppProgressBar(value: isIndeterminate ? nil : progress)
                        .accessibilityLabel("Download progress")
                    Slider(value: $progress) {
                        Text("Progress")
                    }
                    .tint(.action.primary)
                    .disabled(isIndeterminate)
                    AppToggle("Indeterminate", isOn: $isIndeterminate)
                    if !isIndeterminate {
                        Text(progress, format: .percent.precision(.fractionLength(0)))
                            .font(.label.m)
                            .foregroundStyle(.text.subtle)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Native ProgressView with app style")
                        .font(.label.m)
                    ProgressView(value: progress)
                        .progressViewStyle(.appProgressBar)
                        .accessibilityLabel("Native progress view")
                }
            }
            .padding(20)
        }
        .background(.surface.canvas)
    }
}

#Preview {
    DesignSystemProgressBarCatalogView()
}
