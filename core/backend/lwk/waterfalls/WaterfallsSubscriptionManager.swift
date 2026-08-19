import Foundation

protocol WaterfallsSubscriptionManagerDelegate: AnyObject {
    func didUpdateTip(_ tip: Block) async
}

/// Keeps one Waterfalls subscription per account and turns the hints it receives into block updates
/// and blockchain scans. The accounts it is not currently subscribed to are reported through
/// `subscribed` so the caller can poll them instead.
///
/// The bookkeeping is actor state: one `AccountSession` per id is the only place those fields
/// live, so no caller can observe them halfway through an update. Everything that blocks — the
/// subscription read and closing a stream — stays outside that state, either on a detached task
/// or in a synchronous stretch that never suspends.
actor WaterfallsSubscriptionManager {
    /// One subscription and at most one scan per account.
    private struct AccountSession {
        @SingleTask var scan: Task<Void, Error>? = nil
        var job: Task<Void, Never>?
        var stream: WaterfallsStream?
        var lastEventAt: Int64 = 0

        var isIdle: Bool { job == nil && stream == nil && scan == nil }

        func cancel() {
            stream?.close()
            job?.cancel()
            scan?.cancel()
        }
    }

    static let minBackoffMs: UInt64 = 2_000
    static let maxBackoffMs: UInt64 = 60_000
    /// Close streams that have not produced an update within this interval.
    static let staleTimeoutMs: Int64 = 180_000

    private weak var delegate: WaterfallsSubscriptionManagerDelegate?
    private let now = { Int64(Date().timeIntervalSince1970 * 1000) }
    private var closed = false
    private var sessions = [String: AccountSession]()
    @SingleTask private var shutdown: Task<Void, Error>? = nil

    /// Accounts with an open stream. Other accounts use polling while reconnecting.
    var subscribed: Set<String> {
        Set(sessions.compactMap { $0.value.stream != nil ? $0.key : nil })
    }

    init(
        delegate: WaterfallsSubscriptionManagerDelegate
    ) {
        self.delegate = delegate
    }

    deinit {
        sessions.values.forEach { $0.cancel() }
    }

    /// Close blocking reads first, then cancel and join all work before the backend resets state.
    /// Concurrent callers share the one shutdown task.
    func close() async {
        let jobs: [Task<Void, Never>]
        let scans: [Task<Void, Error>]
        if !closed {
            closed = true
            let sessions = Array(self.sessions.values)
            jobs = sessions.compactMap(\.job)
            scans = sessions.compactMap(\.scan)
            self.sessions.removeAll()
            sessions.forEach { $0.cancel() }
        } else {
            jobs = []
            scans = []
        }
        try? await $shutdown.run {
            for job in jobs { await job.value }
            for scan in scans { _ = await scan.result }
        }
    }

    /// Remove stale streams from the actor's bookkeeping before closing them.
    func closeStale() {
        let deadline = now() - Self.staleTimeoutMs
        let stale = sessions.keys.compactMap { id -> WaterfallsStream? in
            guard let session = sessions[id], let stream = session.stream,
                  session.lastEventAt <= deadline else { return nil }
            sessions[id]?.stream = nil
            return stream
        }
        for stream in stale {
            lwkLogger.warning("Waterfalls stream went silent, closing it")
            stream.close()
        }
    }

    func ensureSubscribed(account: WaterfallsAccount) {
        guard !closed, sessions[account.id]?.job == nil else { return }
        sessions[account.id, default: AccountSession()].job = Task { [weak self] in
            var backoffMs = Self.minBackoffMs

            while !Task.isCancelled && self != nil {
                var stop = false
                var stream: WaterfallsStream?
                do {
                    // Always take ownership of a completed open, even during cancellation.
                    let opened = try await Task.detached {
                        try await account.openWaterfallsStream()
                    }.value
                    stream = opened
                    let registered = await self?.register(opened, for: account.id)
                    if Task.isCancelled || registered != true {
                        stop = true
                    } else {
                        lwkLogger.debug("Waterfalls subscribed \(account.id, privacy: .public)")

                        // Keep the same stream across scans; the server expands its watched range.
                        var scanOwed = true
                        while !Task.isCancelled && !stop {
                            if scanOwed {
                                guard let scanned = try await self?.attemptScan(account) else {
                                    stop = true
                                    break
                                }
                                scanOwed = !scanned
                            }
                            try Task.checkCancellation()
                            // No strong manager reference is held while waiting for an event.
                            guard let event = try await opened.next() else { break }
                            try Task.checkCancellation()
                            backoffMs = Self.minBackoffMs
                            guard await self?.receive(event, for: account.id) == true else {
                                stop = true
                                break
                            }
                            scanOwed = scanOwed || event.kind.invalidatesWallet
                        }
                    }
                } catch is CancellationError {
                    stop = true
                } catch {
                    lwkLogger.error("Waterfalls subscription \(account.id, privacy: .public) failed: \(error.localizedDescription, privacy: .public)")
                }
                stream?.close()
                if stop { break }
                await self?.unregister(account.id)
                guard !Task.isCancelled, self != nil else { break }
                do {
                    try await Task.sleep(nanoseconds: backoffMs * 1_000_000)
                } catch {
                    break
                }
                backoffMs = min(backoffMs * 2, Self.maxBackoffMs)
            }
            await self?.finishLoop(account.id)
        }
    }

    /// One scan per session. A scan that is still waiting when the manager closes does not start.
    func scan(account: WaterfallsAccount, onlyIfUnsubscribed: Bool = false) async throws {
        if sessions[account.id] == nil {
            sessions[account.id] = AccountSession()
        }
        do {
            try await sessions[account.id]!.$scan.run {
                try await self.performScan(account, onlyIfUnsubscribed: onlyIfUnsubscribed)
            }
        } catch {
            pruneIfIdle(account.id)
            throw error
        }
        pruneIfIdle(account.id)
    }

    /// Recheck after acquiring the scan slot: a subscription may have opened while waiting.
    private func performScan(_ account: WaterfallsAccount, onlyIfUnsubscribed: Bool) async throws {
        try Task.checkCancellation()
        guard !closed else { throw CancellationError() }
        guard !onlyIfUnsubscribed || sessions[account.id]?.stream == nil else { return }
        try await account.scanBlockchain()
    }

    private func attemptScan(_ account: WaterfallsAccount) async throws -> Bool {
        do {
            try await scan(account: account)
            return true
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            lwkLogger.warning("Waterfalls scan for \(account.id, privacy: .public) failed: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }

    private func register(_ stream: WaterfallsStream, for id: String) -> Bool {
        guard !closed else { return false }
        sessions[id]?.stream = stream
        sessions[id]?.lastEventAt = now()
        return true
    }

    private func receive(_ event: WaterfallsEvent, for id: String) async -> Bool {
        guard !closed else { return false }
        sessions[id]?.lastEventAt = now()
        lwkLogger.debug("Waterfalls \(String(describing: event.kind), privacy: .public) for \(id, privacy: .public)")
        if let tip = event.tip {
            await delegate?.didUpdateTip(tip)
        }
        return !closed
    }

    private func unregister(_ id: String) {
        sessions[id]?.stream = nil
        sessions[id]?.lastEventAt = 0
    }

    private func finishLoop(_ id: String) {
        unregister(id)
        sessions[id]?.job = nil
        pruneIfIdle(id)
    }

    private func pruneIfIdle(_ id: String) {
        guard sessions[id]?.isIdle == true else { return }
        sessions[id] = nil
    }
}
