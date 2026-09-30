import Foundation

public actor SerialTasks<Success> {
    private var previousTask: Task<Void, Never>?

    public init(previousTask: Task<Success, Error>? = nil) {
        if let previousTask {
            self.previousTask = Task { _ = await previousTask.result }
        }
    }

    public func add(block: @Sendable @escaping () async throws -> Success) async throws -> Success {
        try await enqueue(block)
    }

    /// Enqueues work on the same serial chain, with an arbitrary return type.
    public func run<T>(_ block: @Sendable @escaping () async throws -> T) async throws -> T {
        try await enqueue(block)
    }

    private func enqueue<T>(_ block: @Sendable @escaping () async throws -> T) async throws -> T {
        let task = Task { [previousTask] in
            await previousTask?.value
            try Task.checkCancellation()
            return try await block()
        }
        previousTask = Task { _ = await task.result }
        return try await withTaskCancellationHandler {
            try await task.value
        } onCancel: {
            task.cancel()
        }
    }
}
