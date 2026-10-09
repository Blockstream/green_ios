import SwiftUI

protocol AppNavigationBarTrailingComponent: ToolbarContent {
    associatedtype ButtonView: View
    @ViewBuilder var button: ButtonView { get }
}

struct AppNavigationBarTrailingGroup<First: AppNavigationBarTrailingComponent, Second: AppNavigationBarTrailingComponent>: ToolbarContent {
    private let first: First
    private let second: Second

    init(first: () -> First, second: () -> Second) {
        self.first = first()
        self.second = second()
    }

    var body: some ToolbarContent {
        if #available(iOS 26.0, *), AppInterfaceStyle.usesLiquidGlass {
            first
            ToolbarSpacer(.fixed, placement: .topBarTrailing)
            second
        } else {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 12) {
                    first.button
                    second.button
                }
                .buttonStyle(.plain)
            }
        }
    }
}
