import SafariServices
import SwiftUI

// Note text area preview only and does not require review
struct DesignSystemNoteTextAreaCatalogView: View {
    private static let placeholder: LocalizedStringResource = "Add a note (only you can see it)."
    private static let sampleNote = "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do"

    private static let warningWithLinkMessage: AttributedString = {
        var message = (try? AttributedString(
            markdown: "Check the note before continuing. [Learn why](https://blockstream.com)."
        )) ?? "Check the note before continuing. Learn why."
        for run in message.runs where run.link != nil {
            message[run.range].font = AppTypography.Label.smSemiBold.font
            message[run.range].underlineStyle = .single
            message[run.range].foregroundColor = .text.primary
        }
        return message
    }()

    @State private var empty = ""
    @State private var filled = Self.sampleNote
    @State private var focusEmpty = ""
    @State private var focusFilled = Self.sampleNote
    @State private var errorEmpty = ""
    @State private var errorFilled = Self.sampleNote
    @State private var warning = Self.sampleNote
    @State private var warningWithLink = Self.sampleNote
    @State private var previewLink: PreviewLink?
    @State private var interactiveNote = Self.sampleNote
    @State private var interactiveFeedback: AppNoteTextArea.Feedback?
    @State private var isInteractiveEnabled = true
    @State private var longNote = Array(repeating: Self.sampleNote, count: 12).joined(separator: "\n")
    @FocusState private var emptyFocused: Bool
    @FocusState private var filledFocused: Bool
    @FocusState private var feedbackFocused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                example("Default - empty") {
                    AppNoteTextArea(text: $empty, placeholder: Self.placeholder)
                }
                example("Default - filled") {
                    AppNoteTextArea(text: $filled, placeholder: Self.placeholder)
                }
                example("Focus - empty - interactive") {
                    AppNoteTextArea(text: $focusEmpty, placeholder: Self.placeholder, focused: $emptyFocused)
                    HStack {
                        Button("Focus") { emptyFocused = true }
                        Spacer()
                        Button("Dismiss keyboard") { emptyFocused = false }
                    }
                }
                example("Focus - filled - interactive") {
                    AppNoteTextArea(text: $focusFilled, placeholder: Self.placeholder, focused: $filledFocused)
                    HStack {
                        Button("Focus") { filledFocused = true }
                        Spacer()
                        Button("Dismiss keyboard") { filledFocused = false }
                    }
                }
                example("Error - empty") {
                    AppNoteTextArea(text: $errorEmpty, placeholder: Self.placeholder, feedback: .error("Message"))
                }
                example("Error - filled") {
                    AppNoteTextArea(text: $errorFilled, placeholder: Self.placeholder, feedback: .error("Message"))
                }
                example("Warning") {
                    AppNoteTextArea(text: $warning, placeholder: Self.placeholder, feedback: .warning("Message"))
                }
                example("Warning with link") {
                    AppNoteTextArea(
                        text: $warningWithLink,
                        placeholder: Self.placeholder,
                        feedback: .warning(Self.warningWithLinkMessage)
                    )
                }
                example("Disabled - empty") {
                    AppNoteTextArea(text: .constant(""), placeholder: Self.placeholder)
                        .disabled(true)
                }
                example("Disabled - filled") {
                    AppNoteTextArea(text: .constant(Self.sampleNote), placeholder: Self.placeholder)
                        .disabled(true)
                }
                example("Interactive - default - warning - error") {
                    AppNoteTextArea(
                        text: $interactiveNote,
                        placeholder: Self.placeholder,
                        feedback: interactiveFeedback,
                        focused: $feedbackFocused
                    )
                    .disabled(!isInteractiveEnabled)
                    Text("Switch feedback while editing or clearing the note. These messages are preview examples.")
                        .font(.label.sm)
                        .foregroundStyle(.text.subtle)
                    HStack {
                        Button("Default") { interactiveFeedback = nil }
                        Button("Warning") { interactiveFeedback = .warning("Check the note before continuing.") }
                        Button("Error") { interactiveFeedback = .error("Note exceeds the maximum allowed length.") }
                    }
                    Button("Dismiss keyboard") { feedbackFocused = false }
                    Toggle("Input enabled", isOn: $isInteractiveEnabled)
                }
                example("Long text - 140 pt - scroll to edit") {
                    AppNoteTextArea(text: $longNote, placeholder: Self.placeholder)
                }
                example("Multiline feedback") {
                    AppNoteTextArea(
                        text: .constant(Self.sampleNote),
                        placeholder: Self.placeholder,
                        feedback: .warning("Check the note before continuing. This longer message demonstrates how feedback wraps across multiple lines.")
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
    DesignSystemNoteTextAreaCatalogView()
}
