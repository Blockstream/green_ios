import Foundation
import os

/// Serializes access to a stored value with `OSAllocatedUnfairLock`.
///
/// Read or replace the whole value through `wrappedValue` (`foo = …`, `let x = foo`).
/// For a read-modify-write, use the projected value so the lock is held for the whole update:
/// `$foo.withLock { $0 += 1 }`.
///
/// The lock is not recursive. Do not read `foo` from inside `$foo.withLock` — that would try to
/// take the lock twice on the same thread. Keep the body short: this lock is not meant to cover
/// blocking work.
@propertyWrapper
public final class ThreadSafe<Value> {
    private let lock: OSAllocatedUnfairLock<Value>

    public init(wrappedValue: Value) {
        self.lock = OSAllocatedUnfairLock(uncheckedState: wrappedValue)
    }

    public var wrappedValue: Value {
        get { lock.withLockUnchecked { $0 } }
        set { lock.withLockUnchecked { $0 = newValue } }
    }

    public var projectedValue: ThreadSafe<Value> { self }

    @discardableResult
    public func withLock<R>(_ body: (inout Value) throws -> R) rethrows -> R {
        try lock.withLockUnchecked(body)
    }
}
