import CoreGraphics
import simd

/// Villagers and animals that walk about.
enum Villagers {
    static var all: [Look] {
        let walk: [Frame] = (0..<8).map { .walk($0) }
        return Side.allCases.flatMap { side in
            people.flatMap { f in ([.stand] + walk).map { look(f, side, $0) } } + Herd.all.flatMap { a in ([.stand] + walk.prefix(4)).map { Herd.look(a, side, $0) } }
        }
    }
    static let people = [farmer, baker, builder, parent, child, elder]

    /// Eight frames are half a square.
    static let step: Float = 0.5 / 8
    /// Their bodies are turned a little to the viewer, but the feet go straight along the squares.
    static func pose(_ f: Folk, _ side: Side, _ frame: Frame) -> Pose {
        var p = f.pose(frame)
        let off = (side == .front ? -side.degrees : -90 - side.degrees) * .pi / 180
        for i in 0..<2 { let x = p.feet[i].x; p.feet[i].x = x * cos(off); p.feet[i].y += x * sin(off) }
        return p
    }
    static func look(_ f: Folk, _ side: Side, _ frame: Frame) -> Look {
        var l = Look("\(f.name)-\(side.rawValue)-\(frame.name)", size: 0, box: f.box) {
            let m = Model()
            m.put(.zero, z: f.degrees(side), scale: f.build.size) { f.dress(Figure(m, pose(f, side, frame), f.build, side, isFoe: false)) }
            return m
        }
        l.isTurned = true
        return l
    }

    // MARK: Bodies and steps

    private static let box = CGRect(x: -28, y: -20, width: 56, height: 66)
    /// Short, with a large head.
    private static func body(_ size: Float, skull: Float = 1.36) -> Build { Build(hip: 0.27, legs: 0.08, thigh: 0.14, shin: 0.14, thick: 0.066, shoe: V(0.115, 0.08, 0.055), shoulder: V(0, 0.165, 0.215), upper: 0.14, lower: 0.14, head: V(0.02, 0, 0.47), skull: skull, size: size) }
    /// Standing at ease, or a short calm step; the arms come after it.
    private static func gait(_ frame: Frame, _ size: Float, lean: Float = 5, _ more: (inout Pose, Float, Float) -> Void) -> Pose {
        var p = Pose()
        p.feet = [Foot(x: 0.02, y: 0.095), Foot(x: -0.02, y: -0.095)]
        var s: Float = 0, up: Float = 0
        if case .walk(let n) = frame {
            s = Moves.swing(n); up = Moves.bob(n)
            p.feet = Moves.feet(n, step * 2 / size, 0.11, wide: 0.085)
            p.hip = V(0.01, 0, 0.022 * up - 0.008); p.lean = lean; p.turn = -9 * s; p.roll = 3.5 * s; p.nod = -2 * up; p.sway = 0.04 - 0.02 * up
        }
        more(&p, s, up)
        return p
    }
    private static func cloth(_ hex: UInt32) -> Mat { Mat(color: rgb(hex), stuff: .cloth, shine: 0.1) }
    private static func skin(_ hex: UInt32) -> Mat { Mat(color: rgb(hex), stuff: .skin, shine: 0.3) }
    private static let white = cloth(0xFFF8EA), middle = V(0, 0, 0.145), chest = V(0.155, 0.17, 0.17)
    private static let black = Mat(color: rgb(0x2B211F), stuff: .straw, shine: 0.25), brown = Mat(color: rgb(0x6A3A1E), stuff: .straw, shine: 0.25), ginger = Mat(color: rgb(0xC9561E), stuff: .straw, shine: 0.3), grey = Mat(color: rgb(0xF4F1EA), stuff: .straw, shine: 0.2)

