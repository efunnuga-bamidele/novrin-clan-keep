import CoreGraphics
import simd

/// A round velvet body with embers painted on its back, carried low between eight banded legs; its eyes are large and curious.
enum Spider {
    static let beast = Beast(name: "spider", box: CGRect(x: -80, y: -54, width: 160, height: 122), bones: bones, stance: stance, dress: dress, turned: -8)
    static let bones = Bones(long: 0, high: 0.34, wide: 0.12, upper: 0.4, lower: 0.38, thick: 0.05, paw: V(0.04, 0.04, 0.03), neck: V(0.13, 0, 0.02), skull: 1.1, size: 1.12)
    /// Where the feet stand, left and right in turns from the front: degrees from ahead, and how far out.
    static let home: [(Float, Float)] = [(30, 0.8), (68, 0.7), (110, 0.7), (148, 0.8)]

    static func stance(_ f: Moment) -> Stance {
        var p = Stance(); p.feet = [Foot](repeating: Foot(), count: 8)
        switch f {
        case .stand: p.feet[0].x = 0.03; p.feet[3].x = -0.03; p.look = 8; p.nod = -10
        case .walk(let n):
            let s = Moves.swing(n), up = Moves.bob(n)
            // Four feet stand while the other four go: each with the one across behind it
            for i in 0..<8 {
                let t = (Float(n) / 8 + ((i / 2 + i) % 2 == 0 ? 0 : 0.5)).truncatingRemainder(dividingBy: 1), u = (t - 0.5) * 2
                p.feet[i] = t <= 0.5 ? Foot(x: 0.13 * (1 - 4 * t)) : Foot(x: 0.13 * (2 * u - 1), z: 0.17 * sin(.pi * u))
            }
            p.body.z = 0.025 * up; p.turn = 4 * s; p.roll = 3 * s; p.nod = 3 * up - 8; p.tail = 5 * up
        case .strike(let n):
            func arms(_ x: Float, _ z: Float, _ y: Float = 0) { p.feet[0] = Foot(x: x, y: y, z: z); p.feet[1] = Foot(x: x, y: -y, z: z) }
            switch n {
            case 0: p.body = V(-0.04, 0, -0.05); p.pitch = -8; arms(-0.06, 0.2)
            case 1: p.body = V(-0.1, 0, 0.03); p.pitch = -30; p.tail = -16; p.jaw = 0.8; arms(-0.14, 0.86, 0.06); p.feet[2] = Foot(x: 0.06, z: 0.34); p.feet[3] = Foot(x: 0.06, z: 0.3)
            case 2: p.body = V(0.17, 0, 0.02); p.pitch = 14; p.tail = 26; p.jaw = 1; arms(0.22, 0.05, -0.16)
            case 3: p.body = V(0.13, 0, -0.07); p.pitch = 7; p.tail = 10; p.jaw = 0.5; arms(0.16, 0, -0.1)
            default: p.body = V(0.04, 0, -0.03); p.pitch = 2; p.jaw = 0.2; arms(0.05, 0.06)
            }
        // It tucks its legs in and sleeps
        case .fallen: p.isAsleep = true; p.body.z = -0.15; p.nod = 12; p.look = 8; p.tail = -4
        }
        return p
    }
    static func dress(_ c: Creature) {
        let m = c.m, p = c.p, b = c.b, night = Beasts.fur(0x35304F), dark = Beasts.fur(0x211D38), ember = Beasts.fur(0xF08A2C), cream = Beasts.fur(0xF6D9A0)
        for i in 0..<8 {
            let s: Float = i % 2 == 0 ? 1 : -1, (at, far) = home[i / 2], a = at * .pi / 180, f = p.feet[i], r = p.isAsleep ? far * 0.62 : far
            let hip = c.place(V(0.1 - Float(i / 2) * 0.065, s * 0.12, -0.01)), foot = V(0.02 + cos(a) * r + f.x, s * sin(a) * r + f.y, f.z + 0.022), out = simd_normalize(V(foot.x - hip.x, foot.y - hip.y, 0))
            let ankle = Figure.reach(hip, foot + V(0, 0, p.isAsleep ? 0.13 : 0.2) - out * 0.05, (b.upper + b.lower) * 0.98), knee = Figure.joint(hip, ankle, b.upper * (p.isAsleep ? 0.8 : 1), b.lower * (p.isAsleep ? 0.8 : 1), V(0, 0, 1) + out * 0.25)
            func on(_ a: V, _ c: V, _ t: Float) -> V { a + (c - a) * t }
            m.melt(0.03, rough: 0.006) { m.ball(hip, 0.06, dark); m.rod(hip, knee, 0.05, 0.046, night); m.ball(knee, 0.056, ember); m.rod(knee, ankle, 0.046, 0.034, night); m.rod(ankle, foot, 0.033, 0.016, dark) }
            m.rod(on(knee, ankle, 0.5), on(knee, ankle, 0.66), 0.05, 0.047, ember); m.rod(on(hip, knee, 0.5), on(hip, knee, 0.62), 0.054, 0.053, ember); m.ball(ankle, 0.041, cream)
            // Hairs that stand off the shins
            for k in 0..<7 { let q = on(knee, ankle, 0.1 + Float(k) * 0.13), w = Float(k) * 2.4, d = simd_normalize(out * cos(w) + V(-out.y, out.x, 0) * sin(w) + V(0, 0, 0.35)); m.rod(q, q + d * 0.085, 0.011, 0.002, dark) }
        }
        c.body {
            m.put(V(-0.06, 0, 0.03), y: p.tail) {
                let at = V(-0.3, 0, 0.1), r = V(0.31, 0.275, 0.255)
                m.melt(0.06, rough: 0.014) { m.rod(V(0.02, 0, -0.02), V(-0.1, 0, 0.02), 0.075, 0.1, dark); m.ball(at, r, night) }
                // Three arrows along its back, and a spot on each side between them
                func skin(_ long: Float, _ side: Float) -> V { let a = long * .pi / 180, b = side * .pi / 180, d = V(cos(a) * cos(b), sin(b), sin(a) * cos(b)); return at + d * r * 1.0 }
                for (k, (long, wide)) in [(Float(62), Float(30)), (92, 42), (122, 40), (150, 30)].enumerated() {
                    let mat = k == 0 ? cream : ember
                    for s in [Float(1), -1] { m.melt(0.02, rough: 0.008) { for j in 0..<4 { let t = Float(j) / 4, u = Float(j + 1) / 4; m.rod(skin(long + 16 * t, s * wide * t), skin(long + 16 * u, s * wide * u), 0.042 - 0.02 * t, 0.042 - 0.02 * u, mat) } } }
                }
                for s in [Float(1), -1] { for (long, side) in [(Float(74), Float(52)), (112, 62), (40, 40)] { m.ball(skin(long, s * side), V(0.05, 0.05, 0.05), cream, rough: 0.008) } }
                c.locks(at, r, rows: [-0.6, -0.25, 0.1, 0.45], 17, long: 0.085, thick: 0.026, to: V(-0.8, 0, -0.1), night)
                for s in [Float(1), -1] { m.rod(at + V(-0.27, s * 0.03, -0.06), at + V(-0.36, s * 0.045, -0.08), 0.032, 0.012, ember) }
            }
        }
        c.head {
            m.melt(0.05, rough: 0.008) { m.ball(V(-0.01, 0, 0.02), V(0.2, 0.19, 0.155), night); m.ball(V(0.1, 0, 0.02), V(0.11, 0.155, 0.125), night) }
            c.locks(V(-0.01, 0, 0.03), V(0.19, 0.185, 0.15), rows: [0.35, 0.8], 11, long: 0.07, thick: 0.026, night) { $0.x < 0.1 }
            // Two furry jaws with small fangs
            for s in [Float(1), -1] { m.put(V(0.165, s * 0.055, -0.05), z: s * p.jaw * 22, y: 62 - p.jaw * 30) {
                m.melt(0.02, rough: 0.006) { m.rod(.zero, V(0.085, 0, 0), 0.052, 0.046, ember) }; m.rod(V(0.11, 0, 0), V(0.18, -s * 0.012, -0.03), 0.02, 0.004, Beasts.tooth)
            }
                m.melt(0.02, rough: 0.005) { m.rod(V(0.13, s * 0.13, -0.05), V(0.25, s * 0.17, -0.06 + p.jaw * 0.09), 0.03, 0.03, night); m.rod(V(0.25, s * 0.17, -0.06 + p.jaw * 0.09), V(0.3, s * 0.14, -0.15 + p.jaw * 0.12), 0.03, 0.022, cream) } }
            for s in [Float(1), -1] {
                eye(m, V(0.185, s * 0.07, 0.05), 0.07, s * 14, p.isAsleep)
                eye(m, V(0.145, s * 0.15, 0.07), 0.046, s * 46, p.isAsleep)
                eye(m, V(0.115, s * 0.07, 0.135), 0.03, s * 24, p.isAsleep); eye(m, V(0.06, s * 0.15, 0.115), 0.027, s * 70, p.isAsleep)
            }
            c.snore(V(0.32, 0.1, 0.02), 0.05)
        }
    }
    /// Round and dark, with a ring of light and a spark in it; closed, a lid with a line.
    private static func eye(_ m: Model, _ at: V, _ r: Float, _ out: Float, _ isAsleep: Bool) {
        m.put(at, z: out) {
            if isAsleep { m.ball(.zero, V(r * 0.7, r, r), Beasts.fur(0x4A4468)); m.rod(V(r * 0.66, -r * 0.7, -r * 0.2), V(r * 0.72, 0, -r * 0.5), r * 0.16, r * 0.16, Beasts.night); m.rod(V(r * 0.72, 0, -r * 0.5), V(r * 0.66, r * 0.7, -r * 0.2), r * 0.16, r * 0.16, Beasts.night); return }
            m.ball(.zero, V(r * 0.72, r, r), Beasts.night)
            m.ball(V(r * 0.2, 0, 0), V(r * 0.64, r * 0.8, r * 0.8), Mat(color: rgb(0x4FE0C4), stuff: .glow))
            m.ball(V(r * 0.38, 0, 0), V(r * 0.56, r * 0.58, r * 0.62), Beasts.night)
            m.ball(V(r * 0.82, r * 0.2, r * 0.34), r * 0.2, Mat(color: V(1, 1, 1), stuff: .gloss))
        }
    }
}
