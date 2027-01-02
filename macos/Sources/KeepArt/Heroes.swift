import CoreGraphics
import simd

/// A hero: a `Folk` a third taller than the others. Some come for one side only.
struct Hero: Sendable {
    let folk: Folk, hasFoe: Bool
    /// The picture for its card, in points.
    var card = CGRect(x: -96, y: 60, width: 200, height: 184)
    /// What stays on the ground beside it, also when it falls.
    var beside: @Sendable (Figure) -> Void = { _ in }
}

/// The heroes of the clans, a set of their own. They are no troops yet, so they are not in `Troops.folk`.
enum Heroes {
    static let first = [Knight.hero, Mage.hero, Frost.hero, Witch.hero, Hunter.hero, Tamer.hero]
    static let second = [Druid.hero, Paladin.hero, Rogue.hero, Necromancer.hero, Bard.hero, Smith.hero]
    static func looks(_ h: Hero) -> [Look] {
        let f = h.folk
        return (h.hasFoe ? [false, true] : [false]).flatMap { isFoe in Side.allCases.flatMap { side in
            Frame.all.map { frame in look("\(f.name)-\(side.rawValue)-\(frame.name)", f.box, isFoe) { m in
                m.put(.zero, z: f.degrees(side), scale: f.build.size) { let g = Figure(m, f.pose(frame), f.build, side, isFoe: isFoe); f.dress(g); h.beside(g) }
            } } + [look("\(f.name)-\(side.rawValue)-fallen", CGRect(x: -96, y: -66, width: 192, height: 150), isFoe) { m in
                // On its back, or on its face when seen from behind; it lies across the picture
                var p = Pose(); p.feet = [Foot(y: 0.14), Foot(x: 0.03, y: -0.11)]; p.hands = [V(0.05, 0.36, 0.12), V(0.04, -0.36, 0.16)]; p.aim = V(0.05, -0.35, 1); p.cover = V(1, 0.3, 0); p.look = 20
                let s: Float = side == .front ? 1 : -1, g = Figure(m, p, f.build, side, isFoe: isFoe)
                m.put(V(0.707, -0.707, 0) * 0.68 * f.build.size + V(0, 0, 0.2), z: side == .front ? -45 : 135, y: -84 * s, scale: f.build.size) { f.dress(g) }
                m.put(V(0.1, 0.1, 0), z: f.degrees(side), scale: f.build.size) { h.beside(g) }
            }]
        } } + (h.hasFoe ? [false, true] : [false]).map { isFoe in look("\(f.name)-portrait", h.card, isFoe) { m in
            m.put(.zero, z: 30, scale: 3.5) { f.dress(Figure(m, f.pose(.stand), f.build, .front, isFoe: isFoe)) }
        } }
    }
    private static func look(_ name: String, _ box: CGRect, _ isFoe: Bool, _ work: @escaping (Model) -> Void) -> Look {
        var l = Look(name + (isFoe ? "-foe" : ""), size: 0, box: box) { let m = Model(); work(m); return m }
        l.isTurned = true
        return l
    }

    // What several of them share