    private static func torso(_ f: Figure, _ k: Mat, belly: Float = 1) { f.m.melt(0.05) { f.m.ball(middle, chest, k); f.m.ball(V(0, 0, 0.04), V(0.15, 0.155, 0.11) * belly, k) } }
    /// Cloth over the chest between two heights.
    private static func band(_ f: Figure, _ from: Float, _ to: Float, _ k: Mat, out: Float = 1.08) {
        f.m.melt(0.004) { f.m.ball(middle, chest * out, k); f.m.box(V(0, 0, to + 0.3), V(0.5, 0.5, 0.3), k, r: 0.005, cut: true); f.m.box(V(0, 0, from - 0.3), V(0.5, 0.5, 0.3), k, r: 0.005, cut: true) }
    }
    private static func arms(_ f: Figure, _ sleeve: Mat, cuff: Mat, _ skin: Mat) { for i in 0..<2 { f.arm(i, 0.064, sleeve: sleeve, cuff: cuff, skin: skin, palm: 0.082) } }
    private static let skull = V(0.195, 0.2, 0.19)
    private static func head(_ f: Figure, _ skin: Mat, _ hair: Mat, _ work: @escaping () -> Void) {
        let m = f.m
        f.head {
            m.melt(0.05) { m.ball(.zero, skull, skin); m.ball(V(0.03, 0, -0.09), V(0.14, 0.15, 0.11), skin); for s in [Float(1), -1] { m.ball(V(0, s * 0.2, -0.02), V(0.035, 0.03, 0.045), skin) } }
            face(m, skin, hair)
            work()
        }
    }
    /// Large eyes, raised brows and a broad smile, so that they look kind from above too.
    private static func face(_ m: Model, _ skin: Mat, _ hair: Mat) {
        let white = Mat(color: rgb(0xFFFBF2), stuff: .gloss, shine: 0.5), dark = Mat(color: rgb(0x2A1A16), stuff: .gloss, shine: 0.9), blush = Mat(color: skin.color * V(1.02, 0.76, 0.7), stuff: .skin, shine: 0.3)
        func on(_ y: Float, _ z: Float, _ out: Float) -> V { V(skull.x * (max(0, 1 - y * y - z * z).squareRoot() + out), y * skull.y, z * skull.z) }
        for s in [Float(1), -1] {
            m.ball(on(0.37 * s, 0.1, -0.07), V(0.033, 0.05, 0.066), white); m.ball(on(0.34 * s, 0.08, 0.05), V(0.018, 0.034, 0.048), dark); m.ball(on(0.34 * s + 0.06, 0.22, 0.12), 0.0115, white)
            m.melt(0.01) { m.rod(on(0.2 * s, 0.6, 0.03), on(0.42 * s, 0.66, 0.03), 0.015, 0.018, hair); m.rod(on(0.42 * s, 0.66, 0.03), on(0.64 * s, 0.53, 0.02), 0.018, 0.012, hair) }
            m.ball(on(0.62 * s, -0.22, -0.09), V(0.028, 0.037, 0.028), blush)
        }
        m.ball(on(0, -0.1, 0.08), V(0.037, 0.036, 0.032), blush)
        m.melt(0.006) { m.ball(on(0, -0.42, 0), V(0.018, 0.062, 0.04), Mat(color: rgb(0x7A2A24), stuff: .gloss)); m.box(on(0, -0.42, 0) + V(0, 0, 0.045), V(0.1, 0.1, 0.035), white, r: 0.002, cut: true) }
        m.ball(on(0, -0.45, 0.035), V(0.014, 0.046, 0.011), white)
    }
    /// A place on the ground, as the chest sees it.
    private static func below(_ f: Figure, _ v: V) -> V { f.inChest(v - V(0, 0, f.b.hip) - f.p.hip) }
    /// A woven basket; z = 0 is its rim.
    private static func basket(_ m: Model, _ r: Float, _ high: Float, handle: Float) {
        let k = Kit.pale
        m.lathe(.zero, [SIMD2(0, -high), SIMD2(r * 0.74, -high), SIMD2(r, 0), SIMD2(0, -0.01)], k, r: 0.012)
        for i in 0..<3 { let t = Float(i) / 2; m.ring(V(0, 0, -high * t * 0.86), r * (1 - 0.22 * t), i == 0 ? 0.026 : 0.018, Kit.tone(k, i == 0 ? 1.15 : 0.78)) }
        if handle > 0 { m.melt(0.01) { for i in 0..<8 { func at(_ i: Int) -> V { let a = Float(i) / 8 * .pi; return V(cos(a) * r, 0, sin(a) * handle) }; m.rod(at(i), at(i + 1), 0.021, nil, Kit.tone(k, 0.85)) } } }
    }

    // MARK: The six

    private static let farmer = Folk(name: "folk0", box: box, build: body(0.64), pose: { gait($0, 0.64) { p, s, up in
        p.hands = [V(0.05 - 0.13 * s, 0.26, -0.02 + 0.02 * abs(s)), V(0.16 + 0.04 * s, -0.27, 0.12)]; p.aim = V(0.2 + 0.04 * s, -0.24, 1)
    } }, dress: { f in
        let m = f.m, denim = cloth(0x2C62C9), shirt = cloth(0xFFE9BC), skin = skin(0xF0AE82), straw = Kit.honey
        f.legs(denim, sock: denim, shoe: Kit.oak)
        f.hips { m.ball(V(0, 0, 0.02), V(0.16, 0.168, 0.1), denim) }
        f.chest {
            torso(f, shirt); band(f, -0.1, 0.11, denim)
            m.put(V(0.14, 0, 0.17), y: -14) { m.box(.zero, V(0.035, 0.088, 0.085), denim, r: 0.03); m.box(V(0.03, 0, -0.01), V(0.014, 0.045, 0.035), Kit.tone(denim, 0.72), r: 0.012) }
            for s in [Float(1), -1] {
                m.melt(0.01) { m.rod(V(0.145, s * 0.075, 0.24), V(0.03, s * 0.1, 0.315), 0.024, nil, denim); m.rod(V(0.03, s * 0.1, 0.315), V(-0.13, s * 0.05, 0.22), 0.024, nil, denim); m.rod(V(-0.13, s * 0.05, 0.22), V(-0.165, 0, 0.1), 0.024, nil, denim) }
                m.ball(V(0.165, s * 0.07, 0.235), 0.022, Kit.gold)
            }
            arms(f, shirt, cuff: shirt, skin)
            f.along(f.hand(1), f.inChest(f.p.aim)) {
                let iron = Kit.tone(Troops.steel, 0.95)
                m.rod(V(0, 0, -0.33), V(0, 0, 0.56), 0.03, nil, Kit.pale); m.rod(V(0, 0, 0.5), V(0, 0, 0.59), 0.04, nil, iron)
                m.melt(0.015) { m.rod(V(-0.13, 0, 0.62), V(0.13, 0, 0.62), 0.033, nil, iron); for x in [Float(-0.13), 0, 0.13] { m.rod(V(x, 0, 0.62), V(x * 1.1, 0, 0.88), 0.033, 0.017, iron) } }
                for i in 0..<3 { m.ball(V(0, 0.066, Float(i - 1) * 0.046), V(0.05, 0.028, 0.027), skin) }
            }
        }
        head(f, skin, ginger) {
            m.melt(0.03, rough: 0.008) { m.ball(V(-0.055, 0, -0.03), V(0.175, 0.212, 0.19), ginger) }
            // A short beard round the chin
            m.melt(0.03, rough: 0.006) { for i in -3...3 { let a = Float(i) * 0.42; m.ball(V(0.15 * cos(a), 0.185 * sin(a), -0.185 + 0.04 * abs(Float(i))), 0.042, ginger) } }
            m.put(V(-0.035, 0, 0.11), y: -17) {
                m.lathe(.zero, [SIMD2(0, -0.01), SIMD2(0.2, -0.005), SIMD2(0.305, -0.025), SIMD2(0.305, 0), SIMD2(0.2, 0.03), SIMD2(0, 0.03)], straw, r: 0.014, rough: 0.006)
                m.ring(V(0, 0, -0.012), 0.297, 0.02, Kit.tone(straw, 0.84)); m.ring(V(0, 0, 0.002), 0.245, 0.016, Kit.tone(straw, 0.9))
                m.ball(V(0, 0, 0.03), V(0.19, 0.19, 0.155), straw, rough: 0.006); m.ring(V(0, 0, 0.045), 0.183, 0.03, cloth(0xD63B2C))
            }
        }
    })

