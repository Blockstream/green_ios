import Foundation
import LiquidWalletKit

final class LwkWaterfallsStream: WaterfallsStream {
    private let subscription: WaterfallsSubscription
    @ThreadSafe private var isClosed = false

    init(subscription: WaterfallsSubscription) {
        self.subscription = subscription
    }

    /// Parks a dedicated thread until the server sends a hint or `close()` unblocks the read.
    func next() async throws -> WaterfallsEvent? {
        try await lwkBlockingCall { [subscription] in
            try subscription.nextUpdate()?.asWaterfallsEvent()
        }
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

/// Runs blocking LWK FFI on a real thread, not the cooperative executor.
/// Task cancellation cannot interrupt `work`; the caller must `close()` the subscription to unblock it.
func lwkBlockingCall<T>(_ work: @escaping @Sendable () throws -> T) async throws -> T {
    try await withCheckedThrowingContinuation { continuation in
        Thread.detachNewThread {
            do {
                continuation.resume(returning: try work())
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}
