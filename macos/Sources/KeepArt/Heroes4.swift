import CoreGraphics
import simd

/// A tall old man in pale violet who keeps the spirits company. His lantern is a skull with a kind smile.
enum Necromancer {
    static let hero = Hero(folk: Folk(name: "necromancer", box: CGRect(x: -74, y: -60, width: 200, height: 214), build: build, pose: pose, dress: dress), hasFoe: false, card: CGRect(x: -96, y: 74, width: 216, height: 198))
    static let build = Build(hip: 0.53, legs: 0.06, thigh: 0.24, shin: 0.24, thick: 0.045, shoe: V(0.12, 0.06, 0.045), shoulder: V(0, 0.145, 0.33), upper: 0.21, lower: 0.21, head: V(0.07, 0, 0.53), skull: 0.95, size: 1.27)
    static func pose(_ f: Frame) -> Pose {
        var p = Heroes.going(f, V(0.14, 0.24, 0.06), V(0.2, -0.28, 0.16), V(0.04, -0.1, 1), stride: 0.13, wide: 0.07)
        guard case .strike(let n) = f else { return p }
        switch n {
        case 0: p.lean = 5; p.hands[0] = V(0.18, 0.2, 0.16); p.hit = 0.15
        case 1: p.lean = -8; p.hip.x = -0.03; p.hands = [V(0.06, 0.32, 0.42), V(0.1, -0.28, 0.3)]; p.sway = -0.03; p.hit = 0.35
        case 2: p.lean = 12; p.hip.x = 0.05; p.hands = [V(0.36, 0.16, 0.34), V(0.27, -0.26, 0.28)]; p.aim = V(0.3, -0.1, 1); p.sway = 0.13; p.hit = 1
        case 3: p.lean = 10; p.hip.x = 0.05; p.hands = [V(0.35, 0.18, 0.28), V(0.26, -0.27, 0.24)]; p.aim = V(0.25, -0.1, 1); p.sway = 0.08; p.hit = 0.7
        default: p.lean = 5; p.hands[0] = V(0.22, 0.24, 0.14); p.hit = 0.25
        }
        return p
    }
    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, pale = Mat(color: rgb(0xC3AEEA), stuff: .cloth, shine: 0.15), deep = Mat(color: rgb(0x6A54A0), stuff: .cloth, shine: 0.15), bone = Mat(color: rgb(0xFBF3DE), stuff: .gloss, shine: 0.25), blue = Heroes.glow(0x58B8FF), ice = Heroes.glow(0xD2F2FF), skin = Heroes.skin(0xDDD0D2), hair = Mat(color: rgb(0xF2F0F6), stuff: .straw, shine: 0.3), ink = Mat(color: rgb(0x2A2440), stuff: .gloss, shine: 0.6)
        f.legs(deep, sock: deep, shoe: ink)
        f.hips { Heroes.robe(f, pale, hem: deep, belt: f.clan, wide: 0.18, low: -0.43); m.box(V(0.155 - p.sway * 0.3, 0, -0.18), V(0.016, 0.042, 0.2), deep, r: 0.014); for z in [Float(-0.1), -0.2, -0.3] { m.ball(V(0.172 - p.sway * 0.3, 0, z), V(0.014, 0.022, 0.022), Kit.gold) } }
        f.chest {
            Heroes.cape(f, deep, wide: 0.21, long: 0.6, top: 0.33); Heroes.trunk(f, pale, 0.12, 0.15)
            m.melt(0.02) { m.lathe(V(0, 0, 0.29), [SIMD2(0.05, 0.1), SIMD2(0.11, 0.085), SIMD2(0.215, -0.05), SIMD2(0.185, -0.07), SIMD2(0.05, 0.03)], deep) }; m.ring(V(0, 0, 0.235), 0.208, 0.016, Kit.gold); m.ball(V(0.16, 0, 0.31), V(0.024, 0.034, 0.034), blue)
            for i in 0..<2 { let e = f.elbow(i), h = f.hand(i)
                m.melt(0.03) { m.rod(f.shoulder(i), e, 0.056, pale); m.rod(e, f.mixed(e, h, 0.78), 0.056, 0.085, pale); m.rod(f.mixed(e, h, 0.6), f.mixed(e, h, 0.5) + f.inChest(V(-0.04, 0, -0.17)), 0.06, 0.02, pale) }; m.ball(f.mixed(e, h, 0.82), 0.072, deep); m.ball(h, 0.06, skin) }
            // The crook, and the lantern that hangs from it
            let d = simd_normalize(f.inChest(p.aim)), x = simd_normalize(f.inChest(V(1, 0.1, 0)) - d * simd_dot(f.inChest(V(1, 0.1, 0)), d)), h = f.hand(1)
            func at(_ a: Float, _ b: Float) -> V { h + x * a + d * b }
            m.melt(0.015) { m.rod(at(0, -0.62), at(0, 0.44), 0.024, 0.026, ink); let q = [at(0, 0.44), at(0.03, 0.54), at(0.1, 0.59), at(0.18, 0.57), at(0.21, 0.5)]; for k in 0..<4 { m.rod(q[k], q[k + 1], 0.026 - 0.003 * Float(k), ink) } }
            for z in [Float(-0.1), 0.14, 0.42] { m.ball(at(0, z), 0.034, Kit.gold) }; f.along(h, d) { Heroes.fingers(m, skin) }
            m.put(at(0.21, 0.5), y: -p.lean) {
                m.rod(.zero, V(0, 0, -0.07), 0.01, Kit.gold); m.ring(V(0, 0, -0.07), 0.05, 0.014, Kit.gold)
                m.put(V(0, 0, -0.17), z: 20) {
                    m.melt(0.025) { m.ball(.zero, V(0.105, 0.108, 0.1), bone); m.box(V(0.03, 0, -0.095), V(0.062, 0.066, 0.045), bone, r: 0.03); for s in [Float(1), -1] { m.ball(V(0.1, s * 0.047, -0.005), V(0.05, 0.034, 0.038), bone, cut: true) } }
                    for s in [Float(1), -1] { m.ball(V(0.072, s * 0.047, -0.005), V(0.03, 0.034, 0.038), blue); m.ball(V(0.1, s * 0.045, 0), 0.014, ice) }
                    m.ball(V(0.104, 0, -0.05), V(0.012, 0.012, 0.016), ink); for (y, z) in [(Float(-0.042), Float(-0.088)), (-0.015, -0.1), (0.015, -0.1), (0.042, -0.088)] { m.ball(V(0.09, y, z), V(0.012, 0.012, 0.018), blue) }
                }
                m.melt(0.02) { m.ball(V(0, 0, -0.05), 0.036 + 0.02 * p.hit, blue); m.rod(V(0, 0, -0.04), V(-p.sway * 0.5, 0, 0.05 + 0.06 * p.hit), 0.028, 0.005, blue) }
                m.lamps.append(Lamp(at: m.place(V(0.1, 0.1, -0.1)), color: V(0.4, 1.4, 3.0) * (0.6 + p.hit), reach: 0.6 + p.hit * 0.5))
            }
            // Little spirits fly out, all eyes and no harm
            if p.hit > 0.5 { let go = f.inChest(simd_normalize(V(1, 0, -0.2))), up = f.inChest(V(0, 0, 1)), left = f.inChest(V(0, 1, 0))
                for (t, y, z) in [(Float(0.5), Float(0.02), Float(0.02)), (0.33, 0.14, 0.14), (0.28, -0.12, -0.1)] { let c = (f.hand(0) + go * t * p.hit) + left * y + up * z, r: Float = t > 0.4 ? 0.085 : 0.06
                    m.melt(0.03) { m.ball(c, r, t > 0.4 ? ice : blue); m.rod(c, c - go * r * 2.1 + up * r * 0.5, r * 0.85, r * 0.35, blue); m.rod(c - go * r * 2.1 + up * r * 0.5, c - go * r * 3.6, r * 0.35, 0.004, blue) }
                    for s in [Float(1), -1] { m.ball(c + go * r * 0.82 + left * s * r * 0.4 + up * r * 0.3, V(0.012, 0.012, 0.02) * (r / 0.06), ink) } } }
            else { m.ball(f.hand(0) + f.inChest(V(0.04, 0.02, 0.09)), 0.026 + 0.03 * p.hit, blue) }
        }
        f.head {
            Heroes.head(f, V(0.162, 0.16, 0.19), skin: skin, brows: hair, ears: false)
            m.melt(0.025, rough: 0.005) { for s in [Float(1), -1] { m.rod(V(0.17, s * 0.012, -0.07), V(0.14, s * 0.1, -0.16), 0.026, 0.008, hair); m.rod(V(0.05, s * 0.14, 0.02), V(0.07 - p.sway, s * 0.15, -0.28), 0.045, 0.012, hair) }; m.rod(V(0.13, 0, -0.16), V(0.14 - p.sway, 0, -0.34), 0.045, 0.008, hair) }
            m.melt(0.03) { m.ball(V(-0.05, 0, 0.03), V(0.18, 0.195, 0.215), deep); m.rod(V(-0.08, 0, 0.15), V(-0.2 - p.sway, 0, 0.32), 0.12, 0.022, deep); m.ball(V(0.16, 0, -0.03), V(0.16, 0.145, 0.19), deep, cut: true) }
            m.ball(V(0.1, 0, 0.215), V(0.024, 0.03, 0.03), blue)
        }
    }
}

