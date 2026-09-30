public struct WalletData: Equatable, Sendable {
    public let walletName: String
    public let walletType: String
    public let network: String
    public let accountsCount: Int
    public let isConnected: Bool
    public let isLoggedIn: Bool

    public init(
        walletName: String,
        walletType: String,
        network: String,
        accountsCount: Int,
        isConnected: Bool,
        isLoggedIn: Bool
    ) {
        self.walletName = walletName
        self.walletType = walletType
        self.network = network
        self.accountsCount = accountsCount
        self.isConnected = isConnected
        self.isLoggedIn = isLoggedIn
    }
}
public struct AccountData: Sendable, Identifiable {
    public let id: String
    public let name: String
    public let type: String
    public let pointer: UInt32
    public let network: String
    public let balance: UInt64

    public init(id: String, name: String, type: String, pointer: UInt32, network: String, balance: UInt64) {
        self.id = id
        self.name = name
        self.type = type
        self.pointer = pointer
        self.network = network
        self.balance = balance
    }
}
