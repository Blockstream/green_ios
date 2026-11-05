import SwiftUI

// Bottom sheet preview only and does not require review
struct DesignSystemBottomSheetCatalogView: View {
    private enum Example: String, Identifiable {
        case shortLeadingTitle
        case shortCenteredTitle
        case longLeadingTitle
        case longCenteredTitle
        case withCloseButton
        case noCloseButton
        case contentFitted
        case mediumHeight
        case largeHeight
        case mediumAndLarge
        case fittedMediumAndLarge
        case shortScrollContent
        case longScrollContent
        case selectWallet
        case connectHardwareWallet
        case transactionDetails
        case largeType
        case renameWallet

        var id: String { rawValue }
    }

    @State private var selectedExample: Example?
    @State private var walletName = "Main wallet"
    @State private var showsNameError = false
    @State private var showsTransactionDetails = false
    @State private var isSearchingForDevice = false

    var body: some View {
        List {
            Section("Header") {
                exampleRow("Short title - leading", example: .shortLeadingTitle)
                exampleRow("Short title - centered", example: .shortCenteredTitle)
                exampleRow("Long title - leading", example: .longLeadingTitle)
                exampleRow("Long title - centered", example: .longCenteredTitle)
            }

            Section("Close button") {
                exampleRow("With close button (default)", example: .withCloseButton)
                exampleRow("Without close button", example: .noCloseButton)
            }

            Section("Height") {
                exampleRow("Fit to content", example: .contentFitted)
                exampleRow("Medium", example: .mediumHeight)
                exampleRow("Large", example: .largeHeight)
                exampleRow("Medium and large", example: .mediumAndLarge)
                exampleRow("Fit, medium and large", example: .fittedMediumAndLarge)
            }

            Section("Scrolling") {
                exampleRow("Short content - no scrolling", example: .shortScrollContent)
                exampleRow("Long content - scrolling required", example: .longScrollContent)
            }

            Section("Content") {
                exampleRow("Select a wallet", example: .selectWallet)
                exampleRow("Connect a hardware wallet", example: .connectHardwareWallet)
                exampleRow("Transaction details", example: .transactionDetails)
                exampleRow("Rename a wallet", example: .renameWallet)
                exampleRow("Wallet selection with large text", example: .largeType)
            }
        }
        .listStyle(.insetGrouped)
        .listRowInsets(EdgeInsets())
        .background(.clear)
        .sheet(item: $selectedExample) { example in
            switch example {
            case .shortLeadingTitle:
                AppBottomSheet(title: "Wallets") { walletList }
                    .fitPresentationDetentsToContent()
            case .shortCenteredTitle:
                AppBottomSheet(title: "Wallets", titleAlignment: .center) { walletList }
                    .fitPresentationDetentsToContent()
            case .longLeadingTitle:
                AppBottomSheet(title: "Wallets available for your account and shared access") { walletList }
                    .fitPresentationDetentsToContent()
            case .longCenteredTitle:
                AppBottomSheet(title: "Wallets available for your account and shared access", titleAlignment: .center) { walletList }
                    .fitPresentationDetentsToContent()
            case .withCloseButton:
                AppBottomSheet(title: "Wallets") { walletList }
                    .fitPresentationDetentsToContent()
            case .noCloseButton:
                AppBottomSheet(title: "Wallets", showsCloseButton: false) { walletList }
                    .fitPresentationDetentsToContent()
            case .contentFitted:
                AppBottomSheet(title: "Wallets") { walletList }
                    .fitPresentationDetentsToContent()
            case .mediumHeight:
                AppBottomSheet(title: "Wallets") { walletList }
                    .presentationDetents([.medium])
            case .largeHeight:
                AppBottomSheet(title: "Wallets") { walletList }
                    .presentationDetents([.large])
            case .mediumAndLarge:
                AppBottomSheet(title: "Wallets") { walletList }
                    .presentationDetents([.medium, .large])
            case .fittedMediumAndLarge:
                AppBottomSheet(title: "Wallets") { walletList }
                    .fitPresentationDetentsToContent(additionalDetents: [.medium, .large])
            case .shortScrollContent:
                AppBottomSheet(title: "Short content") { scrollTestContent(rowCount: 2) }
                    .fitPresentationDetentsToContent()
            case .longScrollContent:
                AppBottomSheet(title: "Long content") { scrollTestContent(rowCount: 40) }
                    .fitPresentationDetentsToContent()
            case .selectWallet:
                AppBottomSheet(title: "Select wallet") { walletSelectionContent }
                    .fitPresentationDetentsToContent()
            case .connectHardwareWallet:
                AppBottomSheet(title: "Connect Jade") { hardwareWalletContent }
                    .fitPresentationDetentsToContent()
            case .transactionDetails:
                AppBottomSheet(title: "Transaction details") { transactionDetailsContent }
                    .fitPresentationDetentsToContent()
            case .largeType:
                AppBottomSheet(title: "Select wallet") { walletSelectionContent }
                    .fitPresentationDetentsToContent(additionalDetents: [.medium, .large])
                    .environment(\.dynamicTypeSize, .accessibility2)
            case .renameWallet:
                AppBottomSheet(title: "Rename wallet") { renameWalletContent }
                    .fitPresentationDetentsToContent()
            }
        }
    }

