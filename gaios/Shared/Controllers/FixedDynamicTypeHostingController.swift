import SwiftUI

struct FixedDynamicTypeRootView<Content: View>: View {
    private let content: Content

    fileprivate init(content: Content) {
        self.content = content
    }

    var body: some View {
        content.dynamicTypeSize(.large)
    }
}

// Temporarily fixes SwiftUI text and layout metrics at .large while UIKit screens use fixed font sizes
// Remove all matches once the screens support Dynamic Type consistently
final class FixedDynamicTypeHostingController<Content: View>: UIHostingController<FixedDynamicTypeRootView<Content>> {
    init(rootView: Content) {
        super.init(rootView: FixedDynamicTypeRootView(content: rootView))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
