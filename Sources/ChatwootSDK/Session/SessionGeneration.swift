import Foundation

final class SessionGeneration: @unchecked Sendable {
    private let lock = NSRecursiveLock()
    private var value = 0

    var current: Int {
        lock.lock()
        defer { lock.unlock() }
        return value
    }

    func isCurrent(_ generation: Int) -> Bool {
        current == generation
    }

    /// Bumps the generation, then runs `block` while writers with a stale
    /// generation are excluded. Uses a recursive lock so a nested generation
    /// read inside `block` cannot deadlock the calling thread.
    @discardableResult
    func invalidate<T>(_ block: () throws -> T) rethrows -> T {
        lock.lock()
        defer { lock.unlock() }
        value += 1
        return try block()
    }

    func ifCurrent<T>(_ generation: Int, _ block: () throws -> T) rethrows -> T? {
        lock.lock()
        defer { lock.unlock() }
        guard value == generation else { return nil }
        return try block()
    }

    func snapshot<T>(_ block: (Int) throws -> T) rethrows -> T {
        lock.lock()
        defer { lock.unlock() }
        return try block(value)
    }
}
