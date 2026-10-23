import SwiftUI

enum AppLinkConfiguration {
    enum Size {
        case m, l

        var typography: AppTypography.Style {
            switch self {
            case .m:
                return .label.mMedium
            case .l:
                return .label.lMedium
            }
        }
    }
}

struct AppLinkStyle: ButtonStyle {
    let size: AppLinkConfiguration.Size

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        return render(configuration.label)
    }

    func render<Label: View>(_ label: Label) -> some View {
        return label
            .font(size.typography)
            .underline()
            .foregroundStyle(isEnabled ? Color.text.brand : Color.text.disabled)
            .contentShape(Rectangle())
    }
}

extension ButtonStyle where Self == AppLinkStyle {
    static func appLink(size: AppLinkConfiguration.Size) -> AppLinkStyle {
        AppLinkStyle(size: size)
    }
}

struct AppLink<Content: View>: View {
    let size: AppLinkConfiguration.Size
    let action: () -> Void
    let label: Content

    init(
        size: AppLinkConfiguration.Size,
        action: @escaping () -> Void,
        @ViewBuilder label: () -> Content
    ) {
        self.size = size
        self.action = action
        self.label = label()
    }

    var body: some View {
        Button(action: action) {
            label
        }
        .buttonStyle(.appLink(size: size))
    }
}

extension AppLink where Content == AppLinkLabel {
    init(
        _ title: LocalizedStringKey,
        size: AppLinkConfiguration.Size,
        hasIcon: Bool = true,
        action: @escaping () -> Void
    ) {
        self.init(size: size, action: action) {
            AppLinkLabel(title: title, size: size, hasIcon: hasIcon)
        }
    }
}

struct AppLinkLabel: View {
    let title: LocalizedStringKey
    let size: AppLinkConfiguration.Size
    let hasIcon: Bool

    var body: some View {
        HStack(spacing: 4) {
            Text(title)
                .font(size.typography)

            if hasIcon {
                Image(.Icons.arrowSquareOutLight)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 16, height: 16)
                    .accessibilityHidden(true)
            }
        }
    }
}
