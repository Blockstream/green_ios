import SwiftUI

struct AppProgressBarStyle: ProgressViewStyle {
    func makeBody(configuration: Configuration) -> some View {
        AppProgressBarIndicator(fractionCompleted: configuration.fractionCompleted)
    }
}

private struct AppProgressBarIndicator: View {
    let fractionCompleted: Double?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutDirection) private var layoutDirection

    @ScaledMetric(relativeTo: AppTypography.Label.m.relativeTo) private var trackHeight: CGFloat = 6

    private let segmentFraction: CGFloat = 0.3
    private let animationDuration: TimeInterval = 1.5

    private var clampedFractionCompleted: Double? {
        guard let fractionCompleted else { return nil }
        let sanitized = fractionCompleted.isFinite ? fractionCompleted : 0
        return min(max(sanitized, 0), 1)
    }

    var body: some View {
        GeometryReader { geometry in
            track
                .overlay {
                    indicatorFill(width: geometry.size.width)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                        .clipShape(Capsule())
                }
        }
        .frame(height: trackHeight)
        .accessibilityElement(children: .ignore)
    }

    @ViewBuilder
    private var track: some View {
        if #available(iOS 26.0, *), AppInterfaceStyle.usesLiquidGlass {
            Color.clear
                .glassEffect(.regular.tint(.surface.raised), in: Capsule())
        } else {
            Capsule()
                .fill(.surface.raised)
        }
    }

    @ViewBuilder
    private func indicatorFill(width: CGFloat) -> some View {
        let safeWidth = max(0, width.isFinite ? width : 0)

        if let clampedFractionCompleted {
            Capsule()
                .fill(.action.primary)
                .frame(width: safeWidth * clampedFractionCompleted)
                .animation(
                    reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 1),
                    value: clampedFractionCompleted
                )
        } else {
            TimelineView(.animation) { context in
                let phase = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: animationDuration) / animationDuration
                let segmentWidth = safeWidth * segmentFraction
                let offset = reduceMotion ? (safeWidth - segmentWidth) / 2 : (safeWidth + segmentWidth) * phase - segmentWidth

                Capsule()
                    .fill(.action.primary)
                    .opacity(pulseOpacity(for: phase))
                    .frame(width: segmentWidth)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .offset(x: layoutDirection == .rightToLeft ? -offset : offset)
            }
        }
    }

    private func pulseOpacity(for phase: Double) -> Double {
        guard reduceMotion else { return 1 }
        let minOpacity = 0.35
        let normalizedWave = (1 + cos(phase * 2 * .pi)) / 2
        return minOpacity + (1 - minOpacity) * normalizedWave
    }
}

extension ProgressViewStyle where Self == AppProgressBarStyle {
    static var appProgressBar: AppProgressBarStyle {
        AppProgressBarStyle()
    }
}

struct AppProgressBar: View {
    private let value: Double?
    private let total: Double

    init() {
        self.value = nil
        self.total = 1
    }

    init(value: Double?, total: Double = 1) {
        let sanitizedTotal = total.isFinite && total > 0 ? total : 1
        self.total = sanitizedTotal

        if let value {
            let sanitizedValue = value.isFinite ? value : 0
            self.value = min(max(sanitizedValue, 0), sanitizedTotal)
        } else {
            self.value = nil
        }
    }

    var body: some View {
        ProgressView(value: value, total: total)
            .progressViewStyle(.appProgressBar)
    }
}
