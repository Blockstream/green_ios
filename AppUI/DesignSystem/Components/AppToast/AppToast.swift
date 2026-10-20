import SwiftUI

enum AppToastConfiguration {
    enum Variant: Equatable, Sendable {
        case positive
        case negative
        case neutral

        var background: Color {
            switch self {
            case .positive:
                return .feedback.positive.fill
            case .negative:
                return .feedback.negative.fill
            case .neutral:
                return .surface.raised
            }
        }
    }
}

struct AppToastItem: Identifiable, Equatable {
    let id = UUID()
    let message: LocalizedStringResource
    let variant: AppToastConfiguration.Variant

    init(_ message: LocalizedStringResource, variant: AppToastConfiguration.Variant = .neutral) {
        self.message = message
        self.variant = variant
    }
}

struct AppToast: View {
    let item: AppToastItem
    let onDismiss: () -> Void

    private let dismissalSwipeDistance: CGFloat = 24

    var body: some View {
        Button(action: onDismiss) {
            Text(item.message)
                .font(.label.lSemiBold)
                .foregroundStyle(.text.primary)
                .multilineTextAlignment(.center)
                .padding(.vertical, 12)
                .padding(.horizontal, 20)
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Dismisses this message")
        .background(item.variant.background, ignoresSafeAreaEdges: .top)
        .simultaneousGesture(
            DragGesture(minimumDistance: dismissalSwipeDistance)
                .onEnded { value in
                    if value.translation.height <= -dismissalSwipeDistance,
                       abs(value.translation.height) > abs(value.translation.width) {
                        onDismiss()
                    }
                }
        )
    }
}
