import SwiftUI
import UIKit

struct AppSegmentedControl<Item: Identifiable>: View {
    @Binding private var selection: Item.ID

    private let title: String
    private let items: [Item]
    private let segmentTitle: (Item) -> String

    init(
        _ title: String,
        selection: Binding<Item.ID>,
        items: [Item],
        label: @escaping (Item) -> String
    ) {
        self.title = title
        _selection = selection
        self.items = items
        segmentTitle = label
    }

    var body: some View {
        if AppInterfaceStyle.usesLiquidGlass {
            nativeControl
                .frame(maxWidth: .infinity, minHeight: AppSegmentedControlAppearance.minimumHeight)
                .overlay {
                    // Add only a border so UIKit can keep its glass shape and moving selection
                    Capsule().strokeBorder(.border.subtle, lineWidth: 1)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
        } else {
            legacyControl
        }
    }

    private var legacyControl: some View {
        let shape = RoundedRectangle(cornerRadius: 8)

        return nativeControl
            .padding(2)
            .frame(maxWidth: .infinity, minHeight: AppSegmentedControlAppearance.minimumHeight)
            .background(shape.fill(.surface.base))
            .overlay {
                shape.strokeBorder(.border.subtle, lineWidth: 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
    }

    private var nativeControl: some View {
        AppSegmentedControlRepresentable(
            accessibilityLabel: title,
            segments: items.map { (id: $0.id, title: segmentTitle($0)) },
            selection: $selection
        )
    }
}

private struct AppSegmentedControlRepresentable<Selection: Hashable>: UIViewRepresentable {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.layoutDirection) private var layoutDirection

    let accessibilityLabel: String
    let segments: [(id: Selection, title: String)]

    @Binding var selection: Selection
    @ScaledMetric(relativeTo: .subheadline) private var fontSize = AppTypography.Label.mSemiBold.fontSize

    private var scaledSegmentFont: UIFont {
        UIFont(name: AppTypography.Label.mSemiBold.fontName, size: fontSize) ?? UIFont.systemFont(ofSize: fontSize, weight: .semibold)
    }

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    func makeUIView(context: Context) -> AppSegmentedControlAppearance {
        let control = AppSegmentedControlAppearance(items: segments.map(\.title))
        control.addTarget(context.coordinator, action: #selector(Coordinator.selectionChanged(_:)), for: .valueChanged)
        control.hideDividers()
        return control
    }

    func updateUIView(_ control: AppSegmentedControlAppearance, context: Context) {
        context.coordinator.parent = self

        if control.numberOfSegments != segments.count {
            control.removeAllSegments()
            for (index, segment) in segments.enumerated() {
                control.insertSegment(withTitle: segment.title, at: index, animated: false)
            }
            control.hideDividers()
        } else {
            for (index, segment) in segments.enumerated() where control.titleForSegment(at: index) != segment.title {
                control.setTitle(segment.title, forSegmentAt: index)
            }
        }

        let index = segments.firstIndex { $0.id == selection } ?? UISegmentedControl.noSegment
        // Setting the same index again can interrupt UIKit's selection animation
        if control.selectedSegmentIndex != index { control.selectedSegmentIndex = index }

        control.isEnabled = isEnabled
        control.accessibilityLabel = accessibilityLabel
        control.semanticContentAttribute = layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight

        let primaryColor = UIColor(.text.primary)
        let disabledColor = UIColor(.text.disabled)
        let font = scaledSegmentFont
        control.tintColor = isEnabled ? primaryColor : disabledColor
        control.selectedSegmentTintColor = UIColor(.surface.segmented.selected)

        if AppInterfaceStyle.usesLiquidGlass {
            applyTitleStyle(to: control, font: font, textColor: primaryColor, disabledTextColor: disabledColor)
            return
        }

        for state: UIControl.State in [.normal, .selected] {
            control.setTitleTextAttributes([.font: font, .foregroundColor: primaryColor], for: state)
        }
        for state: UIControl.State in [.disabled, [.selected, .disabled]] {
            control.setTitleTextAttributes([.font: font, .foregroundColor: disabledColor], for: state)
        }
        control.backgroundColor =  UIColor(.surface.base)
    }

    private func applyTitleStyle(
        to control: AppSegmentedControlAppearance,
        font: UIFont,
        textColor: UIColor,
        disabledTextColor: UIColor
    ) {
        // Recalculate the control's size only if a font changes, not when just a color changes
        var fontChanged = false
        for state: UIControl.State in [.normal, .selected, .disabled, [.selected, .disabled]] {
            let color = state.contains(.disabled) ? disabledTextColor : textColor
            let currentAttributes = control.titleTextAttributes(for: state)
            let currentFont = currentAttributes?[.font] as? UIFont
            let currentColor = currentAttributes?[.foregroundColor] as? UIColor
            if currentFont != font || currentColor != color {
                control.setTitleTextAttributes([.font: font, .foregroundColor: color], for: state)
                if currentFont != font { fontChanged = true }
            }
        }
        if fontChanged { control.invalidateIntrinsicContentSize() }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: AppSegmentedControlAppearance, context: Context) -> CGSize? {
        if AppInterfaceStyle.usesLiquidGlass {
            // Use the width SwiftUI offers, or UIKit's own width when no width is given
            // Keep at least 48 points and allow 8 points above and below the text as it grows
            return CGSize(
                width: proposal.width ?? uiView.intrinsicContentSize.width,
                height: max(AppSegmentedControlAppearance.minimumHeight, uiView.intrinsicContentSize.height, scaledSegmentFont.lineHeight + 16)
            )
        }
        // Subtract the 2-point top and bottom padding from the 48-point minimum height
        let minimumContentHeight = AppSegmentedControlAppearance.minimumHeight - 4
        // Use 2.4 times the font size to leave space above and below larger text
        return CGSize(width: proposal.width ?? uiView.intrinsicContentSize.width, height: max(minimumContentHeight, fontSize * 2.4))
    }

    @MainActor
    final class Coordinator: NSObject {
        var parent: AppSegmentedControlRepresentable

        init(parent: AppSegmentedControlRepresentable) {
            self.parent = parent
        }

        @objc func selectionChanged(_ control: UISegmentedControl) {
            // Ignore disabled controls and indices that no longer exist after an items update
            guard parent.isEnabled, parent.segments.indices.contains(control.selectedSegmentIndex) else { return }
            parent.selection = parent.segments[control.selectedSegmentIndex].id
        }
    }
}

private final class AppSegmentedControlAppearance: UISegmentedControl {
    static let minimumHeight: CGFloat = 48

    func hideDividers() {
        guard !AppInterfaceStyle.usesLiquidGlass else { return }

        let divider = UIImage()
        for (left, right): (UIControl.State, UIControl.State) in [
            (.normal, .normal), (.selected, .normal), (.normal, .selected),
            (.disabled, .disabled), ([.selected, .disabled], .disabled),
            (.disabled, [.selected, .disabled])
        ] {
            setDividerImage(divider, forLeftSegmentState: left, rightSegmentState: right, barMetrics: .default)
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        if AppInterfaceStyle.usesLiquidGlass { return }

        layer.cornerRadius = 8
        layer.masksToBounds = true

        // Hide the gray segment backgrounds so our base color shows through; keep the selection image
        // This assumes UIKit puts those backgrounds first; their order is not a public API guarantee
        let imageViews = subviews.compactMap { $0 as? UIImageView }
        guard numberOfSegments > 0, imageViews.count > numberOfSegments else { return }
        imageViews.prefix(numberOfSegments).forEach { $0.isHidden = true }
    }
}
