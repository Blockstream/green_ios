import Foundation

protocol LwkSyncLoopDelegate: AnyObject {
    func accountsForSync() -> [WaterfallsAccount]
    func fetchTip() async throws -> Block
    func didUpdateTip(_ tip: Block) async
}

/// Keeps LWK accounts current while they have no live Waterfalls stream. Every pass recycles the
/// streams that went silent, polls the tip for the accounts that still depend on it, scans those
/// accounts and hands them to `subscriptionManager`. It is the only thing that brings an account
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

        // Start all subscriptions before any polling work can block coverage for another account.
        for account in unsubscribed {
            try Task.checkCancellation()
            await subscriptionManager.ensureSubscribed(account: account)
        }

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

        // One account's failure must not starve the accounts behind it.
        for account in unsubscribed {
            do {
                try Task.checkCancellation()
                try await subscriptionManager.scan(account: account, onlyIfUnsubscribed: true)
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                lwkLogger.warning("LWK scan for \(account.id, privacy: .public) failed: \(error.localizedDescription, privacy: .public)")
            }
        }
    }
}
