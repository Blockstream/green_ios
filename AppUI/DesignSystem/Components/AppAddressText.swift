import SwiftUI

struct AppAddressText: View {
    enum Format {
        // The complete value in groups of four characters
        case grouped(highlightColor: Color)
        // The first and last rows, separated by an ellipsis when needed
        case groupedAbbreviated(highlightColor: Color)
        // The complete, unaccented value, with a line break after the first ?
        case plain
    }

    private struct CharacterGroup: Identifiable {
        let sourceRange: Range<Int>
        let text: String
        let isHighlighted: Bool

        var id: Range<Int> { sourceRange }
    }

    private enum Row: Identifiable {
        enum ID: Hashable {
            case content(Range<Int>)
            case ellipsis
        }

        case content([CharacterGroup])
        case ellipsis

        var id: ID {
            switch self {
            case let .content(groups):
                return .content((groups.first?.sourceRange.lowerBound ?? 0)..<(groups.last?.sourceRange.upperBound ?? 0))
            case .ellipsis:
                return .ellipsis
            }
        }
    }

    private static let typography = AppTypography.Code.m
    private static let groupLength = 4
    private static let groupsPerRow = 4
    private static let highlightedGroups = 2
    private static let fullRowLimit = 3

    @ScaledMetric(relativeTo: AppAddressText.typography.relativeTo) private var columnSpacing: CGFloat = 20
    @ScaledMetric(relativeTo: AppAddressText.typography.relativeTo) private var rowSpacing: CGFloat = 4

    private let value: String
    private let format: Format

    init(_ value: String, format: Format) {
        self.value = value
        self.format = format
    }

    var body: some View {
        Group {
            switch format {
            case .plain:
                Text(plainText)
                    .font(Self.typography)
                    .multilineTextAlignment(.leading)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            case let .grouped(highlightColor), let .groupedAbbreviated(highlightColor):
                let groups = makeGroups()
                ViewThatFits(in: .horizontal) {
                    groupedText(groups, columns: Self.groupsPerRow, highlightColor: highlightColor)
                    groupedText(groups, columns: Self.groupsPerRow / 2, highlightColor: highlightColor)
                    groupedText(groups, columns: 1, highlightColor: highlightColor)
                }
            }
        }
        .foregroundStyle(.text.primary)
        // Addresses and encoded payment requests retain their logical character order in RTL
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(value))
    }

    private var plainText: String {
        guard let separator = value.firstIndex(of: "?") else { return value }
        let queryStart = value.index(after: separator)
        guard queryStart != value.endIndex else { return value }
        return String(value[..<queryStart]) + "\n" + String(value[queryStart...])
    }

    private func groupedText(_ groups: [CharacterGroup], columns: Int, highlightColor: Color) -> some View {
        Grid(alignment: .leading, horizontalSpacing: columnSpacing, verticalSpacing: rowSpacing) {
            ForEach(makeRows(groups, columns: columns)) { row in
                switch row {
                case let .content(groups):
                    GridRow {
                        ForEach(groups) { group in
                            Text(group.text)
                                .font(Self.typography)
                                .foregroundStyle(group.isHighlighted ? highlightColor : Color.text.primary)
                                .fixedSize()
                        }
                    }
                case .ellipsis:
                    Text(verbatim: "...")
                        .font(Self.typography)
                        .frame(maxWidth: .infinity)
                        .gridCellColumns(columns)
                        .gridCellUnsizedAxes(.horizontal)
                }
            }
        }
        .fixedSize()
    }

    private func makeGroups() -> [CharacterGroup] {
        var groups: [CharacterGroup] = []
        var start = value.startIndex
        var position = 0
        let count = value.count
        let groupCount = (count + Self.groupLength - 1) / Self.groupLength

        while start < value.endIndex {
            let end = value.index(start, offsetBy: Self.groupLength, limitedBy: value.endIndex) ?? value.endIndex
            let groupNumber = position / Self.groupLength
            groups.append(CharacterGroup(
                sourceRange: position..<min(position + Self.groupLength, count),
                text: String(value[start..<end]),
                isHighlighted: groupNumber < Self.highlightedGroups || groupNumber >= groupCount - Self.highlightedGroups
            ))
            start = end
            position += Self.groupLength
        }
        return groups
    }

    private func makeRows(_ groups: [CharacterGroup], columns: Int) -> [Row] {
        if case .groupedAbbreviated = format, groups.count > columns * Self.fullRowLimit {
            return [
                .content(Array(groups.prefix(columns))),
                .ellipsis,
                .content(Array(groups.suffix(columns)))
            ]
        }

        return stride(from: 0, to: groups.count, by: columns).map { start in
            .content(Array(groups[start..<min(start + columns, groups.count)]))
        }
    }
}
