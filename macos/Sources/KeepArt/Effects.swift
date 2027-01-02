import CoreGraphics
import simd

/// What a battle leaves and sends: rubble, what flies through the air, and the three helps.
enum Effects {
    static var all: [Look] {
        [1, 2, 3, 4].map { n in Look("rubble\(n)", size: 0, box: CGRect(x: -n * 32 - 4, y: -n * 32 - 4, width: n * 64 + 8, height: n * 32 + 44)) { rubble(n) } }
            + [1, 2, 3, 4].map { n in Look("scaffold\(n)", size: 0, box: CGRect(x: -n * 32 - 20, y: -n * 32 - 20, width: n * 64 + 40, height: n * 32 + 84)) { scaffold(n) } }
            + bits.map { one in Look("fx.\(one.0)", size: 0, box: CGRect(x: -one.1, y: -one.1, width: one.1 * 2, height: one.1 * 2)) { air(one.2) } }
            + [Look("fx.ring", size: 0, box: CGRect(x: -38, y: -21, width: 76, height: 42)) { let m = Model(); m.ring(Light.toEye * 8, 0.7, 0.045, Defences.fire(0xFFE9B0)); return m }]
            + shots.map { one in Look("shot.\(one.0)", size: 0, box: CGRect(x: -34, y: -16, width: 68, height: 32)) { air(one.1) } }
            + helps.map { one in var l = Look("help.\(one.0)", size: 0, box: CGRect(x: -44, y: -26, width: 92, height: 100)) { let m = Model(); m.put(.zero, z: -45) { one.1(m) }; return m }; l.isTurned = true; return l }
    }
    static let char = Mat(color: rgb(0x3B2E28), stuff: .wood, shine: 0.05), ash = Mat(color: rgb(0x4A4039), stuff: .earth, shine: 0), cream = Mat(color: rgb(0xF6EBD2), stuff: .cloth), steel = Mat(color: rgb(0xC9D4DE), stuff: .metal, shine: 0.5)

    // MARK: Rubble

    /// Low enough that troops can walk over it, and no colour of a meadow: it lies in every land.
    static func rubble(_ n: Int) -> Model {
        let m = Model(), f = Float(n), mid = V(f / 2, f / 2, 0)
        m.luck = Luck(40 + n)
        func spot(_ share: Float) -> V { let a = m.luck.any(0, 2 * .pi), r = m.luck.next().squareRoot() * share * f / 2; return mid + V(cos(a) * r, sin(a) * r, 0) }
        // Burnt ground with a torn edge
        m.melt(0.12, rough: 0.03) {
            // The smallest plot has the least room at its edge, so it is filled further out
            let wide: Float = n < 3 ? 1.14 : 1
            m.ball(mid, V(f * 0.36 * wide, f * 0.36 * wide, 0.05), ash)
            for k in 0..<(n * 5) { let a = Float(k) * 2 * .pi / Float(n * 5), r = f * m.luck.any(0.28, 0.35) * wide, s = f * m.luck.any(0.06, 0.1); m.ball(mid + V(cos(a) * r, sin(a) * r, 0), V(s, s, 0.035), Kit.tone(ash, m.luck.any(0.8, 1.15))) }
        }
        func block(_ p: V, _ s: Float) {
            let mat = Kit.tone([Kit.stone, Kit.stone, Defences.field, Kit.dark][Int(m.luck.any(0, 3.99))], m.luck.any(0.72, 1.05))
            m.put(p + V(0, 0, s * 0.5), z: m.luck.any(0, 360), y: m.luck.any(-28, 28), x: m.luck.any(-28, 28)) { m.box(.zero, V(s * m.luck.any(1, 1.5), s, s * m.luck.any(0.65, 0.95)), mat, r: s * 0.25, rough: s * 0.06) }
        }
        // Two heaps, with a few stones thrown wide
        let heaps = n == 2 ? [mid + V(-0.38, 0.1, 0), mid + V(0.3, -0.32, 0)] : [mid + V(-0.24 * f, 0.02 * f, 0), mid + V(0.12 * f, -0.16 * f, 0)]
        for h in heaps {
            m.ball(h, V(f * 0.17, f * 0.16, 0.2), Kit.tone(Kit.mortar, 0.75), rough: 0.05)
            for k in 0..<(n * 5) { let a = Float(k) * 2.4, r = Float(k) / Float(n * 5) * f * 0.2; block(h + V(cos(a) * r, sin(a) * r, 0.2 * (1 - r / (f * 0.2))), m.luck.any(0.09, 0.16)) }
        }
        for _ in 0..<(n * n * 3) { block(spot(0.78), m.luck.any(0.045, 0.1)) }
        // Charred beams lie across it, their ends still pale where they broke
        for k in 0..<(n + 2) {
            let a = Float(k) * 1.9 + 0.5, l = f * m.luck.any(0.15, 0.22), c = mid + V(cos(a * 1.7) * f * 0.16, sin(a * 1.7) * f * 0.16, 0.2), d = V(cos(a), sin(a), 0), p = c - d * l + V(0, 0, -0.1), q = c + d * l + V(0, 0, 0.16)
            Defences.log(m, p, q, 0.07, char); m.rod(q, q + simd_normalize(q - p) * 0.1, 0.05, 0.012, Kit.wood)
        }
        // A last glow between the stones
        for _ in 0..<n { let p = spot(0.45) + V(0, 0, 0.1); m.ball(p, V(0.05, 0.04, 0.035), Modern.ember); m.lamps.append(Lamp(at: p + V(0, 0, 0.12), color: V(1.5, 0.55, 0.15), reach: 0.6)) }
        return m
    }