    private static let baker = Folk(name: "folk1", box: box, build: body(0.63), pose: { gait($0, 0.63, lean: 2) { p, s, up in
        p.hands = [V(0.215, 0.13, 0.06 + 0.012 * up), V(0.215, -0.13, 0.06 + 0.012 * up)]; p.turn *= 0.5
    } }, dress: { f in
        let m = f.m, red = cloth(0xE23A5E), skin = skin(0x9A5A36)
        f.legs(Kit.tone(white, 0.95), sock: Kit.tone(white, 0.95), shoe: cloth(0x8C2A44))
        f.hips { m.ball(V(0, 0, 0.02), V(0.165, 0.172, 0.11), red) }
        f.chest {
            torso(f, red, belly: 1.06)
            // The apron in front, its bow behind
            m.melt(0.01) { m.ball(V(0.02, 0, 0.145), chest * V(1.02, 0.84, 1), white); m.ball(V(0.03, 0, 0.02), V(0.16, 0.155, 0.16), white); m.box(V(-0.47, 0, 0), V(0.5, 0.5, 0.6), white, r: 0.005, cut: true) }
            m.ring(V(0, 0, 0.055), 0.164, 0.022, white)
            for s in [Float(1), -1] { m.ball(V(-0.185, s * 0.055, 0.065), V(0.025, 0.055, 0.035), white); m.rod(V(-0.185, s * 0.015, 0.05), V(-0.2 - f.p.sway * 0.5, s * 0.045, -0.06), 0.018, 0.024, white) }
            arms(f, red, cuff: Kit.tone(red, 0.82), skin)
            m.put(f.mixed(f.hand(0), f.hand(1), 0.5) + V(0.05, 0, 0.045), y: -f.p.lean) {
                basket(m, 0.155, 0.13, handle: 0)
                // Loaves
                let crust = Mat(color: rgb(0xE5973A), stuff: .gloss, shine: 0.25), baked = Mat(color: rgb(0xB9652B), stuff: .gloss, shine: 0.4)
                m.ball(V(0.05, 0.07, 0.035), V(0.085, 0.07, 0.06), crust); m.ball(V(0.03, -0.075, 0.035), V(0.085, 0.07, 0.058), baked); m.ball(V(-0.07, 0, 0.03), V(0.07, 0.07, 0.05), crust)
                m.rod(V(-0.05, 0.05, 0), V(-0.01, 0.16, 0.17), 0.04, 0.034, crust); m.rod(V(-0.03, -0.03, 0), V(0.03, -0.11, 0.16), 0.04, 0.034, crust)
                for k in 0..<2 { let t = Float(k); m.rod(V(0.025 + t * 0.045, 0.045, 0.09), V(0.045 + t * 0.045, 0.1, 0.085), 0.011, nil, white) }
            }
        }
        head(f, skin, black) {
            m.melt(0.03, rough: 0.006) { m.ball(V(-0.055, 0, -0.01), V(0.175, 0.21, 0.19), black); m.ball(V(-0.22, 0, -0.06), V(0.075, 0.085, 0.08), black) }
            m.ring(V(-0.2, 0, -0.04), 0.05, 0.02, red)
            for s in [Float(1), -1] { m.ball(V(0.02, s * 0.235, -0.08), 0.026, Kit.gold) }
            // A puffed cap
            m.put(V(-0.02, 0, 0.1), y: -9) {
                m.lathe(.zero, [SIMD2(0, -0.01), SIMD2(0.188, -0.01), SIMD2(0.198, 0.085), SIMD2(0, 0.085)], white, r: 0.025)
                m.melt(0.045) { m.ball(V(0, 0, 0.15), V(0.18, 0.18, 0.1), white); for i in 0..<7 { let a = Float(i) / 7 * 2 * .pi; m.ball(V(cos(a) * 0.14, sin(a) * 0.14, 0.15), V(0.105, 0.105, 0.09), white) } }
            }
        }
    })

