import Foundation
import simd

/// The Keep, the camp, and where stone, honey and troops come from.
enum Economy {
    static var all: [Look] {
        func set(_ kind: String, _ n: Int, _ up: [Int], _ model: @escaping (Int) -> Model) -> [Look] { up.enumerated().map { t, u in Look("\(kind)\(t)", squares: n, up: u) { model(t) } } }
        func clan(_ kind: String, _ up: [Int], _ model: @escaping (Int, Bool) -> Model) -> [Look] { up.enumerated().flatMap { t, u in [Look("\(kind)\(t)", squares: 3, up: u) { model(t, false) }, Look("\(kind)\(t).foe", squares: 3, up: u) { model(t, true) }] } }
        return set("quarry", 2, [80, 80, 90, 100], quarry) + set("hive", 2, [60, 60, 60, 90], hive)
            + set("stoneyard", 3, [70, 80, 90, 130], stoneyard)
            + set("cellar", 3, [70, 75, 110, 140], cellar)
            + set("green", 3, [70, 80, 90, 110]) { green($0, false) } + set("green", 3, [70, 80, 90, 110]) { green($0, true) }.map { Look("\($0.name).foe", squares: 3, up: 110, model: $0.model) }
            + clan("drill", [75, 85, 105, 145], drill)
            + clan("smithy", [60, 65, 75, 95], smithy)
            + clan("hut", [60, 65, 85, 100], hut)
            + [(keep0, 90), (keep1, 120), (keep2, 145), (keep3, 190)].enumerated().flatMap { t, k in [Look("keep\(t)", squares: 4, up: k.1) { k.0(false) }, Look("keep\(t).foe", squares: 4, up: k.1) { k.0(true) }] }
    }

    // MARK: What the village buildings share

    /// What each look is built of.
    private struct Step { let roof: Mat, trim: Mat, stone: Mat, post: Mat, band: Mat, tip: Mat }
    private static let kits = [Step(roof: thatch, trim: Kit.oak, stone: Kit.dark, post: Kit.wood, band: Kit.rope, tip: Kit.oak), Step(roof: shingle, trim: Kit.pale, stone: Kit.stone, post: Kit.wood, band: Kit.iron, tip: Kit.pale),
                               Step(roof: copper, trim: rib, stone: Kit.stone, post: Kit.wood, band: copper, tip: Kit.gold), Step(roof: blue, trim: deep, stone: cream, post: Kit.oak, band: Kit.gold, tip: Kit.gold)]
    private static let lawn = Mat(color: rgb(0x8DB748), stuff: .leaf, isGreen: true), hole = Kit.tone(Kit.oak, 0.3)

    /// x runs to the right of the picture, y to who looks at it.
    private static func front(_ m: Model, _ p: V, _ work: () -> Void) { m.put(p, z: -45, work) }
    /// A cut block; p: the middle of its foot.
    private static func cut(_ m: Model, _ p: V, _ half: V, _ mat: Mat, turn: Float = 0) { m.put(p, z: turn) { m.box(V(0, 0, half.z), half, Kit.tone(mat, m.luck.any(0.9, 1.08)), r: 0.04, rough: 0.008) } }
    private static func rock(_ m: Model, _ p: V, _ s: Float, _ mat: Mat) { m.put(p, z: m.luck.any(0, 90), y: m.luck.any(-9, 9)) { m.box(V(0, 0, s * 0.55), V(s, s * m.luck.any(0.75, 0.95), s * 0.75), Kit.tone(mat, m.luck.any(0.84, 1.08)), r: s * 0.35, rough: 0.018) } }
    /// Stones in rows round a block with sides of its own length.
    private static func masonry(_ m: Model, _ c: V, _ hx: Float, _ hy: Float, _ high: Float, rows: Int, _ mat: Mat, wide: Float = 0.3) {
        m.box(c + V(0, 0, high / 2), V(hx * 0.97, hy * 0.97, high / 2), Kit.mortar, r: 0.02)
        let h = high / Float(rows)
        for r in 0..<rows { for s in 0..<4 { m.put(c + V(0, 0, h * (Float(r) + 0.5)), z: Float(s) * 90) {
            let a = s % 2 == 0 ? hx : hy, b = s % 2 == 0 ? hy : hx, n = max(1, Int((2 * a / wide).rounded())), w = 2 * a / Float(n)
            var x = -a, left = r % 2 == 0 || n == 1 ? w : w / 2
            while x < a - 0.01 { left = min(left, a - x); m.box(V(x + left / 2, b - 0.03, 0), V(left / 2 - 0.006, 0.05 + m.luck.any(0.005, 0.025), h / 2 - 0.006), Kit.tone(mat, m.luck.any(0.84, 1.1)), r: 0.035, rough: 0.008); x += left; left = w }
        } } }
    }
    private static func wheel(_ m: Model, _ p: V, _ r: Float, _ wood: Mat, _ rim: Mat, spokes: Int = 6) {
        m.put(p, x: 90) { m.ring(.zero, r, 0.036, wood); m.ring(.zero, r + 0.022, 0.026, rim); for k in 0..<spokes { let a = Float(k) * 2 * .pi / Float(spokes); m.rod(.zero, V(cos(a), sin(a), 0) * r, 0.022, nil, wood) }; m.ball(.zero, V(0.055, 0.055, 0.06), rim) }
    }
    /// A cart along x with its load.
    private static func cart(_ m: Model, _ p: V, turn: Float, _ t: Int, _ load: () -> Void) {
        let k = kits[t]
        m.put(p, z: turn) {
            for i in 0..<4 { m.box(V(0, -0.165 + Float(i) * 0.11, 0.24), V(0.34, 0.05, 0.03), Kit.tone(Kit.pale, m.luck.any(0.85, 1.05)), r: 0.02) }
            for e: Float in [-1, 1] { m.box(V(0, e * 0.22, 0.33), V(0.36, 0.028, 0.085), k.post); m.rod(V(0.3, e * 0.17, 0.25), V(0.66, e * 0.15, 0.3), 0.032, 0.028, Kit.oak); wheel(m, V(-0.06, e * 0.29, 0.2), 0.17, Kit.oak, k.band); for x: Float in [-0.25, 0.25] { m.box(V(x, e * 0.23, 0.33), V(0.03, 0.032, 0.095), k.band, r: 0.01) } }
            m.box(V(-0.35, 0, 0.33), V(0.028, 0.22, 0.085), k.post)
            m.put(V(0, 0, 0.27), load)
        }
    }
    private static func log(_ m: Model, _ a: V, _ b: V, _ r: Float, _ mat: Mat = Kit.wood) { m.rod(a, b, r, nil, mat); let d = simd_normalize(b - a); for (e, s) in [(a, Float(-1)), (b, Float(1))] { m.ball(e + d * s * r * 0.62, r * 0.66, Kit.pale) } }
    /// Bundles of straw in rings, like a hat.
    private static func hat(_ m: Model, _ c: V, _ r: Float, _ high: Float, rows: Int, _ mat: Mat = thatch) {
        m.lathe(c, [SIMD2(0, 0), SIMD2(r * 0.9, 0), SIMD2(0, high * 0.95)], Kit.tone(mat, 0.6))
        for i in 0..<rows { let f = Float(i) / Float(rows), q = r * (1 - f), q2 = r * max(0.02, 1 - f - 1.5 / Float(rows)), n = max(7, Int(q * 2 * .pi / 0.085)); for k in 0..<n { let a = (Float(k) + m.luck.any(-0.2, 0.2)) * 2 * .pi / Float(n), d = V(cos(a), sin(a), 0), low = m.luck.any(-0.02, 0.035); m.rod(c + d * (q + 0.02) + V(0, 0, f * high + low), c + d * q2 + V(0, 0, min(high, (f + 1.5 / Float(rows)) * high) + 0.02), 0.046, 0.03, Kit.tone(mat, m.luck.any(0.78, 1.16))) } }
        m.ball(c + V(0, 0, high), V(0.08, 0.08, 0.07), Kit.tone(mat, 0.9)); m.ring(c + V(0, 0, high * 0.9), 0.07 + r * 0.06, 0.02, Kit.rope)
    }
    private static func bloom(_ m: Model, _ p: V, _ color: V, _ s: Float = 1) { m.rod(p, p + V(0, 0, 0.14 * s), 0.014, nil, Kit.blade); m.ball(p + V(0, 0, 0.15 * s), V(0.05, 0.05, 0.035) * s, Mat(color: color, stuff: .leaf)); m.ball(p + V(0.012, 0.012, 0.175 * s), 0.02 * s, Kit.gold) }
    private static let petals = [rgb(0xF6F0E2), rgb(0xE86A8C), rgb(0xA676D8), rgb(0xFFC93A)]

    // MARK: Stone and honey

    /// A rock face that is cut away in steps, a crane that grows, and what has been cut so far.
    static func quarry(_ t: Int) -> Model {
        let m = Model(), k = kits[t], rough: Float = [0.02, 0.015, 0.01, 0.006][t], round: Float = [0.1, 0.07, 0.045, 0.035][t], face = t == 0 ? Kit.tone(Kit.dark, 1.22) : t == 3 ? Kit.tone(cream, 0.9) : k.stone, grow = 0.85 + Float(t) * 0.1
        Kit.yard(m, 2)
        m.box(V(1.14, 1.14, 0.06), V(0.66, 0.66, 0.03), Kit.tone(Kit.dark, 0.72), r: 0.028, rough: 0.03)
        // The face: columns of stone, highest in the far corner
        func column(_ x: Float, _ y: Float, _ high: Float) {
            let n = t == 0 ? 1 : max(1, Int((high / 0.3).rounded())), h = high / Float(n)
            if t < 2 { m.box(V(x, y, high * 0.44), V(0.168, 0.168, high * 0.44), Kit.tone(face, 0.62), r: 0.02) }
            for i in 0..<n { m.put(V(x, y, h * Float(i)), z: t < 2 ? m.luck.any(-7, 7) : 0) { m.box(V(m.luck.any(-0.015, 0.015), m.luck.any(-0.015, 0.015), h / 2), V(0.182, 0.182, h / 2 - (t == 0 ? 0 : 0.004)), Kit.tone(face, m.luck.any(0.8, 1.1)), r: round, rough: rough) } }
            if t == 3, m.luck.next() < 0.85 { for e: Float in [0, 1] { m.put(V(x, y, high * 0.55), z: -90 * e) { m.melt(0.01) { m.rod(V(-0.15, 0.185, 0.14), V(0, 0.185, 0.02), 0.022, nil, Kit.gold); m.rod(V(0, 0.185, 0.02), V(0.14, 0.185, -0.12), 0.026, 0.012, Kit.gold) } } } }
            if t < 2, m.luck.next() < 0.6 { Kit.tuft(m, V(x, y, high - 0.01)) }
        }
        let tall: [Float] = [1.1, 0.95, 0.9, 0.62, 0.36]
        for i in 0..<5 { let q = 0.3 + Float(i) * 0.355; column(q, 0.3, tall[i] * grow); if i > 0 { column(0.3, q, tall[i] * grow * 0.92) } }
        for i in 1..<3 { let q = 0.3 + Float(i) * 0.355; column(q, 0.655, tall[i] * 0.42 * grow); if i > 1 { column(0.655, q, tall[i] * 0.34 * grow) } }
        // What hangs on the rope
        func load(_ p: V, _ up: Float, _ s: Float) {
            m.rod(p + V(0, 0, s * 2), p + V(0, 0, up), 0.016, nil, Kit.rope); m.ring(p + V(0, 0, s * 2 + 0.06), 0.035, 0.014, Kit.iron)
            if t == 0 { rock(m, p, s, Kit.stone) } else { cut(m, p, V(s, s, s), k.stone, turn: 12) }
            for a: Float in [0, 90] { m.put(p + V(0, 0, s), z: a + 12) { m.box(.zero, V(s * 1.05, 0.02, s * 1.05), Kit.rope, r: 0.015) } }
        }
        switch t {
        case 0:
            let top = V(1.12, 1.0, 1.62)
            for d in [V(-0.42, 0.3, -1.6), V(0.46, 0.2, -1.6), V(0, -0.45, -1.3)] { m.rod(top + d, top - d * 0.1, 0.055, 0.045, Kit.wood) }
            for z: Float in [-0.05, 0, 0.05] { m.ring(top + V(0, 0, z), 0.075, 0.022, Kit.rope) }
            load(top - V(0, 0, 1.1), 1.05, 0.17)
        default:
            let p = V(0.8, 1.0, 0), high: Float = [0, 1.55, 1.7, 1.95][t], out: Float = [0, 0.66, 0.72, 0.78][t], arm = high - 0.08
            if t == 3 { masonry(m, p, 0.23, 0.23, 1.16, rows: 5, face, wide: 0.24); m.box(p + V(0, 0, 1.19), V(0.28, 0.28, 0.045), Kit.gold, r: 0.03) } else { masonry(m, p, 0.19, 0.19, 0.2, rows: 1, k.stone, wide: 0.2) }
            m.rod(p, p + V(0, 0, high), 0.085, 0.07, k.post)
            m.put(p + V(0, 0, arm), y: -5) { m.box(V(out / 2 - 0.16, 0, 0), V(out / 2 + 0.26, 0.055, 0.06), Kit.pale); m.box(V(out + 0.08, 0, 0), V(0.05, 0.068, 0.072), k.band, r: 0.02); m.box(V(-0.38, 0, 0), V(0.05, 0.068, 0.072), k.band, r: 0.02) }
            m.rod(p + V(0.02, 0, arm - 0.55), p + V(out * 0.62, 0, arm), 0.042, nil, k.post); for z in [arm - 0.58, arm - 0.1] { m.ring(p + V(0, 0, z), 0.082, 0.028, k.band) }
            wheel(m, p + V(out, 0.085, arm + 0.02), 0.085, Kit.oak, k.band, spokes: 4); load(p + V(out, 0.085, 0.62), arm - 0.66, 0.155)
            if t == 1 { m.box(p + V(-0.3, 0, arm - 0.18), V(0.12, 0.12, 0.13), Kit.dark, rough: 0.02) } else {
                // The wheel men walk in
                let r: Float = 0.36, w = p + V(-0.02, t == 3 ? 0.3 : 0.2, 0.44)
                for y: Float in [0, 0.24] { wheel(m, w + V(0, y, 0), r, Kit.pale, k.band, spokes: 8) }
                for i in 0..<16 { let a = Float(i) * .pi / 8; m.rod(w + V(cos(a) * r, 0, sin(a) * r), w + V(cos(a) * r, 0.24, sin(a) * r), 0.024, nil, Kit.wood) }
                Kit.spire(m, p + V(0, 0, high), t == 3 ? 0.4 : 0.34, t == 3 ? 0.5 : 0.34, rows: 3, k.roof)
            }
        }
        // Cut blocks in front
        let s: Float = 0.155
        if t == 0 { rock(m, V(0.62, 1.62, 0), 0.17, Kit.stone); rock(m, V(0.95, 1.7, 0), 0.12, Kit.dark) } else {
            let spots = [V(0.5, 1.64, 0), V(0.83, 1.68, 0), V(0.66, 1.65, 2 * s), V(1.15, 1.7, 0), V(1.0, 1.69, 2 * s)]
            for i in 0..<[0, 2, 3, 5][t] { cut(m, spots[i], V(s, s * 0.9, s), k.stone, turn: m.luck.any(-5, 5)) }
        }
        if t == 0 {
            // A sledge on round logs
            for i in 0..<4 { let x = 1.28 + Float(i) * 0.14; log(m, V(x, 1.36, 0.1), V(x, 1.74, 0.1), 0.05) }
            m.box(V(1.5, 1.55, 0.18), V(0.27, 0.15, 0.03), Kit.pale); rock(m, V(1.5, 1.55, 0.2), 0.15, Kit.stone)
        } else {
            cart(m, V(1.56, 1.36, 0.04), turn: 84, t) { for i in 0..<[0, 2, 3, 4][t] { cut(m, [V(-0.17, 0.02, 0), V(0.15, -0.02, 0), V(0, 0, 0.22), V(0.02, 0, 0.44)][i], V(0.13, 0.13, 0.11), k.stone, turn: Float(i) * 9) } }
        }
        // A pick left in the floor
        m.rod(V(1.24, 1.42, 0.06), V(1.2, 1.3, 0.42), 0.022, nil, Kit.pale); m.rod(V(1.08, 1.34, 0.38), V(1.2, 1.3, 0.43), 0.012, 0.032, Kit.iron); m.rod(V(1.2, 1.3, 0.43), V(1.32, 1.26, 0.38), 0.032, 0.012, Kit.iron)
        return m
    }

