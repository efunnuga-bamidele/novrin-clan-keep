import AVFoundation
import KeepCore
import os

/// Plays the sounds. Nothing is loaded and no sound device is opened before the first one, and none of it is the main thread's work.
@MainActor final class Player {
    /// Off in tests, demos and pictures: they never make a sound.
    let isReal: Bool
    /// What would have been heard, for tests.
    private(set) var asked: [Sound] = []
    private let band: Band
    init(isReal: Bool, band: Band = Band()) { self.isReal = isReal; self.band = band }

    func play(_ s: Sound, _ settings: Settings) {
        guard settings.hasSound, settings.volume > 0 else { return }
        guard isReal else { asked.append(s); return }
        band.play(s, volume: settings.volume)
    }
    /// Makes the sounds before they are needed, when nothing else is to be done.
    func prepare(_ settings: Settings) { if isReal, settings.hasSound, settings.volume > 0 { band.prepare() } }
}

/// The sounds on a queue of their own, one after the other.
final class Band: Sendable {
    /// A sound that comes later than this does not belong to what is seen any more.
    static let latest = 0.2
    let queue = DispatchQueue(label: "sounds", qos: .userInitiated)
    private let start: @Sendable (Sound, Double?) -> Void
    /// `start`: plays a sound at a volume, or only makes it if there is none.
    init(start: @escaping @Sendable (Sound, Double?) -> Void = Band.device()) { self.start = start }
    func play(_ s: Sound, volume: Double) {
        let asked = DispatchTime.now().uptimeNanoseconds
        queue.async { [start] in
            guard Double(DispatchTime.now().uptimeNanoseconds - asked) / 1e9 <= Band.latest else { return }
            start(s, volume)
        }
    }
    func prepare() {
        // One by one, so that a sound that is wanted now comes in between
        func next(_ n: Int) {
            guard n < Sound.allCases.count else { return }
            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 0.1) { [self] in queue.async { [self] in start(Sound.allCases[n], nil); next(n + 1) } }
        }
        next(0)
    }
    static func device() -> @Sendable (Sound, Double?) -> Void {
        let players = OSAllocatedUnfairLock(uncheckedState: [Sound: AVAudioPlayer]())
        return { s, volume in
            guard let p = players.withLockUnchecked({ $0[s] }) ?? (try? AVAudioPlayer(data: s.file)) else { return }
            players.withLockUnchecked { $0[s] = p }
            guard let volume else { return }
            p.volume = Float(volume)
            p.currentTime = 0
            p.play()
        }
    }
}