    /// Standing and walking; the hands swing round where they rest.
    static func going(_ f: Frame, _ left: V, _ right: V, _ aim: V, stride: Float = 0.17, wide: Float = 0.1) -> Pose {
        var p = Pose()
        p.feet = [Foot(x: 0.04, y: wide), Foot(x: -0.04, y: -wide)]; p.hands = [left, right]; p.aim = aim
        if case .walk(let n) = f {
            let s = Moves.swing(n), up = Moves.bob(n)
            p.feet = Moves.feet(n, stride, 0.11, wide: wide * 0.9); p.hip = V(0, 0, 0.022 * up); p.lean = 8; p.turn = -8 * s; p.roll = 2 * s; p.nod = -2 * up; p.sway = 0.07 - 0.03 * up
            p.hands = [left + V(-0.06 * s, 0, 0.015 * up), right + V(0.06 * s, 0, 0.015 * up)]; p.aim = aim + V(0.14 + 0.07 * s, 0, 0)
        }
        if case .strike = f { p.feet = [Foot(x: 0.13, y: wide), Foot(x: -0.13, y: -wide)] }
        return p
    }
    static func robe(_ f: Figure, _ mat: Mat, hem: Mat, belt: Mat, wide: Float = 0.2, low: Float = -0.33) {
        let m = f.m, back = V(-f.p.sway, 0, 0)
        m.melt(0.05) {
            m.rod(V(0, 0, 0.08), back * 0.5 + V(0, 0, low * 0.6), wide * 0.68, wide * 0.84, mat)
            for i in 0..<13 { let a = Float(i) / 13 * 2 * .pi, d = V(cos(a), sin(a), 0); m.rod(d * wide * 0.55 + V(0, 0, 0.02), d * wide * 0.95 + back * (0.6 - d.x * 0.3) + V(0, 0, low), 0.05, 0.04, Kit.tone(mat, i % 2 == 0 ? 0.88 : 1.05)) }
        }
        m.ring(back * 0.6 + V(0, 0, low + 0.01), wide * 1.07, 0.028, hem); m.ring(V(0, 0, 0.055), wide * 0.72, 0.03, belt)
    }
    /// From the shoulders down the back, in folds.
    static func cape(_ f: Figure, _ mat: Mat, wide: Float, long: Float, top: Float) {
        f.m.melt(0.04) { for i in 0..<7 { let y = (Float(i) - 3) / 3; f.m.rod(V(-0.1 + abs(y) * 0.05, y * wide * 0.72, top), V(-0.2 - f.p.sway * 1.6 + abs(y) * 0.05, y * wide, top - long + abs(y) * 0.03), 0.045, 0.05, Kit.tone(mat, i % 2 == 0 ? 0.86 : 1.06)) } }
    }
    static func fingers(_ m: Model, _ skin: Mat) { for i in 0..<3 { m.ball(V(0, 0.058, Float(i - 1) * 0.042), V(0.047, 0.027, 0.025), skin) } }
    static func head(_ f: Figure, _ r: V, skin: Mat, brows: Mat, ears: Bool = true, isCalm: Bool = true) {
        f.m.melt(0.05) { f.m.ball(.zero, r, skin); f.m.ball(V(0.03, 0, -0.085), r * V(0.76, 0.78, 0.6), skin); if ears { for s in [Float(1), -1] { f.m.ball(V(0, s * r.y, -0.02), V(0.035, 0.03, 0.045), skin) } } }
        f.face(r, brows, skin: skin, isCalm: isCalm)
    }
    static func skin(_ c: UInt32) -> Mat { Mat(color: rgb(c), stuff: .skin, shine: 0.3) }
    static func glow(_ c: UInt32, _ k: Float = 1) -> Mat { Mat(color: rgb(c) * k, stuff: .glow) }
    /// Tongues of fire that fly out along `d`, pale at their root on the viewer's side, with sparks ahead of them.
    static func burst(_ f: Figure, _ at: V, _ d: V, _ long: Float, _ r: Float, _ outer: Mat, _ core: Mat) {
        let m = f.m, side = simd_normalize(simd_cross(d, V(0.1, 0.2, 1))), up = simd_cross(side, d), eye = f.inChest(f.eye)
        for (mat, k, near) in [(outer, Float(1), Float(0)), (core, 0.56, r * 0.95)] { m.melt(0.025) {
            m.ball(at + d * r * 0.7 + eye * near, r * 0.95 * k, mat)
            for i in 0..<7 { let a = Float(i) * 0.9, out = side * cos(a) + up * sin(a), far: Float = i % 2 == 0 ? 1 : 0.72; m.rod(at + d * r + eye * near + out * r * 0.35 * k, at + d * long * far * (0.35 + 0.65 * k) + eye * near * 0.6 + (out * 1.5 + up * 0.5) * r * k, r * 0.6 * k, 0.006, mat) }
        } }
        for i in 0..<5 { let a = Float(i) * 2.3; m.ball(at + d * long * (0.7 + 0.1 * Float(i)) + (side * cos(a) + up * sin(a)) * r * 1.5, r * (0.2 - 0.02 * Float(i)), i % 2 == 0 ? core : outer) }
    }
}

