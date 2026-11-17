import Foundation
import UIKit
import greenaddress
import hw
import lightning
import LiquidWalletKit

public class WalletManager {

    // Return current WalletManager used for the active user session
    public static var current: WalletManager? {
        if let wallet = WalletsStorage.shared.current {
            return WalletsRepository.shared.get(for: wallet.id)
        }
        return nil
    }

    // Swap Monitor
    @ThreadSafe public var swapMonitor: SwapMonitor?

    // Registry asset manager
    public var registry: AssetsManager

    // Converter service
    public var converter: ConverterManager?

    // Lwk boltz session
    @ThreadSafe public var lwkBoltzBackend: LwkBoltzBackend?
    @ThreadSafe public var deferredLwkLoginTask: Task<Void, Error>?

    // Event Delegate NewNotificationDelegate
    public weak var newNotificationDelegate: NewNotificationDelegate?

    // Hashmap of available networks with open session
    @ThreadSafe public private(set) var networkBackends = [NetworkId: NetworkBackend]()

    // Prominent network used for login with stored credentials and settings
    public private(set) var prominentNetworkId: NetworkId
    public var defaultNetwork: GdkNetwork { prominentNetwork }
    public var prominentNetwork: GdkNetwork {
        prominentNetworkId.gdkNetwork
    }
    public var prominentNetworkBackend: GdkNetworkBackend? {
        try? gdkNetworkBackend(prominentNetworkId)
    }
    public var prominentSession: SessionManager? {
        try? gdkNetworkBackend(prominentNetworkId).session
    }

    public var mainnet: Bool { prominentNetwork.mainnet}
    public var testnet: Bool { !prominentNetwork.mainnet}
    public var connected: Bool { prominentNetworkBackend?.isConnected ?? false }
    public var logged: Bool { prominentNetworkBackend?.isLoggedIn ?? false }

    /// True when the requested network has a full session through this device.
    /// Wallet-wide callers default to the prominent network.
    public func logged(on device: HWProtocol?, network: NetworkId? = nil) -> Bool {
        guard let backend = gdkNetworkBackendOrNil(network ?? prominentNetworkId),
              backend.isConnected, backend.isLoggedIn, !backend.isWatchOnly,
              let sessionProtocol = backend.hwProtocol as AnyObject?,
              let deviceProtocol = device as AnyObject? else {
            return false
        }
        return sessionProtocol === deviceProtocol
    }
    public var settings: Settings? { prominentNetworkBackend?.settings }
    public var isWatchonly: Bool { prominentNetworkBackend?.isWatchOnly ?? false}

    // Cached list of subaccounts and balances
    public var allAccounts: [Account] {
        networkBackends.values.flatMap(\.accounts)
    }
    public var accounts: [Account] { allAccounts.filter { !$0.hidden } }

    // Variables
    @ThreadSafe public var networkErrors = [NetworkId: Error]()
    @ThreadSafe public var isEphemeral: Bool = false
    public var isHW: Bool { prominentNetworkBackend?.isLoggedIn == true && prominentNetworkBackend?.hwDevice != nil }
    public var isJade: Bool { isHW && prominentNetworkBackend?.hwDevice?.isJade == true }
    public var isLedger: Bool { isHW && prominentNetworkBackend?.hwDevice?.isLedger == true }
    @ThreadSafe public var updatedRegistryAt: Double?
    let lifecycleTasks = SerialTasks<Void>()

    // Resolvers
    @ThreadSafe public var popupResolver: PopupResolverDelegate? {
        didSet {
            for network in networkBackends.keys {
                gdkNetworkBackendOrNil(network)?.popupResolver = popupResolver
            }
        }
    }
    @ThreadSafe public var hwInterfaceResolver: HwInterfaceResolver? {
        didSet {
            for network in networkBackends.keys {
                gdkNetworkBackendOrNil(network)?.hwInterfaceResolver = hwInterfaceResolver
            }
        }
    }

    // Constructor
    public init(
        networkId: NetworkId
    ) {
        self.prominentNetworkId = networkId
        self.registry = AssetsManager(
            testnet: networkId.testnet,
            lightning: true
        )
        self.converter = ConverterManager(
            provider: self,
            testnet: networkId.testnet
        )
        initNetworkBackends()

        lwkBoltzBackend = LwkBoltzBackend(
            network: networkId.testnet ? Network.testnet() : Network.mainnet()
        )
    }

    public var hasLightning: Bool { glNetworkBackendOrNil()?.isLoggedIn ?? false }

    public func derivedLightningNodeId(wallet: Wallet, mnemonic: String) throws -> String? {
        // An already connected node is an existing account, which the capacity gate leaves alone
        if hasLightning || testnet {
            return nil
        }
        return try GateLightningActivation.invoke(
            walletId: wallet.id,
            isEphemeral: wallet.isEphemeral,
            mnemonic: mnemonic
        )
    }

