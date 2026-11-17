import Foundation
import lightning
import Combine
import greenaddress
import hw

public final class GlNetworkBackend: NetworkBackend {

    public let network: GdkNetwork
    public let account: Account
    public let session: LightningSessionManager

    // Expose the synthetic Lightning account only when the Greenlight session is
    // logged in, otherwise it leaks into WalletManager.accounts for wallets that
    // never enabled Lightning (e.g. QR watch-only wallets).
    @ThreadSafe public private(set) var block: Block?
    @ThreadSafe private var accountBackends = [String: AccountBackend]()
    public weak var newNotificationDelegate: NewNotificationDelegate?

    public var isConnected: Bool { session.connected }
    public var isLoggedIn: Bool { session.logged }
    public var gdkNetwork: GdkNetwork { network }
    public var networkId: NetworkId { network.networkId }
    public var accounts: [Account] { isLoggedIn ? [account] : [] }

    public init(
        network: GdkNetwork,
        newNotificationDelegate: NewNotificationDelegate?
    ) {
        self.network = network
        self.newNotificationDelegate = newNotificationDelegate
        self.session = LightningSessionManager(network: network)
        let partialAccount = Account(
            gdkName: "",
            pointer: 0,
            type: .lightning,
            networkInjected: network
        )
        self.account = partialAccount
        self.session.setNotificationDelegate(self)
    }

    deinit {
        self.newNotificationDelegate = nil
    }

    public func accountBackend(_ account: Account) -> AccountBackend {
        if let existing = $accountBackends.withLock({ $0[account.id] }) {
            return existing
        }
        let created = createAccountBackend(account: account)
        return $accountBackends.withLock { stored in
            if let existing = stored[account.id] {
                return existing
            }
            stored[account.id] = created
            return created
        }
    }

    public func createAccountBackend(account: Account) -> AccountBackend {
        return GlAccountBackend(
            networkBackend: self,
            account: account,
            session: session
        )
    }
    public func createAccount(params: CreateSubaccountParams) async throws -> Account {
        throw GaError.GenericError("Can't create a Lightning account")
    }

    public func isPolicyAsset(assetId: String?) -> Bool {
        return assetId == AssetInfo.lightningId
    }

    public func connect(params: ConnectionParams) async throws {
    }

    public func isAddressValid(address: String) async throws -> Bool {
        throw GaError.GenericError("Not implemented")
    }

    public func getAccounts(refresh: Bool) async throws -> [Account] {
        guard isLoggedIn else { return [] }
        return accounts
    }

    public func getAccount(account: Account) async throws -> Account {
        return account
    }

    public func disconnect() async throws {
        await session.disconnect()
        $accountBackends.withLock { $0.removeAll() }
    }

    public func broadcastTransaction(broadcastTransaction: BroadcastTransactionParams) async throws -> SendTransactionSuccess {
        throw GaError.GenericError("Not implemented")
    }

    private func loginUser(
        credentials: Credentials,
        isForceConnectAllowed: Bool,
        parentXpub: String
    ) async throws {

        let lightningCredentials = LightningRepository.shared.get(
            for: parentXpub
        )
        let glCredentials = GreenlightMnemonicAndCredentials(
            mnemonic: credentials.mnemonic!,
            credentials: lightningCredentials?.credentials
        )
        let workingDir = try LightningSessionManager
            .workingDir(xpub: parentXpub)
            .path()
        let newLightningCredentials = try await session.loginUser(params: glCredentials, workingDir: workingDir, isForceConnectAllowed: isForceConnectAllowed)
        if let newLightningCredentials {
            LightningRepository.shared
                .upsert(
                    for: parentXpub,
                    credentials: newLightningCredentials)
        }
    }

    public func login(
        credentials: Credentials,
        restore: Bool,
        parentXpub: String,
        gate: Bool = false
    )
    async throws -> LoginUserResult? {
        // Create and restore check capacity before the node is registered.
        let derivedNodeId = try gate ? derivedLightningNodeId(mnemonic: credentials.mnemonic) : nil
        try await loginUser(
            credentials: credentials,
            isForceConnectAllowed: !restore,
            parentXpub: parentXpub)
        if let derivedNodeId {
            try await ensureLightningNodeIdMatches(derivedNodeId, xpubHashId: parentXpub)
        }
        let identifier = try Gdk
            .getWalletIdentifier(
                gdkNetwork: NetworkId.electrumMainnet.network,
                credentials: credentials
            )
        return LoginUserResult(
            xpubHashId: identifier.xpubHashId,
            walletHashId: identifier.walletHashId
        )
    }

    private func derivedLightningNodeId(mnemonic: String?) throws -> String? {
        guard let mnemonic else {
            throw LightningGateError.availabilityUnknown
        }
        return try GateLightningActivation.invoke(mnemonic: mnemonic)
    }

    private func ensureLightningNodeIdMatches(_ derivedNodeId: String, xpubHashId: String) async throws {
        let connected = session.nodeState()?.id
        if connected?.caseInsensitiveCompare(derivedNodeId) != .orderedSame {
            // login already stored this node's certificate; drop it so the next enable does not reconnect to it
            LightningRepository.shared.remove(for: xpubHashId)
            try? await disconnect()
            throw GaError.GenericError("Lightning node id doesn't match the derived node id")
        }
    }
}

extension GlNetworkBackend: NewNotificationDelegate {
    public func didReceive(
        event: EventNotificationTypes,
        networkId: NetworkId
    ) {
        switch event {
        case .invoicePaid(let details):
            logger
                .info(
                    "GlNetworkBackend didReceive invoicePaid(\(details.paymentHash)) on \(networkId.network)"
                )
            Task { [weak self] in
                guard let self else { return }
                let accountBackend = self.accountBackend(self.account)
                async let balance = accountBackend.getBalance(confirmations: 0)
                async let transactions = accountBackend.getTransactions(
                    params: GetTransactionsParams(subaccount: 0)
                )
                _ = try? await balance
                _ = try? await transactions
                newNotificationDelegate?.didReceive(
                    event: .invoicePaid(details),
                    networkId: networkId
                )
            }
        default:
            break
        }
    }
}
