import SwiftUI

struct AppFeeAmountField: View {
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

    @ScaledMetric(relativeTo: AppTypography.Label.sm.relativeTo) private var feedbackIconSize = AppTypography.Label.sm.lineHeight

    private let unit: String
    private let placeholder: LocalizedStringResource
    private let feedback: Feedback?
    private let focused: FocusState<Bool>.Binding?
    private let accessibilityLabel: Text
    private let unitAccessibilityLabel: Text

    private let shape = RoundedRectangle(cornerRadius: 4)

    init(
        text: Binding<String>,
        unit: String = "sats/vB",
        placeholder: LocalizedStringResource = "",
        feedback: Feedback? = nil,
        focused: FocusState<Bool>.Binding? = nil,
        accessibilityLabel: LocalizedStringResource = .idFee,
        unitAccessibilityLabel: LocalizedStringResource = "Satoshis per virtual byte"
    ) {
        _text = text
        self.unit = unit
        self.placeholder = placeholder
        self.feedback = feedback
        self.focused = focused
        self.accessibilityLabel = Text(accessibilityLabel)
        self.unitAccessibilityLabel = Text(unitAccessibilityLabel)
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

    private var borderColor: Color {
        if let visibleFeedback { return visibleFeedback.borderColor }
        if isEnabled && isFocused { return .border.brand }
        return .border.subtle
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
            amountInput
            unitLabel
        }
        .fixedSize(horizontal: false, vertical: true)
        .clipShape(shape)
    }

    private var amountInput: some View {
        TextField(
            placeholder,
            text: $text,
            prompt: Text(isEnabled ? placeholder : "")
                .font(AppTypography.Label.m.font)
                .foregroundColor(.text.subtle)
        )
        .textFieldStyle(.plain)
        .keyboardType(.decimalPad)
        .font(.label.mMedium)
        .foregroundStyle(isEnabled ? .text.primary : .text.disabled)
        .tint(.icon.brand)
        .focused(focusBinding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.leading, 12)
        .contentShape(Rectangle())
        .onTapGesture {
            guard isEnabled, !isFocused else { return }
            focusField()
        }
        .accessibilityLabel(inputAccessibilityLabel)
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

    private var unitLabel: some View {
        Text(unit)
            .font(.label.mSemiBold)
            .foregroundStyle(isEnabled ? .text.primary : .text.disabled)
            .lineLimit(1)
            .truncationMode(.middle)
            .contentTransition(reduceMotion ? .identity : .opacity)
            .padding(.leading, 8)
            .padding(.trailing, 20)
            .padding(.vertical, 20)
            .frame(maxHeight: .infinity)
            .animation(stateAnimation, value: unit)
            .accessibilityLabel(unitAccessibilityLabel)
    }

    private func focusField() {
        focusBinding.wrappedValue = true
    }
}
