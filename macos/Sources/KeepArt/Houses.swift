import CoreGraphics
import simd

func rgb(_ hex: UInt32) -> V { V(Float(hex >> 16 & 255), Float(hex >> 8 & 255), Float(hex & 255)) / 255 }

/// What the clans build with.
enum Kit {
    static let stone = Mat(color: rgb(0xC9B184), stuff: .stone), dark = Mat(color: rgb(0x94826A), stuff: .stone), mortar = Mat(color: rgb(0x6E6252), stuff: .stone, shine: 0)
    static let wood = Mat(color: rgb(0xA8683A), stuff: .wood), oak = Mat(color: rgb(0x74452A), stuff: .wood), pale = Mat(color: rgb(0xD29A5C), stuff: .wood)
    static let gold = Mat(color: rgb(0xF5B32E), stuff: .metal, shine: 0.5), iron = Mat(color: rgb(0x5D6672), stuff: .metal, shine: 0.35), honey = Mat(color: rgb(0xF2A51E), stuff: .straw, shine: 0.25)
    static let straw = Mat(color: rgb(0xE8B64C), stuff: .straw), rope = Mat(color: rgb(0xD9BC84), stuff: .cloth), grass = Mat(color: rgb(0x7FB53C), stuff: .leaf), earth = Mat(color: rgb(0xB08A58), stuff: .earth, shine: 0)
    static let lamp = Mat(color: rgb(0xFFC14D), stuff: .glow), slate = Mat(color: rgb(0x2E78B8), stuff: .stone, shine: 0.3)
    static func cloth(_ isFoe: Bool) -> Mat { Mat(color: isFoe ? rgb(0xD8392F) : rgb(0x12AFA2), stuff: .cloth, shine: 0.1) }
    static func tone(_ m: Mat, _ f: Float) -> Mat { var m = m; m.color *= f; return m }

    /// Trodden earth with stones and grass at its edge, so that a building stands in the ground and not on it.
    static func yard(_ m: Model, _ n: Float, _ mat: Mat = earth) {
        m.box(V(n / 2, n / 2, 0), V(n / 2 - 0.1, n / 2 - 0.1, 0.05), mat, r: 0.045, rough: 0.03)
        for i in 0..<Int(n * 13) {
            let side = i % 4, t = m.luck.any(0.12, n - 0.12), e = m.luck.any(0.1, 0.17), p = side == 0 ? V(t, e, 0.03) : side == 1 ? V(e, t, 0.03) : side == 2 ? V(t, n - e, 0.03) : V(n - e, t, 0.03)
            if i % 3 == 0 { let s = m.luck.any(0.05, 0.1); m.ball(p, V(s, s * 0.9, s * 0.75), tone(stone, m.luck.any(0.75, 1)), rough: 0.015) } else { tuft(m, p) }
        }
    }
    static func tuft(_ m: Model, _ p: V) { m.melt(0.02) { for _ in 0..<4 { let d = V(m.luck.any(-0.07, 0.07), m.luck.any(-0.07, 0.07), m.luck.any(0.08, 0.16)); m.rod(p + d * V(0.4, 0.4, 0), p + d, 0.026, 0.008, tone(grass, m.luck.any(0.8, 1.15))) } } }
    /// Cut stones in rows round a four-sided block that grows by `wide` up to its top.
    static func block(_ m: Model, _ c: V, _ half: Float, _ high: Float, rows: Int, across: Int, _ mat: Mat = stone, wide: Float = 0, out: Float = 0.03) {
        m.box(c + V(0, 0, high / 2), V(half * 0.96, half * 0.96, high / 2), mortar, r: 0.02, taper: wide)
        let h = high / Float(rows)
        for r in 0..<rows {
            let z = h * (Float(r) + 0.5), s = half * (1 + wide * (z - high / 2))
            for side in 0..<4 {
                m.put(c + V(0, 0, z), z: Float(side) * 90) {
                    var x = -s
                    let w = 2 * s / Float(across)
                    var left = r % 2 == 0 ? w : w * 0.5
                    while x < s - 0.01 {
                        left = min(left * m.luck.any(0.9, 1.12), s - x); if s - x - left < w * 0.3 { left = s - x }
                        m.box(V(x + left / 2, s - 0.03, 0), V(left / 2 - 0.007, 0.05 + m.luck.any(out * 0.3, out), h / 2 - 0.006), tone(mat, m.luck.any(0.84, 1.1)), r: 0.035, rough: 0.008)
                        x += left; left = w
                    }
                }
            }
        }
    }
    /// A pointed roof with rows of shingles, its lower edge turned up a little.
    static func spire(_ m: Model, _ c: V, _ r: Float, _ high: Float, rows: Int, _ mat: Mat) {
        m.lathe(c, [SIMD2(0, 0), SIMD2(r * 0.95, 0), SIMD2(0, high * 0.97)], tone(mat, 0.5))
        for i in 0..<rows {
            let f = (Float(i) + 0.2) / Float(rows), q = r * (1 - f), n = max(5, Int(q * 2 * .pi / 0.17)), lean = atan2(high, r) * 180 / .pi, long = high / Float(rows) * 0.78
            for k in 0..<n {
                m.put(c + V(0, 0, f * high), z: (Float(k) + (i % 2 == 0 ? 0 : 0.5)) * 360 / Float(n)) {
                    m.put(V(q * 1.0, 0, 0), y: lean - 90 - 5) { m.box(V(0.02, 0, long * 0.45), V(0.03, .pi * q / Float(n) * 1.04, long), tone(mat, m.luck.any(0.82, 1.16)), r: 0.025) }
                }
            }
        }
        m.ball(c + V(0, 0, high + 0.03), 0.075, gold); m.rod(c + V(0, 0, high), c + V(0, 0, high + 0.22), 0.03, 0.01, gold)
    }
    static func lantern(_ m: Model, _ p: V, _ s: Float = 1) {
        m.ball(p, V(0.06, 0.06, 0.075) * s, lamp); m.ring(p + V(0, 0, 0.07) * s, 0.045 * s, 0.018 * s, iron); m.ring(p - V(0, 0, 0.07) * s, 0.045 * s, 0.018 * s, iron)
        m.lamps.append(Lamp(at: p, color: V(3.4, 1.9, 0.6) * s, reach: 1.1 * s))
    }
}

