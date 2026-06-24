import SwiftUI

extension AppTypography.Style {
    var font: Font {
        AppFontRegistration.registerIfNeeded()

        return .custom(fontName, size: fontSize, relativeTo: relativeTo)
    }
}