    public func ensureLightningNodeIdMatches(_ derivedNodeId: String?, xpubHashId: String) async throws {
        guard let derivedNodeId else { return }
        let connected = lightningSession?.nodeState()?.id
        if connected?.caseInsensitiveCompare(derivedNodeId) != .orderedSame {
            // login already stored this node's certificate; drop it so the next enable does not reconnect to it
            LightningRepository.shared.remove(for: xpubHashId)
            try? await glNetworkBackendOrNil()?.disconnect()
            throw GaError.GenericError("Lightning node id doesn't match the derived node id")
        }
    }
    public var hasLwkAmp: Bool {
        lwkNetworkBackendOrNil(testnet ? .lwkTestnet : .lwkMainnet)?.isLoggedIn ?? false
    }
    public var hasLwkSwap: Bool { lwkBoltzBackend?.logged == true }
    public var hasAmpAccount: Bool {
        accounts
            .first(
                where: { $0.type == .ampAccount || $0.type == .amp2Account
                }) != nil
    }

    public func createAccount(
        network: GdkNetwork,
        params: CreateSubaccountParams,
    ) async throws -> Account {
        let backend = try gdkNetworkBackend(network.networkId)
        let res = try await backend.createAccount(params: params)
        // Update account list
        _ = try await updateAccounts()
        return res
    }

    public func updateAccount(
        account: Account,
        isHidden: Bool? = nil,
        newAccountName: String? = nil
    ) async throws -> Account {
        // Disabled account editing for lightning accounts
        if account.isLightning {
            throw GaError.GenericError("Disabled account editing for lightning accounts")
        }
        // Update gdk account
        if let gdkAccountBackend = gdkAccountBackendOrNil(account) {
            try await gdkAccountBackend.updateAccount(
                name: newAccountName,
                hidden: isHidden)
        }
        // Update lwk account, stored locally
        if let lwkBackend = lwkNetworkBackendOrNil(account.networkId) {
            try lwkBackend.updateAccount(
                account,
                name: newAccountName,
                hidden: isHidden)
        }
        // Refresh accounts
        _ = try await updateAccounts()
        // Fetch updated account
        return try await getAccount(account: account)
    }

    public func getAccounts(refresh: Bool = false) async throws -> [Account] {
        let backends = Array(loggedInNetworkBackends.values)
        return try await withThrowingTaskGroup(of: [Account].self) { group in
            for backend in backends {
                group.addTask {
                    try await backend.getAccounts(refresh: refresh)
                }
            }
            var accounts = [Account]()
            for try await backendAccounts in group {
                accounts += backendAccounts
            }
            return accounts.sorted()
        }
    }

    public func getAccounts(network: GdkNetwork, refresh: Bool = false) async throws -> [Account] {
        try await networkBackend(network.networkId)
            .getAccounts(refresh: refresh)
    }

    public func getAccount(account: Account) async throws -> Account {
        return try await networkBackend(account.networkId)
            .getAccount(account: account)
    }

    func updateAccounts(refresh: Bool = false) async throws -> [Account] {
        return try await getAccounts(refresh: refresh)
    }

    public func disconnect() async {
        try? await lifecycleTasks.add {
            await self.disconnectLocked()
        }
    }

    private func disconnectLocked() async {
        let boltzTask = $deferredLwkLoginTask.withLock { task -> Task<Void, Error>? in
            let current = task
            task = nil
            current?.cancel()
            return current
        }
        _ = await boltzTask?.result
        let boltz = lwkBoltzBackend
        lwkBoltzBackend = nil
        boltz?.disconnect()
        let backends = $networkBackends.withLock { stored -> [NetworkBackend] in
            let values = Array(stored.values)
            stored.removeAll()
            return values
        }
        await withTaskGroup(of: Void.self) { group in
            for backend in backends {
                group.addTask {
                    try? await backend.disconnect()
                }
            }
        }
    }

    public func setNetworkBackend(_ backend: NetworkBackend, for networkId: NetworkId) async {
        try? await lifecycleTasks.add {
            self.setNetworkBackendLocked(backend, for: networkId)
        }
    }

    private func setNetworkBackendLocked(_ backend: NetworkBackend, for networkId: NetworkId) {
        $networkBackends.withLock { $0[networkId] = backend }
    }