/// Every building that is rendered, by the names the app asks for: kind, tier, and `foe` for the other clan's cloth.
enum Houses {
    struct One { let name: String, size: Int, box: CGRect, model: () -> Model }
    static func box(_ n: Int, up: Int) -> CGRect { CGRect(x: -n * 32 - 16, y: -n * 32 - 16, width: n * 64 + 72, height: n * 32 + 16 + up) }
    static var all: [One] {
        var out: [One] = []
        for foe in [false, true] {
            out.append(One(name: foe ? "nest3.foe" : "nest3", size: 2, box: box(2, up: 110)) { nest(foe) })
        }
        out.append(One(name: "hive3", size: 2, box: box(2, up: 60), model: hive))
        out.append(One(name: "thrower3", size: 2, box: box(2, up: 100), model: thrower))
        for mask in 0..<16 { out.append(One(name: "wall3.\(mask)", size: 1, box: box(1, up: 40)) { wall(mask) }) }
        return out
    }

    static func nest(_ foe: Bool) -> Model {
        let m = Model(), c = V(1, 1, 0)
        Kit.yard(m, 2)
        Kit.block(m, c, 0.66, 0.22, rows: 1, across: 3, Kit.dark)
        Kit.block(m, c + V(0, 0, 0.2), 0.48, 1.15, rows: 5, across: 3)
        for s in 0..<4 { m.put(c + V(0, 0, 0.2), z: Float(s) * 90) { m.rod(V(0.49, 0.49, 0), V(0.53, 0.53, 1.2), 0.075, 0.065, Kit.wood); m.rod(V(0.5, 0.5, 0.8), V(0, 0.72, 1.2), 0.045, nil, Kit.oak) } }
        // Door and lamp on the lit side
        m.slab(V(1, 1.52, 0.22), [SIMD2(-0.15, 0), SIMD2(0.15, 0), SIMD2(0.15, 0.38), SIMD2(0, 0.52), SIMD2(-0.15, 0.38)], 0.05, Kit.oak); m.ball(V(1.08, 1.58, 0.42), 0.03, Kit.gold)
        m.slab(V(1, 1.49, 0.2), [SIMD2(-0.23, 0), SIMD2(0.23, 0), SIMD2(0.23, 0.42), SIMD2(0, 0.63), SIMD2(-0.23, 0.42)], 0.05, Kit.dark)
        Kit.lantern(m, V(1.33, 1.63, 0.72), 1.2)
        // The round floor, wider than the tower, with its parapet
        m.lathe(c + V(0, 0, 1.36), [SIMD2(0, 0), SIMD2(0.68, 0), SIMD2(0.8, 0.12), SIMD2(0, 0.12)], Kit.oak, r: 0.03)
        for k in 0..<18 { m.put(c + V(0, 0, 1.5), z: Float(k) * 20) { m.box(V(0.76, 0, 0.13), V(0.05, 0.122, 0.17 + m.luck.any(0, 0.03)), Kit.tone(Kit.wood, m.luck.any(0.85, 1.15)), r: 0.035) } }
        m.ring(c + V(0, 0, 1.56), 0.82, 0.03, Kit.iron); m.ring(c + V(0, 0, 1.73), 0.82, 0.03, Kit.gold)
        for s in 0..<4 { m.put(c, z: Float(s) * 90) { m.rod(V(0.44, 0.44, 1.5), V(0.44, 0.44, 2.14), 0.055, nil, Kit.wood) } }
        m.ball(c + V(0, 0, 1.55), V(0.5, 0.5, 0.08), Kit.straw); m.lamps.append(Lamp(at: c + V(0, 0, 1.95), color: V(4.5, 2.4, 0.7), reach: 1.3))
        Kit.spire(m, c + V(0, 0, 2.1), 0.9, 0.95, rows: 6, Kit.slate)
        // The clan's cloth hangs from the parapet
        for s in [0, 1] { m.put(c + V(0, 0, 1.62), z: Float(s) * -90) { m.slab(V(0, 0.87, 0), [SIMD2(-0.2, 0), SIMD2(0.2, 0), SIMD2(0.2, -0.46), SIMD2(0, -0.66), SIMD2(-0.2, -0.46)], 0.03, Kit.cloth(foe)); m.ball(V(0, 0.9, -0.28), V(0.085, 0.03, 0.085), Kit.gold) } }
        return m
    }
    static func hive() -> Model {
        let m = Model()
        Kit.yard(m, 2, Mat(color: rgb(0x8DB748), stuff: .leaf))
        func skep(_ x: Float, _ y: Float, _ r: Float, _ rows: Int) {
            Kit.block(m, V(x, y, 0.02), r * 0.92, 0.2, rows: 1, across: 2, Kit.dark)
            m.lathe(V(x, y, 0.22), [SIMD2(0, 0), SIMD2(r * 1.12, 0), SIMD2(r * 1.12, 0.05), SIMD2(0, 0.05)], Kit.pale, r: 0.025)
            m.melt(0.025) { for i in 0..<rows { let f = Float(i) / Float(rows), q = r * max(0.05, 1 - pow(f, 2.3)).squareRoot(); m.ring(V(x, y, 0.33 + f * r * 2.1), q * 0.84, 0.088, Kit.tone(Kit.honey, i % 2 == 0 ? 1.06 : 0.9)); m.ball(V(x, y, 0.33 + f * r * 2.1), V(q * 0.84, q * 0.84, 0.1), Kit.honey) } }
            let a: Float = 0.72, d = V(a, a, 0) * r
            m.ball(V(x, y, 0.4) + d * 0.99, V(0.085, 0.085, 0.085), Kit.tone(Kit.oak, 0.35)); m.lamps.append(Lamp(at: V(x, y, 0.42) + d * 1.4, color: V(1.6, 0.9, 0.3), reach: 0.6))
        }
        skep(0.62, 0.6, 0.42, 9); skep(1.42, 0.58, 0.31, 7); skep(0.56, 1.42, 0.31, 7); skep(1.38, 1.36, 0.36, 8)
        // A full jar with drops down its side
        m.lathe(V(1.74, 1.0, 0.04), [SIMD2(0, 0), SIMD2(0.1, 0), SIMD2(0.14, 0.1), SIMD2(0.12, 0.22), SIMD2(0, 0.22)], Mat(color: rgb(0xC4642E), shine: 0.5)); m.ball(V(1.74, 1.0, 0.27), V(0.12, 0.12, 0.05), Mat(color: rgb(0xFFB61E), shine: 1))
        return m
    }
    static func thrower() -> Model {
        let m = Model(), c = V(1, 1, 0)
        Kit.yard(m, 2)
        // A round stone floor under a heavy frame
        m.lathe(c, [SIMD2(0, 0), SIMD2(0.72, 0), SIMD2(0.72, 0.26), SIMD2(0, 0.26)], Kit.mortar)
        for k in 0..<14 { m.put(c + V(0, 0, 0.15), z: Float(k) * 360 / 14) { m.box(V(0.72, 0, 0), V(0.12, 0.155, 0.15), Kit.tone(Kit.stone, m.luck.any(0.82, 1.08)), r: 0.045, rough: 0.01) } }
        for k in 0..<7 { m.box(V(0.5 + Float(k) * 0.167, 1, 0.3), V(0.077, [0.42, 0.58, 0.64, 0.66, 0.64, 0.58, 0.42][k], 0.035), Kit.tone(Kit.pale, m.luck.any(0.85, 1.1)), r: 0.02) }
        for y in [0.62, 1.38] as [Float] {
            m.rod(V(0.58, y, 0.34), V(1.05, y, 1.3), 0.085, 0.075, Kit.wood); m.rod(V(1.5, y, 0.34), V(1.05, y, 1.3), 0.085, 0.075, Kit.wood); m.rod(V(0.74, y, 0.72), V(1.36, y, 0.72), 0.055, nil, Kit.oak)
            m.ball(V(1.05, y, 1.3), 0.13, Kit.gold); for x in [0.58, 1.5] as [Float] { m.ring(V(x + (x < 1 ? 0.07 : -0.07), y, 0.48), 0.085, 0.03, Kit.iron) }
        }
        m.rod(V(1.05, 0.55, 1.3), V(1.05, 1.45, 1.3), 0.06, nil, Kit.iron)
        // The arm: a spoon with its boulder up at the left, a box of stones at the other end
        let low = V(1.55, 0.86, 0.72), high = V(0.3, 1.14, 1.98)
        m.rod(low, high, 0.115, 0.08, Kit.oak)
        for f in [0.3, 0.38, 0.62, 0.7] as [Float] { m.ball(simd_mix(low, high, V(repeating: f)), 0.125 - f * 0.03, Kit.rope) }
        m.melt(0.03) { m.ball(high, V(0.3, 0.3, 0.2), Kit.wood); m.ball(high + V(0, 0, 0.17), V(0.27, 0.27, 0.2), Kit.oak, cut: true) }
        m.ring(high + V(0, 0, 0.03), 0.27, 0.035, Kit.gold); m.ball(high + V(0, 0, 0.17), V(0.24, 0.23, 0.22), Kit.tone(Kit.stone, 0.92), rough: 0.03)
        m.box(low - V(0, 0, 0.1), V(0.23, 0.23, 0.2), Kit.iron, r: 0.05, taper: 0.5); for (x, y) in [(-0.08, -0.07), (0.09, 0.04), (-0.05, 0.1)] as [(Float, Float)] { m.ball(low + V(x, y, 0.13), 0.1, Kit.dark, rough: 0.02) }
        // Boulders ready at the front
        for (p, r) in [(V(0.5, 1.68, 0.17), 0.17), (V(0.84, 1.74, 0.14), 0.14), (V(0.68, 1.7, 0.39), 0.14), (V(1.72, 0.55, 0.15), 0.15)] as [(V, Float)] { m.ball(p, V(r, r * 0.95, r * 0.92), Kit.tone(Kit.stone, 0.95), rough: 0.025) }
        m.lamps.append(Lamp(at: V(1.5, 1.72, 0.55), color: V(2.6, 1.4, 0.45), reach: 1.2)); m.rod(V(1.5, 1.72, 0), V(1.5, 1.72, 0.45), 0.04, 0.035, Kit.oak); m.ball(V(1.5, 1.72, 0.53), V(0.06, 0.06, 0.08), Kit.lamp); m.ring(V(1.5, 1.72, 0.46), 0.05, 0.02, Kit.iron)
        return m
    }
    /// Joined at -x, +x, -y, +y like `BuildingArt.wallPiece`.
    static func wall(_ mask: Int) -> Model {
        // Straight pieces are low and plain, so that corners, ends and gates of the line stand out
        let m = Model(), isStraight = mask == 3 || mask == 12, mid: Float = isStraight ? 0.2525 : 0.385, long: Float = isStraight ? 0.25 : 0.117
        for (i, s) in [(0, 90), (1, 270), (2, 180), (3, 0)] as [(Int, Float)] where mask >> i & 1 == 1 {
            m.put(V(0.5, 0.5, 0), z: s) {
                m.box(V(0, mid, 0.25), V(0.19, long, 0.25), Kit.mortar)
                for r in 0..<3 { for e in [-1, 1] as [Float] { m.box(V(e * 0.16, mid + (isStraight ? [-0.1, 0.1, -0.05][r] : 0), 0.09 + Float(r) * 0.165), V(0.07, isStraight ? 0.14 : long, 0.078), Kit.tone(Kit.stone, m.luck.any(0.72, 1)), r: 0.03, rough: 0.006) } }
                m.box(V(0, mid, 0.55), V(0.27, long, 0.055), Kit.tone(Kit.dark, 1.12), r: 0.035)
            }
        }
        if isStraight { return m }
        Kit.block(m, V(0.5, 0.5, 0), 0.25, 0.64, rows: 3, across: 2, wide: 0.12)
        m.box(V(0.5, 0.5, 0.7), V(0.33, 0.33, 0.07), Kit.tone(Kit.dark, 1.12), r: 0.045); m.box(V(0.5, 0.5, 0.79), V(0.22, 0.22, 0.05), Kit.gold, r: 0.04); m.ball(V(0.5, 0.5, 0.87), 0.1, Kit.gold)
        return m
    }
}
