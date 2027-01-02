import Foundation
import KeepCore

/// Encodes and writes a file beside the main thread. Scribes with the same queue write one after the other; of several values that wait only the newest is written.
final class Scribe<Value: Codable & Sendable>: @unchecked Sendable {
    /// Only used on the queue, after it was loaded.
    private let shelf: Shelf<Value>, queue: DispatchQueue, lock = NSLock()
    private var next: Value?, results: [(any Error)?] = []
    /// Nil: it is on the disk.
    @MainActor var onWritten: (((any Error)?) -> Void)?
    init(_ shelf: Shelf<Value>, on queue: DispatchQueue) { self.shelf = shelf; self.queue = queue }

    func save(_ v: Value) {
        lock.withLock { next = v }
        queue.async { [self] in
            guard let v = lock.withLock({ defer { next = nil }; return next }) else { return }
            var fault: (any Error)?
            do { try shelf.save(v) } catch { fault = error }
            lock.withLock { results.append(fault) }
            DispatchQueue.main.async { self.tell() }
        }
    }
    /// Everything that was given before is on the disk, or its fault is told.
    @MainActor func finish() { queue.sync {}; tell() }
    @MainActor private func tell() { for r in lock.withLock({ defer { results = [] }; return results }) { onWritten?(r) } }
}