    // MARK: Scaffold

    /// Round the two sides of a building that are seen while it is being raised: poles tied with rope, two walks of planks, a ladder, a bucket.
    static func scaffold(_ n: Int) -> Model {
        let m = Model(), f = Float(n), pole = Kit.tone(Kit.wood, 1.12), plank = Mat(color: rgb(0xE2B36A), stuff: .wood), rope = Mat(color: rgb(0xF0DDAE), stuff: .cloth), high: Float = 1.34, far = f + 0.02, near = f - 0.3
        m.luck = Luck(70 + n)
        // The same for both sides: u runs along the side, v is the way outwards
        for turned in [false, true] {
            func at(_ u: Float, _ v: Float, _ z: Float) -> V { turned ? V(v, u, z) : V(u, v, z) }
            func half(_ u: Float, _ v: Float, _ z: Float) -> V { turned ? V(v, u, z) : V(u, v, z) }
            let gaps = n < 3 ? n : 3, step = (f - 0.04) / Float(gaps)
            for k in 0...gaps {
                if turned, k == gaps { continue }
                let u = 0.04 + Float(k) * step, top = high + m.luck.any(0.06, 0.24)
                m.rod(at(u, far, 0), at(u + m.luck.any(-0.02, 0.02), far, top), 0.042, 0.036, pole)
                m.ball(at(u, far, 0.02), V(0.1, 0.1, 0.04), Kit.stone)
                for z: Float in [0.56, 1.14] {
                    m.rod(at(u, near, z - 0.05), at(u, far + 0.07, z - 0.05), 0.03, nil, pole)
                    m.rod(at(u, far, z - 0.11), at(u, far, z - 0.01), 0.058, nil, rope)
                }
            }
            for z: Float in [0.56, 1.14] {
                for row in 0..<2 {
                    for k in 0..<gaps {
                        let u = 0.04 + (Float(k) + 0.5) * step
                        m.box(at(u, far - 0.07 - Float(row) * 0.13, z + m.luck.any(-0.008, 0.008)), half(step * 0.5 + 0.03, 0.058, 0.02), Kit.tone(plank, m.luck.any(0.82, 1.08)), r: 0.012)
                    }
                }
            }
            m.rod(at(0, far + 0.03, high), at(f + 0.02, far + 0.03, high), 0.03, nil, pole)
            // One brace, and on the other side a ladder
            if turned {
                m.rod(at(0.06, far + 0.05, 0.06), at(step, far + 0.05, 1.1), 0.028, nil, pole)
            } else {
                let u = 0.04 + step * 0.42, foot = far + 0.34
                for d: Float in [-0.11, 0.11] { m.rod(at(u + d, foot, 0), at(u + d, far + 0.02, 1.34), 0.026, nil, pole) }
                for k in 1..<7 { let t = Float(k) / 7; m.rod(at(u - 0.12, foot + (far + 0.02 - foot) * t, 1.34 * t), at(u + 0.12, foot + (far + 0.02 - foot) * t, 1.34 * t), 0.02, nil, plank) }
            }
        }
        // A heap of stone and a bucket on the upper walk
        let u = f - 0.5
        m.rod(V(u, f - 0.1, 1.17), V(u, f - 0.1, 1.33), 0.075, 0.095, Kit.tone(Kit.wood, 0.85)); m.ring(V(u, f - 0.1, 1.31), 0.09, 0.014, steel)
        for (x, z, s) in [(Float(0.5), Float(0.64), Float(0.075)), (0.66, 0.63, 0.065), (0.58, 0.75, 0.06)] { m.box(V(f - 0.1, x, z), V(s, s * 1.2, s * 0.8), Kit.stone, r: 0.025) }
        return m
    }

