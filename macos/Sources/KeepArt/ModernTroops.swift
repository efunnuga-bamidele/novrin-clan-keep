import CoreGraphics
import simd

/// The troops of the Iron Works: a gunner and a robot.
enum Gunner {
    static let folk = Folk(name: "gunner", box: CGRect(x: -64, y: -46, width: 168, height: 142), build: build, pose: pose, dress: dress)
    static let build = Build(hip: 0.25, legs: 0.115, thigh: 0.125, shin: 0.125, thick: 0.068, shoe: V(0.125, 0.09, 0.056), shoulder: V(0, 0.17, 0.225), upper: 0.2, lower: 0.2, head: V(0.035, 0, 0.44), skull: 1.02, size: 0.94)

    /// The gun in both hands: the left one at its grip, the right one further along its barrel.
    static func hold(_ p: inout Pose, _ grip: V, _ aim: V) {
        func q(_ d: Float, _ a: V) -> simd_quatf { simd_quatf(angle: d * .pi / 180, axis: a) }
        let d = (q(p.turn, V(0, 0, 1)) * q(p.lean, V(0, 1, 0)) * q(p.roll, V(1, 0, 0))).inverse.act(simd_normalize(aim))
        p.aim = aim; p.hands = [grip, grip + d * 0.21]
    }
    static func pose(_ f: Frame) -> Pose {
        var p = Pose()
        p.feet = [Foot(x: -0.07, y: 0.17), Foot(x: 0.07, y: -0.17)]; p.turn = 2
        switch f {
        case .stand: p.hip = V(0.04, 0, -0.04); p.lean = 13; hold(&p, V(0.05, 0.22, 0.02), V(1, -0.5, 0.13))
        case .walk(let n):
            let s = Moves.swing(n), up = Moves.bob(n)
            p.feet = Moves.feet(n, 0.15, 0.11, wide: 0.145)
            p.hip = V(0.04, 0, 0.02 * up - 0.035); p.lean = 15; p.turn = 2 - 7 * s; p.roll = 4 * s; p.nod = -2 * up; p.sway = 0.04 - 0.02 * up
            hold(&p, V(0.05, 0.22, 0.055 + 0.012 * up), V(1, -0.5 - 0.05 * s, 0.11 + 0.04 * up))
        case .strike(let n):
            p.feet = [Foot(x: -0.14, y: 0.17), Foot(x: 0.14, y: -0.17)]; p.turn = 4
            switch n {
            case 0: p.hip = V(0.03, 0.03, -0.05); p.lean = 14; hold(&p, V(0.1, 0.25, 0.0), V(1, -0.5, 0.06))
            case 1: p.hip = V(0.04, 0, -0.045); p.lean = 15; p.nod = 3; hold(&p, V(0.07, 0.22, 0.04), V(1, -0.5, 0.1)); p.sway = 0.02
            case 2: p.hip = V(-0.035, 0, -0.035); p.lean = -4; p.nod = -3; hold(&p, V(0.00, 0.22, 0.04), V(1, -0.5, 0.17)); p.hit = 1; p.sway = -0.04
            case 3: p.hip = V(-0.02, 0, -0.04); p.lean = 2; hold(&p, V(0.02, 0.22, 0.04), V(1, -0.5, 0.22)); p.hit = 0.6; p.sway = -0.02
            default: p.hip = V(0, 0, -0.025); p.lean = 6; hold(&p, V(0.05, 0.22, 0.03), V(1, -0.5, 0.24)); p.hit = 0.2
            }
        }
        return p
    }

    private static let brass = Mat(color: rgb(0xF2B53A), stuff: .metal, shine: 0.6), tip = Mat(color: rgb(0xC8693A), stuff: .metal, shine: 0.4)
    private static func round(_ m: Model, _ at: V, _ d: V, _ long: Float = 0.032) { m.rod(at - d * long, at + d * long * 0.5, 0.019, nil, brass); m.rod(at + d * long * 0.6, at + d * long * 1.25, 0.016, 0.006, tip) }