    private func initNetworkBackends(initNetworks: [NetworkId]? = nil) {
        let targets = initNetworks ?? networks()
        $networkBackends.withLock { stored in
            for target in targets where stored[target] == nil {
                switch target {
                case .lwkMainnet, .lwkTestnet:
                    let datadir = Gdk.shared.config.datadir ?? URL.applicationSupportDirectory.path()
                    stored[target] = LwkNetworkBackend(
                        dataDir: datadir,
                        network: target.gdkNetwork,
                        newNotificationDelegate: self
                    )
                case .lightningMainnet:
                    stored[target] = GlNetworkBackend(
                        network: target.gdkNetwork,
                        newNotificationDelegate: self
                    )
                default:
                    stored[target] = GdkNetworkBackend(
                        network: target.gdkNetwork,
                        popupResolver: popupResolver,
                        hwResolver: HWResolver(),
                        hwInterfaceResolver: hwInterfaceResolver,
                        newNotificationDelegate: self
                    )
                }
            }
        }
    }

    // Get Session Manager

    public func getGdkSession(for network: NetworkId) -> SessionManager? {
        gdkNetworkBackendOrNil(network)?.session
    }
    public func getGdkSession(for account: Account) -> SessionManager? {
        gdkAccountBackendOrNil(account)?.session
    }

    public func getGlSession() -> LightningSessionManager? {
        glNetworkBackendOrNil()?.session
    }

    public var lightningSession: LightningSessionManager? {
        glNetworkBackendOrNil()?.session
    }

    public func awaitLwkSession() async -> LwkBoltzBackend? {
        if let task = deferredLwkLoginTask {
            _ = try? await task.value
        }
        return lwkBoltzBackend
    }

    public var hasMultisig: Bool {
        loggedInGdkNetworkBackends.keys.filter { $0.multisig }.count > 0
    }
    public var hasLiquidMultisig: Bool {
        loggedInGdkNetworkBackends.keys
            .filter { $0.multisig && $0.liquid }.count > 0
    }
    public var hasBTCMultisig: Bool {
        loggedInGdkNetworkBackends.keys
            .filter { $0.multisig && $0.bitcoin }.count > 0
    }

    public func settings(for network: NetworkId? = nil) -> Settings? {
        let targetNet = network ?? prominentNetworkId
        return gdkNetworkBackendOrNil(targetNet)?.settings
    }

    public func twoFactorConfig(for network: NetworkId? = nil) -> TwoFactorConfig? {
        let targetNet = network ?? prominentNetworkId
        return gdkNetworkBackendOrNil(targetNet)?.twoFactorConfig
    }

    public func twoFactorReset(for network: NetworkId? = nil) -> TwoFactorReset? {
        let targetNet = network ?? prominentNetworkId
        return gdkNetworkBackendOrNil(targetNet)?.twoFactorConfig?.twofactorReset
    }

    func syncSettings(restore: Bool) async throws {
        // use prominent network backend by default
        var backend = prominentNetworkBackend
        // on restore use multisig backend if available to import settings
        if restore {
            let networkBackend = loggedInGdkNetworkBackends
                .filter { $0.key.multisig }.values.first
            if let networkBackend = networkBackend {
                backend = networkBackend
            }
        }
        // align settings across network backends
        try await backend?.loadSettings()
        guard let settings = backend?.settings else {
            return
        }
        await withTaskGroup(of: Void.self) { group in
            for b in loggedInGdkNetworkBackends where b.key != backend?.networkId && settings != b.value.settings {
                group.addTask {
                    _ = try? await b.value.session.changeSettings(settings)
                    try? await b.value.loadSettings()
                }
            }
        }
    }

    public func getSystemMessages() async throws -> [SystemMessage] {
        var systemMessages = [SystemMessage]()
        for backend in loggedInGdkNetworkBackends.values {
            let text = try? await backend.session.loadSystemMessage()
            systemMessages += [SystemMessage(
                text: text ?? "",
                network: backend.network.network
            )]
        }
        return systemMessages
    }

    public func subaccountUpdate(account: Account) async throws -> Account? {
        return try await updateAccount(
            account: account,
            isHidden: account.hidden
        )
    }

    public func balances(subaccounts: [Account]) async throws -> [String: [String: Int64]] {
        var balances: [String: [String: Int64]] = [:]
        for account in subaccounts {
            let amounts = try await accountBackend(account).getBalance(confirmations: 0)
            balances[account.id] = amounts
        }
        return balances
    }

    public func bitcoinBlockHeight() -> UInt32? {
        return activeBitcoinBackends.first?.block?.height
    }

    public func liquidBlockHeight() -> UInt32? {
        return activeLiquidBackends.first?.block?.height
    }

    public func pause() async {
        logger.info("WM pause networkDisconnect")
        await withTaskGroup(of: Void.self) { group in
            for backend in connectedGdkNetworkBackends.values {
                group.addTask {
                    try? await backend.disconnectHint()
                }
            }
        }
    }
    public func resume() async {
        logger.info("WM resume networkConnect")
        await withTaskGroup(of: Void.self) { group in
            for backend in connectedGdkNetworkBackends.values {
                group.addTask {
                    try? await backend.connectHint()
                }
            }
        }
    }

