import CoreGraphics
import simd

/// Slender and pale, with a crown of ice. She needs no staff: a cold ray leaves both her hands.
enum Frost {
    static let hero = Hero(folk: Folk(name: "frost", box: CGRect(x: -70, y: -62, width: 190, height: 200), build: build, pose: pose, dress: dress), hasFoe: false)
    static let build = Build(hip: 0.48, legs: 0.06, thigh: 0.22, shin: 0.22, thick: 0.045, shoe: V(0.11, 0.06, 0.045), shoulder: V(0, 0.135, 0.3), upper: 0.2, lower: 0.2, head: V(0.03, 0, 0.495), skull: 0.94, size: 1.27)
    static func pose(_ f: Frame) -> Pose {
        var p = Heroes.going(f, V(0.13, 0.25, 0.02), V(0.2, -0.24, 0.24), V(1, 0, 0), stride: 0.14, wide: 0.07)
        guard case .strike(let n) = f else { return p }
        switch n {
        case 0: p.lean = 4; p.hands = [V(0.2, 0.1, 0.14), V(0.2, -0.1, 0.14)]; p.hit = 0.15
        case 1: p.lean = -9; p.hip.x = -0.04; p.nod = -5; p.hands = [V(0.04, 0.3, 0.46), V(0.04, -0.3, 0.46)]; p.hit = 0.35; p.sway = -0.03
        case 2: p.lean = 11; p.hip.x = 0.05; p.hands = [V(0.36, 0.07, 0.27), V(0.36, -0.07, 0.27)]; p.hit = 1; p.sway = 0.14
        case 3: p.lean = 9; p.hip.x = 0.05; p.hands = [V(0.35, 0.09, 0.24), V(0.35, -0.09, 0.24)]; p.hit = 0.7; p.sway = 0.09
        default: p.lean = 3; p.hands = [V(0.24, 0.2, 0.12), V(0.25, -0.2, 0.18)]; p.hit = 0.2
        }
        return p
    }
    /// A crystal from `at` along `d`.
    static func shard(_ m: Model, _ at: V, _ d: V, _ r: Float, _ mat: Mat) { m.rod(at, at + d * 0.45, r * 0.7, r, mat); m.rod(at + d * 0.45, at + d, r, 0.004, mat) }
    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, pale = Mat(color: rgb(0xBFE2F7), stuff: .cloth, shine: 0.25), deep = Mat(color: rgb(0x5E9FD6), stuff: .cloth, shine: 0.2), ice = Mat(color: rgb(0xA8ECFF), stuff: .gloss, shine: 0.9), light = Heroes.glow(0x9CEBFF), white = Mat(color: rgb(0xF4FBFF), stuff: .fur, shine: 0.2), hair = Mat(color: rgb(0xE4F0FA), stuff: .straw, shine: 0.4), skin = Heroes.skin(0xE9CDBE)
        f.legs(pale, sock: pale, shoe: Kit.tone(deep, 0.8))
        f.hips { Heroes.robe(f, pale, hem: white, belt: f.clan, wide: 0.165, low: -0.38); m.box(V(0.15 - p.sway * 0.3, 0, -0.14), V(0.016, 0.04, 0.2), f.clan, r: 0.014) }
        f.chest {
            Heroes.cape(f, deep, wide: 0.2, long: 0.72, top: 0.3)
            m.melt(0.05) { m.ball(V(0, 0, 0.13), V(0.115, 0.13, 0.17), pale); m.ball(V(0, 0, 0.27), V(0.115, 0.15, 0.09), pale) }
            m.melt(0.03, rough: 0.008) { for i in 0..<10 { let a = Float(i) / 10 * 2 * .pi; m.ball(V(cos(a) * 0.125, sin(a) * 0.155, 0.33), 0.056, white) } }
            m.ball(V(0.175, 0, 0.3), V(0.03, 0.035, 0.045), light)
            for i in 0..<2 { let s: Float = i == 0 ? 1 : -1
                f.arm(i, 0.052, sleeve: pale, cuff: deep, skin: skin, palm: 0.06); m.ring(f.mixed(f.elbow(i), f.hand(i), 0.7), 0.05, 0.022, white)
                for k in 0..<2 { shard(m, f.shoulder(i) + V(-0.02, s * 0.01, 0.03), V(-0.04, s * (0.1 + 0.05 * Float(k)), 0.17 - 0.08 * Float(k)), 0.033, ice) } }
            let at = p.hit > 0.5 ? (f.hand(0) + f.hand(1)) / 2 + V(0.07, 0, 0) : f.hand(1) + f.inChest(V(0.02, 0, 0.13)), go = f.inChest(simd_normalize(V(1, 0, -0.16)))
            for k in 0..<6 { let a = Float(k) / 6 * 2 * .pi; m.put(at) { m.rod(.zero, (f.inChest(V(0, cos(a), sin(a)))) * (0.07 + 0.06 * p.hit), 0.016, 0.005, light) } }
            m.ball(at, 0.038 + 0.035 * p.hit, light)
            if p.hit > 0.5 {
                m.rod(at, at + go * 0.95 * p.hit, 0.05 * p.hit, 0.02, light)
                for k in 0..<9 { let t = Float(k) / 9, a = Float(k) * 2.1; shard(m, at + go * (0.1 + t * 0.72 * p.hit) + f.inChest(V(0, cos(a), sin(a))) * 0.055, go * 0.1 + f.inChest(V(0, cos(a), sin(a))) * 0.09, 0.024, ice) }
            }
            m.lamps.append(Lamp(at: m.place(at + V(0.05, 0.08, 0.05)), color: V(0.5, 1.7, 2.8) * (0.4 + p.hit), reach: 0.5 + p.hit * 0.5))
        }
        f.head {
            Heroes.head(f, V(0.168, 0.168, 0.185), skin: skin, brows: Kit.tone(hair, 0.75))
            m.melt(0.04, rough: 0.006) { m.ball(V(-0.05, 0, 0.03), V(0.16, 0.185, 0.185), hair); m.rod(V(-0.13, 0, 0), V(-0.2 - p.sway, 0, -0.46), 0.12, 0.045, hair); for s in [Float(1), -1] { m.rod(V(0.06, s * 0.155, 0.03), V(0.07 - p.sway, s * 0.17, -0.24), 0.045, 0.015, hair) } }
            m.ring(V(-0.01, 0, 0.125), 0.165, 0.022, ice)
            for i in 0..<9 { let a = Float(i) / 9 * 2 * .pi, d = V(cos(a), sin(a), 0); shard(m, d * 0.16 + V(-0.01, 0, 0.12), d * 0.07 + V(0, 0, i % 2 == 0 ? 0.27 : 0.16) * (i == 0 ? 1.25 : 1), 0.034, i % 2 == 0 ? ice : light) }
        }
    }
}

