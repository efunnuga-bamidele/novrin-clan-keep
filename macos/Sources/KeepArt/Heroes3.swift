import CoreGraphics
import simd

extension Heroes {
    /// A flat leaf round the body: `a` degrees round z, its tip down and out.
    static func leaf(_ m: Model, _ at: V, _ a: Float, _ tilt: Float, _ s: Float, _ mat: Mat) { m.put(at, z: a, y: tilt) { m.ball(.zero, V(0.02, 0.055, 0.085) * s, mat) } }
    static func trunk(_ f: Figure, _ mat: Mat, _ x: Float, _ y: Float) { f.m.melt(0.05) { f.m.ball(V(0, 0, 0.13), V(x, y * 0.86, 0.18), mat); f.m.ball(V(0, 0, 0.26), V(x * 0.95, y, 0.1), mat) } }
}

/// A stag of the old wood in leaves and bark. Roots rise where he points his staff.
enum Druid {
    static let hero = Hero(folk: Folk(name: "druid", box: CGRect(x: -80, y: -66, width: 200, height: 220), build: build, pose: pose, dress: dress), hasFoe: false, card: CGRect(x: -106, y: 62, width: 222, height: 204))
    static let build = Build(hip: 0.46, legs: 0.08, thigh: 0.21, shin: 0.21, thick: 0.058, shoe: V(0.11, 0.07, 0.055), shoulder: V(0, 0.175, 0.3), upper: 0.2, lower: 0.2, head: V(0.07, 0, 0.5), size: 1.25)
    static func pose(_ f: Frame) -> Pose {
        var p = Heroes.going(f, V(0.15, 0.3, 0.08), V(0.15, -0.34, 0.12), V(0.06, -0.14, 1), stride: 0.15)
        guard case .strike(let n) = f else { return p }
        switch n {
        case 0: p.lean = 4; p.hands = [V(0.18, 0.26, 0.14), V(0.13, -0.32, 0.24)]; p.hit = 0.1
        case 1: p.lean = -8; p.hands = [V(0.08, 0.34, 0.4), V(0.12, -0.3, 0.44)]; p.sway = -0.03; p.hit = 0.25
        case 2: p.lean = 13; p.hip = V(0.05, 0, -0.03); p.hands = [V(0.32, 0.22, 0.34), V(0.2, -0.33, 0.12)]; p.sway = 0.11; p.hit = 1
        case 3: p.lean = 11; p.hip = V(0.05, 0, -0.03); p.hands = [V(0.31, 0.24, 0.28), V(0.2, -0.33, 0.12)]; p.sway = 0.06; p.hit = 0.75
        default: p.lean = 5; p.hands = [V(0.22, 0.28, 0.16), V(0.16, -0.33, 0.12)]; p.hit = 0.3
        }
        return p
    }
    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, bark = Mat(color: rgb(0x7A5334), stuff: .wood, shine: 0.05), fur = Mat(color: rgb(0xB9754A), stuff: .fur, shine: 0.15), cream = Mat(color: rgb(0xF6E3C6), stuff: .fur, shine: 0.15), dark = Mat(color: rgb(0x2B1D18), stuff: .fur), horn = Mat(color: rgb(0xE9D3A6), stuff: .wood, shine: 0.2), lime = Mat(color: rgb(0xA4D23C), stuff: .leaf, shine: 0.1), fern = Mat(color: rgb(0x5FA238), stuff: .leaf, shine: 0.1), rust = Mat(color: rgb(0xF0A030), stuff: .leaf, shine: 0.1), pink = Mat(color: rgb(0xFF8FB0), stuff: .leaf), greens = [lime, fern, lime, rust, fern]
        f.legs(bark, sock: bark, shoe: Kit.tone(bark, 0.62))
        f.hips {
            Heroes.robe(f, bark, hem: Kit.tone(bark, 0.7), belt: f.clan, wide: 0.2, low: -0.35)
            for r in 0..<3 { for i in 0..<11 { let a = (Float(i) + Float(r % 2) * 0.5) / 11 * 360, d = V(cos(a * .pi / 180), sin(a * .pi / 180), 0), t = Float(r); Heroes.leaf(m, d * (0.165 + 0.035 * t) + V(-p.sway * (0.2 + 0.25 * t), 0, -0.03 - 0.1 * t), a, -14, 1.05, greens[(i * 2 + r) % 5]) } }
        }
        f.chest {
            Heroes.trunk(f, bark, 0.14, 0.18)
            for r in 0..<2 { for i in 0..<13 { let a = (Float(i) + Float(r) * 0.5) / 13 * 360, d = V(cos(a * .pi / 180) * 0.8, sin(a * .pi / 180), 0); Heroes.leaf(m, d * (0.225 - 0.06 * Float(r)) + V(0, 0, 0.27 + 0.06 * Float(r)), a, -38, 1.1, greens[(i * 3 + r) % 5]) } }
            m.ball(V(0.19, 0, 0.27), 0.036, f.clan)
            for i in 0..<2 { f.arm(i, 0.062, sleeve: bark, cuff: fern, skin: fur, palm: 0.072) }
            f.along(f.hand(1), f.inChest(p.aim)) {
                m.melt(0.02, rough: 0.006) { m.rod(V(0, 0, -0.52), V(0.015, 0, -0.1), 0.026, 0.03, Kit.oak); m.rod(V(0.015, 0, -0.1), V(-0.015, 0, 0.3), 0.03, 0.034, Kit.oak); m.rod(V(-0.015, 0, 0.3), V(0.09, 0, 0.44), 0.036, 0.032, Kit.oak); m.rod(V(-0.015, 0, 0.3), V(-0.1, 0, 0.42), 0.034, 0.028, Kit.oak); m.rod(V(0.09, 0, 0.44), V(0.05, 0, 0.58), 0.03, 0.012, Kit.oak); m.rod(V(-0.1, 0, 0.42), V(-0.08, 0, 0.56), 0.028, 0.012, Kit.oak) }
                for (x, z, a) in [(Float(0.05), Float(0.6), Float(30)), (-0.08, 0.58, -30), (0.13, 0.46, 75), (-0.14, 0.42, -75), (0.0, 0.36, 0)] { m.put(V(x, 0, z), y: a) { m.ball(V(0, 0, 0.045), V(0.036, 0.02, 0.065) * (1 + p.hit * 0.3), lime) } }
                m.ball(V(0, 0.02, 0.44), 0.05 + 0.02 * p.hit, Heroes.glow(0xD8FF6A)); Heroes.fingers(m, fur)
            }
        }
        f.head {
            m.melt(0.04, rough: 0.004) { m.ball(V(0, 0, 0.01), V(0.155, 0.16, 0.17), fur); m.rod(V(0.1, 0, -0.06), V(0.2, 0, -0.085), 0.085, 0.066, cream); m.ball(V(0.03, 0, -0.14), V(0.1, 0.11, 0.07), cream) }
            f.face(V(0.16, 0.16, 0.17), dark, skin: fur, mouth: false, isCalm: true); m.ball(V(0.262, 0, -0.06), V(0.026, 0.042, 0.028), dark); m.rod(V(0.25, -0.03, -0.115), V(0.25, 0.03, -0.115), 0.008, dark)
            m.melt(0.03, rough: 0.008) { m.ball(V(-0.06, 0, 0.06), V(0.13, 0.15, 0.14), Kit.tone(fur, 0.7)); m.rod(V(0.06, 0, 0.15), V(0.11, 0.03, 0.11), 0.05, 0.02, Kit.tone(fur, 0.7)); m.rod(V(0.1, 0, -0.16), V(0.1 - p.sway, 0, -0.27), 0.05, 0.014, cream) }
            for s in [Float(1), -1] {
                m.melt(0.01) { m.rod(V(-0.02, s * 0.14, 0.06), V(-0.04, s * 0.29, 0.07), 0.052, 0.018, fur) }; m.rod(V(0.02, s * 0.16, 0.065), V(-0.01, s * 0.26, 0.07), 0.03, 0.01, cream)
                m.melt(0.02) { m.rod(V(-0.02, s * 0.07, 0.15), V(-0.07, s * 0.17, 0.3), 0.032, 0.03, horn); m.rod(V(-0.07, s * 0.17, 0.3), V(-0.04, s * 0.26, 0.5), 0.03, 0.01, horn); m.rod(V(-0.06, s * 0.15, 0.27), V(0.06, s * 0.17, 0.39), 0.026, 0.009, horn); m.rod(V(-0.06, s * 0.2, 0.37), V(-0.08, s * 0.33, 0.4), 0.025, 0.009, horn) }
                Heroes.leaf(m, V(-0.05, s * 0.19, 0.33), s * 60, 40, 0.75, lime); m.ball(V(0.02, s * 0.1, 0.18), V(0.04, 0.04, 0.03), pink)
            }
        }
        // The roots come out of the ground before him
        if p.hit > 0.2 { for (k, q) in [V(0.52, 0.02, 0.62), V(0.66, 0.24, 0.44), V(0.68, -0.2, 0.5), V(0.88, 0.03, 0.38)].enumerated() {
            let h = q.z * p.hit, b = V(q.x, q.y, 0), s: Float = k % 2 == 0 ? 1 : -1
            m.melt(0.03, rough: 0.008) { m.rod(b - V(0, 0, 0.03), b + V(0.06, s * 0.05, h * 0.5), 0.075, 0.056, bark); m.rod(b + V(0.06, s * 0.05, h * 0.5), b + V(0.02, -s * 0.03, h), 0.056, 0.036, bark); m.rod(b + V(0.02, -s * 0.03, h), b + V(-0.1, 0, h * 1.12), 0.036, 0.01, bark) }
            m.ball(b, V(0.1, 0.1, 0.035), Kit.earth, rough: 0.02); Heroes.leaf(m, b + V(0.09, s * 0.08, h * 0.6), s * 50, 50, 0.9, lime); Heroes.leaf(m, b + V(0.02, 0, h * 1.08), 0, 70, 0.8, fern)
        } }
    }
}

