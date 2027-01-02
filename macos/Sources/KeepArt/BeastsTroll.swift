import CoreGraphics
import simd

/// A hill that got up: bent under its own shoulders, skin of stone with moss on it, arms down to its knees and half a tree in its fist. It goes on two legs, so it is a `Figure`. Sunlight turns it to stone: `troll-<side>-stone`.
enum Troll {
    static let name = "troll", box = CGRect(x: -84, y: -50, width: 168, height: 168)
    static let build = Build(hip: 0.34, legs: 0.16, thigh: 0.18, shin: 0.17, thick: 0.105, shoe: V(0.165, 0.13, 0.07), shoulder: V(0.05, 0.34, 0.34), upper: 0.27, lower: 0.28, head: V(0.24, 0, 0.44), skull: 1.05, size: 1.4)
    static var all: [Look] { Side.allCases.flatMap { side in Moment.all.map { look(side, $0.name, stance($0), isAsleep: $0 == .fallen) } + [look(side, "stone", stone, isStone: true)] } }

    static func look(_ side: Side, _ moment: String, _ p: Pose, isAsleep: Bool = false, isStone: Bool = false) -> Look {
        var l = Look("\(name)-\(side.rawValue)-\(moment)", size: 0, box: box) {
            let m = Model()
            m.put(.zero, z: side.degrees, scale: build.size) { dress(Figure(m, p, build, side, isFoe: false), isAsleep, isStone) }
            // All of it is one grey rock, only the moss goes on growing
            if isStone { for i in m.mats.indices where m.mats[i].stuff != .leaf { let c = m.mats[i].color, l = (c.x + c.y + c.z) / 3; m.mats[i] = Mat(color: V(0.5, 0.51, 0.53) * (0.72 + l * 0.6), stuff: .stone, shine: 0.05) } }
            return m
        }
        l.isTurned = true
        return l
    }
    /// An arm before its eyes against the sun, one foot back.
    static let stone = Pose(hip: V(-0.05, 0, -0.04), lean: 2, turn: 12, nod: -4, look: 10, feet: [Foot(x: 0.1, y: 0.19), Foot(x: -0.14, y: -0.2)], hands: [V(0.5, 0.06, 0.52), V(0.1, -0.5, -0.06)], aim: V(0.5, -0.45, -0.3))
    static func stance(_ f: Moment) -> Pose {
        var p = Pose(); p.lean = 13; p.nod = -8; p.feet = [Foot(x: 0.03, y: 0.18), Foot(x: -0.03, y: -0.18)]; p.hands = [V(0.24, 0.42, -0.08), V(0.2, -0.46, 0.06)]; p.aim = V(0.45, -0.3, 0.85)
        switch f {
        case .stand: p.look = 6
        case .walk(let n):
            let s = Moves.swing(n), up = Moves.bob(n)
            p.feet = Moves.feet(n, 0.17, 0.12, wide: 0.18); p.hip.z = 0.02 * up - 0.01; p.roll = 7 * s; p.turn = -9 * s; p.lean = 16 + 2 * up
            p.hands[0] = V(0.24 - 0.2 * s, 0.42, -0.06); p.hands[1].x = 0.2 + 0.1 * s; p.sway = s
        case .strike(let n):
            switch n {
            case 0: p.lean = 12; p.turn = -18; p.hands = [V(0.3, 0.38, 0.1), V(0.0, -0.5, 0.4)]; p.aim = V(-0.3, -0.25, 0.9)
            case 1: p.hip = V(-0.05, 0, 0); p.lean = -6; p.turn = -26; p.hands = [V(0.34, 0.36, 0.3), V(-0.08, -0.4, 0.78)]; p.aim = V(-0.75, -0.1, 0.65); p.hit = 0.6; p.feet[0].x = 0.1
            case 2: p.hip = V(0.08, 0, -0.07); p.lean = 26; p.turn = 20; p.hands = [V(0.05, 0.5, 0.2), V(0.5, -0.16, 0.26)]; p.aim = V(0.95, 0.1, -0.2); p.hit = 1; p.feet[0].x = 0.17; p.feet[1].x = -0.1
            case 3: p.hip = V(0.06, 0, -0.05); p.lean = 24; p.turn = 14; p.hands = [V(0.12, 0.46, 0.1), V(0.45, -0.24, 0.12)]; p.aim = V(0.95, 0.0, 0.02); p.feet[0].x = 0.15; p.feet[1].x = -0.07
            default: p.lean = 19; p.turn = 4; p.hands[1] = V(0.3, -0.42, 0.05); p.aim = V(0.75, -0.2, 0.5); p.feet[0].x = 0.08
            }
        // It sits down and nods off, the club beside it
        case .fallen: p.hip = V(-0.14, 0, -0.16); p.lean = 30; p.nod = 20; p.look = 8; p.feet = [Foot(x: 0.27, y: 0.24, tip: -40), Foot(x: 0.24, y: -0.24, tip: -40)]; p.hands = [V(0.36, 0.28, -0.02), V(0.3, -0.42, -0.08)]; p.aim = V(0.75, -0.6, -0.06)
        }
        return p
    }
    static func dress(_ f: Figure, _ isAsleep: Bool, _ isStone: Bool) {
        let m = f.m, p = f.p, b = f.b
        let skin = Mat(color: rgb(0x7F9A92), stuff: .stone, shine: 0.1), dark = Mat(color: rgb(0x566E6C), stuff: .stone), pale = Mat(color: rgb(0xA9BBA6), stuff: .stone), moss = Mat(color: rgb(0x6FA032), stuff: .leaf), fern = Mat(color: rgb(0x94C23F), stuff: .leaf), hide = Mat(color: rgb(0x7A4B2E), stuff: .fur)
        func mossy(_ c: V, _ r: V, _ n: Int, _ low: Float) { for _ in 0..<n { let a = m.luck.any(0, 2 * .pi), e = m.luck.any(low, 1.5), d = V(cos(a) * cos(e), sin(a) * cos(e), sin(e)), s = m.luck.any(0.035, 0.07); m.ball(c + d * r, V(s, s, s * 0.6), Kit.tone(m.luck.next() < 0.4 ? fern : moss, m.luck.any(0.8, 1.1)), rough: 0.016) } }
        f.legs(skin, sock: skin, shoe: dark)
        for i in 0..<2 { let s: Float = i == 0 ? 1 : -1, t = p.feet[i], at = Figure.sole(t, b.shoe); m.put(at, z: s * 9, y: t.tip) { for k in -1...1 { m.ball(V(0.21, Float(k) * 0.085, 0.055), V(0.055, 0.045, 0.045), pale) } } }
        f.hips {
            m.melt(0.05) { m.ball(V(0, 0, 0.0), V(0.24, 0.28, 0.16), dark) }
            for k in 0..<14 { let a = Float(k) / 14 * 2 * .pi, d = V(cos(a) * 0.255, sin(a) * 0.29, 0); m.rod(d + V(0, 0, 0.04), d * 1.06 + V(0, 0, -0.17 - m.luck.any(0, 0.05)), 0.07, 0.02, Kit.tone(hide, m.luck.any(0.8, 1.2))) }
            m.put(V(0, 0, 0.055)) { for k in 0..<18 { let a = Float(k) / 18 * 2 * .pi, e = Float(k + 1) / 18 * 2 * .pi; m.rod(V(cos(a) * 0.275, sin(a) * 0.31, 0), V(cos(e) * 0.275, sin(e) * 0.31, 0), 0.03, 0.03, Kit.rope) } }
        }
        f.chest {
            m.melt(0.1, rough: 0.012) { m.ball(V(0.03, 0, 0.13), V(0.28, 0.3, 0.24), skin); m.ball(V(-0.02, 0, 0.34), V(0.26, 0.37, 0.22), skin); m.ball(V(0.11, 0, 0.1), V(0.24, 0.24, 0.2), pale); for s in [Float(1), -1] { m.ball(b.shoulder * V(1, s, 1), V(0.15, 0.14, 0.15), skin) }; m.rod(V(0.05, 0, 0.4), b.head, 0.15, 0.13, skin) }
            // Rocks grow out of its back, moss lies over them
            for (y, x, z, r) in [(Float(0), Float(-0.2), Float(0.47), Float(0.12)), (0.17, -0.16, 0.48, 0.1), (-0.18, -0.17, 0.46, 0.105), (0.08, -0.26, 0.3, 0.095), (-0.1, -0.26, 0.28, 0.1)] { m.put(V(x, y, z), z: y * 400, y: -28) { m.box(.zero, V(r * 0.8, r * 0.75, r), dark, r: r * 0.35, taper: -3, rough: 0.014) } }
            mossy(V(-0.03, 0, 0.35), V(0.26, 0.37, 0.215), 34, 0.55)
            for s in [Float(1), -1] { mossy(b.shoulder * V(1, s, 1), V(0.14, 0.135, 0.14), 11, 0.35) }
            f.arm(0, 0.105, sleeve: skin, cuff: dark, skin: skin, palm: 0.115)
            f.arm(1, 0.105, sleeve: skin, cuff: dark, skin: skin, palm: 0.115)
            for i in 0..<2 { let h = f.hand(i), e = f.elbow(i), d = simd_normalize(h - e), w = simd_normalize(simd_cross(d, V(1, 0, 0.1))); for k in -1...1 { let q = h + d * 0.07 + w * Float(k) * 0.065 + V(0.045, 0, 0); m.ball(q, V(0.05, 0.045, 0.05), pale) } }
            f.along(f.hand(1), f.inChest(p.aim)) {
                let bark = Kit.oak, studs = Kit.iron
                m.melt(0.04, rough: 0.012) { m.rod(V(0, 0, -0.17), V(0, 0, 0.2), 0.05, 0.06, bark); m.rod(V(0, 0, 0.2), V(0, 0, 0.62), 0.065, 0.135, bark); m.rod(V(0, 0.05, 0.36), V(0, 0.2, 0.47), 0.045, 0.03, bark) }
                m.ball(V(0, 0, 0.735), V(0.105, 0.105, 0.03), Kit.pale); m.ring(V(0, 0, 0.3), 0.085, 0.022, studs); m.ring(V(0, 0, 0.56), 0.127, 0.024, studs)
                for k in 0..<5 { let a = Float(k) * 1.257; m.rod(V(cos(a) * 0.1, sin(a) * 0.1, 0.44), V(cos(a) * 0.19, sin(a) * 0.19, 0.46), 0.03, 0.006, studs) }
                m.ball(V(0, 0.22, 0.5), V(0.05, 0.03, 0.06), fern); m.ball(V(0.03, 0.2, 0.53), V(0.035, 0.03, 0.05), moss)
            }
        }
        f.head {
            m.melt(0.05, rough: 0.008) { m.ball(V(0, 0, 0.03), V(0.19, 0.19, 0.18), skin); m.ball(V(0.07, 0, -0.08), V(0.17, 0.19, 0.115), skin); m.rod(V(0.15, 0.12, 0.085), V(0.15, -0.12, 0.085), 0.05, 0.05, dark) }
            m.melt(0.03, rough: 0.006) { m.rod(V(0.17, 0, 0.05), V(0.27, 0, -0.035), 0.045, 0.07, pale); for s in [Float(1), -1] { m.ball(V(0.25, s * 0.05, -0.045), V(0.045, 0.035, 0.035), pale) } }
            let open = p.hit
            m.ball(V(0.19, 0, -0.115), V(0.06, 0.125, 0.014 + 0.045 * open), Beasts.mouth)
            m.ball(V(0.165, 0, -0.165 - 0.05 * open), V(0.085, 0.145, 0.045), skin, rough: 0.006)
            for s in [Float(1), -1] {
                m.rod(V(0.225, s * 0.085, -0.14 - 0.04 * open), V(0.245, s * 0.1, -0.035 - 0.03 * open), 0.027, 0.006, Beasts.tooth)
                m.melt(0.02, rough: 0.006) { m.rod(V(-0.01, s * 0.17, 0.03), V(-0.08, s * 0.34, 0.09), 0.065, 0.014, skin) }; m.rod(V(0.035, s * 0.19, 0.03), V(-0.035, s * 0.3, 0.075), 0.03, 0.008, pale)
                if isAsleep || isStone { m.rod(V(0.19, s * 0.045, 0.028), V(0.17, s * 0.115, 0.022), 0.011, 0.011, Beasts.night) } else {
                    m.ball(V(0.168, s * 0.08, 0.025), V(0.03, 0.04, 0.036), Beasts.night); m.ball(V(0.18, s * 0.08, 0.025), V(0.026, 0.03, 0.028), Mat(color: rgb(0xFFC53A), stuff: .glow)); m.ball(V(0.2, s * 0.076, 0.025), V(0.01, 0.014, 0.016), Beasts.night)
                }
            }
            mossy(V(-0.02, 0, 0.05), V(0.18, 0.175, 0.165), 14, 0.8)
            for k in 0..<7 { let a = Float(k) * 0.9; m.rod(V(-0.03 + cos(a) * 0.05, sin(a) * 0.07, 0.19), V(-0.1 + cos(a) * 0.1, sin(a) * 0.15, 0.32 + 0.03 * sin(a * 3)), 0.032, 0.006, Kit.tone(fern, 0.85 + 0.05 * Float(k % 4))) }
            if isAsleep { m.ball(V(0.33, 0.07, -0.02), 0.055, Mat(color: rgb(0xBFE6F5), stuff: .gloss, shine: 1)) }
        }
    }
}
