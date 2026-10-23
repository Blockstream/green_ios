import UIKit
import SwiftUI

extension UINavigationBar {
    public static func configureAppearance() {
        AppFontRegistration.registerIfNeeded()

        let appearance = UINavigationBarAppearance()

        if AppInterfaceStyle.usesLiquidGlass {
            appearance.configureWithDefaultBackground()
        } else {
            UINavigationBar.appearance().isTranslucent = false

            appearance.configureWithOpaqueBackground()
            appearance.backgroundColor = UIColor(.surface.canvas)
            appearance.shadowColor = .clear
        }

        let titleStyle = AppTypography.Style.label.mSemiBold
        let baseFont = UIFont(name: titleStyle.fontName, size: titleStyle.fontSize)
            ?? .systemFont(ofSize: titleStyle.fontSize, weight: .semibold)
        let titleFont = UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: baseFont)

        appearance.titleTextAttributes = [
            .font: titleFont,
            .foregroundColor: UIColor(.text.primary)
        ]

        let backButtonAppearance = UIBarButtonItemAppearance(style: .plain)
        backButtonAppearance.normal.titleTextAttributes = [
            .font: titleFont,
            .foregroundColor: UIColor(.text.primary)
        ]
        appearance.backButtonAppearance = backButtonAppearance

        let backIconSize = CGSize(width: 20, height: 20)
        let backIcon = UIImage(resource: .Icons.caretLeftLight)
        let backImage = UIGraphicsImageRenderer(size: backIconSize)
            .image { _ in
                backIcon.draw(in: CGRect(origin: .zero, size: backIconSize))
            }
            .withRenderingMode(.alwaysTemplate)
            .imageFlippedForRightToLeftLayoutDirection()
        appearance.setBackIndicatorImage(backImage, transitionMaskImage: backImage)

        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
        UINavigationBar.appearance().compactAppearance = appearance
        UINavigationBar.appearance().compactScrollEdgeAppearance = appearance
        UINavigationBar.appearance().tintColor = UIColor(.icon.base)
    }
}
