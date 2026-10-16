import SwiftUI

struct AppSearchField: View {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Binding private var text: String

    @FocusState private var isDefaultFocused: Bool

    @ScaledMetric(relativeTo: AppTypography.Label.m.relativeTo) private var inputHeight = AppTypography.Label.m.lineHeight

    private let placeholder: LocalizedStringKey
    private let focused: FocusState<Bool>.Binding?
    private let onSubmit: (() -> Void)?
    private let accessibilityLabel: Text
    private let searchAccessibilityLabel: Text

    private let shape = RoundedRectangle(cornerRadius: 4)

    init(
        text: Binding<String>,
        placeholder: LocalizedStringKey = "",
        focused: FocusState<Bool>.Binding? = nil,
        accessibilityLabel: LocalizedStringKey = "Search",
        searchAccessibilityLabel: LocalizedStringKey = "Submit search",
        onSubmit: (() -> Void)? = nil
    ) {
        _text = text
        self.placeholder = placeholder
        self.focused = focused
        self.accessibilityLabel = Text(accessibilityLabel)
        self.searchAccessibilityLabel = Text(searchAccessibilityLabel)
        self.onSubmit = onSubmit
    }

    private var focusBinding: FocusState<Bool>.Binding {
        focused ?? $isDefaultFocused
    }

    private var isFocused: Bool {
        focusBinding.wrappedValue
    }

    private var borderColor: Color {
        if isEnabled && isFocused { return .border.brand }
        return .border.subtle
    }

    private var showsBorder: Bool {
        !AppInterfaceStyle.usesLiquidGlass || (isEnabled && isFocused)
    }

    private var stateAnimation: Animation? {
        reduceMotion ? nil : .easeInOut(duration: 0.2)
    }

    var body: some View {
        inputRow
            .clipShape(shape)
            .overlay {
                shape
                    .strokeBorder(borderColor, lineWidth: 1)
                    .opacity(showsBorder ? 1 : 0)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .animation(stateAnimation, value: isFocused)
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
    }

    private var inputContent: some View {
        HStack(spacing: 0) {
            textField
            searchButton
        }
        .fixedSize(horizontal: false, vertical: true)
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
        .submitLabel(.search)
        .onSubmit(of: .text) {
            onSubmit?()
        }
        .focused(focusBinding)
        .frame(maxWidth: .infinity)
        .frame(height: inputHeight)
        .padding(.leading, 12)
        .padding(.vertical, 24)
        .contentShape(Rectangle())
        .onTapGesture {
            guard isEnabled, !isFocused else { return }
            focusField()
        }
        .transaction { $0.animation = nil }
        .accessibilityLabel(accessibilityLabel)
    }

    private var searchButton: some View {
        Button {
            triggerSearchAction()
        } label: {
            Image(.Icons.magnifyingGlassLight)
                .resizable()
                .scaledToFit()
                .frame(width: 24, height: 24)
                .foregroundStyle(isEnabled ? .icon.base : .icon.disabled)
                .frame(width: 44, height: 44)
                .padding(.trailing, 2)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .accessibilityLabel(searchAccessibilityLabel)
        .accessibilityHidden(!isEnabled)
    }

    private func triggerSearchAction() {
        if isFocused {
            focusBinding.wrappedValue = false
            onSubmit?()
        } else if !text.isEmpty {
            onSubmit?()
        } else {
            focusField()
        }
    }

    private func focusField() {
        focusBinding.wrappedValue = true
    }
}
