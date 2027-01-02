import CoreGraphics
import simd

/// What the travellers left behind, by the names of `KeepCore.Keepsake`. None is higher than two squares are deep, so that they cover nothing of the village behind them.
enum Keepsakes {
    private static func mat(_ c: UInt32, _ s: Stuff = .plain, _ shine: Float = 0.2) -> Mat { Mat(color: rgb(c), stuff: s, shine: shine) }
    static var works: [(String, (Model) -> Void)] { [
        ("lantern", lantern), ("windChime", windChime), ("tourneyBanner", banner), ("starStone", starStone), ("eggNest", nest), ("songTree", songTree), ("clockBird", clockBird), ("skep", skep), ("moonGarden", moonGarden),
    ] }
    static var all: [Look] { works.map { name, work in Look("keepsake-\(name)", size: 0, box: CGRect(x: -52, y: -32, width: 104, height: 118)) { let m = Model(); foot(m); work(m); return m } } }

    /// A round of stones in the grass, the same for all, so that they belong together.
    private static func foot(_ m: Model) {
        m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.56, 0), SIMD2(0.52, 0.07), SIMD2(0, 0.08)], Kit.earth)
        for i in 0..<14 { let a = Float(i) / 14 * 2 * .pi, s = m.luck.any(0.09, 0.13); m.ball(V(cos(a) * 0.58, sin(a) * 0.58, 0.04), V(s, s, s * 0.75), Kit.tone(Kit.stone, m.luck.any(0.8, 1.08)), rough: 0.012) }
        for i in 0..<6 { let a = Float(i) + 0.4; Kit.tuft(m, V(cos(a) * 0.68, sin(a) * 0.68, 0)) }
    }
    private static func glow(_ m: Model, _ p: V, _ c: V, _ reach: Float = 1.1) { m.lamps.append(Lamp(at: p, color: c, reach: reach)) }

    private static func lantern(_ m: Model) {
        m.rod(V(-0.1, 0.1, 0), V(-0.1, 0.1, 1.5), 0.07, 0.05, Kit.oak); m.rod(V(-0.1, 0.1, 1.45), V(0.3, -0.3, 1.55), 0.045, 0.035, Kit.oak); m.rod(V(0.27, -0.27, 1.54), V(0.27, -0.27, 1.3), 0.015, nil, Kit.iron)
        m.ball(V(0.27, -0.27, 1.08), V(0.17, 0.17, 0.2), mat(0x8FD8FF, .glow)); m.ring(V(0.27, -0.27, 1.27), 0.11, 0.035, Kit.gold); m.ring(V(0.27, -0.27, 0.9), 0.11, 0.035, Kit.gold)
        m.lathe(V(0.27, -0.27, 1.27), [SIMD2(0, 0), SIMD2(0.17, 0), SIMD2(0, 0.15)], mat(0x2F4FA8, .metal, 0.4))
        glow(m, V(0.27, -0.27, 1.08), V(1.2, 2.3, 3.6), 1.5)
    }
    private static func windChime(_ m: Model) {
        for s: Float in [-1, 1] { m.rod(V(0.42 * s, -0.42 * s, 0), V(0.38 * s, -0.38 * s, 1.5), 0.06, 0.05, Kit.pale) }
        m.rod(V(-0.52, 0.52, 1.5), V(0.52, -0.52, 1.5), 0.06, nil, Kit.pale)
        for (i, c) in [0xFF7D8A, 0xFFC94D, 0x6FD6A0, 0x5CC4F2, 0xB58CF0].enumerated() {
            let t = (Float(i) - 2) * 0.13, long = [0.5, 0.66, 0.8, 0.66, 0.5][i] as Float
            m.rod(V(t, -t, 1.48), V(t, -t, 1.3), 0.012, nil, Kit.rope); m.rod(V(t, -t, 1.3), V(t, -t, 1.3 - long), 0.05, nil, mat(UInt32(c), .plain, 0.9))
        }
    }
    private static func banner(_ m: Model) {
        m.rod(V(0, 0, 0), V(0, 0, 1.85), 0.055, 0.04, Kit.pale); m.ball(V(0, 0, 1.88), 0.08, Kit.gold)
        m.put(V(0, 0, 0), z: -45) {
            m.rod(V(-0.42, -0.06, 1.68), V(0.42, -0.06, 1.68), 0.035, nil, Kit.oak)
            m.box(V(-0.18, -0.07, 1.22), V(0.18, 0.02, 0.42), mat(0xD8433A, .cloth, 0.1)); m.box(V(0.18, -0.07, 1.22), V(0.18, 0.02, 0.42), mat(0xF7EBCB, .cloth, 0.1))
            m.box(V(0, -0.09, 0.83), V(0.37, 0.02, 0.035), Kit.gold); m.ball(V(0, -0.1, 1.26), V(0.16, 0.03, 0.16), Kit.gold)
            m.ball(V(0.3, -0.2, 0.3), V(0.17, 0.06, 0.22), Kit.cloth(false)); m.ball(V(0.3, -0.26, 0.3), 0.05, Kit.gold)
        }
    }
    private static func starStone(_ m: Model) {
        let sky = mat(0x5B6FC4, .stone, 0.6)
        m.put(V(0, 0, 0.1), z: 20, y: 8) { m.box(V(0, 0, 0.55), V(0.27, 0.24, 0.62), sky, r: 0.16, taper: -0.35, rough: 0.05) }
        m.box(V(0.34, -0.1, 0.18), V(0.15, 0.13, 0.2), Kit.tone(sky, 0.85), r: 0.08, rough: 0.04)
        for p in [V(0.25, -0.14, 0.95), V(0.1, -0.27, 0.62), V(0.3, -0.02, 0.55), V(0.02, -0.25, 1.0), V(0.28, -0.2, 0.34)] { m.ball(p + V(0.07, -0.07, 0), 0.06, mat(0xFFF1A8, .glow)) }
        glow(m, V(0.5, -0.5, 0.8), V(1.6, 1.7, 3), 1.3)
    }
    private static func nest(_ m: Model) {
        for i in 0..<34 { let a = Float(i) * 0.71, z = 0.1 + Float(i) / 34 * 0.3, r = 0.38 + z * 0.3; m.rod(V(cos(a) * r, sin(a) * r, z), V(cos(a + 1) * r, sin(a + 1) * r, z + m.luck.any(-0.02, 0.07)), 0.045, 0.03, Kit.tone(i % 3 == 0 ? Kit.straw : Kit.wood, m.luck.any(0.8, 1.1))) }
        m.ball(V(0, 0, 0.2), V(0.4, 0.4, 0.16), Kit.straw, rough: 0.03)
        m.ball(V(0, 0, 0.58), V(0.23, 0.23, 0.33), mat(0xE2573C, .plain, 0.5))
        for i in 0..<9 { let a = Float(i) * 2.4, z = 0.42 + Float(i) * 0.045, r = 0.235 * sqrt(max(0.05, 1 - pow((z - 0.58) / 0.33, 2))); m.ball(V(cos(a) * r, sin(a) * r, z), 0.04, Kit.gold) }
        glow(m, V(0.3, -0.3, 0.5), V(2.4, 1.1, 0.3))
    }
    private static func songTree(_ m: Model) {
        m.melt(0.08, rough: 0.02) { m.rod(V(0, 0, 0), V(0.05, 0.02, 0.75), 0.17, 0.1, Kit.oak); m.rod(V(0.04, 0, 0.6), V(0.34, -0.2, 1), 0.07, 0.04, Kit.oak); m.rod(V(0.04, 0, 0.6), V(-0.28, 0.22, 1), 0.07, 0.04, Kit.oak) }
        m.ball(V(0.12, -0.13, 0.5), V(0.04, 0.04, 0.03), Kit.tone(Kit.oak, 0.35)); m.ball(V(0.14, -0.1, 0.35), V(0.05, 0.05, 0.06), Kit.tone(Kit.oak, 0.3))
        // One crown: balls with a rough skin that lie in each other tear holes
        let crown = [(V(0, 0, 1.3), 0.36), (V(0.36, -0.2, 1.12), 0.26), (V(-0.34, 0.24, 1.12), 0.27), (V(0.15, 0.3, 1.18), 0.24), (V(-0.15, -0.26, 1.15), 0.25)] as [(V, Float)]
        m.melt(0.08, rough: 0.02) { for (p, r) in crown { m.ball(p, r, Kit.tone(People.leaf, 0.55 + p.z * 0.35)) } }
        for (p, r) in crown { for _ in 0..<22 { let a = m.luck.any(0, 6.28), u = m.luck.any(-0.3, 1), c = (1 - u * u).squareRoot(); m.ball(p + V(cos(a) * c, sin(a) * c, u) * (r * 0.97), V(0.07, 0.07, 0.05), Kit.tone(People.leaf, m.luck.any(0.95, 1.35))) } }
        // Little bells in the leaves
        for p in [V(0.42, -0.4, 0.98), V(0.05, -0.48, 1.05), V(0.55, -0.1, 1.05), V(0.25, -0.35, 1.4)] { m.ball(p, 0.065, Kit.gold) }
    }
    private static func clockBird(_ m: Model) {
        m.box(V(0, 0, 0.35), V(0.16, 0.16, 0.35), Kit.oak, r: 0.04); m.box(V(0, 0, 0.72), V(0.24, 0.24, 0.05), Kit.pale)
        m.put(V(0, 0, 0.77), z: -45) {
            m.ball(V(0, 0, 0.32), V(0.3, 0.2, 0.22), Kit.gold); m.ball(V(0.24, -0.02, 0.56), 0.16, Kit.gold); m.rod(V(0.37, -0.03, 0.56), V(0.54, -0.04, 0.53), 0.05, 0.01, Kit.iron); m.ball(V(0.29, -0.15, 0.6), 0.04, Kit.iron)
            m.box(V(-0.04, -0.2, 0.34), V(0.17, 0.03, 0.1), mat(0x1FA79A, .metal, 0.5), r: 0.03); m.put(V(-0.28, 0, 0.36), y: 25) { m.box(V(-0.14, 0, 0), V(0.18, 0.1, 0.025), mat(0x1FA79A, .metal, 0.5)) }
            for s: Float in [-0.06, 0.08] { m.rod(V(s, 0, 0), V(s, 0, 0.14), 0.02, nil, Kit.iron) }
            m.rod(V(-0.05, 0, 0.5), V(-0.05, 0, 0.66), 0.025, nil, Kit.iron); for s: Float in [-1, 1] { m.ball(V(-0.05 + s * 0.08, 0, 0.72), V(0.075, 0.025, 0.06), Kit.iron) }
        }
    }
    private static func skep(_ m: Model) {
        for s in [V(-0.25, -0.25, 0), V(0.25, -0.25, 0), V(0.25, 0.25, 0), V(-0.25, 0.25, 0)] { m.rod(s, s + V(0, 0, 0.35), 0.05, nil, Kit.oak) }
        m.box(V(0, 0, 0.38), V(0.4, 0.4, 0.04), Kit.wood)
        let gold = Mat(color: rgb(0xFFC22E), stuff: .straw, shine: 0.6)
        for i in 0..<7 { let t = Float(i) / 6, r = 0.34 * sqrt(max(0.06, 1 - t * t * 0.95)); m.ring(V(0, 0, 0.47 + t * 0.56), r, 0.065, Kit.tone(gold, i % 2 == 0 ? 1 : 0.88)) }
        m.ball(V(0, 0, 0.7), V(0.33, 0.33, 0.36), Kit.tone(gold, 0.8)); m.ball(V(0.24, -0.24, 0.54), V(0.08, 0.08, 0.09), Kit.tone(Kit.oak, 0.3)); m.ball(V(0, 0, 1.1), 0.06, gold)
        for p in [V(0.5, -0.35, 0.75), V(0.3, -0.55, 1.0), V(0.55, 0.05, 1.05)] { m.ball(p, V(0.05, 0.035, 0.035), Kit.iron); m.ball(p + V(0, 0, 0.035), V(0.03, 0.05, 0.02), mat(0xF4F7FF)) }
    }
    private static func moonGarden(_ m: Model) {
        m.put(V(-0.12, 0.12, 0), z: -45) { for i in 0..<11 { let a = (Float(i) / 10 * 250 + 55) * .pi / 180, s = 0.05 + 0.05 * sin(Float(i) / 10 * .pi); m.ball(V(cos(a) * 0.36, 0.1, 0.72 + sin(a) * 0.36), V(s, s, s) * 1.25, mat(0xDCE6FF, .stone, 0.5)) }; m.rod(V(0, 0.1, 0), V(0, 0.1, 0.36), 0.06, nil, Kit.stone) }
        for (i, p) in [V(0.38, -0.1, 0.42), V(0.1, -0.4, 0.46), V(0.35, -0.38, 0.32), V(-0.2, -0.32, 0.36), V(0.3, 0.22, 0.4)].enumerated() {
            m.rod(V(p.x, p.y, 0), p, 0.022, nil, Kit.grass)
            for k in 0..<5 { let a = Float(k) * 72 * .pi / 180; m.ball(p + V(cos(a) * 0.085, sin(a) * 0.085, 0.01), V(0.06, 0.06, 0.03), mat(i % 2 == 0 ? 0xC9B6FF : 0xF2F4FF)) }
            m.ball(p + V(0, 0, 0.03), 0.045, mat(0xFFF3B0, .glow))
        }
        glow(m, V(0.3, -0.3, 0.6), V(1.3, 1.4, 2.6), 1.2)
    }
}
