import SwiftUI

struct DesignSystemSegmentedControlCatalogView: View {
    private enum Segment: String, CaseIterable, Identifiable {
        case first = "First"
        case second = "Second"
        case third = "Third"

        var id: Self { self }

        var title: String {
            rawValue
        }
    }

    @State private var selection = Segment.first
    @State private var twoSegmentSelection = Segment.first
    @State private var longTitleSelection = Segment.first

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Normal")
                    .font(.headline)
                control

                Text("Two segments")
                    .font(.headline)
                AppSegmentedControl("Two segments", selection: $twoSegmentSelection, items: [Segment.first, .third]) { segment in
                    segment.title
                }

                Text("Disabled")
                    .font(.headline)
                control.disabled(true)

                Text("Long titles")
                    .font(.headline)
                AppSegmentedControl("Transaction filter", selection: $longTitleSelection, items: Segment.allCases) { segment in
                    switch segment {
                    case .first: "All transactions"
                    case .second: "Incoming transactions"
                    case .third: "Outgoing transactions"
                    }
                }

                Text("Selection: \(selection.rawValue)")
                    .font(.body.m)
                Button("Select second segment") {
                    selection = .second
                }
                .buttonStyle(.bordered)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var control: some View {
        AppSegmentedControl("Segment selection", selection: $selection, items: Segment.allCases) { segment in
            segment.title
        }
    }
}

#Preview {
    DesignSystemSegmentedControlCatalogView()
}
