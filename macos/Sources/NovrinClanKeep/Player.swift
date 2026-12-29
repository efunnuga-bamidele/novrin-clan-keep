import AVFoundation
import KeepCore

/// Plays the sounds. Nothing is loaded and no sound device is opened before the first one.
@MainActor final class Player {
    /// Off in tests, demos and pictures: they never make a sound.
    let isReal: Bool
    private var players: [Sound: AVAudioPlayer] = [:]
    /// What would have been heard, for tests.
    private(set) var asked: [Sound] = []
    init(isReal: Bool) { self.isReal = isReal }

    func play(_ s: Sound, _ settings: Settings) {
        guard settings.hasSound, settings.volume > 0 else { return }
        guard isReal else { asked.append(s); return }
        if players[s] == nil { players[s] = try? AVAudioPlayer(data: s.file) }
        guard let p = players[s] else { return }
        p.volume = Float(settings.volume)
        p.currentTime = 0
        p.play()
    }
}