    private func exampleRow(_ title: LocalizedStringResource, example: Example) -> some View {
        Button {
            switch example {
            case .connectHardwareWallet: isSearchingForDevice = false
            case .transactionDetails: showsTransactionDetails = false
            case .renameWallet:
                walletName = "Main wallet"
                showsNameError = false
            default: break
            }
            selectedExample = example
        } label: {
            HStack {
                Text(title)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
        }
        .foregroundStyle(.primary)
    }

    private func scrollTestContent(rowCount: Int) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(rowCount == 2
                 ? "All rows fit. Drag the content to check that it does not scroll or bounce."
                 : "Scroll to the last row. The header should stay in place.")
                .font(.body.m)
                .foregroundStyle(.text.subtle)

            ForEach(1...rowCount, id: \.self) { number in
                walletRow("Wallet \(number)", balance: "0.042 BTC")
                Divider()
            }

            Text("End of content")
                .font(.label.m)
                .foregroundStyle(.text.subtle)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }

    private var walletList: some View {
        VStack(spacing: 0) {
            walletRow("Main wallet", balance: "0.042 BTC")
            Divider()
            walletRow("Savings", balance: "0.125 BTC")
            Divider()
            walletRow("Watch-only", balance: "0.008 BTC")
        }
        .padding(.horizontal, 16)
    }

    private var walletSelectionContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Choose the wallet you want to use.")
                .font(.body.m)
                .foregroundStyle(.text.subtle)
            Button { selectedExample = nil } label: {
                walletRow("Main wallet", balance: "0.042 BTC")
            }
            Divider()
            Button { selectedExample = nil } label: {
                walletRow("Savings", balance: "0.125 BTC")
            }
            Divider()
            Button { selectedExample = nil } label: {
                walletRow("Travel", balance: "0.008 BTC")
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }

    private var hardwareWalletContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: "externaldrive")
                .font(.system(size: 48))
                .foregroundStyle(.icon.brand)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)

            Text("Turn on your Jade and keep it near your phone. Make sure Bluetooth is enabled.")
                .font(.body.m)

            if isSearchingForDevice {
                SwiftUI.ProgressView("Searching for Jade…")
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("Your Jade will appear here when it is available.")
                    .font(.label.m)
                    .foregroundStyle(.text.subtle)
                Button("Cancel search") { isSearchingForDevice = false }
            } else {
                Button("Search for Jade") { isSearchingForDevice = true }
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }

    private var renameWalletContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Give your wallet a name that is easy to recognize.")
                .font(.body.m)
                .foregroundStyle(.text.subtle)
            TextField("Wallet name", text: $walletName)
                .textFieldStyle(.roundedBorder)
                .submitLabel(.done)
                .onSubmit { saveWalletName() }
            if showsNameError {
                Text("Enter a wallet name.")
                    .font(.label.m)
                    .foregroundStyle(.red)
            }
            Button("Save name") { saveWalletName() }
                .buttonStyle(.borderedProminent)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }

    private func saveWalletName() {
        let name = walletName.trimmingCharacters(in: .whitespacesAndNewlines)
        showsNameError = name.isEmpty
        if !showsNameError {
            walletName = name
            selectedExample = nil
        }
    }

    private var transactionDetailsContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Sent 0.001 BTC")
                .font(.title.mSemiBold)
            Label("Confirmed", systemImage: "checkmark.circle")
                .foregroundStyle(.text.subtle)
            Divider()
            LabeledContent("Wallet", value: "Main wallet")
            LabeledContent("Network fee", value: "0.000002 BTC")
            DisclosureGroup("Transaction information", isExpanded: $showsTransactionDetails) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Recipient")
                        .font(.label.m)
                        .foregroundStyle(.text.subtle)
                    Text("bc1qxy2kgdygjrsqtzq2n0yrf2493p83kkfjhx0wlh")
                        .font(.body.monospaced())
                        .textSelection(.enabled)
                    Text("6 confirmations")
                        .font(.body.m)
                }
                .padding(.top, 12)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }

    private func walletRow(_ name: String, balance: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "creditcard")
                .foregroundStyle(.icon.brand)
                .frame(width: 24)

            Text(name)
                .font(.body.m)
                .foregroundStyle(.text.primary)

            Spacer()

            Text(balance)
                .font(.label.m)
                .foregroundStyle(.text.subtle)
        }
        .padding(.vertical, 14)
    }
}

#Preview {
    DesignSystemBottomSheetCatalogView()
}
