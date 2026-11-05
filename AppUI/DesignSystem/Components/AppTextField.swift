import SwiftUI

struct AppTextField: View {
    enum Feedback: Equatable {
        case error(AttributedString)
        case warning(AttributedString)
        case info(AttributedString)

        var message: AttributedString {
            switch self {
            case let .error(message), let .warning(message), let .info(message):
                return message
            }
        }

        var isEmpty: Bool {
            message.characters.isEmpty
        }

        // TODO: Use AppUI catalog symbols for feedback prefixes across input fields once translated formats are available.
        var accessibilityMessage: LocalizedStringResource {
            let text = String(message.characters)
            switch self {
            case .error:
                return "Error: \(text)"
            case .warning:
                return "Warning: \(text)"
            case .info:
                return "Info: \(text)"
            }
        }

        var backgroundColor: Color {
            switch self {
            case .error: return .feedback.negative.fill
            case .warning: return .feedback.warning.fill
            case .info: return .feedback.info.fill
            }
        }

        var borderColor: Color {
            switch self {
            case .error: return .feedback.negative.stroke
            case .warning: return .feedback.warning.stroke
            case .info: return .feedback.info.stroke
            }
        }

        var iconColor: Color {
            switch self {
            case .error: return .feedback.negative.accent
            case .warning: return .feedback.warning.accent
            case .info: return .feedback.info.accent
            }
        }

        var icon: ImageResource {
            switch self {
            case .error: return .Icons.warningDiamondFill
            case .warning: return .Icons.warningFill
            case .info: return .Icons.infoFill
            }
        }
    }

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Binding private var text: String

    @FocusState private var isDefaultFocused: Bool

    @AccessibilityFocusState private var isAccessibilityFocused: Bool

    @ScaledMetric(relativeTo: AppTypography.Label.m.relativeTo) private var inputHeight = AppTypography.Label.m.lineHeight
    @ScaledMetric(relativeTo: AppTypography.Label.sm.relativeTo) private var feedbackIconSize = AppTypography.Label.sm.lineHeight

    private let placeholder: LocalizedStringResource
    private let feedback: Feedback?
    private let focused: FocusState<Bool>.Binding?
    private let accessibilityLabel: Text
    private let clearAccessibilityLabel: Text

    private let shape = RoundedRectangle(cornerRadius: 4)

    init(
        text: Binding<String>,
        placeholder: LocalizedStringResource = "",
        feedback: Feedback? = nil,
        focused: FocusState<Bool>.Binding? = nil,
        accessibilityLabel: LocalizedStringResource = "Text",
        clearAccessibilityLabel: LocalizedStringResource = "Clear text"
    ) {
        _text = text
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

    private var borderColor: Color {
        if let visibleFeedback { return visibleFeedback.borderColor }
        if isEnabled && isFocused { return .border.brand }
        return .border.subtle
    }

    private var showsBorder: Bool {
        !AppInterfaceStyle.usesLiquidGlass || visibleFeedback != nil || (isEnabled && isFocused)
    }

    private var stateAnimation: Animation? {
        reduceMotion ? nil : .easeInOut(duration: 0.2)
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
        .overlay {
            borderOverlay(isVisible: visibleFeedback != nil)
        }
        .zIndex(1)
    }

    private var inputContent: some View {
        HStack(spacing: 8) {
            textField

            if isEnabled {
                clearButton
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .clipShape(shape)
    }

    private var textField: some View {
        TextField(
            placeholder,
            text: $text,
            prompt: Text(isEnabled ? placeholder : "")
                .font(AppTypography.Label.m.font)
                .foregroundColor(.text.subtle)
        )
        .textFieldStyle(.plain)
        .font(.label.m)
        .foregroundStyle(isEnabled ? .text.primary : .text.disabled)
        .tint(.icon.brand)
        .focused(focusBinding)
        .accessibilityFocused($isAccessibilityFocused)
        .frame(maxWidth: .infinity)
        .frame(height: inputHeight)
        .padding(.leading, 12)
        .padding(.trailing, isEnabled ? 0 : 12)
        .padding(.vertical, 20)
        .contentShape(Rectangle())
        .onTapGesture {
            guard isEnabled, !isFocused else { return }
            focusField()
        }
        .accessibilityLabel(inputAccessibilityLabel)
        .accessibilitySortPriority(1)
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
                .foregroundStyle(!text.isEmpty ? .icon.subtle : .icon.disabled)
                .frame(width: 44, height: 44)
                .padding(.vertical, 8)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled || text.isEmpty)
        .accessibilityLabel(clearAccessibilityLabel)
        .accessibilityHidden(!isEnabled || text.isEmpty)
        .accessibilitySortPriority(0)
        .animation(stateAnimation, value: text.isEmpty)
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
