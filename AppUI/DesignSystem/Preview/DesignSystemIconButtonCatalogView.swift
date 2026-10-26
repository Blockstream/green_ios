import SwiftUI

private struct IconButtonPreviewSize: Identifiable {
    let name: String
    let size: AppIconButtonConfiguration.Size

    var id: AppIconButtonConfiguration.Size { size }
}

private struct IconButtonPreviewVariant: Identifiable {
    let name: String
    let variant: AppIconButtonConfiguration.Variant

    var id: AppIconButtonConfiguration.Variant { variant }
}

struct DesignSystemIconButtonCatalogView: View {
    @State private var selectedSize: AppIconButtonConfiguration.Size = .lg
    @State private var selectedVariant: AppIconButtonConfiguration.Variant = .primary

    private let sizes: [IconButtonPreviewSize] = [
        IconButtonPreviewSize(name: "Large - 56 pt", size: .lg),
        IconButtonPreviewSize(name: "Medium - 40 pt", size: .md),
        IconButtonPreviewSize(name: "Small - 24 pt", size: .sm)
    ]

    private let variants: [IconButtonPreviewVariant] = [
        IconButtonPreviewVariant(name: "Primary", variant: .primary),
        IconButtonPreviewVariant(name: "Secondary", variant: .secondary)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("Size")
                    .font(.headline)
                Spacer()
                Picker("Size", selection: $selectedSize) {
                    ForEach(sizes) { item in
                        Text(item.name).tag(item.size)
                    }
                }
                .pickerStyle(.menu)
            }

            HStack {
                Text("Variant")
                    .font(.headline)
                Spacer()
                Picker("Variant", selection: $selectedVariant) {
                    ForEach(variants) { item in
                        Text(item.name).tag(item.variant)
                    }
                }
                .pickerStyle(.menu)
            }

            Divider()

            IconButtonPreviewRow(size: selectedSize, variant: selectedVariant)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(.surface.canvas)
    }
}

private struct IconButtonPreviewRow: View {
    let size: AppIconButtonConfiguration.Size
    let variant: AppIconButtonConfiguration.Variant

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(variant == .primary ? "Primary" : "Secondary")
                .font(.headline)

            stateRow("Normal") {
                button
            }

            stateRow("Pressed") {
                // ButtonStyle.Configuration.isPressed is read-only; render its appearance here.
                AppIconButtonStyle(variant: variant, size: size)
                    .render(AppIconButtonImageLabel(image: icon), state: .pressed)
                    .accessibilityLabel("Action")
                    .allowsHitTesting(false)
            }

            stateRow("Disabled") {
                button.disabled(true)
            }

            if #available(iOS 26.0, *), AppInterfaceStyle.usesLiquidGlass {
                stateRow("Glass container - touch and drag") {
                    let spacing: CGFloat = 8
                    GlassEffectContainer(spacing: spacing) {
                        HStack(spacing: spacing) {
                            AppIconButton(image: icon, variant: .secondary, size: size) {}
                                .accessibilityLabel("First action")
                            AppIconButton(image: icon, variant: .primary, size: size) {}
                                .accessibilityLabel("Second action")
                        }
                    }
                }
            }
        }
        .padding(.vertical, 8)
    }

    private var button: some View {
        AppIconButton(image: icon, variant: variant, size: size) {}
            .accessibilityLabel("Action")
    }

    private let icon: ImageResource = .Icons.placeholderLight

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

#Preview {
    DesignSystemIconButtonCatalogView()
}
