import SwiftUI

enum AppColors {
    enum Text {
        static let brand: ColorResource = .Text.brand
        static let brandHover: ColorResource = .Text.brandHover
        static let disabled: ColorResource = .Text.disabled
        static let inverse: ColorResource = .Text.inverse
        static let primary: ColorResource = .Text.primary
        static let subtle: ColorResource = .Text.subtle
    }

    enum Action {
        static let primary: ColorResource = .Action.primary
        static let pressed: ColorResource = .Action.pressed
        static let disabled: ColorResource = .Action.disabled
        static let onPrimary: ColorResource = .Action.onPrimary
        static let onPrimaryInverted: ColorResource = .Action.onPrimaryInverted
        static let primaryInverted: ColorResource = .Action.primaryInverted
        static let primaryInvertedDisabled: ColorResource = .Action.primaryInvertedDisabled
        static let primaryInvertedPressed: ColorResource = .Action.primaryInvertedPressed
    }

    enum Border {
        static let bold: ColorResource = .Border.bold
        static let brand: ColorResource = .Border.brand
        static let inverse: ColorResource = .Border.inverse
        static let subtle: ColorResource = .Border.subtle
    }

    enum Control {
        static let fill: ColorResource = .Control.fill
        static let thumb: ColorResource = .Control.thumb
        static let thumbOff: ColorResource = .Control.thumbOff
        static let trackOff: ColorResource = .Control.trackOff
        static let borderOff: ColorResource = .Control.borderOff
    }

    enum Feedback {
        enum Info {
            static let accent: ColorResource = .Feedback.Info.accent
            static let fill: ColorResource = .Feedback.Info.fill
            static let onFill: ColorResource = .Feedback.Info.onFill
            static let stroke: ColorResource = .Feedback.Info.stroke
        }

        enum Negative {
            static let accent: ColorResource = .Feedback.Negative.accent
            static let fill: ColorResource = .Feedback.Negative.fill
            static let onFill: ColorResource = .Feedback.Negative.onFill
            static let stroke: ColorResource = .Feedback.Negative.stroke
        }

        enum Positive {
            static let accent: ColorResource = .Feedback.Positive.accent
            static let fill: ColorResource = .Feedback.Positive.fill
            static let onFill: ColorResource = .Feedback.Positive.onFill
            static let stroke: ColorResource = .Feedback.Positive.stroke
        }

        enum Warning {
            static let accent: ColorResource = .Feedback.Warning.accent
            static let fill: ColorResource = .Feedback.Warning.fill
            static let onFill: ColorResource = .Feedback.Warning.onFill
            static let stroke: ColorResource = .Feedback.Warning.stroke
        }
    }

    enum Icon {
        static let base: ColorResource = .Icon.base
        static let brand: ColorResource = .Icon.brand
        static let disabled: ColorResource = .Icon.disabled
        static let inverse: ColorResource = .Icon.inverse
        static let subtle: ColorResource = .Icon.subtle
    }

    enum Overlay {
        static let scrim: ColorResource = .Overlay.scrim
    }

    enum Surface {
        static let base: ColorResource = .Surface.base
        static let canvas: ColorResource = .Surface.canvas
        static let overlay: ColorResource = .Surface.overlay
        static let raised: ColorResource = .Surface.raised
        static let scrim: ColorResource = .Surface.scrim
        static let sunken: ColorResource = .Surface.sunken
    
        enum Segmented {
            static let selected: ColorResource = .Surface.Segmented.selected
        }
    }
}