/// A stout old woman under a broad crooked hat, with a broom and a little cauldron.
enum Witch {
    static let hero = Hero(folk: Folk(name: "witch", box: CGRect(x: -88, y: -46, width: 190, height: 190), build: build, pose: pose, dress: dress), hasFoe: true, card: CGRect(x: -100, y: 50, width: 204, height: 184))
    static let build = Build(hip: 0.37, legs: 0.1, thigh: 0.17, shin: 0.17, thick: 0.06, shoe: V(0.14, 0.08, 0.055), shoulder: V(0.01, 0.2, 0.28), upper: 0.19, lower: 0.19, head: V(0.08, 0, 0.45), skull: 1.08, size: 1.25)
    static func pose(_ f: Frame) -> Pose {
        var p = Heroes.going(f, V(0.18, 0.34, 0.12), V(0.08, -0.37, 0.1), V(0.05, -0.15, 1), stride: 0.13); p.lean += 7
        guard case .strike(let n) = f else { return p }
        switch n {
        case 0: p.hip.z = -0.03; p.lean = 13; p.hands[0] = V(0.14, 0.32, 0.08); p.hit = 0.15
        case 1: p.lean = -7; p.turn = 14; p.hands = [V(0.0, 0.36, 0.22), V(0.06, -0.36, 0.2)]; p.hit = 0.35; p.sway = -0.03
        case 2: p.hip = V(0.06, 0, 0); p.lean = 15; p.turn = -16; p.hands = [V(0.33, 0.24, 0.36), V(0.0, -0.37, 0.16)]; p.aim = V(-0.2, -0.3, 1); p.hit = 1; p.sway = 0.12
        case 3: p.hip = V(0.05, 0, -0.02); p.lean = 14; p.turn = -10; p.hands = [V(0.32, 0.26, 0.28), V(0.02, -0.37, 0.14)]; p.hit = 0.7; p.sway = 0.07
        default: p.lean = 9; p.hands[0] = V(0.24, 0.3, 0.18); p.hit = 0.25
        }
        return p
    }
    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, dusk = Mat(color: rgb(0x5A3A6E), stuff: .cloth, shine: 0.12), night = Mat(color: rgb(0x3A2850), stuff: .cloth, shine: 0.12), green = Heroes.glow(0x7DF03A), hair = Mat(color: rgb(0xB9B4B0), stuff: .straw, shine: 0.3), skin = Heroes.skin(0xC98F62), patch = Mat(color: rgb(0xE0A040), stuff: .cloth), iron = Kit.tone(Kit.iron, 0.62)
        f.legs(night, sock: f.plaid, shoe: Kit.tone(Troops.leather, 0.75))
        f.hips { Heroes.robe(f, dusk, hem: f.clan, belt: Kit.rope, wide: 0.265, low: -0.27); for (d, z, c) in [(Float(-20), Float(-0.12), patch), (35, -0.17, f.clan), (150, -0.1, f.clan), (200, -0.17, patch)] { m.put(.zero, z: d) { m.put(V(0.27 - p.sway * 0.4, 0, z), y: -8, x: 12) { m.box(.zero, V(0.022, 0.055, 0.05), c, r: 0.012) } } } }
        f.chest {
            Heroes.cape(f, f.clan, wide: 0.29, long: 0.5, top: 0.3)
            for (y, z, c) in [(Float(0.12), Float(0.06), patch), (-0.1, -0.04, dusk), (-0.02, 0.17, dusk)] { m.put(V(-0.235 - p.sway * 0.8, y, z), y: 10, x: 14) { m.box(.zero, V(0.028, 0.058, 0.055), c, r: 0.012) } }
            m.melt(0.06) { m.ball(V(0.02, 0, 0.11), V(0.215, 0.235, 0.18), dusk); m.ball(V(0, 0, 0.25), V(0.16, 0.21, 0.11), dusk) }
            m.melt(0.02) { m.lathe(V(0.01, 0, 0.25), [SIMD2(0.06, 0.1), SIMD2(0.13, 0.085), SIMD2(0.25, -0.03), SIMD2(0.22, -0.05), SIMD2(0.06, 0.03)], f.clan) }; m.ball(V(0.2, 0, 0.27), V(0.03, 0.042, 0.042), green)
            for i in 0..<2 { f.arm(i, 0.074, sleeve: dusk, cuff: night, skin: skin, palm: 0.076) }
            f.along(f.hand(1), f.inChest(p.aim)) {
                m.rod(V(0, 0, 0.5), V(0.02, 0, -0.2), 0.024, Kit.pale); Heroes.fingers(m, skin)
                m.put(V(0, 0, 0.5)) { m.melt(0.02, rough: 0.01) { m.rod(.zero, V(0, 0, 0.1), 0.045, 0.085, Kit.straw); for k in 0..<7 { let a = Float(k) / 7 * 2 * .pi; m.rod(V(0, 0, 0.06), V(cos(a) * 0.1, sin(a) * 0.07, 0.31), 0.035, 0.018, Kit.tone(Kit.straw, k % 2 == 0 ? 0.8 : 1)) } }; m.ring(V(0, 0, 0.05), 0.058, 0.018, f.clan) }
            }
            // The cauldron hangs from her hand, and boils over when she strikes
            m.put(f.hand(0), y: -p.lean) {
                let c = V(0.02, 0.03, -0.2)
                for s in [Float(1), -1] { m.rod(V(0, 0, 0), c + V(0, s * 0.115, 0.06), 0.014, Kit.gold) }
                m.ball(c, V(0.135, 0.135, 0.115), iron); m.ring(c + V(0, 0, 0.075), 0.11, 0.026, Kit.tone(iron, 1.5)); m.ball(c + V(0, 0, 0.085), V(0.1, 0.1, 0.03), green)
                for (x, y, z) in [(Float(0.04), Float(0.02), Float(0.13)), (-0.03, -0.03, 0.17), (0.0, 0.05, 0.23)] { m.ball(c + V(x, y, z * (1 + p.hit * 0.5)), 0.028 * (1 + p.hit * 0.5), green) }
                m.lamps.append(Lamp(at: m.place(c + V(0.05, 0.05, 0.25)), color: V(1.0, 2.6, 0.4) * (0.5 + p.hit * 1.2), reach: 0.55 + p.hit * 0.5))
                if p.hit > 0.5 { let go = simd_normalize(V(1, 0, 0.15)); Heroes.burst(f, c + V(0.05, 0, 0.12), go, 0.56 * p.hit, 0.085 * p.hit, green, Heroes.glow(0xE6FF9A)); for k in 0..<6 { let a = Float(k) * 1.9; m.put(c + go * (0.2 + 0.07 * Float(k)) + V(0, cos(a), sin(a)) * 0.15 + V(0, 0, 0.1), x: a * 50) { for q in [V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)] { m.rod(-q * 0.04, q * 0.04, 0.01, green) } } } }
            }
        }
        f.head {
            Heroes.head(f, V(0.178, 0.185, 0.172), skin: skin, brows: hair, isCalm: false)
            m.melt(0.03) { m.ball(V(0.2, 0, -0.02), V(0.06, 0.04, 0.042), skin); m.ball(V(0.25, 0, -0.045), 0.03, skin) }
            m.melt(0.04, rough: 0.008) { m.ball(V(-0.06, 0, -0.01), V(0.16, 0.2, 0.18), hair); for s in [Float(1), -1] { m.rod(V(0, s * 0.18, 0), V(-0.02 - p.sway, s * 0.25, -0.2), 0.07, 0.025, hair) } }
            m.put(V(-0.055, 0, 0.125), y: -24, x: 5) {
                m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.2, 0.005), SIMD2(0.39, -0.045), SIMD2(0.4, -0.02), SIMD2(0.2, 0.035), SIMD2(0, 0.035)], night, r: 0.014); m.ring(V(0, 0, -0.032), 0.393, 0.02, dusk)
                m.melt(0.03) { m.rod(V(0, 0, 0.02), V(-0.02, 0, 0.19), 0.185, 0.12, night); m.rod(V(-0.02, 0, 0.19), V(-0.1, 0.05, 0.34), 0.115, 0.07, night); m.rod(V(-0.1, 0.05, 0.34), V(-0.24 - p.sway, 0.14, 0.36), 0.068, 0.018, night) }
                m.ring(V(0, 0, 0.06), 0.182, 0.036, f.clan); m.box(V(0.2, 0, 0.065), V(0.02, 0.045, 0.045), Kit.gold, r: 0.014); m.ball(V(-0.25 - p.sway, 0.145, 0.345), 0.036, green)
                m.put(V(-0.05, 0.11, 0.24), x: 30) { m.box(.zero, V(0.05, 0.02, 0.045), patch, r: 0.012) }
            }
        }
    }
}