/// A woman in white and gold, her face open to all; a war hammer, and light about her head.
enum Paladin {
    static let hero = Hero(folk: Folk(name: "paladin", box: CGRect(x: -80, y: -52, width: 196, height: 206), build: build, pose: pose, dress: dress), hasFoe: false, card: CGRect(x: -96, y: 62, width: 222, height: 204))
    static let build = Build(hip: 0.45, legs: 0.1, thigh: 0.21, shin: 0.21, thick: 0.07, shoe: V(0.13, 0.08, 0.056), shoulder: V(0, 0.205, 0.31), upper: 0.2, lower: 0.2, head: V(0.03, 0, 0.52), size: 1.24)
    static func pose(_ f: Frame) -> Pose {
        var p = Heroes.going(f, V(0.12, 0.3, 0.06), V(0.17, -0.34, 0.12), V(0.05, -0.3, 1), wide: 0.11)
        guard case .strike(let n) = f else { return p }
        switch n {
        case 0: p.turn = -14; p.hands = [V(0.2, 0.0, 0.2), V(0.08, -0.3, 0.26)]; p.aim = V(-0.15, -0.4, 1); p.hit = 0.1
        case 1: p.turn = -22; p.lean = -10; p.hip.x = -0.04; p.hands = [V(0.14, -0.02, 0.5), V(0.02, -0.24, 0.54)]; p.aim = V(-0.6, -0.3, 1); p.sway = -0.03; p.hit = 0.3
        case 2: p.turn = 16; p.lean = 17; p.hip = V(0.08, 0, -0.04); p.hands = [V(0.24, 0.04, 0.18), V(0.33, -0.08, 0.26)]; p.aim = V(1, 0.02, -0.05); p.sway = 0.12; p.hit = 1
        case 3: p.turn = 20; p.lean = 20; p.hip = V(0.08, 0, -0.06); p.hands = [V(0.22, 0.05, 0.12), V(0.32, -0.06, 0.16)]; p.aim = V(1, 0.05, -0.45); p.sway = 0.07; p.hit = 0.7
        default: p.turn = 6; p.lean = 8; p.hands = [V(0.16, 0.24, 0.1), V(0.24, -0.26, 0.14)]; p.aim = V(0.6, -0.2, 0.8); p.hit = 0.2
        }
        return p
    }
    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, white = Mat(color: rgb(0xFBF6EA), stuff: .gloss, shine: 0.55), cloth = Mat(color: rgb(0xFBD679), stuff: .cloth, shine: 0.1), gold = Kit.gold, light = Heroes.glow(0xFFE98A), skin = Heroes.skin(0x6E4029), hair = Mat(color: rgb(0x2A1815), stuff: .straw, shine: 0.3)
        f.legs(white, sock: white, shoe: gold)
        f.hips {
            m.lathe(.zero, [SIMD2(0, 0.08), SIMD2(0.15, 0.07), SIMD2(0.2, -0.1), SIMD2(0, -0.1)], white); m.ring(V(0, 0, 0.05), 0.158, 0.034, f.clan)
            // The tabard, down to her shins in front and behind
            for s in [Float(1), -1] { m.put(V(s * 0.19, 0, 0.04), y: s > 0 ? 3 + p.sway * 40 : -5 + p.sway * 150) { m.box(V(0, 0, -0.2), V(0.02, 0.115, 0.2), cloth, r: 0.016); m.box(V(0, 0, -0.395), V(0.026, 0.12, 0.024), gold, r: 0.014); for y in [Float(0.11), -0.11] { m.rod(V(0, y, -0.02), V(0, y, -0.39), 0.016, gold) }; m.ball(V(s * 0.016, 0, -0.2), V(0.016, 0.052, 0.052), white); for k in 0..<8 { let a = Float(k) * .pi / 4; m.rod(V(s * 0.016, cos(a) * 0.055, sin(a) * 0.055 - 0.2), V(s * 0.016, cos(a) * 0.088, sin(a) * 0.095 - 0.2), 0.015, 0.006, white) } } }
        }
        f.chest {
            Heroes.trunk(f, white, 0.165, 0.2); m.ring(V(0.0, 0, 0.365), 0.115, 0.032, gold)
            for s in [Float(1), -1] { m.box(V(s * 0.155, 0, 0.16), V(0.02, 0.1, 0.13), cloth, r: 0.016); m.ball(V(s * 0.172, 0, 0.2), V(0.018, 0.045, 0.045), white) }
            for i in 0..<2 { let s: Float = i == 0 ? 1 : -1
                f.arm(i, 0.064, sleeve: white, cuff: white, skin: white, palm: 0.075); m.ring(f.mixed(f.elbow(i), f.hand(i), 0.65), 0.06, 0.022, gold)
                m.put(f.shoulder(i) + V(0, s * 0.01, 0.03), x: -s * 26) { m.ball(.zero, V(0.115, 0.11, 0.08), white); m.ring(V(0, 0, -0.015), 0.108, 0.02, gold); m.ball(V(0, 0, 0.08), 0.028, gold) } }
            f.along(f.hand(1), f.inChest(p.aim)) {
                m.rod(V(0, 0, -0.34), V(0, 0, 0.44), 0.026, Kit.oak); m.ball(V(0, 0, -0.35), 0.04, gold); for z in [Float(-0.1), 0.1] { m.ring(V(0, 0, z), 0.03, 0.013, gold) }
                m.box(V(0, 0, 0.46), V(0.11, 0.08, 0.085), white, r: 0.025); for x in [Float(-0.13), 0.13] { m.box(V(x, 0, 0.46), V(0.04, 0.1, 0.105), gold, r: 0.025) }; m.ball(V(0, 0.08, 0.46), V(0.04, 0.018, 0.04), light); m.ball(V(0, 0, 0.56), 0.036, gold)
                if p.hit > 0.5 { for k in 0..<10 { let a = Float(k) * .pi / 5; m.rod(V(cos(a) * 0.2, 0, sin(a) * 0.17 + 0.48), V(cos(a), 0, sin(a)) * (k % 2 == 0 ? 0.4 : 0.3) * p.hit + V(0, 0, 0.48), 0.024, 0.004, light) } }
                Heroes.fingers(m, white)
            }
        }
        f.head {
            Heroes.head(f, V(0.168, 0.168, 0.175), skin: skin, brows: hair)
            m.melt(0.035, rough: 0.008) { m.ball(V(-0.05, 0, 0.05), V(0.155, 0.18, 0.165), hair); m.rod(V(0.05, 0.1, 0.15), V(0.06, -0.11, 0.15), 0.045, hair); m.ball(V(-0.15, 0, 0.19), 0.09, hair) }
            m.ring(V(-0.15, 0, 0.15), 0.06, 0.02, gold); for s in [Float(1), -1] { m.melt(0.01) { for k in 0..<4 { m.ball(V(0.03 - p.sway * 0.25 * Float(k), s * 0.172, -0.06 - 0.055 * Float(k)), 0.034 - 0.003 * Float(k), hair) } }; m.ball(V(0.03 - p.sway, s * 0.172, -0.26), 0.022, gold) }
            m.put(V(-0.01, 0, 0.09), y: -6) { m.ring(.zero, 0.176, 0.019, gold); m.ball(V(0.18, 0, 0.02), V(0.025, 0.032, 0.045), f.clan) }
            m.put(V(-0.15, 0, 0.06), y: 90) { m.ring(.zero, 0.3, 0.014 + 0.006 * p.hit, light) }
            m.lamps.append(Lamp(at: m.place(V(0.05, 0.1, 0.36)), color: V(2.2, 1.7, 0.7) * (0.4 + p.hit * 0.6), reach: 0.6 + 0.3 * p.hit))
        }
    }
}