    private static let builder = Folk(name: "folk2", box: CGRect(x: -30, y: -20, width: 60, height: 66), build: body(0.65), pose: { gait($0, 0.65) { p, s, up in
        p.hands = [V(0.14, 0.2, 0.235), V(0.05 + 0.13 * s, -0.27, -0.02 + 0.02 * abs(s))]; p.turn *= 0.6
    } }, dress: { f in
        let m = f.m, orange = cloth(0xF56A14), light = cloth(0xFFEE9A), shirt = cloth(0xF3EDE0), skin = skin(0xC98352), navy = cloth(0x3B4A6B), yellow = Mat(color: rgb(0xFFC814), stuff: .gloss, shine: 0.5)
        f.legs(navy, sock: navy, shoe: Kit.pale)
        f.hips { m.ball(V(0, 0, 0.02), V(0.16, 0.168, 0.1), navy) }
        f.chest {
            torso(f, shirt)
            m.melt(0.006) { m.ball(middle, chest * 1.07, orange); m.ball(V(0, 0, 0.05), V(0.17, 0.178, 0.1), orange); m.box(V(0.2, 0, 0.2), V(0.16, 0.035, 0.3), orange, r: 0.02, cut: true); m.box(V(0, 0, -0.3), V(0.5, 0.5, 0.29), orange, r: 0.01, cut: true) }
            band(f, 0.07, 0.115, light, out: 1.11)
            m.lathe(V(0, 0, 0.0), [SIMD2(0.14, -0.02), SIMD2(0.178, -0.02), SIMD2(0.178, 0.02), SIMD2(0.14, 0.02)], Kit.oak, r: 0.01); m.box(V(0.178, 0, 0), V(0.015, 0.035, 0.028), Kit.gold, r: 0.01)
            // A hammer in the belt
            m.rod(V(-0.05, 0.195, 0.03), V(-0.05, 0.2, -0.13), 0.02, nil, Kit.pale); m.box(V(-0.05, 0.2, 0.045), V(0.06, 0.026, 0.028), Troops.steel, r: 0.012)
            arms(f, shirt, cuff: orange, skin)
            m.put(V(-0.03, 0.25, 0.325), z: f.p.turn * -0.9, y: -f.p.lean + 7) {
                m.box(.zero, V(0.62, 0.07, 0.03), Mat(color: rgb(0xE9AE62), stuff: .wood), r: 0.012)
                for x in [Float(-0.5), 0.5] { for y in [Float(-0.03), 0.03] { m.ball(V(x, y, 0.03), 0.012, Kit.iron) } }
            }
            m.ball(f.hand(0) + V(0, 0.01, 0.02), V(0.07, 0.085, 0.07), skin)
        }
        head(f, skin, black) {
            m.melt(0.03, rough: 0.006) { m.ball(V(-0.055, 0, -0.03), V(0.172, 0.208, 0.185), black) }
            for s in [Float(1), -1] { m.melt(0.02) { m.ball(V(0.2, s * 0.035, -0.063), V(0.035, 0.05, 0.03), black); m.ball(V(0.18, s * 0.09, -0.072), V(0.03, 0.045, 0.022), black) } }
            m.put(V(-0.025, 0, 0.085), y: -13) {
                m.melt(0.006) { m.ball(.zero, V(0.225, 0.232, 0.19), yellow); m.box(V(0, 0, -0.2), V(0.4, 0.4, 0.2), yellow, r: 0.01, cut: true) }
                m.ring(V(0, 0, 0.005), 0.222, 0.026, Kit.tone(yellow, 0.92)); m.ball(V(0.2, 0, 0.0), V(0.125, 0.165, 0.022), yellow)
                m.melt(0.02) { for i in 0..<8 { func at(_ i: Int) -> V { let a = 0.25 + Float(i) / 8 * 2.64; return V(cos(a) * 0.222, 0, sin(a) * 0.19) }; m.rod(at(i), at(i + 1), 0.034, nil, yellow) } }
            }
        }
    })