/// A lynx in furs: its ears stand out of the hood. A bow as tall as itself.
enum Hunter {
    static let hero = Hero(folk: Folk(name: "hunter", box: CGRect(x: -70, y: -52, width: 190, height: 186), build: build, pose: pose, dress: dress), hasFoe: false)
    static let build = Build(hip: 0.45, legs: 0.09, thigh: 0.22, shin: 0.21, thick: 0.065, shoe: V(0.13, 0.08, 0.055), shoulder: V(0, 0.185, 0.29), upper: 0.2, lower: 0.2, head: V(0.07, 0, 0.47), size: 1.26)
    static func pose(_ f: Frame) -> Pose {
        var p = Heroes.going(f, V(0.17, 0.38, 0.1), V(0.05, -0.32, 0.02), V(0.2, 0.14, 1))
        guard case .strike(let n) = f else { return p }
        p.aim = V(0, 0.12, 1); p.turn = -24
        switch n {
        case 0: p.hands = [V(0.3, 0.27, 0.22), V(0.24, 0.05, 0.25)]
        case 1: p.hip.x = -0.04; p.lean = -4; p.hands = [V(0.33, 0.38, 0.32), V(0.03, -0.13, 0.33)]; p.sway = -0.02
        case 2: p.hip.x = 0.02; p.lean = 3; p.hands = [V(0.33, 0.4, 0.32), V(-0.08, -0.33, 0.34)]; p.hit = 1; p.sway = 0.08
        case 3: p.lean = 4; p.hands = [V(0.31, 0.39, 0.27), V(-0.05, -0.35, 0.24)]; p.hit = 0.5; p.sway = 0.03
        default: p.turn = -10; p.lean = 5; p.hands = [V(0.28, 0.28, 0.18), V(0.0, -0.28, 0.4)]
        }
        return p
    }
    static func arrow(_ m: Model, _ from: V, _ d: V) { m.rod(from, from + d * 0.5, 0.013, Kit.pale); m.rod(from + d * 0.48, from + d * 0.6, 0.032, 0.003, Troops.steel); for s in [Float(1), -1] { m.ball(from + d * 0.05 + V(0, 0, s * 0.022), V(0.045, 0.012, 0.022), Troops.linen) } }
    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, pine = Mat(color: rgb(0x3F6B3A), stuff: .cloth, shine: 0.12), fur = Mat(color: rgb(0xD9A66A), stuff: .fur, shine: 0.15), cream = Mat(color: rgb(0xF7E8CE), stuff: .fur, shine: 0.15), bear = Mat(color: rgb(0x6B4630), stuff: .fur, shine: 0.15), dark = Mat(color: rgb(0x2B1D18), stuff: .fur), leather = Troops.leather
        f.legs(Kit.tone(leather, 0.8), sock: bear, shoe: leather)
        f.hips { m.melt(0.03) { m.lathe(.zero, [SIMD2(0, 0.1), SIMD2(0.155, 0.08), SIMD2(0.215, -0.12), SIMD2(0, -0.12)], pine) }; m.melt(0.03, rough: 0.01) { for i in 0..<12 { let a = Float(i) / 12 * 2 * .pi; m.ball(V(cos(a) * 0.205 - p.sway * 0.3, sin(a) * 0.205, -0.125), 0.045, bear) } }; m.melt(0.02) { m.rod(V(-0.18, 0, 0), V(-0.28 - p.sway, 0, 0.02), 0.05, fur); m.ball(V(-0.3 - p.sway, 0, 0.03), 0.055, dark) } }
        f.chest {
            m.melt(0.05) { m.ball(V(0, 0, 0.14), V(0.155, 0.17, 0.18), pine); m.ball(V(0, 0, 0.26), V(0.145, 0.2, 0.11), pine) }
            m.ring(V(0, 0, 0.055), 0.16, 0.03, f.clan); m.box(V(0.185, 0, 0.055), V(0.016, 0.042, 0.036), Kit.gold, r: 0.012)
            m.melt(0.035, rough: 0.014) { for i in 0..<14 { let a = Float(i) / 14 * 2 * .pi; m.ball(V(cos(a) * 0.16, sin(a) * 0.215, 0.305 - 0.02 * Float(i % 2)), V(0.075, 0.075, 0.075), bear) } }
            // The quiver, full of arrows
            m.put(V(-0.2, -0.06, 0.2), x: 24) { m.rod(V(0, 0, -0.2), V(0, 0, 0.17), 0.062, 0.078, leather); m.ring(V(0, 0, 0.17), 0.076, 0.02, f.clan); m.ring(V(0, 0, -0.1), 0.066, 0.016, Kit.gold)
                for k in 0..<5 { let a = Float(k) * 1.26, o = V(cos(a) * 0.04, sin(a) * 0.04, 0); m.rod(o + V(0, 0, 0.1), o * 1.5 + V(0, 0, 0.36), 0.012, Kit.pale); m.ball(o * 1.5 + V(0, 0, 0.34), V(0.026, 0.026, 0.055), k % 2 == 0 ? f.clan : cream) } }
            for i in 0..<2 { f.arm(i, 0.068, sleeve: pine, cuff: leather, skin: fur, palm: 0.078) }
            let h = f.hand(0), z = simd_normalize(f.inChest(p.aim)), x0 = f.inChest(V(1, 0, 0)), x = simd_normalize(x0 - z * simd_dot(x0, z)), isDrawn = p.hit == 0 && p.turn == -24
            func bow(_ a: Float, _ b: Float) -> V { h + x * a + z * b }
            for s in [Float(1), -1] { m.melt(0.02) { m.rod(h, bow(0.03, s * 0.2), 0.03, 0.03, Kit.oak); m.rod(bow(0.03, s * 0.2), bow(-0.05, s * 0.42), 0.03, 0.024, Kit.oak); m.rod(bow(-0.05, s * 0.42), bow(-0.06, s * 0.56), 0.024, 0.014, Kit.pale) }; m.ring(bow(0.02, s * 0.14), 0.03, 0.014, Kit.gold)
                m.rod(bow(-0.06, s * 0.54), isDrawn ? f.hand(1) : bow(-0.07, 0), 0.007, cream) }
            if isDrawn { arrow(m, f.hand(1), simd_normalize(h - f.hand(1))) } else if p.hit == 1 { arrow(m, h + x * 0.15, x) }
        }
        f.head {
            m.melt(0.04, rough: 0.006) { m.ball(V(0.01, 0, 0), V(0.165, 0.165, 0.165), fur); m.ball(V(0.125, 0, -0.06), V(0.075, 0.095, 0.065), cream); for s in [Float(1), -1] { m.rod(V(0.06, s * 0.13, -0.06), V(0.05, s * 0.2, -0.17), 0.055, 0.012, cream) } }
            f.face(V(0.168, 0.168, 0.165), dark, skin: fur, mouth: false, isCalm: true); m.ball(V(0.2, 0, -0.03), V(0.025, 0.034, 0.022), dark); m.rod(V(0.198, 0, -0.05), V(0.195, 0, -0.085), 0.008, dark)
            m.melt(0.03) { m.ball(V(-0.04, 0, 0.025), V(0.195, 0.205, 0.205), pine); m.rod(V(-0.12, 0, 0.12), V(-0.27 - p.sway, 0, 0.1), 0.09, 0.03, pine); m.ball(V(0.16, 0, -0.035), V(0.14, 0.145, 0.165), pine, cut: true) }
            for s in [Float(1), -1] { m.melt(0.02) { m.rod(V(-0.03, s * 0.12, 0.15), V(-0.04, s * 0.185, 0.33), 0.07, 0.016, fur) }; m.rod(V(0.015, s * 0.125, 0.18), V(-0.015, s * 0.175, 0.29), 0.04, 0.01, cream); m.rod(V(-0.04, s * 0.183, 0.32), V(-0.055, s * 0.21, 0.42), 0.016, 0.006, dark) }
        }
    }
}

