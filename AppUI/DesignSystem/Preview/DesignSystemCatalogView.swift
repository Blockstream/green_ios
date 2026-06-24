import SwiftUI

// Design system navigation preview only and does not require review
public struct DesignSystemCatalogView: View {
    public enum Destination: Hashable {
        case colors
        case typography

        public var title: String {
            switch self {
            case .colors: return "Colors"
            case .typography: return "Typography"
            }
        }

        @ViewBuilder public var content: some View {
            switch self {
            case .colors: DesignSystemColorCatalogView()
            case .typography: DesignSystemTypographyCatalogView()
            }
        }
    }

    let onSelect: (Destination) -> Void

    public init(onSelect: @escaping (Destination) -> Void) {
        self.onSelect = onSelect
    }

    public var body: some View {
        List {
            Section("Tokens") {
                tokenRow("Colors", systemImage: "paintbrush", destination: .colors)
                tokenRow("Typography", systemImage: "textformat", destination: .typography)
            }
        }
        .listStyle(.insetGrouped)
    }

    private func tokenRow(
        _ title: String,
        systemImage: String,
        destination: Destination
    ) -> some View {
        Button {
            onSelect(destination)
        } label: {
            HStack {
                Label(title, systemImage: systemImage)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
        }
        .foregroundStyle(.primary)
    }
}

private struct DesignSystemCatalogPreview: View {
    @State private var path: [DesignSystemCatalogView.Destination] = []

    var body: some View {
        NavigationStack(path: $path) {
            DesignSystemCatalogView { destination in
                path.append(destination)
            }
            .navigationTitle("Design System")
            .navigationDestination(for: DesignSystemCatalogView.Destination.self) { destination in
                destination.content
                    .navigationTitle(destination.title)
            }
        }
    }
}

#Preview("Design System") {
    DesignSystemCatalogPreview()
}
