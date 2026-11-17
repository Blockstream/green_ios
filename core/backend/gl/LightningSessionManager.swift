import Foundation
import GreenlightSDK
import greenaddress
import lightning
import LiquidWalletKit
import hw

public final class LightningSessionManager {

    @ThreadSafe var sdk: LightningSdk?
    let network: GdkNetwork
    @ThreadSafe var connected: Bool = false
    @ThreadSafe public private(set) var logged: Bool = false
    let lifecycleTasks = SerialTasks<LightningCredentials?>()
    weak var newNotificationDelegate: NewNotificationDelegate?

    public init(network: GdkNetwork, newNotificationDelegate: NewNotificationDelegate? = nil) {
        self.network = network
        self.newNotificationDelegate = newNotificationDelegate
    }

    func setNotificationDelegate(_ delegate: NewNotificationDelegate) {
        self.newNotificationDelegate = delegate
    }

    public static func workingDir(xpub: String) throws -> URL {
        let path = "/gl-sdk/\(xpub)/0"
        if let appGroupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Bundle.main.appGroup) {
            return appGroupURL.appending(path: path)
        }
        let appSupport = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        return appSupport.appending(path: path)
    }

    public func loginUser(params: GreenlightMnemonicAndCredentials, workingDir: String, isForceConnectAllowed: Bool, gate: Bool = false) async throws -> LightningCredentials? {
        try await lifecycleTasks.add {
            try await self.loginUserLocked(
                params: params,
                workingDir: workingDir,
                isForceConnectAllowed: isForceConnectAllowed,
                gate: gate
            )
        }
    }

    private func loginUserLocked(params: GreenlightMnemonicAndCredentials, workingDir: String, isForceConnectAllowed: Bool, gate: Bool = false) async throws -> LightningCredentials? {
        guard !logged else {
            return nil
        }
        let derivedNodeId = gate ? try GateLightningActivation.invoke(mnemonic: params.mnemonic) : nil
        guard let greenlightKeys = LightningSdk.CREDENTIALS else {
            throw GreenlightSDK.Error.Other(code: -1, msg: "No greenlight keys found", values: [:])
        }
        // A rejected gate must keep the previous working directory.
        if derivedNodeId != nil {
            try? FileManager.default.removeItem(atPath: workingDir)
        }
        let sdk = LightningSdk(
            workingDir: workingDir,
            greenlightKeys: greenlightKeys,
            logListener: self,
            nodeEventListener: self
        )
        do {
            // connect to greenlight and restore if available
            try await sdk.connect(mnemonicAndCredentials: params, isRestore: params.credentials == nil)
        } catch {
            // Retry without stored credentials so Greenlight can recover or register the node.
            if isForceConnectAllowed {
                let fallbackParams = GreenlightMnemonicAndCredentials(mnemonic: params.mnemonic)
                try await sdk.connect(mnemonicAndCredentials: fallbackParams, isRestore: false)
            } else {
                throw error
            }
        }
        do {
            let nodeCredentials = try await sdk.getNodeCredentials(
                mnemonic: params.mnemonic
            )
            try await sdk.updateNodeInfoState()
            if let derivedNodeId,
               sdk.nodeState?.id
                .caseInsensitiveCompare(derivedNodeId) != .orderedSame {
                sdk.disconnect()
                throw GaError.GenericError("Lightning node id doesn't match the derived node id")
            }
            self.sdk = sdk
            connected = true
            logged = true
            return LightningCredentials(credentials: nodeCredentials)
        } catch {
            sdk.disconnect()
            throw error
        }
    }

    public func createInvoice(satoshi: UInt64, description: String) async throws -> LightningReceivePayment {
        guard let sdk else {
            throw GreenlightSDK.Error.Other(code: -1, msg: "Not connected", values: [:])
        }
        return try await sdk.createInvoice(satoshi: satoshi, description: description)
    }

    public func isPaidInvoice(paymentHash: Data) async throws -> Bool {
        guard let sdk else {
            throw GreenlightSDK.Error.Other(code: -1, msg: "Not connected", values: [:])
        }
        return try await sdk.isPaidInvoice(paymentHash: paymentHash)
    }

    public func connect() async {
    }
    public func disconnect() async {
        _ = try? await lifecycleTasks.add {
            self.sdk?.disconnect()
            self.sdk = nil
            self.connected = false
            self.logged = false
            return nil
        }
    }
    deinit {
        sdk?.disconnect()
    }

    public func getBalance(subaccount: UInt32, numConfs: Int) async throws -> [String: Int64] {
        let msats = try await sdk?.balance()
        let balance = [AssetInfo.lightningId: Int64(msats?.satoshi ?? 0)]
        return balance
    }

    public func subaccount(_ pointer: UInt32) async throws -> Account {
        return Account(
            gdkName: "",
            pointer: 0,
            receivingId: "",
            type: .lightning,
            hidden: false,
            networkInjected: NetworkId.lightningMainnet.gdkNetwork
        )
    }

    public func subaccounts(_ refresh: Bool = false) async throws -> [Account] {
        let subaccount = try await subaccount(0)
        return [subaccount]
    }

    public func transactions(_ params: GetTransactionsParams) async throws -> Transactions {
        guard let sdk else {
            throw GreenlightSDK.Error.Other(code: -1, msg: "Not connected", values: [:])
        }
        if params.first > 0 {
            return Transactions(list: [])
        }
        let subaccount = try await self.subaccount(params.subaccount)
        let list = try await sdk.getPayments()
            .map { Transaction.from(payment: $0, account: subaccount) }
        return Transactions(list: list)
    }

    public func transactions(subaccount: UInt32, first: Int = 0, count: Int = 30) async throws -> Transactions {
        let params = GetTransactionsParams(
            subaccount: subaccount,
            first: first,
            count: count
        )
        return try await transactions(params)
    }

    public func updateNodeInfoState() async throws -> NodeState? {
        guard let sdk else { return nil }
        try await sdk.updateNodeInfoState()
        return sdk.nodeState
    }

    public func nodeState() -> NodeState? {
        return sdk?.nodeState
    }

    public func createTransaction(tx: Transaction) async throws -> Transaction {
        guard let addressee = tx.addressees.first else {
            throw GreenlightSDK.Error.Other(code: -1, msg: "Invalid invoice", values: [:])
        }
        let bolt11 = addressee.address
        let payment = try LiquidWalletKit.Payment(s: bolt11)
        let lightningInvoice = payment.lightningInvoice()
        let currentTimestamp = Int(Date().timeIntervalSince1970)
        let isExpired = (lightningInvoice?.expiryTime() ?? 0) + (lightningInvoice?.timestamp() ?? 0) <= currentTimestamp
        if isExpired {
            throw TransactionError.invalid(localizedDescription: "id_invoice_expired")
        }
        let amount = lightningInvoice?.amountMilliSatoshis()?.satoshi ?? UInt64(addressee.satoshi ?? 0)
        if let maxPayable = nodeState()?.maxSendableSatoshi {
            if amount > maxPayable {
                throw TransactionError.invalid(localizedDescription: "id_insufficient_funds", maxPayable: maxPayable)
            }

        } else {
            let balance = try await getBalance(subaccount: 0, numConfs: 0)
            if amount > balance.first?.value ?? 0 {
                throw TransactionError.invalid(localizedDescription: "id_insufficient_funds")
            }
        }
        return tx
    }

    public func signTransaction(tx: Transaction) async throws -> Transaction {
        return tx
    }
    public func sendTransaction(tx: Transaction) async throws -> SendTransactionSuccess {
        guard let sdk else {
            throw GreenlightSDK.Error.Other(code: -1, msg: "Not connected", values: [:])
        }
        guard let addressee = tx.addressees.first else {
            throw GreenlightSDK.Error.Other(code: -1, msg: "Invalid invoice", values: [:])
        }
        let bolt11 = addressee.address
        let satoshi = addressee.satoshi
        let res = try await sdk.sendPayment(bolt11: bolt11, satoshi: satoshi)
        return SendTransactionSuccess(paymentId: res.preimage)
    }

    public func redeemAllOnchainFunds(destination: String) async throws -> String {
        guard let sdk else {
            throw GreenlightSDK.Error.Other(code: -1, msg: "Not connected", values: [:])
        }
        let res = try await sdk.redeemAllOnchainFunds(destination: destination)
        return res.txid
    }
    public func getReceiveAddress(subaccount: UInt32) async throws -> Address {
        guard let sdk else {
            throw GreenlightSDK.Error.Other(code: -1, msg: "Not connected", values: [:])
        }
        let res = try await sdk.onchainReceive()
        return Address(address: res.bech32)
    }
    public func registerNotification(fcmToken: String, xpubHashId: String) async throws {
        let nodeId = nodeState()?.id
        try await NotificationDeviceManager.shared.registerDevice(
            walletHashedId: xpubHashId,
            fcmToken: fcmToken,
            nodeId: nodeId
        )
    }
}
extension Transaction {
    static public func from(payment: GreenlightSDK.Payment, account: Account) -> Transaction {
        var tx = Transaction([:])
        tx.setup(account: account)
        let amount = Int64(payment.amountMsat) * (payment.paymentType == .received ? 1 : -1)
        tx.type = payment.paymentType == .received ? .incoming : .outgoing
        tx.memo = payment.description
        tx.fee = payment.feeMsat.satoshi
        tx.createdAtTs = Int64(payment.paymentTime * 1_000_000)
        tx.amounts = [AssetInfo.lightningId: amount.satoshi]
        tx.blockHeight = 0
        tx.paymentPreimage = payment.preimage
        tx.invoice = payment.bolt11
        tx.memo = payment.description
        tx.destinationPubkey = payment.destination
        return tx
    }
}

