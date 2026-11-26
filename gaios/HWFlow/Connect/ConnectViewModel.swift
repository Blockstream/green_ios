import Foundation
import LocalAuthentication
import CoreBluetooth
import Combine
import core
import greenaddress
import hw
import AsyncBluetooth

protocol ConnectViewModelDelegate: AnyObject {
    func onScan(peripherals: [ScanListItem])
    func onError(message: String)
    func onUpdateState(_ state: CBManagerState, isScanning: Bool)
}

class ConnectViewModel {

    var wallet: Wallet
    var targetNetwork: NetworkId?
    var firstConnection: Bool = false
    var storeConnection: Bool = true
    var autologin: Bool = true
    var isScanning: Bool = false
    var state: ConnectionState = .none
    var isJade: Bool { wallet.isJade }
    var updateState: ((ConnectionState)->())?
    var peripherals: [ScanListItem] = []
    var bleHwManager: BleHwManager { BleHwManager.shared }
    var delegate: ConnectViewModelDelegate?
    private var cancellables = Set<AnyCancellable>()
    var peripheralID: UUID? {
        didSet {
            bleHwManager.peripheralID = peripheralID
        }
    }
    var type: DeviceType = .Jade {
        didSet {
            bleHwManager.type = type
        }
    }

    internal init(
        wallet: Wallet,
        firstConnection: Bool,
        storeConnection: Bool,
        state: ConnectionState = .none,
        updateState: ((ConnectionState) -> ())? = nil,
        peripherals: [ScanListItem] = [],
        delegate: (any ConnectViewModelDelegate)? = nil,
        peripheralID: UUID? = nil,
        type: DeviceType = .Jade,
        autologin: Bool = true,
        targetNetwork: NetworkId? = nil) {
            self.targetNetwork = targetNetwork
            self.wallet = wallet
            self.state = state
            self.firstConnection = firstConnection
            self.storeConnection = storeConnection
            self.updateState = updateState
            self.peripherals = peripherals
            self.delegate = delegate
            self.peripheralID = peripheralID
            self.type = type
            self.autologin = autologin
        }

    deinit {
        cancellables.forEach { $0.cancel() }
        cancellables.removeAll()
    }

    func startScan(deviceType: DeviceType) async throws {
        observeBluetoothState()
        if isScanning {
            return
        }
        isScanning = true
        defer { isScanning = false }
        try await bleHwManager.centralManager.waitUntilReady()
        let uuid = deviceType == .Jade ? BleJadeConnection.SERVICE_UUID : BleLedger.SERVICE_UUID
        let service = CBUUID(string: uuid.uuidString)
        let connectedPeripherals = bleHwManager.centralManager.retrieveConnectedPeripherals(withServices: [service])
        connectedPeripherals.forEach { addPeripheral($0, for: deviceType) }
        let scanDataStream = try await bleHwManager.centralManager.scanForPeripherals(withServices: [service])
        for await scanData in scanDataStream {
            self.addPeripheral(scanData.peripheral, for: deviceType)
        }
    }

    func addPeripheral(_ peripheral: Peripheral, for deviceType: DeviceType) {
        let identifier = peripheral.identifier
        let name = peripheral.name ?? ""
        let peripheral = ScanListItem(identifier: identifier, name: name, type: deviceType)
        if peripheral.type == deviceType {
            if peripherals.contains(where: { $0.identifier == identifier || $0.name == name }) {
                peripherals.removeAll(where: { $0.identifier == identifier || $0.name == name })
            }
            peripherals.append(peripheral)
            delegate?.onScan(peripherals: peripherals)
        }
    }

    func isConnected() -> Bool {
        bleHwManager.isConnected()
    }

    func stopScan() async {
        if await bleHwManager.centralManager.isScanning {
            await bleHwManager.centralManager.stopScan()
        }
        peripherals.removeAll()
        isScanning = false
    }

    private func observeBluetoothState() {
        guard cancellables.isEmpty else { return }
        bleHwManager.centralManager.eventPublisher
            .sink { [weak self] event in
                guard case .didUpdateState(let state) = event else { return }
                Task { [weak self] in
                    guard let self else { return }
                    let isScanning = await self.bleHwManager.centralManager.isScanning
                    self.delegate?.onUpdateState(state, isScanning: isScanning)
                }
            }
            .store(in: &cancellables)
    }

    func peripheral(_ peripheralID: UUID) -> Peripheral? {
        bleHwManager.centralManager.retrievePeripherals(withIdentifiers: [peripheralID]).first
    }

    func connect() async throws {
        await stopScan()
        updateState?(.connect)
        try await bleHwManager.connect()
        if isJade {
            try await bleHwManager.ping()
            let version = try await bleHwManager.jade?.version()
            AnalyticsManager.shared.hwwConnected(
                wallet: wallet,
                fwVersion: version?.jadeVersion,
                model: "\(version?.boardType.rawValue ?? "")")
            updateState?(.connected)
        } else {
            _ = try await bleHwManager.ledger?.getLedgerNetwork()
            let version = try await bleHwManager.ledger?.version()
            AnalyticsManager.shared.hwwConnected(
                wallet: wallet,
                fwVersion: version ?? "",
                model: "Ledger Nano X")
            updateState?(.connected)
        }
    }

