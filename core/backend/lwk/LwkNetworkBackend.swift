import Foundation
import LiquidWalletKit
import greenaddress

public final class LwkNetworkBackend: NetworkBackend {

    public static let AMP_SERVER_URL_TESTNET = "https://amp.enterprise.blockstream.com"
    public static let AMP_SERVER_KEYORIGIN_XPUB_TESTNET = "[b805d768/87h/1h/0h]tpubDCYEgnLyCH2okSittQNNB8JHLwPgmoEAoKcMrJDHP9dFVamsadPAFJQ77C1htgR8ksie3VksLXoryng9AUaPZSF8FwTwEv6CaHp8j2YCrds"
    public static let AMP_SERVER_URL_MAINNET = ""
    public static let AMP_SERVER_KEYORIGIN_XPUB_MAINNET = ""

    public let network: GdkNetwork
    public let lwkNetwork: LiquidWalletKit.Network
    private let dataDir: String
    private let amp2Server: Amp2?
    private let client: LwkNetworkClient
    /// Serializes login, disconnect, and blockchain scan.
    private let lifecycleTasks = SerialTasks<Void>()

    @ThreadSafe public private(set) var accounts: [Account] = []
    @ThreadSafe public private(set) var block: Block?
    @ThreadSafe public private(set) var isLoggedIn = false
    public var isConnected: Bool { isLoggedIn }

    @ThreadSafe private var accountBackends = [String: AccountBackend]()
    @ThreadSafe private var signer: Signer?

    public var logged: Bool { isLoggedIn }
    public var gdkNetwork: GdkNetwork { network }
    public var networkId: NetworkId { network.networkId }
    public var networkType: NetworkId { network.networkId }
    public weak var newNotificationDelegate: NewNotificationDelegate?

    private let lock = NSLock()
    private var syncTask: Task<Void, Never>?
    private lazy var subscriptionManager = WaterfallsSubscriptionManager(delegate: self)
    private lazy var syncLoop = LwkSyncLoop(subscriptionManager: subscriptionManager, delegate: self)

    init(
        dataDir: String,
        network: GdkNetwork,
        newNotificationDelegate: NewNotificationDelegate?
    ) {
        self.dataDir = dataDir
        self.network = network
        self.lwkNetwork = network.testnet ? LiquidWalletKit.Network.testnet() : LiquidWalletKit.Network.mainnet()
        self.client = LwkNetworkClient(isTestnet: network.testnet)
        self.accounts = []
        self.newNotificationDelegate = newNotificationDelegate
        self.amp2Server = try? LwkNetworkBackend.createAmp2Client(network)
    }

    func storage() throws -> KeychainStorage {
        guard let fingerprint = try signer?.fingerprint() else {
            throw GaError.GenericError("LWK signer not initialised; login first")
        }
        return KeychainStorage(account: fingerprint, service: "NetworkBackend")
    }

    func getAccounts() async throws -> [Account] {
        if var accounts: [Account] = try? storage().read()?.decode() {
            for a in accounts.enumerated() {
                accounts[a.offset].networkInjected = network
            }
            return accounts
        }
        return []
    }

    private func loginUser(
        credentials: Credentials
    ) async throws {
        guard let mnemonicString = credentials.mnemonic else {
            throw GaError.GenericError("missing mnemonic")
        }
        let localSigner = try Signer(
            mnemonic: Mnemonic(s: mnemonicString),
            network: lwkNetwork
        )
        signer = localSigner
        isLoggedIn = true
        updateAccounts(try await getAccounts())
        logger.info("LWK login complete for \(self.network.networkId.network, privacy: .public)")
        startSyncLoop()
    }

    public func login(
        credentials: Credentials)
    async throws -> LoginUserResult? {
        try await lifecycleTasks.run {
            try await self.loginLocked(credentials: credentials)
        }
    }

    private func loginLocked(credentials: Credentials) async throws -> LoginUserResult? {
        guard credentials.mnemonic != nil else {
            // disable for hardware wallet
            return nil
        }
        try await loginUser(
                credentials: credentials
            )
        let walletId = try Gdk
            .getWalletIdentifier(
                gdkNetwork: NetworkId.electrumMainnet.network,
                credentials: credentials
            )
        return LoginUserResult(
            xpubHashId: walletId.xpubHashId,
            walletHashId: walletId.walletHashId
        )
    }

