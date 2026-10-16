import SafariServices
import SwiftUI

// Fee amount field preview only and does not require review
struct DesignSystemFeeAmountFieldCatalogView: View {
    private static let warningThreshold: Decimal = 100
    private static let errorThreshold: Decimal = 1_000

    private static let warningWithLinkMessage: AttributedString = {
        var message = (try? AttributedString(
            markdown: "This fee rate is higher than recommended. [Learn why](https://blockstream.com)."
        )) ?? "This fee rate is higher than recommended. Learn why."
        for run in message.runs where run.link != nil {
            message[run.range].font = AppTypography.Label.smSemiBold.font
            message[run.range].underlineStyle = .single
            message[run.range].foregroundColor = .text.primary
        }
        return message
    }()

    @State private var emptyAmount = ""
    @State private var placeholderAmount = ""
    @State private var filledAmount = "3000"
    @State private var focusedAmount = "3000"
    @State private var errorAmount = "3000"
    @State private var warningAmount = "3000"
    @State private var warningWithLinkAmount = "150"
    @State private var previewLink: PreviewLink?
    @State private var feedbackAmount = ""
    @FocusState private var isFocused: Bool
    @FocusState private var isFeedbackFocused: Bool

    private var interactiveFeedback: AppFeeAmountField.Feedback? {
        guard !feedbackAmount.isEmpty else { return nil }
        guard let value = Decimal(
            string: feedbackAmount.replacingOccurrences(of: ",", with: "."),
            locale: Locale(identifier: "en_US_POSIX")
        ), value > 0 else {
            return .error("Enter a fee rate greater than zero.")
        }
        if value >= Self.errorThreshold { return .error("Fee rate exceeds the preview limit.") }
        if value >= Self.warningThreshold { return .warning("Check the fee rate before continuing.") }
        return nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                example("Empty") {
                    AppFeeAmountField(text: $emptyAmount)
                }
                example("Placeholder") {
                    AppFeeAmountField(text: $placeholderAmount, placeholder: "3000")
                }
                example("Filled") {
                    AppFeeAmountField(text: $filledAmount)
                }
                example("Focus · interactive") {
                    AppFeeAmountField(text: $focusedAmount, focused: $isFocused)
                    HStack {
                        Button("Focus") { isFocused = true }
                        Spacer()
                        Button("Dismiss keyboard") { isFocused = false }
                    }
                }
                example("Error") {
                    AppFeeAmountField(text: $errorAmount, feedback: .error("Message"))
                }
                example("Warning") {
                    AppFeeAmountField(text: $warningAmount, feedback: .warning("Message"))
                }
                example("Warning with link") {
                    AppFeeAmountField(
                        text: $warningWithLinkAmount,
                        feedback: .warning(Self.warningWithLinkMessage)
                    )
                }
                example("Disabled - empty") {
                    AppFeeAmountField(text: .constant(""), placeholder: "3000")
                        .disabled(true)
                }
                example("Disabled - filled") {
                    AppFeeAmountField(text: .constant("3000"))
                        .disabled(true)
                }
                example("Disabled - feedback hidden") {
                    AppFeeAmountField(text: .constant("3000"), feedback: .error("Message"))
                        .disabled(true)
                }
                example("Custom unit") {
                    AppFeeAmountField(
                        text: .constant("0.1"),
                        unit: "sat/vB sat/vB sat/vB sat/vB sat/vB sat/vB sat/vB sat/vB",
                        unitAccessibilityLabel: "Satoshis per virtual byte"
                    )
                }
                example("Interactive · warning ↔ error") {
                    AppFeeAmountField(
                        text: $feedbackAmount,
                        feedback: interactiveFeedback,
                        focused: $isFeedbackFocused
                    )
                    Text("Enter \(Self.warningThreshold.formatted()) for warning or \(Self.errorThreshold.formatted()) for error. Clear the field to reset.")
                        .font(.label.sm)
                        .foregroundStyle(.text.subtle)
                    HStack {
                        Button("Reset") { feedbackAmount = "" }
                        Button("Warning") {
                            feedbackAmount = NSDecimalNumber(decimal: Self.warningThreshold).stringValue
                        }
                        Button("Error") {
                            feedbackAmount = NSDecimalNumber(decimal: Self.errorThreshold).stringValue
                        }
                    }
                    Button("Dismiss keyboard") { isFeedbackFocused = false }
                }
                example("Multiline feedback") {
                    AppFeeAmountField(
                        text: .constant("3000"),
                        feedback: .warning("Check the fee rate before continuing. This longer message demonstrates how feedback wraps across multiple lines.")
                    )
                }
            }
            .padding(20)
        }
        .background(.surface.canvas)
        .environment(\.openURL, OpenURLAction { url in
            guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else {
                return .systemAction
            }
            previewLink = PreviewLink(url: url)
            return .handled
        })
        .sheet(item: $previewLink) { link in
            SafariPreview(url: link.url)
                .ignoresSafeArea()
        }
    }

    private func example<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.text.subtle)
            content()
        }
    }
}

private struct PreviewLink: Identifiable {
    let id = UUID()
    let url: URL
}

private struct SafariPreview: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}

#Preview {
    DesignSystemFeeAmountFieldCatalogView()
}
