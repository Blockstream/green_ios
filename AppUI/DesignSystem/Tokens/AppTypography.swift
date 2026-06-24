import SwiftUI

enum AppTypography {
    struct Style {
        let fontName: String
        let fontSize: CGFloat
        let lineHeight: CGFloat
        let relativeTo: Font.TextStyle
    }

    private static let interRegular = "Inter-Regular"
    private static let interMedium = "Inter-Medium"
    private static let interSemiBold = "Inter-SemiBold"
    private static let interBold = "Inter-Bold"
    private static let robotoMonoRegular = "RobotoMono-Regular"

    enum Body {
        static let s = Style(fontName: interRegular, fontSize: 12, lineHeight: 16, relativeTo: .footnote)
        static let m = Style(fontName: interRegular, fontSize: 14, lineHeight: 20, relativeTo: .body)
        static let l = Style(fontName: interRegular, fontSize: 16, lineHeight: 24, relativeTo: .body)
    }

    enum Label {
        static let xs = Style(fontName: interRegular, fontSize: 10, lineHeight: 14, relativeTo: .caption2)
        static let sm = Style(fontName: interRegular, fontSize: 12, lineHeight: 16, relativeTo: .caption)
        static let smSemiBold = Style(fontName: interSemiBold, fontSize: 12, lineHeight: 16, relativeTo: .caption)
        static let m = Style(fontName: interRegular, fontSize: 14, lineHeight: 20, relativeTo: .subheadline)
        static let mMedium = Style(fontName: interMedium, fontSize: 14, lineHeight: 20, relativeTo: .subheadline)
        static let mSemiBold = Style(fontName: interSemiBold, fontSize: 14, lineHeight: 20, relativeTo: .subheadline)
        static let l = Style(fontName: interRegular, fontSize: 16, lineHeight: 24, relativeTo: .body)
        static let lMedium = Style(fontName: interMedium, fontSize: 16, lineHeight: 24, relativeTo: .body)
        static let lSemiBold = Style(fontName: interSemiBold, fontSize: 16, lineHeight: 24, relativeTo: .body)
    }

    enum Title {
        static let xsBold = Style(fontName: interBold, fontSize: 16, lineHeight: 20, relativeTo: .headline)
        static let sBold = Style(fontName: interBold, fontSize: 18, lineHeight: 22, relativeTo: .title3)
        static let sSemiBold = Style(fontName: interSemiBold, fontSize: 18, lineHeight: 22, relativeTo: .title3)
        static let m = Style(fontName: interRegular, fontSize: 20, lineHeight: 24, relativeTo: .title3)
        static let mSemiBold = Style(fontName: interSemiBold, fontSize: 20, lineHeight: 24, relativeTo: .title3)
        static let lMedium = Style(fontName: interMedium, fontSize: 24, lineHeight: 28, relativeTo: .title2)
        static let lSemiBold = Style(fontName: interSemiBold, fontSize: 24, lineHeight: 28, relativeTo: .title2)
        static let lBold = Style(fontName: interBold, fontSize: 24, lineHeight: 28, relativeTo: .title2)
        static let xl = Style(fontName: interRegular, fontSize: 28, lineHeight: 32, relativeTo: .title)
        static let xlMedium = Style(fontName: interMedium, fontSize: 28, lineHeight: 32, relativeTo: .title)
        static let xlSemiBold = Style(fontName: interSemiBold, fontSize: 28, lineHeight: 32, relativeTo: .title)
        static let xxlBold = Style(fontName: interBold, fontSize: 32, lineHeight: 36, relativeTo: .largeTitle)
    }

    enum Code {
        static let s = Style(fontName: robotoMonoRegular, fontSize: 12, lineHeight: 16, relativeTo: .caption)
        static let m = Style(fontName: robotoMonoRegular, fontSize: 14, lineHeight: 18, relativeTo: .footnote)
    }

    enum Overline {
        static let xs = Style(fontName: interRegular, fontSize: 10, lineHeight: 14, relativeTo: .caption2)
        static let s = Style(fontName: interRegular, fontSize: 12, lineHeight: 16, relativeTo: .caption)
        static let sSemiBold = Style(fontName: interSemiBold, fontSize: 12, lineHeight: 16, relativeTo: .caption)
    }

    enum Display {
        static let sMedium = Style(fontName: interMedium, fontSize: 20, lineHeight: 24, relativeTo: .title3)
        static let mMedium = Style(fontName: interMedium, fontSize: 28, lineHeight: 32, relativeTo: .title)
        static let mSemiBold = Style(fontName: interSemiBold, fontSize: 28, lineHeight: 32, relativeTo: .title)
        static let lSemiBold = Style(fontName: interSemiBold, fontSize: 34, lineHeight: 40, relativeTo: .largeTitle)
        static let xlMedium = Style(fontName: interMedium, fontSize: 40, lineHeight: 40, relativeTo: .largeTitle)
    }
}
