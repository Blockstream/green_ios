import SwiftUI

private struct TypographyToken {
    let name: String
    let style: AppTypography.Style

    init(_ name: String, _ style: AppTypography.Style) {
        self.name = name
        self.style = style
    }
}

private struct TypographyTokenGroup {
    let name: String
    let tokens: [TypographyToken]
}

// Typography token preview only and does not require review
struct DesignSystemTypographyCatalogView: View {
    @State private var showsMultilineSample = false

    private let sampleText = "Lorem Ipsum is simply dummy text"
    private let multilineSample = "Lorem Ipsum is simply dummy text of the printing and typesetting industry"

    private var previewText: String {
        showsMultilineSample ? multilineSample : sampleText
    }

    private let groups: [TypographyTokenGroup] = [
        TypographyTokenGroup(name: "Body", tokens: [
            TypographyToken("s", .body.s),
            TypographyToken("m", .body.m),
            TypographyToken("l", .body.l)
        ]),
        TypographyTokenGroup(name: "Label", tokens: [
            TypographyToken("xs", .label.xs),
            TypographyToken("sm", .label.sm),
            TypographyToken("smSemiBold", .label.smSemiBold),
            TypographyToken("m", .label.m),
            TypographyToken("mMedium", .label.mMedium),
            TypographyToken("mSemiBold", .label.mSemiBold),
            TypographyToken("l", .label.l),
            TypographyToken("lMedium", .label.lMedium),
            TypographyToken("lSemiBold", .label.lSemiBold)
        ]),
        TypographyTokenGroup(name: "Title", tokens: [
            TypographyToken("xsBold", .title.xsBold),
            TypographyToken("sBold", .title.sBold),
            TypographyToken("sSemiBold", .title.sSemiBold),
            TypographyToken("m", .title.m),
            TypographyToken("mSemiBold", .title.mSemiBold),
            TypographyToken("lMedium", .title.lMedium),
            TypographyToken("lSemiBold", .title.lSemiBold),
            TypographyToken("lBold", .title.lBold),
            TypographyToken("xl", .title.xl),
            TypographyToken("xlMedium", .title.xlMedium),
            TypographyToken("xlSemiBold", .title.xlSemiBold),
            TypographyToken("xxlBold", .title.xxlBold)
        ]),
        TypographyTokenGroup(name: "Code", tokens: [
            TypographyToken("s", .code.s),
            TypographyToken("m", .code.m)
        ]),
        TypographyTokenGroup(name: "Overline", tokens: [
            TypographyToken("xs", .overline.xs),
            TypographyToken("s", .overline.s),
            TypographyToken("sSemiBold", .overline.sSemiBold)
        ]),
        TypographyTokenGroup(name: "Display", tokens: [
            TypographyToken("sMedium", .display.sMedium),
            TypographyToken("mMedium", .display.mMedium),
            TypographyToken("mSemiBold", .display.mSemiBold),
            TypographyToken("lSemiBold", .display.lSemiBold),
            TypographyToken("xlMedium", .display.xlMedium)
        ])
    ]

    var body: some View {
        List {
            Section("Preview") {
                Toggle("Multiline sample", isOn: $showsMultilineSample)
            }

            ForEach(groups, id: \.name) { group in
                Section(group.name) {
                    ForEach(group.tokens, id: \.name) { token in
                        TypographyTokenRow(token: token, sampleText: previewText)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }
}

private struct TypographyTokenRow: View {
    let token: TypographyToken
    let sampleText: String
    @State private var measuredHeight: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 8) {
                Text(token.name)
                    .font(.caption.weight(.semibold))
                Spacer(minLength: 4)
                Text("\(Int(token.style.fontSize)) pt - target \(Int(token.style.lineHeight)) pt - box \(measuredHeight, specifier: "%.1f") pt")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            Text(verbatim: sampleText)
                .font(token.style)
                .fixedSize(horizontal: false, vertical: true)
                .background {
                    GeometryReader { geometry in
                        Color.clear.preference(
                            key: TypographyHeightPreferenceKey.self,
                            value: geometry.size.height
                        )
                    }
                }
                .onPreferenceChange(TypographyHeightPreferenceKey.self) { measuredHeight = $0 }
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(token.name), \(token.style.fontName), \(Int(token.style.fontSize)) point font, \(Int(token.style.lineHeight)) point target line height")
    }
}

private struct TypographyHeightPreferenceKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

#Preview {
    NavigationStack {
        DesignSystemTypographyCatalogView()
            .navigationTitle("Typography")
    }
}