    private static func skep(_ m: Model, _ p: V, _ r: Float, _ rows: Int) {
        m.melt(0.025) { for i in 0..<rows { let f = Float(i) / Float(rows), q = r * max(0.05, 1 - pow(f, 2.3)).squareRoot(), c = p + V(0, 0, f * r * 2.1); m.ring(c, q * 0.84, 0.088, Kit.tone(Kit.honey, i % 2 == 0 ? 1.06 : 0.9)); m.ball(c, V(q * 0.84, q * 0.84, 0.1), Kit.honey) } }
        let d = V(0.72, 0.72, 0) * r
        m.ball(p + V(0, 0, 0.07) + d * 0.99, V(0.085, 0.085, 0.085), Kit.tone(Kit.oak, 0.35)); m.lamps.append(Lamp(at: m.place(p + V(0, 0, 0.09) + d * 1.4), color: V(1.6, 0.9, 0.3), reach: 0.6))
    }
    /// A full jar.
    private static func jar(_ m: Model, _ p: V, _ s: Float = 1) {
        m.put(p, scale: s) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.1, 0), SIMD2(0.14, 0.1), SIMD2(0.12, 0.22), SIMD2(0, 0.22)], Mat(color: rgb(0xC4642E), shine: 0.5)); m.ball(V(0, 0, 0.23), V(0.12, 0.12, 0.05), Mat(color: rgb(0xFFB61E), shine: 1)) }
    }
    static func hive(_ t: Int) -> Model {
        let m = Model(), k = kits[t]
        Kit.yard(m, 2, lawn)
        func stand(_ x: Float, _ y: Float, _ r: Float, _ rows: Int, _ foot: Mat) { Kit.block(m, V(x, y, 0.02), r * 0.92, 0.2, rows: 1, across: 2, foot); m.lathe(V(x, y, 0.22), [SIMD2(0, 0), SIMD2(r * 1.12, 0), SIMD2(r * 1.12, 0.05), SIMD2(0, 0.05)], Kit.pale, r: 0.025); skep(m, V(x, y, 0.33), r, rows) }
        func flowers(_ spots: [(Float, Float)]) { for (i, p) in spots.enumerated() { bloom(m, V(p.0, p.1, 0.04), petals[i % 4], m.luck.any(0.9, 1.3)) } }
        switch t {
        case 0:
            // Hollow logs with straw hats, as the first beekeepers had them
            func hollow(_ x: Float, _ y: Float, _ r: Float, _ high: Float) {
                m.melt(0.03, rough: 0.02) { m.lathe(V(x, y, 0), [SIMD2(0, 0), SIMD2(r * 1.1, 0), SIMD2(r * 0.98, 0.15), SIMD2(r, high), SIMD2(0, high)], Kit.tone(Kit.wood, 0.85)); for i in 0..<9 { let a = Float(i) * 0.7; m.rod(V(x + cos(a) * r, y + sin(a) * r, 0.03), V(x + cos(a + 0.1) * r * 0.97, y + sin(a + 0.1) * r * 0.97, high - 0.03), 0.045, nil, Kit.tone(Kit.wood, i % 2 == 0 ? 0.75 : 1)) } }
                for z in [high * 0.28, high * 0.8] { m.ring(V(x, y, z), r * 1.06, 0.03, Kit.rope) }
                hat(m, V(x, y, high), r * 1.5, r * 1.35, rows: 3)
                front(m, V(x, y, high * 0.55)) { m.ball(V(0, r * 1.02, 0), V(0.085, 0.06, 0.1), hole); m.box(V(0, r * 1.12, -0.13), V(0.11, 0.06, 0.02), Kit.pale); m.ball(V(0.02, r * 1.1, -0.06), V(0.05, 0.03, 0.06), Mat(color: rgb(0xFFB61E), shine: 1)) }
                m.lamps.append(Lamp(at: V(x + r * 1.1, y + r * 1.1, high * 0.55), color: V(1.6, 0.9, 0.3), reach: 0.6))
            }
            hollow(0.62, 0.64, 0.33, 0.78); hollow(1.42, 0.6, 0.25, 0.5)
            m.lathe(V(0.62, 1.42, 0), [SIMD2(0, 0), SIMD2(0.36, 0), SIMD2(0.31, 0.2), SIMD2(0, 0.2)], Kit.wood, rough: 0.015); m.lathe(V(0.62, 1.42, 0.2), [SIMD2(0, 0), SIMD2(0.28, 0), SIMD2(0, 0.02)], Kit.pale); skep(m, V(0.62, 1.42, 0.29), 0.27, 6)
            log(m, V(1.12, 1.62, 0.13), V(1.66, 1.4, 0.13), 0.1); jar(m, V(1.56, 1.1, 0.04), 0.9)
            flowers([(1.05, 1.1), (1.2, 1.2), (0.98, 1.25), (1.75, 0.95), (0.25, 1.0), (1.3, 1.78), (1.0, 1.78)])
        case 1:
            // A shed of timber over a bench of hives
            for y: Float in [0.28, 1.66] { for x: Float in [0.36, 0.98] { m.box(V(x, y, 0.06), V(0.1, 0.1, 0.07), Kit.stone, rough: 0.01); m.rod(V(x, y, 0.05), V(x, y, 1.12), 0.055, nil, Kit.wood) }; m.box(V(0.67, y, 1.1), V(0.42, 0.05, 0.055), Kit.wood); m.slab(V(0.67, y, 1.14), [SIMD2(-0.36, 0), SIMD2(0.36, 0), SIMD2(0, 0.34)], 0.03, Kit.pale) }
            for i in 0..<4 { m.box(V(0.44 + Float(i) * 0.145, 0.97, 0.3), V(0.066, 0.72, 0.035), Kit.tone(Kit.pale, m.luck.any(0.86, 1.06)), r: 0.02) }
            skep(m, V(0.67, 0.58, 0.41), 0.29, 6); skep(m, V(0.67, 1.32, 0.41), 0.29, 6)
            gable(m, V(0.67, 0.97, 1.6), 0.52, 0.42, 0.84, rows: 3, shingle, trim: Kit.pale, thick: 0.028, edge: 0.07)
            stand(1.45, 1.38, 0.33, 7, Kit.stone); jar(m, V(1.5, 0.84, 0.04)); m.box(V(1.5, 0.45, 0.14), V(0.2, 0.16, 0.13), Kit.pale); for z: Float in [0.08, 0.2] { m.box(V(1.5, 0.45, z), V(0.21, 0.17, 0.02), Kit.wood, r: 0.01) }
            flowers([(1.15, 0.95), (1.2, 0.4), (1.78, 1.0), (1.75, 0.72), (1.05, 1.75), (1.2, 1.78)])
        case 2:
            // A wall with a niche for each hive
            masonry(m, V(0.44, 0.98, 0.02), 0.24, 0.8, 1.14, rows: 4, Kit.stone)
            m.box(V(0.78, 0.98, 0.14), V(0.34, 0.8, 0.13), Kit.stone, r: 0.04, rough: 0.008); m.box(V(0.78, 0.98, 0.27), V(0.36, 0.82, 0.03), copper)
            for y: Float in [0.57, 1.38] {
                m.put(V(0.68, y, 0.3), z: -90) { m.slab(V(0, 0.02, 0), arch(0.31, 0.8), 0.03, hole); for i in 0..<7 { m.put(V(0, 0.03, 0.48), y: -90 + 180 * (Float(i) + 0.5) / 7) { m.box(V(0, 0, 0.36), V(0.085, 0.06, 0.06), i == 3 ? copper : Kit.tone(Kit.stone, m.luck.any(0.95, 1.1)), r: 0.03) } } }
                skep(m, V(0.82, y, 0.38), 0.27, 6)
            }
            gable(m, V(0.46, 0.98, 1.42), 0.42, 0.3, 0.9, rows: 2, copper, trim: rib, thick: 0.028, edge: 0.065)
            for y: Float in [0.05, 1.9] { m.ball(V(0.46, y, 1.52), 0.075, Kit.gold) }
            stand(1.48, 1.42, 0.35, 8, Kit.stone); stand(1.5, 0.52, 0.27, 6, Kit.stone); jar(m, V(1.7, 0.95, 0.04)); jar(m, V(1.48, 0.98, 0.04), 0.75)
            flowers([(1.25, 0.95), (1.05, 1.78), (1.2, 1.8), (1.25, 0.2)])
        default:
            stand(0.62, 0.6, 0.42, 9, cream); stand(1.42, 0.58, 0.31, 7, cream); stand(0.56, 1.42, 0.31, 7, cream); stand(1.38, 1.36, 0.36, 8, cream)
            // Slate caps, and a roof on gold posts over the oldest hive
            for (x, y, r) in [(1.42, 0.58, 0.31), (0.56, 1.42, 0.31), (1.38, 1.36, 0.36)] as [(Float, Float, Float)] { m.lathe(V(x, y, 0.3 + r * 1.86), [SIMD2(0, 0), SIMD2(r * 0.66, 0), SIMD2(r * 0.5, r * 0.26), SIMD2(0, r * 0.56)], blue, r: 0.03); m.ring(V(x, y, 0.3 + r * 1.86), r * 0.66, 0.028, k.band); m.ball(V(x, y, 0.33 + r * 2.5), r * 0.19, k.band) }
            for d in [V(-0.4, -0.4, 0), V(0.4, -0.4, 0), V(-0.4, 0.4, 0), V(0.4, 0.4, 0)] { m.rod(V(0.62, 0.6, 0.2) + d, V(0.62, 0.6, 1.42) + d, 0.036, nil, deep); m.ball(V(0.62, 0.6, 0.24) + d, 0.06, deep) }
            m.lathe(V(0.62, 0.6, 1.38), [SIMD2(0, 0), SIMD2(0.64, 0), SIMD2(0.64, 0.05), SIMD2(0, 0.05)], deep, r: 0.03); Kit.spire(m, V(0.62, 0.6, 1.44), 0.68, 0.6, rows: 4, blue)
            jar(m, V(1.74, 1.0, 0.04))
        }
        return m
    }

    // MARK: The stoneyard

    /// Cut stones in rows on a wall that looks to y; `free`: where there are none at a height, from left to right.
    private static func face(_ m: Model, _ p: V, _ w: Float, _ high: Float, rows: Int, _ mat: Mat, wide: Float = 0.27, free: (Float) -> [(Float, Float)]) {
        let h = high / Float(rows)
        for r in 0..<rows {
            let z = h * (Float(r) + 0.5)
            var x = -w
            for (a, b) in free(z) + [(w, w)] {
                let long = a - x
                if long > 0.04 {
                    let n = max(1, Int((long / wide).rounded())), one = long / Float(n)
                    var q = x, left = r % 2 == 0 || n == 1 ? one : one / 2
                    while q < a - 0.01 { left = min(left, a - q); m.box(p + V(q + left / 2, 0, z), V(left / 2 - 0.006, 0.05 + m.luck.any(0, 0.02), h / 2 - 0.006), Kit.tone(mat, m.luck.any(0.84, 1.1)), r: 0.035, rough: 0.008); q += left; left = one }
                }
                x = b
            }
        }
    }
    /// A wall with open arches, each in its ring of stones.
    private static func arcade(_ m: Model, _ p: V, _ w: Float, _ high: Float, arches: Int, _ a: Float, _ tall: Float, rows: Int, _ stone: Mat, key: Mat) {
        let xs = (0..<arches).map { -w + 2 * w * (Float($0) + 0.5) / Float(arches) }, side = tall - a, n = 9
        m.melt(0.003) { m.box(p + V(0, -0.1, high / 2), V(w, 0.1, high / 2), Kit.mortar, r: 0.01); for x in xs { m.slab(p + V(x, -0.1, -0.05), arch(a, tall + 0.05), 0.25, Kit.mortar, cut: true) } }
        face(m, p, w, high, rows: rows, stone) { z in z > tall + 0.1 ? [] : xs.map { let q = z < side ? a + 0.1 : max(0, (a + 0.1) * (a + 0.1) - (z - side) * (z - side)).squareRoot(); return ($0 - q, $0 + q) } }
        for x in xs { m.put(p + V(x, 0, 0)) {
            for e: Float in [-1, 1] { for i in 0..<3 { m.box(V(e * (a + 0.07), -0.04, side * (Float(i) + 0.5) / 3), V(0.085 + Float(i % 2) * 0.02, 0.14, side / 6 - 0.005), Kit.tone(stone, m.luck.any(0.98, 1.14)), r: 0.035, rough: 0.005) } }
            for i in 0..<n { m.put(V(0, -0.03, side), y: -90 + 180 * (Float(i) + 0.5) / Float(n)) { let k = i == n / 2; m.box(V(0, k ? 0.03 : 0, a + (k ? 0.11 : 0.08)), V(.pi * (a + 0.09) / Float(n) / 2 - 0.004, 0.14, k ? 0.14 : 0.1), k ? key : Kit.tone(stone, m.luck.any(0.98, 1.14)), r: 0.035) } }
        } }
    }
    /// Blocks in order, `n` of them along each axis.
    private static func stack(_ m: Model, _ p: V, _ n: (Int, Int, Int), _ s: V, _ mat: Mat, loose: Float = 0.015) {
        for z in 0..<n.2 { for x in 0..<n.0 { for y in 0..<n.1 { cut(m, p + V((Float(x) - Float(n.0 - 1) / 2) * s.x * 2.05 + m.luck.any(-loose, loose), (Float(y) - Float(n.1 - 1) / 2) * s.y * 2.05 + m.luck.any(-loose, loose), Float(z) * s.z * 2), s, Kit.tone(mat, m.luck.any(0.92, 1.08)), turn: m.luck.any(-2, 2)) } } }
    }
    /// A beam out of the wall with a block on its rope.
    private static func hoist(_ m: Model, _ p: V, _ t: Int, down: Float) {
        let k = kits[t], s: Float = 0.13
        m.box(p + V(0, 0.18, 0), V(0.05, 0.34, 0.055), Kit.pale); m.box(p + V(0, 0.47, 0), V(0.065, 0.04, 0.07), k.band, r: 0.02)
        m.put(p + V(0, 0.4, -0.1), z: 90) { wheel(m, .zero, 0.06, Kit.oak, k.band, spokes: 4) }
        m.rod(p + V(0, 0.4, -0.12), p + V(0, 0.4, -down), 0.016, nil, Kit.rope); cut(m, p + V(0, 0.4, -down - 2 * s), V(s, s, s), k.stone)
        m.box(p + V(0, 0.4, -down - s), V(s * 1.06, 0.022, s * 1.06), Kit.rope, r: 0.015); m.box(p + V(0, 0.4, -down - s), V(0.022, s * 1.06, s * 1.06), Kit.rope, r: 0.015)
    }

    /// A heap behind a log fence, a shed, a stone house with open arches, and that house with a tower.
    static func stoneyard(_ t: Int) -> Model {
        let m = Model(), k = kits[t]
        Kit.yard(m, 3)
        switch t {
        case 0:
            // Pointed logs on the far sides, rails in front
            for s in 0..<2 { for i in 0..<12 { let q = 0.2 + Float(i) * 0.235, h = m.luck.any(0.78, 0.98), p = s == 0 ? V(q, 0.2, 0) : V(0.2, q, 0); if s == 1 && i == 0 { continue }
                m.rod(p, p + V(0, 0, h), 0.105, 0.1, Kit.tone(i % 2 == 0 ? Kit.wood : Kit.pale, m.luck.any(0.82, 1))); m.rod(p + V(0, 0, h), p + V(0, 0, h + 0.17), 0.095, 0.02, Kit.pale) } }
            for z: Float in [0.3, 0.64] { m.rod(V(0.2, 0.33, z), V(2.8, 0.33, z), 0.045, nil, Kit.oak); m.rod(V(0.33, 0.2, z), V(0.33, 2.8, z), 0.045, nil, Kit.oak) }
            for (a, b) in [(V(0.24, 2.78, 0), V(1.1, 2.78, 0)), (V(2.78, 0.24, 0), V(2.78, 1.1, 0))] { m.rod(b, b + V(0, 0, 0.62), 0.085, nil, Kit.wood); m.ball(b + V(0, 0, 0.62), 0.085, Kit.pale); for z: Float in [0.22, 0.46] { log(m, a + V(0, 0, z), b + V(0, 0, z), 0.055); m.ring(b + V(0, 0, z), 0.09, 0.022, Kit.rope) } }
            // The heap
            for (x, y, z, s) in [(0.8, 0.85, 0, 0.36), (1.42, 0.78, 0, 0.33), (0.8, 1.48, 0, 0.33), (1.45, 1.42, 0, 0.36), (1.98, 1.0, 0, 0.25), (1.0, 2.02, 0, 0.25), (1.95, 1.55, 0, 0.21), (1.05, 1.05, 0.42, 0.33), (1.5, 1.08, 0.38, 0.27), (1.1, 1.52, 0.38, 0.26), (1.2, 1.2, 0.84, 0.25)] as [(Float, Float, Float, Float)] { rock(m, V(x, y, z), s, m.luck.next() < 0.4 ? Kit.stone : Kit.tone(Kit.dark, 1.25)) }
            // A roof of straw on poles over what is cut, and a sledge
            for i in 0..<4 { let x = 1.72 + Float(i) * 0.17; log(m, V(x, 2.08, 0.09), V(x, 2.58, 0.09), 0.05) }
            m.box(V(1.98, 2.33, 0.17), V(0.36, 0.2, 0.03), Kit.pale); cut(m, V(1.98, 2.33, 0.2), V(0.2, 0.16, 0.15), Kit.stone, turn: 6); for e: Float in [-0.1, 0.1] { m.box(V(1.98 + e, 2.33, 0.35), V(0.02, 0.175, 0.17), Kit.rope, r: 0.012) }
            m.rod(V(2.32, 2.33, 0.18), V(2.68, 2.5, 0.06), 0.022, nil, Kit.rope)
            for (x, y) in [(2.25, 0.62), (2.62, 0.62), (2.25, 1.35), (2.62, 1.35)] as [(Float, Float)] { m.rod(V(x, y, 0), V(x, y, 1.0), 0.05, nil, Kit.wood) }
            stack(m, V(2.44, 0.98, 0.03), (1, 2, 2), V(0.15, 0.17, 0.13), Kit.stone)
            gable(m, V(2.44, 0.98, 1.32), 0.42, 0.34, 0.52, rows: 2, thatch, trim: Kit.oak, thick: 0.05, edge: 0.05)
        case 1:
            let c = V(1.36, 1.4, 0)
            masonry(m, V(0.3, 1.4, 0), 0.12, 1.15, 0.75, rows: 3, Kit.stone); masonry(m, V(1.36, 0.28, 0), 1.0, 0.12, 0.75, rows: 3, Kit.stone)
            m.box(c + V(0, 0, 0.06), V(1.08, 1.12, 0.05), Kit.tone(Kit.pale, 0.8), r: 0.02)
            stack(m, V(0.86, 0.9, 0.1), (2, 2, 3), V(0.2, 0.2, 0.16), Kit.stone); stack(m, V(1.86, 0.84, 0.1), (2, 2, 3), V(0.19, 0.19, 0.16), Kit.stone); stack(m, V(0.9, 1.95, 0.1), (2, 2, 3), V(0.2, 0.2, 0.15), Kit.stone); stack(m, V(1.85, 1.95, 0.1), (2, 2, 2), V(0.19, 0.19, 0.16), Kit.stone)
            for x: Float in [-1, 1] { for y: Float in [-1, 0, 1] { let p = c + V(x * 1.02, y * 1.04, 0); m.box(p + V(0, 0, 0.1), V(0.14, 0.14, 0.12), Kit.stone, rough: 0.01); m.rod(p, p + V(0, 0, 1.2), 0.08, nil, Kit.wood); for e: Float in [-1, 1] where abs(y + e * 0.5) < 1 { m.rod(p + V(0, 0, 0.88), p + V(0, e * 0.3, 1.18), 0.045, nil, Kit.wood) } } }
            for x: Float in [-1, 1] { m.box(c + V(x * 1.02, 0, 1.23), V(0.08, 1.2, 0.075), Kit.wood) }
            for y: Float in [-1.04, 1.04] { m.box(c + V(0, y, 1.23), V(1.12, 0.07, 0.08), Kit.wood); m.slab(c + V(0, y, 1.28), [SIMD2(-0.98, 0), SIMD2(0.98, 0), SIMD2(0, 0.72)], 0.04, Kit.pale); m.box(c + V(0, y + 0.06, 1.55), V(0.05, 0.03, 0.3), Kit.wood); for e: Float in [-1, 1] { m.rod(c + V(0, y + 0.06, 1.36), c + V(e * 0.45, y + 0.06, 1.62), 0.04, nil, Kit.wood) } }
            gable(m, c + V(0, 0, 2.08), 1.22, 0.86, 1.25, rows: 5, shingle, trim: Kit.pale)
            m.put(c, z: 0) { hoist(m, V(0, 1.1, 1.32), 1, down: 0.5) }
            stack(m, V(2.66, 2.52, 0.03), (1, 2, 1), V(0.14, 0.15, 0.13), Kit.stone); cut(m, V(2.66, 2.5, 0.29), V(0.14, 0.14, 0.13), Kit.stone, turn: 14)
        default:
            let isTop = t == 3, c = V(1.36, 1.36, 0), f: Float = isTop ? 0.3 : 0.2, hx: Float = 1.02, hy: Float = 1.06, h: Float = isTop ? 1.34 : 1.18, rise: Float = isTop ? 0.86 : 0.78, top = f + h
            masonry(m, c, hx + 0.16, hy + 0.16, f, rows: 1, isTop ? cream : Kit.dark, wide: 0.36); m.box(c + V(0, 0, f - 0.01), V(hx + 0.15, hy + 0.15, 0.035), k.stone, r: 0.03)
            // Dark inside, with blocks right behind the arches
            m.box(c + V(-0.35, -0.35, f + h / 2), V(hx - 0.37, hy - 0.37, h / 2), Kit.tone(Kit.oak, 0.45)); m.box(c + V(0, 0, top - 0.03), V(hx - 0.05, hy - 0.05, 0.03), Kit.oak)
            m.box(c + V(0, 0.07 - hy, f + h / 2), V(hx, 0.07, h / 2), k.stone); m.box(c + V(0.07 - hx, 0, f + h / 2), V(0.07, hy, h / 2), k.stone)
            let block = isTop ? Kit.tone(Kit.stone, 1.05) : cream
            stack(m, c + V(0, hy - 0.42, f + 0.02), (4, 1, isTop ? 2 : 1), V(0.2, 0.17, 0.15), block); stack(m, c + V(hx - 0.42, -0.1, f + 0.02), (1, 4, isTop ? 2 : 1), V(0.17, 0.2, 0.15), block)
            let u = hx - 0.42, v = hy - 0.42
            var loose: [(Float, Float)] = [(-0.14, v), (u, 0.5), (u, -0.5)]
            if isTop { loose = [(-0.55, v), (u, 0.55)] }
            for (x, y) in loose { cut(m, c + V(x, y, f + (isTop ? 0.62 : 0.32)), V(0.17, 0.17, 0.13), block, turn: 9) }
            m.lamps.append(Lamp(at: c + V(0, hy - 0.16, top - 0.16), color: V(3.4, 1.9, 0.6), reach: 1)); for y: Float in [-0.5, 0.5] { m.lamps.append(Lamp(at: c + V(hx - 0.16, y, top - 0.16), color: V(3.4, 1.9, 0.6), reach: 1)) }
            m.put(c + V(0, 0, f)) { arcade(m, V(0, hy, 0), hx, h, arches: isTop ? 2 : 1, isTop ? 0.36 : 0.5, isTop ? 1.06 : 0.98, rows: isTop ? 6 : 5, k.stone, key: k.band) }
            m.put(c + V(0, 0, f), z: -90) { arcade(m, V(0, hx, 0), hy, h, arches: 2, 0.37, isTop ? 1.06 : 0.94, rows: isTop ? 6 : 5, k.stone, key: k.band) }
            for (x, y) in [(1, 1), (-1, 1), (1, -1)] as [(Float, Float)] { for i in 0..<5 { m.box(c + V(x * hx, y * hy, f + h * (Float(i) + 0.5) / 5), V(i % 2 == 0 ? 0.15 : 0.1, i % 2 == 0 ? 0.1 : 0.15, h / 10 - 0.005), Kit.tone(k.stone, m.luck.any(1, 1.12)), r: 0.035) } }
            // A band of metal under the roof, and the gable
            m.box(c + V(0, 0, top + 0.02), V(hx + 0.09, hy + 0.09, 0.045), k.band, r: 0.03)
            m.slab(c + V(0, hy - 0.06, top + 0.05), [SIMD2(-hx, 0), SIMD2(hx, 0), SIMD2(0, rise)], 0.05, Kit.mortar); face(m, c + V(0, hy, top + 0.06), hx, rise, rows: 4, k.stone) { z in let q = hx * (1 - z / rise) - 0.02; return [(-hx, -q), (q, hx)] }
            gable(m, c + V(0, 0, top + rise + 0.14), hx + 0.2, rise + 0.16, hy + 0.14, rows: 5, k.roof, trim: k.trim)
            for y: Float in [-1, 1] { m.ball(c + V(0, y * (hy + 0.16), top + rise + 0.3), 0.1, Kit.gold) }
            hoist(m, c + V(0, hy + 0.05, top + 0.4), t, down: 0.34)
            if isTop {
                let s = c + V(0, -0.1, top + 0.3)
                masonry(m, s, 0.46, 0.46, 1.1, rows: 5, cream, wide: 0.24); m.box(s + V(0, 0, 1.12), V(0.54, 0.54, 0.05), Kit.gold, r: 0.03)
                for a: Float in [0, -90] { m.put(s, z: a) { window(m, V(0, 0.48, 0.68), 0.13, 0.34, frame: deep) } }
                roof(m, s + V(0, 0, 1.2), 0.68, 0.06, 0.8, rows: 4, blue, trim: deep, tip: Kit.gold); m.lathe(s + V(0, 0, 1.94), [SIMD2(0, 0), SIMD2(0.17, 0), SIMD2(0.03, 0.3), SIMD2(0, 0.3)], Kit.gold); m.ball(s + V(0, 0, 2.27), 0.07, Kit.gold)
                stack(m, V(2.72, 2.72, 0.03), (1, 1, 2), V(0.15, 0.15, 0.14), cream); stack(m, V(2.72, 2.36, 0.03), (1, 1, 1), V(0.14, 0.14, 0.14), cream)
            } else { stack(m, V(2.7, 2.66, 0.03), (1, 1, 1), V(0.15, 0.15, 0.14), Kit.stone); cut(m, V(2.32, 2.74, 0.03), V(0.14, 0.13, 0.13), Kit.stone, turn: 10) }
        }
        return m
    }

    // MARK: The honey cellar

    private static let syrup = Mat(color: rgb(0xFFAE1A), stuff: .gloss, shine: 1)
    /// A lying cask; its end looks to y.
    private static func cask(_ m: Model, _ p: V, _ r: Float, turn: Float, _ band: Mat, tap: Bool = true) {
        let l = r * 1.25
        m.put(p + V(0, 0, r + 0.07), z: turn) {
            for y in [-l * 0.55, l * 0.55] { m.box(V(0, y, -r * 0.86 - 0.02), V(r * 0.85, 0.05, 0.09), Kit.oak) }
            m.put(.zero, x: -90) {
                m.melt(0.006) { m.lathe(.zero, [SIMD2(0, -l), SIMD2(r * 0.8, -l), SIMD2(r * 0.95, -l * 0.5), SIMD2(r, 0), SIMD2(r * 0.95, l * 0.5), SIMD2(r * 0.8, l), SIMD2(0, l)], Kit.wood); for i in 0..<14 { let a = Float(i) * .pi / 7; m.put(.zero, z: a * 180 / .pi) { m.box(V(r, 0, 0), V(0.035, 0.006, l), Kit.oak, r: 0.003, cut: true) } } }
                for (z, q) in [(-0.9, 0.85), (-0.4, 0.99), (0.4, 0.99), (0.9, 0.85)] as [(Float, Float)] { m.ring(V(0, 0, z * l), q * r, 0.026, band) }
                m.lathe(V(0, 0, l - 0.01), [SIMD2(0, 0), SIMD2(r * 0.72, 0), SIMD2(r * 0.72, 0.02), SIMD2(0, 0.02)], Kit.pale, r: 0.01)
            }
            if tap { m.rod(V(0, l, -r * 0.35), V(0, l + 0.13, -r * 0.35), 0.035, nil, Kit.oak); m.rod(V(0, l + 0.1, -r * 0.35), V(0, l + 0.1, -r * 0.1), 0.02, nil, band); m.melt(0.03) { m.rod(V(0, l + 0.12, -r * 0.35), V(0, l + 0.13, -r - 0.04), 0.024, 0.02, syrup); m.ball(V(0.02, l + 0.15, -r - 0.05), V(0.14, 0.11, 0.03), syrup) } }
        }
    }
    /// Honey that runs over an edge along x.
    private static func drips(_ m: Model, _ p: V, _ w: Float, _ n: Int) {
        m.melt(0.05) { m.rod(p - V(w, 0, 0), p + V(w, 0, 0), 0.045, nil, syrup); for i in 0..<n { let x = -w + 2 * w * (Float(i) + 0.5) / Float(n), d = [0.1, 0.2, 0.07, 0.16, 0.09][i % 5] as Float; m.rod(p + V(x, 0.01, 0), p + V(x, 0.02, -d), 0.036, 0.022, syrup); m.ball(p + V(x, 0.02, -d), V(0.036, 0.036, 0.046), syrup) } }
    }
    /// Stones in rows round a tower.
    private static func drum(_ m: Model, _ c: V, _ r: Float, _ high: Float, rows: Int, _ stone: Mat) {
        let h = high / Float(rows), n = 11
        m.lathe(c, [SIMD2(0, 0), SIMD2(r * 0.98, 0), SIMD2(r * 0.98, high), SIMD2(0, high)], Kit.mortar)
        for i in 0..<rows { for k in 0..<n { m.put(c + V(0, 0, h * (Float(i) + 0.5)), z: (Float(k) + (i % 2 == 0 ? 0 : 0.5)) * 360 / Float(n)) { m.box(V(r - 0.02, 0, 0), V(0.05 + m.luck.any(0, 0.015), .pi * r / Float(n) - 0.006, h / 2 - 0.006), Kit.tone(stone, m.luck.any(0.86, 1.08)), r: 0.03, rough: 0.006) } } }
    }

    /// A mound of turf with a round door; its front, its porch and its tower grow finer.
    static func cellar(_ t: Int) -> Model {
        let m = Model(), k = kits[t], c = V(1.3, 1.3, 0), y: Float = 1.02, w: Float = 0.84, high: Float = [1.42, 1.46, 1.5, 1.54][t], r: Float = 0.5, mid: Float = 0.56, frame = [Kit.oak, Kit.pale, copper, Kit.gold][t]
        Kit.yard(m, 3, lawn)
        m.put(V(2.25, 2.25, 0.05), z: -45) { m.ball(.zero, V(0.62, 0.78, 0.035), Kit.earth, rough: 0.02) }
        let turf = Mat(color: [rgb(0x86B03E), rgb(0x7FB53C), rgb(0x78B542), rgb(0x6FB548)][t], stuff: .leaf, isGreen: true)
        m.melt(0.22, rough: 0.03) { m.ball(c, V(1.2, 1.2, 1.28), turf); m.ball(c + V(-0.45, 0.5, 0), V(0.72, 0.72, 0.85), turf); m.ball(c + V(0.5, -0.45, 0), V(0.72, 0.72, 0.9), turf); front(m, c) { m.ball(V(0, 0.4, 0), V(0.84, 0.36, 1.4), turf) } }
        // Grass and flowers on it
        for i in 0..<46 { let a = m.luck.any(0, 6.28), q = m.luck.any(0.1, 0.9), d = V(cos(a) * q, sin(a) * q, 0) * 1.2, z = 1.28 * (1 - q * q).squareRoot(), p = c + d + V(0, 0, z); if d.x + d.y > 0.4 { continue }; if i % 4 == 0 { bloom(m, p - V(0, 0, 0.02), petals[i / 4 % 4], 1.1) } else { Kit.tuft(m, p - V(0, 0, 0.03)) } }
        front(m, c) {
            // The front wall
            if t == 0 { for i in 0..<9 { let x = -w + 2 * w * (Float(i) + 0.5) / 9, h = 0.55 + (high - 0.55) * (1 - pow(x / w, 2)).squareRoot(); if abs(x) < 0.3 { m.rod(V(x, y - 0.06, 1.0), V(x, y - 0.06, h), 0.1, nil, Kit.wood) } else { m.rod(V(x, y - 0.06, 0), V(x, y - 0.06, h), 0.1, nil, Kit.tone(i % 2 == 0 ? Kit.wood : Kit.pale, 0.9)) }; m.ball(V(x, y - 0.06, h + 0.02), V(0.1, 0.1, 0.05), Kit.pale) } } else {
                m.slab(V(0, y - 0.1, 0), arch(w, high), 0.1, Kit.mortar)
                face(m, V(0, y, 0), w, high, rows: 6, k.stone, wide: 0.24) { z in
                    let o = z < high - w ? w : max(0, w * w - pow(z - high + w, 2)).squareRoot(), q = max(0, (r + 0.08) * (r + 0.08) - pow(z - mid, 2)).squareRoot()
                    return [(-w, -o), (-q, q), (o, w)] }
            }
            // Turf hangs over its edge
            for i in 0..<17 { let a = Float(i) / 16 * .pi, p = V(w * 1.03 * cos(a), y - 0.06, high - w + w * 1.05 * sin(a)); m.ball(p, V(0.11, 0.16, 0.1) * m.luck.any(0.85, 1.2), Kit.tone(turf, m.luck.any(0.9, 1.1)), rough: 0.03); if i % 2 == 0 { Kit.tuft(m, p + V(0, 0.02, 0.04)) } }
            // The round door in its ring
            m.put(V(0, y, mid), x: -90) {
                m.lathe(V(0, 0, -0.06), [SIMD2(0, 0), SIMD2(r + 0.05, 0), SIMD2(r + 0.05, 0.07), SIMD2(0, 0.07)], hole)
                m.melt(0.004) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, 0.07), SIMD2(0, 0.07)], Kit.tone(Kit.wood, 1.08), r: 0.03); for i in -2...2 { m.box(V(Float(i) * 0.18 + 0.09, 0, 0.08), V(0.009, r, 0.025), Kit.oak, r: 0.004, cut: true) } }
                m.ring(V(0, 0, 0.05), r + 0.05, t == 0 ? 0.075 : 0.06, frame); if t > 1 { m.ring(V(0, 0, 0.07), r * 0.62, 0.022, k.band) }
                if t == 0 { for i in 0..<8 { let a = Float(i) * .pi / 4 + 0.39; m.put(V(cos(a), sin(a), 0) * (r + 0.05) + V(0, 0, 0.05), z: a * 180 / .pi, x: 90) { m.ring(.zero, 0.08, 0.02, Kit.rope) } } }
                else { let n = 15; for i in 0..<n { m.put(.zero, z: Float(i) * 360 / Float(n)) { m.box(V(r + 0.17, 0, 0), V(0.075, .pi * (r + 0.17) / Float(n) - 0.005, 0.09), Kit.tone(k.stone, m.luck.any(1, 1.14)), r: 0.03, rough: 0.005) } } }
            }
            for z: Float in [0.28, 0.74] { m.box(V(-0.07, y + 0.085, z), V(r * 0.78, 0.02, 0.04), t == 0 ? Kit.iron : k.band, r: 0.015); for i in 0..<4 { m.ball(V(-0.36 + Float(i) * 0.18, y + 0.11, z), 0.022, t == 0 ? Kit.iron : k.tip) } }
            m.ball(V(0.24, y + 0.12, mid), 0.055, t == 0 ? Kit.rope : Kit.gold)
            m.box(V(0, y + 0.22, 0.05), V(0.42, 0.16, 0.05), t == 0 ? Kit.pale : k.stone, r: 0.03, rough: 0.008)
            // The porch, with honey running from its beam
            let e: Float = 1.34, out = y + 0.24
            for x: Float in [-1, 1] { m.rod(V(x * 0.72, out, 0), V(x * 0.72, out, e), 0.06, nil, k.post); m.box(V(x * 0.72, out, 0.05), V(0.1, 0.1, 0.08), t == 0 ? Kit.dark : k.stone, rough: 0.008); m.ring(V(x * 0.72, out, e - 0.14), 0.066, 0.026, k.band) }
            m.box(V(0, out, e), V(0.78, 0.065, 0.06), k.post); m.slab(V(0, out - 0.02, e + 0.05), [SIMD2(-0.66, 0), SIMD2(0.66, 0), SIMD2(0, 0.38)], 0.04, t < 2 ? Kit.pale : plaster)
            gable(m, V(0, y + 0.06, e + 0.5), 0.86, 0.46, 0.3, rows: 3, k.roof, trim: k.trim, thick: t == 0 ? 0.05 : 0.03, edge: 0.065)
            m.put(V(0, out + 0.04, e + 0.17), x: -90) { for i in 0..<3 { m.lathe(V(Float(i - 1) * 0.14, i == 1 ? -0.1 : 0, 0), [SIMD2(0, 0), SIMD2(0.075, 0), SIMD2(0.075, 0.03), SIMD2(0, 0.03)], syrup, r: 0.02) } }
            drips(m, V(0, out + 0.05, e + 0.02), 0.44, 5)
            lantern(m, V(-0.72, out + 0.13, 0.86)); if t > 1 { lantern(m, V(0.72, out + 0.13, 0.86)) }
        }
        // Casks and jars
        cask(m, V(2.55, 1.22, 0), 0.24, turn: -30, k.band); if t > 0 { cask(m, V(1.25, 2.55, 0), 0.24, turn: -60, k.band) }
        if t > 1 { cask(m, V(2.45, 0.66, 0), 0.22, turn: -30, k.band, tap: false); cask(m, V(2.5, 0.94, 0.42), 0.2, turn: -30, k.band, tap: false) }
        if t > 2 { cask(m, V(0.66, 2.45, 0), 0.22, turn: -60, k.band, tap: false); cask(m, V(0.94, 2.5, 0.42), 0.2, turn: -60, k.band, tap: false) }
        jar(m, V(1.62, 2.76, 0.04), 1); jar(m, V(2.78, 1.66, 0.04), 1); if t > 0 { jar(m, V(1.86, 2.8, 0.04), 0.75) }
        // What stands on top: a straw hat on a vent, a shingled one, a small tower
        switch t {
        case 0: let p = V(0.95, 0.95, 1.05); for a in 0..<4 { m.rod(p + V(a < 2 ? 0.1 : -0.1, a % 2 == 0 ? 0.1 : -0.1, 0), p + V(a < 2 ? 0.1 : -0.1, a % 2 == 0 ? 0.1 : -0.1, 0.42), 0.035, nil, Kit.wood) }; hat(m, p + V(0, 0, 0.36), 0.32, 0.32, rows: 3)
        case 1: let p = V(0.95, 0.95, 1.0); m.box(p + V(0, 0, 0.25), V(0.18, 0.18, 0.3), Kit.pale); for z: Float in [0.28, 0.42] { m.box(p + V(0, 0, z), V(0.19, 0.19, 0.03), Kit.oak) }; Kit.spire(m, p + V(0, 0, 0.52), 0.36, 0.42, rows: 3, shingle)
        default:
            let p = V(1.0, 0.86, 0.85), q: Float = t == 2 ? 0.34 : 0.4, h: Float = t == 2 ? 0.95 : 1.3, s: Float = t == 2 ? 0.66 : 0.9
            drum(m, p, q, h, rows: t == 2 ? 4 : 6, k.stone); for z in t == 2 ? [h] : [h * 0.5, h] { m.ring(p + V(0, 0, z), q + 0.03, 0.045, k.band) }
            for a: Float in [0, -45, -90] { m.put(p, z: a) { window(m, V(0, q * 0.97, h - 0.42), 0.085, 0.28, frame: t == 2 ? Kit.oak : deep) } }
            Kit.spire(m, p + V(0, 0, h + 0.03), q * 1.45, s, rows: 5, k.roof)
            if t == 3 { m.lathe(p + V(0, 0, h + 0.03 + s * 0.68), [SIMD2(0, 0), SIMD2(q * 0.56, 0), SIMD2(q * 0.5, 0.05), SIMD2(0.03, s * 0.42), SIMD2(0, s * 0.42)], Kit.gold, r: 0.03) }
        }
        return m
    }

    // MARK: The camp

    private static let linen = Mat(color: rgb(0xF4E6C4), stuff: .cloth, shine: 0.08)
    /// Cloth over a ridge that runs along y, open to y; it sinks between its poles and lies in folds.
    private static func tent(_ m: Model, _ p: V, turn: Float, _ w: Float, _ h: Float, _ long: Float, _ cloth: Mat, _ trim: Mat, _ t: Int) {
        let k = kits[t]
        func x(_ f: Float) -> Float { w * pow(1 - f, 1.3) + 0.02 }
        m.put(p, z: turn) {
            let n = 7, parts = 5
            m.melt(0.035, rough: 0.004) {
                m.slab(.zero, [SIMD2(-w * 0.94, 0), SIMD2(w * 0.94, 0)] + (1...5).map { SIMD2(x(Float($0) / 5) * 0.94, h * 0.97 * Float($0) / 5) } + (1..<5).reversed().map { SIMD2(-x(Float($0) / 5) * 0.94, h * 0.97 * Float($0) / 5) }, long * 0.96, cloth)
                for e: Float in [-1, 1] { for i in 0..<n { let u = -1 + 2 * Float(i) / Float(n - 1), sag = (1 - u * u) * 0.07; for j in 0..<parts { let a = Float(j) / Float(parts), b = Float(j + 1) / Float(parts); m.rod(V(e * x(a) * (1 + 0.05 * (1 - a)), u * long * (1 + 0.06 * (1 - a)), h * a - sag * a), V(e * x(b), u * long * (1 + 0.06 * (1 - b)), h * b - sag * b), 0.052 - 0.014 * a, 0.052 - 0.014 * b, i == 0 || i == n - 1 ? trim : cloth) } } }
            }
            for e: Float in [-1, 1] { for i in 0..<(n - 1) { let u = (-1 + 2 * (Float(i) + 0.5) / Float(n - 1)) * long * 1.05; m.ball(V(e * (w + 0.05), u, 0.05), V(0.05, long / Float(n - 1) * 1.05, 0.055), trim) } }
            // The way in, its cloth tied back
            m.slab(V(0, long * 0.97, 0.02), [SIMD2(-w * 0.62, 0), SIMD2(w * 0.62, 0), SIMD2(w * 0.2, h * 0.52), SIMD2(0, h * 0.84), SIMD2(-w * 0.2, h * 0.52)], 0.05, hole)
            for e: Float in [-1, 1] { m.melt(0.03) { for i in 0..<3 { let q = Float(i) * 0.1; m.rod(V(e * 0.03, long + 0.05, h * 0.86), V(e * (w * 0.42 + q), long + 0.07, h * 0.3), 0.025, 0.05, cloth); m.rod(V(e * (w * 0.42 + q), long + 0.07, h * 0.3), V(e * (w * 0.5 + q * 1.3), long + 0.08, 0.05), 0.045, 0.06, cloth) } }; m.ball(V(e * (w * 0.42 + 0.1), long + 0.1, h * 0.3), V(0.16, 0.05, 0.03), k.band) }
            // Poles and ropes
            for s: Float in [-1, 1] { let y = s * (long + 0.07); for e: Float in [-1, 1] { m.rod(V(e * w * 1.02, y, 0), V(-e * 0.09, y, h + 0.2), 0.04, 0.034, k.post); m.ball(V(-e * 0.09, y, h + 0.22), t == 0 ? 0.04 : 0.055, k.tip) }; m.put(V(0, y, h + 0.02), x: 90) { m.ring(.zero, 0.06, 0.03, k.band) } }
            m.rod(V(0, -long - 0.2, h + 0.02), V(0, long + 0.2, h + 0.02), 0.032, nil, k.post)
            for e: Float in [-1, 1] { for u: Float in [-0.66, 0, 0.66] { let q = V(e * (w + 0.26), u * long * 1.1, 0.03); m.rod(V(e * x(0.42), u * long, h * 0.42), q, 0.013, nil, Kit.rope); m.rod(q - V(0, 0, 0.04), q + V(e * 0.03, 0, 0.1), 0.022, nil, Kit.oak) } }
        }
    }
    /// A round tent of gores, its way in to who looks at it.
    private static func bell(_ m: Model, _ p: V, _ r: Float, _ wall: Float, _ h: Float, n: Int, _ a: Mat, _ b: Mat, _ t: Int, turn: Float = -45) {
        let k = kits[t], far = min(0.28, r * 0.5), up = h - wall, line: [SIMD2<Float>] = [SIMD2(1.06, 0), SIMD2(0.62, 0.27), SIMD2(0.3, 0.6), SIMD2(0.05, 1)]
        m.put(p, z: turn) {
            m.lathe(.zero, [SIMD2(0, 0), SIMD2(r * 0.95, 0), SIMD2(r * 0.95, wall)] + line.map { SIMD2($0.x * r * 0.94, wall + $0.y * up * 0.98) } + [SIMD2(0, h * 0.98)], Kit.tone(a, 0.8))
            m.melt(0.02) { for i in 0..<n { let g = (Float(i) + 0.5) * 2 * .pi / Float(n), d = V(cos(g), sin(g), 0), mat = i % 2 == 0 ? a : b, q = Float.pi / Float(n) * 1.08
                m.rod(d * r * 0.93, d * r * 0.91 + V(0, 0, wall), q * r, nil, mat)
                for j in 0..<3 { let c = line[j], e = line[j + 1]; m.rod(d * c.x * r * 0.93 + V(0, 0, wall + c.y * up), d * e.x * r * 0.93 + V(0, 0, wall + e.y * up), c.x * r * q * 0.96, max(0.02, e.x * r * q * 0.96), mat) }
            } }
            // A hem of flaps under the roof
            for i in 0..<(2 * n) { let g = Float(i) * 180 / Float(n); m.put(V(0, 0, wall), z: g) { m.ball(V(r * 1.1, 0, -0.03), V(0.035, .pi * r * 1.08 / Float(2 * n), 0.1), i % 2 == 0 ? a : b) } }
            m.ring(V(0, 0, wall + 0.05), r * 1.1, 0.03, k.band)
            m.slab(V(0, r * 1.0, 0.02), [SIMD2(-r * 0.3, 0), SIMD2(r * 0.3, 0), SIMD2(r * 0.16, wall * 0.7), SIMD2(0, wall * 0.98), SIMD2(-r * 0.16, wall * 0.7)], 0.07, hole)
            for e: Float in [-1, 1] { m.melt(0.03) { for i in 0..<3 { let q = Float(i) * r * 0.07; m.rod(V(e * 0.03, r * 1.06, wall * 0.97), V(e * (r * 0.24 + q), r * 1.06, wall * 0.42), 0.025, 0.045, b); m.rod(V(e * (r * 0.24 + q), r * 1.06, wall * 0.42), V(e * (r * 0.28 + q), r * 1.07, 0.04), 0.04, 0.055, b) } }; m.ball(V(e * (r * 0.3), r * 1.1, wall * 0.42), V(r * 0.15, 0.05, 0.03), k.band) }
            m.rod(V(0, 0, h - 0.05), V(0, 0, h + 0.2), 0.035, nil, k.post); m.ball(V(0, 0, h + 0.22), t == 3 ? 0.085 : 0.06, k.tip); m.ring(V(0, 0, h), 0.06, 0.032, k.band)
            for i in 0..<6 { let g = Float(i) * 60 + 30, q = g * .pi / 180, d = V(cos(q), sin(q), 0); if i == 1 { continue }; m.rod(d * r * 1.06 + V(0, 0, wall), d * (r * 1.1 + far) + V(0, 0, 0.03), 0.013, nil, Kit.rope); m.rod(d * (r * 1.1 + far), d * (r * 1.1 + far + 0.02) + V(0, 0, 0.12), 0.022, nil, Kit.oak) }
        }
    }
    private static func campfire(_ m: Model, _ p: V, _ s: Float) {
        m.put(p, scale: s) {
            m.ball(V(0, 0, 0.01), V(0.3, 0.3, 0.03), Kit.tone(Kit.dark, 0.35)); for i in 0..<9 { let a = Float(i) * 0.698; m.ball(V(cos(a) * 0.33, sin(a) * 0.33, 0.05), V(0.1, 0.09, 0.085) * m.luck.any(0.85, 1.15), Kit.tone(Kit.stone, m.luck.any(0.75, 1)), rough: 0.012) }
            for i in 0..<5 { let a = Float(i) * 1.2566 + 0.3, d = V(cos(a), sin(a), 0); m.rod(d * 0.26 + V(0, 0, 0.05), V(0, 0, 0.32) - d * 0.05, 0.05, 0.04, Kit.oak) }
            m.melt(0.07) { m.ball(V(0, 0, 0.17), V(0.18, 0.18, 0.13), flame); m.rod(V(0, 0, 0.2), V(0.02, -0.03, 0.82), 0.15, 0.015, fire); m.rod(V(0.08, 0.08, 0.16), V(0.08, 0.08, 0.5), 0.11, 0.02, Kit.lamp); for k in 0..<5 { let a = Float(k) * 1.2566, d = V(cos(a), sin(a), 0); m.rod(d * 0.12 + V(0, 0, 0.18), d * 0.19 + V(0, 0, 0.44 + Float(k % 2) * 0.12), 0.075, 0.012, k % 2 == 0 ? flame : fire) } }
            m.lamps.append(Lamp(at: m.place(V(0, 0, 0.5)), color: V(5, 2.5, 0.75), reach: 2.2 * s))
        }
    }
    /// The clan's flag in the wind.
    private static func flag(_ m: Model, _ p: V, _ high: Float, _ t: Int, _ foe: Bool) {
        let k = kits[t]
        m.ball(p + V(0, 0, 0.04), V(0.14, 0.14, 0.09), Kit.stone, rough: 0.015); m.rod(p, p + V(0, 0, high), 0.045, 0.035, k.post); m.ball(p + V(0, 0, high + 0.04), 0.075, k.tip); m.ring(p + V(0, 0, high - 0.06), 0.045, 0.025, k.band)
        front(m, p + V(0, 0, high - 0.36)) {
            func y(_ x: Float) -> Float { sin(x * 10) * 0.09 * x }
            m.melt(0.05) { for i in 0..<8 { let u = (Float(i) - 3.5) / 3.5, long: Float = 0.58 + 0.2 * abs(u); for j in 0..<8 { let a = long * Float(j) / 8, b = long * Float(j + 1) / 8; m.rod(V(a, y(a), u * 0.23), V(b, y(b), u * 0.23), 0.04, nil, Kit.cloth(foe)) } } }
            bee(m, V(0.32, 0.07, -0.02), 0.27)
        }
    }
    private static func shield(_ m: Model, _ p: V, turn: Float, _ r: Float, _ foe: Bool, _ rim: Mat) {
        m.put(p + V(0, 0, r), z: turn) { m.put(.zero, x: -74) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, 0.03), SIMD2(0, 0.07)], Kit.cloth(foe)); m.ring(V(0, 0, 0.03), r, 0.028, rim); m.ball(V(0, 0, 0.07), V(0.07, 0.07, 0.05), rim) } }
    }

    /// Tents round a fire: one, two, three, and a great pavilion.
    static func green(_ t: Int, _ foe: Bool) -> Model {
        let m = Model(), clan = Kit.cloth(foe)
        Kit.yard(m, 3, lawn)
        let at = [V(1.95, 2.1, 0.05), V(1.9, 2.05, 0.05), V(1.95, 1.95, 0.05), V(2.3, 2.3, 0.05)][t]
        m.melt(0.1, rough: 0.02) { m.ball(at, V(1, 1, 0) * min(0.78, 2.84 - at.x) + V(0, 0, 0.04), Kit.earth); m.ball(V(1.5, 1.5, 0.05), V(0.95, 0.95, 0.035), Kit.earth) }
        switch t {
        case 0:
            tent(m, V(1.15, 1.1, 0.04), turn: -12, 0.78, 1.3, 0.72, clan, linen, 0)
            log(m, V(2.62, 1.5, 0.15), V(2.55, 2.1, 0.15), 0.12); log(m, V(1.2, 2.66, 0.15), V(1.85, 2.72, 0.15), 0.12)
            flag(m, V(2.35, 0.5, 0), 1.75, 0, foe)
            for i in 0..<4 { log(m, V(0.3, 2.1 + Float(i % 3) * 0.19, i == 3 ? 0.24 : 0.09), V(0.75, 2.14 + Float(i % 3) * 0.19, i == 3 ? 0.24 : 0.09), 0.08) }
        case 1:
            tent(m, V(0.86, 1.25, 0.04), turn: -14, 0.6, 1.15, 0.66, clan, linen, 1); bell(m, V(2.0, 0.78, 0.04), 0.5, 0.5, 1.4, n: 10, linen, clan, 1, turn: -40)
            log(m, V(2.68, 1.55, 0.14), V(2.62, 2.15, 0.14), 0.11); log(m, V(1.3, 2.66, 0.14), V(1.9, 2.74, 0.14), 0.11); flag(m, V(2.72, 0.4, 0), 1.9, 1, foe)
            shield(m, V(0.5, 2.3, 0.04), turn: -40, 0.2, foe, Kit.iron)
        case 2:
            bell(m, V(0.98, 0.98, 0.04), 0.64, 0.62, 1.75, n: 12, clan, linen, 2); tent(m, V(2.3, 0.72, 0.04), turn: 0, 0.44, 0.95, 0.46, linen, clan, 2); tent(m, V(0.72, 2.3, 0.04), turn: -90, 0.44, 0.95, 0.46, linen, clan, 2)
            log(m, V(2.72, 1.6, 0.14), V(2.68, 2.2, 0.14), 0.11); log(m, V(1.55, 2.72, 0.14), V(2.15, 2.74, 0.14), 0.11); flag(m, V(1.62, 0.35, 0), 2.3, 2, foe)
            shield(m, V(1.5, 1.35, 0.04), turn: -45, 0.2, foe, copper)
        default:
            bell(m, V(1.2, 1.2, 0.04), 0.92, 0.82, 2.35, n: 16, clan, linen, 3); bell(m, V(2.42, 0.58, 0.04), 0.33, 0.42, 1.15, n: 8, linen, clan, 3, turn: -20); bell(m, V(0.58, 2.42, 0.04), 0.33, 0.42, 1.15, n: 8, linen, clan, 3, turn: -70)
            log(m, V(2.8, 1.5, 0.14), V(2.78, 1.95, 0.14), 0.1); log(m, V(1.5, 2.8, 0.14), V(1.95, 2.78, 0.14), 0.1); flag(m, V(1.2, 1.2, 2.3), 0.85, 3, foe)
            for (x, y, a) in [(2.1, 1.35, -50), (1.35, 2.1, -40)] as [(Float, Float, Float)] { shield(m, V(x, y, 0.04), turn: a, 0.2, foe, Kit.gold) }
        }
        campfire(m, at, t == 3 ? 0.85 : 1)
        if t == 1 || t == 2 {
            // A pot over the fire
            for i in 0..<3 { let a = Float(i) * 2.094 + 0.5, d = V(cos(a), sin(a), 0); m.rod(at + d * 0.42, at + V(0, 0, 1.0) - d * 0.05, 0.026, nil, Kit.oak) }
            m.rod(at + V(0, 0, 0.95), at + V(0, 0, 0.76), 0.012, nil, Kit.iron); m.lathe(at + V(0, 0, 0.5), [SIMD2(0, 0), SIMD2(0.12, 0), SIMD2(0.19, 0.1), SIMD2(0.16, 0.24), SIMD2(0, 0.24)], t == 2 ? copper : Kit.iron, r: 0.03)
        }
        return m
    }

    // MARK: The drill yard

    private static let sand = Mat(color: rgb(0xEBCB8C), stuff: .earth, shine: 0)
    /// A long house, its door in the wall that looks to y; p: the middle of its foot.
    private static func hall(_ m: Model, _ p: V, _ hx: Float, _ hy: Float, _ high: Float, _ rise: Float, _ t: Int, door: Float, windows: [Float]) {
        let k = kits[t]
        m.put(p) {
            switch t {
            case 0:
                m.box(V(0, 0, high / 2), V(hx * 0.95, hy * 0.95, high / 2), Kit.tone(Kit.oak, 0.6))
                let n = Int(hx / 0.085), q = Int(hy / 0.085)
                for i in 0..<n { let x = -hx + 2 * hx * (Float(i) + 0.5) / Float(n); m.rod(V(x, hy, 0), V(x, hy, high), 0.088, nil, Kit.tone(Kit.wood, m.luck.any(0.85, 1.15))) }
                for i in 0..<q { let y = -hy + 2 * hy * (Float(i) + 0.5) / Float(q); m.rod(V(hx, y, 0), V(hx, y, high), 0.088, nil, Kit.tone(Kit.wood, m.luck.any(0.85, 1.15))) }
                for z in [high * 0.3, high * 0.84] { m.rod(V(-hx, hy + 0.08, z), V(hx + 0.08, hy + 0.08, z), 0.03, nil, Kit.rope); m.rod(V(hx + 0.08, hy + 0.08, z), V(hx + 0.08, -hy, z), 0.03, nil, Kit.rope) }
            case 1:
                masonry(m, .zero, hx, hy, high * 0.52, rows: 2, k.stone); m.box(V(0, 0, high * 0.75), V(hx * 0.97, hy * 0.97, high * 0.27), plaster)
                for x in [-hx, -hx / 3, hx / 3, hx] { m.box(V(x, hy, high * 0.75), V(0.05, 0.05, high * 0.25), k.post) }; m.box(V(hx, 0, high * 0.75), V(0.05, 0.05, high * 0.25), k.post)
                for z in [high * 0.53, high - 0.02] { m.box(V(0, hy, z), V(hx + 0.04, 0.06, 0.05), k.post); m.box(V(hx, 0, z), V(0.06, hy + 0.04, 0.05), k.post) }
            default:
                masonry(m, .zero, hx + 0.05, hy + 0.05, 0.16, rows: 1, t == 3 ? Kit.stone : Kit.dark); masonry(m, V(0, 0, 0.14), hx, hy, high - 0.14, rows: 4, k.stone); m.box(V(0, 0, high), V(hx + 0.05, hy + 0.05, 0.04), t == 3 ? Kit.gold : k.trim)
            }
            m.put(V(hx, 0, high), z: -90) { m.slab(V(0, -0.05, -0.02), [SIMD2(-hy, 0), SIMD2(hy, 0), SIMD2(0, rise)], 0.05, t == 0 ? Kit.pale : plaster); if t > 0 { window(m, V(0, 0, 0.08), 0.08, 0.2, frame: k.post) } else { m.box(V(0, 0.02, rise * 0.45), V(0.04, 0.04, rise * 0.45), Kit.oak) } }
            m.put(V(0, 0, high + rise + 0.05), z: 90) { gable(m, .zero, hy + 0.1, rise * (hy + 0.1) / hy, hx + 0.1, rows: 4, k.roof, trim: k.trim, thick: t == 0 ? 0.05 : 0.032, edge: 0.07) }
            for e: Float in [-1, 1] { m.ball(V(e * (hx + 0.12), 0, high + rise + 0.15), t == 0 ? 0.07 : 0.09, k.tip) }
            if t == 0 { m.put(V(door, hy + 0.08, 0)) { m.slab(.zero, [SIMD2(-0.24, 0), SIMD2(0.24, 0), SIMD2(0.24, 0.62), SIMD2(-0.24, 0.62)], 0.04, hole); for e: Float in [-1, 1] { m.rod(V(e * 0.27, 0.02, 0), V(e * 0.27, 0.02, 0.68), 0.05, nil, Kit.pale) }; m.rod(V(-0.35, 0.02, 0.68), V(0.35, 0.02, 0.68), 0.055, nil, Kit.pale); for i in 0..<3 { m.box(V(-0.15 + Float(i) * 0.11, 0.06, 0.3), V(0.053, 0.025, 0.29), Kit.tone(Kit.pale, m.luck.any(0.8, 1))) }; m.box(V(-0.04, 0.09, 0.42), V(0.17, 0.02, 0.035), Kit.oak) } }
            else { gate(m, V(door, hy, 0), 0.22, 0.6, k.stone) }
            for x in windows { window(m, V(x, hy + 0.02, high * 0.46), 0.1, 0.27, frame: k.post) }
        }
    }
    /// A man of straw on a post, with a pot for a helmet.
    private static func dummy(_ m: Model, _ p: V, turn: Float, _ s: Float, _ t: Int, _ foe: Bool) {
        let k = kits[t], sack = Mat(color: rgb(0xF0D9A4), stuff: .cloth)
        m.put(p, z: turn, scale: s) {
            m.ball(V(0, 0, 0.02), V(0.2, 0.2, 0.06), Kit.tone(sand, 0.85)); m.rod(.zero, V(0, 0, 0.5), 0.055, nil, Kit.oak); m.rod(V(-0.5, 0, 0.78), V(0.5, 0, 0.78), 0.045, nil, Kit.oak)
            m.melt(0.05) { m.ball(V(0, 0, 0.62), V(0.23, 0.19, 0.27), Kit.straw); m.ball(V(0, 0, 0.42), V(0.2, 0.17, 0.1), Kit.straw); m.rod(V(-0.4, 0, 0.78), V(0.4, 0, 0.78), 0.1, nil, Kit.straw) }
            for i in 0..<14 { let a = Float(i) * 0.449, d = V(cos(a) * 0.2, sin(a) * 0.17, 0); m.rod(d * 0.9 + V(0, 0, 0.44), d * 1.35 + V(0, 0, 0.24 + m.luck.any(-0.03, 0.03)), 0.035, 0.015, Kit.tone(Kit.straw, m.luck.any(0.85, 1.15))) }
            for e: Float in [-1, 1] { for i in 0..<6 { let a = Float(i) * 1.047; m.rod(V(e * 0.38, cos(a) * 0.05, 0.78 + sin(a) * 0.05), V(e * 0.57, cos(a) * 0.12, 0.78 + sin(a) * 0.12), 0.035, 0.014, Kit.tone(Kit.straw, m.luck.any(0.85, 1.15))) }; m.put(V(e * 0.37, 0, 0.78), y: 90) { m.ring(.zero, 0.1, 0.028, Kit.rope) } }
            m.put(V(0, 0, 0.47)) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.235, 0), SIMD2(0.24, 0.1), SIMD2(0, 0.1)], Kit.cloth(foe), r: 0.03) }
            m.put(V(0, 0.2, 0.68), x: -84) { for (r, mat) in [(0.13, bone), (0.085, Kit.cloth(foe)), (0.04, Kit.gold)] as [(Float, Mat)] { m.lathe(V(0, 0, 0.03 - r * 0.25), [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, 0.03), SIMD2(0, 0.03)], mat, r: 0.01) } }
            m.ball(V(0, 0, 1.06), V(0.18, 0.17, 0.19), sack); for e: Float in [-1, 1] { m.ball(V(e * 0.065, 0.165, 1.06), V(0.026, 0.02, 0.036), hole) }; m.rod(V(-0.05, 0.17, 0.97), V(0.05, 0.17, 0.97), 0.012, nil, hole); m.ring(V(0, 0, 0.9), 0.1, 0.035, Kit.rope)
            let pot = t == 0 ? Kit.pale : t == 1 ? Kit.iron : k.band
            m.lathe(V(0, 0, 1.12), [SIMD2(0, 0), SIMD2(0.21, 0), SIMD2(0.19, 0.12), SIMD2(0.09, 0.22), SIMD2(0, 0.24)], pot, r: 0.02); m.ring(V(0, 0, 1.13), 0.205, 0.028, t == 0 ? Kit.rope : k.tip); if t > 0 { m.ball(V(0, 0, 1.38), 0.05, k.tip) }
        }
    }
    /// A round target of straw on three legs, with arrows in it.
    private static func target(_ m: Model, _ p: V, turn: Float, _ r: Float, _ t: Int, _ foe: Bool) {
        let k = kits[t], up = r + 0.3
        m.put(p, z: turn) {
            for e: Float in [-1, 1] { m.rod(V(e * r * 0.8, 0.12, 0), V(e * 0.05, -0.1, up + r + 0.12), 0.045, nil, k.post) }; m.rod(V(0, -0.55, 0), V(0, -0.1, up + r), 0.045, nil, k.post)
            m.put(V(0, 0.08, up), x: -80) {
                m.lathe(V(0, 0, -0.06), [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, 0.1), SIMD2(0, 0.1)], Kit.straw, r: 0.03); m.ring(V(0, 0, 0), r, 0.06, t == 0 ? Kit.rope : t == 1 ? Kit.pale : k.band)
                for (i, f) in ([0.86, 0.66, 0.45, 0.22] as [Float]).enumerated() { m.lathe(V(0, 0, 0.045 + Float(i) * 0.014), [SIMD2(0, 0), SIMD2(r * f, 0), SIMD2(r * f, 0.02), SIMD2(0, 0.02)], [bone, Kit.cloth(foe), bone, Kit.gold][i], r: 0.008) }
                for (x, y) in [(0.05, 0.04), (-0.13, -0.09), (0.16, -0.14)] as [(Float, Float)] { let a = V(x, y, 0.05), b = a + V(-0.05, 0.07, 0.34); m.rod(a, b, 0.018, nil, Kit.oak); for g: Float in [0, 120, 240] { m.put(b, z: g) { m.box(V(0.035, 0, -0.03), V(0.035, 0.008, 0.06), bone, r: 0.006) } } }
            }
        }
    }
    /// Spears and swords on a stand.
    private static func rack(_ m: Model, _ p: V, turn: Float, _ t: Int, _ foe: Bool) {
        let k = kits[t], steel = Mat(color: rgb(0xB9C6D2), stuff: .metal, shine: 0.5)
        m.put(p, z: turn) {
            for e: Float in [-1, 1] { m.rod(V(e * 0.5, 0, 0), V(e * 0.5, 0, 0.72), 0.055, nil, k.post); m.ball(V(e * 0.5, 0, 0.76), 0.07, k.tip); m.box(V(e * 0.5, 0.04, 0.04), V(0.07, 0.22, 0.045), k.post) }
            for z: Float in [0.28, 0.6] { m.box(V(0, 0, z), V(0.5, 0.04, 0.045), Kit.pale) }
            for (i, x) in ([-0.34, -0.12, 0.34] as [Float]).enumerated() { let a = V(x, 0.2, 0.03), b = V(x + 0.02, 0.0, 1.0 + Float(i % 2) * 0.1), d = simd_normalize(b - a); m.rod(a, b, 0.028, nil, Kit.pale); m.rod(b, b + d * 0.24, 0.07, 0.008, t == 0 ? Kit.tone(Kit.stone, 0.9) : steel); m.ring(b, 0.035, 0.022, t == 0 ? Kit.rope : k.band) }
            m.put(V(0.12, 0.1, 0.12), x: 8) { m.box(V(0, 0, 0.28), V(0.05, 0.018, 0.28), t == 0 ? Kit.tone(Kit.pale, 1.1) : steel, r: 0.014); m.box(V(0, 0, 0.58), V(0.13, 0.035, 0.03), k.tip); m.rod(V(0, 0, 0.58), V(0, 0, 0.72), 0.028, nil, Kit.oak); m.ball(V(0, 0, 0.75), 0.045, k.tip) }
        }
        m.put(p, z: turn) { shield(m, V(-0.3, 0.3, 0.03), turn: 0, 0.2, foe, t == 0 ? Kit.rope : k.band) }
    }

    /// A yard of sand for practice before a house that grows from a log cabin to a guardhouse with a tower.
    static func drill(_ t: Int, _ foe: Bool) -> Model {
        let m = Model(), k = kits[t]
        Kit.yard(m, 3, lawn)
        m.melt(0.1, rough: 0.015) { m.box(V(1.55, 1.95, 0.05), V(1.15, 0.78, 0.035), sand); m.ball(V(1.5, 1.5, 0.05), V(1.15, 1.0, 0.035), sand) }
        for _ in 0..<16 { let p = V(m.luck.any(0.6, 2.5), m.luck.any(1.5, 2.6), 0.085); m.ball(p, V(0.05, 0.03, 0.008), Kit.tone(sand, 0.8)) }
        switch t {
        case 0: hall(m, V(1.45, 0.8, 0.02), 0.78, 0.42, 0.84, 0.46, 0, door: -0.18, windows: []); flag(m, V(0.4, 0.7, 0), 1.75, 0, foe)
        case 1: hall(m, V(1.45, 0.78, 0.02), 0.95, 0.44, 0.94, 0.5, 1, door: -0.2, windows: [-0.68, 0.5]); flag(m, V(0.28, 1.1, 0), 1.95, 1, foe)
        default:
            let c = V(0.76, 0.74, 0.02), h: Float = t == 2 ? 1.5 : 1.95, a: Float = t == 2 ? 0.42 : 0.46
            hall(m, V(1.72, 0.76, 0.02), 0.95, 0.43, 0.95, 0.52, t, door: -0.2, windows: [0.5])
            masonry(m, c, a + 0.05, a + 0.05, 0.16, rows: 1, t == 3 ? Kit.stone : Kit.dark); masonry(m, c, a, a, h, rows: t == 2 ? 7 : 9, k.stone, wide: 0.27)
            for z in t == 2 ? [h] : [h * 0.62, h] { m.box(c + V(0, 0, z), V(a + 0.06, a + 0.06, 0.045), t == 2 ? k.trim : Kit.gold) }
            m.put(c) { window(m, V(0, a + 0.02, h - 0.42), 0.1, 0.27, frame: k.post); m.put(.zero, z: -90) { window(m, V(0, a + 0.02, h - 0.42), 0.1, 0.27, frame: k.post) }; banner(m, V(0, a + 0.05, h - 0.62), 0.2, 0.62, foe) }
            roof(m, c + V(0, 0, h + 0.08), a + 0.17, 0.06, t == 2 ? 0.62 : 0.85, rows: 4, k.roof, trim: k.trim, tip: k.tip); m.ball(c + V(0, 0, h + (t == 2 ? 0.76 : 0.99)), 0.09, Kit.gold)
            if t == 3 { flag(m, c + V(0, 0, h + 0.9), 0.85, 3, foe) }
        }
        // A low fence round the sand, open at the front corner
        for s in 0..<2 {
            let q: [V] = (0..<3).map { let u = 1.5 + Float($0) * 0.45; return s == 0 ? V(2.82, u, 0) : V(u - 0.95, 2.82, 0) }
            for p in q { if t < 2 { m.rod(p, p + V(0, 0, 0.34), 0.05, nil, k.post); m.ball(p + V(0, 0, 0.35), V(0.055, 0.055, 0.03), Kit.pale) } else { cut(m, p, V(0.09, 0.09, 0.17), k.stone); m.ball(p + V(0, 0, 0.4), 0.075, k.tip) } }
            for i in 0..<2 { let a = q[i] + V(0, 0, 0.26), b = q[i + 1] + V(0, 0, 0.26), c = (a + b) / 2 - V(0, 0, 0.08), mat = t == 1 ? Kit.pale : Kit.rope; if t == 1 { m.rod(a, b, 0.035, nil, mat) } else { m.melt(0.02) { m.rod(a, c, 0.026, nil, mat); m.rod(c, b, 0.026, nil, mat) } } }
        }
        target(m, V(0.55, 2.1, 0.06), turn: -38, 0.4, t, foe); rack(m, V(2.42, 1.42, 0.06), turn: -8, t, foe)
        dummy(m, V(1.38, 2.2, 0.06), turn: -40, 0.9, t, foe); if t > 0 { dummy(m, V(2.58, 1.95, 0.06), turn: -52, 0.8, t, foe) }
        return m
    }

    // MARK: The smithy

    private static let coal = Mat(color: rgb(0x3A3A42), stuff: .stone, shine: 0.3), steel = Mat(color: rgb(0xB9C6D2), stuff: .metal, shine: 0.5), hide = Mat(color: rgb(0xB5573A), stuff: .cloth, shine: 0.15)
    /// A roof with one slope, falling to x, on two posts.
    private static func lean(_ m: Model, _ p: V, turn: Float, _ out: Float, _ fall: Float, _ long: Float, _ t: Int) {
        let k = kits[t], slope = (out * out + fall * fall).squareRoot(), rows = 4, n = max(2, Int(2 * long / (t == 0 ? 0.13 : 0.24))), d = slope / Float(rows), w = 2 * long / Float(n)
        m.put(p, z: turn) {
            for e: Float in [-1, 1] { m.rod(V(out * 0.9, e * long * 0.86, -p.z), V(out * 0.9, e * long * 0.86, -fall * 0.9), 0.06, nil, k.post); m.box(V(out * 0.9, e * long * 0.86, -p.z + 0.04), V(0.1, 0.1, 0.07), t == 0 ? Kit.dark : k.stone, rough: 0.008) }
            m.rod(V(out * 0.9, -long, -fall * 0.9 - 0.05), V(out * 0.9, long, -fall * 0.9 - 0.05), 0.05, nil, k.post)
            m.put(.zero, y: atan2(fall, out) * 180 / .pi) {
                m.box(V(slope / 2, 0, 0), V(slope / 2, long, 0.03), Kit.tone(k.roof, 0.45))
                for i in 0..<rows { for j in 0..<n { m.put(V(d * (Float(i) + 0.5), -long + w * (Float(j) + 0.5), 0.05), y: -5) { m.box(.zero, V(d * 0.62, w / 2 + (t == 0 ? 0.01 : -0.004), t == 0 ? 0.05 : 0.032), Kit.tone(k.roof, m.luck.any(0.78, 1.16)), r: 0.028, rough: t == 0 ? 0.015 : 0) } } }
                for e in [-long, long] { m.box(V(slope / 2 + 0.02, e, 0.01), V(slope / 2 + 0.06, 0.045, 0.07), k.trim, r: 0.03) }
            }
        }
    }
    /// Great bellows; p: their nozzle, which looks to x. They stand on a frame.
    private static func bellows(_ m: Model, _ p: V, turn: Float, _ s: Float, _ t: Int) {
        let k = kits[t]
        func pear(_ f: Float) -> [SIMD2<Float>] { [SIMD2(0, -0.05), SIMD2(0, 0.05), SIMD2(-0.35, 0.22 * f), SIMD2(-0.7, 0.38 * f), SIMD2(-0.95, 0.33 * f), SIMD2(-1.08, 0.14 * f), SIMD2(-1.08, -0.14 * f), SIMD2(-0.95, -0.33 * f), SIMD2(-0.7, -0.38 * f), SIMD2(-0.35, -0.22 * f)] }
        m.put(p, z: turn, scale: s) {
            m.rod(V(-0.1, 0, 0), V(0.32, 0, 0), 0.085, 0.05, t < 2 ? Kit.iron : k.band)
            let n = 9
            for i in 0..<n { let f = Float(i) / Float(n - 1), board = i == 0 || i == n - 1; m.put(.zero, y: -6 + f * 36) { m.put(.zero, x: 90) { m.slab(.zero, pear(board ? 1.06 : i % 2 == 0 ? 1 : 0.86), board ? 0.04 : 0.036, board ? Kit.pale : Kit.tone(hide, i % 2 == 0 ? 1.05 : 0.75), r: 0.03) } } }
            m.put(.zero, y: 30) { m.rod(V(-0.95, 0, 0.05), V(-1.35, 0, 0.1), 0.04, nil, Kit.oak); m.ball(V(-1.36, 0, 0.1), 0.06, k.tip); m.lathe(V(-0.68, 0, 0.03), [SIMD2(0, 0), SIMD2(0.13, 0), SIMD2(0.13, 0.03), SIMD2(0, 0.03)], k.band) }
            for (x, e) in [(-0.3, 0.16), (-0.3, -0.16), (-0.85, 0.3), (-0.85, -0.3)] as [(Float, Float)] { m.rod(V(x, e, -p.z / s), V(x, e, 0.02), 0.045, nil, Kit.oak) }
        }
    }
    private static func anvil(_ m: Model, _ p: V, turn: Float, _ s: Float, _ t: Int) {
        let mat = Kit.tone(Kit.iron, 0.95), top = Kit.tone(steel, 0.9)
        m.put(p, z: turn, scale: s) {
            m.rod(.zero, V(0, 0, 0.3), 0.25, 0.23, Kit.wood); m.lathe(V(0, 0, 0.3), [SIMD2(0, 0), SIMD2(0.22, 0), SIMD2(0.22, 0.02), SIMD2(0, 0.02)], Kit.pale); m.ring(V(0, 0, 0.2), 0.245, 0.028, t == 0 ? Kit.rope : kits[t].band)
            m.melt(0.04) { m.box(V(0, 0, 0.37), V(0.2, 0.13, 0.05), mat); m.box(V(0, 0, 0.47), V(0.1, 0.08, 0.1), mat); m.box(V(0.03, 0, 0.6), V(0.25, 0.12, 0.075), mat); m.rod(V(-0.2, 0, 0.61), V(-0.5, 0, 0.65), 0.09, 0.015, mat) }
            m.box(V(0.03, 0, 0.675), V(0.26, 0.125, 0.015), top, r: 0.01)
            // A blade that still glows
            m.put(V(0.06, 0, 0.71), z: 32) { m.box(V(-0.1, 0, 0), V(0.3, 0.045, 0.018), flame, r: 0.012); m.box(V(0.22, 0, 0), V(0.03, 0.11, 0.03), Kit.iron); m.rod(V(0.22, 0, 0), V(0.4, 0, 0), 0.028, nil, Kit.oak) }
            m.lamps.append(Lamp(at: m.place(V(0, 0.1, 0.95)), color: V(1.6, 0.8, 0.25), reach: 0.7))
        }
    }
    private static func hammer(_ m: Model, _ p: V, _ long: Float, _ head: Mat) { m.rod(p, p - V(0, 0, long), 0.034, nil, Kit.pale); m.box(p - V(0, 0, long), V(0.135, 0.07, 0.08), head, r: 0.025) }

    /// A round hearth like a stone bottle with its fire in front; its roofs, its stones and its chimney grow finer.
    static func smithy(_ t: Int, _ foe: Bool) -> Model {
        let m = Model(), k = kits[t], c = V(1.12, 1.12, 0), r: Float = 0.7, high: Float = [1.45, 1.85, 2.15, 2.5][t], rows = [6, 7, 8, 10][t]
        Kit.yard(m, 3, Kit.earth)
        func wide(_ z: Float) -> Float { let f = z / high; return r * (f < 0.38 ? 1 - 0.08 * f : 0.97 - 0.62 * pow((f - 0.38) / 0.62, 0.72)) }
        m.lathe(c, [SIMD2(0, 0)] + (0...8).map { SIMD2(wide(high * Float($0) / 8) * 0.97, high * Float($0) / 8) } + [SIMD2(0, high)], Kit.mortar)
        let h = high / Float(rows)
        for i in 0..<rows { let z = h * (Float(i) + 0.5), q = wide(z), n = max(7, Int(2 * .pi * q / 0.3)), lean = atan2(wide(z - h / 2) - wide(z + h / 2), h) * 180 / .pi; for j in 0..<n { let a = (Float(j) + (i % 2 == 0 ? 0 : 0.5)) * 360 / Float(n); if z < 0.9 && abs(a - 45) < 30 { continue }; m.put(c + V(0, 0, z), z: a) { m.put(V(q - 0.02, 0, 0), y: -lean) { m.box(.zero, V(0.055 + m.luck.any(0, 0.02), .pi * q / Float(n) - 0.006, h / 2 - 0.004), Kit.tone(t == 0 ? Kit.stone : k.stone, m.luck.any(0.84, 1.1)), r: t < 2 ? 0.055 : 0.035, rough: t < 2 ? 0.014 : 0.006) } } } }
        // The chimney's mouth glows
        let top = c + V(0, 0, high), q = wide(high)
        m.lathe(top, [SIMD2(0, 0), SIMD2(q + 0.06, 0), SIMD2(q + 0.1, 0.12), SIMD2(0, 0.12)], t == 0 ? Kit.dark : t == 1 ? Kit.iron : k.band, r: 0.03); m.lathe(top + V(0, 0, 0.12), [SIMD2(0, 0), SIMD2(q - 0.03, 0), SIMD2(q - 0.03, 0.012), SIMD2(0, 0.012)], Kit.tone(coal, 0.5)); m.ring(top + V(0, 0, 0.12), q + 0.02, 0.05, t == 0 ? Kit.stone : t == 1 ? Kit.iron : k.band); m.melt(0.05) { m.ball(top + V(0, 0, 0.13), V(0.17, 0.17, 0.06), fire); m.rod(top + V(-0.03, -0.03, 0.13), top + V(-0.02, -0.02, 0.44), 0.12, 0.015, fire) }; m.rod(top + V(0.07, 0.07, 0.14), top + V(0.06, 0.06, 0.32), 0.07, 0.012, flame)
        m.lamps.append(Lamp(at: top + V(0, 0, 0.35), color: V(3, 1.5, 0.45), reach: 0.9))
        if t > 0 { let z = high * 0.72; m.ring(c + V(0, 0, z), wide(z) + 0.03, 0.045, t == 1 ? Kit.iron : k.band) }
        if t == 3 { for i in 0..<8 { let a = Float(i) * .pi / 4; m.ball(top + V(cos(a), sin(a), 0) * (q + 0.1) + V(0, 0, 0.14), 0.05, Kit.gold) } }
        front(m, c) {
            // The mouth of the hearth in its arch
            let w: Float = 0.36, tall: Float = 0.86, side = tall - w, y: Float = 0.7, n = 9, stone = t == 0 ? Kit.dark : k.stone
            m.slab(V(0, y - 0.1, 0), arch(w + 0.02, tall), 0.1, Kit.tone(coal, 0.6))
            for e: Float in [-1, 1] { for i in 0..<3 { m.box(V(e * (w + 0.09), y + 0.02, side * (Float(i) + 0.5) / 3), V(0.11 + Float(i % 2) * 0.02, 0.17, side / 6 - 0.004), Kit.tone(stone, m.luck.any(0.95, 1.12)), r: 0.035, rough: 0.008) } }
            for i in 0..<n { m.put(V(0, y + 0.02, side), y: -90 + 180 * (Float(i) + 0.5) / Float(n)) { let key = i == n / 2; m.box(V(0, key ? 0.03 : 0, w + (key ? 0.13 : 0.1)), V(.pi * (w + 0.11) / Float(n) / 2 - 0.004, 0.17, key ? 0.16 : 0.12), key ? (t == 0 ? Kit.stone : t == 1 ? Kit.iron : Kit.gold) : Kit.tone(stone, m.luck.any(0.95, 1.12)), r: 0.035) } }
            m.box(V(0, y + 0.1, 0.1), V(w + 0.2, 0.22, 0.1), Kit.tone(stone, 1.05), r: 0.04, rough: 0.01)
            for _ in 0..<12 { rock(m, V(m.luck.any(-w, w), y + m.luck.any(0.02, 0.24), 0.17), 0.055, m.luck.next() < 0.5 ? coal : fire) }
            m.melt(0.06) { m.ball(V(0, y + 0.02, 0.26), V(0.3, 0.1, 0.1), fire); for i in 0..<5 { let x = (Float(i) - 2) * 0.125; m.rod(V(x, y + 0.02, 0.27), V(x * 0.85 + 0.03, y + 0.02, [0.56, 0.7, 0.84, 0.74, 0.54][i]), 0.095, 0.014, fire) } }
            m.melt(0.05) { m.ball(V(0, y + 0.14, 0.25), V(0.2, 0.08, 0.08), flame); for i in 0..<3 { let x = (Float(i) - 1) * 0.12; m.rod(V(x, y + 0.14, 0.26), V(x + 0.02, y + 0.14, [0.44, 0.6, 0.48][i]), 0.075, 0.012, flame) } }; m.ball(V(0, y + 0.2, 0.26), V(0.1, 0.05, 0.09), Kit.lamp)
            m.lamps.append(Lamp(at: m.place(V(0, y + 0.45, 0.5)), color: V(6.5, 3.1, 0.9), reach: 2.0))
            banner(m, V(0, wide(1.5) + [0.1, 0.1, 0.07, 0.06][t], [1.42, 1.62, 1.74, 1.9][t]), t == 0 ? 0.16 : 0.19, t == 0 ? 0.4 : 0.52, foe)
        }
        // The bellows under their roof, the tools under another
        front(m, V(1.5, 1.5, 0)) {
            lean(m, V(-0.5, -0.2, [1.3, 1.4, 1.44, 1.48][t]), turn: 180, 0.95, 0.34, 0.42, t)
            bellows(m, V(-0.5, 0.32, 0.4), turn: -20, 0.64, t)
            if t > 1 { lean(m, V(0.5, -0.25, [0, 0, 1.44, 1.48][t]), turn: 0, 0.9, 0.34, 0.42, t) }
            if t > 1 { for e: Float in [-1, 1] { Kit.lantern(m, V(e * 1.36, 0.28, 0.92), 0.9) } }
            // Tools on a beam
            let a = V(0.6, 0.2, 1.06), b = V(1.46, 0.2, 1.06)
            for p in [a, b] { m.rod(V(p.x, p.y, 0), p + V(0, 0, 0.06), 0.05, nil, k.post); m.ball(p + V(0, 0, 0.08), 0.06, k.tip) }; m.rod(a, b, 0.045, nil, Kit.pale)
            hammer(m, V(0.78, 0.27, 1.06), 0.36, t == 0 ? Kit.dark : Kit.iron); hammer(m, V(1.28, 0.27, 1.06), 0.28, t < 2 ? Kit.iron : k.band)
            m.melt(0.01) { m.rod(V(1.0, 0.27, 1.08), V(1.07, 0.27, 0.66), 0.027, nil, steel); m.rod(V(1.07, 0.27, 1.08), V(1.0, 0.27, 0.66), 0.027, nil, steel); m.put(V(1.035, 0.27, 0.6), x: 90) { m.ring(.zero, 0.06, 0.025, steel) } }
            // The grindstone
            m.put(V(1.12, 0.58, 0), z: -28, scale: 0.86) {
                m.put(V(0, 0, 0.38), x: 90) { m.lathe(V(0, 0, -0.08), [SIMD2(0, 0), SIMD2(0.3, 0), SIMD2(0.3, 0.16), SIMD2(0, 0.16)], Kit.tone(Kit.stone, 1.1), r: 0.03, rough: 0.006); m.lathe(V(0, 0, -0.1), [SIMD2(0, 0), SIMD2(0.08, 0), SIMD2(0.08, 0.2), SIMD2(0, 0.2)], k.band) }
                for e: Float in [-1, 1] { for x: Float in [-1, 1] { m.rod(V(x * 0.26, e * 0.15, 0), V(x * 0.04, e * 0.15, 0.4), 0.04, nil, k.post) } }; m.rod(V(0, 0.1, 0.38), V(0, 0.28, 0.38), 0.03, nil, Kit.iron); m.rod(V(0, 0.27, 0.38), V(0.13, 0.27, 0.48), 0.025, nil, Kit.iron); m.rod(V(0.13, 0.25, 0.48), V(0.13, 0.38, 0.48), 0.035, nil, Kit.oak)
            }
            anvil(m, V(0.44, 1.14, 0.04), turn: 12, 1.0, t)
            // Coal, a tub of water, iron bars
            for (x, y, z) in [(-0.17, 0, 0), (0.17, 0.02, 0), (0, 0.13, 0), (0, -0.12, 0), (-0.1, 0.09, 0), (0.1, 0.1, 0), (0, 0, 0), (-0.08, 0.02, 0.12), (0.08, 0.03, 0.12), (0, 0.02, 0.22)] as [(Float, Float, Float)] { rock(m, V(-0.72 + x, 1.0 + y, 0.03 + z), 0.095, Kit.tone(coal, 1.25)) }
            m.put(V(-0.24, 1.26, 0.03)) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.15, 0), SIMD2(0.18, 0.27), SIMD2(0, 0.27)], Kit.wood); m.lathe(V(0, 0, 0.262), [SIMD2(0, 0), SIMD2(0.15, 0), SIMD2(0.15, 0.015), SIMD2(0, 0.015)], Mat(color: rgb(0x4FC3E8), stuff: .gloss, shine: 1)); for z: Float in [0.07, 0.24] { m.ring(V(0, 0, z), 0.155 + z * 0.1, 0.022, t == 0 ? Kit.rope : k.band) } }
        }
        return m
    }

    // MARK: The herb hut

    private static let brew = Mat(color: rgb(0x2F9A22), stuff: .glow), foam = Mat(color: rgb(0x8CDD3C), stuff: .glow), glass = Mat(color: rgb(0x7CD3C8), stuff: .gloss, shine: 1), leaves = Mat(color: rgb(0x5FA83A), stuff: .gloss, shine: 0.8), lilac = Mat(color: rgb(0x9A66D6), stuff: .leaf), rose = Mat(color: rgb(0xE8557F), stuff: .leaf)
    /// A round pointed roof in rows whose tip leans by `bend` along x; c: the middle of its foot.
    private static func crook(_ m: Model, _ c: V, _ r: Float, _ high: Float, rows: Int, _ mat: Mat, trim: Mat, tip: Mat, bend: Float) {
        let isStraw = mat.stuff == .straw, h = high / Float(rows), low = isStraw ? 0.9 : Float(rows - 1) / Float(rows) - 0.03
        func mid(_ f: Float) -> V { c + V(bend * f * f, 0, f * high) }
        func wide(_ f: Float) -> Float { 0.07 + (r - 0.07) * pow(max(0, 1 - f), 1.25) }
        for i in 0..<rows {
            let f = Float(i) / Float(rows), g = Float(i + 1) / Float(rows), a = wide(f), b = wide(g), q = (a + b) / 2, o = (mid(f) + mid(g)) / 2
            // The tip covers the last row
            if f > low { continue }
            m.lathe(mid(f), [SIMD2(0, 0), SIMD2(a * 0.95, 0), SIMD2(g > low ? b * 0.5 : b * 0.95, h + 0.02), SIMD2(0, h + 0.02)], Kit.tone(mat, isStraw ? 0.65 : 0.45))
            if isStraw {
                let n = max(8, Int(a * 2 * .pi / 0.1)), e = min(1, f + 1.6 / Float(rows))
                for j in 0..<n { let t = (Float(j) + m.luck.any(-0.2, 0.2)) * 2 * .pi / Float(n), d = V(cos(t), sin(t), 0); m.rod(mid(f) + d * (a + 0.04) + V(0, 0, m.luck.any(-0.05, 0.03)), mid(e) + d * (wide(e) + 0.01), 0.058, 0.035, Kit.tone(mat, m.luck.any(0.8, 1.16))) }
            } else {
                let n = max(7, Int(q * 2 * .pi / 0.25)), shift = bend * (g * g - f * f)
                for j in 0..<n { let t = (Float(j) + (i % 2 == 0 ? 0 : 0.5)) * 2 * .pi / Float(n), run = a - b - shift * cos(t), lean = atan2(run, h) * 180 / .pi, long = (run * run + h * h).squareRoot(); m.put(o, z: t * 180 / .pi) { m.put(V(q + 0.02, 0, 0), y: 5 - lean) { m.box(.zero, V(0.034, .pi * q / Float(n) + 0.006, long * 0.62), Kit.tone(mat, m.luck.any(0.78, 1.16)), r: 0.028) } } }
            }
        }
        if !isStraw { m.ring(c - V(0, 0, 0.01), r + 0.01, 0.05, trim) }
        let end = mid(1)
        m.melt(0.06) { m.rod(mid(low), end + V(0.02, 0, 0.04), wide(low) + 0.075, 0.075, tip); m.rod(end + V(0.02, 0, 0.04), end + V(0.13, 0, 0.16), 0.07, 0.03, tip) }; m.ball(end + V(0.15, 0, 0.18), 0.07, tip)
        if !isStraw { m.ball(mid(low - 0.02), V(wide(low) + 0.13, wide(low) + 0.13, 0.1), tip) }
        if isStraw { for f: Float in [0.5, 0.88] { m.ring(mid(f), wide(f) + 0.05, 0.03, Kit.rope) } }
    }
    /// A round wall; logs, or stones in rows.
    private static func round(_ m: Model, _ c: V, _ r: Float, _ high: Float, rows: Int, _ t: Int) {
        m.lathe(c, [SIMD2(0, 0), SIMD2(r * 0.96, 0), SIMD2(r * 0.96, high), SIMD2(0, high)], t == 0 ? hole : Kit.mortar)
        if t == 0 {
            let n = 19; for i in 0..<n { let a = Float(i) * 2 * .pi / Float(n), d = V(cos(a), sin(a), 0) * r; m.rod(c + d, c + d * 1.03 + V(0, 0, high + m.luck.any(-0.03, 0.05)), 0.125, 0.11, Kit.tone(i % 2 == 0 ? Kit.wood : Kit.pale, m.luck.any(0.85, 1.08))) }
            for z: Float in [0.2, 0.7] { m.ring(c + V(0, 0, high * z), r + 0.1, 0.035, Kit.rope) }
            return
        }
        let h = high / Float(rows), n = max(8, Int(r * 2 * .pi / 0.34))
        for i in 0..<rows { for j in 0..<n { m.put(c + V(0, 0, h * (Float(i) + 0.5)), z: (Float(j) + (i % 2 == 0 ? 0 : 0.5)) * 360 / Float(n)) { m.box(V(r - 0.01, 0, 0), V(0.06 + m.luck.any(0, 0.025), .pi * r / Float(n) - 0.004, h / 2 - 0.004), Kit.tone(kits[t].stone, m.luck.any(0.85, 1.1)), r: t == 1 ? 0.055 : 0.035, rough: t == 1 ? 0.014 : 0.006) } } }
    }
    /// Herbs hung up to dry; p: where their string is tied.
    private static func bundle(_ m: Model, _ p: V, _ s: Float, _ i: Int) {
        let mat = [lilac, Kit.grass, rose, Kit.honey][i % 4]
        m.rod(p, p - V(0, 0, 0.08 * s), 0.015, nil, Kit.rope)
        m.melt(0.008) { for a in 0..<7 { let d = a == 6 ? .zero : V(cos(Float(a) * 1.05), sin(Float(a) * 1.05), 0) * 0.1 * s; m.rod(p + d * 0.35 - V(0, 0, 0.05 * s), p + d * 0.7 - V(0, 0, 0.22 * s), 0.025 * s, nil, Kit.tone(Kit.grass, 0.85)); m.ball(p + d - V(0, 0, m.luck.any(0.26, 0.33) * s), V(0.047, 0.047, 0.1) * s, Kit.tone(mat, m.luck.any(0.8, 1.15))) } }
        m.ring(p - V(0, 0, 0.1 * s), 0.05 * s, 0.022 * s, Kit.rope)
    }
    /// A raised bed of herbs along x.
    private static func bed(_ m: Model, _ p: V, turn: Float, _ w: Float, _ d: Float, _ kinds: [Int], _ t: Int) {
        m.put(p, z: turn) {
            m.box(V(0, 0, 0.07), V(w, d, 0.07), Kit.tone(Kit.earth, 0.62), rough: 0.02)
            if t == 0 { for e: Float in [-1, 1] { log(m, V(-w - 0.06, e * d, 0.08), V(w + 0.06, e * d, 0.08), 0.06); m.rod(V(e * w, -d, 0.08), V(e * w, d, 0.08), 0.055, nil, Kit.wood) } } else {
                let n = 4; for e: Float in [-1, 1] { for i in 0..<n { m.box(V(-w + 2 * w * (Float(i) + 0.5) / Float(n), e * d, 0.08), V(w / Float(n) - 0.004, 0.055, 0.08), Kit.tone(kits[t].stone, m.luck.any(0.88, 1.1)), r: 0.035, rough: 0.008) }; m.box(V(e * (w + 0.03), 0, 0.08), V(0.055, d + 0.05, 0.085), Kit.tone(kits[t].stone, m.luck.any(0.92, 1.08)), r: 0.035, rough: 0.008) }
                if t == 3 { for e: Float in [-1, 1] { for g: Float in [-1, 1] { m.ball(V(e * (w + 0.03), g * d, 0.19), 0.05, Kit.gold) } } }
            }
            for (i, k) in kinds.enumerated() {
                let o = V(-w + 2 * w * (Float(i) + 0.5) / Float(kinds.count), 0, 0.12)
                switch k {
                case 0: for a in 0..<6 { let q = Float(a) * 1.05; m.put(o, z: q * 180 / .pi) { m.put(V(0.085, 0, 0.05), y: -35) { m.ball(.zero, V(0.085, 0.075, 0.03), Kit.tone(Kit.grass, m.luck.any(0.9, 1.15))) } } }; m.ball(o + V(0, 0, 0.09), V(0.08, 0.08, 0.075), Mat(color: rgb(0xB9DC6A), stuff: .leaf))
                case 1: for a in 0..<7 { let q = Float(a) * 0.9, d = V(cos(q), sin(q), 0) * (a == 0 ? 0 : 0.1), up = m.luck.any(0.17, 0.24); m.rod(o + d * 0.4, o + d + V(0, 0, up), 0.018, nil, Kit.grass); m.rod(o + d + V(0, 0, up), o + d * 1.15 + V(0, 0, up + 0.15), 0.045, 0.018, Kit.tone(lilac, m.luck.any(0.85, 1.15))) }
                default: for a in 0..<4 { let q = Float(a) * 1.57 + 0.5; bloom(m, o + V(cos(q), sin(q), 0) * 0.085, petals[k == 2 ? 1 : 3], m.luck.any(1.3, 1.75)) }
                }
            }
        }
    }
    /// The kettle over its fire; what boils in it glows.
    private static func kettle(_ m: Model, _ p: V, _ s: Float, _ t: Int) {
        let k = kits[t], up: Float = 0.5
        m.put(p, scale: s) {
            for i in 0..<9 { let a = Float(i) * 0.698; rock(m, V(cos(a), sin(a), 0) * 0.36, 0.09, t == 0 ? Kit.dark : k.stone) }
            for i in 0..<3 { let a = Float(i) * 2.09 + 0.4, d = V(cos(a), sin(a), 0); m.rod(d * 0.3 + V(0, 0, 0.05), V(0, 0, 0.13), 0.05, nil, Kit.oak); m.rod(d * 0.3, d * 0.2 + V(0, 0, up), 0.035, nil, Kit.iron) }
            m.melt(0.05) { for i in 0..<6 { let a = Float(i) * 1.05 + 0.2, d = V(cos(a), sin(a), 0); m.rod(d * 0.14 + V(0, 0, 0.08), d * 0.2 + V(0, 0, 0.32), 0.06, 0.012, i % 2 == 0 ? flame : fire) } }
            m.lathe(V(0, 0, 0.24), [SIMD2(0, 0), SIMD2(0.16, 0), SIMD2(0.29, 0.1), SIMD2(0.32, 0.22), SIMD2(0.27, 0.36), SIMD2(0.31, 0.42), SIMD2(0, 0.42)], Kit.tone(Kit.iron, 0.85), r: 0.03)
            m.ring(V(0, 0, 0.66), 0.3, 0.045, t < 2 ? Kit.iron : k.band)
            for e: Float in [-1, 1] { m.put(V(e * 0.33, 0, 0.52), y: 90) { m.ring(.zero, 0.06, 0.022, t < 2 ? Kit.iron : k.band) } }
            m.melt(0.04) { m.ball(V(0, 0, 0.67), V(0.27, 0.27, 0.06), brew); for (x, y, r) in [(-0.1, 0.06, 0.085), (0.11, 0.1, 0.065), (0.04, -0.1, 0.09)] as [(Float, Float, Float)] { m.ball(V(x, y, 0.72), r, foam) }; m.rod(V(0.12, 0.28, 0.66), V(0.13, 0.33, 0.5), 0.04, 0.03, brew) }
            for (x, z, r) in [(-0.1, 0.92, 0.06), (0.08, 1.04, 0.045), (-0.02, 1.18, 0.035)] as [(Float, Float, Float)] { m.ball(V(x, 0, z), r, foam) }
            m.rod(V(-0.1, -0.05, 0.66), V(-0.34, -0.12, 1.06), 0.03, nil, Kit.pale); m.ball(V(-0.35, -0.12, 1.08), 0.045, k.tip)
            m.lamps.append(Lamp(at: m.place(V(0, 0.05, 1.0)), color: V(1.3, 4.2, 0.6), reach: 1.5)); m.lamps.append(Lamp(at: m.place(V(0, 0.45, 0.2)), color: V(2.2, 1, 0.3), reach: 0.8))
        }
    }
    /// Leaves that press against the glass from inside.
    private static func thicket(_ m: Model, _ n: Int, _ spot: (Float) -> V) { for i in 0..<n { m.ball(spot(Float(i) / Float(n)) + V(0, 0, m.luck.any(0, 0.13)), V(0.12, 0.12, 0.15) * m.luck.any(0.8, 1.2), i % 4 == 3 ? rose : Kit.tone(leaves, m.luck.any(0.8, 1.2))) } }
    private static func glasshouse(_ m: Model, _ p: V, _ t: Int) {
        let k = kits[t]
        if t == 1 {
            // A low frame with sloping panes
            m.put(p, z: 45) {
                m.slab(.zero, [SIMD2(-0.42, 0), SIMD2(0.42, 0), SIMD2(0.42, 0.2), SIMD2(-0.42, 0.46)], 0.36, Kit.wood, r: 0.03)
                m.put(V(0, 0, 0.34), y: 17.2) { for y: Float in [-0.17, 0.17] { m.box(V(0, y, 0), V(0.38, 0.15, 0.025), glass); for i in 0..<3 { m.ball(V(-0.24 + Float(i) * 0.24, y, 0.005), V(0.085, 0.085, 0.035), leaves) } }; for y: Float in [-0.35, 0, 0.35] { m.rod(V(-0.44, y, 0.02), V(0.44, y, 0.02), 0.035, nil, Kit.pale) }; for x: Float in [-0.43, 0.43] { m.rod(V(x, -0.35, 0.02), V(x, 0.35, 0.02), 0.035, nil, Kit.pale) } }
            }
        } else if t == 2 {
            m.put(p, z: 45) {
                let w: Float = 0.4, l: Float = 0.44, a: Float = 0.16, b: Float = 0.6, c: Float = 0.98, bar = copper
                masonry(m, .zero, w + 0.05, l + 0.05, a, rows: 1, k.stone, wide: 0.24)
                m.box(V(0, 0, (a + b) / 2), V(w, l, (b - a) / 2), glass, r: 0.01); m.slab(V(0, 0, b), [SIMD2(-w, 0), SIMD2(w, 0), SIMD2(0, c - b)], l, glass)
                thicket(m, 5) { V(w - 0.05, -l + 0.1 + ($0 + 0.1) * (2 * l - 0.1), a + 0.08) }; thicket(m, 5) { V(-w + 0.1 + ($0 + 0.1) * (2 * w - 0.1), l - 0.05, a + 0.08) }
                for y in [-l, 0, l] { for e: Float in [-1, 1] { m.rod(V(e * w, y, a), V(e * w, y, b), 0.035, nil, bar); m.rod(V(e * w, y, b), V(0, y, c), 0.035, nil, bar) } }
                for e: Float in [-1, 1] { m.rod(V(e * w, -l, b), V(e * w, l, b), 0.04, nil, bar); m.rod(V(-w, e * l, b), V(w, e * l, b), 0.035, nil, bar) }
                m.rod(V(0, l, a), V(0, l, c), 0.03, nil, bar); m.rod(V(0, -l - 0.04, c + 0.02), V(0, l + 0.04, c + 0.02), 0.05, nil, bar); for e: Float in [-1, 1] { m.ball(V(0, e * (l + 0.05), c + 0.03), 0.07, Kit.gold) }
            }
        } else {
            let r: Float = 0.54, a: Float = 0.18, b: Float = 0.62, d: Float = 0.56, n = 10
            round(m, p, r + 0.02, a, rows: 1, t)
            m.lathe(p + V(0, 0, a), [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, b - a), SIMD2(0, b - a)], glass); m.ball(p + V(0, 0, b), V(r, r, d), glass)
            thicket(m, 15) { p + V(cos($0 * 2 * .pi), sin($0 * 2 * .pi), 0) * (r - 0.035) + V(0, 0, a + 0.1) }
            for i in 0..<n { let q = (Float(i) + 0.5) * 2 * .pi / Float(n), o = V(cos(q), sin(q), 0) * (r + 0.01); m.rod(p + o + V(0, 0, a), p + o + V(0, 0, b), 0.032, nil, Kit.gold); m.melt(0.01) { for j in 0..<6 { let f = Float(j) * .pi / 12, g = Float(j + 1) * .pi / 12; m.rod(p + o * cos(f) + V(0, 0, b + d * sin(f)), p + o * cos(g) + V(0, 0, b + d * sin(g)), 0.03, nil, Kit.gold) } } }
            for z in [a + 0.01, b] { m.ring(p + V(0, 0, z), r + 0.01, 0.045, Kit.gold) }
            m.lathe(p + V(0, 0, b + d - 0.03), [SIMD2(0, 0), SIMD2(0.16, 0), SIMD2(0.11, 0.08), SIMD2(0, 0.08)], blue); m.ball(p + V(0, 0, b + d + 0.12), 0.085, Kit.gold)
        }
    }

    /// A round crooked hut; its walls, its bent roof and its glasshouse grow finer.
    static func hut(_ t: Int, _ foe: Bool) -> Model {
        let m = Model(), k = kits[t], c = V(-0.3, -0.5, 0), r: Float = [0.68, 0.74, 0.76, 0.76][t], wall: Float = [0.86, 0.92, 0.98, 1.02][t], high: Float = [1.15, 1.3, 1.45, 1.6][t], wide = r + 0.3
        Kit.yard(m, 3, lawn)
        front(m, V(1.5, 1.5, 0)) {
            // A path of flat stones to the door
            for (x, y) in [(-0.28, 0.5), (-0.16, 0.8), (-0.02, 1.1), (0.0, 1.42)] as [(Float, Float)] { m.put(V(x, y, 0.03), z: m.luck.any(0, 90)) { m.ball(.zero, V(0.19, 0.15, 0.05), Kit.tone(t == 0 ? Kit.pale : k.stone, m.luck.any(0.9, 1.08)), rough: 0.015) } }
            if t == 3 { let p = c + V(-0.72, -0.05, 0); round(m, p, 0.36, 1.5, rows: 6, t); m.ring(p + V(0, 0, 1.5), 0.4, 0.05, Kit.gold); m.put(p, z: 10) { window(m, V(0, 0.38, 1.02), 0.09, 0.3, frame: deep) }; crook(m, p + V(0, 0, 1.53), 0.56, 0.85, rows: 5, blue, trim: deep, tip: Kit.gold, bend: -0.2) }
            round(m, c, r, wall, rows: 4, t)
            if t == 1 { for a: Float in [-75, -28, 28, 75] { m.put(c, z: a) { m.rod(V(0, r + 0.05, 0), V(0, r + 0.07, wall), 0.07, nil, Kit.wood) } } }
            crook(m, c + V(0, 0, wall), wide, high, rows: [5, 6, 7, 8][t], k.roof, trim: k.trim, tip: t == 2 ? patina : k.tip, bend: [0.34, 0.4, 0.42, 0.4][t])
            // The chimney
            if t > 0 { let p = c + V(0.66, 0.12, wall + 0.2); for i in 0..<4 { m.put(p + V(Float(i % 2) * 0.03, 0, Float(i) * 0.2), z: Float(i) * 9) { m.box(V(0, 0, 0.1), V(0.14, 0.14, 0.1), Kit.tone(k.stone, m.luck.any(0.88, 1.08)), r: 0.04, rough: 0.01) } }; m.lathe(p + V(0.02, 0, 0.8), [SIMD2(0, 0), SIMD2(0.19, 0), SIMD2(0.21, 0.08), SIMD2(0, 0.08)], t == 1 ? Kit.iron : k.band, r: 0.03) }
            // The door and the windows
            m.put(c, z: -3) {
                m.slab(V(0, r, 0), arch(0.33, 0.78), 0.12, t == 0 ? Kit.oak : k.trim, r: 0.04); m.melt(0.004) { m.slab(V(0, r + 0.06, 0.02), arch(0.24, 0.66), 0.1, Kit.tone(Kit.wood, 1.1)); for x: Float in [-0.08, 0.08] { m.box(V(x, r + 0.16, 0.33), V(0.008, 0.02, 0.34), Kit.oak, r: 0.003, cut: true) } }
                m.put(V(0, r + 0.16, 0.44), x: -90) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.085, 0), SIMD2(0.085, 0.015), SIMD2(0, 0.015)], pane); m.ring(V(0, 0, 0.01), 0.09, 0.025, t == 0 ? Kit.rope : k.band) }
                m.ball(V(0.16, r + 0.18, 0.28), 0.04, Kit.gold); m.box(V(0, r + 0.24, 0.035), V(0.3, 0.13, 0.05), t == 0 ? Kit.pale : k.stone, r: 0.03, rough: 0.008)
            }
            for a: Float in [-52, 48] { m.put(c, z: a) { window(m, V(0, r + 0.06, 0.34), 0.12, 0.34, frame: t == 0 ? Kit.oak : k.trim) } }
            // Herbs under the eaves
            for (i, a) in ([-76, -27, 24, 72] as [Float]).enumerated() { m.put(c, z: a) { bundle(m, V(0, wide - 0.05, wall - 0.02), 1.0, i) } }
            if t < 2 {
                let a = V(0.72, 0.0, 0.92), b = V(1.58, 0.0, 0.92)
                for p in [a, b] { m.rod(V(p.x, p.y, 0), p + V(0, 0, 0.07), 0.055, nil, k.post); m.ball(p + V(0, 0, 0.09), 0.065, k.tip) }; m.rod(a, b, 0.04, nil, Kit.pale); for i in 0..<3 { bundle(m, V(0.93 + Float(i) * 0.22, 0.02, 0.9), 1.25, i + 1) }
            }
            if t > 0 { glasshouse(m, V(t == 1 ? 1.15 : 1.14, t == 1 ? 0.42 : 0.1, 0), t) }
            bed(m, V(-1.3, 0.4, 0), turn: 45, 0.36, 0.17, [0, 1, 0], t); bed(m, V(-0.66, 1.04, 0), turn: 45, 0.36, 0.17, [2, 0, 3], t)
            kettle(m, V(0.52, 1.0, 0.02), 0.92, t)
            // The clan's cloth on a pole
            let p = V(-1.5, 0.08, 0); m.rod(p, p + V(0, 0, 1.3), 0.045, 0.035, k.post); m.ball(p + V(0, 0, 1.34), 0.07, k.tip); banner(m, p + V(0, 0.03, 1.2), 0.17, 0.5, foe)
        }
        return m
    }

    // MARK: The Keep: a highland clan hall

    private static let plaster = Mat(color: rgb(0xF3DFB4), stuff: .stone), cream = Mat(color: rgb(0xE9DEC6), stuff: .stone), bone = Mat(color: rgb(0xFFF0CF), shine: 0.6)
    private static let copper = Mat(color: rgb(0xCC6430), stuff: .metal, shine: 0.4), rib = Mat(color: rgb(0x8F4526), stuff: .metal, shine: 0.4), patina = Mat(color: rgb(0x86AC86), stuff: .metal, shine: 0.25), shingle = Mat(color: rgb(0x94583A), stuff: .wood), blue = Mat(color: rgb(0x2C6FC2), stuff: .stone, shine: 0.45), deep = Kit.tone(Kit.gold, 0.84), thatch = Mat(color: rgb(0xD69C3C), stuff: .straw)
    private static let fire = Mat(color: rgb(0xE8591A), stuff: .glow), flame = Mat(color: rgb(0xFF9C24), stuff: .glow), pane = Mat(color: rgb(0xFFB93E), stuff: .glow)

    /// An arch of half the width w, h high.
    private static func arch(_ w: Float, _ h: Float) -> [SIMD2<Float>] { [SIMD2(-w, 0), SIMD2(w, 0)] + (0...8).map { let a = Float($0) / 8 * .pi; return SIMD2(w * cos(a), h - w + w * sin(a)) } }
    /// A four-sided roof in rows, steeper to the top, with a thick edge, ribs on its corners and their ends turned up.
    private static func roof(_ m: Model, _ c: V, _ r0: Float, _ r1: Float, _ high: Float, rows: Int, _ mat: Mat, trim: Mat, tip: Mat, thick: Float = 0.035, wide: Float = 0.27, flare: Float = 1.35, old: Mat? = nil) {
        let isStraw = mat.stuff == .straw
        func half(_ i: Int) -> Float { r1 + (r0 - r1) * pow(1 - Float(i) / Float(rows), flare) }
        let h = high / Float(rows)
        m.box(c - V(0, 0, 0.03), V(r0 * 0.96, r0 * 0.96, 0.05), Kit.oak)
        for s in 0..<4 { m.put(c, z: Float(s) * 90) { m.box(V(0, r0 - 0.03, -0.04), V(r0, 0.055, 0.075), trim, r: 0.03) } }
        for i in 0..<rows {
            let p = half(i), q = half(i + 1), mid = (p + q) / 2, run = p - q, long = (run * run + h * h).squareRoot(), lean = atan2(h, run) * 180 / .pi, z = Float(i) * h, n = max(2, Int((2 * p / wide).rounded()))
            m.box(c + V(0, 0, z + h / 2), V(mid * 0.98, mid * 0.98, h / 2 + 0.01), Kit.tone(mat, isStraw ? 0.72 : 0.45), r: 0.005, taper: (q - p) / (h * mid))
            for s in 0..<4 { m.put(c + V(0, 0, z), z: Float(s) * 90) {
                let w = 2 * mid / Float(n)
                for k in 0..<n { m.put(V(-mid + w * (Float(k) + 0.5), mid, h / 2), x: 5 - lean) { m.box(V(0, 0.02, thick * 0.9), V(w / 2 + (isStraw ? 0.012 : -0.004), long * (isStraw ? m.luck.any(0.56, 0.72) : 0.6), thick * m.luck.any(0.9, 1.25)), Kit.tone(m.luck.next() < 0.08 ? old ?? mat : mat, m.luck.any(0.76, 1.18)), r: isStraw ? 0.05 : 0.028, rough: isStraw ? 0.02 : 0) } }
                m.rod(V(p, p, 0.05), V(q, q, h + 0.05), 0.06, nil, trim)
                if i == 0 { m.rod(V(p, p, 0.04), V(p + 0.07, p + 0.07, 0.15), 0.07, 0.05, tip); m.ball(V(p + 0.08, p + 0.08, 0.19), 0.075, tip) }
            } }
        }
    }
    /// A roof with two slopes; p: the middle of its ridge, which runs along y.
    private static func gable(_ m: Model, _ p: V, _ w: Float, _ rise: Float, _ long: Float, rows: Int, _ mat: Mat, trim: Mat, thick: Float = 0.035, edge: Float = 0.105) {
        let slope = (w * w + rise * rise).squareRoot(), isStraw = mat.stuff == .straw, n = max(2, Int(2 * long / (isStraw ? 0.12 : 0.24))), d = slope / Float(rows), w2 = 2 * long / Float(n)
        for s in 0..<2 { m.put(p, z: Float(s) * 180) { m.put(.zero, y: atan2(rise, w) * 180 / .pi) {
            m.box(V(slope / 2, 0, 0), V(slope / 2, long, 0.03), Kit.tone(mat, 0.45))
            for i in 0..<rows { for k in 0..<n { m.put(V(d * (Float(i) + 0.5), -long + w2 * (Float(k) + 0.5), thick + 0.015), y: -5) { m.box(.zero, V(d * 0.6, w2 / 2 + (isStraw ? 0.01 : -0.004), thick), Kit.tone(mat, m.luck.any(0.78, 1.16)), r: 0.028, rough: isStraw ? 0.015 : 0) } } }
            for e in [-long, long] { m.box(V(slope / 2 + 0.02, e, 0.01), V(slope / 2 + edge, edge * 0.65, edge), trim, r: 0.035) }
        } } }
        m.rod(p + V(0, -long, 0.07), p + V(0, long + 0.04, 0.07), 0.06, nil, trim)
    }
    /// Here and below: y points out of the wall.
    private static func window(_ m: Model, _ p: V, _ w: Float, _ h: Float, frame: Mat = Kit.oak) {
        m.slab(p - V(0, 0, 0.05), arch(w + 0.06, h + 0.11), 0.05, frame); m.slab(p, arch(w, h), 0.062, pane)
        m.box(p + V(0, 0.06, h / 2), V(0.014, 0.014, h / 2), frame); m.box(p + V(0, 0.06, h * 0.5), V(w, 0.014, 0.014), frame)
        m.box(p + V(0, 0.05, -0.06), V(w + 0.1, 0.07, 0.03), Kit.pale)
    }
    private static func bee(_ m: Model, _ p: V, _ s: Float) {
        m.put(p, scale: s) {
            m.ball(.zero, V(0.3, 0.14, 0.42), Kit.gold); m.ball(V(0, 0, 0.46), V(0.18, 0.13, 0.17), Kit.gold)
            for z: Float in [-0.17, 0.08] { m.box(V(0, 0.05, z), V(0.27, 0.11, 0.055), Kit.tone(Kit.oak, 0.4)) }
            for e: Float in [-1, 1] { m.put(V(e * 0.42, 0, 0.2), y: e * 62) { m.ball(.zero, V(0.19, 0.07, 0.38), bone) } }
        }
    }
    private static func banner(_ m: Model, _ p: V, _ w: Float, _ h: Float, _ foe: Bool) {
        m.rod(p + V(-w - 0.07, 0.03, 0), p + V(w + 0.07, 0.03, 0), 0.032, nil, Kit.gold)
        m.slab(p + V(0, 0.03, 0), [SIMD2(-w, 0), SIMD2(w, 0), SIMD2(w, -h * 0.78), SIMD2(0, -h), SIMD2(-w, -h * 0.78)], 0.03, Kit.gold)
        m.slab(p + V(0, 0.045, 0), [SIMD2(-w * 0.84, 0), SIMD2(w * 0.84, 0), SIMD2(w * 0.84, -h * 0.72), SIMD2(0, -h * 0.9), SIMD2(-w * 0.84, -h * 0.72)], 0.03, Kit.cloth(foe))
        bee(m, p + V(0, 0.085, -h * 0.46), w * 0.95)
    }
    /// Two great horns, the sign of the clan's hall.
    private static func horns(_ m: Model, _ p: V, _ s: Float) {
        m.put(p, scale: s) {
            let q = [V(0, 0, 0), V(0.24, 0, -0.03), V(0.46, 0.02, 0.07), V(0.6, 0.04, 0.27), V(0.6, 0.05, 0.5)], r: [Float] = [0.11, 0.105, 0.085, 0.055, 0.02]
            for e: Float in [-1, 1] { m.melt(0.03) { for i in 0..<4 { m.rod(q[i] * V(e, 1, 1), q[i + 1] * V(e, 1, 1), r[i], r[i + 1], i == 3 ? Kit.gold : bone) } }; m.put(V(e * 0.16, 0, -0.01), y: 90) { m.ring(.zero, 0.1, 0.035, Kit.gold) } }
            m.ball(V(0, 0.03, 0), V(0.14, 0.13, 0.14), Kit.gold)
        }
    }
    private static func beacon(_ m: Model, _ p: V, _ s: Float, _ metal: Mat = Kit.gold) {
        m.put(p, scale: s) {
            m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.16, 0), SIMD2(0.1, 0.1), SIMD2(0.3, 0.24), SIMD2(0.36, 0.36), SIMD2(0, 0.36)], metal, r: 0.03); m.ring(V(0, 0, 0.38), 0.35, 0.045, metal)
            m.melt(0.08) {
                m.ball(V(0, 0, 0.46), V(0.27, 0.27, 0.15), flame); m.rod(V(0, 0, 0.5), V(0.02, -0.03, 1.12), 0.17, 0.02, fire); m.rod(V(0.12, 0.12, 0.46), V(0.1, 0.1, 0.78), 0.12, 0.02, Kit.lamp)
                for k in 0..<5 { let a = Float(k) * 1.2566 + 0.4, d = V(cos(a), sin(a), 0); m.rod(d * 0.17 + V(0, 0, 0.48), d * 0.25 + V(0, 0, 0.72 + Float(k % 2) * 0.14), 0.085, 0.015, k % 2 == 0 ? flame : fire) }
            }
            m.lamps.append(Lamp(at: m.place(V(0, 0, 0.75)), color: V(4.5, 2.3, 0.7), reach: 1.9 * s))
        }
    }
    /// A round turret with a wider head and a pointed roof.
    private static func turret(_ m: Model, _ c: V, _ r: Float, _ high: Float, _ stone: Mat, _ mat: Mat, spire: Float, capped: Bool, _ foe: Bool) {
        m.lathe(c, [SIMD2(0, 0), SIMD2(r * 1.05, 0), SIMD2(r * 0.93, high), SIMD2(0, high)], Kit.mortar)
        let rows = Int((high / 0.24).rounded()), h = high / Float(rows), n = 11
        for i in 0..<rows { let q = r * (1.08 - 0.12 * Float(i) / Float(rows)); for k in 0..<n { m.put(c + V(0, 0, h * (Float(i) + 0.5)), z: (Float(k) + (i % 2 == 0 ? 0 : 0.5)) * 360 / Float(n)) { m.box(V(q - 0.03, 0, 0), V(0.06 + m.luck.any(0, 0.015), .pi * q / Float(n) - 0.006, h / 2 - 0.006), Kit.tone(i == 0 ? Kit.dark : stone, m.luck.any(0.86, 1.08)), r: 0.035, rough: 0.006) } } }
        // The head, held by beams
        let t = c + V(0, 0, high), w = r * 1.3
        for k in 0..<10 { m.put(t, z: Float(k) * 36 + 9) { m.rod(V(r * 0.9, 0, -0.18), V(w * 0.97, 0, 0.03), 0.04, nil, Kit.oak) } }
        m.lathe(t, [SIMD2(0, 0), SIMD2(w, 0), SIMD2(w, 0.06), SIMD2(0, 0.06)], Kit.pale, r: 0.03)
        m.lathe(t + V(0, 0, 0.06), [SIMD2(0, 0), SIMD2(w * 0.9, 0), SIMD2(w * 0.94, 0.52), SIMD2(0, 0.52)], plaster, r: 0.01)
        for k in 0..<8 { m.put(t, z: Float(k) * 45 + 22.5) { m.box(V(w * 0.93, 0, 0.32), V(0.04, 0.045, 0.27), Kit.oak) } }
        for a: Float in [0, -45, -90] { m.put(t, z: a) { window(m, V(0, w * 0.92, 0.14), 0.085, 0.27) } }
        m.put(t, z: -45) { banner(m, V(0, r * 1.02, -0.16), r * 0.56, min(0.95, high * 0.6), foe) }
        let e = t + V(0, 0, 0.57)
        m.lathe(e - V(0, 0, 0.04), [SIMD2(0, 0), SIMD2(w * 1.1, 0), SIMD2(w * 1.14, 0.06), SIMD2(0, 0.06)], capped ? Kit.gold : Kit.oak, r: 0.025)
        Kit.spire(m, e, w * 1.24, spire, rows: 6, mat)
        if capped {
            m.lathe(e + V(0, 0, spire * 0.7), [SIMD2(0, 0), SIMD2(w * 0.47, 0), SIMD2(w * 0.42, 0.05), SIMD2(0.03, spire * 0.42), SIMD2(0, spire * 0.42)], Kit.gold, r: 0.03); m.ball(e + V(0, 0, spire * 1.16), 0.085, Kit.gold)
        }
    }
    /// The gate in its stone arch, with iron bands; p: on the wall, at the height of the floor.
    private static func gate(_ m: Model, _ p: V, _ w: Float, _ h: Float, _ stone: Mat) {
        m.put(p) {
            m.slab(V(0, 0.03, 0), arch(w + 0.02, h), 0.05, Kit.tone(Kit.oak, 0.4))
            m.melt(0.004) { m.slab(V(0, 0.05, 0), arch(w, h), 0.06, Kit.wood); for k in -2...2 { m.box(V(Float(k) * w * 0.4, 0.12, h / 2), V(k == 0 ? 0.014 : 0.008, 0.03, h), Kit.oak, cut: true) } }
            for z in [h * 0.2, h * 0.55] { m.box(V(0, 0.1, z), V(w * 0.97, 0.03, 0.045), Kit.iron); for k in 0..<6 { m.ball(V(w * (Float(k) - 2.5) / 2.9, 0.13, z), 0.02, Kit.tone(Kit.iron, 1.3)) } }
            for e: Float in [-1, 1] { m.put(V(e * 0.075, 0.13, h * 0.38), x: 90) { m.ring(.zero, 0.042, 0.014, Kit.iron) } }
            // Stones round it
            let side = h - w, n = 9
            for e: Float in [-1, 1] { for i in 0..<3 { m.box(V(e * (w + 0.08), 0.07, side * (Float(i) + 0.5) / 3), V(0.1 + Float(i % 2) * 0.02, 0.13, side / 6 - 0.005), Kit.tone(stone, m.luck.any(0.88, 1.05)), r: 0.035, rough: 0.006) } }
            for i in 0..<n { m.put(V(0, 0.07, side), y: -90 + 180 * (Float(i) + 0.5) / Float(n)) { let key = i == n / 2; m.box(V(0, key ? 0.03 : 0, w + (key ? 0.12 : 0.09)), V(.pi * (w + 0.1) / Float(n) / 2 - 0.004, 0.13, key ? 0.15 : 0.11), key ? Kit.gold : Kit.tone(stone, m.luck.any(0.88, 1.05)), r: 0.035) } }
        }
    }
    private static func lantern(_ m: Model, _ p: V) {
        m.ball(p, V(0.065, 0.065, 0.085), Kit.lamp); for z: Float in [-0.08, 0.08] { m.ring(p + V(0, 0, z), 0.045, 0.02, Kit.iron) }; m.rod(p + V(0, 0, 0.09), p + V(0, -0.1, 0.16), 0.018, nil, Kit.iron)
        m.lamps.append(Lamp(at: m.place(p), color: V(3.4, 1.9, 0.6), reach: 1.1))
    }
    /// A small window of its own in a roof.
    private static func dormer(_ m: Model, _ p: V, _ mat: Mat, trim: Mat) {
        m.box(p + V(0, -0.2, 0.16), V(0.2, 0.25, 0.24), plaster); window(m, p + V(0, 0.05, 0.06), 0.1, 0.27)
        gable(m, p + V(0, -0.12, 0.6), 0.32, 0.25, 0.3, rows: 2, mat, trim: trim, edge: 0.065)
    }
    private static func steps(_ m: Model, _ p: V, _ w: Float, _ high: Float, _ n: Int, _ stone: Mat) {
        for i in 0..<n { let h = high * (1 - Float(i) / Float(n)); for k in 0..<3 { m.box(p + V(w * (Float(k) - 1) * 0.667, 0.065 + Float(i) * 0.125, h / 2), V(w / 3 - 0.004, 0.075, h / 2), Kit.tone(stone, m.luck.any(0.94, 1.08)), r: 0.03, rough: 0.005) } }
    }
    /// The gable over the gate with its posts, the clan's sign and the horns; p as for the gate.
    private static func porch(_ m: Model, _ p: V, _ w: Float, eaves: Float, rise: Float, out: Float, _ mat: Mat, trim: Mat, horn: Float, _ foe: Bool) {
        for e: Float in [-1, 1] { m.box(V(p.x + e * w * 0.86, p.y + out, p.z / 2), V(0.15, 0.15, p.z / 2 + 0.03), Kit.stone, r: 0.04, rough: 0.006); m.rod(p + V(e * w * 0.86, out, 0), p + V(e * w * 0.86, out, eaves), 0.085, 0.075, Kit.wood); for z in [0.06, eaves - 0.16] { m.lathe(p + V(e * w * 0.86, out, z), [SIMD2(0, 0), SIMD2(0.11, 0), SIMD2(0.11, 0.05), SIMD2(0, 0.05)], trim) } }
        m.box(p + V(0, out, eaves), V(w * 1.02, 0.08, 0.075), Kit.wood)
        m.slab(p + V(0, out + 0.13, eaves), [SIMD2(-w, 0), SIMD2(w, 0), SIMD2(0, rise)], 0.05, Kit.cloth(foe))
        bee(m, p + V(-0.02, out + 0.21, eaves + rise * 0.3), rise * 0.4)
        gable(m, p + V(0, out - 0.38, eaves + rise + 0.05), w * 1.18, rise * 1.18, 0.55, rows: 4, mat, trim: trim)
        for e: Float in [-1, 1] { lantern(m, p + V(e * w * 0.86, out + 0.13, eaves * 0.62)) }
        horns(m, p + V(0, out + 0.22, eaves + rise + 0.17), horn)
    }
    /// An upper storey of timber and plaster with warm windows.
    private static func storey(_ m: Model, _ c: V, _ half: Float, _ high: Float, windows: Int) {
        m.box(c + V(0, 0, high / 2), V(half, half, high / 2), plaster, r: 0.02)
        for s in 0..<4 { m.put(c, z: Float(s) * 90) {
            m.rod(V(half, half, 0), V(half, half, high), 0.09, nil, Kit.oak)
            for z in [0.05, high - 0.05] { m.box(V(0, half, z), V(half, 0.05, 0.06), Kit.oak) }
            for k in 0...windows where k > 0 && k < windows { m.box(V(-half + 2 * half * Float(k) / Float(windows), half, high / 2), V(0.05, 0.045, high / 2), Kit.oak) }
            if s == 0 || s == 3 { for k in 0..<windows { window(m, V(-half + 2 * half * (Float(k) + 0.5) / Float(windows), half + 0.01, high * 0.24), 0.11, high * 0.52) } }
        } }
    }
    /// Wall by wall on the two sides one sees: the lit one with the gate (0) and the other (-90).
    private static func side(_ m: Model, _ turn: Float, _ work: () -> Void) { m.put(V(2, 2, 0), z: turn, work) }

    static func keep3(_ foe: Bool) -> Model {
        let m = Model(), c = V(2, 2, 0), f: Float = 0.5, b: Float = 1.22
        Kit.yard(m, 4)
        Kit.block(m, c, 1.58, f - 0.06, rows: 2, across: 7, Kit.dark, wide: -0.12)
        m.box(c + V(0, 0, f - 0.03), V(1.58, 1.58, 0.06), cream, r: 0.04, rough: 0.005)
        Kit.block(m, c + V(0, 0, f), b, 1.15, rows: 4, across: 5, cream)
        for s in 0..<4 { m.put(c, z: Float(s) * 90) { m.rod(V(b, b, f), V(b + 0.02, b + 0.02, 1.7), 0.12, nil, Kit.wood) } }
        side(m, 0) {
            steps(m, V(0, 1.55, 0), 0.43, f, 3, cream); gate(m, V(0, b, f), 0.4, 1.02, Kit.stone)
            porch(m, V(0, b, f), 0.69, eaves: 1.34, rise: 0.78, out: 0.5, blue, trim: deep, horn: 1.0, foe)
            banner(m, V(0.93, b + 0.05, 1.5), 0.17, 0.72, foe)
        }
        side(m, -90) {
            window(m, V(-0.88, b + 0.02, 0.92), 0.14, 0.42); window(m, V(0.35, b + 0.02, 0.92), 0.14, 0.42); banner(m, V(-0.27, b + 0.05, 1.52), 0.24, 0.9, foe); dormer(m, V(-0.27, 1.27, 1.9), blue, trim: deep)
        }
        roof(m, c + V(0, 0, 1.7), 1.58, 0.92, 0.72, rows: 4, blue, trim: deep, tip: Kit.gold)
        storey(m, c + V(0, 0, 2.32), 0.88, 0.86, windows: 3)
        roof(m, c + V(0, 0, 3.2), 1.22, 0.3, 1.05, rows: 6, blue, trim: deep, tip: Kit.gold)
        // The beacon on its deck
        Kit.block(m, c + V(0, 0, 4.17), 0.3, 0.26, rows: 1, across: 2, cream); m.box(c + V(0, 0, 4.46), V(0.42, 0.42, 0.05), Kit.gold, r: 0.035); beacon(m, c + V(0, 0, 4.51), 1.15)
        turret(m, V(0.62, 3.38, 0), 0.38, 1.75, cream, blue, spire: 1.15, capped: true, foe); turret(m, V(3.38, 0.62, 0), 0.38, 1.75, cream, blue, spire: 1.15, capped: true, foe)
        turret(m, V(0.5, 1.5, 0), 0.34, 3.1, cream, blue, spire: 1.1, capped: true, foe); turret(m, V(1.5, 0.5, 0), 0.34, 3.1, cream, blue, spire: 1.1, capped: true, foe)
        Kit.block(m, V(3.4, 3.4, 0), 0.25, 0.85, rows: 3, across: 2, cream); m.box(V(3.4, 3.4, 0.87), V(0.3, 0.3, 0.05), Kit.gold, r: 0.035); beacon(m, V(3.4, 3.4, 0.9), 0.6, Kit.iron)
        return m
    }
    static func keep2(_ foe: Bool) -> Model {
        let m = Model(), c = V(2, 2, 0), f: Float = 0.45, b: Float = 1.22
        Kit.yard(m, 4)
        Kit.block(m, c, 1.55, f, rows: 2, across: 7, Kit.dark, wide: -0.12); m.box(c + V(0, 0, f - 0.02), V(1.52, 1.52, 0.05), Kit.stone, r: 0.04, rough: 0.005)
        Kit.block(m, c + V(0, 0, f), b, 1.05, rows: 4, across: 5)
        for s in 0..<4 { m.put(c, z: Float(s) * 90) { m.rod(V(b, b, f), V(b + 0.02, b + 0.02, 1.55), 0.12, nil, Kit.wood) } }
        side(m, 0) {
            steps(m, V(0, 1.52, 0), 0.43, f, 3, Kit.stone); gate(m, V(0, b, f), 0.38, 0.94, Kit.stone)
            porch(m, V(0, b, f), 0.66, eaves: 1.24, rise: 0.72, out: 0.5, copper, trim: rib, horn: 0.88, foe)
            banner(m, V(0.93, b + 0.05, 1.38), 0.17, 0.68, foe)
        }
        side(m, -90) { window(m, V(-0.88, b + 0.02, 0.84), 0.14, 0.38); window(m, V(0.35, b + 0.02, 0.84), 0.14, 0.38); banner(m, V(-0.27, b + 0.05, 1.4), 0.23, 0.82, foe); dormer(m, V(-0.27, 1.24, 1.74), copper, trim: rib) }
        roof(m, c + V(0, 0, 1.56), 1.55, 0.88, 0.66, rows: 4, copper, trim: rib, tip: Kit.gold, old: patina)
        storey(m, c + V(0, 0, 2.12), 0.84, 0.74, windows: 3)
        roof(m, c + V(0, 0, 2.88), 1.18, 0.16, 0.95, rows: 5, copper, trim: rib, tip: Kit.gold, old: patina)
        m.box(c + V(0, 0, 3.86), V(0.26, 0.26, 0.06), Kit.pale, r: 0.035); beacon(m, c + V(0, 0, 3.9), 0.72, Kit.iron)
        turret(m, V(0.62, 3.38, 0), 0.38, 1.6, Kit.stone, copper, spire: 1.05, capped: false, foe); turret(m, V(3.38, 0.62, 0), 0.38, 1.6, Kit.stone, copper, spire: 1.05, capped: false, foe)
        return m
    }
    static func keep1(_ foe: Bool) -> Model {
        let m = Model(), c = V(2, 2, 0), f: Float = 0.4, b: Float = 1.25
        Kit.yard(m, 4)
        Kit.block(m, c, 1.5, f, rows: 2, across: 6, Kit.stone, wide: -0.12); m.box(c + V(0, 0, f - 0.02), V(1.45, 1.45, 0.05), Kit.pale, r: 0.03)
        storey(m, c + V(0, 0, f), b, 1.0, windows: 4)
        side(m, 0) {
            m.box(V(0, b, f + 0.5), V(0.6, 0.04, 0.5), plaster)
            steps(m, V(0, 1.47, 0), 0.43, f, 3, Kit.stone); gate(m, V(0, b + 0.03, f), 0.36, 0.86, Kit.stone)
            porch(m, V(0, b, f), 0.64, eaves: 1.14, rise: 0.68, out: 0.47, shingle, trim: Kit.pale, horn: 0.8, foe)
        }
        side(m, -90) { m.box(V(0, b, f + 0.5), V(0.5, 0.042, 0.5), plaster); banner(m, V(0, b + 0.07, 1.3), 0.23, 0.8, foe); dormer(m, V(0, 1.12, 1.76), shingle, trim: Kit.pale) }
        roof(m, c + V(0, 0, 1.45), 1.62, 0.2, 1.45, rows: 7, shingle, trim: Kit.pale, tip: Kit.pale)
        m.box(c + V(0, 0, 2.93), V(0.27, 0.27, 0.06), Kit.pale, r: 0.035); beacon(m, c + V(0, 0, 2.97), 0.55, Kit.iron)
        turret(m, V(3.35, 0.65, 0), 0.4, 1.7, Kit.stone, shingle, spire: 1.05, capped: false, foe)
        return m
    }
    static func keep0(_ foe: Bool) -> Model {
        let m = Model(), c = V(2, 2, 0), f: Float = 0.2, b: Float = 1.3
        Kit.yard(m, 4)
        Kit.block(m, c, 1.45, f, rows: 1, across: 6, Kit.dark)
        m.box(c + V(0, 0, 0.6), V(b - 0.05, b - 0.05, 0.42), Kit.oak)
        // Logs, their ends crossing at the corners
        for s in 0..<4 { m.put(c, z: Float(s) * 90) { for i in 0..<4 { let z = f + 0.11 + Float(i) * 0.2 + (s % 2 == 0 ? 0 : 0.05); m.rod(V(-b - 0.14, b, z), V(b + 0.14, b, z), 0.105, nil, Kit.tone(i % 2 == 0 ? Kit.wood : Kit.pale, m.luck.any(0.9, 1.05))) } } }
        side(m, 0) {
            steps(m, V(0, 1.42, 0), 0.38, f, 2, Kit.stone); gate(m, V(0, b + 0.08, f), 0.32, 0.74, Kit.stone)
            porch(m, V(0, b, f), 0.55, eaves: 1.0, rise: 0.58, out: 0.45, thatch, trim: Kit.oak, horn: 0.75, foe)
            window(m, V(-0.95, b + 0.1, 0.45), 0.12, 0.3); window(m, V(0.95, b + 0.1, 0.45), 0.12, 0.3)
        }
        side(m, -90) { window(m, V(-0.8, b + 0.1, 0.45), 0.12, 0.3); window(m, V(0.8, b + 0.1, 0.45), 0.12, 0.3); banner(m, V(0, b + 0.12, 0.98), 0.2, 0.66, foe) }
        roof(m, c + V(0, 0, 1.1), 1.66, 0.3, 1.05, rows: 4, thatch, trim: Kit.oak, tip: Kit.oak, thick: 0.065, wide: 0.115, flare: 1.1)
        m.lathe(c + V(0, 0, 2.12), [SIMD2(0, 0), SIMD2(0.42, 0), SIMD2(0.3, 0.16), SIMD2(0, 0.2)], thatch, r: 0.05, rough: 0.02)
        beacon(m, c + V(0, 0, 2.3), 0.5, Kit.iron)
        return m
    }
}
