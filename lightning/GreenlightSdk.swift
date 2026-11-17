import Foundation
import GreenlightSDK
import LiquidWalletKit

public class GreenlightSdk {
    private let nodeRpc: Node

    init(nodeRpc: Node) {
        self.nodeRpc = nodeRpc
    }

    func disconnect() {
        try? nodeRpc.stop()
    }

    func nodeInfo() async throws -> GetInfoResponse {
        return try nodeRpc.getInfo()
    }

    func nodeState() async throws -> NodeState {
        return try nodeRpc.nodeState()
    }

    func nodeEventStream() throws -> NodeEventStream {
        return try nodeRpc.streamNodeEvents()
    }

    public func getLightningInvoice(from bolt11: String) throws -> LightningInvoice {
        let res = try LiquidWalletKit.Payment(s: bolt11)
        switch res.kind() {
        case .lightningInvoice:
            guard let invoice = res.lightningInvoice() else {
                throw GreenlightSDK.Error.Other(code: -1, msg: "Invalid bolt11", values: [:])
            }
            return LightningInvoice(
                bolt11: bolt11,
                amountSatoshi: invoice.amountMilliSatoshis()?.satoshi,
                timestamp: invoice.timestamp(),
                expiry: invoice.expiryTime(),
                paymentHash: invoice.paymentHash(),
                description: invoice.description)
        default:
            throw GreenlightSDK.Error.Other(code: -1, msg: "Invalid bolt11", values: [:])
        }
    }

    public func createInvoice(
        satoshi: UInt64,
        description: String
    ) async throws -> LightningReceivePayment {
        let milliseconds = Int64(Date().timeIntervalSince1970 * 1000)
        let response = try nodeRpc.receive(
            label: "inv-\(milliseconds)",
            description: description,
            amountMsat: satoshi.milliSatoshi)
        return LightningReceivePayment(
            invoice: try getLightningInvoice(from: response.bolt11),
            openingFeeSatoshi: response.openingFeeMsat.satoshi)
    }

    public func credentials() async throws -> Data {
        return try nodeRpc.credentials()
    }

    public func listFunds() async throws -> ListFundsResponse {
        return try nodeRpc.listFunds()
    }

    public func listInvoices(label: String?, invstring: String?, paymentHash: Data?, offerId: String?) async throws -> ListInvoicesResponse {
        return try nodeRpc.listInvoices(label: label, invstring: invstring, paymentHash: paymentHash, offerId: offerId, index: nil, start: nil, limit: nil)
    }

    public func listPayments() async throws -> [GreenlightSDK.Payment] {
        let request = ListPaymentsRequest(filters: nil, fromTimestamp: nil, toTimestamp: nil, includeFailures: false, offset: nil, limit: nil)
        return try nodeRpc.listPayments(req: request)
    }

    public func send(bolt11: String, satoshi: UInt64?) async throws -> SendResponse {
        return try nodeRpc.send(invoice: bolt11, amountMsat: satoshi?.milliSatoshi)
    }

    public func onchainSend(destination: String, amountSats: UInt64, satPerVbyte: UInt32?, utxos: [Outpoint]?) async throws -> OnchainSendResult {
        let amountOrAll = "\(amountSats)sat"
        let response = try nodeRpc.onchainSend(destination: destination, amountOrAll: amountOrAll, satPerVbyte: satPerVbyte, utxos: utxos)
        return OnchainSendResult(txid: response.txid)
    }

    public func redeemAllOnchainFunds(destination: String, satPerVbyte: UInt32?, utxos: [Outpoint]?) async throws -> OnchainSendResult {
        let response = try nodeRpc.onchainSend(destination: destination, amountOrAll: "all", satPerVbyte: satPerVbyte, utxos: utxos)
        return OnchainSendResult(txid: response.txid)
    }

    public func onchainReceive() async throws -> OnchainReceiveResponse {
        return try nodeRpc.onchainReceive()
    }

    static func greenlightKeys() throws -> AppGreenlightCredentials {
        guard let credentials = LightningSdk.CREDENTIALS else {
            throw GreenlightSDK.Error.Other(code: -1, msg: "No developer cert provided", values: [:])
        }
        return credentials
    }

    static func config(greenlightKeys: AppGreenlightCredentials) -> Config {
        Config().withDeveloperCert(cert: greenlightKeys.cert)
    }

    static func connect(
        mnemonic: String,
        credentials: Data?,
        isRestoreOnly: Bool,
        greenlightKeys: AppGreenlightCredentials,
        eventListener: NodeEventListener
    ) throws -> GreenlightSdk {
        let builder = NodeBuilder(config: config(greenlightKeys: greenlightKeys))
            .withEventListener(listener: eventListener)
        let node: Node
        if let credentials {
            node = try builder.connect(credentials: credentials, mnemonic: mnemonic)
        } else if isRestoreOnly {
            node = try builder.recover(mnemonic: mnemonic)
        } else {
            node = try builder.registerOrRecover(mnemonic: mnemonic, inviteCode: nil)
        }
        return GreenlightSdk(nodeRpc: node)
    }

    static func restoreCredentials(mnemonic: String, greenlightKeys: AppGreenlightCredentials) throws -> Data {
        let node = try NodeBuilder(config: config(greenlightKeys: greenlightKeys))
            .recover(mnemonic: mnemonic)
        defer { try? node.stop() }
        return try node.credentials()
    }

    public static func startSigner(mnemonic: String, credentials: Data) throws -> Handle {
        let signer = try Signer(phrase: mnemonic).authenticate(creds: Credentials.load(raw: credentials))
        return try signer.start()
    }

    // Asks Greenlight whether the Lightning account of this node may be offered to the user.
    // It works before the node is registered.
    public static func isLightningAvailable(nodeId: Data) throws -> Bool {
        try Scheduler(network: .bitcoin).lightningAvailable(nodeId: nodeId)
    }

    public static func nodeId(mnemonic: String) throws -> Data {
        try Signer(phrase: mnemonic).nodeId()
    }
}
