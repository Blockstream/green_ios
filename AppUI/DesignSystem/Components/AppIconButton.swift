import SwiftUI

enum AppIconButtonConfiguration {
    enum Variant {
        case primary
        case secondary
    }

    enum Size {
        case sm, md, lg

        var padding: CGFloat {
            switch self {
            case .sm:
                return 4
            case .md:
                return 8
            case .lg:
                return 16
            }
        }

        var cornerRadius: CGFloat {
            switch self {
            case .sm:
                return 4
            case .md, .lg:
                return 8
            }
        }

        var borderWidth: CGFloat {
            self == .sm ? 0.6 : 1
        }

        var iconSize: CGFloat {
            self == .sm ? 16 : 24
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
                return Appearance(foreground: .icon.inverse, background: .action.primary, borderColor: nil)
            case (.primary, .pressed):
                return Appearance(foreground: .icon.brand, background: .action.pressed, borderColor: nil)

            case (.secondary, .normal):
                return Appearance(foreground: .icon.brand, background: .clear, borderColor: .border.brand)
            case (.secondary, .pressed):
                return Appearance(foreground: .icon.brand, background: .action.pressed, borderColor: .border.brand)

            case (_, .disabled):
                return Appearance(foreground: .icon.disabled, background: .action.disabled, borderColor: nil)
            }
        }
    }
}

struct AppIconButtonStyle: ButtonStyle {
    let variant: AppIconButtonConfiguration.Variant
    let size: AppIconButtonConfiguration.Size

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let state = getState(isPressed: configuration.isPressed)
        return render(configuration.label, state: state)
    }

    @ViewBuilder
    func render<Label: View>(_ label: Label, state: AppIconButtonConfiguration.State) -> some View {
        // Native glass owns pressed feedback; keep its tint and icon contrast stable
        let appearanceState = AppInterfaceStyle.usesLiquidGlass && state == .pressed ? .normal : state
        let appearance = AppIconButtonConfiguration.Appearance.appearance(for: variant, state: appearanceState)
        let shape = RoundedRectangle(cornerRadius: size.cornerRadius)

        let content = label
            .foregroundStyle(appearance.foreground)
            .frame(width: size.iconSize, height: size.iconSize)
            .padding(size.padding)
            .contentShape(shape)

        if #available(iOS 26.0, *), AppInterfaceStyle.usesLiquidGlass {
            content
                .glassEffect(makeLiquidGlass(appearance: appearance, state: state), in: shape)
        } else {
            content
                .background(shape.fill(appearance.background))
                .overlay {
                    if let border = appearance.borderColor {
                        shape
                            .strokeBorder(border, lineWidth: size.borderWidth)
                            .allowsHitTesting(false)
                    }
                }
        }
    }

    @available(iOS 26.0, *)
    private func makeLiquidGlass(appearance: AppIconButtonConfiguration.Appearance, state: AppIconButtonConfiguration.State) -> Glass {
        if state == .disabled {
            return .regular.tint(appearance.background).interactive(false)
        }

        let glass: Glass

        switch variant {
        case .primary:
            glass = .regular.tint(appearance.background)
        case .secondary:
            glass = .regular
        }

        return glass.interactive()
    }

    private func getState(isPressed: Bool) -> AppIconButtonConfiguration.State {
        if !isEnabled { return .disabled }
        if isPressed { return .pressed }
        return .normal
    }
}

extension ButtonStyle where Self == AppIconButtonStyle {
    static func appIconButton(
        _ variant: AppIconButtonConfiguration.Variant,
        size: AppIconButtonConfiguration.Size
    ) -> AppIconButtonStyle {
        AppIconButtonStyle(variant: variant, size: size)
    }
}

struct AppIconButton: View {
    private let image: ImageResource
    private let variant: AppIconButtonConfiguration.Variant
    private let size: AppIconButtonConfiguration.Size
    private let action: () -> Void

    init(
        image: ImageResource,
        variant: AppIconButtonConfiguration.Variant,
        size: AppIconButtonConfiguration.Size,
        action: @escaping () -> Void
    ) {
        self.image = image
        self.variant = variant
        self.size = size
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            AppIconButtonImageLabel(image: image)
        }
        .buttonStyle(.appIconButton(variant, size: size))
    }
}

struct AppIconButtonImageLabel: View {
    let image: ImageResource

    var body: some View {
        Image(image)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
    }
}
