import Foundation

/// A hint from the Waterfalls server.
struct WaterfallsEvent {
    let kind: WaterfallsEventKind
    let tip: Block?
}

enum WaterfallsEventKind {
    /// A new chain tip, with no change to the account's watched scripts.
    case tip
    /// A watched script changed in the mempool.
    case mempool
    /// A new block changed a watched script.
    case block
    /// The chain reorganized.
    case reorg
    /// A kind this client does not know. Treated as an invalidation so a scan settles the truth.
    case unknown

    var invalidatesWallet: Bool { self != .tip }
}

/// A live Waterfalls subscription for a single descriptor.
protocol WaterfallsStream: AnyObject {
    /// Suspends until the next hint arrives. Returns nil once the stream has ended.
    func next() async throws -> WaterfallsEvent?

    /// Ends the stream, releasing a pending `next`. Safe to call more than once.
    func close()
}

/// An account the Waterfalls server can watch: it opens a stream for its descriptor and rescans itself.
protocol WaterfallsAccount: AnyObject {
    var id: String { get }

    func openWaterfallsStream() async throws -> WaterfallsStream

    /// Returns true only when Waterfalls served the scan. A fallback provider updates the wallet
    /// locally and still leaves the subscription range owed.
    func scanBlockchain() async throws -> Bool
}
