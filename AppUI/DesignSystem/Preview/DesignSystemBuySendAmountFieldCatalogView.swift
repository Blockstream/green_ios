import SafariServices
import SwiftUI

public struct DesignSystemBuySendAmountFieldCatalogView: View {
    public struct Unit: Identifiable {
        public let name: String
        public let maxDecimals: Int
        public let unitsPerBitcoin: Decimal?
        public var id: String { name }

        public init(name: String, maxDecimals: Int, unitsPerBitcoin: Decimal? = nil) {
            self.name = name
            self.maxDecimals = maxDecimals
            self.unitsPerBitcoin = unitsPerBitcoin
        }
    }

    // Offline preview fixtures.
    private static let previewUnits: [Unit] = [
        Unit(name: "USD", maxDecimals: 2),
        Unit(name: "BTC", maxDecimals: 8, unitsPerBitcoin: 1),
        Unit(name: "mBTC", maxDecimals: 5, unitsPerBitcoin: 1_000),
        Unit(name: "µBTC", maxDecimals: 2, unitsPerBitcoin: 1_000_000),
        Unit(name: "bits", maxDecimals: 2, unitsPerBitcoin: 1_000_000),
        Unit(name: "sats", maxDecimals: 0, unitsPerBitcoin: 100_000_000)
    ]
    private static let previewRate: Decimal = 81_600
    private static let warningThreshold: Decimal = 100
    private static let errorThreshold: Decimal = 1_000

    private let units = Self.previewUnits
    @State private var unit = Self.previewUnits[0].name
    @State private var empty = ""
    @State private var placeholderAmount = ""
    @State private var filled = "300"
    @State private var invalid = "300"
    @State private var warning = "300"
    @State private var warningWithLink = "50000"
    @State private var amount = ""
    @State private var feedbackAmount = ""
    @State private var showsUnitPicker = false
    @State private var previewLink: PreviewLink?
    @FocusState private var focused: Bool
    @FocusState private var feedbackFocused: Bool

    private var selectedUnit: Unit? { units.first { $0.name == unit } }
    private var numericAmount: Decimal? {
        Decimal(string: amount.replacingOccurrences(of: ",", with: "."), locale: Locale(identifier: "en_US_POSIX"))
    }
    private var validationFeedback: AppBuySendAmountField.Feedback? {
        guard !amount.isEmpty else { return nil }
        return (numericAmount ?? 0) > 0 ? nil : .error("Enter an amount greater than zero.")
    }

    private var interactiveFeedback: AppBuySendAmountField.Feedback? {
        guard !feedbackAmount.isEmpty else { return nil }
        guard let value = Decimal(string: feedbackAmount.replacingOccurrences(of: ",", with: "."), locale: Locale(identifier: "en_US_POSIX")), value > 0 else {
            return .error("Enter an amount greater than zero.")
        }
        if value >= Self.errorThreshold { return .error("Amount exceeds the preview limit.") }
        if value >= Self.warningThreshold { return .warning("Check the amount before continuing.") }
        return nil
    }

    private var warningLinkFeedback: AppBuySendAmountField.Feedback {
        let markdown = "Recommended amount is at least 85,000 sats to avoid high funding fees. [Learn why](https://blockstream.com)."
        var attributed = (try? AttributedString(markdown: markdown)) ?? AttributedString(markdown)
        for run in attributed.runs where run.link != nil {
            attributed[run.range].font = AppTypography.Label.smSemiBold.font
            attributed[run.range].underlineStyle = .single
            attributed[run.range].foregroundColor = .text.primary
        }
        return .warning(attributed)
    }

    private func sampleConversion(_ text: String) -> String? {
        guard !text.isEmpty,
              let value = Decimal(string: text.replacingOccurrences(of: ",", with: "."), locale: Locale(identifier: "en_US_POSIX")) else { return nil }
        if let scale = selectedUnit?.unitsPerBitcoin {
            guard let fiat = units.first(where: { $0.unitsPerBitcoin == nil }) else { return nil }
            return "≈ " + Self.format(value / scale * Self.previewRate, digits: fiat.maxDecimals) + " " + fiat.name
        }
        guard let bitcoin = units.first(where: { $0.unitsPerBitcoin == 1 }) else { return nil }
        return "≈ " + Self.format(value / Self.previewRate, digits: bitcoin.maxDecimals) + " " + bitcoin.name
    }

