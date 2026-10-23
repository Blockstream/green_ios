import SwiftUI

struct DesignSystemLinkCatalogView: View {
    @State private var tapCount = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                examples("Large", size: .l)
                examples("Medium", size: .m)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Text("Taps: \(tapCount)")
                .font(.label.mMedium)
                .foregroundStyle(.text.primary)
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.surface.raised)
        }
    }

    private func examples(_ title: String, size: AppLinkConfiguration.Size) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(.title.sSemiBold)
                .foregroundStyle(.text.primary)

            Text("Standard label")
                .font(.label.sm)
                .foregroundStyle(.text.subtle)

            AppLink("Link", size: size) {
                tapCount += 1
            }

            AppLink("Link", size: size, hasIcon: false) {
                tapCount += 1
            }

            Text("Disabled")
                .font(.label.sm)
                .foregroundStyle(.text.subtle)

            AppLink("Link", size: size) {
                tapCount += 1
            }
            .disabled(true)

            AppLink("Link", size: size, hasIcon: false) {
                tapCount += 1
            }
            .disabled(true)

            Text("Custom label closure")
                .font(.label.sm)
                .foregroundStyle(.text.subtle)

            AppLink(size: size, action: recordTap) {
                Text("Custom text")
                    .font(size.typography)
            }

            customLink(size: size)

            Text("Custom label disabled")
                .font(.label.sm)
                .foregroundStyle(.text.subtle)

            customLink(size: size)
                .disabled(true)

            Text("Long label")
                .font(.label.sm)
                .foregroundStyle(.text.subtle)

            AppLink("Learn more about keeping your wallet secure", size: size) {
                tapCount += 1
            }
        }
    }

    private func customLink(size: AppLinkConfiguration.Size) -> some View {
        AppLink(size: size, action: recordTap) {
            HStack(spacing: 4) {
                Image(.Icons.arrowSquareOutLight)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 16, height: 16)
                    .accessibilityHidden(true)

                Text("Custom leading icon")
                    .font(size.typography)
            }
        }
    }

    private func recordTap() {
        tapCount += 1
    }
}

#Preview {
    DesignSystemLinkCatalogView()
}
