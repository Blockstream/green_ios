import SwiftUI

enum AppAlertBannerConfiguration {
    enum Feedback {
        case error
        case warning
        case info

        var backgroundColor: Color {
            switch self {
            case .error: return .feedback.negative.fill
            case .warning: return .feedback.warning.fill
            case .info: return .feedback.info.fill
            }
        }

        var borderColor: Color {
            switch self {
            case .error: return .feedback.negative.stroke
            case .warning: return .feedback.warning.stroke
            case .info: return .feedback.info.stroke
            }
        }

        var iconColor: Color {
            switch self {
            case .error: return .feedback.negative.accent
            case .warning: return .feedback.warning.accent
            case .info: return .feedback.info.accent
            }
        }

        var icon: ImageResource {
            switch self {
            case .error: return .Icons.warningDiamondFill
            case .warning: return .Icons.warningFill
            case .info: return .Icons.infoFill
            }
        }

        var accessibilityLabel: LocalizedStringResource {
            switch self {
            case .error: return .idError
            case .warning: return "Warning"
            case .info: return "Info"
            }
        }
    }
}

@MainActor
struct AppAlertBannerButton {
    let title: LocalizedStringResource
    let action: () -> Void

    init(_ title: LocalizedStringResource, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }
}

@MainActor
struct AppAlertBannerLink {
    let title: LocalizedStringResource
    let hasIcon: Bool
    let action: () -> Void

    init(_ title: LocalizedStringResource, hasIcon: Bool = true, action: @escaping () -> Void) {
        self.title = title
        self.hasIcon = hasIcon
        self.action = action
    }
}

@MainActor
@resultBuilder
enum AppAlertBannerActionsBuilder {
    static func buildBlock() -> EmptyView {
        EmptyView()
    }

    static func buildBlock(_ link: AppAlertBannerLink) -> some View {
        AppLink(link.title, size: .l, hasIcon: link.hasIcon, action: link.action)
    }

    static func buildBlock(_ primary: AppAlertBannerButton) -> some View {
        ViewThatFits(in: .horizontal) {
            buttonView(for: primary, variant: .primaryInverted)
                .fixedSize(horizontal: true, vertical: false)
            buttonView(for: primary, variant: .primaryInverted)
        }
    }

    static func buildBlock(_ primary: AppAlertBannerButton, _ secondary: AppAlertBannerButton) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                buttonView(for: primary, variant: .primaryInverted)
                    .fixedSize(horizontal: true, vertical: false)
                buttonView(for: secondary, variant: .secondaryInverted)
                    .fixedSize(horizontal: true, vertical: false)
            }
            VStack(spacing: 8) {
                buttonView(for: primary, variant: .primaryInverted)
                buttonView(for: secondary, variant: .secondaryInverted)
            }
        }
    }

    private static func buttonView(for button: AppAlertBannerButton, variant: AppButtonConfiguration.Variant) -> some View {
        AppButton(
            button.title,
            variant: variant,
            size: .sm,
            action: button.action
        )
    }
}

struct AppAlertBanner<Actions: View>: View {
    private let title: LocalizedStringResource
    private let message: LocalizedStringResource
    private let feedback: AppAlertBannerConfiguration.Feedback
    private let onDismiss: (() -> Void)?
    private let actions: Actions

    private let shape = RoundedRectangle(cornerRadius: 8)

    init(
        title: LocalizedStringResource,
        message: LocalizedStringResource,
        feedback: AppAlertBannerConfiguration.Feedback,
        onDismiss: (() -> Void)? = nil,
        @AppAlertBannerActionsBuilder actions: () -> Actions = {
            AppAlertBannerActionsBuilder.buildBlock()
        }
    ) {
        self.title = title
        self.message = message
        self.feedback = feedback
        self.onDismiss = onDismiss
        self.actions = actions()
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(feedback.icon)
                .resizable()
                .scaledToFit()
                .frame(width: 24, height: 24)
                .foregroundStyle(feedback.iconColor)
                .padding(.vertical, 8)
                .accessibilityLabel(feedback.accessibilityLabel)

            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    // TODO: Review multiline alert title line height with design and use the agreed typography token
                    Text(title)
                        .font(.label.lSemiBold)
                        .foregroundStyle(.text.primary)

                    Text(message)
                        .font(.label.m)
                        .foregroundStyle(.text.subtle)
                        .lineLimit(3)
                        .truncationMode(.tail)
                }
                .accessibilityElement(children: .combine)

                actions
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let onDismiss {
                Button(action: onDismiss) {
                    Image(.Icons.xLight)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                        .foregroundStyle(.icon.base)
                }
                .buttonStyle(.plain)
                .contentShape(Rectangle())
                .accessibilityLabel(.idClose)
            }
        }
        .padding([.leading, .bottom], 16)
        .padding([.top, .trailing], 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(AppAlertBannerSurface(feedback: feedback, shape: shape))
        .contentShape(shape)
    }
}

private struct AppAlertBannerSurface: ViewModifier {
    let feedback: AppAlertBannerConfiguration.Feedback
    let shape: RoundedRectangle

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *), AppInterfaceStyle.usesLiquidGlass {
            content
                .glassEffect(
                    .regular.tint(feedback.backgroundColor.opacity(0.7)),
                    in: shape
                )
        } else {
            content
                .background(feedback.backgroundColor, in: shape)
                .overlay {
                    shape
                        .strokeBorder(feedback.borderColor, lineWidth: 1)
                        .allowsHitTesting(false)
                }
        }
    }
}
