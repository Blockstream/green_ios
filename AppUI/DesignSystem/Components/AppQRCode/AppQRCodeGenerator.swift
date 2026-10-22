import CoreGraphics
import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation

actor AppQRCodeGenerator {
    static let shared = AppQRCodeGenerator()

    enum CorrectionLevel: String, Sendable {
        case low = "L"
        case medium = "M"
        case quartile = "Q"
        case high = "H"

        static func automatic(forFrameCount count: Int) -> Self {
            count > 1 ? .low : .medium
        }
    }

    enum GenerationError: Error, Equatable {
        case emptyContent
        case encodingFailed
        case renderingFailed
    }

    static let quietZoneModules = 4
    private static let coreImageBorderModules = 1

    private let context = CIContext(options: [
        .workingColorSpace: NSNull(),
        .useSoftwareRenderer: false
    ])

    func generate(frames: [String], correction: CorrectionLevel) throws -> [CGImage] {
        try Task.checkCancellation()
        guard !frames.isEmpty else { throw GenerationError.emptyContent }
        return try frames.map { try generate(text: $0, correction: correction) }
    }

    func generate(text: String, correction: CorrectionLevel = .medium) throws -> CGImage {
        try Task.checkCancellation()
        guard !text.isEmpty else { throw GenerationError.emptyContent }

        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = correction.rawValue

        guard let output = filter.outputImage else { throw GenerationError.encodingFailed }
        let bounds = output.extent.integral
        guard bounds.width > CGFloat(Self.coreImageBorderModules * 2),
              bounds.height > CGFloat(Self.coreImageBorderModules * 2) else {
            throw GenerationError.encodingFailed
        }

        // Core Image includes a 1-module white border; clamp to extend it to the 4-module quiet zone
        let extraQuietZone = CGFloat(Self.quietZoneModules - Self.coreImageBorderModules)
        let paddedBounds = bounds.insetBy(dx: -extraQuietZone, dy: -extraQuietZone)

        guard let result = context.createCGImage(
            output.clampedToExtent(),
            from: paddedBounds,
            format: .RGBA8,
            colorSpace: CGColorSpaceCreateDeviceRGB(),
            deferred: false
        ) else {
            throw GenerationError.renderingFailed
        }
        try Task.checkCancellation()
        return result
    }
}
