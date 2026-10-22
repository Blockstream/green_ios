import SwiftUI

extension ShapeStyle where Self == Color {
    static var text: Color.TextColors { Color.text }
    static var action: Color.ActionColors { Color.action }
    static var border: Color.BorderColors { Color.border }
    static var control: Color.ControlColors { Color.control }
    static var feedback: Color.FeedbackColors { Color.feedback }
    static var icon: Color.IconColors { Color.icon }
    static var overlay: Color.OverlayColors { Color.overlay }
    static var surface: Color.SurfaceColors { Color.surface }

    static var asset: Color.AssetColors { Color.asset }
}
