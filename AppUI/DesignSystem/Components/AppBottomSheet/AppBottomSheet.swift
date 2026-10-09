import SwiftUI

private struct SheetHeightChangeKey: EnvironmentKey {
    static var defaultValue: ((CGFloat) -> Void)? { nil }
}

extension EnvironmentValues {
    var onSheetHeightChange: ((CGFloat) -> Void)? {
        get { self[SheetHeightChangeKey.self] }
        set { self[SheetHeightChangeKey.self] = newValue }
    }
}

struct AppBottomSheet<Content: View>: View {
    enum TitleAlignment: Equatable {
        case leading
        case center
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.onSheetHeightChange) private var onSheetHeightChange

    @State private var headerHeight: CGFloat?
    @State private var contentHeight: CGFloat?

    let title: LocalizedStringKey
    let titleAlignment: TitleAlignment
    let showsCloseButton: Bool
    let content: Content

    private let closeButtonSize: CGFloat = 30
    private let closeButtonHitTargetSize: CGFloat = 44
    private var closeButtonSpace: CGFloat { showsCloseButton ? closeButtonSize + 8 : 0 }

    init(
        title: LocalizedStringKey,
        titleAlignment: TitleAlignment = .leading,
        showsCloseButton: Bool = true,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.titleAlignment = titleAlignment
        self.showsCloseButton = showsCloseButton
        self.content = content()
    }

    @ViewBuilder
    var body: some View {
        Group {
            if AppInterfaceStyle.usesLiquidGlass {
                baseSheetLayout
            } else if #available(iOS 16.4, *) {
                baseSheetLayout
                    .presentationBackground {
                        Color.surface.raised
                            .overlay {
                                Color.surface.raised
                                    .blendMode(.colorDodge)
                            }
                            .compositingGroup()
                    }
                    .presentationCornerRadius(12)
            } else {
                baseSheetLayout
            }
        }
        .presentationDragIndicator(AppInterfaceStyle.usesLiquidGlass ? .visible : .hidden)
    }

    @ViewBuilder
    private var baseSheetLayout: some View {
        if onSheetHeightChange != nil {
            VStack(alignment: .leading, spacing: 0) {
                header
                    .onGeometryChange(for: CGFloat.self) { ceil($0.size.height) } action: { height in
                        headerHeight = height
                        notifyHeightChange(headerHeight: height, contentHeight: contentHeight)
                    }

                if #available(iOS 16.4, *) {
                    scrollViewContent.scrollBounceBehavior(.basedOnSize)
                } else {
                    scrollViewContent
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            sheetContent
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private var scrollViewContent: some View {
        ScrollView {
            content
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .onGeometryChange(for: CGFloat.self) { ceil($0.size.height) } action: { height in
                    contentHeight = height
                    notifyHeightChange(headerHeight: headerHeight, contentHeight: height)
                }
        }
    }

    private var sheetContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            content
        }
    }

    private var header: some View {
        VStack(spacing: 0) {
            if !AppInterfaceStyle.usesLiquidGlass {
                Capsule()
                    .fill(.secondary)
                    .opacity(0.5)
                    .frame(width: 36, height: 5)
                    .padding(.top, 6)
                    .padding(.bottom, 3)
                    .accessibilityHidden(true)
            }

            ZStack(alignment: .topTrailing) {
                Text(title)
                    .font(.title.mSemiBold)
                    .foregroundStyle(.text.primary)
                    .accessibilityAddTraits(.isHeader)
                    .multilineTextAlignment(titleAlignment == .center ? .center : .leading)
                    .padding(.top, 3)
                    .padding(.leading, titleAlignment == .center ? closeButtonSpace : 0)
                    .padding(.trailing, closeButtonSpace)
                    .frame(maxWidth: .infinity, alignment: titleAlignment == .center ? .center : .leading)

                if showsCloseButton {
                    closeButton
                }
            }
            .frame(minHeight: 42, alignment: .top)
            .padding(.horizontal, 16)
        }
        .padding(.top, AppInterfaceStyle.usesLiquidGlass ? 14 : 0)
    }

    @ViewBuilder
    private var closeButton: some View {
        if #available(iOS 26.0, *), AppInterfaceStyle.usesLiquidGlass {
            baseCloseButton
                .glassEffect(
                    .regular
                        .tint(colorScheme == .dark ? .white.opacity(0.12) : .black.opacity(0.06))
                        .interactive(),
                    in: Circle()
                )
        } else {
            baseCloseButton
                .background(.surface.overlay, in: Circle())
        }
    }

    private var baseCloseButton: some View {
        Button {
            dismiss()
        } label: {
            Image(.xBold)
                .resizable()
                .scaledToFit()
                .frame(width: 16, height: 16)
                .foregroundStyle(AppInterfaceStyle.usesLiquidGlass ? Color.text.primary : Color.icon.subtle)
                .frame(width: closeButtonHitTargetSize, height: closeButtonHitTargetSize)
                .contentShape(Rectangle())
                .accessibilityHidden(true)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Close")
        // Keep the visual circle and header layout unchanged while the label supplies a larger hit target.
        .frame(width: closeButtonSize, height: closeButtonSize)
    }

    private func notifyHeightChange(headerHeight: CGFloat?, contentHeight: CGFloat?) {
        guard let headerHeight, let contentHeight else { return }
        onSheetHeightChange?(headerHeight + contentHeight)
    }
}