/// Full plate, a tall plume, a large shield with a tower on it.
enum Knight {
    static let hero = Hero(folk: Folk(name: "knight", box: CGRect(x: -74, y: -46, width: 160, height: 178), build: build, pose: pose, dress: dress), hasFoe: true)
    static let build = Build(hip: 0.4, legs: 0.11, thigh: 0.19, shin: 0.19, thick: 0.078, shoe: V(0.135, 0.088, 0.058), shoulder: V(0, 0.235, 0.32), upper: 0.19, lower: 0.19, head: V(0.03, 0, 0.55), size: 1.24)
    static func pose(_ f: Frame) -> Pose {
        var p = Heroes.going(f, V(0.17, 0.33, 0.12), V(0.15, -0.36, 0.1), V(0.3, -0.12, 1), wide: 0.12); p.cover = V(0.9, 0.5, 0)
        guard case .strike(let n) = f else { return p }
        switch n {
        case 0: p.turn = -16; p.hands[1] = V(0.02, -0.36, 0.34); p.aim = V(-0.1, -0.3, 1)
        case 1: p.hip.x = -0.05; p.turn = -32; p.lean = -9; p.hands[1] = V(-0.06, -0.3, 0.58); p.aim = V(-0.7, -0.3, 0.8); p.sway = -0.03
        case 2: p.hip = V(0.08, 0, -0.03); p.turn = 24; p.lean = 16; p.hands = [V(0.06, 0.37, 0.14), V(0.34, -0.16, 0.34)]; p.aim = V(1, 0.05, 0.25); p.sway = 0.12; p.hit = 1
        case 3: p.hip = V(0.09, 0, -0.05); p.turn = 34; p.lean = 20; p.hands = [V(0.04, 0.37, 0.14), V(0.33, -0.08, 0.12)]; p.aim = V(0.9, 0.35, -0.3); p.sway = 0.07
        default: p.turn = 8; p.lean = 7; p.hands[1] = V(0.2, -0.32, 0.12); p.aim = V(0.8, -0.1, 0.6)
        }
        return p
    }
    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, steel = Mat(color: rgb(0xD3DEE9), stuff: .metal, shine: 0.7), dark = Kit.tone(Kit.iron, 0.9), gold = Kit.gold, skin = Heroes.skin(0x8A5233)
        f.legs(steel, sock: steel, shoe: Kit.tone(steel, 0.8))
        f.hips {
            m.lathe(.zero, [SIMD2(0, 0.08), SIMD2(0.16, 0.07), SIMD2(0.215, -0.09), SIMD2(0, -0.09)], steel); m.ring(V(0, 0, -0.085), 0.215, 0.022, gold)
            for s in [Float(1), -1] { m.put(V(s * 0.2 - p.sway * 0.4, 0, -0.06), y: -s * 12) { m.box(.zero, V(0.018, 0.085, 0.16), f.clan, r: 0.015); m.box(V(0, 0, -0.15), V(0.024, 0.088, 0.016), gold, r: 0.01) } }
        }
        f.chest {
            // The cape lies over the round back plate and the skirt, not in them
            m.melt(0.045) { for i in 0..<9 { let y = (Float(i) - 4) / 4, c = Kit.tone(f.clan, i % 2 == 0 ? 0.86 : 1.06), top = V(-0.1, y * 0.15, 0.37), mid = V(-0.235 + y * y * 0.06 - p.sway * 0.5, y * 0.215, 0.18); m.rod(top, mid, 0.045, c); m.rod(mid, V(-0.285 + y * y * 0.05 - p.sway * 1.6, y * 0.26, -0.24 + abs(y) * 0.03), 0.045, 0.052, c) } }
            m.melt(0.04) { m.ball(V(0.01, 0, 0.21), V(0.19, 0.225, 0.19), steel); m.ball(V(0, 0, 0.07), V(0.155, 0.17, 0.11), steel) }
            m.rod(V(0.195, 0, 0.1), V(0.19, 0, 0.3), 0.016, gold); m.ring(V(0, 0, 0.06), 0.165, 0.03, gold); m.ring(V(0.01, 0, 0.385), 0.12, 0.035, gold)
            for i in 0..<2 {
                let s: Float = i == 0 ? 1 : -1, a = f.shoulder(i), e = f.elbow(i)
                f.arm(i, 0.072, sleeve: dark, cuff: steel, skin: steel, palm: 0.082)
                m.ball(e, 0.085, steel)
                m.put(a + V(0, s * 0.02, 0.03), x: -s * 22) { m.ball(.zero, V(0.135, 0.13, 0.1), steel); m.ring(V(0, 0, -0.025), 0.13, 0.02, gold) }
            }
            f.along(f.hand(1), f.inChest(p.aim)) {
                m.rod(V(0, 0, -0.12), V(0, 0, 0.09), 0.027, Troops.leather); m.ball(V(0, 0, -0.14), 0.045, gold); m.rod(V(-0.13, 0, 0.1), V(0.13, 0, 0.1), 0.027, gold)
                m.slab(V(0, 0, 0.1), [SIMD2(-0.058, 0), SIMD2(0.058, 0), SIMD2(0.05, 0.5), SIMD2(0, 0.64), SIMD2(-0.05, 0.5)], 0.02, Kit.tone(steel, 1.1)); m.rod(V(0, 0, 0.14), V(0, 0, 0.58), 0.023, 0.014, Kit.tone(steel, 0.75))
                Heroes.fingers(m, steel)
            }
            m.put(f.hand(0) + V(0.06, 0.03, -0.02), z: atan2(p.cover.y, p.cover.x) * 180 / .pi - 90 - p.turn) {
                func shield(_ k: Float) -> [SIMD2<Float>] { [SIMD2(-0.2, 0.24), SIMD2(0, 0.29), SIMD2(0.2, 0.24), SIMD2(0.19, -0.02), SIMD2(0.11, -0.2), SIMD2(0, -0.31), SIMD2(-0.11, -0.2), SIMD2(-0.19, -0.02)].map { $0 * k } }
                m.slab(.zero, shield(1.1), 0.026, gold); m.slab(V(0, 0.02, 0), shield(0.95), 0.028, f.clan)
                // The crest: a tower with a star over it
                m.box(V(0, 0.05, -0.05), V(0.065, 0.016, 0.1), Troops.linen, r: 0.01); for x in [Float(-0.065), 0, 0.065] { m.box(V(x, 0.05, 0.07), V(0.02, 0.016, 0.03), Troops.linen, r: 0.008) }
                m.box(V(0, 0.064, -0.1), V(0.022, 0.01, 0.045), dark, r: 0.008); m.ball(V(0, 0.05, 0.16), V(0.036, 0.02, 0.036), gold)
            }
        }
        f.head {
            Heroes.head(f, V(0.172, 0.172, 0.17), skin: skin, brows: Mat(color: rgb(0x2A1712), stuff: .straw), ears: false)
            m.melt(0.008) { m.ball(V(-0.02, 0, 0.015), V(0.205, 0.212, 0.222), steel); m.box(V(-0.02, 0, -0.14), V(0.16, 0.18, 0.09), steel, r: 0.06); m.ball(V(0.2, 0, -0.03), V(0.16, 0.145, 0.15), steel, cut: true) }
            // The visor, pushed up
            m.put(V(0.03, 0, 0.1), y: -28) { m.melt(0.006) { m.ball(.zero, V(0.215, 0.228, 0.13), Kit.tone(steel, 0.86)); m.box(V(-0.2, 0, 0), V(0.22, 0.3, 0.3), steel, r: 0.01, cut: true) }; for y in [Float(-0.07), 0, 0.07] { m.box(V(0.19, y, 0.02), V(0.03, 0.014, 0.035), dark, r: 0.008) } }
            for s in [Float(1), -1] { m.ball(V(0.0, s * 0.215, 0.06), V(0.04, 0.025, 0.04), gold) }
            m.rod(V(-0.04, 0, 0.2), V(-0.04, 0, 0.28), 0.035, gold)
            func plume(_ i: Int) -> V { let t = Float(i) / 8; return V(-0.03 - 0.3 * t * t - p.sway * t, 0, 0.29 + 0.16 * sin(t * 2.6) - 0.2 * t * t) }
            m.melt(0.03, rough: 0.008) { for i in 0..<8 { let t = Float(i) / 8; m.rod(plume(i), plume(i + 1), 0.078 - 0.045 * t, 0.073 - 0.045 * t, Kit.tone(f.clan, 0.95 + 0.25 * t)) } }
        }
    }
}