    func loginJade() async throws {
        let version = try await bleHwManager.jade?.version()
        updateState?(.auth(version))
        // authentication
        for i in 0..<3 {
            let res = try await bleHwManager.authenticating(testnet: wallet.networkId.testnet)
            if res == true {
                break
            } else if i == 2 {
                throw HWError.Abort("Authentication failure")
            }
        }
        // check silently master blinding key
        _ = try await bleHwManager.jade?.silentMasterBlindingKey()
        updateState?(.login)
        // Authentication can outlive the active wallet. Skip login only when
        // this wallet's own session is already on the device.
        // Watch-only credentials are refreshed only after a new login, using the session that logged in.
        let isLogged = WalletsRepository.shared.get(for: wallet)?.logged(on: bleHwManager.hwProtocol, network: targetNetwork) == true
        if !isLogged {
            let manager = try await loginWithDevice()
            if wallet.hasWoCredentials {
                try? await manager.reconcileJadeWatchonlyCredentials(for: wallet)
            }
        }
    }

    func createJadeWatchonly(wm: WalletManager) async throws {
        // export core descriptors for watchonly
        let subaccounts = try await wm.getAccounts()
        let descriptors = subaccounts
            .filter({ !$0.hidden })
            .compactMap({ $0.coreDescriptors })
            .reduce(into: [], { $0 += $1 })
        let credentials = Credentials(coreDescriptors: descriptors)
        _ = try AuthenticationTypeHandler.setCredentials(method: .AuthKeyWoCredentials, credentials: credentials, for: wallet.keychain)
    }

    func checkFirmware() async throws -> (JadeVersionInfo?, Firmware?) {
        try await bleHwManager.checkFirmware()
    }

    func loginLedger() async throws {
        updateState?(.auth(nil))
        // authentication
        for i in 0..<3 {
            let res = try await bleHwManager.authenticating()
            if res == true {
                break
            } else if i == 2 {
                throw HWError.Abort("Authentication failure")
            }
        }
        updateState?(.login)
        _ = try await loginWithDevice()
    }

    /// First pairing creates a session manager. Reconnect logs into the open one.
    func loginWithDevice() async throws -> WalletManager {
        if storeConnection {
            return try await loginNewWallet()
        } else {
            return try await loginIntoCurrent()
        }
    }

    func loginNewWallet() async throws -> WalletManager {
        AnalyticsManager.shared.loginWalletStart()
        let wm = WalletManager(networkId: wallet.networkId)
        wm.popupResolver = await PopupResolver()
        wm.hwInterfaceResolver = HwPopupResolver()
        do {
            let (res, credentials) = try await login(wm)
            wallet.applyLoginResult(
                res,
                credentials: credentials,
                isWatchonly: wm.isWatchonly,
                boardType: bleHwManager.jade?.version?.boardType,
                efusemac: bleHwManager.jade?.version?.efusemac
            )
        } catch {
            let text = bleHwManager.toBleError(error, network: nil).localizedDescription
            AnalyticsManager.shared.failedWalletLogin(
                wallet: wallet,
                error: error,
                prettyError: text
            )
            throw error
        }
        WalletsStorage.shared.current = wallet
        if bleHwManager.type == .Jade {
            WalletsRepository.shared.add(for: wallet, wm: wm)
        } else {
            WalletsRepository.shared.wallets[wallet.id] = wm
        }
        AnalyticsManager.shared.loginWalletEnd(wallet: wallet, loginType: .hardware)
        AnalyticsManager.shared.activeWalletStart()
        return wm
    }

    func loginIntoCurrent() async throws -> WalletManager {
        guard let manager = WalletsRepository.shared.get(for: wallet) else {
            throw GaError.GenericError("No wallet session")
        }
        try await verifyMasterXpub()
        _ = try await login(manager, reconnect: true)
        // A successful prominent login does not imply that the requested network upgraded.
        if let targetNetwork,
           !manager.logged(on: bleHwManager.hwProtocol, network: targetNetwork) {
            throw manager.networkErrors[targetNetwork] ?? LoginError.failed()
        }
        return manager
    }

    func verifyMasterXpub() async throws {
        guard let expectedHash = wallet.xpubHashId else {
            return
        }
        let masterXpub = try await bleHwManager.getMasterXpub(chain: wallet.gdkNetwork.chain)
        let identifier = try Gdk.getWalletIdentifier(
            gdkNetwork: wallet.gdkNetwork.network,
            credentials: Credentials(masterXpub: masterXpub)
        )
        guard identifier.xpubHashId == expectedHash else {
            throw LoginError.walletMismatch("Connect the hardware wallet used to create it and try again.")
        }
    }