/// A young drummer in a coat of two colours. Her talking drum speaks, and the notes strike.
enum Bard {
    static let hero = Hero(folk: Folk(name: "bard", box: CGRect(x: -84, y: -52, width: 200, height: 190), build: build, pose: pose, dress: dress), hasFoe: false, card: CGRect(x: -100, y: 50, width: 210, height: 193))
    static let build = Build(hip: 0.4, legs: 0.09, thigh: 0.19, shin: 0.18, thick: 0.066, shoe: V(0.13, 0.078, 0.055), shoulder: V(0, 0.175, 0.28), upper: 0.18, lower: 0.18, head: V(0.03, 0, 0.48), skull: 1.04, size: 1.22)
    static func pose(_ f: Frame) -> Pose {
        var p = Heroes.going(f, V(0.2, 0.27, 0.14), V(0.2, -0.24, 0.16), V(0.6, 0.5, 0.5))
        guard case .strike(let n) = f else { return p }
        switch n {
        case 0: p.turn = -8; p.hands[1] = V(0.14, -0.28, 0.26); p.aim = V(0.3, 0.2, 1)
        case 1: p.turn = -16; p.lean = -7; p.hands[1] = V(0.08, -0.3, 0.46); p.aim = V(-0.1, 0.1, 1); p.sway = -0.03; p.hit = 0.25
        case 2: p.turn = 12; p.lean = 10; p.hip = V(0.04, 0, -0.03); p.hands = [V(0.22, 0.27, 0.16), V(0.28, -0.06, 0.2)]; p.aim = V(0.4, 0.9, 0.05); p.sway = 0.12; p.hit = 1
        case 3: p.turn = 8; p.lean = 8; p.hip.x = 0.03; p.hands[1] = V(0.26, -0.12, 0.26); p.aim = V(0.5, 0.7, 0.5); p.sway = 0.07; p.hit = 0.8
        default: p.lean = 4; p.hit = 0.35
        }
        return p
    }
    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, orange = Mat(color: rgb(0xF2703A), stuff: .cloth, shine: 0.15), blue = Mat(color: rgb(0x3557B8), stuff: .cloth, shine: 0.15), cream = Mat(color: rgb(0xFFF1D6), stuff: .cloth), skin = Heroes.skin(0x8F5636), hair = Mat(color: rgb(0x2A1815), stuff: .straw, shine: 0.3), gold = Kit.gold, leather = Troops.leather
        f.legs(blue, sock: cream, shoe: leather)
        f.hips { m.melt(0.03) { for s in [Float(1), -1] { m.ball(V(0, s * 0.09, -0.08), V(0.14, 0.12, 0.13), s > 0 ? blue : orange) }; m.ball(.zero, V(0.165, 0.18, 0.1), blue) }
            for i in 0..<10 { let a = Float(i) * 36; m.put(.zero, z: a) { m.put(V(0.19 - p.sway * 0.2, 0, -0.03), y: -20) { m.box(.zero, V(0.018, 0.054, 0.065), i % 2 == 0 ? orange : blue, r: 0.014) } } } }
        f.chest {
            // Half of the doublet in each colour
            m.melt(0.008) { for s in [Float(1), -1] { m.ball(V(0, s * 0.045, 0.13), V(0.155, 0.13, 0.17), s > 0 ? orange : blue); m.ball(V(0, s * 0.07, 0.25), V(0.14, 0.125, 0.1), s > 0 ? orange : blue) } }
            m.ring(V(0, 0, 0.03), 0.165, 0.03, f.clan); for z in [Float(0.09), 0.16, 0.23] { m.ball(V(0.157, 0, z), 0.02, gold) }
            m.melt(0.015) { for i in 0..<12 { let a = Float(i) * .pi / 6; m.ball(V(cos(a) * 0.115, sin(a) * 0.13, 0.335), V(0.05, 0.05, 0.032), cream) } }
            for i in 0..<2 { let s: Float = i == 0 ? 1 : -1; f.arm(i, 0.058, sleeve: cream, cuff: i == 0 ? orange : blue, skin: skin, palm: 0.07); m.ball(f.shoulder(i) + V(0, s * 0.02, -0.01), V(0.09, 0.085, 0.095), i == 0 ? blue : orange); m.ring(f.mixed(f.elbow(i), f.hand(i), 0.6), 0.054, 0.02, gold) }
            // The drum under her arm: two skins, a narrow waist and its cords
            let c = f.hand(0) + V(0.03, -0.06, -0.07); m.rod(V(-0.08, -0.13, 0.33), V(0.1, 0.08, 0.16), 0.018, leather); m.rod(V(0.1, 0.08, 0.16), c, 0.018, leather)
            m.put(c, z: -42) { m.put(.zero, y: 90) {
                m.lathe(.zero, [SIMD2(0, -0.17), SIMD2(0.11, -0.17), SIMD2(0.05, -0.03), SIMD2(0.05, 0.03), SIMD2(0.11, 0.17), SIMD2(0, 0.17)], Kit.wood); for s in [Float(1), -1] { m.ball(V(0, 0, s * 0.18), V(0.112, 0.112, 0.022), cream); m.ring(V(0, 0, s * 0.165), 0.122, 0.018, s > 0 ? f.clan : gold) }
                for k in 0..<12 { let a = Float(k) * .pi / 6, d = V(cos(a), sin(a), 0); for s in [Float(1), -1] { m.rod(d * 0.122 + V(0, 0, s * 0.155), d * 0.085, 0.0085, cream) } }; m.ring(.zero, 0.085, 0.014, f.clan)
            } }
            f.along(f.hand(1), f.inChest(p.aim)) { m.melt(0.01) { m.rod(V(0, 0, -0.07), V(0, 0, 0.17), 0.018, Kit.pale); m.rod(V(0, 0, 0.17), V(0.07, 0, 0.22), 0.018, 0.022, Kit.pale) }; m.ball(V(0.085, 0, 0.22), 0.03, cream); Heroes.fingers(m, skin) }
            if p.hit > 0.3 { let eye = simd_normalize(f.inChest(f.eye) * V(1, 1, 0.2)), up = f.inChest(V(0, 0, 1)), across = simd_normalize(simd_cross(up, eye))
                for (k, q) in [V(0.34, 0.12, 0.3), V(0.55, -0.06, 0.44), V(0.62, 0.14, 0.14), V(0.84, 0.02, 0.3)].enumerated() where k < (p.hit > 0.5 ? 4 : 2) {
                    let n = f.inChest(V(q.x * (0.55 + 0.45 * p.hit), q.y, q.z)) + V(0.05, 0, 0), s: Float = 1.15, mat = Heroes.glow([0xFFD23E, 0x3EE6D2, 0xFF7AB8, 0xFFD23E][k])
                    m.ball(n, 0.046 * s, mat); m.rod(n + across * 0.036 * s, n + across * 0.036 * s + up * 0.17 * s, 0.013 * s, mat); m.rod(n + (across * 0.036 + up * 0.17) * s, n + (across * 0.115 + up * 0.12) * s, 0.022 * s, 0.01 * s, mat)
                }
                m.lamps.append(Lamp(at: m.place(f.inChest(V(0.5, 0.1, 0.3))), color: V(2.2, 1.6, 0.8) * p.hit * 0.7, reach: 0.8))
            }
        }
        f.head {
            Heroes.head(f, V(0.178, 0.18, 0.175), skin: skin, brows: hair, isCalm: false)
            m.melt(0.03, rough: 0.01) { m.ball(V(-0.05, 0, 0.02), V(0.155, 0.185, 0.17), hair); for s in [Float(1), -1] { for k in 0..<5 { let a = Float(k) * 1.26; m.ball(V(-0.06 + cos(a) * 0.045, s * 0.225, -0.05 + sin(a) * 0.045), 0.062, hair) } } }
            for s in [Float(1), -1] { m.ring(V(0.05, s * 0.19, -0.11), 0.026, 0.009, gold) }
            m.put(V(-0.04, 0, 0.14), y: -12, x: 10) { m.melt(0.03) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.2, 0), SIMD2(0.225, 0.045), SIMD2(0.15, 0.1), SIMD2(0, 0.11)], blue); m.ball(V(-0.05, -0.09, 0.07), V(0.15, 0.14, 0.07), blue) }; m.ring(V(0, 0, 0.005), 0.198, 0.027, orange); m.ball(V(0.13, 0.155, 0.02), 0.034, gold)
                // The feather sweeps back
                m.melt(0.02) { for k in 0..<13 { let t = Float(k) / 12; m.ball(V(0.12 - 0.44 * t - p.sway * t, 0.17 + 0.05 * t, 0.06 + 0.25 * sin(t * 2.3)), V(0.085, 0.026, 0.085) * (1.1 - 1.1 * abs(t - 0.45)), k > 9 ? gold : f.clan) } } }
        }
    }
}

