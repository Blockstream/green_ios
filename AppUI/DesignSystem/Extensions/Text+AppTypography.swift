import SwiftUI

extension Text {
    @MainActor
    func font(_ typography: AppTypography.Style) -> some View {
        modifier(AppTypographyModifier(typography: typography))
    }
}

private struct AppTypographyModifier: ViewModifier {
    let typography: AppTypography.Style
    @ScaledMetric private var scaledLineHeight: CGFloat
    @ScaledMetric private var lineHeightAdjustment: CGFloat

    init(typography: AppTypography.Style) {
        AppFontRegistration.registerIfNeeded()

        self.typography = typography
        _scaledLineHeight = ScaledMetric(wrappedValue: typography.lineHeight, relativeTo: typography.relativeTo)

        let font = UIFont(name: typography.fontName, size: typography.fontSize) ?? .systemFont(ofSize: typography.fontSize)
        let adjustedLineHeight = typography.lineHeight - font.lineHeight

        _lineHeightAdjustment = ScaledMetric(wrappedValue: adjustedLineHeight, relativeTo: typography.relativeTo)
    }

    @ViewBuilder
    func body(content: Content) -> some View {
        let styledContent = content.font(typography.font)

        if #available(iOS 26.0, *) {
            if lineHeightAdjustment < 0 {
                styledContent.lineHeight(.variable)
            } else {
                styledContent.lineHeight(.exact(points: scaledLineHeight))
            }
        } else {
            styledContent
                .lineSpacing(max(0, lineHeightAdjustment))
                // Negative padding contracts the box when the font is taller than the token.
                .padding(.vertical, lineHeightAdjustment / 2)
        }
    }
}