    private func getWatchonlyRecoveryCredentials() async throws -> Credentials {
        let method: AuthenticationTypeHandler.AuthType
        if wallet.hasWoCredentials {
            method = .AuthKeyWoCredentials
        } else if wallet.hasWoBioCredentials {
            method = .AuthKeyWoBioCredentials
        } else if wallet.hasBioPin {
            method = .AuthKeyBiometric
        } else if wallet.hasManualPin {
            method = .AuthKeyPIN
        } else {
            throw LoginError.failed("Watch-only credentials not found.")
        }
        let credentials = try await getCredentials(method: method)
        guard credentials.isWatchonly else {
            throw LoginError.failed("Watch-only credentials not found.")
        }
        return credentials
    }

    func login(_ wm: WalletManager, reconnect: Bool = false) async throws -> (LoginUserResult?, Credentials) {
        guard let hwProtocol = bleHwManager.hwProtocol,
              let device = try await bleHwManager.getHwProtocol() else {
            throw HWError.Abort("Invalid Device")
        }
        let lightningCredentials = try? AuthenticationTypeHandler.getCredentials(
            method: .AuthKeyLightning,
            for: wallet.keychainLightning
        )
        let boltzCredentials = try? AuthenticationTypeHandler.getCredentials(
            method: .AuthKeyBoltz,
            for: wallet.keychain
        )
        let recoveryCredentials: Credentials?
        let hasWatchonlySession = wm.loggedInGdkNetworkBackends.values.contains { $0.isWatchOnly }
        if reconnect && (hasWatchonlySession || wallet.hasBioPin || wallet.hasManualPin ||
                         wallet.hasWoBioCredentials || wallet.hasWoCredentials) {
            // Resolve and authenticate before wm.login can disconnect any active backend.
            recoveryCredentials = try await getWatchonlyRecoveryCredentials()
        } else {
            recoveryCredentials = nil
        }
        let masterXpub = try await bleHwManager.getMasterXpub(chain: wallet.gdkNetwork.chain)
        let credentials = Credentials(masterXpub: masterXpub)
        if firstConnection {
            let identifier = try Gdk.getWalletIdentifier(gdkNetwork: wallet.gdkNetwork.network, credentials: credentials)
            if let existing = WalletsStorage.shared.find(xpubHashId: identifier.xpubHashId)?.first(where: {
                $0.isJade && $0.networkId == wallet.networkId && $0.id != wallet.id
            }) {
                throw LoginError.walletsJustRestored(String(format: "id_wallet_already_restored_s".localized, existing.name))
            }
        }
        let res = try await wm.login(
            credentials: credentials,
            lightningCredentials: lightningCredentials,
            boltzCredentials: boltzCredentials,
            device: device,
            fullRestore: firstConnection,
            creation: false,
            hwProtocol: hwProtocol,
            reconnect: reconnect,
            recoveryCredentials: recoveryCredentials
        )
        return (res, credentials)
    }

    func getCredentials(method: AuthenticationTypeHandler.AuthType) async throws -> Credentials {
        switch method {
        case .AuthKeyWoCredentials:
            return try AuthenticationTypeHandler.getCredentials(method: .AuthKeyWoCredentials, for: wallet.keychain)
        case .AuthKeyWoBioCredentials:
            return try AuthenticationTypeHandler.getCredentials(method: .AuthKeyWoBioCredentials, for: wallet.keychain)
        case .AuthKeyBiometric, .AuthKeyPIN:
            let wm = WalletManager(networkId: wallet.networkId)
            let data = try AuthenticationTypeHandler.getPinData(method: method, for: wallet.keychain)
            guard let session = wm.prominentSession else {
                throw GaError.GenericError("Failed to get session")
            }
            try await session.connect()
            let decrypt = DecryptWithPinParams(pin: data.plaintextBiometric ?? "", pinData: data)
            return try await session.decryptWithPin(decrypt)
        default:
            throw AuthenticationTypeHandler.AuthError.NotSupported
        }
    }

    func loginJadeWatchonly(method: AuthenticationTypeHandler.AuthType) async throws {
        updateState?(.watchonly)
        AnalyticsManager.shared.loginWalletStart()
        guard wallet.xpubHashId != nil else {
            throw GaError.GenericError("Wallet not found")
        }
        let wm = WalletManager(networkId: wallet.networkId)
        wm.popupResolver = await PopupResolver()
        wm.hwInterfaceResolver = HwPopupResolver()
        let credentials = try await getCredentials(method: method)
        let lightningCredentials = try? AuthenticationTypeHandler.getCredentials(method: .AuthKeyLightning, for: wallet.keychainLightning)
        let boltzCredentials = try? AuthenticationTypeHandler.getCredentials(method: .AuthKeyBoltz, for: wallet.keychain)
        updateState?(.login)
        _ = try await wm.login(
            credentials: credentials,
            lightningCredentials: lightningCredentials,
            boltzCredentials: boltzCredentials,
            device: nil,
            fullRestore: false,
            creation: false,
            parentXpub: wallet.xpubHashId)
        WalletsStorage.shared.current = wallet
        if storeConnection {
            WalletsRepository.shared.add(for: wallet, wm: wm)
        }
    }
}
