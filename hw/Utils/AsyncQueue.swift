import Foundation

enum AsyncQueueError: Error {
    /// Another `dequeue` is already suspended. The existing waiter is left in place.
    case concurrentDequeue
}

/// Single-consumer queue. The producer `enqueue`s a value for the waiting `dequeue`, or buffers it until then.
/// `finish` ends the queue and wakes `dequeue` with nil. `reset` opens it again.
/// A second suspended `dequeue` fails with `AsyncQueueError.concurrentDequeue` instead of replacing the waiter.
final class AsyncQueue<Element: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var pending: [Element] = []
    private var waiter: Waiter?
    private var finished = false
    /// Cancellation of a dequeue that has not registered a waiter yet. Identity-matched so it cannot be observed by a later reader.
    private var cancelledToken: WaitToken?

    private final class WaitToken: @unchecked Sendable {}

    private struct Waiter {
        let token: WaitToken
        let continuation: CheckedContinuation<Element?, Error>
    }

    public init() {}

    public func reset() {
        lock.lock()
        finished = false
        cancelledToken = nil
        pending.removeAll()
        let waiter = self.waiter
        self.waiter = nil
        lock.unlock()
        waiter?.continuation.resume(returning: nil)
    }

    public func enqueue(_ element: Element) {
        lock.lock()
        if finished {
            lock.unlock()
            return
        }
        if let waiter {
            self.waiter = nil
            lock.unlock()
            waiter.continuation.resume(returning: element)
            return
        }
        pending.append(element)
        lock.unlock()
    }

    public func finish() {
        lock.lock()
        finished = true
        pending.removeAll()
        let waiter = self.waiter
        self.waiter = nil
        lock.unlock()
        waiter?.continuation.resume(returning: nil)
    }

    public func dequeue() async throws -> Element? {
        let token = WaitToken()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Element?, Error>) in
                self.suspend(token: token, continuation)
            }
        } onCancel: {
            self.cancel(token: token)
        }
    }

    private func suspend(token: WaitToken, _ continuation: CheckedContinuation<Element?, Error>) {
        lock.lock()
        defer { lock.unlock() }
        if cancelledToken === token {
            cancelledToken = nil
            continuation.resume(throwing: CancellationError())
            return
        }
        if finished {
            continuation.resume(returning: nil)
            return
        }
        if !pending.isEmpty {
            continuation.resume(returning: pending.removeFirst())
            return
        }
        if waiter != nil {
            continuation.resume(throwing: AsyncQueueError.concurrentDequeue)
            return
        }
        waiter = Waiter(token: token, continuation: continuation)
    }

    private func cancel(token: WaitToken) {
        lock.lock()
        if let waiter, waiter.token === token {
            self.waiter = nil
            lock.unlock()
            waiter.continuation.resume(throwing: CancellationError())
            return
        }
        if waiter == nil {
            cancelledToken = token
        }
        lock.unlock()
    }
}