    /// Seen from behind, the gun and the chest turn a little more to the viewer's side, so that neither gun nor pack is hidden.
    private static func shown(_ f: Figure) -> Figure {
        guard f.eye.x < 0 else { return f }
        var p = f.p
        p.turn += 32
        hold(&p, p.hands[0] + V(0.06, 0, 0.02), V(p.aim.x, p.aim.y + 0.6, p.aim.z * 0.8))
        return Figure(f.m, p, f.b, .back, isFoe: f.clan.color == Kit.cloth(true).color)
    }
    static func dress(_ one: Figure) {
        let f = shown(one), m = f.m, p = f.p, skin = Troops.skin, coat = Mat(color: rgb(0x4C74A8), stuff: .cloth, shine: 0.1), sand = Mat(color: rgb(0xD9AE68), stuff: .cloth, shine: 0.1), leather = Troops.leather, shell = Mat(color: rgb(0x8FB3D2), stuff: .metal, shine: 0.3), dark = Mat(color: rgb(0x46505C), stuff: .metal, shine: 0.45), hair = Mat(color: rgb(0x5A3626), stuff: .straw, shine: 0.3)
        f.legs(sand, sock: Kit.tone(Troops.linen, 0.95), shoe: Kit.tone(leather, 0.72))
        f.hips { m.melt(0.03) { m.lathe(.zero, [SIMD2(0, 0.1), SIMD2(0.13, 0.09), SIMD2(0.172, -0.045), SIMD2(0, -0.045)], coat); m.lathe(V(-p.sway * 0.3, 0, 0), [SIMD2(0, -0.03), SIMD2(0.168, -0.03), SIMD2(0.172, -0.05), SIMD2(0, -0.05)], f.clan) } }
        f.chest {
            let c = V(0, 0, 0.15), r = V(0.145, 0.17, 0.165)
            m.melt(0.05) { m.ball(c, r, coat); m.ball(V(0, 0, 0.05), V(0.145, 0.158, 0.1), coat) }
            m.lathe(V(0, 0, 0.05), [SIMD2(0.135, -0.022), SIMD2(0.168, -0.022), SIMD2(0.168, 0.022), SIMD2(0.135, 0.022)], Kit.tone(leather, 0.7), r: 0.01)
            m.box(V(0.168, 0, 0.05), V(0.016, 0.036, 0.032), Kit.gold, r: 0.012)
            m.ring(V(0.015, 0, 0.3), 0.1, 0.045, f.clan)
            // The belt of rounds over the right shoulder
            let n = V(0, 0.68, 0.73), u = V(0, -0.73, 0.68)
            m.melt(0.004) {
                m.ball(c, r * 1.07, Kit.tone(leather, 0.75))
                m.put(c, x: -43) { m.box(V(0, 0, 0.345), V(0.5, 0.5, 0.31), leather, r: 0.008, cut: true); m.box(V(0, 0, -0.345), V(0.5, 0.5, 0.31), leather, r: 0.008, cut: true) }
            }
            for i in 0..<26 { let a = Float(i) / 26 * 2 * .pi, d = cos(a) * u + sin(a) * V(1, 0, 0); round(m, c + d * r * 1.14, -n) }
            // The pack: a box with pockets, a rolled blanket on it
            m.put(V(-0.3, 0, 0.2), y: 5, scale: 1.45) {
                m.box(.zero, V(0.085, 0.145, 0.135), leather, r: 0.045); m.box(V(-0.02, 0, 0.09), V(0.085, 0.15, 0.055), Kit.tone(leather, 1.25), r: 0.035)
                m.box(V(-0.095, 0, -0.035), V(0.03, 0.085, 0.06), Kit.tone(leather, 1.15), r: 0.025); m.ball(V(-0.127, 0, 0.0), 0.018, Kit.gold)
                for s in [Float(1), -1] { m.box(V(-0.01, s * 0.155, -0.03), V(0.05, 0.03, 0.06), Kit.tone(leather, 1.1), r: 0.022) }
                m.rod(V(-0.01, -0.17, 0.185), V(-0.01, 0.17, 0.185), 0.06, nil, f.plaid)
                for s in [Float(1), -1] { m.put(V(-0.01, s * 0.1, 0.185), x: 90) { m.ring(.zero, 0.058, 0.013, Kit.tone(leather, 0.6)) }; m.put(V(-0.01, s * 0.172, 0.185), x: 90) { m.ring(.zero, 0.026, 0.012, Kit.tone(f.clan, 0.7)) } }
            }
            for i in 0..<2 {
                let a = f.shoulder(i), e = f.elbow(i), h = f.hand(i)
                m.melt(0.03) { m.rod(a, e, 0.07, 0.062, coat); m.rod(e, f.mixed(e, h, 0.75), 0.06, 0.055, coat) }
                m.rod(f.mixed(e, h, 0.5), f.mixed(e, h, 0.72), 0.066, 0.07, f.clan)
                m.ball(h, V(0.072, 0.07, 0.07), Kit.tone(leather, 0.85))
            }
            // The gun: along x, its left side to the viewer
            let g = f.hand(0), d = simd_normalize(f.inChest(p.aim))
            m.put(g, z: atan2(d.y, d.x) * 180 / .pi, y: -asin(d.z) * 180 / .pi, scale: 1.45) {
                m.rod(V(0, 0, -0.055), V(0.01, 0, 0.05), 0.026, nil, Kit.oak); m.rod(V(0.145, 0, -0.05), V(0.145, 0, 0.04), 0.026, nil, Kit.oak)
                m.box(V(0.07, 0, 0.085), V(0.155, 0.058, 0.062), dark, r: 0.025); m.box(V(-0.14, 0, 0.075), V(0.07, 0.046, 0.058), Kit.wood, r: 0.03)
                m.box(V(0.08, 0.058, 0.09), V(0.085, 0.01, 0.035), f.clan, r: 0.009); for x in [Float(0.02), 0.14] { m.ball(V(x, 0.067, 0.09), 0.013, brass) }
                // Its box of rounds
                m.box(V(0.075, 0.01, -0.01), V(0.05, 0.072, 0.045), Kit.tone(shell, 0.9), r: 0.02); m.box(V(0.075, 0.01, 0.022), V(0.056, 0.078, 0.014), brass, r: 0.01)
                // The loose end of its belt hangs in a bow in front, above the shoes
                for k in 0..<8 { let t = Float(k) / 7; round(m, V(0.13 - 0.25 * t, 0.1, 0.045 - 0.06 * sin(t * .pi)), V(0.35 * (1 - 2 * t), 0, 1)) }
                // The barrel in its cooling jacket
                m.rod(V(0.2, 0, 0.09), V(0.72, 0, 0.09), 0.06, nil, Troops.steel)
                for k in 0..<5 { let x = 0.285 + Float(k) * 0.09; for a in [Float(-40), 20, 80] { m.put(V(x, 0, 0.09), x: a) { m.ball(V(0, 0.056, 0), V(0.024, 0.012, 0.017), Modern.soot) } } }
                for x in [Float(0.225), 0.71] { m.put(V(x, 0, 0.09), y: 90) { m.ring(.zero, 0.06, 0.02, brass) } }
                m.put(V(0.72, 0, 0.09), y: 90) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.05, 0), SIMD2(0.08, 0.09), SIMD2(0, 0.085)], dark, r: 0.008); m.lathe(V(0, 0, 0.082), [SIMD2(0, 0), SIMD2(0.056, 0), SIMD2(0.056, 0.02), SIMD2(0, 0.014)], Modern.soot, r: 0.004) }
                m.rod(V(0.0, 0, 0.16), V(0.05, 0, 0.19), 0.014, nil, brass); m.rod(V(0.05, 0, 0.19), V(0.13, 0, 0.19), 0.018, nil, Kit.oak); m.rod(V(0.13, 0, 0.19), V(0.17, 0, 0.15), 0.014, nil, brass)
                if p.hit > 0.5 {
                    // The flash, and a case that flies away
                    let s = p.hit, white = Mat(color: rgb(0xFFF4C0), stuff: .glow), fire = Mat(color: rgb(0xFFA52E), stuff: .glow)
                    m.melt(0.03) { m.ball(V(0.85 + 0.05 * s, 0, 0.09), V(0.11, 0.06, 0.06) * s, fire); for k in 0..<5 { let a = Float(k) / 5 * 2 * .pi + s; m.rod(V(0.83, 0, 0.09), V(0.83 + 0.09 * s, cos(a) * 0.15 * s, 0.09 + sin(a) * 0.15 * s), 0.032 * s, 0.006, fire) }; m.rod(V(0.84, 0, 0.09), V(0.84 + 0.25 * s, 0, 0.09), 0.045 * s, 0.006, fire) }
                    m.ball(V(0.84 + 0.06 * s, 0.03, 0.12), V(0.09, 0.05, 0.05) * s, white)
                    m.lamps.append(Lamp(at: m.place(V(0.91, 0, 0.12)), color: V(3.4, 2.0, 0.7) * s, reach: 0.9))
                } else if p.hit > 0 { m.melt(0.04) { m.ball(V(0.87, 0, 0.12), 0.045, Modern.cream); m.ball(V(0.91, 0.02, 0.17), 0.055, Modern.cream); m.ball(V(0.89, 0, 0.235), 0.035, Modern.cream) } }
                if p.hit > 0 { let t = 1.2 - p.hit, at = V(0.03 - t * 0.12, 0.13 + t * 0.16, 0.2 + t * 0.3 - t * t * 0.28), a = t * 5; m.rod(at, at + V(cos(a), 0.3, sin(a)) * 0.055, 0.021, nil, brass) }
            }
            // From the pack a belt hangs down and goes on into the gun
            let from = V(-0.2, 0.22, 0.1), to = g + d * 0.12 + V(0, 0.11, 0.09), low = g + V(-0.16, 0.16, -0.2)
            func way(_ t: Float) -> V { f.mixed(f.mixed(from, low, t), f.mixed(low, to, t), t) }
            for i in 0..<11 { let t = Float(i) / 10, along = simd_normalize(way(t + 0.02) - way(t - 0.02)); round(m, way(t), -simd_normalize(simd_cross(along, V(0, 1, 0)))) }
        }
        f.head {
            let r = V(0.185, 0.195, 0.18)
            m.melt(0.05) { m.ball(.zero, r, skin); m.ball(V(0.03, 0, -0.085), V(0.14, 0.15, 0.1), skin); for s in [Float(1), -1] { m.ball(V(0, s * 0.195, -0.03), V(0.035, 0.03, 0.045), skin) } }
            f.face(r, hair, skin: skin, mouth: false)
            m.melt(0.03, rough: 0.008) { m.ball(V(-0.05, 0, -0.03), V(0.165, 0.205, 0.17), hair) }
            // A broad moustache
            m.melt(0.025) { for s in [Float(1), -1] { m.rod(V(0.19, s * 0.03, -0.075), V(0.165, s * 0.11, -0.1), 0.036, 0.029, hair); m.rod(V(0.165, s * 0.11, -0.1), V(0.14, s * 0.17, -0.065), 0.029, 0.008, hair) } }
            // Goggles over the eyes
            for s in [Float(1), -1] { m.put(V(0.172, s * 0.073, 0.012), z: s * 20, y: 90 - 4) { m.ring(.zero, 0.066, 0.019, Kit.gold) } }
            m.put(V(-0.005, 0, 0.012)) { m.lathe(.zero, [SIMD2(0.19, -0.018), SIMD2(0.208, -0.018), SIMD2(0.208, 0.018), SIMD2(0.19, 0.018)], Kit.tone(leather, 0.6), r: 0.008, cut: false) }
            // A low helmet with a broad brim
            m.put(V(-0.025, 0, 0.1), y: -13) {
                m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.262, -0.035), SIMD2(0.267, -0.02), SIMD2(0.222, 0.03), SIMD2(0.205, 0.08), SIMD2(0.14, 0.125), SIMD2(0, 0.14)], shell, r: 0.012)
                m.lathe(.zero, [SIMD2(0.2, 0.026), SIMD2(0.233, 0.026), SIMD2(0.224, 0.07), SIMD2(0.2, 0.07)], f.clan, r: 0.008)
                m.slab(.zero, [SIMD2(0.21, 0.07), SIMD2(0.145, 0.135), SIMD2(0, 0.153), SIMD2(-0.145, 0.135), SIMD2(-0.21, 0.07), SIMD2(0, 0.08)], 0.02, Kit.tone(shell, 0.8))
                m.ball(V(0.23, 0, 0.05), V(0.016, 0.034, 0.034), Kit.gold)
                for s in [Float(1), -1] { m.ball(V(0, s * 0.213, 0.085), 0.017, Kit.gold) }
            }
        }
    }
}

