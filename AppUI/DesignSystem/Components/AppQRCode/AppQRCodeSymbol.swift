import SwiftUI

enum AppQRCodeSymbolMetrics {
    static let minimumPadding: CGFloat = 16
    static let frameInterval: Duration = .milliseconds(250)
}

struct AppQRCodeSymbol: View {
    @Environment(\.displayScale) private var displayScale

    @ScaledMetric(relativeTo: AppTypography.Title.sSemiBold.relativeTo) private var failureIconSize = AppTypography.Title.sSemiBold.lineHeight

    @State private var state: LoadState = .loading

    private let request: GenerationRequest
    private let icon: ImageResource?
    private let maxIconSize: CGFloat
    private let minimumInsetPixels: CGFloat

    private enum LoadState {
        case loading
        case success(GenerationRequest, [CGImage])
        case failure(GenerationRequest)
    }

    private enum Presentation {
        case loading
        case ready([FrameLayout])
        case failed
        case insufficientSpace

        var accessibilityValue: Text {
            switch self {
            case .loading: Text("Loading")
            case .ready: Text("Ready to scan")
            case .failed: Text("Unable to generate QR code")
            case .insufficientSpace: Text("Not enough space to display QR code")
            }
        }
    }

    private struct GenerationRequest: Hashable {
        let frames: [String]
        let utf8Frames: [Data]
        let correction: AppQRCodeGenerator.CorrectionLevel

        init(frames: [String], correction: AppQRCodeGenerator.CorrectionLevel) {
            self.frames = frames
            self.utf8Frames = frames.map { Data($0.utf8) }
            self.correction = correction
        }
    }

    fileprivate struct FrameLayout {
        let image: CGImage
        let displayScale: CGFloat
        let bitmapSide: CGFloat
        let extraPadding: CGFloat
        let iconSide: CGFloat

        init?(
            image: CGImage,
            canvasPixels: CGFloat,
            displayScale: CGFloat,
            minimumInsetPixels: CGFloat,
            maxIconSize: CGFloat
        ) {
            let symbolModules = image.width - AppQRCodeGenerator.quietZoneModules * 2
            let whitePaddingPixels = floor(AppQRCodeSymbolMetrics.minimumPadding * displayScale) + 1

            let bitmapScale = floor((canvasPixels - minimumInsetPixels * 2) / CGFloat(image.width))
            // Reserve physical white space around the symbol, counting the bitmap's own quiet zone.
            let symbolScale = floor((canvasPixels - whitePaddingPixels * 2) / CGFloat(symbolModules))
            let pixelsPerModule = min(bitmapScale, symbolScale)
            guard symbolModules > 0, pixelsPerModule >= 1 else { return nil }

            let bitmapPixels = CGFloat(image.width) * pixelsPerModule
            let quietZonePixels = CGFloat(AppQRCodeGenerator.quietZoneModules) * pixelsPerModule
            let bitmapSide = bitmapPixels / displayScale

            self.image = image
            self.displayScale = displayScale
            self.bitmapSide = bitmapSide
            self.extraPadding = max(0, whitePaddingPixels - quietZonePixels) / displayScale
            self.iconSide = min(maxIconSize, bitmapSide * AppQRCodeMetrics.maximumRatio)
        }
    }

    init(text: String, correction: AppQRCodeGenerator.CorrectionLevel = .medium) {
        self.init(frames: [text], correction: correction, icon: nil, maxIconSize: 0, minimumInsetPixels: 0)
    }

    init(frames: [String]) {
        self.init(
            frames: frames,
            correction: .automatic(forFrameCount: frames.count),
            icon: nil,
            maxIconSize: 0,
            minimumInsetPixels: 0
        )
    }

    init(
        frames: [String],
        correction: AppQRCodeGenerator.CorrectionLevel,
        icon: ImageResource?,
        maxIconSize: CGFloat,
        minimumInsetPixels: CGFloat
    ) {
        self.request = GenerationRequest(frames: frames, correction: correction)
        self.icon = icon
        self.maxIconSize = maxIconSize
        self.minimumInsetPixels = minimumInsetPixels
    }

    var body: some View {
        GeometryReader { geometry in
            let canvasPixels = floor(max(0, min(geometry.size.width, geometry.size.height)) * displayScale)
            let canvasSide = canvasPixels / displayScale
            let presentation = presentation(canvasPixels: canvasPixels)

            Group {
                switch presentation {
                case let .ready(frames):
                    AppQRCodePlayback(frames: frames, icon: icon)
                        .id(request)
                case .loading:
                    // TODO: Replace with AppProgressRing
                    ProgressView().tint(.icon.subtle)
                case .failed, .insufficientSpace:
                    failure(availableSide: canvasSide)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("QR code")
            .accessibilityValue(presentation.accessibilityValue)
            .accessibilityAddTraits(.isImage)
        }
        .aspectRatio(1, contentMode: .fit)
        .task(id: request) {
            await generate()
        }
    }

    private func presentation(canvasPixels: CGFloat) -> Presentation {
        switch state {
        case let .success(completed, images) where completed == request:
            var frames: [FrameLayout] = []
            frames.reserveCapacity(images.count)

            for image in images {
                guard let frame = FrameLayout(
                    image: image,
                    canvasPixels: canvasPixels,
                    displayScale: displayScale,
                    minimumInsetPixels: minimumInsetPixels,
                    maxIconSize: maxIconSize
                ) else {
                    return .insufficientSpace
                }
                frames.append(frame)
            }
            return .ready(frames)
        case let .failure(completed) where completed == request:
            return .failed
        default:
            return .loading
        }
    }

    private func failure(availableSide: CGFloat) -> some View {
        let side = max(0, min(failureIconSize, availableSide))
        return Image(.Icons.warningFill)
            .resizable()
            .scaledToFit()
            .frame(width: side, height: side)
            .foregroundStyle(.feedback.warning.accent)
    }

    private func generate() async {
        guard !Task.isCancelled else { return }
        if case let .success(completed, _) = state, completed == request { return }
        state = .loading
        do {
            let images = try await AppQRCodeGenerator.shared.generate(
                frames: request.frames,
                correction: request.correction
            )
            try Task.checkCancellation()
            state = .success(request, images)
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled else { return }
            state = .failure(request)
        }
    }
}

private struct AppQRCodePlayback: View {
    let frames: [AppQRCodeSymbol.FrameLayout]
    let icon: ImageResource?

    @State private var index = 0

    var body: some View {
        let frame = frames[index]

        Image(decorative: frame.image, scale: frame.displayScale)
            .resizable()
            .interpolation(.none)
            .frame(width: frame.bitmapSide, height: frame.bitmapSide)
            .overlay {
                if let icon {
                    Image(icon)
                        .renderingMode(.original)
                        .resizable()
                        .scaledToFit()
                        .frame(width: frame.iconSide, height: frame.iconSide)
                        .accessibilityHidden(true)
                }
            }
            .padding(frame.extraPadding)
            .background(.white)
            .task {
                guard frames.count > 1 else { return }
                do {
                    while !Task.isCancelled {
                        try await Task.sleep(for: AppQRCodeSymbolMetrics.frameInterval)
                        try Task.checkCancellation()
                        index = (index + 1) % frames.count
                    }
                } catch {
                    return
                }
            }
    }
}
