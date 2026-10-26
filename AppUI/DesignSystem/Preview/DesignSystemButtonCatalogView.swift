import SwiftUI

private struct ButtonPreviewSize {
    let name: String
    let size: AppButtonConfiguration.Size
}

private struct ButtonPreviewVariant {
    let name: String
    let variant: AppButtonConfiguration.Variant
}

// Button preview only and does not require review
struct DesignSystemButtonCatalogView: View {
    @State private var selectedSizeIndex = 0
    @State private var selectedVariantIndex = 0
    @State private var showsIcons = false

    private let sizes: [ButtonPreviewSize] = [
        ButtonPreviewSize(name: "Large - 56 pt", size: .lg),
        ButtonPreviewSize(name: "Medium - 40 pt", size: .md),
        ButtonPreviewSize(name: "Small - 36 pt", size: .sm),
        ButtonPreviewSize(name: "XSmall - 28 pt", size: .xs)
    ]

    private let variants: [ButtonPreviewVariant] = [
        ButtonPreviewVariant(name: "Primary", variant: .primary),
        ButtonPreviewVariant(name: "Secondary", variant: .secondary),
        ButtonPreviewVariant(name: "Tertiary", variant: .tertiary),
        ButtonPreviewVariant(name: "Primary Inverted", variant: .primaryInverted),
        ButtonPreviewVariant(name: "Negative", variant: .negative),
        ButtonPreviewVariant(name: "Secondary Inverted", variant: .secondaryInverted)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("Size")
                    .font(.headline)
                Spacer()
                Picker("Size", selection: $selectedSizeIndex) {
                    ForEach(sizes.indices, id: \.self) { index in
                        Text(sizes[index].name).tag(index)
                    }
                }
                .pickerStyle(.menu)
            }

            HStack {
                Text("Variant")
                    .font(.headline)
                Spacer()
                Picker("Variant", selection: $selectedVariantIndex) {
                    ForEach(variants.indices, id: \.self) { index in
                        Text(variants[index].name).tag(index)
                    }
                }
                .pickerStyle(.menu)
            }

            Picker("Content", selection: $showsIcons) {
                Text("Text").tag(false)
                Text("With Icon").tag(true)
            }
            .pickerStyle(.segmented)

            Divider()

            if showsIcons {
                ButtonIconPreviewRow(
                    size: sizes[selectedSizeIndex].size,
                    variant: variants[selectedVariantIndex]
                )
            } else {
                ButtonPreviewRow(
                    size: sizes[selectedSizeIndex].size,
                    variant: variants[selectedVariantIndex]
                )
            }

            Spacer(minLength: 0)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct ButtonPreviewRow: View {
    let size: AppButtonConfiguration.Size
    let variant: ButtonPreviewVariant

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(variant.name)
                .font(.headline)

            stateRow("Normal") {
                AppButton("Action", variant: variant.variant, size: size) {}
            }

            stateRow("Pressed") {
                // ButtonStyle.Configuration.isPressed is read-only; render its appearance here
                AppButtonStyle(variant: variant.variant, size: size)
                    .render(Text("Action"), state: .pressed)
                    .allowsHitTesting(false)
            }

            stateRow("Disabled") {
                AppButton("Action", variant: variant.variant, size: size) {}
                    .disabled(true)
            }

            if #available(iOS 26.0, *), AppInterfaceStyle.usesLiquidGlass {
                stateRow("Glass container - touch and drag") {
                    let spacing: CGFloat = 8
                    GlassEffectContainer(spacing: spacing) {
                        HStack(spacing: spacing) {
                            AppButton("First", variant: .secondary, size: size) {}
                            AppButton("Second", variant: .primary, size: size) {}
                        }
                    }
                }
            }
        }
        .padding(.vertical, 8)
    }

    private func stateRow<Content: View>(
        _ name: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(name)
                .font(.caption)
                .foregroundStyle(.secondary)
            content()
        }
    }
}

private struct ButtonIconPreviewRow: View {
    let size: AppButtonConfiguration.Size
    let variant: ButtonPreviewVariant

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(variant.name)
                .font(.headline)

            iconButton("Leading icon", iconFirst: true)
            iconButton("Trailing icon", iconFirst: false)
        }
        .padding(.vertical, 8)
    }

    private func iconButton(_ caption: String, iconFirst: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(caption)
                .font(.caption)
                .foregroundStyle(.secondary)

            AppButton(variant: variant.variant, size: size) {} label: {
                HStack(spacing: 8) {
                    if iconFirst { icon }
                    Text("Action")
                    if !iconFirst { icon }
                }
            }
        }
    }

    private var icon: some View {
        Image(.Icons.placeholderLight)
            .resizable()
            .scaledToFit()
            .frame(width: 24, height: 24)
            .accessibilityHidden(true)
    }
}

#Preview {
    DesignSystemButtonCatalogView()
}