    public func isPaused() -> Bool {
        networkBackends
            .filter { $0.value.isConnected && !$0.value.isLoggedIn }
            .count > 0
    }

    public func selectableAssets() -> [String]? {
        let hasSubaccountAmp = !accounts.filter(
            { $0.type == .ampAccount || $0.type == .amp2Account
            }).isEmpty
        let hasLightning = !accounts.filter({ $0.networkId.lightning }).isEmpty
        let hasLiquid = !accounts.filter({ $0.networkId.liquid }).isEmpty
        let hasBitcoin = !accounts.filter({ $0.networkId.bitcoin }).isEmpty
        let assetIds = WalletManager.current?.registry.all
            .filter { !(!hasSubaccountAmp && $0.amp == true) }
            .filter { hasLightning || $0.assetId != AssetInfo.lightningId }
            .filter { hasBitcoin || ![AssetInfo.btcId, AssetInfo.testId].contains($0.assetId) }
            .filter { hasLiquid || [AssetInfo.btcId, AssetInfo.testId, AssetInfo.lightningId].contains($0.assetId) }
            .map { $0.assetId }
        return assetIds
    }
    public func networks() -> [NetworkId] {
        if prominentNetwork.mainnet {
            return [
                .electrumMainnet,
                .greenMainnet,
                .electrumLiquid,
                .greenLiquid,
                // AMP2 mainnet server config is not available yet; keep LWK testnet-only.
                .lightningMainnet
            ]
        } else {
            return [
                .electrumTestnet,
                .greenTestnet,
                .electrumTestnetLiquid,
                .greenTestnetLiquid,
                .lwkTestnet
            ]
        }
    }

    public func createConnectionParams(network: GdkNetwork) -> ConnectionParams {
        let applicationSettings = GdkSettings.read()
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? CVarArg ?? ""
        let electrumUrl: String? = {
            if let srv = applicationSettings?.btcElectrumSrv, network.mainnet && !network.liquid && !srv.isEmpty {
                return srv
            } else if let srv = applicationSettings?.testnetElectrumSrv, !network.mainnet && !network.liquid && !srv.isEmpty {
                return srv
            } else if let srv = applicationSettings?.liquidElectrumSrv, network.mainnet && network.liquid && !srv.isEmpty {
                return srv
            } else if let srv = applicationSettings?.liquidTestnetElectrumSrv, !network.mainnet && network.liquid && !srv.isEmpty {
                return srv
            } else {
                return nil
            }
        }()
        let isDefaultEletrumEndpoint = [
            GdkSettings.btcElectrumSrvDefaultEndPoint,
            GdkSettings.liquidElectrumSrvDefaultEndPoint,
            GdkSettings.testnetElectrumSrvDefaultEndPoint,
            GdkSettings.liquidTestnetElectrumSrvDefaultEndPoint,
            "", nil].contains(electrumUrl)
        let electrumTls = isDefaultEletrumEndpoint ? nil : applicationSettings?.electrumTls
        let proxyURI = String(format: "socks5://%@:%@/", applicationSettings?.socks5Hostname ?? "", applicationSettings?.socks5Port ?? "")
        let gapLimit: Int? = network.singlesig ? applicationSettings?.gapLimit : nil
        return ConnectionParams(
            name: network.network,
            useTor: applicationSettings?.tor,
            proxy: proxyURI,
            userAgent: String(format: "green_ios_%@", version),
            electrumUrl: applicationSettings?.personalNodeEnabled ?? false ? electrumUrl : nil,
            electrumOnionUrl: applicationSettings?.personalNodeEnabled ?? false ? electrumUrl : nil,
            electrumTls: applicationSettings?.personalNodeEnabled ?? false ? electrumTls : nil,
            gapLimit: gapLimit
        )
    }

    public func getExpiredSubaccounts() async throws -> [Account] {
        var expiredSubaccounts = [Account]()
        for subaccount in accounts.filter({$0.type == .twoOfTwo}) {
            let networkBackend = try gdkNetworkBackend(subaccount.networkId)
            let accountBackend = try gdkAccountBackend(subaccount)
            let res = try await accountBackend.getUnspentOutputs(
                isBump: false,
                isExpired: true,
                expiredAt: UInt64(networkBackend.block?.height ?? 0)
            )
            for assetUtxos in res where assetUtxos.value.count > 0 {
                if !expiredSubaccounts.contains(subaccount) {
                    expiredSubaccounts += [subaccount]
                }
            }
        }
        return expiredSubaccounts
    }

}


extension WalletManager: NewNotificationDelegate {
    public func didReceive(
        event: EventNotificationTypes,
        networkId: NetworkId
    ) {
        logger.info("WalletManager didReceive on \(networkId.rawValue)")
        newNotificationDelegate?.didReceive(event: event, networkId: networkId)
    }
}
