public protocol DemoServiceProtocol: Sendable {
    func loadWalletData() async throws -> WalletData
    func loadAccounts() async throws -> [AccountData]
    func archiveAccount(accountId: String) async throws
}
