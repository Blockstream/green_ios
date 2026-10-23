import SwiftUI

struct AppNavigationBarAvatarButtonSurface: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *), AppInterfaceStyle.usesLiquidGlass {
            content
                .buttonStyle(.plain)
                .frame(width: 44, height: 44)
                .contentShape(Circle())
                .glassEffect(.regular.interactive(), in: Circle())
        } else {
            content
                .buttonStyle(.plain)
                .frame(width: 44, height: 44)
        }
    }
}

struct AppNavigationBarAvatarBadgeView: View {
    let badge: AppNavigationBarTrailingAvatarButton.Badge

    var body: some View {
        switch badge {
        case .dot:
            Circle()
                .fill(.feedback.negative.accent)
                .frame(width: 8, height: 8)
                .padding(1)
                .background(Circle().fill(.surface.base))
        case .add, .warning:
            Circle()
                .fill(badge == .add ? Color.icon.brand : Color.feedback.warning.accent)
                .frame(width: 16, height: 16)
                .overlay {
                    Image(badge == .add ? .Icons.plusBold : .Icons.exclamationMarkBold)
                        .resizable()
                        .foregroundStyle(.action.onPrimary)
                        .frame(width: 8, height: 8)
                }
        }
    }
}

struct AppNavigationBarAvatarBadgeOverlay: ViewModifier {
    let badge: AppNavigationBarTrailingAvatarButton.Badge?

    func body(content: Content) -> some View {
        content.overlay(alignment: badge == .dot ? .topTrailing : .bottomTrailing) {
            if let badge {
                AppNavigationBarAvatarBadgeView(badge: badge)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }
}

struct AppNavigationBarAvatarLabelSurface: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if AppInterfaceStyle.usesLiquidGlass {
            content.frame(width: 44, height: 44)
        } else {
            content
                .frame(width: 44, height: 44)
                .background(.surface.base)
                .clipShape(Circle())
                .overlay {
                    Circle().strokeBorder(.border.bold, lineWidth: 1)
                }
        }
    }
}
