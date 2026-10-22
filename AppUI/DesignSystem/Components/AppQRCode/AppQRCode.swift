import SwiftUI

enum AppQRCodeMetrics {
    // Base QR metrics for a 393 pt-wide Figma screen with 20 pt horizontal padding
    static let baseScreenWidth: CGFloat = 393.0
    static let baseHorizontalPadding: CGFloat = 20.0
    static let baseSize: CGFloat = 244.0
    static let sizeMultiplier: CGFloat = 1.2
    static let widthRatio = (baseSize * sizeMultiplier) / (baseScreenWidth - baseHorizontalPadding * 2)
    static let cardInset: CGFloat = 15.0
    static let cardRadius: CGFloat = 11.3
    static let iconSize: CGFloat = 60.1
    // Maximum icon-frame side relative to the rendered QR bitmap, including its quiet zone
    static let maximumRatio: CGFloat = 0.40
    static let frameCornerRadius: CGFloat = 25.5
    static let frameCornerLength: CGFloat = 62.8
    static let frameLineWidth: CGFloat = 7.3
}

struct AppQRCode: View {
    @Environment(\.displayScale) private var displayScale

    private let frames: [String]
    private let correction: AppQRCodeGenerator.CorrectionLevel
    private let frameColor: Color
    private let icon: ImageResource?

    init(text: String, frameColor: Color, icon: ImageResource? = nil) {
        self.frames = [text]
        self.correction = icon == nil ? .medium : .high
        self.frameColor = frameColor
        self.icon = icon
    }

    init(frames: [String], frameColor: Color) {
        self.frames = frames
        self.correction = .automatic(forFrameCount: frames.count)
        self.frameColor = frameColor
        self.icon = nil
    }

    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            let scale = side / AppQRCodeMetrics.baseSize
            let cardInset = AppQRCodeMetrics.cardInset * scale
            let cardSide = floor(max(0, side - cardInset * 2) * displayScale) / displayScale
            let cornerRadius = AppQRCodeMetrics.cardRadius * scale
            let minimumInsetPixels = ceil(cornerRadius * displayScale * (1 - 1 / sqrt(2)))

            ZStack {
                AppQRCodeSymbol(
                    frames: frames,
                    correction: correction,
                    icon: icon,
                    maxIconSize: AppQRCodeMetrics.iconSize * scale,
                    minimumInsetPixels: minimumInsetPixels
                )
                .frame(width: cardSide, height: cardSide)
                .background(.white)
                .compositingGroup()
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius))

                AppQRCodeFrame()
                    .fill(frameColor)
                    .frame(width: side, height: side)
                    .accessibilityHidden(true)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}
