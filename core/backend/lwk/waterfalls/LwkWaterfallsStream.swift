import Foundation
import LiquidWalletKit

final class LwkWaterfallsStream: WaterfallsStream {
    private let subscription: WaterfallsSubscription
    @ThreadSafe private var isClosed = false

    init(subscription: WaterfallsSubscription) {
        self.subscription = subscription
    }

    /// Parks the thread until the server sends a hint
    func next() async throws -> WaterfallsEvent? {
        try await Task.detached { [subscription] in
            try subscription.nextUpdate()?.asWaterfallsEvent()
        }.value
    }

    /// Ends the stream
    func close() {
        let shouldClose = $isClosed.withLock { isClosed in
            guard !isClosed else { return false }
            isClosed = true
            return true
        }
        guard shouldClose else { return }
        subscription.closeSubscription()
    }
}

private extension WaterfallsSubscriptionEvent {
    func asWaterfallsEvent() -> WaterfallsEvent {
        WaterfallsEvent(
            kind: {
                switch kind {
                case "tip": return .tip
                case "mempool": return .mempool
                case "block": return .block
                case "reorg": return .reorg
                default: return .unknown
                }
            }(),
            tip: tip.map {
                Block(
                    hash: $0.blockHash,
                    height: $0.height,
                    timestamp: Int64($0.timestamp)
                )
            }
        )
    }
}
