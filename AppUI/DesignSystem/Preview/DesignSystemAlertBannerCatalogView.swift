import SwiftUI

struct DesignSystemAlertBannerCatalogView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                StackedAlertBannersPreview()
                StackEdgeCasesSection()
                CornerCasesSection()
                SingleAlertBannersSection(title: "Info", feedback: .info)
                SingleAlertBannersSection(title: "Warning", feedback: .warning)
                SingleAlertBannersSection(title: "Error", feedback: .error)
            }
            .padding(20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(.surface.canvas)
    }
}

private struct StackEdgeCasesSection: View {
    @State private var showSingleInStack = true
    @State private var showFirstLink = true
    @State private var showSecondLink = true

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Stack Edge Cases")
                .font(.title.sSemiBold)
                .foregroundStyle(.text.primary)

            VStack(alignment: .leading, spacing: 8) {
                Text("Custom Spacing (-56pt) with Links")
                    .font(.label.mMedium)
                    .foregroundStyle(.text.subtle)

                AppAlertBannerStack(spacing: -56) {
                    if showFirstLink {
                        AppAlertBanner(
                            title: "Network synchronization delay",
                            message: "Liquid network sync is temporarily slower than usual.",
                            feedback: .warning,
                            onDismiss: { showFirstLink = false }
                        ) {
                            AppAlertBannerLink("Check status page") {}
                        }
                    }

                    if showSecondLink {
                        AppAlertBanner(
                            title: "Fee rate updated",
                            message: "Mempool congestion has changed recommended mempool rates.",
                            feedback: .info,
                            onDismiss: { showSecondLink = false }
                        ) {
                            AppAlertBannerLink("View fee estimator") {}
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Single Banner in Stack (Edge Case)")
                        .font(.label.mMedium)
                        .foregroundStyle(.text.subtle)
                    Spacer()
                    if !showSingleInStack {
                        AppLink("Reset", size: .m, hasIcon: false) {
                            showSingleInStack = true
                        }
                    }
                }

                AppAlertBannerStack {
                    if showSingleInStack {
                        AppAlertBanner(
                            title: "Lone alert in a stack",
                            message: "Stack should behave gracefully without strange offsets when only one banner exists.",
                            feedback: .error,
                            onDismiss: { showSingleInStack = false }
                        ) {
                            AppAlertBannerButton("Acknowledge") {}
                        }
                    }
                }
            }
        }
    }
}