enum Robot {
    static let folk = Folk(name: "robot", box: CGRect(x: -76, y: -44, width: 156, height: 184), build: build, pose: pose, dress: dress)
    static let build = Build(hip: 0.48, legs: 0.11, thigh: 0.215, shin: 0.21, thick: 0.066, shoe: V(0.14, 0.105, 0.064), shoulder: V(0, 0.28, 0.34), upper: 0.21, lower: 0.21, head: V(0.05, 0, 0.55), size: 1.13)

    /// `cover` here: how old the puff of smoke is, and how far the claw is open.
    static func pose(_ f: Frame) -> Pose {
        var p = Pose()
        p.feet = [Foot(x: 0.02, y: 0.135), Foot(x: -0.02, y: -0.135)]
        p.hands = [V(0.2, 0.56, 0.36), V(0.2, -0.4, 0.06)]; p.lean = 3; p.cover = V(0.35, 0.6, 0)
        switch f {
        case .stand: break
        case .walk(let n):
            // The whole weight goes over the foot that stands
            let s = Moves.swing(n), up = Moves.bob(n), side = sin(Float(n) / 8 * 2 * .pi)
            p.feet = Moves.feet(n, 0.16, 0.14, wide: 0.125)
            p.hip = V(0, 0.045 * side, 0.022 * up); p.lean = 7; p.turn = -11 * s; p.roll = -8 * side; p.nod = -2 * up
            p.hands = [V(0.2 - 0.09 * s, 0.56, 0.36 + 0.04 * abs(s)), V(0.18 + 0.15 * s, -0.4, 0.07 + 0.03 * abs(s))]
            p.cover = V((Float(n % 4) + 0.5) / 4, 0.5, 0)
        case .strike(let n):
            p.feet = [Foot(x: 0.07, y: 0.14), Foot(x: -0.07, y: -0.14)]
            switch n {
            case 0: p.turn = -8; p.lean = 0; p.hip.z = 0.02; p.hands = [V(0.12, 0.6, 0.42), V(0.28, -0.38, 0.16)]; p.cover = V(0.2, 0.8, 0)
            case 1: p.turn = 4; p.lean = -8; p.nod = -5; p.hip = V(-0.02, 0, 0.01); p.hands = [V(0.13, 0.5, 0.68), V(0.26, -0.46, 0.2)]; p.cover = V(0.45, 1, 0)
            case 2: p.turn = -24; p.lean = 19; p.hip = V(0.04, 0, -0.03); p.hands = [V(0.4, 0.24, 0.26), V(0.02, -0.44, 0.12)]; p.hit = 1; p.cover = V(0.1, 0.1, 0)
            case 3: p.turn = -28; p.lean = 26; p.nod = 3; p.hip = V(0.05, 0, -0.055); p.hands = [V(0.38, 0.24, 0.18), V(0.0, -0.44, 0.12)]; p.hit = 0.5; p.cover = V(0.5, 0.1, 0)
            default: p.turn = -2; p.lean = 9; p.hip.z = -0.02; p.hands = [V(0.22, 0.56, 0.34), V(0.16, -0.4, 0.08)]; p.cover = V(0.85, 0.4, 0)
            }
        }
        return p
    }

