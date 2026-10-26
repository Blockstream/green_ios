import SwiftUI

extension Color {
    static let text = TextColors()
    static let action = ActionColors()
    static let border = BorderColors()
    static let control = ControlColors()
    static let feedback = FeedbackColors()
    static let icon = IconColors()
    static let overlay = OverlayColors()
    static let surface = SurfaceColors()

    struct TextColors {
        let brand = Color(AppColors.Text.brand)
        let brandHover = Color(AppColors.Text.brandHover)
        let disabled = Color(AppColors.Text.disabled)
        let inverse = Color(AppColors.Text.inverse)
        let primary = Color(AppColors.Text.primary)
        let subtle = Color(AppColors.Text.subtle)
    }

    struct ActionColors {
        let primary = Color(AppColors.Action.primary)
        let pressed = Color(AppColors.Action.pressed)
        let disabled = Color(AppColors.Action.disabled)
        let onPrimary = Color(AppColors.Action.onPrimary)
        let onPrimaryInverted = Color(AppColors.Action.onPrimaryInverted)
        let primaryInverted = Color(AppColors.Action.primaryInverted)
        let primaryInvertedDisabled = Color(AppColors.Action.primaryInvertedDisabled)
        let primaryInvertedPressed = Color(AppColors.Action.primaryInvertedPressed)
    }

    struct BorderColors {
        let bold = Color(AppColors.Border.bold)
        let brand = Color(AppColors.Border.brand)
        let inverse = Color(AppColors.Border.inverse)
        let subtle = Color(AppColors.Border.subtle)
    }

    struct ControlColors {
        let fill = Color(AppColors.Control.fill)
        let thumb = Color(AppColors.Control.thumb)
        let thumbOff = Color(AppColors.Control.thumbOff)
        let trackOff = Color(AppColors.Control.trackOff)
        let borderOff = Color(AppColors.Control.borderOff)
    }

    struct FeedbackColors {
        let info = InfoColors()
        let negative = NegativeColors()
        let positive = PositiveColors()
        let warning = WarningColors()

        struct InfoColors {
            let accent = Color(AppColors.Feedback.Info.accent)
            let fill = Color(AppColors.Feedback.Info.fill)
            let onFill = Color(AppColors.Feedback.Info.onFill)
            let stroke = Color(AppColors.Feedback.Info.stroke)
        }

        struct NegativeColors {
            let accent = Color(AppColors.Feedback.Negative.accent)
            let fill = Color(AppColors.Feedback.Negative.fill)
            let onFill = Color(AppColors.Feedback.Negative.onFill)
            let stroke = Color(AppColors.Feedback.Negative.stroke)
        }

        struct PositiveColors {
            let accent = Color(AppColors.Feedback.Positive.accent)
            let fill = Color(AppColors.Feedback.Positive.fill)
            let onFill = Color(AppColors.Feedback.Positive.onFill)
            let stroke = Color(AppColors.Feedback.Positive.stroke)
        }

        struct WarningColors {
            let accent = Color(AppColors.Feedback.Warning.accent)
            let fill = Color(AppColors.Feedback.Warning.fill)
            let onFill = Color(AppColors.Feedback.Warning.onFill)
            let stroke = Color(AppColors.Feedback.Warning.stroke)
        }
    }

    struct IconColors {
        let base = Color(AppColors.Icon.base)
        let brand = Color(AppColors.Icon.brand)
        let disabled = Color(AppColors.Icon.disabled)
        let inverse = Color(AppColors.Icon.inverse)
        let subtle = Color(AppColors.Icon.subtle)
    }

    struct OverlayColors {
        let scrim = Color(AppColors.Overlay.scrim)
    }

    struct SurfaceColors {
        let base = Color(AppColors.Surface.base)
        let canvas = Color(AppColors.Surface.canvas)
        let overlay = Color(AppColors.Surface.overlay)
        let raised = Color(AppColors.Surface.raised)
        let scrim = Color(AppColors.Surface.scrim)
        let sunken = Color(AppColors.Surface.sunken)
        let segmented = SegmentedColors()

        struct SegmentedColors {
            let selected = Color(AppColors.Surface.Segmented.selected)
        }
    }
}
