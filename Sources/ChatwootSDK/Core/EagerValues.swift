import Combine
import Foundation

extension Publisher where Failure == Never {
    /// Bridges a Combine publisher into an `AsyncStream`.
    ///
    /// Closures are `@Sendable` so a value published from another executor
    /// (a sync actor, a socket callback) does not trip Swift 6 isolation
    /// assertions that Combine would otherwise inherit from the caller.
    func eagerValues() -> AsyncStream<Output> {
        AsyncStream { continuation in
            let box = EagerValuesCancel(sink(
                receiveCompletion: { @Sendable _ in continuation.finish() },
                receiveValue: { @Sendable value in continuation.yield(value) }
            ))
            continuation.onTermination = { @Sendable _ in box.cancel() }
        }
    }
}

/// `AnyCancellable` is not `Sendable`; this box makes termination cancellation safe.
private final class EagerValuesCancel: @unchecked Sendable {
    private let lock = NSLock()
    private var cancellable: AnyCancellable?

    init(_ cancellable: AnyCancellable) {
        self.cancellable = cancellable
    }

    func cancel() {
        lock.lock()
        cancellable?.cancel()
        cancellable = nil
        lock.unlock()
    }
}