    private static let parent = Folk(name: "folk3", box: box, build: body(0.63), pose: { gait($0, 0.63, lean: 3) { p, s, up in
        p.hands = [V(0.1 - 0.05 * s, 0.265, 0.03 + 0.01 * up), V(0.05 + 0.13 * s, -0.27, -0.01)]
    } }, dress: { f in
        let m = f.m, p = f.p, violet = cloth(0x7B3FC4), lilac = cloth(0xF7D9FF), scarf = cloth(0xFF7FB0), skin = skin(0xE0A070)
        f.legs(skin, sock: white, shoe: cloth(0x4E2A7A))
        f.hips {
            m.melt(0.03) {
                m.lathe(.zero, [SIMD2(0, 0.09), SIMD2(0.13, 0.08), SIMD2(0.2, -0.08), SIMD2(0.215, -0.125), SIMD2(0, -0.125)], violet)
                for i in 0..<12 { let a = Float(i) / 12 * 2 * .pi, d = V(cos(a), sin(a), 0); m.rod(d * 0.13 + V(0, 0, 0.05), d * 0.205 + V(-p.sway * 0.6, 0, -0.115), 0.024, 0.042, violet) }
            }
            m.melt(0.01) { for i in 0..<20 { func at(_ i: Int) -> V { let a = Float(i) / 20 * 2 * .pi; return V(cos(a) * 0.235 - p.sway * 0.6, sin(a) * 0.235, -0.135) }; m.rod(at(i), at(i + 1), 0.02, nil, lilac) } }
        }
        f.chest {
            torso(f, violet); m.ring(V(0, 0, 0.055), 0.158, 0.026, lilac)
            arms(f, violet, cuff: lilac, skin)
            // Shopping: a loaf, carrots, apples
            m.put(f.hand(0) + V(0.01, 0.045, -0.17), z: -p.turn, y: -p.lean) {
                basket(m, 0.135, 0.12, handle: 0.175)
                m.ball(V(0.05, 0.05, 0.02), 0.055, Mat(color: rgb(0xE23A2A), stuff: .gloss, shine: 0.5)); m.ball(V(-0.055, 0.055, 0.015), 0.052, Mat(color: rgb(0xFFC42E), stuff: .gloss, shine: 0.4)); m.ball(V(0, -0.06, 0.02), V(0.1, 0.05, 0.05), Mat(color: rgb(0xE5973A), stuff: .gloss, shine: 0.25))
                m.melt(0.015, rough: 0.008) { for d in [V(-0.1, 0.01, 0.13), V(-0.15, 0.03, 0.09), V(-0.08, -0.03, 0.1)] { m.rod(V(-0.05, 0, 0), d, 0.025, 0.035, Mat(color: rgb(0x4FA82F), stuff: .leaf)) } }
            }
            m.ball(f.hand(0), V(0.085, 0.07, 0.075), skin)
        }
        head(f, skin, brown) {
            m.melt(0.03, rough: 0.005) { m.ball(V(-0.03, 0, 0.0), V(0.19, 0.205, 0.2), brown); m.ball(V(0.125, 0.065, 0.135), V(0.045, 0.095, 0.035), brown); m.ball(V(0.125, -0.07, 0.135), V(0.045, 0.09, 0.035), brown) }
            // The scarf leaves the face free and is knotted under the chin
            m.melt(0.012) {
                m.ball(V(-0.05, 0, 0.005), V(0.235, 0.24, 0.235), scarf); m.ball(V(-0.17, 0, -0.13), V(0.1, 0.13, 0.1), scarf)
                m.put(V(0.28, 0, -0.075), y: 14) { m.ball(.zero, V(0.24, 0.19, 0.225), scarf, cut: true) }
            }
            for s in [Float(1), -1] { m.melt(0.01) { m.rod(V(0.02, s * 0.21, -0.07), V(0.1, s * 0.06, -0.215), 0.035, 0.03, scarf); m.ball(V(0.12, s * 0.055, -0.24), V(0.025, 0.055, 0.035), scarf) } }
            for (y, z, x) in [(0.0, 0.2, 0.05), (0.14, 0.17, -0.02), (-0.14, 0.17, -0.02), (0.22, 0.02, -0.08), (-0.22, 0.02, -0.08), (0.0, 0.19, -0.2), (0.13, 0.05, -0.24), (-0.13, 0.05, -0.24), (0.0, -0.05, -0.28), (0.18, -0.11, -0.16)] as [(Float, Float, Float)] {
                let d = simd_normalize(V(x + 0.05, y, z)), r = V(0.235, 0.24, 0.235); m.ball(V(-0.05, 0, 0.005) + d / simd_length(d / r), 0.03, white)
            }
        }
    })

    /// Skips: three frames on one foot, one in the air.
    private static let child = Folk(name: "folk4", box: CGRect(x: -26, y: -18, width: 52, height: 76), build: body(0.47, skull: 1.5), pose: { frame in
        var p = Pose()
        p.feet = [Foot(x: 0.02, y: 0.095), Foot(x: -0.02, y: -0.095)]; p.hands = [V(0.06, 0.27, -0.01), V(0.1, -0.29, 0.29)]; p.look = 4
        if case .walk(let n) = frame {
            let s = cos(Float(n - 1) / 8 * 2 * .pi), one = step / 0.47
            p.feet = (0..<2).map { i in
                let t = (n + i * 4) % 8, y: Float = i == 0 ? 0.08 : -0.08
                if t < 3 { return Foot(x: one * Float(1 - t), y: y) }
                let u = Float(t - 2) / 6
                return Foot(x: mix(-one * 1.25, one * 1.15, u), y: y, z: 0.04 + 0.16 * sin(.pi * u), tip: mix(46, -24, u))
            }
            let air: Float = n % 4 == 3 ? 1 : n % 4 == 1 ? -0.35 : 0.2
            p.hip = V(0.01, 0, 0.05 * air); p.lean = 9; p.turn = -12 * s; p.roll = 4 * s; p.nod = -5; p.sway = 0.06 - 0.03 * air
            p.hands = [V(0.05 - 0.17 * s, 0.27, 0.02 + 0.05 * abs(s)), V(0.1 + 0.03 * s, -0.29, 0.29)]
        }
        return p
    }, dress: { f in
        let m = f.m, p = f.p, yellow = cloth(0xFFC928), blue = cloth(0x2F6FD0), skin = skin(0x7D4A2E), red = Mat(color: rgb(0xEE2F38), stuff: .gloss, shine: 0.7)
        f.legs(blue, sock: skin, shoe: cloth(0xF2F0EA))
        f.hips { m.ball(V(0, 0, 0.02), V(0.16, 0.168, 0.1), blue) }
        f.chest {
            torso(f, yellow); band(f, 0.07, 0.12, white, out: 1.03); band(f, 0.17, 0.22, white, out: 1.03)
            arms(f, yellow, cuff: skin, skin)
            // The balloon trails behind
            let h = f.hand(1), knot = h + f.inChest(V(-0.02 - p.sway * 2, -0.1, 0.62 - p.sway * 0.3)), up = f.inChest(V(-0.1 - p.sway, 0, 1)), bend = f.mixed(h, knot, 0.5) + V(0.03, 0, 0)
            m.melt(0.01) { m.rod(h, bend, 0.019, nil, white); m.rod(bend, knot, 0.019, nil, white) }
            m.melt(0.05) { m.ball(knot + up * 0.26, V(0.24, 0.24, 0.255), red); m.ball(knot + up * 0.07, V(0.075, 0.075, 0.08), red) }
            m.ball(knot + up * 0.0, V(0.04, 0.04, 0.025), Kit.tone(red, 0.8))
        }
        head(f, skin, black) {
            m.melt(0.02, rough: 0.008) {
                m.ball(V(-0.05, 0, 0.02), V(0.18, 0.205, 0.19), black)
                for k in 0..<30 { let z = 1 - 1.25 * (Float(k) + 0.5) / 30, a = Float(k) * 2.4, q = (1 - z * z).squareRoot(), d = V(cos(a) * q, sin(a) * q, z); if d.x < 0.55 || d.z > 0.72 { m.ball(V(-0.03, 0, 0.03) + d * V(0.19, 0.205, 0.195), 0.06, Kit.tone(black, k % 2 == 0 ? 1 : 1.35)) } }
            }
        }
    })

