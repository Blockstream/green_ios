import SwiftUI

struct AppTabBarItem<ID: Hashable>: Identifiable, Equatable {
    let id: ID
    let title: String
    let icon: ImageResource
    let selectedIcon: ImageResource?
    let showsBadge: Bool

    init(
        id: ID,
        title: String,
        icon: ImageResource,
        selectedIcon: ImageResource? = nil,
        showsBadge: Bool = false,
    ) {
        self.id = id
        self.title = title
        self.icon = icon
        self.selectedIcon = selectedIcon
        self.showsBadge = showsBadge
    }
}

struct AppTabBar<Selection: Hashable, Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.displayScale) private var displayScale

    @Binding private var selection: Selection

    private let items: [AppTabBarItem<Selection>]
    private let content: (Selection) -> Content

    init(selection: Binding<Selection>, items: [AppTabBarItem<Selection>], @ViewBuilder content: @escaping (Selection) -> Content) {
        _selection = selection
        self.items = items
        self.content = content
    }

    var body: some View {
        Group {
            if #available(iOS 26.0, *), AppInterfaceStyle.usesLiquidGlass {
                liquidGlassTabView
            } else {
                legacyTabView
            }
        }
        .tint(.icon.base)
    }

    @available(iOS 26.0, *)
    private var liquidGlassTabView: some View {
        TabView(selection: $selection) {
            ForEach(items) { item in
                Tab(value: item.id) {
                    content(item.id)
                } label: {
                    tabLabel(for: item)
                }
            }
        }
    }

    private var legacyTabView: some View {
        TabView(selection: $selection) {
            ForEach(items) { item in
                content(item.id)
                    .tabItem {
                        tabLabel(for: item)
                    }
                    .tag(item.id)
            }
        }
    }

    private func tabLabel(for item: AppTabBarItem<Selection>) -> some View {
        Label {
            Text(item.title)
        } icon: {
            tabIcon(for: item, isSelected: selection == item.id)
        }
    }

    @ViewBuilder
    private func tabIcon(for item: AppTabBarItem<Selection>, isSelected: Bool) -> some View {
        if AppInterfaceStyle.usesLiquidGlass && !item.showsBadge {
            Image(item.iconResource(isSelected: isSelected))
                .renderingMode(.template)
        } else {
            // Original rendering preserves legacy colors and the small red badge
            Image(uiImage: item.renderedImage(isSelected: isSelected, colorScheme: colorScheme, displayScale: displayScale))
                .renderingMode(.original)
        }
    }
}

private extension AppTabBarItem {
    func iconResource(isSelected: Bool) -> ImageResource {
        AppInterfaceStyle.usesLiquidGlass && isSelected ? selectedIcon ?? icon : icon
    }

    func renderedImage(isSelected: Bool, colorScheme: ColorScheme, displayScale: CGFloat) -> UIImage {
        let traits = UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light)
        let iconColor: Color = AppInterfaceStyle.usesLiquidGlass || isSelected ? .icon.base : .icon.subtle
        let color = UIColor(iconColor).resolvedColor(with: traits)
        let source = UIImage(resource: iconResource(isSelected: isSelected))
            .withTintColor(color, renderingMode: .alwaysOriginal)
        guard showsBadge else { return source }

        let format = UIGraphicsImageRendererFormat()
        format.scale = displayScale
        let renderer = UIGraphicsImageRenderer(size: source.size, format: format)
        let badgeColor = UIColor(.feedback.negative.accent).resolvedColor(with: traits)

        return renderer.image { context in
            source.draw(at: .zero)

            let diameter: CGFloat = 6
            let borderWidth: CGFloat = 1
            let badgeRect = CGRect(
                x: source.size.width - diameter - borderWidth,
                y: borderWidth,
                width: diameter,
                height: diameter
            )
            context.cgContext.saveGState()
            context.cgContext.setBlendMode(.clear)
            context.cgContext.fillEllipse(in: badgeRect.insetBy(dx: -borderWidth, dy: -borderWidth))
            context.cgContext.restoreGState()
            context.cgContext.setFillColor(badgeColor.cgColor)
            context.cgContext.fillEllipse(in: badgeRect)
        }
        .withRenderingMode(.alwaysOriginal)
    }
}