    // MARK: In the air

    /// High above the ground, so that no shadow is in the picture. x goes right, z up, y to the eye; the app turns it into its way.
    static func air(_ work: (Model) -> Void) -> Model { let m = Model(); m.put(Light.toEye * 8, z: -45, x: 30) { work(m) }; return m }
    private static func turned(_ m: Model, _ x: Float, _ o: [SIMD2<Float>], _ mat: Mat, r: Float = 0.01) { m.put(V(x, 0, 0), y: 90) { m.lathe(.zero, o, mat, r: r) } }
    private static func fins(_ m: Model, _ o: [SIMD2<Float>], _ n: Int, _ mat: Mat) { for k in 0..<n { m.put(.zero, x: Float(k) * 360 / Float(n) + 20) { m.slab(.zero, o, 0.014, mat, r: 0.01) } } }
    private static func flame(_ m: Model, _ x: Float, _ l: Float, _ r: Float) { m.rod(V(x, 0, 0), V(x - l, 0, 0), r, 0.008, Modern.ember); m.rod(V(x, r * 0.6, r * 0.2), V(x - l * 0.55, r * 0.5, 0), r * 0.62, 0.008, Kit.lamp) }
    private static func bolt(_ m: Model, _ outer: UInt32, _ inner: UInt32) {
        let p = [V(-0.5, 0, 0.04), V(-0.2, 0, -0.13), V(-0.06, 0, 0.11), V(0.2, 0, -0.07), V(0.5, 0, 0.03)], a = Defences.fire(outer), b = Defences.fire(inner)
        for k in 0..<4 { let r = 0.05 + Float(k) * 0.008; m.rod(p[k], p[k + 1], r, r, a); m.rod(p[k] + V(0, 0.08, 0), p[k + 1] + V(0, 0.08, 0), r * 0.48, nil, b) }
        m.rod(p[1], p[1] + V(0.02, 0, -0.13), 0.032, 0.006, a); m.rod(p[2], p[2] + V(0.13, 0, 0.13), 0.034, 0.006, a); m.ball(p[4], 0.1, a); m.ball(p[4] + V(0, 0.09, 0), 0.055, b)
    }
    static var shots: [(String, (Model) -> Void)] { [
        ("arrow", { m in
            m.rod(V(-0.36, 0, 0), V(0.24, 0, 0), 0.032, nil, Kit.wood); m.slab(V(0, 0, 0), [SIMD2(0.2, 0.085), SIMD2(0.42, 0), SIMD2(0.2, -0.085), SIMD2(0.25, 0)], 0.03, steel); m.rod(V(0.14, 0, 0), V(0.22, 0, 0), 0.045, nil, Kit.rope)
            fins(m, [SIMD2(-0.44, 0.12), SIMD2(-0.25, 0.1), SIMD2(-0.16, 0), SIMD2(-0.36, 0)], 3, cream)
        }),
        ("stone", { m in m.melt(0.05, rough: 0.02) { m.ball(.zero, V(0.11, 0.1, 0.09), Defences.field); m.ball(V(0.04, 0, 0.03), 0.07, Defences.field) } }),
        ("boulder", { m in
            m.put(.zero, z: 20, y: 25) { m.melt(0.07, rough: 0.03) { m.box(.zero, V(0.2, 0.19, 0.18), Defences.field, r: 0.11); m.ball(V(0.07, 0.05, 0.06), 0.17, Kit.stone); m.ball(V(-0.09, -0.02, -0.06), 0.16, Kit.dark) } }
        }),
        ("lance", { m in
            m.rod(V(-0.5, 0, 0), V(0.36, 0, 0), 0.05, nil, Kit.wood); m.slab(.zero, [SIMD2(0.34, 0.13), SIMD2(0.7, 0), SIMD2(0.34, -0.13), SIMD2(0.42, 0)], 0.045, steel, r: 0.03)
            for x in [0.34, 0.28, -0.1] as [Float] { m.put(V(x, 0, 0), y: 90) { m.ring(.zero, 0.05, 0.026, Kit.gold) } }
            fins(m, [SIMD2(-0.68, 0.18), SIMD2(-0.42, 0.15), SIMD2(-0.24, 0), SIMD2(-0.54, 0)], 3, Kit.cloth(true))
        }),
        ("bullet", { m in turned(m, 0.04, [SIMD2(0, 0), SIMD2(0.055, 0), SIMD2(0.055, 0.11), SIMD2(0.03, 0.19), SIMD2(0, 0.22)], Modern.brass); m.rod(V(0.04, 0, 0), V(-0.42, 0, 0), 0.038, 0.004, Kit.lamp) }),
        ("rocket", { m in
            turned(m, -0.26, [SIMD2(0, 0), SIMD2(0.07, 0), SIMD2(0.11, 0.08), SIMD2(0.11, 0.46), SIMD2(0, 0.46)], Modern.cream); turned(m, 0.19, [SIMD2(0, 0), SIMD2(0.12, 0), SIMD2(0.09, 0.14), SIMD2(0.03, 0.26), SIMD2(0, 0.28)], Modern.red)
            for x in [0.18, -0.14] as [Float] { m.put(V(x, 0, 0), y: 90) { m.ring(.zero, 0.112, 0.022, Modern.brass) } }
            fins(m, [SIMD2(-0.34, 0.24), SIMD2(-0.22, 0.24), SIMD2(-0.02, 0.08), SIMD2(-0.24, 0.06)], 4, Modern.red); flame(m, -0.3, 0.38, 0.085)
        }),
        ("shell", { m in turned(m, -0.2, [SIMD2(0, 0), SIMD2(0.11, 0), SIMD2(0.12, 0.2), SIMD2(0.09, 0.34), SIMD2(0.03, 0.44), SIMD2(0, 0.45)], Modern.steel, r: 0.015); for x in [-0.15, -0.09] as [Float] { m.put(V(x, 0, 0), y: 90) { m.ring(.zero, 0.113, 0.026, Modern.brass) } }; m.rod(V(-0.2, 0, 0), V(-0.55, 0, 0), 0.06, 0.006, Modern.ember) }),
        ("storm", { m in bolt(m, 0xFFAE1F, 0xFFF9CF) }), ("spark", { m in bolt(m, 0x2F9BFF, 0xE6FBFF) }),
    ] }

