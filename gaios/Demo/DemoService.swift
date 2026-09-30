import Foundation
import core
import AppUI

// MARK: - Demo service conforming to demo protocol

final class DemoService: DemoServiceProtocol {

    func loadWalletData() async throws -> WalletData {
        guard let wm = WalletManager.current,
              let wallet = WalletsStorage.shared.current else {
            throw NSError(domain: "DemoService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No wallet available"])
        }

        // Refresh accounts from backend to demo loading state
        _ = try await wm.getAccounts(refresh: true)

        return await MainActor.run {
            // Determine wallet type
            let walletType: String
            if wallet.isHW {
                walletType = wallet.isJade ? "Hardware (Jade)" : "Hardware (Ledger)"
            } else if wallet.isWatchonly {
                walletType = "Watch-Only"
            } else {
                walletType = "Software"
            }

            // Get network name
            let networkName = wm.prominentNetwork.name

            return WalletData(
                walletName: wallet.name,
                walletType: walletType,
                network: networkName,
                accountsCount: wm.accounts.count,
                isConnected: wm.connected,
                isLoggedIn: wm.logged
            )
        }
    }

    func loadAccounts() async throws -> [AccountData] {

        guard let wm = WalletManager.current else {
            throw NSError(domain: "DemoService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No wallet manager available"])
        }

        let accounts = try await wm.getAccounts(refresh: false).filter { !$0.hidden }

        return await MainActor.run {
            return accounts.map { account in
                // Get balance from assets
                let balance: UInt64
                do {
                    let assets = try account.assets(wm)
                    let totalBalance = assets.values.reduce(Int64(0), +)
                    balance = UInt64(max(0, totalBalance))
                } catch {
                    balance = 0
                }

                return AccountData(
                    id: account.id,
                    name: account.name,
                    type: account.type.string,
                    pointer: account.pointer,
                    network: account.network.name,
                    balance: balance
                )
            }
        }
    }

    func archiveAccount(accountId: String) async throws {
        // Account ID format: "network:pointer"; use it to resolve the exact account.
        guard let wm = await MainActor.run(body: { WalletManager.current }) else {
            throw NSError(
                domain: "DemoService",
                code: -1,
                userInfo: [NSLocalizedDescriptionKey: "No wallet manager available"]
            )
        }

        guard let account = await MainActor.run(body: { wm.accounts.first(where: { $0.id == accountId }) }) else {
            throw NSError(
                domain: "DemoService",
                code: -2,
                userInfo: [NSLocalizedDescriptionKey: "Account with id \(accountId) not found"]
            )
        }

        // Add fake delay to simulate network operation
        try await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
        _ = try await wm.updateAccount(account: account, isHidden: true)
    }
}