    private static let elder = Folk(name: "folk5", box: box, build: body(0.61), pose: { gait($0, 0.61, lean: 13) { p, s, up in
        p.hands = [V(0.21 - 0.07 * s, 0.25, 0.06), V(0.05 + 0.09 * s, -0.26, -0.01)]
        if p.lean == 0 { p.lean = 9 }
        p.hip.x -= 0.03; p.turn *= 0.6
    } }, dress: { f in
        let m = f.m, p = f.p, tweed = Mat(color: rgb(0xC26A2C), stuff: .plaid, shine: 0.1), skin = skin(0xF7C7A4), trousers = cloth(0x54483F)
        f.legs(trousers, sock: trousers, shoe: Kit.oak)
        f.hips { m.melt(0.03) { m.lathe(.zero, [SIMD2(0, 0.08), SIMD2(0.14, 0.07), SIMD2(0.185, -0.075), SIMD2(0, -0.075)], tweed); m.ball(V(-0.02, 0, 0), V(0.15, 0.165, 0.09), tweed) } }
        f.chest {
            torso(f, tweed)
            m.melt(0.004) { m.ball(middle, chest * 1.02, white); m.box(V(-0.38, 0, 0), V(0.5, 0.5, 0.6), white, r: 0.005, cut: true); m.box(V(0, 0, -0.17), V(0.5, 0.5, 0.3), white, r: 0.005, cut: true) }
            for z in [Float(0.02), 0.09] { m.ball(V(0.165, 0, z), 0.02, Kit.gold) }
            for s in [Float(1), -1] { m.ball(V(0.165, s * 0.045, 0.235), V(0.025, 0.045, 0.034), cloth(0xC8242E)) }
            arms(f, tweed, cuff: Kit.tone(tweed, 1.35), skin)
            // The cane goes along with the other foot
            let h = f.hand(0), o = p.feet[1], end = below(f, V(o.x + 0.16, 0.25, max(0.02, o.z * 0.55))), up = simd_normalize(h - end), top = h + up * 0.07
            m.rod(end, top, 0.026, nil, Kit.oak); m.rod(end, end + up * 0.03, 0.034, nil, black)
            m.melt(0.012) { m.rod(top, top + f.inChest(V(-0.03, 0, 0.045)), 0.03, nil, Kit.oak); m.rod(top + f.inChest(V(-0.03, 0, 0.045)), top + f.inChest(V(-0.1, 0, 0.03)), 0.03, 0.028, Kit.oak) }
            m.ball(h, V(0.085, 0.085, 0.07), skin)
        }
        head(f, skin, grey) {
            m.melt(0.03, rough: 0.007) { m.ball(V(-0.075, 0, -0.04), V(0.155, 0.212, 0.165), grey); for s in [Float(1), -1] { m.ball(V(-0.03, s * 0.19, 0.0), V(0.08, 0.05, 0.085), grey) } }
            // Moustache and beard
            m.melt(0.025, rough: 0.006) { m.ball(V(0.14, 0, -0.2), V(0.075, 0.1, 0.085), grey); for s in [Float(1), -1] { m.ball(V(0.1, s * 0.11, -0.15), V(0.06, 0.06, 0.07), grey); m.ball(V(0.195, s * 0.05, -0.075), V(0.035, 0.06, 0.028), grey) } }
            let gold = Kit.gold
            for s in [Float(1), -1] { m.put(V(0.207, s * 0.08, 0.02), z: s * 20, y: 90) { m.ring(.zero, 0.064, 0.0135, gold) }; m.rod(V(0.19, s * 0.14, 0.025), V(0.02, s * 0.215, 0.02), 0.012, nil, gold) }
            m.rod(V(0.225, 0.02, 0.025), V(0.225, -0.02, 0.025), 0.013, nil, gold)
        }
    })
}

