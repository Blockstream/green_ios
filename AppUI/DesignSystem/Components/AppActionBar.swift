import SwiftUI

struct AppActionBar<Content: View>: View {
    private let content: Content
    private let spacing: CGFloat = 8

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        if #available(iOS 26.0, *), AppInterfaceStyle.usesLiquidGlass {
            GlassEffectContainer(spacing: spacing) {
                row
            }
        } else {
            row
        }
    }

    private var row: some View {
        HStack(spacing: spacing) {
            content
        }
    }
}
