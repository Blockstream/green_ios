import SwiftUI

struct AppNoteTextArea: View {
    enum Feedback: Equatable {
        case error(AttributedString)
        case warning(AttributedString)

        var message: AttributedString {
            switch self {
            case let .error(message), let .warning(message):
                return message
            }
        }

        var isEmpty: Bool {
            message.characters.isEmpty
        }

        var accessibilityMessage: LocalizedStringResource {
            let text = String(message.characters)
            switch self {
            case .error:
                return "Error: \(text)"
            case .warning:
                return "Warning: \(text)"
            }
        }

        var backgroundColor: Color {
            switch self {
            case .error: return .feedback.negative.fill
            case .warning: return .feedback.warning.fill
            }
        }

        var borderColor: Color {
            switch self {
            case .error: return .feedback.negative.stroke
            case .warning: return .feedback.warning.stroke
            }
        }

        var iconColor: Color {
            switch self {
            case .error: return .feedback.negative.accent
            case .warning: return .feedback.warning.accent
            }
        }

        var icon: ImageResource {
            switch self {
            case .error: return .Icons.warningDiamondFill
            case .warning: return .Icons.warningFill
            }
        }
    }

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Binding private var text: String

    @FocusState private var isDefaultFocused: Bool

    @AccessibilityFocusState private var isAccessibilityFocused: Bool

    @ScaledMetric(relativeTo: AppTypography.Label.sm.relativeTo) private var feedbackIconSize = AppTypography.Label.sm.lineHeight

    private let maxLength: Int
    private let placeholder: LocalizedStringResource
    private let feedback: Feedback?
    private let focused: FocusState<Bool>.Binding?
    private let accessibilityLabel: Text
    private let clearAccessibilityLabel: Text

    private let shape = RoundedRectangle(cornerRadius: 4)

    init(
        text: Binding<String>,
        maxLength: Int = 200,
        placeholder: LocalizedStringResource = "",
        feedback: Feedback? = nil,
        focused: FocusState<Bool>.Binding? = nil,
        accessibilityLabel: LocalizedStringResource = .idNote,
        clearAccessibilityLabel: LocalizedStringResource = "Clear note"
    ) {
        _text = text
        self.maxLength = max(0, maxLength)
        self.placeholder = placeholder
        self.feedback = feedback
        self.focused = focused
        self.accessibilityLabel = Text(accessibilityLabel)
        self.clearAccessibilityLabel = Text(clearAccessibilityLabel)
    }

    private var focusBinding: FocusState<Bool>.Binding {
        focused ?? $isDefaultFocused
    }

    private var isFocused: Bool {
        focusBinding.wrappedValue
    }

    private var visibleFeedback: Feedback? {
        guard isEnabled, let feedback, !feedback.isEmpty else { return nil }
        return feedback
    }

    private var inputAccessibilityLabel: Text {
        guard let visibleFeedback else { return accessibilityLabel }
        return Text("\(accessibilityLabel). \(visibleFeedback.accessibilityMessage)")
    }

    private var showsBorder: Bool {
        !AppInterfaceStyle.usesLiquidGlass || visibleFeedback != nil || (isEnabled && isFocused)
    }

    private var showPlaceholder: Bool {
        text.isEmpty && !isFocused && placeholder != ""
    }

    private var borderColor: Color {
        if let visibleFeedback { return visibleFeedback.borderColor }
        if isEnabled && isFocused { return .border.brand }
        return .border.subtle
    }

    private var stateAnimation: Animation? {
        reduceMotion ? nil : .easeInOut(duration: 0.2)
    }

    private var counterTransition: ContentTransition {
        if reduceMotion { return .identity }
        if #available(iOS 17.0, *) { return .numericText() }
        return .opacity
    }

    var body: some View {
        VStack(spacing: 0) {
            inputRow

            if let feedback = visibleFeedback {
                feedbackRow(for: feedback)
            }
        }
        .clipShape(shape)
        .overlay {
            borderOverlay(isVisible: showsBorder)
        }
        .animation(stateAnimation, value: isFocused)
        .animation(stateAnimation, value: visibleFeedback)
        .onChange(of: visibleFeedback) { value in
            guard let value else { return }
            var message = value.accessibilityMessage
            message.locale = locale
            UIAccessibility.post(notification: .announcement, argument: String(localized: message))
        }
    }

