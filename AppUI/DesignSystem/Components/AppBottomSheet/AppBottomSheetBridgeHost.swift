import SwiftUI

public struct AppBottomSheetBridgeHost<Action, SheetContent: View>: View {
    @Environment(\.dismiss) private var dismissHost

    @State private var isPresented = true
    @State private var pendingAction: Action?
    @State private var didPresentSheetContent = false
    @State private var didResolveDismissal = false

    private let title: LocalizedStringResource
    private let onDismiss: (Action?) -> Void
    private let content: (@escaping (Action?) -> Void) -> SheetContent

    private let presentationVerificationTimeoutNanoseconds: UInt64 = 1_500_000_000
    private let presentationVerificationPollIntervalNanoseconds: UInt64 = 50_000_000

    public init(
        title: LocalizedStringResource,
        onDismiss: @escaping (Action?) -> Void,
        @ViewBuilder content: @escaping (@escaping (Action?) -> Void) -> SheetContent
    ) {
        self.title = title
        self.onDismiss = onDismiss
        self.content = content
    }

    public var body: some View {
        Color.clear
            .ignoresSafeArea()
            .appBottomSheet(
                isPresented: $isPresented,
                title: title,
                onDismiss: handleSheetDismissed
            ) {
                content(dismiss)
                    .onAppear {
                        didPresentSheetContent = true
                    }
                    .onDisappear {
                        handleSheetContentDisappeared()
                    }
            }
            .task {
                await verifySheetWasPresented()
            }
    }

    private func dismiss(action: Action?) {
        pendingAction = action
        isPresented = false
    }

    private func handleSheetDismissed() {
        resolveDismissal(with: pendingAction)
    }

    private func handleSheetContentDisappeared() {
        guard didPresentSheetContent else { return }
        resolveDismissal(with: pendingAction)
    }

    private func verifySheetWasPresented() async {
        let deadline = ContinuousClock.now + .nanoseconds(Int64(presentationVerificationTimeoutNanoseconds))

        while ContinuousClock.now < deadline {
            if !isPresented || didPresentSheetContent {
                return
            }

            try? await Task.sleep(nanoseconds: presentationVerificationPollIntervalNanoseconds)
        }

        guard isPresented, !didPresentSheetContent else { return }
        resolveDismissal(with: nil, dismissOuterHost: true)
    }

    private func resolveDismissal(with action: Action?, dismissOuterHost: Bool = false) {
        guard !didResolveDismissal else { return }
        didResolveDismissal = true

        if isPresented {
            isPresented = false
        }

        let resolvedAction = action ?? pendingAction
        pendingAction = nil

        onDismiss(resolvedAction)

        if dismissOuterHost {
            dismissHost()
        }
    }
}