    // MARK: Small pieces of a blast

    private static func star(_ m: Model, _ n: Int, _ far: Float, _ near: Float, _ y: Float, _ mat: Mat) { m.slab(V(0, y, 0), (0..<(n * 2)).map { k in let a = Float(k) * .pi / Float(n), r = k % 2 == 0 ? far * (k % 4 == 0 ? 1 : 0.84) : near; return SIMD2(cos(a) * r, sin(a) * r) }, 0.03, mat, r: 0.02) }
    /// Nearly white, so that the scene can colour it as dust, smoke or powder.
    private static func puff(_ m: Model, _ seed: Int) {
        let white = Mat(color: rgb(0xFBF6EE), stuff: .gloss, shine: 0)
        m.luck = Luck(seed)
        m.melt(0.07) { m.ball(.zero, 0.24, white); for k in 0..<7 { let a = Float(k) * 0.9 + m.luck.any(0, 0.3), r = m.luck.any(0.2, 0.27); m.ball(V(cos(a) * r, m.luck.any(-0.05, 0.1), sin(a) * r), m.luck.any(0.12, 0.18), white) } }
    }
    static var bits: [(String, Int, (Model) -> Void)] { [
        ("puff0", 24, { puff($0, 71) }), ("puff1", 24, { puff($0, 88) }),
        ("flash", 40, { m in star(m, 11, 0.84, 0.56, 0, Defences.fire(0xFF9A3A)); star(m, 11, 0.68, 0.45, 0.05, Defences.fire(0xFFCF52)); star(m, 11, 0.44, 0.3, 0.1, Defences.fire(0xFFF6D2)) }),
        ("spark", 40, { m in star(m, 7, 0.84, 0.34, 0, Defences.fire(0x2F9BFF)); star(m, 7, 0.56, 0.24, 0.08, Defences.fire(0xE6FBFF)) }),
        ("muzzle", 30, { m in
            m.slab(.zero, [SIMD2(-0.04, 0.07), SIMD2(0.16, 0.2), SIMD2(0.2, 0.1), SIMD2(0.6, 0), SIMD2(0.2, -0.1), SIMD2(0.16, -0.2), SIMD2(-0.04, -0.07)], 0.03, Defences.fire(0xFF9A2E), r: 0.02)
            m.slab(V(0, 0.07, 0), [SIMD2(0, 0.04), SIMD2(0.14, 0.09), SIMD2(0.38, 0), SIMD2(0.14, -0.09), SIMD2(0, -0.04)], 0.03, Defences.fire(0xFFF3BF), r: 0.02)
        }),
        ("stone", 10, { m in m.melt(0.04, rough: 0.02) { m.box(.zero, V(0.1, 0.09, 0.08), Defences.field, r: 0.04); m.ball(V(0.04, 0.02, 0.03), 0.08, Kit.stone) } }),
        ("block", 12, { m in m.put(.zero, z: 32, y: 12, x: 18) { m.box(.zero, V(0.15, 0.11, 0.1), Kit.stone, r: 0.035, rough: 0.01) } }),
        ("coin", 10, { m in m.put(.zero, x: 90) { m.lathe(V(0, 0, -0.03), [SIMD2(0, 0), SIMD2(0.13, 0), SIMD2(0.13, 0.06), SIMD2(0, 0.06)], Kit.honey, r: 0.01); for z in [-0.03, 0.03] as [Float] { m.ring(V(0, 0, z), 0.13, 0.026, Kit.gold) } }; for y in [-0.04, 0.04] as [Float] { m.box(V(0, y, 0), V(0.035, 0.02, 0.06), Kit.gold, r: 0.01) } }),
    ] }

