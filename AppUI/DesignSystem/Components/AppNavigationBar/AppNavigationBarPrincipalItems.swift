import SwiftUI

struct AppNavigationBarPrincipalTitleIcon: ToolbarContent {
    let title: String
    let image: ImageResource

    @ScaledMetric(relativeTo: .title3) private var iconSize: CGFloat = 24

    var body: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            HStack(alignment: .center, spacing: 12) {
                Image(image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: iconSize, height: iconSize)
                    .accessibilityHidden(true)

                Text(title)
                    .font(.label.mSemiBold)
                    .foregroundStyle(.text.primary)
                    .lineLimit(1)
            }
        }
        .withoutSharedLiquidGlassBackground()
    }
}
