import SwiftUI

extension ToolbarContent {
    @ToolbarContentBuilder
    func withoutSharedLiquidGlassBackground() -> some ToolbarContent {
        if #available(iOS 26.0, *), AppInterfaceStyle.usesLiquidGlass {
            self.sharedBackgroundVisibility(.hidden)
        } else {
            self
        }
    }
}
