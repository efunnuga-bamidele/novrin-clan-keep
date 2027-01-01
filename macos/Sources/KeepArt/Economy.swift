import Foundation
import simd

/// The Keep, the camp, and where stone, honey and troops come from.
enum Economy {
    static var all: [Look] {
        [Look("hive3", squares: 2, up: 60, model: hive)]
            + [(keep0, 90), (keep1, 120), (keep2, 145), (keep3, 190)].enumerated().flatMap { t, k in [Look("keep\(t)", squares: 4, up: k.1) { k.0(false) }, Look("keep\(t).foe", squares: 4, up: k.1) { k.0(true) }] }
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
