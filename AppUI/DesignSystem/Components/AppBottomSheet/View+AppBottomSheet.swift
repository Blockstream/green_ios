import SwiftUI

extension View {
    func appBottomSheet<SheetContent: View>(
        isPresented: Binding<Bool>,
        title: LocalizedStringResource,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> SheetContent
    ) -> some View {
        sheet(isPresented: isPresented, onDismiss: onDismiss) {
            AppBottomSheet(title: title, content: content)
                .fitPresentationDetentsToContent()
        }
    }
}

extension AppBottomSheet {
    func fitPresentationDetentsToContent(additionalDetents: Set<PresentationDetent> = []) -> some View {
        modifier(FitSheetToContentModifier(additionalDetents: additionalDetents))
    }
}

private struct FitSheetToContentModifier: ViewModifier {
    let additionalDetents: Set<PresentationDetent>

    @State private var sheetHeight: CGFloat = 1

    func body(content: Content) -> some View {
        content
            .environment(\.onSheetHeightChange, { measuredHeight in
                guard measuredHeight.isFinite, measuredHeight > 0,
                      abs(measuredHeight - sheetHeight) > 0.5 else { return }
                sheetHeight = measuredHeight
            })
            .presentationDetents(additionalDetents.union([.height(sheetHeight)]))
    }
}