/// An old man of fire: a wide robe in the clan's colour, a white beard, a staff that holds an ember.
enum Mage {
    static let hero = Hero(folk: Folk(name: "mage", box: CGRect(x: -74, y: -46, width: 184, height: 196), build: build, pose: pose, dress: dress), hasFoe: true)
    static let build = Build(hip: 0.43, legs: 0.08, thigh: 0.2, shin: 0.2, thick: 0.055, shoe: V(0.125, 0.075, 0.052), shoulder: V(0, 0.175, 0.3), upper: 0.19, lower: 0.19, head: V(0.05, 0, 0.5), skull: 1.02, size: 1.26)
    static func pose(_ f: Frame) -> Pose { var p = Stormcaller.pose(f); p.hands[1].y -= 0.05; if f == .stand { p.hands[0] = V(0.12, 0.3, 0.06) }; return p }
    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, ember = Heroes.glow(0xFF7A1E), core = Heroes.glow(0xFFD45A), skin = Heroes.skin(0x6B3F2A), white = Mat(color: rgb(0xF4F0EA), stuff: .straw, shine: 0.3), gold = Kit.gold, dark = Mat(color: rgb(0x4A2530), stuff: .cloth, shine: 0.1)
        // Knees that lift the robe are folds of the same cloth
        f.legs(f.clan, sock: f.clan, shoe: Troops.leather)
        f.hips { Heroes.robe(f, f.clan, hem: gold, belt: gold, wide: 0.235); m.box(V(0.2 - p.sway * 0.3, 0, -0.12), V(0.018, 0.055, 0.18), dark, r: 0.015); m.ball(V(0.215 - p.sway * 0.3, 0, -0.22), V(0.02, 0.03, 0.04), ember) }
        f.chest {
            m.melt(0.06) { m.ball(V(0, 0, 0.14), V(0.15, 0.17, 0.18), f.clan); m.ball(V(0, 0, 0.27), V(0.14, 0.195, 0.1), f.clan) }
            m.melt(0.02) { m.lathe(V(0, 0, 0.27), [SIMD2(0.05, 0.1), SIMD2(0.13, 0.09), SIMD2(0.25, -0.03), SIMD2(0.22, -0.055), SIMD2(0.06, 0.03)], dark) }; m.ring(V(0, 0, 0.235), 0.243, 0.018, gold)
            // A collar that stands up behind the head
            m.put(V(-0.1, 0, 0.36), y: -16) { for i in 0..<5 { let y = (Float(i) - 2) * 0.075; m.put(V(abs(y) * 0.5, y, 0), z: -y * 260) { m.slab(.zero, [SIMD2(-0.02, 0), SIMD2(0.02, 0), SIMD2(0.02, 0.2), SIMD2(-0.02, 0.2)], 0.048, i % 2 == 0 ? gold : dark) } } }
            for i in 0..<2 { let e = f.elbow(i), h = f.hand(i)
                m.melt(0.04) { m.rod(f.shoulder(i), e, 0.075, f.clan); m.rod(e, f.mixed(e, h, 0.75), 0.072, 0.1, f.clan); m.rod(f.mixed(e, h, 0.6), f.mixed(e, h, 0.55) + f.inChest(V(-0.03, 0, -0.15)), 0.075, 0.03, f.clan) }
                m.ball(f.mixed(e, h, 0.8), 0.083, gold); m.ball(h, 0.073, skin) }
            let d = simd_normalize(f.inChest(p.aim)), top = f.hand(1) + d * 0.62
            f.along(f.hand(1), d) {
                m.rod(V(0, 0, -0.5), V(0, 0, 0.5), 0.029, 0.032, Kit.oak); for z in [Float(-0.12), 0.12, 0.48] { m.ring(V(0, 0, z), 0.034, 0.014, gold) }
                m.melt(0.015) { for k in 0..<3 { m.put(.zero, z: Float(k) * 120) { m.rod(V(0, 0, 0.47), V(0.11, 0, 0.56), 0.027, Kit.oak); m.rod(V(0.11, 0, 0.56), V(0.085, 0, 0.72), 0.027, 0.01, Kit.oak) } } }
                Heroes.fingers(m, skin)
            }
            let up = f.inChest(V(0, 0, 1))
            m.ball(top, 0.07 + 0.02 * p.hit, core); m.melt(0.03) { m.ball(top + up * 0.07, 0.06, ember); m.ball(top + up * 0.15 + V(-p.sway * 0.5, 0, 0), 0.032 + 0.03 * p.hit, ember) }
            if p.hit > 0.5 { Heroes.burst(f, top + f.inChest(V(0.08, 0, 0)), f.inChest(simd_normalize(V(1, 0, -0.35))), 0.72 * p.hit, 0.115 * p.hit, ember, core) }
            m.ball(f.hand(0) + f.inChest(V(0.02, 0.03, 0.1)), 0.03 + 0.035 * p.hit, ember)
            m.lamps.append(Lamp(at: m.place(top + V(0.05, 0.1, 0)), color: V(3.0, 1.3, 0.3) * (0.6 + p.hit * 1.3), reach: 0.7 + p.hit * 0.5))
        }
        f.head {
            Heroes.head(f, V(0.175, 0.175, 0.185), skin: skin, brows: white)
            // Hair that burns upwards, and the beard
            m.melt(0.035, rough: 0.006) { m.ball(V(-0.07, 0, 0.05), V(0.155, 0.185, 0.17), white); for (x, y, h) in [(Float(-0.02), Float(0), Float(0.36)), (-0.06, 0.1, 0.29), (-0.06, -0.1, 0.29), (-0.14, 0.04, 0.31)] { m.rod(V(x - 0.03, y, 0.13), V(x - 0.06 - p.sway, y * 1.25, h), 0.075, 0.012, white) } }
            m.melt(0.03, rough: 0.006) { for s in [Float(1), -1] { m.rod(V(0.08, s * 0.13, -0.08), V(0.14, s * 0.05, -0.16), 0.055, white); m.rod(V(0.18, s * 0.01, -0.075), V(0.17, s * 0.11, -0.11), 0.03, 0.012, white) }; m.rod(V(0.14, 0, -0.16), V(0.15 - p.sway, 0, -0.42), 0.1, 0.02, white) }
            m.ring(V(0.13 - p.sway * 0.6, 0, -0.33), 0.05, 0.016, gold)
        }
    }
}

extension Model {
    /// A rod of the same thickness from end to end.
    func rod(_ a: V, _ b: V, _ r: Float, _ m: Mat) { rod(a, b, r, nil, m) }
}