/// The animals. They look along x like the people.
enum Herd {
    struct Animal: Sendable {
        let name: String, size: Float, box: CGRect
        /// Of leg `i` (front left, front right, back left, back right; a hen has the first two) in this frame: forward and lifted, in squares.
        let hoof: @Sendable (Int, Int) -> (x: Float, z: Float)
        let build: @Sendable (Model, Frame, (Int) -> V) -> Void
    }
    static let all = [hen, cow, sheep]
    /// Four frames are 0.4 squares.
    static let step: Float = 0.1

    static func feet(_ a: Animal, _ frame: Frame) -> (Int) -> V {
        guard case .walk(let n) = frame else { return { _ in .zero } }
        return { i in let h = a.hoof(i, n); return V(h.x, 0, h.z) / a.size }
    }
    static func look(_ a: Animal, _ side: Side, _ frame: Frame) -> Look {
        var l = Look("\(a.name)-\(side.rawValue)-\(frame.name)", size: 0, box: a.box) {
            let m = Model()
            m.put(.zero, z: side == .front ? 0 : -90, scale: a.size) { a.build(m, frame, feet(a, frame)) }
            return m
        }
        l.isTurned = true
        return l
    }
    /// Legs across from each other go together.
    private static func pair(_ i: Int) -> Int { i == 0 || i == 3 ? 0 : 2 }
    /// Long steps: down in front, below, down behind, then lifted past the other pair.
    private static func long(_ i: Int, _ n: Int) -> (x: Float, z: Float) { [(step, 0), (0, 0), (-step, 0), (0, 0.045)][(n + pair(i)) % 4] }
    /// Quick steps: two frames on the ground, two in the air.
    private static func quick(_ i: Int, _ n: Int) -> (x: Float, z: Float) { [(step / 2, 0), (-step / 2, 0), (-step * 0.35, 0.04), (step * 0.4, 0.035)][(n + pair(i)) % 4] }
    private static func eye(_ m: Model, _ p: V, _ d: V, _ r: Float) {
        let d = simd_normalize(d)
        m.ball(p, r, Food.milk); m.ball(p + d * r * 0.42, r * 0.84, Mat(color: rgb(0x2A1A16), stuff: .gloss, shine: 0.9)); m.ball(p + d * r * 1.1 + V(0, 0, r * 0.35), r * 0.24, Food.milk)
    }

    private static let hen = Animal(name: "hen", size: 0.56, box: CGRect(x: -22, y: -16, width: 46, height: 42), hoof: { i, n in quick(i, n) }) { m, frame, foot in
        let coat = Food.milk, beak = Food.beak, red = Mat(color: rgb(0xE5281F), stuff: .gloss, shine: 0.3)
        var bob: Float = 0, up: Float = 0, isPecking = true
        if case .walk(let n) = frame { bob = n % 2 == 0 ? 0.045 : -0.02; up = n % 2 == 0 ? 0 : 0.02; isPecking = false }
        for (i, e) in [Float(1), -1].enumerated() {
            let f = V(0.01, e * 0.07, 0.02) + foot(i), k = Figure.joint(V(0, e * 0.06, 0.2 + up), f, 0.11, 0.11, V(-1, 0, 0))
            m.melt(0.01) { m.rod(V(0, e * 0.06, 0.2 + up), k, 0.03, 0.022, beak); m.rod(k, f, 0.022, nil, beak); for a in [Float(-0.6), 0, 0.6] { m.rod(f, f + V(cos(a) * 0.085, sin(a) * 0.085, -0.004), 0.02, 0.014, beak) } }
        }
        m.put(V(0, 0, 0.27 + up), y: isPecking ? 24 : 0) {
            let neck = isPecking ? V(0.23, 0, -0.03) : V(0.16 + bob, 0, 0.21)
            m.melt(0.05) { m.ball(.zero, V(0.2, 0.16, 0.155), coat); m.rod(V(0.08, 0, 0.05), neck, 0.11, 0.088, coat); m.rod(V(-0.1, 0, 0.03), V(-0.23, 0, 0.14), 0.1, 0.055, coat) }
            for k in [-1, 0, 1] as [Float] { m.rod(V(-0.17, k * 0.04, 0.1), V(-0.31, k * 0.085, 0.24 - abs(k) * 0.04), 0.042, 0.034, Kit.tone(coat, 0.86)) }
            for e in [-1, 1] as [Float] { m.put(V(-0.03, e * 0.145, 0.01), y: 12) { m.ball(.zero, V(0.125, 0.035, 0.085), Kit.tone(coat, 0.88)); m.ball(V(-0.065, e * 0.005, -0.015), V(0.085, 0.036, 0.055), Kit.tone(coat, 0.78)) } }
            m.put(neck, y: isPecking ? 34 : 0) {
                for (x, z, r) in [(0.065, 0.085, 0.042), (0.01, 0.11, 0.052), (-0.05, 0.085, 0.045)] as [(Float, Float, Float)] { m.ball(V(x, 0, z), V(r, r * 0.75, r * 1.1), red) }
                for e in [-1, 1] as [Float] { eye(m, V(0.05, e * 0.064, 0.02), V(0.6, e, 0.15), 0.031) }
                m.rod(V(0.07, 0, -0.005), V(0.165, 0, -0.03), 0.042, 0.008, beak); m.ball(V(0.075, 0, -0.075), V(0.027, 0.03, 0.045), red)
            }
        }
    }

