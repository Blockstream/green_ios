import SwiftUI

extension Color {
    static let asset = AssetColors()

    struct AssetColors {
        let bitcoin = Color(AppAssetColors.bitcoin)
        let liquid = Color(AppAssetColors.liquid)
        let lightning = Color(AppAssetColors.lightning)
        let tether = Color(AppAssetColors.tether)
    }
}
