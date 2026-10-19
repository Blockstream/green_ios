import SwiftUI

struct AppAlertBannerStack<Content: View>: View {
    private let spacing: CGFloat
    private let content: Content

    init(
        spacing: CGFloat = -68,
        @ViewBuilder content: () -> Content
    ) {
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
        _VariadicView.Tree(AppAlertBannerStackRoot(spacing: spacing)) {
            content
        }
    }
}

@MainActor
private struct AppAlertBannerStackRoot: _VariadicView_MultiViewRoot {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var orderedIDs: [AnyHashable] = []

    let spacing: CGFloat

    private let stackAnimation: Animation = .spring(response: 0.38, dampingFraction: 0.82)

    func body(children: _VariadicView.Children) -> some View {
        let ordered = orderedChildren(from: children)

        VStack(spacing: spacing) {
            ForEach(Array(ordered.enumerated()), id: \.element.id) { index, child in
                let isExpanded = index == ordered.count - 1

                child
                    .zIndex(Double(index))
                    .transition(
                        .asymmetric(
                            insertion: .opacity.combined(with: .scale(scale: 0.96)),
                            removal: .opacity.combined(with: .scale(scale: 0.96))
                        )
                    )
                    .accessibilityElement(children: isExpanded ? .contain : .combine)
                    .accessibilityAddTraits(isExpanded ? [] : .isButton)
                    .highPriorityGesture(
                        TapGesture().onEnded {
                            bringToFront(at: index, in: ordered)
                        },
                        including: isExpanded ? .subviews : .gesture
                    )
            }
        }
        .animation(reduceMotion ? nil : stackAnimation, value: ordered.map(\.id))
    }

    private func bringToFront(at index: Int, in ordered: [_VariadicView.Children.Element]) {
        guard ordered.indices.contains(index), ordered.count > 1 else { return }
        var ids = ordered.map(\.id)
        ids.append(ids.remove(at: index))
        orderedIDs = ids
    }

    private func orderedChildren(from children: _VariadicView.Children) -> [_VariadicView.Children.Element] {
        let elements = Array(children)
        guard elements.count > 1, !orderedIDs.isEmpty else {
            return elements
        }

        let elementsByID = Dictionary(
            elements.map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        var result = orderedIDs.compactMap { elementsByID[$0] }

        for element in elements where !result.contains(where: { $0.id == element.id }) {
            result.append(element)
        }

        return result
    }
}
