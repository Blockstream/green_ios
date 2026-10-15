import SwiftUI

public struct DemoSettingsBottomSheetHostView: View {
    private enum PendingAction {
        case cancel
        case enter
    }

    private let onCancel: () -> Void
    private let onEnter: () -> Void

    public init(
        onCancel: @escaping () -> Void,
        onEnter: @escaping () -> Void
    ) {
        self.onCancel = onCancel
        self.onEnter = onEnter
    }

    public var body: some View {
        AppBottomSheetBridgeHost(title: "SwiftUI Demo", onDismiss: handleSheetDismissed) { dismiss in
            VStack(alignment: .leading, spacing: 16) {
                Text("This is a demo bottom sheet.")
                    .font(.body.m)
                    .foregroundStyle(.text.primary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 12) {
                    AppButton(
                        "Cancel",
                        variant: .secondary,
                        size: .md
                    ) {
                        dismiss(.cancel)
                    }

                    AppButton(
                        "Enter Demo",
                        variant: .primary,
                        size: .md
                    ) {
                        dismiss(.enter)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
        }
    }

    private func handleSheetDismissed(_ action: PendingAction?) {
        switch action {
        case .enter:
            onEnter()
        default:
            onCancel()
        }
    }
}

#Preview {
    DemoSettingsBottomSheetHostView(
        onCancel: {},
        onEnter: {}
    )
    .preferredColorScheme(.dark)
}
