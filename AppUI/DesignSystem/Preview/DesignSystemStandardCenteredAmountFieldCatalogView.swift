import SafariServices
import SwiftUI

// Standard centered amount text field preview only and does not require review
struct DesignSystemStandardCenteredAmountFieldCatalogView: View {
    private struct Unit: Identifiable {
        let name: String
        let maxDecimals: Int
        let unitsPerBitcoin: Decimal?
        var id: String { name }
    }

    private static let previewUnits = [
        Unit(name: "USD", maxDecimals: 2, unitsPerBitcoin: nil),
        Unit(name: "BTC", maxDecimals: 8, unitsPerBitcoin: 1),
        Unit(name: "mBTC", maxDecimals: 5, unitsPerBitcoin: 1_000),
        Unit(name: "µBTC", maxDecimals: 2, unitsPerBitcoin: 1_000_000),
        Unit(name: "bits", maxDecimals: 2, unitsPerBitcoin: 1_000_000),
        Unit(name: "sats", maxDecimals: 0, unitsPerBitcoin: 100_000_000)
    ]
    private static let previewRate: Decimal = 81_600
    private static let warningThreshold: Decimal = 100
    private static let errorThreshold: Decimal = 1_000

    private static let warningWithLinkMessage: AttributedString = {
        var message = (try? AttributedString(
            markdown: "Recommended amount is at least 85,000 sats to avoid high funding fees. [Learn why](https://blockstream.com)."
        )) ?? "Recommended amount is at least 85,000 sats to avoid high funding fees. Learn why."
        for run in message.runs where run.link != nil {
            message[run.range].font = AppTypography.Label.smSemiBold.font
            message[run.range].underlineStyle = .single
            message[run.range].foregroundColor = .text.primary
        }
        return message
    }()

    @State private var unit = Self.previewUnits[0].name
    @State private var empty = ""
    @State private var filled = "3000"
    @State private var invalid = "3000"
    @State private var info = "3000"
    @State private var warning = "3000"
    @State private var warningWithLink = "15500"
    @State private var previewLink: PreviewLink?
    @State private var amount = "3000"
    @State private var feedbackAmount = ""
    @State private var showsUnitPicker = false
    @FocusState private var focused: Bool
    @FocusState private var feedbackFocused: Bool

    private var selectedUnit: Unit? {
        Self.previewUnits.first { $0.name == unit }
    }

    private var interactiveFeedback: AppStandardCenteredAmountField.Feedback? {
        guard !feedbackAmount.isEmpty else { return nil }
        guard let value = Decimal(
            string: feedbackAmount.replacingOccurrences(of: ",", with: "."),
            locale: Locale(identifier: "en_US_POSIX")
        ), value > 0 else {
            return .error("Enter an amount greater than zero.")
        }
        if value >= Self.errorThreshold { return .error("Amount exceeds the preview limit.") }
        if value >= Self.warningThreshold { return .warning("Check the amount before continuing.") }
        return .info("Amount is within the preview limit.")
    }