/// A raccoon, slim and quick, whose mask has always been its own. Two daggers and a ring of lock picks.
enum Rogue {
    static let hero = Hero(folk: Folk(name: "rogue", box: CGRect(x: -86, y: -52, width: 190, height: 180), build: build, pose: pose, dress: dress), hasFoe: false, card: CGRect(x: -96, y: 44, width: 200, height: 184))
    static let build = Build(hip: 0.41, legs: 0.07, thigh: 0.2, shin: 0.19, thick: 0.05, shoe: V(0.12, 0.068, 0.05), shoulder: V(0, 0.14, 0.26), upper: 0.19, lower: 0.19, head: V(0.07, 0, 0.44), size: 1.2)
    static func pose(_ f: Frame) -> Pose {
        var p = Heroes.going(f, V(0.2, 0.26, 0.1), V(0.17, -0.27, 0.08), V(0.8, -0.3, 0.5), stride: 0.19, wide: 0.1); p.cover = V(0.7, 0.45, 0.7); p.lean += 9; p.hip.z -= 0.025
        guard case .strike(let n) = f else { return p }
        switch n {
        case 0: p.hip.z = -0.06; p.turn = -18; p.lean = 16; p.hands = [V(0.2, 0.18, 0.2), V(-0.02, -0.3, 0.14)]
        case 1: p.turn = -34; p.lean = 4; p.hands = [V(0.2, 0.14, 0.32), V(-0.1, -0.28, 0.36)]; p.aim = V(-0.2, -0.5, 1); p.sway = -0.04
        case 2: p.hip = V(0.11, 0, -0.06); p.turn = 28; p.lean = 24; p.hands = [V(-0.02, 0.32, 0.3), V(0.36, -0.04, 0.26)]; p.aim = V(1, 0.15, 0.05); p.cover = V(-0.3, 0.8, 0.7); p.sway = 0.16; p.hit = 1
        case 3: p.hip = V(0.1, 0, -0.06); p.turn = -14; p.lean = 22; p.hands = [V(0.36, 0.06, 0.24), V(0.05, -0.32, 0.12)]; p.aim = V(0.5, -0.8, -0.2); p.cover = V(1, -0.2, 0.1); p.sway = 0.1; p.hit = 0.6
        default: p.hip.z = -0.03; p.lean = 15; p.hands = [V(0.24, 0.22, 0.16), V(0.18, -0.26, 0.1)]
        }
        return p
    }
    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, slate = Mat(color: rgb(0x3D4560), stuff: .cloth, shine: 0.15), leather = Mat(color: rgb(0xB4663A), stuff: .cloth, shine: 0.3), fur = Mat(color: rgb(0xA9A7AE), stuff: .fur, shine: 0.15), cream = Mat(color: rgb(0xF8F2E8), stuff: .fur, shine: 0.15), dark = Mat(color: rgb(0x2C2A34), stuff: .fur), steel = Kit.tone(Troops.steel, 1.1)
        f.legs(slate, sock: leather, shoe: Kit.tone(slate, 0.7))
        f.hips {
            m.melt(0.03) { m.lathe(.zero, [SIMD2(0, 0.08), SIMD2(0.12, 0.07), SIMD2(0.165, -0.1), SIMD2(0, -0.1)], slate); m.box(V(0.17, 0, -0.1), V(0.1, 0.03, 0.1), slate, r: 0.015, cut: true) }
            m.ring(V(0, 0, 0.03), 0.138, 0.026, leather); m.ball(V(0.155, 0, 0.03), V(0.02, 0.03, 0.03), Kit.gold)
            // The picks, and a purse on the other side
            m.ring(V(0.13, 0.11, -0.02), 0.026, 0.008, Kit.gold); for k in 0..<3 { let y = 0.085 + 0.03 * Float(k); m.rod(V(0.145, y, -0.03), V(0.155, y, -0.13), 0.0085, steel); m.rod(V(0.155, y, -0.13), V(0.155, y + 0.02, -0.14), 0.0085, steel) }; m.ball(V(0.08, -0.15, -0.05), V(0.05, 0.04, 0.055), leather)
            // The ringed tail
            m.melt(0.015, rough: 0.008) { for k in 0..<9 { let t = Float(k) / 8; m.ball(V(-0.13 - 0.3 * t - p.sway * t, 0.05 * sin(t * 3), 0.02 - 0.16 * sin(t * 2.6) + 0.3 * t * t), V(repeating: 0.05 + 0.032 * sin(t * 2.7)), k % 2 == 0 ? fur : dark) } }
        }
        f.chest {
            Heroes.trunk(f, slate, 0.115, 0.145); m.rod(V(0.105, 0.12, 0.3), V(0.11, -0.1, 0.05), 0.022, leather); m.ball(V(0.13, 0.03, 0.18), V(0.016, 0.026, 0.026), Kit.gold)
            m.melt(0.03) { for i in 0..<10 { let a = Float(i) / 10 * 2 * .pi; m.ball(V(cos(a) * 0.12, sin(a) * 0.135, 0.31), V(0.055, 0.055, 0.05), f.clan) } }
            for (y, k) in [(Float(0.05), Float(1)), (-0.03, 0.75)] { m.melt(0.02) { let a = V(-0.11, y, 0.31), b = a + f.inChest(V(-0.14 - p.sway * 0.6, y * 0.6, -0.1)), c = b + f.inChest(V(-0.06 - p.sway * 0.8, y * 0.4, -0.16 * k)); m.rod(a, b, 0.045, 0.05, f.clan); m.rod(b, c, 0.05, 0.03, Kit.tone(f.clan, 0.9)) } }
            for i in 0..<2 { f.arm(i, 0.05, sleeve: slate, cuff: leather, skin: dark, palm: 0.064)
                f.along(f.hand(i), f.inChest(i == 0 ? p.cover : p.aim)) { m.rod(V(0, 0, -0.08), V(0, 0, 0.06), 0.024, leather); m.ball(V(0, 0, -0.09), 0.03, Kit.gold); m.rod(V(-0.065, 0, 0.065), V(0.065, 0, 0.065), 0.02, Kit.gold); m.slab(V(0, 0, 0.07), [SIMD2(-0.038, 0), SIMD2(0.038, 0), SIMD2(0.042, 0.14), SIMD2(0, 0.31), SIMD2(-0.03, 0.14)], 0.016, steel); Heroes.fingers(m, dark) } }
        }
        f.head {
            m.melt(0.035, rough: 0.005) { m.ball(.zero, V(0.16, 0.17, 0.155), fur); m.rod(V(0.11, 0, -0.06), V(0.2, 0, -0.07), 0.07, 0.036, cream); for s in [Float(1), -1] { m.rod(V(0.05, s * 0.14, -0.05), V(0.03, s * 0.21, -0.1), 0.05, 0.012, cream) } }
            // The mask under the eyes, cream above them
            for s in [Float(1), -1] { m.ball(V(0.104, s * 0.078, 0.005), V(0.058, 0.084, 0.056), dark); m.rod(V(0.135, s * 0.035, 0.085), V(0.09, s * 0.125, 0.065), 0.024, 0.016, cream) }
            f.face(V(0.166, 0.168, 0.155), dark, skin: fur, mouth: false); m.ball(V(0.232, 0, -0.06), V(0.024, 0.03, 0.022), dark); m.rod(V(0.19, -0.03, -0.112), V(0.2, 0.025, -0.106), 0.008, dark)
            m.melt(0.03) { m.ball(V(-0.045, 0, 0.025), V(0.18, 0.195, 0.185), slate); m.rod(V(-0.14, 0, 0.1), V(-0.25 - p.sway * 0.5, 0, 0.07), 0.08, 0.025, slate); m.ball(V(0.15, 0, -0.02), V(0.145, 0.16, 0.16), slate, cut: true) }
            for s in [Float(1), -1] { m.melt(0.015) { m.ball(V(-0.03, s * 0.125, 0.195), V(0.03, 0.055, 0.065), fur) }; m.ball(V(-0.005, s * 0.125, 0.195), V(0.016, 0.034, 0.042), dark) }
        }
    }
}