    private static let cow = Animal(name: "cow", size: 0.5, box: CGRect(x: -34, y: -26, width: 72, height: 66), hoof: { i, n in long(i, n) }) { m, frame, foot in
        let milk = Food.milk, rust = Kit.tone(Food.rust, 0.92)
        var up: Float = 0, swing: Float = 0
        if case .walk(let n) = frame { up = n % 2 == 0 ? -0.015 : 0.02; swing = [1, 0, -1, 0][n] }
        for i in 0..<4 {
            let x: Float = i < 2 ? 0.23 : -0.23, y: Float = i % 2 == 0 ? 0.115 : -0.115, f = V(x, y, 0.045) + foot(i), a = V(x, y, 0.38 + up), half = max(simd_length(f - a) * 0.503, foot(i).z > 0 ? 0.163 : 0), k = Figure.joint(a, f, half, half, V(i < 2 ? 1 : -1, 0, 0))
            m.melt(0.03) { m.rod(a, k, 0.088, 0.068, milk); m.rod(k, f + V(0, 0, 0.06), 0.068, 0.064, milk) }
            m.rod(f + V(0, 0, 0.04), f + V(0.01, 0, -0.005), 0.066, 0.072, Food.face)
        }
        m.put(V(0, 0, up)) {
            m.melt(0.08) { m.box(V(0, 0, 0.48), V(0.36, 0.205, 0.195), milk, r: 0.16); m.rod(V(0.25, 0, 0.54), V(0.38, 0, 0.66), 0.16, 0.11, milk) }
            for e in [-1, 1] as [Float] { m.ball(V(-0.17, e * 0.165, 0.53), V(0.145, 0.055, 0.125), rust); m.ball(V(0.12, e * 0.165, 0.45), V(0.095, 0.055, 0.1), rust) }
            m.ball(V(0.03, 0, 0.655), V(0.15, 0.13, 0.045), rust); m.ball(V(-0.16, 0, 0.29), V(0.11, 0.1, 0.07), Food.pink)
            let t = V(-0.43 - abs(swing) * 0.02, swing * 0.09, 0.34); m.rod(V(-0.35, 0, 0.6), t, 0.027, 0.022, milk); m.ball(t - V(0.005, 0, 0.04), V(0.045, 0.045, 0.075), rust)
            m.put(V(0.35, 0, 0.58), y: 48) { m.ring(.zero, 0.14, 0.028, Mat(color: rgb(0xE5281F), stuff: .cloth)) }
            m.ball(V(0.47, 0, 0.47 + swing * 0.01), V(0.058, 0.058, 0.062), Kit.gold)
            m.put(V(0.42, 0, 0.76 + up * 0.6), z: frame == .stand ? 16 : 0, y: 4 + up * 150, scale: 1.25) { Food.cowHead(m, rust); for e in [-1, 1] as [Float] { eye(m, V(0.1, e * 0.072, 0.045), V(1, e * 0.7, 0.1), 0.036) } }
        }
    }

    private static let sheep = Animal(name: "sheep", size: 0.52, box: CGRect(x: -30, y: -22, width: 62, height: 54), hoof: { i, n in quick(i, n) }) { m, frame, foot in
        let wool = Food.wool, face = Food.face
        var up: Float = 0
        if case .walk(let n) = frame { up = n % 2 == 0 ? 0 : 0.025 }
        for i in 0..<4 { let x: Float = i < 2 ? 0.14 : -0.14, y: Float = i % 2 == 0 ? 0.1 : -0.1; m.rod(V(x, y, 0.24 + up), V(x, y, 0.045) + foot(i), 0.055, 0.05, face) }
        m.put(V(0, 0, up)) {
            m.ball(V(0, 0, 0.35), V(0.25, 0.195, 0.185), Kit.tone(wool, 0.85))
            for k in 0..<46 { let z = 1 - 2 * (Float(k) + 0.5) / 46, a = Float(k) * 2.4, q = (1 - z * z).squareRoot(); m.ball(V(cos(a) * q * 0.25, sin(a) * q * 0.195, 0.35 + z * 0.18), 0.08 * m.luck.any(0.92, 1.12), Kit.tone(wool, m.luck.any(0.93, 1.03))) }
            m.ball(V(-0.33, 0, 0.38), 0.07, wool)
            m.put(V(0.33, 0, 0.48), y: up * 200, scale: 1.25) {
                m.melt(0.03) { m.ball(.zero, V(0.095, 0.09, 0.105), face); m.ball(V(0.075, 0, -0.05), V(0.07, 0.065, 0.055), face) }
                for e in [-1, 1] as [Float] { m.rod(V(-0.01, e * 0.07, 0.03), V(-0.02, e * 0.19, -0.01), 0.036, 0.032, face); eye(m, V(0.078, e * 0.052, 0.03), V(1, e * 0.7, 0.1), 0.034); m.ball(V(0.14, e * 0.022, -0.045), 0.01, Kit.tone(face, 0.4)) }
                for (x, y, z) in [(0, 0, 0.11), (0.05, 0.03, 0.095), (0.05, -0.035, 0.095), (-0.05, 0.05, 0.09), (-0.05, -0.05, 0.09)] as [(Float, Float, Float)] { m.ball(V(x, y, z), 0.055, wool) }
            }
        }
    }
}