    static func format(_ value: Decimal, digits: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = digits
        return formatter.string(from: NSDecimalNumber(decimal: value)) ?? ""
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                example("Empty") {
                    AppBuySendAmountField(text: $empty, unit: unit) {
                        showsUnitPicker = true
                    }
                }
                example("Placeholder") {
                    AppBuySendAmountField(text: $placeholderAmount, unit: unit, placeholder: "300") {
                        showsUnitPicker = true
                    }
                }
                example("Filled") {
                    AppBuySendAmountField(text: $filled, unit: unit, conversion: sampleConversion(filled)) {
                        showsUnitPicker = true
                    }
                }
                example("Error") {
                    AppBuySendAmountField(
                        text: $invalid,
                        unit: unit,
                        conversion: sampleConversion(invalid),
                        feedback: .error("Insufficient funds.")
                    ) {
                        showsUnitPicker = true
                    }
                }
                example("Warning") {
                    AppBuySendAmountField(
                        text: $warning,
                        unit: unit,
                        conversion: sampleConversion(warning),
                        feedback: .warning("Check the amount before continuing.")
                    ) {
                        showsUnitPicker = true
                    }
                }
                example("Warning with link") {
                    AppBuySendAmountField(
                        text: $warningWithLink,
                        unit: "sats",
                        conversion: "≈ 40.80 USD",
                        feedback: warningLinkFeedback
                    ) {
                        showsUnitPicker = true
                    }
                }
                example("Disabled - empty") {
                    AppBuySendAmountField(text: .constant(""), unit: unit, placeholder: "300") {
                        showsUnitPicker = true
                    }
                    .disabled(true)
                }
                example("Disabled - filled") {
                    AppBuySendAmountField(text: .constant("300"), unit: unit) {
                        showsUnitPicker = true
                    }
                    .disabled(true)
                }
                example("Disabled - filled with conversion") {
                    AppBuySendAmountField(text: .constant("300"), unit: unit, conversion: sampleConversion("300")) {
                        showsUnitPicker = true
                    }
                    .disabled(true)
                }
                example("Without conversion") {
                    AppBuySendAmountField(text: .constant("300"), unit: unit) {
                        showsUnitPicker = true
                    }
                }
                example("Interactive · focus, conversion and validation") {
                    AppBuySendAmountField(
                        text: $amount,
                        unit: unit,
                        conversion: sampleConversion(amount),
                        feedback: validationFeedback,
                        focused: $focused
                    ) {
                        showsUnitPicker = true
                    }
                    HStack {
                        Button("Focus") { focused = true }
                        Spacer()
                        Button("Dismiss keyboard") { focused = false }
                    }
                }
                example("Interactive - warning <-> error") {
                    AppBuySendAmountField(
                        text: $feedbackAmount,
                        unit: unit,
                        conversion: sampleConversion(feedbackAmount),
                        feedback: interactiveFeedback,
                        focused: $feedbackFocused
                    )
                    Text("Enter \(Self.format(Self.warningThreshold, digits: 0)) for warning, \(Self.format(Self.errorThreshold, digits: 0)) for error, or \(Self.format(Self.warningThreshold / 2, digits: 0)) for the default state. Clear the field to reset.")
                        .font(.label.sm)
                        .foregroundStyle(.text.subtle)
                    HStack {
                        Button("Warning") { feedbackAmount = NSDecimalNumber(decimal: Self.warningThreshold).stringValue }
                        Button("Error") { feedbackAmount = NSDecimalNumber(decimal: Self.errorThreshold).stringValue }
                        Spacer()
                        Button("Dismiss keyboard") { feedbackFocused = false }
                    }
                }
                example("Multiline feedback") {
                    AppBuySendAmountField(
                        text: .constant("300"),
                        unit: unit,
                        conversion: sampleConversion("300"),
                        feedback: .warning("Check the amount and selected currency before continuing. This longer message demonstrates how feedback wraps across multiple lines.")
                    ) {
                        showsUnitPicker = true
                    }
                }
            }
            .padding(20)
        }
        .background(.surface.canvas)
        .environment(\.openURL, OpenURLAction { url in
            guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else {
                return .systemAction
            }
            previewLink = PreviewLink(url: url)
            return .handled
        })
        .sheet(isPresented: $showsUnitPicker) {
            AmountUnitPicker(unit: $unit, units: units)
        }
        .sheet(item: $previewLink) { link in
            SafariPreview(url: link.url)
                .ignoresSafeArea()
        }
    }

    private func example<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.text.subtle)
            content()
        }
    }
}

private struct AmountUnitPicker: View {
    @Binding var unit: String
    let units: [DesignSystemBuySendAmountFieldCatalogView.Unit]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Picker("Currency", selection: $unit) {
                ForEach(units) { unit in Text(unit.name).tag(unit.name) }
            }
            .pickerStyle(.wheel)
            .navigationTitle("Currency")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { Text("id_done") }
                }
            }
        }
        .presentationDetents([.height(300)])
    }
}

private struct PreviewLink: Identifiable {
    let id = UUID()
    let url: URL
}

private struct SafariPreview: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}

#Preview {
    DesignSystemBuySendAmountFieldCatalogView()
}