    // Offline conversion fixtures, independent of live rates or wallet balances.
    private func sampleConversion(_ text: String) -> String? {
        guard !text.isEmpty,
              let value = Decimal(
                string: text.replacingOccurrences(of: ",", with: "."),
                locale: Locale(identifier: "en_US_POSIX")
              ), let selectedUnit else { return nil }
        let target: Unit?
        let converted: Decimal
        if let scale = selectedUnit.unitsPerBitcoin {
            target = Self.previewUnits.first { $0.unitsPerBitcoin == nil }
            converted = value / scale * Self.previewRate
        } else {
            target = Self.previewUnits.first { $0.unitsPerBitcoin == 1 }
            converted = value / Self.previewRate
        }
        guard let target else { return nil }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = target.maxDecimals
        guard let formatted = formatter.string(from: NSDecimalNumber(decimal: converted)) else { return nil }
        return "≈ \(formatted) \(target.name)"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                example("Placeholder") {
                    AppStandardCenteredAmountField(text: $empty, unit: unit, placeholder: "3000") {
                        showsUnitPicker = true
                    }
                }
                example("Filled · conversion") {
                    AppStandardCenteredAmountField(text: $filled, unit: unit, conversion: sampleConversion(filled)) {
                        showsUnitPicker = true
                    }
                }
                example("Focus · interactive") {
                    AppStandardCenteredAmountField(
                        text: $amount,
                        unit: unit,
                        conversion: sampleConversion(amount),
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
                example("Error") {
                    AppStandardCenteredAmountField(
                        text: $invalid, unit: unit, conversion: sampleConversion(invalid), feedback: .error("Message")
                    ) {
                        showsUnitPicker = true
                    }
                }
                example("Info") {
                    AppStandardCenteredAmountField(
                        text: $info, unit: unit, conversion: sampleConversion(info), feedback: .info("Message")
                    ) {
                        showsUnitPicker = true
                    }
                }
                example("Warning") {
                    AppStandardCenteredAmountField(
                        text: $warning, unit: unit, conversion: sampleConversion(warning), feedback: .warning("Message")
                    ) {
                        showsUnitPicker = true
                    }
                }
                example("Warning with link") {
                    AppStandardCenteredAmountField(
                        text: $warningWithLink,
                        unit: "sats",
                        conversion: "≈ 12.65 USD",
                        feedback: .warning(Self.warningWithLinkMessage)
                    )
                }
                example("Disabled · empty") {
                    AppStandardCenteredAmountField(text: .constant(""), unit: unit, placeholder: "3000") {
                        showsUnitPicker = true
                    }
                    .disabled(true)
                }
                example("Disabled · filled") {
                    AppStandardCenteredAmountField(text: .constant("3000"), unit: unit) {
                        showsUnitPicker = true
                    }
                    .disabled(true)
                }
                example("Disabled · filled with conversion") {
                    AppStandardCenteredAmountField(
                        text: .constant("3000"),
                        unit: unit,
                        conversion: sampleConversion("3000")
                    ) {
                        showsUnitPicker = true
                    }
                    .disabled(true)
                }
                example("Interactive · info ↔ warning ↔ error") {
                    AppStandardCenteredAmountField(
                        text: $feedbackAmount,
                        unit: unit,
                        conversion: sampleConversion(feedbackAmount),
                        feedback: interactiveFeedback,
                        focused: $feedbackFocused
                    ) {
                        showsUnitPicker = true
                    }
                    Text("Enter \(Self.warningThreshold.formatted()) for warning, \(Self.errorThreshold.formatted()) for error, or \((Self.warningThreshold / 2).formatted()) for info. Clear the field to reset.")
                        .font(.label.sm)
                        .foregroundStyle(.text.subtle)
                    HStack {
                        Button("Info") {
                            feedbackAmount = NSDecimalNumber(decimal: Self.warningThreshold / 2).stringValue
                        }
                        Button("Warning") {
                            feedbackAmount = NSDecimalNumber(decimal: Self.warningThreshold).stringValue
                        }
                        Button("Error") {
                            feedbackAmount = NSDecimalNumber(decimal: Self.errorThreshold).stringValue
                        }
                    }
                    Button("Dismiss keyboard") { feedbackFocused = false }
                }
                example("Without conversion") {
                    AppStandardCenteredAmountField(text: .constant("3000"), unit: unit)
                }
                example("Multiline feedback") {
                    AppStandardCenteredAmountField(
                        text: .constant("3000"),
                        unit: unit,
                        conversion: sampleConversion("3000"),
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
            NavigationStack {
                Picker("Currency", selection: $unit) {
                    ForEach(Self.previewUnits) { unit in
                        Text(unit.name).tag(unit.name)
                    }
                }
                .pickerStyle(.wheel)
                .navigationTitle("Currency")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button { showsUnitPicker = false } label: { Text("id_done") }
                    }
                }
            }
            .presentationDetents([.height(300)])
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
    DesignSystemStandardCenteredAmountFieldCatalogView()
}
