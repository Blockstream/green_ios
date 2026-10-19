import SwiftUI

struct AppProgressRingStyle: ProgressViewStyle {
    func makeBody(configuration: Configuration) -> some View {
        AppProgressRingIndicator(configuration: configuration)
    }
}

private struct AppProgressRingIndicator: View {
    let configuration: ProgressViewStyleConfiguration

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @ScaledMetric(relativeTo: AppTypography.Label.smSemiBold.relativeTo) private var diameter: CGFloat = 32
    @ScaledMetric(relativeTo: AppTypography.Label.smSemiBold.relativeTo) private var lineWidth: CGFloat = 1.5

    private let indeterminateArcFraction: Double = 0.25
    private let rotationDuration: TimeInterval = 1
    private let pulseDuration: TimeInterval = 1.5
    private let startAngleDegrees: Double = -90

    private var clampedFractionCompleted: Double? {
        guard let fractionCompleted = configuration.fractionCompleted else { return nil }
        let sanitized = fractionCompleted.isFinite ? fractionCompleted : 0
        return min(max(sanitized, 0), 1)
    }

    var body: some View {
        ring
            .padding(4)
    }

    @ViewBuilder
    private var ring: some View {
        if #available(iOS 26.0, *), AppInterfaceStyle.usesLiquidGlass {
            indicator
                .glassEffect(.regular, in: Circle())
        } else {
            indicator
        }
    }

    private var indicator: some View {
        ZStack {
            Circle()
                .strokeBorder(.surface.raised, lineWidth: lineWidth)

            if let clampedFractionCompleted {
                arc(fraction: clampedFractionCompleted)
                    .rotationEffect(.degrees(startAngleDegrees))
                    .animation(
                        reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 1),
                        value: clampedFractionCompleted
                    )
                configuration.currentValueLabel
                    .font(.label.smSemiBold)
                    .foregroundStyle(.text.subtle)
                    .lineLimit(1)
                    .padding(.horizontal, lineWidth + 2)
                    .transaction { $0.animation = nil }
            } else {
                TimelineView(.animation) { context in
                    let duration = reduceMotion ? pulseDuration : rotationDuration
                    let phase = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: duration) / duration
                    let rotationAngle = reduceMotion ? startAngleDegrees : phase * 360 + startAngleDegrees

                    arc(fraction: indeterminateArcFraction)
                        .opacity(pulseOpacity(for: phase))
                        .rotationEffect(.degrees(rotationAngle))
                }
            }
        }
        .frame(width: diameter, height: diameter)
        .accessibilityElement(children: .ignore)
    }

    private func arc(fraction: Double) -> some View {
        Circle()
            .inset(by: lineWidth / 2)
            .trim(from: 0, to: fraction)
            .stroke(.action.primary, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
    }

    private func pulseOpacity(for phase: Double) -> Double {
        guard reduceMotion else { return 1 }
        let minOpacity = 0.35
        let normalizedWave = (1 + cos(phase * 2 * .pi)) / 2
        return minOpacity + (1 - minOpacity) * normalizedWave
    }
}

extension ProgressViewStyle where Self == AppProgressRingStyle {
    static var appProgressRing: AppProgressRingStyle {
        AppProgressRingStyle()
    }
}

struct AppProgressRing: View {
    private let completed: Int?
    private let total: Int

    init() {
        self.completed = nil
        self.total = 1
    }

    init(completed: Int?, total: Int = 1) {
        let sanitizedTotal = max(1, total)
        self.total = sanitizedTotal
        self.completed = completed.map { min(max(0, $0), sanitizedTotal) }
    }

    private var progressView: some View {
        ProgressView(value: completed.map(Double.init), total: Double(total)) {
            EmptyView()
        } currentValueLabel: {
            if let completed {
                Text("\(completed)/\(total)")
                    .font(.label.smSemiBold)
                    .foregroundStyle(.text.subtle)
            }
        }
        .progressViewStyle(.appProgressRing)
    }

    var body: some View {
        if let completed {
            progressView
                .accessibilityValue(Text("\(completed) of \(total)"))
        } else {
            progressView
        }
    }
}
