import Foundation

/// One task at a time, stored where a property wrapper can see it.
///
/// `run` waits for the task already in the slot, then replaces it. A task that failed does not
/// block the next caller. `isReady` runs after that wait and before the new task is created; a
/// false result throws `CancellationError`.
///
/// The wrapper is a class, so copies of the value that contains it share one slot.
@propertyWrapper
public final class SingleTask<Success: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var task: Task<Success, Error>?

    public init(wrappedValue: Task<Success, Error>? = nil) {
        task = wrappedValue
    }

    public var wrappedValue: Task<Success, Error>? {
        lock.withLock { task }
    }

    public var projectedValue: SingleTask<Success> { self }

    @discardableResult
    public func run(
        isReady: () -> Bool = { true },
        _ operation: @escaping @Sendable () async throws -> Success
    ) async throws -> Success {
        while true {
            if let previous = wrappedValue {
                try Task.checkCancellation()
                _ = await previous.result
                clear(previous)
                continue
            }
            try Task.checkCancellation()
            guard isReady() else { throw CancellationError() }

            // Publish the task before its operation starts, so a caller that lost the race
            // waits instead of starting a second one.
            let gate = Gate()
            let task = Task {
                await gate.wait()
                try Task.checkCancellation()
                return try await operation()
            }
            let installed = lock.withLock { () -> Bool in
                if self.task != nil { return false }
                self.task = task
                return true
            }
            if !installed {
                task.cancel()
                gate.open()
                _ = await task.result
                continue
            }
            gate.open()
            do {
                let value = try await withTaskCancellationHandler {
                    try await task.value
                } onCancel: {
                    task.cancel()
                }
                clear(task)
                return value
            } catch {
                clear(task)
                throw error
            }
        }
    }

    private func clear(_ finished: Task<Success, Error>) {
        lock.withLock {
            if task == finished {
                task = nil
            }
        }
    }
}

/// Opens once. A waiter that arrives after `open` continues immediately.
private final class Gate: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<Void, Never>?
    private var isOpen = false

    func open() {
        lock.lock()
        isOpen = true
        let continuation = self.continuation
        self.continuation = nil
        lock.unlock()
        continuation?.resume()
    }

    func wait() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            lock.lock()
            if isOpen {
                lock.unlock()
                continuation.resume()
                return
            }
            self.continuation = continuation
            lock.unlock()
        }
    }
}
