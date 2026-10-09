import SwiftUI

struct AppNavigationBarLeadingWalletChip: ToolbarContent {
    let title: String
    let action: () -> Void

    @ScaledMetric(relativeTo: .body) private var iconSize: CGFloat = 24

    var body: some ToolbarContent {
        let shape = Capsule()

        ToolbarItem(placement: .topBarLeading) {
            Button(action: action) {
                if AppInterfaceStyle.usesLiquidGlass {
                    label
                } else {
                    label
                        .frame(minHeight: 44)
                        .padding(.horizontal, 12)
                        .background(.action.primary.opacity(0.1))
                        .clipShape(shape)
                        .overlay {
                            shape
                                .strokeBorder(.action.primary.opacity(0.2), lineWidth: 1)
                        }
                }
            }
            .accessibilityLabel(title)
        }
    }

    private var label: some View {
        HStack(spacing: 8) {
            Image(.walletLight)
                .resizable()
                .frame(width: iconSize, height: iconSize)
                .foregroundStyle(.icon.brand)
            Text(title)
                .font(.label.m)
                .foregroundStyle(.text.brand)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: 180, alignment: .leading)
        }
        .fixedSize(horizontal: true, vertical: false)
    }
}

struct AppNavigationBarLeadingBackTitle: ToolbarContent {
    let title: String
    let action: () -> Void

    private let iconSize: CGFloat = 20

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button(action: action) {
                HStack(spacing: 8) {
                    Image(.caretLeftLight)
                        .resizable()
                        .scaledToFit()
                        .frame(width: iconSize, height: iconSize)
                        .flipsForRightToLeftLayoutDirection(true)
                        .foregroundStyle(.icon.base)
                    Text(title)
                        .font(.title.mSemiBold)
                        .foregroundStyle(.text.primary)
                }
                .frame(minHeight: 44)
                .padding(.trailing, 8)
            }
            .accessibilityLabel(title)
        }
    }
}

struct AppNavigationBarLeadingTitle: ToolbarContent {
    let title: String

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Text(title)
                .font(.title.mSemiBold)
                .foregroundStyle(.text.primary)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: 180, alignment: .leading)
                .fixedSize(horizontal: true, vertical: false)
        }
        .withoutSharedLiquidGlassBackground()
    }
}

struct AppNavigationBarLeadingLogo: ToolbarContent {
    @ScaledMetric(relativeTo: .body) private var height: CGFloat = 32

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Image("ic_logo_blockstream", bundle: .main)
                .resizable()
                .scaledToFit()
                .frame(height: height)
                .fixedSize(horizontal: true, vertical: false)
        }
        .withoutSharedLiquidGlassBackground()
    }
}
