import SafariServices
import SwiftUI

struct DesignSystemTextFieldCatalogView: View {
    private enum FeedbackOption: String, CaseIterable, Identifiable {
        case none = "None"
        case error = "Error"
        case warning = "Warning"
        case info = "Info"

        var id: Self { self }

        var feedback: AppTextField.Feedback? {
            switch self {
            case .none:
                return nil
            case .error:
                return .error("Invalid wallet name")
            case .warning:
                return .warning("Make sure you remember this passphrase")
            case .info:
                return .info("Used to identify this account across devices")
            }
        }
    }

    private static let warningWithLinkMessage: AttributedString = {
        var message = (try? AttributedString(
            markdown: "Make sure you remember this passphrase. [Learn why](https://blockstream.com)."
        )) ?? "Make sure you remember this passphrase. Learn why."
        for run in message.runs where run.link != nil {
            message[run.range].font = AppTypography.Label.smSemiBold.font
            message[run.range].underlineStyle = .single
            message[run.range].foregroundColor = .text.primary
        }
        return message
    }()

    @State private var interactiveText = "Main Wallet"
    @State private var selectedFeedback: FeedbackOption = .none
    @State private var isInteractiveEnabled = true
    @FocusState private var isInteractiveFocused: Bool

    @State private var emptyText = ""
    @State private var filledText = "Savings Account"
    @State private var errorText = "Invalid name"
    @State private var warningText = "Temporary Wallet"
    @State private var warningWithLinkText = "Temporary Wallet"
    @State private var previewLink: PreviewLink?
    @State private var infoText = "Hardware Wallet"
    @State private var disabledEmptyText = ""
    @State private var disabledFilledText = "Read-only Wallet"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                interactiveSection
                statesSection
                feedbackSection
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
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

    private var interactiveSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Interactive")
                .font(.headline)

            AppTextField(
                text: $interactiveText,
                placeholder: "Wallet name",
                feedback: selectedFeedback.feedback,
                focused: $isInteractiveFocused
            )
            .disabled(!isInteractiveEnabled)

            Picker("Feedback", selection: $selectedFeedback) {
                ForEach(FeedbackOption.allCases) { option in
                    Text(option.rawValue).tag(option)
                }
            }
            .pickerStyle(.segmented)

            Toggle("Enabled", isOn: $isInteractiveEnabled)

            HStack(spacing: 12) {
                Button(isInteractiveFocused ? "Unfocus" : "Focus") {
                    isInteractiveFocused.toggle()
                }
                .disabled(!isInteractiveEnabled)

                Button("Fill Sample") {
                    interactiveText = "Main Wallet"
                }
            }
            .buttonStyle(.bordered)
        }
    }

    private var statesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("States")
                .font(.headline)

            labeledField("Empty") {
                AppTextField(
                    text: $emptyText,
                    placeholder: "Enter wallet name"
                )
            }

            labeledField("Filled") {
                AppTextField(
                    text: $filledText,
                    placeholder: "Enter wallet name"
                )
            }

            labeledField("Disabled - Empty") {
                AppTextField(
                    text: $disabledEmptyText,
                    placeholder: "Enter wallet name"
                )
                .disabled(true)
            }

            labeledField("Disabled - Filled") {
                AppTextField(
                    text: $disabledFilledText,
                    placeholder: "Enter wallet name"
                )
                .disabled(true)
            }
        }
    }

    private var feedbackSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Feedback")
                .font(.headline)

            labeledField("Error") {
                AppTextField(
                    text: $errorText,
                    placeholder: "Enter wallet name",
                    feedback: .error("Invalid wallet name")
                )
            }

            labeledField("Warning") {
                AppTextField(
                    text: $warningText,
                    placeholder: "Enter wallet name",
                    feedback: .warning("Make sure you remember this passphrase")
                )
            }

            labeledField("Warning with link") {
                AppTextField(
                    text: $warningWithLinkText,
                    placeholder: "Enter wallet name",
                    feedback: .warning(Self.warningWithLinkMessage)
                )
            }

            labeledField("Info") {
                AppTextField(
                    text: $infoText,
                    placeholder: "Enter wallet name",
                    feedback: .info("Used to identify this account across devices")
                )
            }
        }
    }

    private func labeledField<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.text.subtle)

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
    DesignSystemTextFieldCatalogView()
}