    private var inputRow: some View {
        Group {
            if #available(iOS 26.0, *), AppInterfaceStyle.usesLiquidGlass {
                inputContent
                    .glassEffect(.regular, in: shape)
            } else {
                inputContent
                    .background(shape.fill(.surface.base))
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if isEnabled {
                counterView
            }
        }
        .overlay {
            borderOverlay(isVisible: visibleFeedback != nil)
        }
        .zIndex(1)
    }

    private var inputContent: some View {
        HStack(alignment: .top, spacing: 8) {
            editorContent

            if !text.isEmpty {
                clearButton
            }
        }
        .font(.label.m)
        .animation(stateAnimation, value: text.isEmpty)
        .frame(height: 140)
        .clipShape(shape)
    }

    private var editorContent: some View {
        TextEditor(text: $text)
            .scrollContentBackground(.hidden)
            .foregroundStyle(isEnabled ? .text.primary : .text.disabled)
            .tint(.icon.brand)
            .focused(focusBinding)
            .accessibilityFocused($isAccessibilityFocused)
            .accessibilityLabel(inputAccessibilityLabel)
            .overlay(alignment: .topLeading) {
                if showPlaceholder {
                    Text(placeholder)
                        .foregroundStyle(isEnabled ? .text.subtle : .text.disabled)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 8)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                        .transition(.identity)
                }
            }
            .padding(.leading, 11)
            .padding(.trailing, text.isEmpty ? 11 : 0)
            .padding(.vertical, 4)
    }

    private var counterView: some View {
        Group {
            if #available(iOS 26.0, *), AppInterfaceStyle.usesLiquidGlass {
                counterContent
                    .glassEffect(.regular.tint(.surface.overlay), in: shape)
            } else {
                counterContent
                    .background(.surface.overlay, in: shape)
            }
        }
        .padding(.trailing, 12)
        .padding(.bottom, 12)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(text.count) of \(maxLength) characters"))
        .animation(stateAnimation, value: text.count)
    }

    private var counterContent: some View {
        Text("\(text.count)/\(maxLength)")
            .monospacedDigit()
            .font(.label.m)
            .foregroundStyle(.text.subtle)
            .contentTransition(counterTransition)
            .padding(.vertical, 5)
            .padding(.horizontal, 3)
    }

    private func feedbackRow(for feedback: Feedback) -> some View {
        // Extend background under the input's rounded corners without changing the row height
        let content = feedbackContent(for: feedback)
            .padding(.top, shape.cornerSize.height)

        return Group {
            if #available(iOS 26.0, *), AppInterfaceStyle.usesLiquidGlass {
                content
                    .glassEffect(.regular.tint(feedback.backgroundColor.opacity(0.8)), in: Rectangle())
            } else {
                content
                    .background(feedback.backgroundColor)
            }
        }
        .padding(.top, -shape.cornerSize.height)
        .transition(reduceMotion ? .identity : .opacity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(feedback.accessibilityMessage))
    }

    private func feedbackContent(for feedback: Feedback) -> some View {
        HStack(alignment: .top, spacing: 4) {
            Image(feedback.icon)
                .resizable()
                .scaledToFit()
                .frame(width: feedbackIconSize, height: feedbackIconSize)
                .foregroundStyle(feedback.iconColor)
                .accessibilityHidden(true)
            Text(feedback.message)
                .font(.label.sm)
                .foregroundStyle(.text.primary)
                .tint(.text.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
    }

    private func borderOverlay(isVisible: Bool) -> some View {
        shape
            .strokeBorder(borderColor, lineWidth: 1)
            .opacity(isVisible ? 1 : 0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var clearButton: some View {
        Button {
            clearText()
        } label: {
            Image(.Icons.xCircleLight)
                .resizable()
                .scaledToFit()
                .frame(width: 20, height: 20)
                .foregroundStyle(isEnabled ? .icon.subtle : .icon.disabled)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .accessibilityHidden(!isEnabled)
        .accessibilityLabel(clearAccessibilityLabel)
        .transition(reduceMotion ? .identity : .opacity)
    }

    private func clearText() {
        text = ""
        focusField()
        isAccessibilityFocused = true
    }

    private func focusField() {
        focusBinding.wrappedValue = true
    }
}