    // MARK: Helps

    private static func leaf(_ m: Model, _ p: V, _ turn: Float, _ s: Float, _ k: Mat, thick: Float = 0.03) {
        m.put(p, y: turn, scale: s) { m.slab(.zero, [SIMD2(0, 0), SIMD2(0.13, 0.1), SIMD2(0.17, 0.26), SIMD2(0.1, 0.43), SIMD2(0, 0.56), SIMD2(-0.1, 0.43), SIMD2(-0.17, 0.26), SIMD2(-0.13, 0.1)], thick, k, r: 0.025); m.rod(V(0, thick, -0.08), V(0, thick, 0.44), 0.02, 0.008, Kit.tone(k, 1.5)) }
    }
    static let green = Mat(color: rgb(0x4FAE3A), stuff: .gloss, shine: 0.25)
    static var helps: [(String, (Model) -> Void)] { [
        ("balm", { m in
            let glass = Mat(color: rgb(0x8ED9B4), stuff: .gloss, shine: 0.6)
            m.lathe(.zero, [SIMD2(0, 0.02), SIMD2(0.4, 0.02), SIMD2(0.52, 0.16), SIMD2(0.54, 0.5), SIMD2(0.46, 0.72), SIMD2(0.34, 0.82), SIMD2(0.34, 0.9), SIMD2(0, 0.9)], glass, r: 0.04)
            m.lathe(V(0, 0, 0.17), [SIMD2(0, 0), SIMD2(0.58, 0), SIMD2(0.58, 0.4), SIMD2(0, 0.4)], cream, r: 0.01); for z in [0.17, 0.57] as [Float] { m.ring(V(0, 0, z), 0.59, 0.026, Kit.gold) }
            leaf(m, V(-0.1, 0.6, 0.2), 24, 0.64, green, thick: 0.04)
            // A cloth over the cork, tied with a cord
            m.lathe(V(0, 0, 0.86), [SIMD2(0, 0), SIMD2(0.47, -0.05), SIMD2(0.38, 0.1), SIMD2(0.34, 0.2), SIMD2(0, 0.25)], Mat(color: rgb(0xD9683C), stuff: .cloth), r: 0.03, rough: 0.012); m.ring(V(0, 0, 0.94), 0.385, 0.035, Kit.rope)
            leaf(m, V(0.02, 0, 1.08), 38, 0.72, green); leaf(m, V(-0.02, 0, 1.08), -30, 0.6, Kit.tone(green, 1.15))
        }),
        ("ward", { m in
            let o: [SIMD2<Float>] = [SIMD2(0, 0), SIMD2(0.3, 0.2), SIMD2(0.5, 0.52), SIMD2(0.56, 1.06), SIMD2(0.3, 1.14), SIMD2(0, 1.3), SIMD2(-0.3, 1.14), SIMD2(-0.56, 1.06), SIMD2(-0.5, 0.52), SIMD2(-0.3, 0.2)], mid = SIMD2<Float>(0, 0.72), blue = Mat(color: rgb(0x2F7FD6), stuff: .gloss, shine: 0.4)
            m.put(V(0, 0, 0.02), z: 14, x: 10) {
                m.slab(.zero, o, 0.09, Kit.gold, r: 0.05); m.slab(V(0, 0.05, 0), o.map { mid + ($0 - mid) * 0.82 }, 0.09, blue, r: 0.03)
                // Two pale quarters, a sun in the middle
                m.slab(V(0, 0.065, 0), [SIMD2(0.02, 0.72), SIMD2(0.43, 0.72), SIMD2(0.44, 0.98), SIMD2(0.24, 1.05), SIMD2(0.02, 1.16)], 0.09, cream); m.slab(V(0, 0.065, 0), [SIMD2(-0.02, 0.72), SIMD2(-0.42, 0.72), SIMD2(-0.39, 0.53), SIMD2(-0.25, 0.33), SIMD2(-0.02, 0.17)], 0.09, cream)
                for k in 0..<8 { m.put(V(0, 0.16, 0.72), y: Float(k) * 45) { m.rod(V(0, 0, 0.16), V(0, 0, 0.33), 0.05, 0.012, Kit.gold) } }
                m.ball(V(0, 0.14, 0.72), V(0.19, 0.12, 0.19), Kit.gold)
                for q in o { let e = mid + (q - mid) * 0.91; m.ball(V(e.x, 0.09, e.y), 0.035, Modern.brass) }
            }
        }),
        ("roots", { m in
            let bark = Mat(color: rgb(0x8A5A34), stuff: .wood)
            func root(_ p: [V], _ r: Float, _ end: Float) { for k in 0..<(p.count - 1) { let a = mix(r, end, Float(k) / Float(p.count - 1)), b = mix(r, end, Float(k + 1) / Float(p.count - 1)); m.rod(p[k], p[k + 1], a, b, Kit.tone(bark, 0.9 + Float(k % 2) * 0.15)) } }
            // They break through a wall and push its stones apart
            for (x, y, t) in [(-0.46, 0.06, -16), (0.46, 0.02, 18), (-0.16, 0.34, 8), (0.28, 0.38, -12)] as [(Float, Float, Float)] { let s: Float = y > 0.2 ? 0.13 : 0.19; m.put(V(x, y, s * 0.9), z: t * 2, y: t) { m.box(.zero, V(s * 1.2, s, s * 0.85), Kit.tone(Kit.stone, x < 0 ? 0.95 : 1.05), r: 0.05, rough: 0.015) } }
            m.melt(0.09, rough: 0.012) {
                root([V(0, 0, 0), V(-0.1, 0.05, 0.34), V(0.1, 0.1, 0.62), V(0, 0.02, 0.92), V(0.14, 0, 1.16), V(0.02, 0, 1.3)], 0.18, 0.045)
                root([V(-0.06, 0, 0.1), V(-0.3, 0.08, 0.42), V(-0.28, 0.1, 0.72), V(-0.5, 0.02, 0.92), V(-0.42, 0, 1.1)], 0.13, 0.04)
                root([V(0.06, 0, 0.1), V(0.32, 0.04, 0.4), V(0.36, 0.08, 0.66), V(0.56, 0, 0.8), V(0.52, 0, 1.0)], 0.13, 0.04)
                root([V(0, 0.1, 0.16), V(-0.24, 0.34, 0.2), V(-0.42, 0.44, 0.03)], 0.09, 0.04); root([V(0.04, 0.1, 0.16), V(0.14, 0.42, 0.18), V(0.06, 0.56, 0.03)], 0.09, 0.04)
            }
            leaf(m, V(0.02, 0.03, 1.28), -40, 0.5, green); leaf(m, V(0.03, 0.03, 1.28), 28, 0.55, Kit.tone(green, 1.15)); leaf(m, V(-0.42, 0.03, 1.08), -25, 0.48, green); leaf(m, V(0.52, 0.03, 0.98), 30, 0.48, green)
        }),
    ] }
}