    private func applyTip(_ incoming: Block) {
        lock.lock()
        let previous = block
        if let previous, incoming.height < previous.height {
            lock.unlock()
            return
        }
        block = incoming
        let heightIncreased = incoming.height > (previous?.height ?? 0)
        lock.unlock()

        lwkLogger.debug("Update block \(incoming.height, privacy: .public)")
        if heightIncreased {
            newNotificationDelegate?.didReceive(
                event: .newBlock(block: incoming),
                networkId: networkId
            )
        }
    }

    /// Announces that a scan found something for `pointer`. The wallet UI refreshes on
    /// `.newTransaction`, so a scan that stays quiet never reaches a screen.
    func notifyTransaction(pointer: UInt32) {
        newNotificationDelegate?.didReceive(
            event: .newTransaction(
                transaction: TransactionEvent(
                    txHash: nil,
                    type: nil,
                    subAccounts: [pointer],
                    satoshi: nil
                )
            ),
            networkId: networkId
        )
    }

    private func startSyncLoop() {
        guard syncTask == nil else { return }
        syncTask = syncLoop.start()
    }

    private func scanBlockchain() async throws {
        try await lifecycleTasks.add {
            try await self.scanBlockchainLocked()
        }
    }

    private func scanBlockchainLocked() async throws {
        guard isLoggedIn else { return }
        for backend in lwkAccountBackends() {
            do {
                try await subscriptionManager.scan(account: backend)
            } catch is CancellationError {
                return
            } catch {
                lwkLogger.warning("LWK scan for \(backend.id, privacy: .public) failed: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    private func syncSwallowing() async throws {
        do {
            try await sync()
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            print("LWK sync on login failed: \(error.localizedDescription)")
        }
    }

    public func accountBackend(_ account: Account) throws -> AccountBackend {
        return try $accountBackends.withLock { stored in
            if let existing = stored[account.id] {
                return existing
            }
            let created = try self.createAccountBackend(account: account)
            stored[account.id] = created
            return created
        }
    }

    static func createAmp2Client(_ network: GdkNetwork) throws -> Amp2 {
        return try Amp2(
            serverKey: network.testnet ? LwkNetworkBackend.AMP_SERVER_KEYORIGIN_XPUB_TESTNET : LwkNetworkBackend.AMP_SERVER_KEYORIGIN_XPUB_MAINNET,
            url: network.testnet ? LwkNetworkBackend.AMP_SERVER_URL_TESTNET : LwkNetworkBackend.AMP_SERVER_URL_MAINNET
        )
    }

    func lwkPointer(type: AccountType) throws -> UInt32 {
        switch type {
        case .bip84Segwit:
            return 0
        case .bip49SegwitWrapped:
            return 1
        case .amp2Account:
            return 2
        default:
            throw GaError.GenericError("Unsupported LWK account type: \(type)")
        }
    }

    func amp2Descriptor() throws -> Amp2Descriptor {
        guard let signer else {
            throw GaError.GenericError("Invalid wallet or signer")
        }
        guard let amp2Server else {
            throw GaError.GenericError("Invalid amp2 server")
        }
        let userXpub = try signer.keyoriginXpub(bip: .newBip87())
        let descriptorBlindingKey = try signer.slip77MasterBlindingKey()
        return try amp2Server
            .descriptorFromStr(
                keyoriginXpub: userXpub,
                descriptorBlindingKey: descriptorBlindingKey
            )
    }

    public func createAccount(params: CreateSubaccountParams) async throws -> Account {
        guard params.type == .amp2Account else {
            throw GaError.GenericError("Unsupported LWK account type: \(params.type)")
        }
        guard let amp2Server else {
            throw GaError.GenericError("Invalid amp2 server")
        }
        let amp2Descriptor = try amp2Descriptor()
        let wId = try amp2Server.registerWallet(desc: amp2Descriptor)
        logger.info("Registered AMP2 wallet \(wId)")
        let account = Account(
            gdkName: params.name,
            pointer: try lwkPointer(type: params.type),
            receivingId: wId,
            type: params.type,
            coreDescriptors: [amp2Descriptor.descriptor().description],
            networkInjected: network)
        try updateAccount(account)
        _ = try accountBackend(account)
        return account
    }

    public func createAccountBackend(account: Account) throws -> AccountBackend {
        guard let signer, account.type == .amp2Account, let descriptor = account.coreDescriptors?.first else {
            throw GaError.GenericError("Invalid wallet or signer")
        }
        let datadir = "\(dataDir)/lwk/\(network.network)/0"
        let wolletBuilder = WolletBuilder(
            network: lwkNetwork,
            descriptor: try WolletDescriptor(descriptor: descriptor))
        try wolletBuilder.withLegacyFsStore(datadir: datadir)
        let wollet = try wolletBuilder.build()
        return LwkAccountBackend(
            networkBackend: self,
            networkClient: client,
            wollet: wollet,
            signer: signer,
            account: account,
            amp2: amp2Server
        )
    }

    public func broadcastTransaction(broadcastTransaction: BroadcastTransactionParams) async throws -> SendTransactionSuccess {
        guard let txString = broadcastTransaction.transaction else {
            throw GaError.GenericError("Transaction is required")
        }
        let tx = try LiquidWalletKit.Transaction(hex: txString)
        let res = try await client
            .broadcast(
                tx: tx
            )
        Task { [weak self] in
            do {
                try await Task.sleep(nanoseconds: 1_000_000_000)
                guard let self, !Task.isCancelled else { return }
                try await self.scanBlockchain()
                self.notifyTransaction(pointer: 0)
            } catch is CancellationError {
                return
            } catch {
                lwkLogger.warning("LWK post-broadcast scan failed: \(error.localizedDescription, privacy: .public)")
            }
        }
        return SendTransactionSuccess(
            txHash: res.description.description,
            transaction: txString
        )
    }

    public func disconnect() async {
        try? await lifecycleTasks.add {
            await self.disconnectLocked()
        }
    }

    private func disconnectLocked() async {
        isLoggedIn = false

        // Closing comes before cancelling: a subscription loop parked in LWK's blocking read is
        // released by closing its stream, not by cancelling its task.
        await subscriptionManager.close()
        syncTask?.cancel()
        await syncTask?.value
        syncTask = nil
        client.close()
        // A closed manager cannot be restarted on a subsequent login.
        subscriptionManager = WaterfallsSubscriptionManager(delegate: self)
        syncLoop = LwkSyncLoop(subscriptionManager: subscriptionManager, delegate: self)
        signer = nil
        block = nil
        updateAccounts([])
        $accountBackends.withLock { $0.removeAll() }
    }

    public func isPolicyAsset(assetId: String?) -> Bool {
        if network.liquid {
            return network.policyAsset == assetId
        } else {
            return assetId == nil || assetId == AssetInfo.btcId
        }
    }

    public func connect(params: ConnectionParams) async throws {
        // noop
    }

    public func isAddressValid(address: String) async throws -> Bool {
        throw GaError.GenericError("Not implemented")
    }

    private func lwkAccountBackends() -> [LwkAccountBackend] {
        cachedAccounts().compactMap { account in
            try? accountBackend(account) as? LwkAccountBackend
        }
    }

    public func getAccounts(refresh: Bool) async throws -> [Account] {
        guard isLoggedIn else { return [] }
        return cachedAccounts()
    }

    public func getAccount(account: Account) async throws -> Account {
        guard let found = $accounts.withLock({ stored in
            stored.first(where: { $0.id == account.id })
        }) else {
            throw GaError.GenericError("Account not found")
        }
        return found
    }

    private func cachedAccounts() -> [Account] {
        $accounts.withLock { $0 }
    }

    private func updateAccounts(_ newAccounts: [Account]) {
        $accounts.withLock { $0 = newAccounts }
    }

    public func updateAccount(_ account: Account, name: String? = nil, hidden: Bool? = nil) throws {
        try $accounts.withLock { stored in
            var updated = stored.first(where: { $0.id == account.id }) ?? account
            if let name {
                updated.gdkName = name
            }
            if let hidden {
                updated.hidden = hidden
            }
            if let index = stored.firstIndex(where: { $0.id == updated.id }) {
                stored[index] = updated
            } else {
                stored.append(updated)
            }
            try self.storage().write(try stored.encoded())
        }
    }
}

extension LwkNetworkBackend: WaterfallsSubscriptionManagerDelegate, LwkSyncLoopDelegate {
    func accountsForSync() -> [WaterfallsAccount] {
        lwkAccountBackends()
    }

    func fetchTip() async throws -> Block {
        let header = try await client.tip()
        return Block(hash: header.blockHash(), height: header.height(), timestamp: Int64(header.time()))
    }

    func didUpdateTip(_ tip: Block) async {
        applyTip(tip)
    }
}
