import SwiftUI

enum AppActionTileConfiguration {
    enum State {
        case normal
        case pressed
        case disabled
    }

    struct Appearance {
        static let typography: AppTypography.Style = .label.m

        let foreground: Color
        let background: Color
        let borderColor: Color
        let opacity: Double

        static func appearance(for state: State) -> Appearance {
            switch state {
            case .normal:
                return Appearance(foreground: .text.subtle, background: .surface.base, borderColor: .border.subtle, opacity: 1)
            case .pressed:
                return Appearance(foreground: .text.subtle, background: .surface.raised, borderColor: .border.bold, opacity: 1)
            case .disabled:
                return Appearance(foreground: .text.subtle, background: .surface.base, borderColor: .border.subtle, opacity: 0.4)
            }
        }
    }
}

private typealias Appearance = AppActionTileConfiguration.Appearance

struct AppActionTileStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let state = getState(isPressed: configuration.isPressed)
        return render(configuration.label, state: state)
    }

    func render<Label: View>(_ label: Label, state: AppActionTileConfiguration.State) -> some View {
        let appearance = Appearance.appearance(for: state)
        let shape = RoundedRectangle(cornerRadius: 4)

        return label
            .font(Appearance.typography)
            .foregroundStyle(appearance.foreground)
            .padding(.vertical, 16)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .modifier(AppActionTileSurface(state: state, appearance: appearance))
            .contentShape(shape)
    }

    private func getState(isPressed: Bool) -> AppActionTileConfiguration.State {
        if !isEnabled { return .disabled }
        if isPressed { return .pressed }
        return .normal
    }
}

private struct AppActionTileSurface: ViewModifier {
    let state: AppActionTileConfiguration.State
    let appearance: Appearance

    @ViewBuilder
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 4)

        if #available(iOS 26.0, *), AppInterfaceStyle.usesLiquidGlass {
            let normalAppearance = Appearance.appearance(for: .normal)

            content
                .opacity(appearance.opacity)
                .glassEffect(
                    .regular
                        .tint(normalAppearance.background)
                        .interactive(state != .disabled),
                    in: shape
                )
        } else {
            content
                .background(shape.fill(appearance.background))
                .overlay {
                    shape
                        .strokeBorder(appearance.borderColor, lineWidth: 1)
                        .allowsHitTesting(false)
                }
                .opacity(appearance.opacity)
        }
    }
}

extension ButtonStyle where Self == AppActionTileStyle {
    static var appActionTile: AppActionTileStyle {
        AppActionTileStyle()
    }
}

struct AppActionTile<Content: View>: View {
    let icon: Image
    let action: () -> Void
    let label: () -> Content

    init(
        icon: ImageResource,
        action: @escaping () -> Void,
        @ViewBuilder label: @escaping () -> Content
    ) {
        self.icon = Image(icon)
        self.action = action
        self.label = label
    }

    var body: some View {
        Button(action: action) {
            AppActionTileLabel(icon: icon, label: label())
        }
        .buttonStyle(.appActionTile)
    }
}

extension AppActionTile where Content == Text {
    init(_ title: LocalizedStringKey, icon: ImageResource, action: @escaping () -> Void) {
        self.init(icon: icon, action: action) {
            Text(title)
        }
    }
}

struct AppActionTileLabel<Content: View>: View {
    let icon: Image
    let label: Content

    @ScaledMetric(relativeTo: Appearance.typography.relativeTo) private var iconSize: CGFloat = 20
    @ScaledMetric(relativeTo: Appearance.typography.relativeTo) private var labelLineHeight: CGFloat = Appearance.typography.lineHeight

    var body: some View {
        VStack(spacing: 4) {
            icon
                .resizable()
                .scaledToFit()
                .frame(width: iconSize, height: iconSize)
                .foregroundStyle(.icon.base)
                .accessibilityHidden(true)
            label
                .font(Appearance.typography)
                .lineLimit(1)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: labelLineHeight)
        }
    }
}