    /// The clan's bee, lying flat: z goes out of it, x is its head's way.
    static func bee(_ m: Model, _ s: Float) {
        for w in [Float(1), -1] { m.put(V(0.1, w * 0.3, 0) * s, z: w * 65) { m.ball(V(0.22, 0, 0) * s, V(0.36, 0.2, 0.1) * s, Modern.cream) } }
        m.ball(V(-0.15, 0, 0.08) * s, V(0.52, 0.3, 0.2) * s, Kit.gold)
        for (x, r) in [(Float(-0.45), Float(0.25)), (-0.18, 0.31), (0.09, 0.27)] { m.ball(V(x, 0, 0.08) * s, V(0.07, r, r * 0.72) * s, Modern.soot) }
        m.ball(V(0.42, 0, 0.08) * s, V(0.19, 0.2, 0.17) * s, Modern.soot)
    }

    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, cream = Modern.cream, brass = Modern.brass, steel = Modern.steel, soot = Modern.soot
        var own = f.clan; own.stuff = .metal; own.shine = 0.35
        f.legs(steel, sock: cream, shoe: Kit.iron)
        for i in 0..<2 {
            // Brass knees and a plate on each toe, as on the gate's robot its elbows
            let s: Float = i == 0 ? 1 : -1, at = Figure.sole(p.feet[i], f.b.shoe), a = V(0, 0, f.b.hip) + p.hip + V(0, s * f.b.legs, 0), c = Figure.reach(a, at + V(-f.b.shoe.x * 0.15, 0, f.b.shoe.z * 1.9), (f.b.thigh + f.b.shin) * 0.99), k = Figure.joint(a, c, f.b.thigh, f.b.shin, V(1, s * 0.25, 0))
            m.ball(k, 0.088, brass)
            m.put(at, z: s * 9, y: p.feet[i].tip) { m.melt(0.01) { m.ball(V(0.1, 0, 0.08), V(0.118, 0.118, 0.083), own); m.box(V(0, 0, 0), V(0.3, 0.2, 0.05), own, r: 0.01, cut: true) } }
        }
        f.hips { m.box(V(0, 0, 0.0), V(0.12, 0.165, 0.065), Kit.iron, r: 0.05); m.lathe(V(0, 0, 0.03), [SIMD2(0, 0), SIMD2(0.14, 0), SIMD2(0.14, 0.06), SIMD2(0, 0.06)], steel, r: 0.02) }
        f.chest {
            let c = V(0, 0, 0.235), h = V(0.175, 0.21, 0.2)
            m.box(c, h, cream, r: 0.11)
            // Plates in the clan's colour, in front and on the back
            for s in [Float(1), -1] {
                m.melt(0.006) { m.box(c, h + V(0.018, -0.03, -0.022), own, r: 0.095); m.box(V(-s * 0.43, 0, 0.23), V(0.53, 0.5, 0.5), own, r: 0.01, cut: true) }
            }
            for s in [Float(1), -1] { m.put(V(s * 0.1, 0, 0.235), y: 90) { for k in 0..<12 { let a = (Float(k) + 0.5) / 12 * 2 * .pi, e = V(cos(a), sin(a), 0), q = min(0.192 / max(0.001, abs(e.x)), 0.207 / max(0.001, abs(e.y))); m.ball(e * min(q, 0.235) * V(0.96, 0.98, 1), 0.02, brass) } } }
            m.lathe(V(0, 0, 0.025), [SIMD2(0.1, 0), SIMD2(0.18, 0), SIMD2(0.18, 0.035), SIMD2(0.1, 0.035)], brass, r: 0.012)
            // The lamp of its heart, as in the gate, and the bee
            m.put(V(0.19, 0, 0.145), y: 90) { m.ring(.zero, 0.066, 0.02, brass); m.ball(.zero, V(0.056, 0.056, 0.03), Modern.ember) }
            m.put(V(0.187, 0, 0.315), y: 90) { m.put(.zero, z: 180) { bee(m, 0.1) } }
            m.put(V(-0.197, -0.04, 0.24), y: -90) { bee(m, 0.17) }
            m.lathe(V(0.04, 0, 0.42), [SIMD2(0, 0), SIMD2(0.085, 0), SIMD2(0.085, 0.07), SIMD2(0, 0.07)], steel, r: 0.01)
            // The exhaust and its puff
            let e = V(-0.17, 0.15, 0)
            m.rod(e + V(0, 0, 0.3), e + V(-0.03, 0, 0.8), 0.045, nil, Kit.tone(Kit.iron, 0.9)); m.ring(e + V(-0.01, 0, 0.44), 0.046, 0.016, brass)
            m.lathe(e + V(-0.03, 0, 0.78), [SIMD2(0, 0), SIMD2(0.05, 0), SIMD2(0.066, 0.06), SIMD2(0, 0.06)], brass, r: 0.01); m.lathe(e + V(-0.03, 0, 0.835), [SIMD2(0, 0), SIMD2(0.042, 0), SIMD2(0.042, 0.012), SIMD2(0, 0.012)], soot, r: 0.004)
            let t = p.cover.x, puff = Mat(color: rgb(0xEDEAE4), stuff: .plain, shine: 0), q = e + V(-0.04 - 0.1 * t, 0.01, 0.88 + 0.15 * t), w = 0.06 + 0.035 * t
            m.melt(0.04) { m.ball(q, w, puff); m.ball(q + V(-0.05, 0.02, 0.07) * (0.7 + t * 0.5), w * 0.85, puff); m.ball(q + V(-0.07, -0.03, 0.13) * (0.7 + t * 0.6), w * 0.6, puff) }

            for i in 0..<2 {
                let s: Float = i == 0 ? 1 : -1, a = f.shoulder(i), b = f.elbow(i), h = f.hand(i), d = simd_normalize(h - b)
                m.ball(a, 0.105, brass); m.rod(a, b, 0.058, nil, steel); m.ball(b, 0.082, brass)
                // The shoulder's plate
                m.put(a + V(0, s * 0.015, 0.02), x: -s * 24) {
                    m.melt(0.006) { m.ball(.zero, V(0.155, 0.155, 0.15), own); m.box(V(0, 0, -0.2), V(0.4, 0.4, 0.19), own, r: 0.01, cut: true) }
                    m.ring(V(0, 0, -0.01), 0.15, 0.021, brass)
                    if i == 0 { m.put(V(0.055, 0.098, 0.098), z: -28, x: -45) { m.put(.zero, z: -90) { bee(m, 0.1) } } }
                }
                f.along(h, d) {
                    if i == 0 { m.put(.zero, scale: 1.28) {
                        // One huge fist
                        m.lathe(.zero, [SIMD2(0, -0.19), SIMD2(0.07, -0.19), SIMD2(0.105, -0.07), SIMD2(0, -0.07)], cream, r: 0.015); m.ring(V(0, 0, -0.07), 0.1, 0.026, brass)
                        m.box(V(0, 0, 0.055), V(0.135, 0.115, 0.11), cream, r: 0.06)
                        // The fingers are bent in: knuckles in front, their ends on the palm
                        for k in 0..<4 { let x = (Float(k) - 1.5) * 0.069; m.box(V(x, 0.03, 0.14), V(0.031, 0.1, 0.045), steel, r: 0.03); m.ball(V(x, -0.03, 0.17), V(0.03, 0.03, 0.022), brass) }
                        m.rod(V(0.14, 0.03, 0.02), V(0.05, 0.13, 0.08), 0.044, 0.04, brass) }
                    } else {
                        // One claw
                        m.lathe(.zero, [SIMD2(0, -0.18), SIMD2(0.065, -0.18), SIMD2(0.085, -0.05), SIMD2(0, -0.05)], cream, r: 0.015); m.ring(V(0, 0, -0.045), 0.082, 0.022, brass); m.ball(.zero, 0.07, steel)
                        for k in 0..<3 { m.put(.zero, z: Float(k) * 120 + 30) { let o = 0.05 + 0.05 * p.cover.y; m.melt(0.01) { m.rod(V(0.04, 0, 0.02), V(0.07 + o, 0, 0.09), 0.036, 0.034, brass); m.rod(V(0.07 + o, 0, 0.09), V(0.02 + o * 0.7, 0, 0.2), 0.034, 0.012, brass) } } }
                    }
                }
            }
        }
        f.head {
            // The same face as the robot in the gate
            m.box(.zero, V(0.155, 0.195, 0.145), cream, r: 0.06); m.box(V(0.145, 0, 0.025), V(0.022, 0.158, 0.068), soot, r: 0.018)
            for s in [Float(1), -1] {
                m.ball(V(0.162, s * 0.077, 0.025), V(0.02, 0.048, 0.05), Modern.spark)
                m.put(V(0, s * 0.2, 0.01), x: -s * 90) { m.lathe(V(0, 0, -0.02), [SIMD2(0, 0), SIMD2(0.07, 0), SIMD2(0.06, 0.055), SIMD2(0, 0.055)], brass, r: 0.01) }
            }
            for y in [-0.06, 0, 0.06] as [Float] { m.box(V(0.153, y, -0.09), V(0.012, 0.018, 0.026), soot, r: 0.008) }
            m.melt(0.006) { m.box(V(0, 0, 0.005), V(0.162, 0.055, 0.155), own, r: 0.05); m.box(V(0, 0, -0.11), V(0.4, 0.3, 0.215), own, r: 0.01, cut: true) }
            m.rod(V(-0.02, 0, 0.14), V(-0.05 - p.sway, 0, 0.27), 0.018, nil, steel); m.ball(V(-0.055 - p.sway, 0, 0.29), 0.042, brass)
        }
    }
}
