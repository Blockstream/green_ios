import SwiftUI

struct AppNavigationBarTrailingTextAction: AppNavigationBarTrailingComponent {
    let title: String
    let action: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) { button }
    }

    var button: some View {
        Button(action: action) {
            Text(title)
                .font(.label.mMedium)
                .foregroundStyle(.text.brand)
                .lineLimit(1)
                .frame(minWidth: 44, minHeight: 44)
                .fixedSize(horizontal: true, vertical: false)
        }
        .accessibilityLabel(title)
    }
}

struct AppNavigationBarTrailingWalletChip: AppNavigationBarTrailingComponent {
    let title: String
    let action: () -> Void

    private let iconSize: CGFloat = 16

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) { button }
    }

    var button: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: 8) {
                Text(title)
                    .font(.label.lMedium)
                    .foregroundStyle(.text.brand)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: 180, alignment: .leading)

                if AppInterfaceStyle.usesLiquidGlass {
                    walletIcon.foregroundStyle(.icon.brand)
                } else {
                    walletIcon
                        .foregroundStyle(.icon.inverse)
                        .frame(width: 28, height: 28)
                        .background(.action.primary)
                        .clipShape(Circle())
                }
            }
            .fixedSize(horizontal: true, vertical: false)
            .frame(minHeight: 44)
        }
        .accessibilityLabel(title)
    }

    private var walletIcon: some View {
        Image(.Icons.walletLight)
            .resizable()
            .scaledToFit()
            .frame(width: iconSize, height: iconSize)
    }
}

struct AppNavigationBarTrailingIconButton: AppNavigationBarTrailingComponent {
    enum Style {
        case plain
        case bordered
    }

    let style: Style
    let image: ImageResource
    let accessibilityLabel: String
    let action: () -> Void

    private let iconSize: CGFloat = 24

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            if #available(iOS 26.0, *), AppInterfaceStyle.usesLiquidGlass {
                button.buttonBorderShape(.circle)
            } else {
                button
            }
        }
    }

    var button: some View {
        Button(action: action) {
            if AppInterfaceStyle.usesLiquidGlass {
                icon
            } else if style == .plain {
                icon.frame(width: 44, height: 44)
            } else {
                icon
                    .frame(width: 44, height: 44)
                    .background(.surface.base)
                    .clipShape(Circle())
                    .overlay {
                        Circle().strokeBorder(.border.subtle, lineWidth: 1)
                    }
            }
        }
        .accessibilityLabel(accessibilityLabel)
    }

    private var icon: some View {
        Image(image)
            .resizable()
            .scaledToFit()
            .frame(width: iconSize, height: iconSize)
            .foregroundStyle(.icon.base)
    }
}

struct AppNavigationBarTrailingAvatarButton: AppNavigationBarTrailingComponent {
    enum Content {
        case icon(ImageResource)
        case initials(String)
    }

    enum Badge: Equatable {
        case add
        case warning
        case dot

        var accessibilityValue: Text {
            switch self {
            case .add: Text("Account setup required")
            case .warning: Text("Action required")
            case .dot: Text("Action required attention")
            }
        }
    }

    let content: Content
    let badge: Badge?
    let accessibilityLabel: String
    let action: () -> Void

    init(
        content: Content,
        badge: Badge? = nil,
        accessibilityLabel: String,
        action: @escaping () -> Void
    ) {
        self.content = content
        self.badge = badge
        self.accessibilityLabel = accessibilityLabel
        self.action = action
    }

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            button
        }
        .withoutSharedLiquidGlassBackground()
    }

    var button: some View {
        Button(action: action) {
            Group {
                switch content {
                case let .icon(image):
                    Image(image)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                        .foregroundStyle(.icon.base)
                case let .initials(initials):
                    Text(initials)
                        .font(.label.lMedium)
                        .foregroundStyle(.text.primary)
                        .lineLimit(1)
                        .offset(y: 2)
                }
            }
            .modifier(AppNavigationBarAvatarLabelSurface())
        }
        .modifier(AppNavigationBarAvatarButtonSurface())
        .modifier(AppNavigationBarAvatarBadgeOverlay(badge: badge))
        .accessibilityLabel(accessibilityLabel)
    }
}
