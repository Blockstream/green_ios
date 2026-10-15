import SwiftUI

public struct DemoHomeView: View {
    private let onDemoWalletView: () -> Void
    private let onDemoSettingsView: () -> Void

    public init(
        onDemoWalletView: @escaping () -> Void = {},
        onDemoSettingsView: @escaping () -> Void = {}
    ) {
        self.onDemoWalletView = onDemoWalletView
        self.onDemoSettingsView = onDemoSettingsView
    }

    public var body: some View {
        VStack(spacing: 16) {
            AppButton("Demo View", variant: .primary, size: .lg) {
                self.onDemoWalletView()
            }
            AppButton("Settings Demo View", variant: .primary, size: .lg) {
                self.onDemoSettingsView()
            }
        }
        .padding(20)
        .navigationTitle("Demo Home")
    }
}

#Preview {
    DemoHomeView()
}
