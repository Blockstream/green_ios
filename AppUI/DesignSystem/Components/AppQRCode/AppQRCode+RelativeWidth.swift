import SwiftUI

extension AppQRCode {
    func relativeWidth(_ ratio: CGFloat? = AppQRCodeMetrics.widthRatio) -> some View {
        RelativeWidthLayout(ratio: ratio) {
            self
        }
    }
}

extension AppQRCodeSymbol {
    func relativeWidth(_ ratio: CGFloat? = AppQRCodeMetrics.widthRatio) -> some View {
        RelativeWidthLayout(ratio: ratio) {
            self
        }
    }
}

private struct RelativeWidthLayout: Layout {
    let ratio: CGFloat?

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let subview = subviews.first else { return .zero }
        let childSize = subview.sizeThatFits(scaledProposal(from: proposal))
        guard let ratio, ratio < 1, let width = proposal.width, width.isFinite else {
            return childSize
        }
        return CGSize(width: max(childSize.width, width), height: childSize.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let subview = subviews.first else { return }
        let childSize = subview.sizeThatFits(scaledProposal(from: ProposedViewSize(bounds.size)))
        subview.place(
            at: CGPoint(x: bounds.midX, y: bounds.midY),
            anchor: .center,
            proposal: ProposedViewSize(childSize)
        )
    }

    private func scaledProposal(from proposal: ProposedViewSize) -> ProposedViewSize {
        guard let ratio, let width = proposal.width, width.isFinite else {
            return proposal
        }
        let scaledWidth = max(0, width * min(max(0, ratio), 1))
        return ProposedViewSize(width: scaledWidth, height: proposal.height)
    }
}
