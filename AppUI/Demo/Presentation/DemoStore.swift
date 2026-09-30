import Foundation
import Combine

@MainActor
public final class DemoStore: ObservableObject {

    @Published public private(set) var baseWalletData: WalletData?
    @Published public private(set) var accounts: [AccountData] = []
    @Published public private(set) var isLoading = false
    @Published public private(set) var errorMessage: String?

    private let demoService: any DemoServiceProtocol

    public init(demoService: any DemoServiceProtocol) {
        self.demoService = demoService
    }

    public var demoData: WalletData? {
        guard let baseWalletData else {
            return nil
        }

        return WalletData(
            walletName: baseWalletData.walletName,
            walletType: baseWalletData.walletType,
            network: baseWalletData.network,
            accountsCount: accounts.count,
            isConnected: baseWalletData.isConnected,
            isLoggedIn: baseWalletData.isLoggedIn
        )
    }

    public func loadIfNeeded() async {
        guard baseWalletData == nil, accounts.isEmpty, !isLoading else {
            return
        }

        await load()
    }

    public func load() async {
        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            async let walletTask = demoService.loadWalletData()
            async let accountsTask = demoService.loadAccounts()
            let (walletData, loadedAccounts) = try await (walletTask, accountsTask)
            baseWalletData = walletData
            accounts = loadedAccounts
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func reloadAccounts() async {
        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            accounts = try await demoService.loadAccounts()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func archiveAccount(accountId: String) async {
        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            try await demoService.archiveAccount(accountId: accountId)
            accounts = try await demoService.loadAccounts()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func clearError() {
        errorMessage = nil
    }
}

