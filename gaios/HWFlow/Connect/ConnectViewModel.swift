import Foundation
import CoreBluetooth
import core
import greenaddress
import hw
import AsyncBluetooth

protocol ConnectViewModelDelegate: AnyObject {
    func onScan(peripherals: [ScanListItem])
    func onError(message: String)
    func onUpdateState(_ central: CBCentralManager)
}

class ConnectViewModel: NSObject {

    var wallet: Wallet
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
    var centralManager: CBCentralManager!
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
        autologin: Bool = true) {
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

    func startScan(deviceType: DeviceType) async throws {
        if self.centralManager == nil {
            self.centralManager = CBCentralManager(delegate: self, queue: nil)
        }
        if isScanning {
            return
        }
        isScanning = true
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
        if bleHwManager.centralManager.isScanning {
            await bleHwManager.centralManager.stopScan()
        }
        peripherals.removeAll()
        isScanning = false
    }

    func peripheral(_ peripheralID: UUID) -> Peripheral? {
        bleHwManager.centralManager.retrievePeripherals(withIdentifiers: [peripheralID]).first
    }

    func connect() async throws {
        await stopScan()
        updateState?(.connect)
        if bleHwManager.isConnected() {
            return
        }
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
        if bleHwManager.isLogged() {
            return
        }
        let (wallet, wm) = try await bleHwManager.login(wallet: wallet, fullRestore: firstConnection)
        self.wallet = wallet
        if storeConnection {
            WalletsStorage.shared.current = wallet
            WalletsRepository.shared.add(for: wallet, wm: wm)
        } else {
            let wm = try await applyMultisigBackends(from: wm)
            bleHwManager.walletManager = wm
            WalletsStorage.shared.current = wallet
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
        let (wallet, wm) = try await bleHwManager.login(wallet: wallet, fullRestore: firstConnection)
        self.wallet = wallet
        if storeConnection {
            WalletsStorage.shared.current = wallet
            WalletsRepository.shared.wallets[wallet.id] = wm
        } else {
            let wm = try await applyMultisigBackends(from: wm)
            bleHwManager.walletManager = wm
            WalletsStorage.shared.current = wallet
            WalletsRepository.shared.wallets[wallet.id] = wm
        }
    }

    func applyMultisigBackends(from hwWm: WalletManager) async throws -> WalletManager {
        guard let current = WalletManager.current else {
            throw GaError.GenericError("No wallet session")
        }
        current.hwDevice = hwWm.hwDevice
        let loggedGdkBackends = hwWm.loggedInGdkNetworkBackends
        for (networkId, backend) in loggedGdkBackends {
            if let old = current.networkBackendOrNil(networkId), old !== backend {
                try? await old.disconnect()
            }
            _ = hwWm.removeNetworkBackend(for: networkId)
            backend.newNotificationDelegate = current
            backend.popupResolver = current.popupResolver ?? hwWm.popupResolver
            backend.hwInterfaceResolver = current.hwInterfaceResolver ?? hwWm.hwInterfaceResolver
            current.setNetworkBackend(backend, for: networkId)
        }
        current.hwProtocol = hwWm.hwProtocol
        await hwWm.disconnect()
        _ = try await current.getAccounts()
        return current
    }

    func getCredentials(method: AuthenticationTypeHandler.AuthType) async throws -> Credentials {
        switch method {
        case .AuthKeyWoCredentials:
            return try AuthenticationTypeHandler.getCredentials(method: .AuthKeyWoCredentials, for: wallet.keychain)
        case .AuthKeyWoBioCredentials:
            return try AuthenticationTypeHandler.getCredentials(method: .AuthKeyWoBioCredentials, for: wallet.keychain)
        case .AuthKeyBiometric, .AuthKeyPIN:
            let wm = WalletManager(networkId: wallet.networkId)
            let session = wm.prominentSession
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

extension ConnectViewModel: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        delegate?.onUpdateState(central)
    }
}
