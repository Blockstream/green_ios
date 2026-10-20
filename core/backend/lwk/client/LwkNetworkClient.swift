import Foundation
import LiquidWalletKit

class LwkNetworkClient {

    public static let BIP44_GAP_LIMIT = 20
    public static let WATERFALLS_URL_MAINNET = "https://waterfalls.liquidwebwallet.org/liquid/api"
    public static let WATERFALLS_URL_TESTNET = "https://waterfalls-elements-testnet.esplora.staging.blockstream.io:17771/"

    let isTestnet: Bool
    private let lwkNetwork: LiquidWalletKit.Network

    enum ClientBackend: String, CaseIterable {
        case waterfalls
        case esplora
        case electrum
    }

    @ThreadSafe private var clients: [ClientBackend: LwkClientType] = [:]
    @ThreadSafe private var waterfallsClient: WaterfallsClient?

    init(isTestnet: Bool) {
        self.isTestnet = isTestnet
        self.lwkNetwork = isTestnet ? LiquidWalletKit.Network.testnet() : LiquidWalletKit.Network.mainnet()
    }

    private var waterfallsUrl: String {
        isTestnet ? Self.WATERFALLS_URL_TESTNET : Self.WATERFALLS_URL_MAINNET
    }

    private func getClient(for backend: ClientBackend) throws -> LwkClientType {
        if let client = $clients.withLock({ $0[backend] }) {
            return client
        }
        let created = try createClient(for: backend)
        return $clients.withLock { stored in
            if let existing = stored[backend] {
                return existing
            }
            stored[backend] = created
            return created
        }
    }

    private func createClient(for backend: ClientBackend) throws -> LwkClientType {
        switch backend {
        case .esplora:
            return .esplora(try lwkNetwork.defaultEsploraClient())
        case .electrum:
            return .electrum(try lwkNetwork.defaultElectrumClient())
        case .waterfalls:
            return .waterfalls(try EsploraClient.newWaterfalls(url: waterfallsUrl, network: lwkNetwork))
        }
    }

    private func getWaterfallsClient() throws -> WaterfallsClient {
        if let client = $waterfallsClient.withLock({ $0 }) {
            return client
        }
        let created = try WaterfallsClient(url: waterfallsUrl, network: lwkNetwork)
        return $waterfallsClient.withLock { stored in
            if let existing = stored {
                return existing
            }
            stored = created
            return created
        }
    }

    func fullScanToIndex(
        wollet: LiquidWalletKit.Wollet,
        index: Int = BIP44_GAP_LIMIT,
        backends: [ClientBackend] = Array(ClientBackend.allCases)
    ) async throws -> Update? {
        try await attemptClient(op: "fullScanToIndex", backends: backends) { client in
            try await client.fullScanToIndex(wollet: wollet, index: index)
        }
    }

    func broadcast(tx: LiquidWalletKit.Transaction) async throws -> Txid {
        try await attemptClient(op: "broadcast") { client in
            try await client.broadcast(tx: tx)
        }
    }

    func tip() async throws -> BlockHeader {
        try await attemptClient(op: "tip") { client in
            try await client.tip()
        }
    }

    /**
     Opens a Waterfalls subscription for `descriptor`.

     `subscribe` blocks a thread and spawns a worker that only `WaterfallsStream.close` releases,
     so the caller has to take ownership of the result even when it is being cancelled. That is
     the caller's job: this must be invoked from a detached/non-cancellable context, or a
     cancellation landing mid-call discards the stream and parks its worker thread for good.
     */
    func openWaterfallsStream(descriptor: WolletDescriptor) async throws -> WaterfallsStream {
        let client = try getWaterfallsClient()
        return try await Task.detached {
            LwkWaterfallsStream(subscription: try client.subscribe(descriptor: descriptor))
        }.value
    }

    func close() {
        clients = [:]
        waterfallsClient = nil
    }

    private func attemptClient<T>(
        op: String,
        backends: [ClientBackend] = Array(ClientBackend.allCases),
        timeoutMs _: UInt64 = 120_000,
        action: @escaping (LwkClientType) async throws -> T
    ) async throws -> T {
        var lastError: Error?
        for backend in backends {
            do {
                let client = try getClient(for: backend)
                try Task.checkCancellation()
                lwkLogger.debug("\(op, privacy: .public) via \(backend.rawValue, privacy: .public)")
                return try await action(client)
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                lwkLogger.warning("LWK \(backend.rawValue, privacy: .public) client failed: \(error.localizedDescription, privacy: .public)")
                lastError = error
            }
        }

        throw lastError ?? NSError(
            domain: "LwkNetworkClient",
            code: -2,
            userInfo: [NSLocalizedDescriptionKey: "\(op) failed: no client attempted"]
        )
    }
}
