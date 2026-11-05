import SwiftUI

struct AppStandardCenteredAmountField: View {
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

    @ScaledMetric(relativeTo: AppTypography.Label.lMedium.relativeTo) private var inputHeight = AppTypography.Label.lMedium.lineHeight
    @ScaledMetric(relativeTo: AppTypography.Label.sm.relativeTo) private var conversionHeight = AppTypography.Label.sm.lineHeight
    @ScaledMetric(relativeTo: AppTypography.Label.sm.relativeTo) private var feedbackIconSize = AppTypography.Label.sm.lineHeight

    private let unit: String
    private let placeholder: LocalizedStringResource
    private let conversion: String?
    private let feedback: Feedback?
    private let focused: FocusState<Bool>.Binding?
    private let accessibilityLabel: Text
    private let clearAccessibilityLabel: Text
    private let unitAccessibilityLabel: Text
    private let onSelectUnit: (() -> Void)?

    private let shape = RoundedRectangle(cornerRadius: 4)

    init(
        text: Binding<String>,
        unit: String,
        placeholder: LocalizedStringResource = "",
        conversion: String? = nil,
        feedback: Feedback? = nil,
        focused: FocusState<Bool>.Binding? = nil,
        accessibilityLabel: LocalizedStringResource = .idAmount,
        clearAccessibilityLabel: LocalizedStringResource = "Clear amount",
        unitAccessibilityLabel: LocalizedStringResource = .idCurrency,
        onSelectUnit: (() -> Void)? = nil
    ) {
        _text = text
        self.unit = unit
        self.placeholder = placeholder
        self.conversion = conversion
        self.feedback = feedback
        self.focused = focused
        self.accessibilityLabel = Text(accessibilityLabel)
        self.clearAccessibilityLabel = Text(clearAccessibilityLabel)
        self.unitAccessibilityLabel = Text(unitAccessibilityLabel)
        self.onSelectUnit = onSelectUnit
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

    private var conversionTransition: ContentTransition {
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
        .overlay {
            borderOverlay(isVisible: visibleFeedback != nil)
        }
        .zIndex(1)
    }

    private var inputContent: some View {
        CenteredAmountFieldLayout(spacing: 4) {
            clearButton
            amountContent
            unitSelector
        }
        .clipShape(shape)
    }

    private var amountContent: some View {
        VStack(spacing: 0) {
            TextField(
                placeholder,
                text: $text,
                prompt: Text(isEnabled ? placeholder : "")
                    .font(AppTypography.Label.lMedium.font)
                    .foregroundColor(.text.subtle)
            )
            .textFieldStyle(.plain)
            .keyboardType(.decimalPad)
            .multilineTextAlignment(.center)
            .font(.label.lMedium)
            .foregroundStyle(isEnabled ? .text.primary : .text.disabled)
            .tint(.icon.brand)
            .focused(focusBinding)
            .accessibilityFocused($isAccessibilityFocused)
            .frame(maxWidth: .infinity)
            .frame(height: inputHeight)
            .accessibilityLabel(inputAccessibilityLabel)

            if let conversion, !conversion.isEmpty {
                Text(conversion)
                    .font(.label.sm)
                    .foregroundStyle(isEnabled ? .text.subtle : .text.disabled)
                    .lineLimit(1)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity)
                    .frame(height: conversionHeight)
                    .contentTransition(conversionTransition)
                    .transition(reduceMotion ? .identity : .opacity)
            }
        }
        .frame(maxWidth: .infinity, minHeight: inputHeight + conversionHeight)
        .padding(.vertical, 10)
        .frame(maxHeight: .infinity)
        .animation(stateAnimation, value: conversion)
        .contentShape(Rectangle())
        .onTapGesture {
            guard isEnabled, !isFocused else { return }
            focusField()
        }
        .accessibilitySortPriority(2)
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
                .foregroundStyle(isEnabled && !text.isEmpty ? .icon.subtle : .icon.disabled)
                .frame(width: 44, height: 44)
                .padding(.vertical, 8)
                .padding(.leading, 12)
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

    private var unitSelector: some View {
        Group {
            if let onSelectUnit {
                Button(action: onSelectUnit) { unitSelectorLabel }.buttonStyle(.plain)
            } else {
                unitSelectorLabel.accessibilityElement(children: .ignore)
            }
        }
        .accessibilityLabel(unitAccessibilityLabel)
        .accessibilityValue(Text(unit))
        .accessibilitySortPriority(1)
    }

    private var unitSelectorLabel: some View {
        HStack(spacing: 8) {
            Text(unit)
                .font(.label.mSemiBold)
                .foregroundStyle(isEnabled ? .text.primary : .text.disabled)
                .contentTransition(reduceMotion ? .identity : .opacity)

            if onSelectUnit != nil {
                Image(.Icons.arrowSelectorFill)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 8, height: 8)
                    .foregroundStyle(isEnabled ? .icon.subtle : .icon.disabled)
                    .accessibilityHidden(true)
            }
        }
        .fixedSize(horizontal: true, vertical: false)
        .padding(.leading, 8)
        .padding(.trailing, 20)
        .padding(.vertical, 20)
        .frame(maxHeight: .infinity)
        .contentShape(Rectangle())
        .animation(stateAnimation, value: unit)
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

// TODO: Move to common and use for BuySend and StandardCentered text fields
private struct CenteredAmountFieldLayout: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let leading = subviews[0].sizeThatFits(.unspecified)
        let trailing = subviews[2].sizeThatFits(.unspecified)
        let accessoryWidth = max(leading.width, trailing.width)
        let idealCenter = subviews[1].sizeThatFits(.unspecified)
        let minimumWidth = accessoryWidth * 2 + spacing * 2
        let idealWidth = minimumWidth + idealCenter.width
        let proposedWidth = proposal.width ?? idealWidth
        // SwiftUI can request zero or infinite width when measuring. Keep a finite width that fits both accessories.
        let width = max(minimumWidth, proposedWidth.isFinite ? proposedWidth : idealWidth)
        let center = subviews[1].sizeThatFits(
            ProposedViewSize(width: width - minimumWidth, height: nil)
        )
        return CGSize(width: width, height: max(leading.height, trailing.height, center.height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let leading = subviews[0].sizeThatFits(.unspecified)
        let trailing = subviews[2].sizeThatFits(.unspecified)
        let accessoryWidth = max(leading.width, trailing.width)
        let centerWidth = max(0, bounds.width - accessoryWidth * 2 - spacing * 2)

        subviews[0].place(
            at: CGPoint(x: bounds.minX + leading.width / 2, y: bounds.midY),
            anchor: .center,
            proposal: ProposedViewSize(width: leading.width, height: bounds.height)
        )
        subviews[1].place(
            at: CGPoint(x: bounds.midX, y: bounds.midY),
            anchor: .center,
            proposal: ProposedViewSize(width: centerWidth, height: bounds.height)
        )
        subviews[2].place(
            at: CGPoint(x: bounds.maxX - trailing.width / 2, y: bounds.midY),
            anchor: .center,
            proposal: ProposedViewSize(width: trailing.width, height: bounds.height)
        )
    }
}
