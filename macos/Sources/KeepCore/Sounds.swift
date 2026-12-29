import Foundation

/// The app's sounds, worked out from sine waves and noise. Nothing recorded.
public enum Sound: String, CaseIterable, Sendable {
    case tap, no, build, done, coin, train, land, shot, stone, thud, fall, help, horn, star, win, lose

    public static let rate = 44_100
    /// Between -1 and 1.
    public var wave: [Float] {
        var out: [Double] = [], dice = Dice(42)
        func add(at start: Double, _ seconds: Double, _ f: (Double) -> Double) {
            let from = Int(start * Double(Self.rate)), count = Int(seconds * Double(Self.rate))
            if out.count < from + count { out += Array(repeating: 0, count: from + count - out.count) }
            // The last hundredth of a second fades to nothing
            for i in 0..<count { out[from + i] += f(Double(i) / Double(Self.rate)) * min(1, Double(count - i) / 441) }
        }
        func wood(at t0: Double, _ pitch: Double, _ loud: Double) {
            add(at: t0, 0.12) { t in loud * min(1, t * 1_800) * (sin(2 * .pi * pitch * t) * exp(-t * 55) + 0.5 * sin(2 * .pi * pitch * 2.6 * t) * exp(-t * 110)) }
        }
        func bell(at t0: Double, _ pitch: Double, _ loud: Double, _ long: Double) {
            add(at: t0, long) { t in loud * min(1, t * 300) * exp(-t * 5 / long) * (sin(2 * .pi * pitch * t) + 0.25 * exp(-t * 8) * sin(2 * .pi * pitch * 2.76 * t)) }
        }
        /// Noise through a soft filter: earth, wind, falling stones.
        func rush(at t0: Double, _ seconds: Double, _ loud: Double, _ soft: Double, _ shape: @escaping (Double) -> Double) {
            var low = 0.0, lower = 0.0
            add(at: t0, seconds) { t in
                low += soft * (Double(dice.below(20_001)) / 10_000 - 1 - low)
                lower += soft * (low - lower)
                return loud * lower * shape(t) / soft.squareRoot()
            }
        }
        /// A reed horn.
        func horn(at t0: Double, _ pitch: Double, _ loud: Double, _ long: Double) {
            add(at: t0, long) { t in
                let swell = min(1, t * 9) * min(1, (long - t) * 6), p = 2 * .pi * pitch * t
                return loud * swell * (sin(p) + 0.45 * sin(2 * p) + 0.22 * sin(3 * p) + 0.08 * sin(4 * p)) / 1.7
            }
        }
        switch self {
        case .tap: wood(at: 0, 620, 0.22)
        case .no: wood(at: 0, 210, 0.3); wood(at: 0.09, 180, 0.24)
        case .build: wood(at: 0, 330, 0.34); wood(at: 0.13, 350, 0.3); wood(at: 0.26, 440, 0.34)
        case .done: bell(at: 0, 659.26, 0.16, 0.6); bell(at: 0.12, 987.77, 0.13, 0.8)
        case .coin: bell(at: 0, 1_318.5, 0.1, 0.25); bell(at: 0.06, 1_760, 0.09, 0.3)
        case .train: wood(at: 0, 480, 0.24); wood(at: 0.07, 560, 0.2)
        case .land: rush(at: 0, 0.16, 0.5, 0.12) { min(1, $0 * 200) * exp(-$0 * 26) }; wood(at: 0.01, 260, 0.14)
        case .shot: rush(at: 0, 0.12, 0.35, 0.5) { min(1, $0 * 400) * exp(-$0 * 45) }; wood(at: 0, 720, 0.08)
        case .stone: add(at: 0, 0.3) { t in 0.3 * min(1, t * 200) * sin(2 * .pi * (95 - 80 * t) * t) * exp(-t * 14) }
        case .thud: wood(at: 0, 150, 0.2)
        case .fall: rush(at: 0, 0.7, 0.8, 0.07) { min(1, $0 * 60) * exp(-$0 * 6) }; wood(at: 0.03, 120, 0.3); wood(at: 0.16, 170, 0.18); wood(at: 0.27, 140, 0.14)
        case .help: for (n, p) in [523.25, 659.26, 783.99].enumerated() { bell(at: Double(n) * 0.05, p, 0.1, 0.9) }
        case .horn: horn(at: 0, 196, 0.2, 0.5); horn(at: 0.48, 261.63, 0.22, 0.9)
        case .star: bell(at: 0, 783.99, 0.15, 0.9); bell(at: 0.08, 1_174.66, 0.12, 1)
        case .win: horn(at: 0, 261.63, 0.16, 0.35); horn(at: 0.32, 329.63, 0.16, 0.35); horn(at: 0.64, 392, 0.18, 1); bell(at: 0.7, 1_046.5, 0.1, 1.4)
        case .lose: horn(at: 0, 220, 0.16, 0.5); horn(at: 0.45, 174.61, 0.16, 1)
        }
        return out.map { Float(max(-1, min(1, $0))) }
    }
    /// The same as a WAV file, one channel, 16 bits.
    public var file: Data {
        let samples = wave.map { Int16($0 * 32_767) }
        var d = Data()
        func number<T: FixedWidthInteger>(_ n: T) { withUnsafeBytes(of: n.littleEndian) { d.append(contentsOf: $0) } }
        d.append(Data("RIFF".utf8)); number(UInt32(36 + samples.count * 2)); d.append(Data("WAVEfmt ".utf8))
        number(UInt32(16)); number(UInt16(1)); number(UInt16(1)); number(UInt32(Self.rate)); number(UInt32(Self.rate * 2)); number(UInt16(2)); number(UInt16(16))
        d.append(Data("data".utf8)); number(UInt32(samples.count * 2))
        for s in samples { number(s) }
        return d
    }
}
