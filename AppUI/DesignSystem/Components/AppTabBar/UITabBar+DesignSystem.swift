import UIKit
import SwiftUI

extension UITabBar {
    public static func configureAppearance() {
        AppFontRegistration.registerIfNeeded()

        let appearance = UITabBarAppearance()
        let token = AppTypography.Label.smSemiBold
        let font = UIFont(name: token.fontName, size: token.fontSize)

        if !AppInterfaceStyle.usesLiquidGlass {
            appearance.configureWithOpaqueBackground()
            appearance.backgroundColor = UIColor(.surface.overlay)
            appearance.shadowColor = .clear
            appearance.shadowImage = nil
        }

        for layout in [
            appearance.stackedLayoutAppearance,
            appearance.inlineLayoutAppearance,
            appearance.compactInlineLayoutAppearance
        ] {
            for state in [layout.normal, layout.selected, layout.focused, layout.disabled] {
                state.titleTextAttributes[.font] = font
            }

            // Liquid Glass keeps system item colors; AppTabBar supplies the selected tint.
            guard !AppInterfaceStyle.usesLiquidGlass else { continue }

            layout.normal.iconColor = UIColor(.icon.subtle)
            layout.normal.titleTextAttributes[.foregroundColor] = UIColor(.text.subtle)
            layout.selected.iconColor = UIColor(.icon.base)
            layout.selected.titleTextAttributes[.foregroundColor] = UIColor(.text.primary)
            layout.focused.titleTextAttributes = layout.selected.titleTextAttributes
            layout.focused.iconColor = layout.selected.iconColor
            layout.disabled.titleTextAttributes[.foregroundColor] = UIColor(.text.disabled)
            layout.disabled.iconColor = UIColor(.icon.disabled)
        }

        let tabBar = UITabBar.appearance()
        if !AppInterfaceStyle.usesLiquidGlass {
            tabBar.tintColor = UIColor(.icon.base)
            tabBar.unselectedItemTintColor = UIColor(.icon.subtle)
            tabBar.isTranslucent = false
        }

        tabBar.standardAppearance = appearance
        tabBar.scrollEdgeAppearance = appearance
    }
}