private struct CornerCasesSection: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Layout Corner Cases")
                .font(.title.sSemiBold)
                .foregroundStyle(.text.primary)

            VStack(alignment: .leading, spacing: 4) {
                Text("Long Action Titles (ViewThatFits to Vertical Stack)")
                    .font(.label.mMedium)
                    .foregroundStyle(.text.subtle)

                AppAlertBanner(
                    title: "Action required on multisig setup",
                    message: "Two hardware signers require immediate key quorum confirmation before proceeding.",
                    feedback: .warning,
                    onDismiss: {}
                ) {
                    AppAlertBannerButton("Confirm quorum signatures") {}
                    AppAlertBannerButton("Reject transaction proposal") {}
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Single Long Action Title (ViewThatFits to Full Width)")
                    .font(.label.mMedium)
                    .foregroundStyle(.text.subtle)

                AppAlertBanner(
                    title: "Hardware recovery phrase verification",
                    message: "Verify your recovery phrase before sending funds to this newly created account.",
                    feedback: .info,
                    onDismiss: {}
                ) {
                    AppAlertBannerButton("Verify recovery phrase on Jade hardware device") {}
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Very Long Multiline Title and 3 Line Truncation")
                    .font(.label.mMedium)
                    .foregroundStyle(.text.subtle)

                AppAlertBanner(
                    title: "Critical node communication failure detected during remote server health check",
                    message: "This is a very long description text that exceeds normal limits. Line 1 gives background context. Line 2 explains the impact on your balance. Line 3 gives diagnostic information and then gets truncated with an ellipsis so that it never breaks the card layout or overflows the banner boundary.",
                    feedback: .error,
                    onDismiss: {}
                ) {
                    AppAlertBannerButton("Retry connection") {}
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Non-dismissible Alert with Single Action")
                    .font(.label.mMedium)
                    .foregroundStyle(.text.subtle)

                AppAlertBanner(
                    title: "Firmware update mandatory",
                    message: "A mandatory hardware security update must be applied before signing any new transactions.",
                    feedback: .error,
                    onDismiss: nil
                ) {
                    AppAlertBannerButton("Update now") {}
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Text-Only Banner")
                    .font(.label.mMedium)
                    .foregroundStyle(.text.subtle)

                AppAlertBanner(
                    title: "Read-only watch wallet",
                    message: "Keys are stored offline. You can receive funds but cannot create outgoing transactions here.",
                    feedback: .info,
                    onDismiss: nil
                )
            }
        }
    }
}

private struct StackedAlertBannersPreview: View {
    @State private var showFirstInfo = true
    @State private var showWarning = true
    @State private var showSecondInfo = true
    @State private var showError = true

    private var allVisible: Bool {
        showFirstInfo && showWarning && showSecondInfo && showError
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Stacked Alerts")
                    .font(.title.sSemiBold)
                    .foregroundStyle(.text.primary)

                Spacer()

                if !allVisible {
                    AppLink("Reset", size: .m, hasIcon: false) {
                        showFirstInfo = true
                        showWarning = true
                        showSecondInfo = true
                        showError = true
                    }
                }
            }

            AppAlertBannerStack {
                if showFirstInfo {
                    AppAlertBanner(
                        title: "Sample alert banner title",
                        message: "This is a sample alert-banner description.",
                        feedback: .info,
                        onDismiss: { showFirstInfo = false }
                    ) {
                        AppAlertBannerButton("Action") {}
                        AppAlertBannerButton("Action") {}
                    }
                }

                if showWarning {
                    AppAlertBanner(
                        title: "Sample alert banner title",
                        message: "This is a sample alert-banner description.",
                        feedback: .warning,
                        onDismiss: { showWarning = false }
                    ) {
                        AppAlertBannerButton("Action") {}
                        AppAlertBannerButton("Action") {}
                    }
                }

                if showSecondInfo {
                    AppAlertBanner(
                        title: "Sample alert banner title",
                        message: "This is a sample alert-banner description.",
                        feedback: .info,
                        onDismiss: { showSecondInfo = false }
                    ) {
                        AppAlertBannerButton("Action") {}
                        AppAlertBannerButton("Action") {}
                    }
                }

                if showError {
                    AppAlertBanner(
                        title: "Sample alert banner title",
                        message: "This is a sample alert-banner description.",
                        feedback: .error,
                        onDismiss: { showError = false }
                    ) {
                        AppAlertBannerButton("Action") {}
                        AppAlertBannerButton("Action") {}
                    }
                }
            }
        }
    }
}

private struct SingleAlertBannersSection: View {
    let title: LocalizedStringResource
    let feedback: AppAlertBannerConfiguration.Feedback

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title.sSemiBold)
                .foregroundStyle(.text.primary)

            AppAlertBanner(
                title: "Sample alert banner title",
                message: "This is a sample alert-banner description.",
                feedback: feedback,
                onDismiss: {}
            ) {
                AppAlertBannerButton("Action") {}
                AppAlertBannerButton("Action") {}
            }

            AppAlertBanner(
                title: "Sample alert banner title",
                message: "This is a sample alert-banner description.",
                feedback: feedback,
                onDismiss: {}
            ) {
                AppAlertBannerLink("Link") {}
            }

            AppAlertBanner(
                title: "Sample alert banner title",
                message: "This is a sample alert-banner description.",
                feedback: feedback,
                onDismiss: {}
            )
        }
    }
}

#Preview {
    DesignSystemAlertBannerCatalogView()
}