extension LightningSessionManager: GreenlightSDK.NodeEventListener {
    public func onEvent(event: GreenlightSDK.NodeEvent) {
        switch event {
        case .invoicePaid(let details):
            lightningLogger
                .info(
                    "Invoice paid \(details.paymentHash, privacy: .public) of \(details.amountMsat.satoshi, privacy: .public)"
                )
            Task {
                newNotificationDelegate?
                    .didReceive(
                        event: .invoicePaid(details),
                        networkId: network.networkId
                    )
            }
        }
    }
}
extension LightningSessionManager: GreenlightSDK.LogListener {
    public func onLog(entry: GreenlightSDK.LogEntry) {
        switch entry.level {
        case .debug:
            lightningLogger.debug("\(entry.message, privacy: .public)")
        case .info:
            lightningLogger.info("\(entry.message, privacy: .public)")
        case .warn:
            lightningLogger.warning("\(entry.message, privacy: .public)")
        case .error:
            lightningLogger.error("\(entry.message, privacy: .public)")
        case .trace:
            lightningLogger.trace("\(entry.message, privacy: .public)")
        }
    }
}

extension NodeState {
    /// Caps the maximum sendable amount to reserve a small buffer for Lightning routing fees.
    /// If we try to send exactly 100% of the balance, the payment fails because nothing is left to pay the network.
    /// We reserve ~0.5% for larger amounts and a minimum of 5 sats for smaller amounts to cover these fees.
    public var maxSendableSatoshi: UInt64 {
        let maxPayable = maxPayableMsat.satoshi
        return min(maxPayable * 1000 / 1005, maxPayable > 5 ? maxPayable - 5 : 0)
    }
}