/// A boy in a bright coat with a whistle and a rope; his fox goes with him.
enum Tamer {
    static let hero = Hero(folk: Folk(name: "tamer", box: CGRect(x: -84, y: -56, width: 200, height: 184), build: build, pose: pose, dress: dress), hasFoe: false, card: CGRect(x: -96, y: 50, width: 200, height: 184), beside: fox)
    static let build = Build(hip: 0.41, legs: 0.08, thigh: 0.19, shin: 0.19, thick: 0.058, shoe: V(0.13, 0.08, 0.056), shoulder: V(0, 0.155, 0.27), upper: 0.18, lower: 0.18, head: V(0.03, 0, 0.47), skull: 1.06, size: 1.2)
    static func pose(_ f: Frame) -> Pose {
        var p = Heroes.going(f, V(0.13, 0.27, 0.05), V(0.14, -0.28, 0.1), V(1, 0, 0), stride: 0.18)
        guard case .strike(let n) = f else { return p }
        switch n {
        case 0: p.turn = -12; p.hands = [V(0.16, 0.1, 0.36), V(0.02, -0.3, 0.3)]
        case 1: p.turn = -26; p.lean = -7; p.hands = [V(0.17, 0.07, 0.4), V(-0.05, -0.24, 0.52)]; p.hit = 0.3
        case 2: p.hip.x = 0.06; p.turn = 20; p.lean = 13; p.hands = [V(0.02, 0.3, 0.16), V(0.35, -0.1, 0.3)]; p.hit = 1; p.sway = 0.1
        case 3: p.hip.x = 0.06; p.turn = 22; p.lean = 14; p.hands = [V(0.0, 0.3, 0.13), V(0.34, -0.08, 0.2)]; p.hit = 0.7; p.sway = 0.05
        default: p.lean = 5; p.hands = [V(0.1, 0.27, 0.08), V(0.22, -0.24, 0.14)]; p.hit = 0.2
        }
        return p
    }
    /// It sits by his left foot, trots with him and leaps at the blow.
    static func fox(_ f: Figure) {
        let m = f.m, p = f.p, leap = p.hit > 0.5 ? p.hit : 0, coat = Mat(color: rgb(0xF0782A), stuff: .fur, shine: 0.2), cream = Mat(color: rgb(0xFFF1DC), stuff: .fur, shine: 0.2), dark = Mat(color: rgb(0x3A221C), stuff: .fur)
        m.put(V(0.1 + leap * 0.28, 0.43, leap * 0.16), z: -8, y: leap * -14) {
            m.melt(0.035) { m.rod(V(-0.12, 0, 0.17), V(0.09, 0, 0.2), 0.085, 0.085, coat); m.ball(V(0.13, 0, 0.19), V(0.06, 0.07, 0.085), cream)
                for (i, x) in [Float(-0.13), 0.1].enumerated() { for s in [Float(1), -1] { let step = p.feet[(i + (s > 0 ? 0 : 1)) % 2].x * 0.4 + leap * (i == 0 ? -0.1 : 0.12); m.rod(V(x, s * 0.05, 0.14), V(x + step, s * 0.055, 0.03), 0.034, 0.028, dark) } } }
            m.melt(0.04, rough: 0.008) { m.rod(V(-0.18, 0, 0.19), V(-0.32, 0.02, 0.29), 0.045, 0.085, coat); m.ball(V(-0.36, 0.02, 0.37), V(0.065, 0.065, 0.085), cream) }
            m.ring(V(0.13, 0, 0.27), 0.066, 0.024, f.clan)
            m.put(V(0.16, 0, 0.35), y: leap * 12) {
                m.melt(0.03) { m.ball(.zero, V(0.11, 0.125, 0.1), coat); m.rod(V(0.06, 0, -0.03), V(0.17, 0, -0.045), 0.055, 0.022, cream) }; m.ball(V(0.19, 0, -0.035), 0.022, dark)
                for s in [Float(1), -1] { m.ball(V(0.095, s * 0.055, 0.015), V(0.018, 0.022, 0.028), dark); m.melt(0.01) { m.rod(V(-0.02, s * 0.075, 0.06), V(-0.03, s * 0.13, 0.23), 0.052, 0.01, coat) }; m.rod(V(0.01, s * 0.08, 0.09), V(-0.005, s * 0.122, 0.19), 0.028, 0.006, cream) }
            }
        }
    }
    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, coat = Mat(color: rgb(0xFFC01F), stuff: .cloth, shine: 0.15), red = Mat(color: rgb(0xD9447A), stuff: .cloth, shine: 0.12), blue = Mat(color: rgb(0x35508C), stuff: .cloth), hair = Mat(color: rgb(0x2E1B18), stuff: .straw, shine: 0.3), skin = Heroes.skin(0xA9693F), gold = Kit.gold, rope = Kit.rope
        f.legs(blue, sock: blue, shoe: Troops.leather)
        f.hips { m.melt(0.03) { m.lathe(V(-p.sway * 0.3, 0, 0), [SIMD2(0, 0.1), SIMD2(0.14, 0.08), SIMD2(0.225, -0.16), SIMD2(0, -0.16)], coat); m.box(V(0.22, 0, -0.12), V(0.12, 0.05, 0.14), coat, r: 0.02, cut: true) }; m.ring(V(-p.sway * 0.3, 0, -0.155), 0.222, 0.026, red) }
        f.chest {
            m.melt(0.05) { m.ball(V(0, 0, 0.13), V(0.135, 0.15, 0.17), coat); m.ball(V(0, 0, 0.24), V(0.125, 0.17, 0.1), coat) }
            m.ring(V(0, 0, 0.05), 0.145, 0.028, Troops.leather); m.rod(V(0.14, 0, 0.08), V(0.125, 0, 0.25), 0.022, red); for z in [Float(0.1), 0.17, 0.24] { m.ball(V(0.15, -0.045, z), 0.02, gold) }
            m.melt(0.03) { for i in 0..<10 { let a = Float(i) / 10 * 2 * .pi; m.ball(V(cos(a) * 0.115, sin(a) * 0.135, 0.33), V(0.05, 0.05, 0.045), f.clan) }; m.rod(V(-0.1, 0.05, 0.32), V(-0.24 - p.sway * 2, 0.08, 0.14), 0.05, 0.035, f.clan) }
            for i in 0..<2 { f.arm(i, 0.066, sleeve: coat, cuff: red, skin: skin, palm: 0.074) }
            // The whistle: on its string, or at his mouth
            let w = f.hand(0) + V(0.02, -0.02, 0.09); m.rod(w + V(-0.03, 0, 0), w + V(0.05, 0, 0.01), 0.022, gold); m.ball(w + V(-0.03, 0, -0.012), 0.036, gold); m.rod(w, V(0.14, 0.05, 0.32), 0.008, red)
            let h = f.hand(1)
            if p.hit > 0.5 { let q = (0...6).map { k in let t = Float(k) / 6; return h + f.inChest(V(t * 0.72 * p.hit, -0.05 * t, 0.16 * sin(t * .pi) - 0.1 * t)) }; m.melt(0.01) { for k in 0..<6 { m.rod(q[k], q[k + 1], 0.02, rope) } }; m.put(q[6] + V(0.12, 0, 0), y: 25) { m.ring(.zero, 0.13, 0.02, rope) } }
            else if p.hit == 0.3 { m.rod(h, h + f.inChest(V(0, 0, 0.2)), 0.02, rope); m.put(h + f.inChest(V(0, 0, 0.2)), y: 12) { m.ring(.zero, 0.24, 0.02, rope) } }
            else { for k in 0..<3 { m.put(h + V(0, 0, -0.1), y: 90 + Float(k - 1) * 9, x: 78) { m.ring(V(0, 0, Float(k - 1) * 0.028), 0.1 + 0.012 * Float(k), 0.018, Kit.tone(rope, 0.9 + 0.1 * Float(k))) } } }
        }
        f.head {
            Heroes.head(f, V(0.178, 0.182, 0.178), skin: skin, brows: hair, isCalm: false)
            m.melt(0.03, rough: 0.012) { for i in 0..<22 { let z = 1 - Float(i) / 21 * 1.25, a = Float(i) * 2.4, r = max(0, 1 - z * z).squareRoot(), d = V(cos(a) * r, sin(a) * r, z); if d.x < 0.55 || d.z > 0.72 { m.ball(V(-0.045, 0, 0.05) + d * V(0.18, 0.2, 0.19), 0.075, hair) } } }
            m.put(V(-0.01, 0, 0.1), y: -10) { m.ring(.zero, 0.19, 0.03, red) }
        }
    }
}
