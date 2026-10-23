import SwiftUI

struct DesignSystemActionTileAndBarCatalogView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            ActionTileStatesPreview()
            ActionTileAndBarInteractivePreview()
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(.surface.canvas)
    }
}

private struct ActionTileStatesPreview: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tile states")
                .font(.headline)
            HStack(alignment: .top, spacing: 8) {
                state("Default", state: .normal)
                state("Pressed", state: .pressed)
                state("Disabled", state: .disabled)
            }
        }
    }

    private func state(_ title: String, state: AppActionTileConfiguration.State) -> some View {
        VStack(spacing: 8) {
            AppActionTileStyle().render(
                AppActionTileLabel(icon: Image(.Icons.scanLight), label: Text("Action")),
                state: state
            )
            Text(title)
                .font(.caption)
                .foregroundStyle(.text.subtle)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct ActionTileAndBarInteractivePreview: View {
    @State private var isDisabled = false
    @State private var isSwapDisabled = false
    @State private var showsBuy = true
    @State private var lastAction = "None"

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Interactive")
                .font(.headline)

            AppActionBar {
                if showsBuy {
                    AppActionTile("Buy", icon: .Icons.coinsLight) {
                        lastAction = "Buy"
                    }
                }
                AppActionTile("Send", icon: .Icons.arrowLineUpLight) {
                    lastAction = "Send"
                }
                AppActionTile("Receive", icon: .Icons.arrowLineDownLight) {
                    lastAction = "Receive"
                }
                AppActionTile("Swap", icon: .Icons.arrowsDownUpLight) {
                    lastAction = "Swap"
                }
                .disabled(isSwapDisabled)
            }
            .disabled(isDisabled)

            Text("Last action: \(lastAction)")
                .font(.body.m)
                .foregroundStyle(.text.subtle)
            Toggle("Show Buy", isOn: $showsBuy)
            Toggle("Disable all actions", isOn: $isDisabled)
            Toggle("Disable Swap", isOn: $isSwapDisabled)
        }
    }
}

#Preview {
    DesignSystemActionTileAndBarCatalogView()
}
