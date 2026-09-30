struct MockDemoService: DemoServiceProtocol {

    func loadWalletData() async throws -> WalletData {
        WalletData(
            walletName: "Mock Bitcoin Wallet",
            walletType: "Software",
            network: "Bitcoin Mainnet",
            accountsCount: 3,
            isConnected: true,
            isLoggedIn: true
        )
    }

    func loadAccounts() async throws -> [AccountData] {
        [
            AccountData(
                id: "bitcoin_mainnet:0",
                name: "SegWit Account 1",
                type: "bip84Segwit",
                pointer: 0,
                network: "mainnet",
                balance: 1500000
            ),
            AccountData(
                id: "bitcoin_mainnet:1",
                name: "Taproot",
                type: "bip86Taproot",
                pointer: 1,
                network: "mainnet",
                balance: 2500000
            ),
            AccountData(
                id: "bitcoin_mainnet:2",
                name: "Lightning",
                type: "lightning",
                pointer: 2,
                network: "mainnet",
                balance: 500000
            )
        ]
    }

    func archiveAccount(accountId: String) async throws {
        // No-op for previews.
    }
}