/// A dwarf as broad as he is high: two braids in his beard, goggles, and a hammer straight from the fire.
enum Smith {
    static let hero = Hero(folk: Folk(name: "smith", box: CGRect(x: -80, y: -52, width: 190, height: 160), build: build, pose: pose, dress: dress), hasFoe: false, card: CGRect(x: -104, y: 8, width: 232, height: 213))
    static let build = Build(hip: 0.27, legs: 0.12, thigh: 0.13, shin: 0.12, thick: 0.085, shoe: V(0.15, 0.1, 0.066), shoulder: V(0, 0.25, 0.26), upper: 0.18, lower: 0.18, head: V(0.07, 0, 0.42), skull: 1.14, size: 1.24)
    static func pose(_ f: Frame) -> Pose {
        var p = Heroes.going(f, V(0.13, 0.37, 0.05), V(0.17, -0.39, 0.1), V(0.3, -0.25, 1), stride: 0.12, wide: 0.13)
        guard case .strike(let n) = f else { return p }
        switch n {
        case 0: p.turn = -14; p.hands[1] = V(0.04, -0.38, 0.28); p.aim = V(-0.1, -0.3, 1)
        case 1: p.turn = -26; p.lean = -10; p.hip.x = -0.03; p.hands[1] = V(-0.02, -0.32, 0.54); p.aim = V(-0.6, -0.2, 1); p.sway = -0.03; p.hit = 0.2
        case 2: p.turn = 20; p.lean = 18; p.hip = V(0.06, 0, -0.02); p.hands = [V(0.04, 0.38, 0.16), V(0.33, -0.18, 0.24)]; p.aim = V(1, 0.1, 0.0); p.sway = 0.1; p.hit = 1
        case 3: p.turn = 24; p.lean = 20; p.hip = V(0.06, 0, -0.03); p.hands = [V(0.02, 0.38, 0.16), V(0.32, -0.15, 0.16)]; p.aim = V(1, 0.15, -0.3); p.sway = 0.06; p.hit = 0.7
        default: p.turn = 6; p.lean = 8; p.hands[1] = V(0.24, -0.34, 0.12); p.aim = V(0.7, -0.1, 0.7); p.hit = 0.1
        }
        return p
    }
    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, apron = Mat(color: rgb(0x8C4F2C), stuff: .cloth, shine: 0.3), ginger = Mat(color: rgb(0xE2762A), stuff: .straw, shine: 0.3), skin = Heroes.skin(0xE8A07A), dark = Mat(color: rgb(0x4A4450), stuff: .cloth), iron = Kit.tone(Kit.iron, 0.75), hot = Heroes.glow(0xFF7A1E), core = Heroes.glow(0xFFD86A), glass = Mat(color: rgb(0x8FE3F2), stuff: .gloss, shine: 1), brass = Kit.gold
        f.legs(dark, sock: dark, shoe: Kit.tone(Troops.leather, 0.7))
        f.hips { m.ball(V(0, 0, 0.0), V(0.215, 0.245, 0.12), dark); m.ring(V(0, 0, 0.055), 0.222, 0.034, Kit.tone(apron, 0.6)); m.put(V(0.215, 0, 0.05), y: -4 + p.sway * 50) { m.box(V(0, 0, -0.115), V(0.022, 0.16, 0.13), apron, r: 0.018); m.box(V(0.02, 0.07, -0.1), V(0.014, 0.055, 0.045), Kit.tone(apron, 1.25), r: 0.012); m.rod(V(0.035, 0.085, -0.1), V(0.035, 0.085, 0.01), 0.011, Troops.steel) } }
        f.chest {
            m.melt(0.05) { m.ball(V(0, 0, 0.13), V(0.215, 0.24, 0.18), f.clan); m.ball(V(0, 0, 0.24), V(0.17, 0.25, 0.11), f.clan) }
            m.melt(0.012) { m.ball(V(0.03, 0, 0.11), V(0.205, 0.18, 0.19), apron) }; for s in [Float(1), -1] { m.rod(V(0.15, s * 0.11, 0.25), V(-0.02, s * 0.13, 0.355), 0.024, apron); m.rod(V(-0.02, s * 0.13, 0.355), V(-0.225, -s * 0.06, 0.1), 0.024, apron); m.ball(V(0.17, s * 0.11, 0.23), 0.024, brass) }
            for i in 0..<2 { let e = f.elbow(i), h = f.hand(i); m.melt(0.03) { m.rod(f.shoulder(i), e, 0.088, 0.078, skin); m.rod(e, h, 0.08, 0.07, skin); m.ball(h, 0.09, skin) }; m.ball(f.shoulder(i), V(0.11, 0.1, 0.1), f.clan); m.rod(f.mixed(e, h, 0.4), f.mixed(e, h, 0.72), 0.088, 0.092, Kit.tone(apron, 0.7)); m.ring(f.mixed(e, h, 0.56), 0.085, 0.014, brass) }
            f.along(f.hand(1), f.inChest(p.aim)) {
                m.rod(V(0, 0, -0.14), V(0, 0, 0.3), 0.03, Kit.oak); m.ring(V(0, 0, -0.12), 0.034, 0.014, brass); m.box(V(0, 0, 0.35), V(0.085, 0.085, 0.08), iron, r: 0.02)
                for s in [Float(1), -1] { m.box(V(s * 0.12, 0, 0.35), V(0.055, 0.1, 0.095), hot, r: 0.024); m.box(V(s * 0.168, 0, 0.35), V(0.014, 0.075, 0.07), core, r: 0.01) }; m.ball(V(0, 0.082, 0.35), V(0.03, 0.012, 0.045), core)
                if p.hit > 0.5 { for k in 0..<12 { let a = Float(k) * 0.52, r: Float = k % 2 == 0 ? 0.42 : 0.3; m.rod(V(cos(a) * 0.2, 0.05, 0.35 + sin(a) * 0.18), V(cos(a) * r, 0.05, 0.35 + sin(a) * r) * V(p.hit, 1, 1), 0.022, 0.004, k % 3 == 0 ? core : hot); m.ball(V(cos(a + 0.25) * 0.4, 0.06, 0.35 + sin(a + 0.25) * 0.4), 0.014, core) } }
                m.lamps.append(Lamp(at: m.place(V(0, 0.16, 0.38)), color: V(3.0, 1.2, 0.3) * (0.5 + p.hit), reach: 0.55 + p.hit * 0.4)); Heroes.fingers(m, skin)
            }
        }
        f.head {
            Heroes.head(f, V(0.175, 0.18, 0.165), skin: skin, brows: ginger, isCalm: false)
            m.melt(0.03, rough: 0.008) { for s in [Float(1), -1] { m.rod(V(0.02, s * 0.165, 0.0), V(0.08, s * 0.13, -0.13), 0.05, 0.07, ginger); m.rod(V(0.185, s * 0.012, -0.065), V(0.17, s * 0.13, -0.1), 0.036, 0.012, ginger) }; m.ball(V(0.1, 0, -0.17), V(0.11, 0.13, 0.075), ginger); m.ball(V(-0.05, 0, 0.0), V(0.155, 0.19, 0.15), ginger) }
            for s in [Float(1), -1] { m.melt(0.01) { for k in 0..<4 { m.ball(V(0.15 - p.sway * 0.2 * Float(k), s * (0.06 + 0.01 * Float(k % 2)), -0.22 - 0.052 * Float(k)), V(0.046, 0.046, 0.038) * (1 - 0.07 * Float(k)), ginger) } }; m.ring(V(0.15 - p.sway * 0.7, s * 0.062, -0.4), 0.03, 0.014, brass); m.ball(V(0.15 - p.sway * 0.8, s * 0.062, -0.435), 0.034, ginger) }
            // A bald crown; the goggles are pushed up on it
            m.ball(V(-0.015, 0, 0.06), V(0.16, 0.165, 0.135), skin); m.put(V(-0.005, 0, 0.085), y: -16) { m.ring(.zero, 0.172, 0.024, Kit.tone(apron, 0.55)); for s in [Float(1), -1] { m.put(V(0.165, s * 0.075, 0.015), z: s * 20, y: 72) { m.rod(V(0, 0, -0.02), V(0, 0, 0.022), 0.058, brass); m.ball(V(0, 0, 0.055), V(0.045, 0.045, 0.034), glass) } } }
        }
    }
}
