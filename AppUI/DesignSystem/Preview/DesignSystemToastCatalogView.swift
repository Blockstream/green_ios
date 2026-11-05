import SwiftUI

struct DesignSystemToastCatalogView: View {
    @State private var showsSheet = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Feedback at a glance")
                        .font(.title.mSemiBold)
                        .foregroundStyle(.text.primary)
                    Text("Tap a preview to show the message at the top of the screen.")
                        .font(.body.m)
                        .foregroundStyle(.text.subtle)
                }

                VStack(alignment: .leading, spacing: 20) {
                    Text("Variants")
                        .font(.title.sSemiBold)
                        .foregroundStyle(.text.primary)

                    variantPreview("Positive", item: AppToastItem("Lightning enabled", variant: .positive))
                    variantPreview("Negative", item: AppToastItem("Unable to send transaction", variant: .negative))
                    variantPreview("Neutral", item: AppToastItem("Address copied", variant: .neutral))
                }

                Divider()

                VStack(alignment: .leading, spacing: 12) {
                    Text("Try it in context")
                        .font(.title.sSemiBold)
                        .foregroundStyle(.text.primary)
                    Text("Check how a longer message wraps, or show a toast while a sheet is open.")
                        .font(.body.m)
                        .foregroundStyle(.text.subtle)

                    AppButton("Show a long message", variant: .secondary, size: .md) {
                        AppToastCenter.shared.show(
                            "Your transaction could not be sent. Check your connection and try again.",
                            variant: .negative,
                            duration: .seconds(8)
                        )
                    }

                    AppButton("Open a sheet", variant: .secondary, size: .md) {
                        showsSheet = true
                    }
                }

                Text("Tap another preview to replace a visible message. Tap the toast or swipe it up to dismiss.")
                    .font(.body.s)
                    .foregroundStyle(.text.subtle)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(.surface.canvas)
        .appBottomSheet(isPresented: $showsSheet, title: "Toast over a sheet") {
            VStack(alignment: .leading, spacing: 12) {
                Text("The sheet stays open while the message appears above it.")
                    .font(.body.m)
                    .foregroundStyle(.text.subtle)

                AppButton("Show toast", variant: .primary, size: .lg) {
                    AppToastCenter.shared.show("Settings updated", variant: .positive)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func variantPreview(_ title: LocalizedStringResource, item: AppToastItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.label.mMedium)
                .foregroundStyle(.text.subtle)

            AppToast(item: item) {
                AppToastCenter.shared.show(item.message, variant: item.variant)
            }
            .accessibilityHint("Shows this message at the top of the screen")
        }
    }
}

#Preview {
    DesignSystemToastCatalogView()
}
