import SwiftUI

struct AppQRCodeFrame: Shape {
    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        guard side > 0 else { return Path() }

        let scale = side / AppQRCodeMetrics.baseSize
        let inset = AppQRCodeMetrics.frameLineWidth / 2
        let bounds = CGRect(x: 0, y: 0, width: AppQRCodeMetrics.baseSize, height: AppQRCodeMetrics.baseSize)
            .insetBy(dx: inset, dy: inset)
        let length = min(AppQRCodeMetrics.frameCornerLength - inset, min(bounds.width, bounds.height) / 2)
        let radius = min(max(0, AppQRCodeMetrics.frameCornerRadius - inset), length)
        var path = Path()

        // Draw one corner in local coordinates, then reflect it into all four corners
        var corner = Path()
        corner.move(to: CGPoint(x: 0, y: length))
        corner.addLine(to: CGPoint(x: 0, y: radius))

        if radius > 0 {
            corner.addArc(
                center: CGPoint(x: radius, y: radius),
                radius: radius,
                startAngle: .degrees(180),
                endAngle: .degrees(270),
                clockwise: false
            )
        }
        corner.addLine(to: CGPoint(x: length, y: 0))

        for xScale in [CGFloat(1), -1] {
            for yScale in [CGFloat(1), -1] {
                path.addPath(corner, transform: CGAffineTransform(
                    a: xScale, b: 0, c: 0, d: yScale,
                    tx: xScale > 0 ? bounds.minX : bounds.maxX,
                    ty: yScale > 0 ? bounds.minY : bounds.maxY
                ))
            }
        }
        // Scale the completed outline so stroke, radius and corner lengths stay proportional
        return path
            .strokedPath(StrokeStyle(lineWidth: AppQRCodeMetrics.frameLineWidth, lineCap: .butt))
            .applying(CGAffineTransform(a: scale, b: 0, c: 0, d: scale, tx: rect.midX - side / 2, ty: rect.midY - side / 2))
    }
}
