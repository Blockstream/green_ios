import Foundation

protocol LwkSyncLoopDelegate: AnyObject {
    func accountsForSync() -> [WaterfallsAccount]
    func fetchTip() async throws -> Block
    func didUpdateTip(_ tip: Block) async
}

/// Keeps LWK accounts current while they have no live Waterfalls stream. Every pass recycles the
/// streams that went silent, polls the tip for the accounts that still depend on it, scans those
/// accounts before subscribing them. It is the only thing that brings an account
/// back once its stream is gone, so a pass that throws is logged and the next one still runs.
final class LwkSyncLoop {
    static let interval: Duration = .seconds(20)

    private let subscriptionManager: WaterfallsSubscriptionManager
    private weak var delegate: LwkSyncLoopDelegate?
    private let interval: Duration

    init(
        subscriptionManager: WaterfallsSubscriptionManager,
        delegate: LwkSyncLoopDelegate,
        interval: Duration = LwkSyncLoop.interval
    ) {
        self.subscriptionManager = subscriptionManager
        self.delegate = delegate
        self.interval = interval
    }

    func start() -> Task<Void, Never> {
        Task {
            while !Task.isCancelled {
                do {
                    try await sync()
                } catch is CancellationError {
                    return
                } catch {
                    lwkLogger.warning("LWK sync failed: \(error.localizedDescription, privacy: .public)")
                }

                do {
                    try await Task.sleep(for: interval)
                } catch {
                    return
                }
            }
        }
    }

    private func sync() async throws {
        guard let delegate else { throw CancellationError() }
        // A wedged stream never ends by itself; recycling it here hands the account back.
        await subscriptionManager.closeStale()

        let subscribed = await subscriptionManager.subscribed
        let accounts = delegate.accountsForSync()
        let unsubscribed = accounts.filter { !subscribed.contains($0.id) }

        do {
            if !unsubscribed.isEmpty || accounts.isEmpty {
                let tip = try await delegate.fetchTip()
                try Task.checkCancellation()
                await delegate.didUpdateTip(tip)
            }
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            lwkLogger.warning("LWK tip poll failed: \(error.localizedDescription, privacy: .public)")
        }

        try await withThrowingTaskGroup(of: Void.self) { group in
            for account in unsubscribed {
                group.addTask {
                    do {
                        try Task.checkCancellation()
                        try await self.subscriptionManager.scan(account: account, onlyIfUnsubscribed: true)
                        try Task.checkCancellation()
                        await self.subscriptionManager.ensureSubscribed(account: account)
                    } catch is CancellationError {
                        throw CancellationError()
                    } catch {
                        lwkLogger.warning("LWK scan for \(account.id, privacy: .public) failed: \(error.localizedDescription, privacy: .public)")
                    }
                }
            }
            try await group.waitForAll()
        }
    }
}
