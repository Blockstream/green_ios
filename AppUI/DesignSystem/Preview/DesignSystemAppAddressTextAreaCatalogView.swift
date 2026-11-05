import SafariServices
import SwiftUI

struct DesignSystemAppAddressTextAreaCatalogView: View {
    private static let placeholder: LocalizedStringResource = "Enter Address or Lightning Invoice"
    private static let sampleAddress = "bc1qsr03qya584vkdqztxyat3d5s63pjfddy8wvrue"

    private static let warningWithLinkMessage: AttributedString = {
        var message = (try? AttributedString(
            markdown: "Check the address and selected network before continuing. [Learn why](https://blockstream.com)."
        )) ?? "Check the address and selected network before continuing. Learn why."
        for run in message.runs where run.link != nil {
            message[run.range].font = AppTypography.Label.smSemiBold.font
            message[run.range].underlineStyle = .single
            message[run.range].foregroundColor = .text.primary
        }
        return message
    }()

    @State private var empty = ""
    @State private var filled = Self.sampleAddress
    @State private var focusEmpty = ""
    @State private var focusFilled = Self.sampleAddress
    @State private var errorEmpty = ""
    @State private var errorFilled = Self.sampleAddress
    @State private var warning = Self.sampleAddress
    @State private var warningWithLink = Self.sampleAddress
    @State private var previewLink: PreviewLink?
    @State private var interactiveAddress = Self.sampleAddress
    @State private var interactiveFeedback: AppAddressTextArea.Feedback?
    @State private var isInteractiveEnabled = true
    @State private var longAddress = Array(repeating: Self.sampleAddress, count: 12).joined(separator: "\n")
    @FocusState private var emptyFocused: Bool
    @FocusState private var filledFocused: Bool
    @FocusState private var feedbackFocused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                example("Default - empty") {
                    AppAddressTextArea(text: $empty, placeholder: Self.placeholder)
                }
                example("Default - filled") {
                    AppAddressTextArea(text: $filled, placeholder: Self.placeholder)
                }
                example("Focus - empty - interactive") {
                    AppAddressTextArea(text: $focusEmpty, placeholder: Self.placeholder, focused: $emptyFocused)
                    HStack {
                        Button("Focus") { emptyFocused = true }
                        Spacer()
                        Button("Dismiss keyboard") { emptyFocused = false }
                    }
                }
                example("Focus - filled - interactive") {
                    AppAddressTextArea(text: $focusFilled, placeholder: Self.placeholder, focused: $filledFocused)
                    HStack {
                        Button("Focus") { filledFocused = true }
                        Spacer()
                        Button("Dismiss keyboard") { filledFocused = false }
                    }
                }
                example("Error - empty") {
                    AppAddressTextArea(text: $errorEmpty, placeholder: Self.placeholder, feedback: .error("Message"))
                }
                example("Error - filled") {
                    AppAddressTextArea(text: $errorFilled, placeholder: Self.placeholder, feedback: .error("Message"))
                }
                example("Warning") {
                    AppAddressTextArea(text: $warning, placeholder: Self.placeholder, feedback: .warning("Message"))
                }
                example("Warning with link") {
                    AppAddressTextArea(
                        text: $warningWithLink,
                        placeholder: Self.placeholder,
                        feedback: .warning(Self.warningWithLinkMessage)
                    )
                }
                example("Disabled - empty") {
                    AppAddressTextArea(text: .constant(""), placeholder: Self.placeholder)
                        .disabled(true)
                }
                example("Disabled - filled") {
                    AppAddressTextArea(text: .constant(Self.sampleAddress), placeholder: Self.placeholder)
                        .disabled(true)
                }
                example("Interactive - default - warning - error") {
                    AppAddressTextArea(
                        text: $interactiveAddress,
                        placeholder: Self.placeholder,
                        feedback: interactiveFeedback,
                        focused: $feedbackFocused
                    )
                    .disabled(!isInteractiveEnabled)
                    Text("Switch feedback while editing or clearing the address. These messages are preview examples.")
                        .font(.label.sm)
                        .foregroundStyle(.text.subtle)
                    HStack {
                        Button("Default") { interactiveFeedback = nil }
                        Button("Warning") { interactiveFeedback = .warning("Check the address before continuing.") }
                        Button("Error") { interactiveFeedback = .error("Enter a valid address or Lightning invoice.") }
                    }
                    Button("Dismiss keyboard") { feedbackFocused = false }
                    Toggle("Input enabled", isOn: $isInteractiveEnabled)
                }
                example("Long text - 140 pt - scroll to edit") {
                    AppAddressTextArea(text: $longAddress, placeholder: Self.placeholder)
                }
                example("Multiline feedback") {
                    AppAddressTextArea(
                        text: .constant(Self.sampleAddress),
                        placeholder: Self.placeholder,
                        feedback: .warning("Check the address and selected network before continuing. This longer message demonstrates how feedback wraps across multiple lines.")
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
    DesignSystemAppAddressTextAreaCatalogView()
}
