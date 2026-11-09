import SwiftUI

// Design system navigation preview only and does not require review
public struct DesignSystemCatalogView: View {
    public enum Destination: Hashable {
        case colors
        case typography
        case buttons
        case navigationBar
        case bottomSheets
        case segmentedControl
        case switches
        case checkboxes
        case links
        case radio
        case iconButtons
        case actionTileAndBar
        case buySendAmountFields
        case standardCenteredAmountField
        case feeAmountField
        case noteTextArea
        case addressTextArea
        case textField
        case progressBar
        case progressRing
        case alertBanners
        case tabBar
        case toast
        case addressText
        case localization
        case riveView
        case qrCode
        case searchField
        case loadingOverlay

        public var title: String {
            switch self {
            case .colors: return "Colors"
            case .typography: return "Typography"
            case .buttons: return "Buttons"
            case .navigationBar: return "Navigation Bar"
            case .bottomSheets: return "Bottom Sheets"
            case .segmentedControl: return "Segmented Control"
            case .switches: return "Switches"
            case .checkboxes: return "Checkboxes"
            case .links: return "Links"
            case .radio: return "Radio"
            case .iconButtons: return "Icon Buttons"
            case .actionTileAndBar: return "Action Tile & Bar"
            case .buySendAmountFields: return "Buy/Send amount fields"
            case .standardCenteredAmountField: return "Standard Centered Amount Field"
            case .feeAmountField: return "Fee Amount Field"
            case .noteTextArea: return "Note Text Area"
            case .addressTextArea: return "Address Text Area"
            case .textField: return "Text Field"
            case .progressBar: return "Progress Bar"
            case .progressRing: return "Progress Ring"
            case .alertBanners: return "Alert Banners"
            case .tabBar: return "Tab Bar"
            case .toast: return "Toast"
            case .addressText: return "Address Text"
            case .localization: return "Localization"
            case .riveView: return "Rive View"
            case .qrCode: return "QR Code"
            case .searchField: return "Search Field"
            case .loadingOverlay: return "Loading Overlay"
            }
        }

        @MainActor @ViewBuilder public var content: some View {
            switch self {
            case .colors: DesignSystemColorCatalogView()
            case .typography: DesignSystemTypographyCatalogView()
            case .buttons: DesignSystemButtonCatalogView()
            case .navigationBar: DesignSystemNavigationBarCatalogView()
            case .bottomSheets: DesignSystemBottomSheetCatalogView()
            case .segmentedControl: DesignSystemSegmentedControlCatalogView()
            case .switches: DesignSystemToggleCatalogView()
            case .checkboxes: DesignSystemCheckboxCatalogView()
            case .links: DesignSystemLinkCatalogView()
            case .radio: DesignSystemRadioCatalogView()
            case .iconButtons: DesignSystemIconButtonCatalogView()
            case .actionTileAndBar: DesignSystemActionTileAndBarCatalogView()
            case .buySendAmountFields: DesignSystemBuySendAmountFieldCatalogView()
            case .standardCenteredAmountField: DesignSystemStandardCenteredAmountFieldCatalogView()
            case .feeAmountField: DesignSystemFeeAmountFieldCatalogView()
            case .noteTextArea: DesignSystemNoteTextAreaCatalogView()
            case .addressTextArea: DesignSystemAppAddressTextAreaCatalogView()
            case .textField: DesignSystemTextFieldCatalogView()
            case .progressBar: DesignSystemProgressBarCatalogView()
            case .progressRing: DesignSystemProgressRingCatalogView()
            case .alertBanners: DesignSystemAlertBannerCatalogView()
            case .tabBar: DesignSystemTabBarCatalogView()
            case .toast: DesignSystemToastCatalogView()
            case .addressText: DesignSystemAddressTextCatalogView()
            case .localization: LocalizationCatalogView()
            case .riveView: RiveAnimationCatalogView()
            case .qrCode: DesignSystemQRCodeCatalogView()
            case .searchField: DesignSystemSearchFieldCatalogView()
            case .loadingOverlay: LoadingOverlayCatalogView()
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
                catalogRow("Colors", systemImage: "paintbrush", destination: .colors)
                catalogRow("Typography", systemImage: "textformat", destination: .typography)
                catalogRow("Localization", systemImage: "globe", destination: .localization)
            }

            Section("Components") {
                catalogRow("Buttons", systemImage: "rectangle.and.hand.point.up.left", destination: .buttons)
                catalogRow("Navigation Bar", systemImage: "rectangle.topthird.inset.filled", destination: .navigationBar)
                catalogRow("Bottom Sheets", systemImage: "rectangle.bottomthird.inset.filled", destination: .bottomSheets)
                catalogRow("Segmented Control", systemImage: "rectangle.split.3x1", destination: .segmentedControl)
                catalogRow("Switches", systemImage: "switch.2", destination: .switches)
                catalogRow("Checkboxes", systemImage: "checkmark.square", destination: .checkboxes)
                catalogRow("Links", systemImage: "link", destination: .links)
                catalogRow("Radio", systemImage: "circle.inset.filled", destination: .radio)
                catalogRow("Icon Buttons", systemImage: "button.programmable.square", destination: .iconButtons)
                catalogRow("Action Tile & Bar", systemImage: "hand.tap", destination: .actionTileAndBar)
                catalogRow("Buy/Send amount fields", systemImage: "textformat.123", destination: .buySendAmountFields)
                catalogRow("Standard Centered Amount Field", systemImage: "textformat.123", destination: .standardCenteredAmountField)
                catalogRow("Fee Amount Field", systemImage: "number", destination: .feeAmountField)
                catalogRow("Note Text Area", systemImage: "rectangle", destination: .noteTextArea)
                catalogRow("Address Text Area", systemImage: "text.alignleft", destination: .addressTextArea)
                catalogRow("Text Field", systemImage: "character.cursor.ibeam", destination: .textField)
                catalogRow("Progress Bar", systemImage: "rectangle.lefthalf.filled", destination: .progressBar)
                catalogRow("Progress Ring", systemImage: "circle.dashed", destination: .progressRing)
                catalogRow("Alert Banners", systemImage: "exclamationmark.triangle", destination: .alertBanners)
                catalogRow("Tab Bar", systemImage: "rectangle.bottomthird.inset.filled", destination: .tabBar)
                catalogRow("Toast", systemImage: "bell", destination: .toast)
                catalogRow("Address Text", systemImage: "textformat.abc", destination: .addressText)
                catalogRow("QR Code", systemImage: "qrcode.viewfinder", destination: .qrCode)
                catalogRow("Search Field", systemImage: "magnifyingglass", destination: .searchField)
            }

            Section("Composite Views") {
                catalogRow("Loading Overlay", systemImage: "hourglass", destination: .loadingOverlay)
            }

            Section("Animations") {
                catalogRow("Rive View", systemImage: "figure.walk.motion", destination: .riveView)
            }
        }
        .listStyle(.insetGrouped)
    }

    private func catalogRow(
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
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: DesignSystemCatalogView.Destination.self) { destination in
                destination.content
                    .navigationTitle(destination.title)
            }
        }
        .tint(.icon.base)
    }
}

#Preview {
    DesignSystemCatalogPreview()
}
