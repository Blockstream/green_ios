import SwiftUI

private struct ColorToken {
    let name: String
    let color: Color

    init(_ name: String, _ color: Color) {
        self.name = name
        self.color = color
    }
}

private struct ColorTokenGroup {
    let name: String
    let tokens: [ColorToken]
}

// Color token preview only and does not require review
struct DesignSystemColorCatalogView: View {
    private let groups: [ColorTokenGroup] = [
        ColorTokenGroup(name: "Text", tokens: [
            ColorToken("brand", .text.brand),
            ColorToken("brandHover", .text.brandHover),
            ColorToken("disabled", .text.disabled),
            ColorToken("inverse", .text.inverse),
            ColorToken("primary", .text.primary),
            ColorToken("subtle", .text.subtle)
        ]),
        ColorTokenGroup(name: "Action", tokens: [
            ColorToken("primary", .action.primary),
            ColorToken("pressed", .action.pressed),
            ColorToken("disabled", .action.disabled),
            ColorToken("onPrimary", .action.onPrimary),
            ColorToken("onPrimaryInverted", .action.onPrimaryInverted),
            ColorToken("primaryInverted", .action.primaryInverted),
            ColorToken("primaryInvertedDisabled", .action.primaryInvertedDisabled),
            ColorToken("primaryInvertedPressed", .action.primaryInvertedPressed)
        ]),
        ColorTokenGroup(name: "Border", tokens: [
            ColorToken("bold", .border.bold),
            ColorToken("brand", .border.brand),
            ColorToken("inverse", .border.inverse),
            ColorToken("subtle", .border.subtle)
        ]),
        ColorTokenGroup(name: "Feedback / Info", tokens: [
            ColorToken("accent", .feedback.info.accent),
            ColorToken("fill", .feedback.info.fill),
            ColorToken("onFill", .feedback.info.onFill),
            ColorToken("stroke", .feedback.info.stroke)
        ]),
        ColorTokenGroup(name: "Feedback / Negative", tokens: [
            ColorToken("accent", .feedback.negative.accent),
            ColorToken("fill", .feedback.negative.fill),
            ColorToken("onFill", .feedback.negative.onFill),
            ColorToken("stroke", .feedback.negative.stroke)
        ]),
        ColorTokenGroup(name: "Feedback / Positive", tokens: [
            ColorToken("accent", .feedback.positive.accent),
            ColorToken("fill", .feedback.positive.fill),
            ColorToken("onFill", .feedback.positive.onFill),
            ColorToken("stroke", .feedback.positive.stroke)
        ]),
        ColorTokenGroup(name: "Feedback / Warning", tokens: [
            ColorToken("accent", .feedback.warning.accent),
            ColorToken("fill", .feedback.warning.fill),
            ColorToken("onFill", .feedback.warning.onFill),
            ColorToken("stroke", .feedback.warning.stroke)
        ]),
        ColorTokenGroup(name: "Icon", tokens: [
            ColorToken("base", .icon.base),
            ColorToken("brand", .icon.brand),
            ColorToken("disabled", .icon.disabled),
            ColorToken("inverse", .icon.inverse),
            ColorToken("subtle", .icon.subtle)
        ]),
        ColorTokenGroup(name: "Overlay", tokens: [
            ColorToken("scrim", .overlay.scrim)
        ]),
        ColorTokenGroup(name: "Surface", tokens: [
            ColorToken("base", .surface.base),
            ColorToken("canvas", .surface.canvas),
            ColorToken("overlay", .surface.overlay),
            ColorToken("raised", .surface.raised),
            ColorToken("scrim", .surface.scrim),
            ColorToken("sunken", .surface.sunken),
            ColorToken("segmented.selected", .surface.segmented.selected)
        ]),
        ColorTokenGroup(name: "Asset brands", tokens: [
            ColorToken("bitcoin", .asset.bitcoin),
            ColorToken("liquid", .asset.liquid),
            ColorToken("lightning", .asset.lightning),
            ColorToken("tether", .asset.tether)
        ])
    ]

    var body: some View {
        List {
            ForEach(groups, id: \.name) { group in
                Section {
                    ForEach(group.tokens, id: \.name) { token in
                        HStack(spacing: 12) {
                            Text(token.name)
                                .font(.subheadline)
                            Spacer(minLength: 8)
                            ColorSchemeSwatch(color: token.color, scheme: .light)
                            ColorSchemeSwatch(color: token.color, scheme: .dark)
                        }
                    }
                } header: {
                    HStack(spacing: 12) {
                        Text(group.name)
                        Spacer(minLength: 8)
                        if group.name == "Text" {
                            colorSchemeTitle("Light")
                            colorSchemeTitle("Dark")
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private func colorSchemeTitle(_ title: String) -> some View {
        Text(title)
            .textCase(nil)
            .font(.system(size: 10, weight: .medium))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(width: 32)
    }
}

private struct ColorSchemeSwatch: View {
    let color: Color
    let scheme: ColorScheme

    var body: some View {
        RoundedRectangle(cornerRadius: 7)
            .fill(color)
            .frame(width: 32, height: 32)
            .overlay {
                RoundedRectangle(cornerRadius: 7)
                    .strokeBorder(.gray.opacity(0.35))
            }
            .environment(\.colorScheme, scheme)
    }
}

#Preview {
    DesignSystemColorCatalogView()
}
