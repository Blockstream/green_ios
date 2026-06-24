extension AppTypography.Style {
    static var body: BodyStyles { BodyStyles() }
    static var label: LabelStyles { LabelStyles() }
    static var title: TitleProvider { TitleProvider() }
    static var code: CodeProvider { CodeProvider() }
    static var overline: OverlineProvider { OverlineProvider() }
    static var display: DisplayProvider { DisplayProvider() }
    
    struct BodyStyles {
        var s: AppTypography.Style { AppTypography.Body.s }
        var m: AppTypography.Style { AppTypography.Body.m }
        var l: AppTypography.Style { AppTypography.Body.l }
    }

    struct LabelStyles {
        var xs: AppTypography.Style { AppTypography.Label.xs }
        var sm: AppTypography.Style { AppTypography.Label.sm }
        var smSemiBold: AppTypography.Style { AppTypography.Label.smSemiBold }
        var m: AppTypography.Style { AppTypography.Label.m }
        var mMedium: AppTypography.Style { AppTypography.Label.mMedium }
        var mSemiBold: AppTypography.Style { AppTypography.Label.mSemiBold }
        var l: AppTypography.Style { AppTypography.Label.l }
        var lMedium: AppTypography.Style { AppTypography.Label.lMedium }
        var lSemiBold: AppTypography.Style { AppTypography.Label.lSemiBold }
    }

    struct TitleProvider {
        var xsBold: AppTypography.Style { AppTypography.Title.xsBold }
        var sBold: AppTypography.Style { AppTypography.Title.sBold }
        var sSemiBold: AppTypography.Style { AppTypography.Title.sSemiBold }
        var m: AppTypography.Style { AppTypography.Title.m }
        var mSemiBold: AppTypography.Style { AppTypography.Title.mSemiBold }
        var lMedium: AppTypography.Style { AppTypography.Title.lMedium }
        var lSemiBold: AppTypography.Style { AppTypography.Title.lSemiBold }
        var lBold: AppTypography.Style { AppTypography.Title.lBold }
        var xl: AppTypography.Style { AppTypography.Title.xl }
        var xlMedium: AppTypography.Style { AppTypography.Title.xlMedium }
        var xlSemiBold: AppTypography.Style { AppTypography.Title.xlSemiBold }
        var xxlBold: AppTypography.Style { AppTypography.Title.xxlBold }
    }

    struct CodeProvider {
        var s: AppTypography.Style { AppTypography.Code.s }
        var m: AppTypography.Style { AppTypography.Code.m }
    }

    struct OverlineProvider {
        var xs: AppTypography.Style { AppTypography.Overline.xs }
        var s: AppTypography.Style { AppTypography.Overline.s }
        var sSemiBold: AppTypography.Style { AppTypography.Overline.sSemiBold }
    }

    struct DisplayProvider {
        var sMedium: AppTypography.Style { AppTypography.Display.sMedium }
        var mMedium: AppTypography.Style { AppTypography.Display.mMedium }
        var mSemiBold: AppTypography.Style { AppTypography.Display.mSemiBold }
        var lSemiBold: AppTypography.Style { AppTypography.Display.lSemiBold }
        var xlMedium: AppTypography.Style { AppTypography.Display.xlMedium }
    }
}
