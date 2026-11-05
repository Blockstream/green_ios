import SwiftUI

enum AppButtonConfiguration {
    enum Variant {
        case primary
        case secondary
        case tertiary
        case primaryInverted
        case negative
        case secondaryInverted
    }

    enum Size {
        case xs, sm, md, lg

        var verticalPadding: CGFloat {
            switch self {
            case .xs:
                return 4
            case .sm:
                return 8
            case .md:
                return 8
            case .lg:
                return 16
            }
        }

        var horizontalPadding: CGFloat {
            switch self {
            case .xs:
                return 8
            case .sm:
                return 12
            case .md:
                return 16
            case .lg:
                return 24
            }
        }

        var typography: AppTypography.Style {
            switch self {
            case .xs, .sm:
                return .label.mMedium
            case .md, .lg:
                return .label.lMedium
            }
        }
    }

    enum State {
        case normal
        case pressed
        case disabled
    }

    struct Appearance {
        let foreground: Color
        let background: Color
        let borderColor: Color?

        static func appearance(for variant: Variant, state: State) -> Appearance {
            switch (variant, state) {
            case (.primary, .normal):
                return Appearance(foreground: .action.onPrimary, background: .action.primary, borderColor: nil)
            case (.primary, .pressed):
                return Appearance(foreground: .text.brand, background: .action.pressed, borderColor: nil)
            case (.primary, .disabled):
                return Appearance(foreground: .text.disabled, background: .action.disabled, borderColor: nil)

            case (.secondary, .normal):
                return Appearance(foreground: .text.brand, background: .clear, borderColor: .border.brand)
            case (.secondary, .pressed):
                return Appearance(foreground: .text.brand, background: .action.pressed, borderColor: .border.brand)
            case (.secondary, .disabled):
                return Appearance(foreground: .text.disabled, background: .action.disabled, borderColor: nil)

            case (.tertiary, .normal):
                return Appearance(foreground: .text.brand, background: .clear, borderColor: nil)
            case (.tertiary, .pressed):
                return Appearance(foreground: .text.brand, background: .action.pressed, borderColor: nil)
            case (.tertiary, .disabled):
                return Appearance(foreground: .text.disabled, background: .action.disabled, borderColor: nil)

            case (.primaryInverted, .normal):
                return Appearance(foreground: .action.onPrimary, background: .action.primaryInverted, borderColor: nil)
            case (.primaryInverted, .pressed):
                return Appearance(foreground: .action.onPrimary, background: .action.primaryInvertedPressed, borderColor: nil)
            case (.primaryInverted, .disabled):
                return Appearance(foreground: .text.disabled, background: .action.primaryInvertedDisabled, borderColor: nil)

            case (.negative, .normal):
                return Appearance(foreground: .feedback.negative.accent, background: .clear, borderColor: .feedback.negative.accent)
            case (.negative, .pressed):
                return Appearance(foreground: .feedback.negative.accent, background: .feedback.negative.fill, borderColor: .feedback.negative.accent)
            case (.negative, .disabled):
                return Appearance(foreground: .text.disabled, background: .action.disabled, borderColor: nil)

            case (.secondaryInverted, .normal):
                return Appearance(foreground: .text.primary, background: .clear, borderColor: .border.inverse)
            case (.secondaryInverted, .pressed):
                return Appearance(foreground: .action.onPrimary, background: .action.primaryInvertedPressed, borderColor: .border.inverse)
            case (.secondaryInverted, .disabled):
                return Appearance(foreground: .text.disabled, background: .action.primaryInvertedDisabled, borderColor: nil)
            }
        }
    }
}

struct AppButtonStyle: ButtonStyle {
    let variant: AppButtonConfiguration.Variant
    let size: AppButtonConfiguration.Size

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let state = getState(isPressed: configuration.isPressed)
        return render(configuration.label, state: state)
    }

    @ViewBuilder
    func render<Label: View>(_ label: Label, state: AppButtonConfiguration.State) -> some View {
        let canApplyLiquidGlassStyle = AppInterfaceStyle.usesLiquidGlass && variant != .tertiary
        // Native glass owns pressed feedback; keep its tint and label contrast stable
        let appearanceState = canApplyLiquidGlassStyle && state == .pressed ? .normal : state
        let appearance = AppButtonConfiguration.Appearance.appearance(for: variant, state: appearanceState)
        let shape = RoundedRectangle(cornerRadius: 8)

        let content = label
            .font(size.typography)
            .foregroundStyle(appearance.foreground)
            .frame(minHeight: size.typography.lineHeight)
            .padding(.vertical, size.verticalPadding)
            .padding(.horizontal, size.horizontalPadding)
            .frame(maxWidth: .infinity)
            .contentShape(shape)

        if #available(iOS 26.0, *), canApplyLiquidGlassStyle {
            content
                .glassEffect(makeLiquidGlass(appearance: appearance, state: state), in: shape)
        } else {
            content
                .background(shape.fill(appearance.background))
                .overlay {
                    if let border = appearance.borderColor {
                        shape
                            .strokeBorder(border, lineWidth: 1)
                            .allowsHitTesting(false)
                    }
                }
        }
    }

    @available(iOS 26.0, *)
    private func makeLiquidGlass(appearance: AppButtonConfiguration.Appearance, state: AppButtonConfiguration.State) -> Glass {
        if state == .disabled {
            return .regular.tint(appearance.background).interactive(false)
        }

        let glass: Glass

        switch variant {
        case .primary, .primaryInverted:
            glass = .regular.tint(appearance.background)
        case .secondary, .negative, .secondaryInverted, .tertiary:
            glass = .regular
        }

        return glass.interactive()
    }

    private func getState(isPressed: Bool) -> AppButtonConfiguration.State {
        if !isEnabled { return .disabled }
        if isPressed { return .pressed }
        return .normal
    }
}

extension ButtonStyle where Self == AppButtonStyle {
    static func appButton(
        _ variant: AppButtonConfiguration.Variant,
        size: AppButtonConfiguration.Size,
    ) -> AppButtonStyle {
        AppButtonStyle(variant: variant, size: size)
    }
}

struct AppButton<Content: View>: View {
    let variant: AppButtonConfiguration.Variant
    let size: AppButtonConfiguration.Size
    let action: () -> Void
    let label: () -> Content

    init(
        variant: AppButtonConfiguration.Variant,
        size: AppButtonConfiguration.Size,
        action: @escaping () -> Void,
        @ViewBuilder label: @escaping () -> Content
    ) {
        self.variant = variant
        self.size = size
        self.action = action
        self.label = label
    }

    var body: some View {
        Button(action: action, label: label).buttonStyle(.appButton(variant, size: size))
    }
}

extension AppButton where Content == Text {
    init(
        _ title: LocalizedStringResource,
        variant: AppButtonConfiguration.Variant,
        size: AppButtonConfiguration.Size,
        action: @escaping () -> Void
    ) {
        self.init(variant: variant, size: size, action: action) {
            Text(title)
        }
    }
}
