import Foundation
import simd

/// Fields, trees, animals in their pens, and who makes food out of it.
enum Food {
    static var all: [Look] {
        func set(_ kind: String, _ n: Int, _ up: [Int], _ model: @escaping (Int) -> Model) -> [Look] { up.enumerated().map { t, u in Look("\(kind)\(t)", squares: n, up: u) { model(t) } } }
        let young = (0..<4).flatMap { t in [("young", 0), ("half", 1)].map { name, step in Look("farm\(t).\(name)", squares: 3, up: 90) { farm(t, step) } } }
        return set("farm", 3, [90, 90, 90, 90]) { farm($0, 2) } + young + set("orchard", 3, [80, 80, 80, 80], orchard) + more
    }

    // MARK: What the farms are built with: clay and thatch, field stone and tiles, brick and painted iron, white walls with teal and gold

    static let thatch = Mat(color: rgb(0xDDA640), stuff: .straw), tile = Mat(color: rgb(0xDC6838), stuff: .stone, shine: 0.3), blue = Mat(color: rgb(0x2F6E9E), stuff: .metal, shine: 0.35), teal = Mat(color: rgb(0x17A698), stuff: .metal, shine: 0.4)
    static let clay = Mat(color: rgb(0xE0B57C), stuff: .stone, shine: 0.03), brick = Mat(color: rgb(0xC4583C), stuff: .stone, shine: 0.08), white = Mat(color: rgb(0xF7F1E4), stuff: .gloss, shine: 0.25), cream = Mat(color: rgb(0xF3E6CA), stuff: .stone, shine: 0.15)
    static let pane = Mat(color: rgb(0xFFB93E), stuff: .glow), glass = Mat(color: rgb(0x6DBFD2), stuff: .gloss, shine: 0.9), dusk = Mat(color: rgb(0x3A241B), stuff: .plain, shine: 0), red = Mat(color: rgb(0xD23F2E), stuff: .gloss, shine: 0.5), rubber = Mat(color: rgb(0x34323A), stuff: .plain, shine: 0.2), steel = Mat(color: rgb(0xB9C4CC), stuff: .metal, shine: 0.55)
    static let soil = Mat(color: rgb(0x8A5A35), stuff: .earth, shine: 0), lawn = Mat(color: rgb(0x86B944), stuff: .leaf, shine: 0, isGreen: true), sand = Mat(color: rgb(0xE3C48A), stuff: .earth, shine: 0)
    static func wall(_ t: Int) -> Mat { [clay, Defences.field, brick, white][t] }
    static func stone(_ t: Int) -> Mat { [Kit.dark, Kit.stone, cream, Kit.tone(cream, 1.02)][t] }
    static func roof(_ t: Int) -> Mat { [thatch, tile, blue, teal][t] }
    static func post(_ t: Int) -> Mat { [Defences.bark, Kit.wood, cream, white][t] }
    static func trim(_ t: Int) -> Mat { [Kit.oak, Kit.oak, cream, Kit.gold][t] }
    static func band(_ t: Int) -> Mat { [Kit.rope, Kit.iron, Defences.brass, Kit.gold][t] }
    static func plank(_ t: Int) -> Mat { [Kit.wood, Kit.tone(Kit.wood, 1.1), Mat(color: rgb(0x2F7F6A), stuff: .wood, shine: 0.25), teal][t] }

    /// Work on a wall that looks to +x or +y; y points out of it, x along it.
    static func onX(_ m: Model, _ p: V, _ work: () -> Void) { m.put(p, z: -90, work) }
    static func onY(_ m: Model, _ p: V, _ work: () -> Void) { m.put(p, work) }

    /// Stones or bricks in rows round a block.
    static func masonry(_ m: Model, _ c: V, _ hx: Float, _ hy: Float, _ high: Float, rows: Int, _ mat: Mat, wide: Float = 0.26, joint: Mat = Kit.mortar) {
        m.box(c + V(0, 0, high / 2), V(hx * 0.98, hy * 0.98, high / 2), joint, r: 0.02)
        let h = high / Float(rows)
        // Only the two sides toward the viewer are ever seen
        for r in 0..<rows { for isX in [false, true] {
            let a = isX ? hy : hx, b = isX ? hx : hy
            m.put(c + V(0, 0, h * (Float(r) + 0.5)), z: isX ? -90 : 0) {
                let n = max(1, Int((2 * a / wide).rounded())), w = 2 * a / Float(n)
                var x = -a, left = r % 2 == 0 || n == 1 ? w : w / 2
                while x < a - 0.01 { left = min(left, a - x); m.box(V(x + left / 2, b - 0.02, 0), V(left / 2 - 0.006, 0.035 + m.luck.any(0.003, 0.016), h / 2 - 0.006), Kit.tone(mat, m.luck.any(0.84, 1.12)), r: 0.025, rough: 0.005); x += left; left = w }
            }
        } }
    }
    /// A roof with two slopes; p: the middle of its ridge, which runs along y. Straw, tiles, or iron with ribs.
    static func gable(_ m: Model, _ p: V, _ w: Float, _ rise: Float, _ long: Float, _ t: Int, _ mat: Mat? = nil) {
        let mat = mat ?? roof(t), slope = (w * w + rise * rise).squareRoot(), lean = atan2(rise, w) * 180 / .pi
        for s in 0..<2 { m.put(p, z: Float(s) * 180) { m.put(.zero, y: lean) {
            m.box(V(slope / 2, 0, 0), V(slope / 2, long, 0.03), Kit.tone(mat, t < 2 ? 0.5 : 0.95))
            if t == 0 {
                let rows = max(3, Int(slope / 0.2)), n = Int(2 * long / 0.078), d = slope / Float(rows), e = 2 * long / Float(n)
                for i in (0..<rows).reversed() { for k in 0..<n { let y = -long + e * (Float(k) + 0.5) + m.luck.any(-0.012, 0.012); m.rod(V(d * Float(i), y, 0.035), V(d * (Float(i) + 1.15) + m.luck.any(-0.03, 0.05), y + m.luck.any(-0.01, 0.01), 0.075), 0.036, 0.046, Kit.tone(mat, m.luck.any(0.8, 1.16))) } }
            } else if t == 1 {
                let rows = max(3, Int(slope / 0.14)), n = max(3, Int(2 * long / 0.17)), d = slope / Float(rows), e = 2 * long / Float(n)
                for i in 0..<rows { for k in 0..<n { m.put(V(d * (Float(i) + 0.5), -long + e * (Float(k) + 0.5), 0.05), y: -6) { m.box(.zero, V(d * 0.68, e / 2 - 0.003, 0.032), Kit.tone(mat, m.luck.any(0.8, 1.15)), r: 0.03) } } }
            } else {
                let n = max(3, Int(2 * long / (t == 2 ? 0.14 : 0.24)))
                for k in 0...n { m.rod(V(0, -long + 2 * long * Float(k) / Float(n), 0.03), V(slope + 0.01, -long + 2 * long * Float(k) / Float(n), 0.03), t == 2 ? 0.028 : 0.022, nil, Kit.tone(mat, t == 2 ? 1.1 : 1.15)) }
                m.rod(V(slope + 0.01, -long, 0), V(slope + 0.01, long, 0), 0.04, nil, trim(t))
            }
            for e in [-long, long] { m.box(V(slope / 2 + 0.01, e, 0), V(slope / 2 + 0.04, 0.035, 0.065), t == 0 ? Kit.wood : trim(t), r: 0.025) }
        } } }
        m.rod(p + V(0, -long - 0.03, 0.06), p + V(0, long + 0.03, 0.06), t == 0 ? 0.065 : 0.05, nil, t == 0 ? Kit.tone(thatch, 0.85) : t == 1 ? Kit.tone(tile, 0.8) : trim(t))
        if t == 0 { for e in [-0.7, 0, 0.7] as [Float] { m.put(p + V(0, e * long, 0.06), x: 90) { m.ring(.zero, 0.07, 0.02, Kit.rope) } } }
        if t == 3 { for e in [-long - 0.03, long + 0.03] { m.ball(p + V(0, e, 0.06), 0.07, Kit.gold) } }
    }
    /// A house on a foot of stone; its ridge runs along x or along y.
    static func house(_ m: Model, _ p: V, _ hx: Float, _ hy: Float, _ high: Float, _ rise: Float, _ t: Int, alongX: Bool, over: Float = 0.13, _ mat: Mat? = nil, top: Mat? = nil) {
        let mat = mat ?? wall(t), foot: Float = 0.1, c = p + V(0, 0, foot), h = high - foot
        masonry(m, p, hx + 0.05, hy + 0.05, foot, rows: 1, stone(t), wide: 0.3)
        switch t {
        case 0:
            m.box(c + V(0, 0, h / 2), V(hx, hy, h / 2), mat, r: 0.04, rough: 0.02)
            for (x, y) in [(hx, hy), (-hx, hy), (hx, -hy)] { m.rod(p + V(x, y, 0.02), p + V(x, y, high + 0.02), 0.055, 0.05, Defences.bark) }
            m.rod(p + V(-hx, hy, high - 0.03), p + V(hx, hy, high - 0.03), 0.045, nil, Defences.bark); m.rod(p + V(hx, -hy, high - 0.03), p + V(hx, hy, high - 0.03), 0.045, nil, Defences.bark)
        case 1, 2:
            masonry(m, c, hx, hy, h, rows: max(2, Int(h / (t == 1 ? 0.15 : 0.1))), mat, wide: t == 1 ? 0.27 : 0.2, joint: t == 1 ? Kit.mortar : Kit.tone(cream, 0.8))
            for (x, y) in [(hx, hy), (-hx, hy), (hx, -hy)] { m.box(c + V(x, y, h / 2), V(0.06, 0.06, h / 2), t == 1 ? Kit.wood : cream, r: 0.025) }
        default:
            m.box(c + V(0, 0, h / 2), V(hx, hy, h / 2), mat, r: 0.03); m.box(c + V(0, 0, 0.03), V(hx + 0.02, hy + 0.02, 0.03), Kit.gold, r: 0.015)
            for (x, y) in [(hx, hy), (-hx, hy), (hx, -hy)] { m.box(c + V(x, y, h / 2), V(0.045, 0.045, h / 2), mat, r: 0.03) }
        }
        let w = alongX ? hy : hx, l = alongX ? hx : hy
        m.put(p + V(0, 0, high), z: alongX ? 90 : 0) {
            m.slab(.zero, [SIMD2(-w, -0.02), SIMD2(w, -0.02), SIMD2(0, rise - 0.02)], l, t == 1 ? Kit.tone(Kit.pale, 0.95) : t == 2 ? red2 : mat)
            let k = 1 + over / w
            gable(m, V(0, 0, rise + 0.02), w * k, rise * k, l + over, t, top)
        }
    }
    private static let red2 = Kit.tone(cream, 0.97)

    // Here and below: y points out of the wall, p is the middle of the sill
    static func arch(_ w: Float, _ h: Float) -> [SIMD2<Float>] { [SIMD2(-w, 0), SIMD2(w, 0)] + (0...8).map { let a = Float($0) / 8 * .pi; return SIMD2(w * cos(a), h - w + w * sin(a)) } }
    static func outline(_ w: Float, _ h: Float, _ t: Int) -> [SIMD2<Float>] { t < 2 ? arch(w, h) : [SIMD2(-w, 0), SIMD2(w, 0), SIMD2(w, h), SIMD2(-w, h)] }
    static func window(_ m: Model, _ p: V, _ w: Float, _ h: Float, _ t: Int) {
        let f = t == 2 ? cream : t == 3 ? Kit.gold : Kit.oak
        m.slab(p - V(0, 0, 0.045), outline(w + 0.045, h + 0.09, t), 0.05, f); m.slab(p, outline(w, h, t), 0.062, pane)
        m.box(p + V(0, 0.06, h / 2), V(0.012, 0.014, h / 2), f); if t < 3 { m.box(p + V(0, 0.06, h * 0.5), V(w, 0.014, 0.012), f) }
        m.box(p + V(0, 0.05, -0.05), V(w + 0.08, 0.06, 0.025), t == 3 ? Kit.gold : t == 0 ? Kit.pale : stone(t))
    }
    static func door(_ m: Model, _ p: V, _ w: Float, _ h: Float, _ t: Int, _ mat: Mat? = nil) {
        let mat = mat ?? plank(t)
        m.slab(p, outline(w + 0.06, h + 0.06, t), 0.06, trim(t), r: 0.02); m.slab(p + V(0, 0.01, 0), outline(w, h, t), 0.07, Kit.tone(mat, 0.75))
        let n = max(2, Int(w * 2 / 0.1)), e = 2 * w / Float(n)
        for k in 0..<n { let x = -w + e * (Float(k) + 0.5), top = t < 2 ? h - w + (max(0, w * w - x * x)).squareRoot() - 0.01 : h; m.box(p + V(x, 0.075, top / 2), V(e / 2 - 0.006, 0.02, top / 2), Kit.tone(mat, m.luck.any(0.9, 1.1)), r: 0.012) }
        for z in [0.22, 0.68] as [Float] { m.box(p + V(0, 0.1, h * z), V(w * 0.92, 0.012, 0.025), band(t), r: 0.01) }
        m.ball(p + V(w * 0.65, 0.12, h * 0.45), 0.032, t == 0 ? Kit.iron : Kit.gold)
    }
    /// A wide double door with crossed boards, as barns have.
    static func barnDoor(_ m: Model, _ p: V, _ w: Float, _ h: Float, _ t: Int, _ mat: Mat? = nil) {
        let mat = mat ?? plank(t), f = t < 2 ? Kit.pale : t == 2 ? cream : Kit.gold
        m.box(p + V(0, 0.02, h / 2), V(w + 0.06, 0.05, h / 2 + 0.05), trim(t), r: 0.02)
        for s in [-1, 1] as [Float] {
            let c = p + V(s * w / 2, 0.07, h / 2), a = w / 2 - 0.012, b = h / 2
            let n = max(2, Int(w / 0.1)); for k in 0..<n { m.box(c + V(-a + 2 * a * (Float(k) + 0.5) / Float(n), 0, 0), V(a / Float(n) - 0.004, 0.02, b), Kit.tone(mat, m.luck.any(0.9, 1.1)), r: 0.01) }
            for z in [-b + 0.035, b - 0.035] { m.box(c + V(0, 0.025, z), V(a, 0.016, 0.035), f, r: 0.01) }
            for x in [-a + 0.03, a - 0.03] { m.box(c + V(x, 0.025, 0), V(0.03, 0.016, b), f, r: 0.01) }
            m.rod(c + V(-a * s * 0.9, 0.025, -b * 0.88), c + V(a * s * 0.9, 0.025, b * 0.88), 0.026, nil, f)
        }
    }

    // MARK: Things that stand about

    /// A fence from a to b: stakes and woven rods, rails, painted boards, white posts with steel rails.
    static func fence(_ m: Model, _ a: V, _ b: V, _ t: Int, _ h: Float = 0.34) {
        let l = simd_length(b - a), n = max(1, Int((l / [0.34, 0.42, 0.42, 0.55][t]).rounded())), d = b - a
        let lean: Float = t == 0 ? 0.025 : 0
        for k in 0...n {
            let p = a + d * Float(k) / Float(n), o = V(m.luck.any(-lean, lean), m.luck.any(-lean, lean), m.luck.any(-lean, lean) * 1.5)
            switch t {
            case 0: m.rod(p, p + V(0, 0, h + 0.04) + o, 0.048, 0.04, Kit.tone(Defences.bark, m.luck.any(0.9, 1.15))); m.ball(p + V(0, 0, h + 0.07) + o, V(0.034, 0.034, 0.016), Kit.pale)
            case 1: m.box(p + V(0, 0, h / 2), V(0.05, 0.05, h / 2 + 0.02), Kit.wood, r: 0.02); m.ball(p + V(0, 0, 0.03), V(0.09, 0.09, 0.06), Kit.stone, rough: 0.015)
            case 2: m.box(p + V(0, 0, h / 2), V(0.05, 0.05, h / 2 + 0.03), cream, r: 0.018); m.ball(p + V(0, 0, h + 0.06), 0.05, Defences.brass)
            default: m.rod(p, p + V(0, 0, h + 0.02), 0.048, nil, white); m.ball(p + V(0, 0, h + 0.05), 0.055, Kit.gold)
            }
        }
        let side = simd_normalize(V(-d.y, d.x, 0))
        switch t {
        case 0:
            for j in 0..<3 { let z = h * (0.28 + Float(j) * 0.28); for k in 0..<n { let p = a + d * Float(k) / Float(n), q = a + d * Float(k + 1) / Float(n), s: Float = (k + j) % 2 == 0 ? 0.045 : -0.045; m.rod(p + side * s + V(0, 0, z), q - side * s + V(0, 0, z + m.luck.any(-0.015, 0.015)), 0.028, nil, Kit.tone(Kit.pale, m.luck.any(0.8, 1.05))) } }
        case 1, 2: for z in [0.42, 0.82] as [Float] { Defences.along(m, a + V(0, 0, h * z), b + V(0, 0, h * z)) { l in m.box(V(0, 0, l / 2), V(0.04, 0.024, l / 2), t == 1 ? Kit.tone(Kit.pale, 0.95) : cream, r: 0.014) } }
        default: for z in [0.4, 0.68, 0.95] as [Float] { m.rod(a + V(0, 0, h * z), b + V(0, 0, h * z), 0.02, nil, z > 0.9 ? white : steel) }
        }
    }
    /// A fence round a pen on n squares with a gate in its near left side.
    static func pen(_ m: Model, _ n: Float, _ t: Int, _ h: Float = 0.3) {
        let a: Float = 0.16, b = n - 0.16, g = n * 0.5, w: Float = 0.26
        fence(m, V(a, a, 0), V(b, a, 0), t, h); fence(m, V(a, a, 0), V(a, b, 0), t, h); fence(m, V(b, a, 0), V(b, b, 0), t, h)
        fence(m, V(a, b, 0), V(g - w, b, 0), t, h); fence(m, V(g + w, b, 0), V(b, b, 0), t, h)
        for x in [g - w, g + w] { m.rod(V(x, b, 0), V(x, b, h + 0.16), 0.055, nil, t == 0 ? Defences.bark : post(t)); m.ball(V(x, b, h + 0.19), 0.065, t == 0 ? Kit.pale : band(t)) }
        let f = plank(t)
        for z in [0.06, h * 0.98] { m.box(V(g, b, z + 0.03), V(w - 0.07, 0.025, 0.032), f, r: 0.012) }
        for e in [-1, 1] as [Float] { m.box(V(g + e * (w - 0.09), b, h * 0.55), V(0.028, 0.025, h * 0.48), f, r: 0.012) }
        m.rod(V(g - w + 0.09, b + 0.02, 0.1), V(g + w - 0.09, b + 0.02, h * 0.96), 0.026, nil, f)
    }
    /// Loose straw on the ground.
    static func litter(_ m: Model, _ p: V, _ r: Float, _ n: Int) { for _ in 0..<n { let a = m.luck.any(0, 6.28), q = m.luck.any(0, 1).squareRoot() * r, b = m.luck.any(0, 6.28), c = p + V(cos(a) * q, sin(a) * q, 0.055); m.rod(c, c + V(cos(b), sin(b), m.luck.any(0, 0.2)) * m.luck.any(0.07, 0.13), 0.013, 0.01, Kit.tone(Kit.straw, m.luck.any(0.9, 1.15))) } }
    static func bale(_ m: Model, _ p: V, turn: Float, _ s: Float = 1) { m.put(p, z: turn, scale: s) { m.box(V(0, 0, 0.13), V(0.2, 0.13, 0.13), Kit.tone(Kit.straw, m.luck.any(0.95, 1.1)), r: 0.04, rough: 0.02); for x in [-0.09, 0.09] as [Float] { m.box(V(x, 0, 0.13), V(0.014, 0.137, 0.137), Kit.oak, r: 0.01) } } }
    static func roundBale(_ m: Model, _ p: V, turn: Float, _ r: Float = 0.24) { m.put(p + V(0, 0, r), z: turn, x: 90) { m.lathe(.zero, [SIMD2(0, -r * 0.8), SIMD2(r, -r * 0.8), SIMD2(r, r * 0.8), SIMD2(0, r * 0.8)], Kit.straw, r: 0.03, rough: 0.02); for e in [-1, 1] as [Float] { for k in 1..<4 { m.ring(V(0, 0, e * (r * 0.8 + 0.02)), r * Float(k) * 0.27, 0.018, Kit.tone(Kit.straw, 0.82)) } } } }
    static func haystack(_ m: Model, _ p: V, _ r: Float, _ high: Float) {
        m.lathe(p, [SIMD2(0, 0), SIMD2(r * 0.9, 0), SIMD2(r * 0.85, high * 0.5), SIMD2(0, high * 0.95)], Kit.tone(Kit.straw, 0.75), r: 0.04)
        for i in 0..<5 { let f = Float(i) / 5, q = r * (1 - f * f * 0.9), n = Int(q * 46); for k in 0..<n { let a = (Float(k) + m.luck.any(-0.3, 0.3)) * 6.283 / Float(n), d = V(cos(a), sin(a), 0); if d.x + d.y < -0.7 { continue }; m.rod(p + d * (q + 0.02) + V(0, 0, f * high + m.luck.any(0, 0.05)), p + d * q * 0.72 + V(0, 0, (f + 0.27) * high), 0.04, 0.028, Kit.tone(Kit.straw, m.luck.any(0.82, 1.16))) } }
        m.ball(p + V(0, 0, high), V(0.1, 0.1, 0.07), Kit.straw)
    }
    /// A round basket; its load is added by `work` at its brim.
    static func basket(_ m: Model, _ p: V, _ r: Float, _ work: () -> Void = {}) {
        m.lathe(p, [SIMD2(0, 0), SIMD2(r * 0.75, 0), SIMD2(r, r * 1.05), SIMD2(0, r * 1.05)], Kit.tone(Kit.pale, 0.9), r: 0.015)
        for i in 0..<4 { let f = (Float(i) + 0.4) / 4; m.ring(p + V(0, 0, f * r * 1.05), r * (0.76 + 0.25 * f), 0.024, Kit.tone(Kit.pale, i % 2 == 0 ? 0.8 : 1.05)) }
        m.ring(p + V(0, 0, r * 1.07), r * 1.01, 0.03, Kit.wood); m.put(p + V(0, 0, r), work)
    }
    /// An open box of boards.
    static func crate(_ m: Model, _ p: V, turn: Float, _ h: V, _ t: Int, _ work: () -> Void = {}) {
        let k = t == 3 ? white : t == 2 ? plank(2) : Kit.pale
        m.put(p, z: turn) {
            m.box(V(0, 0, h.z), V(h.x * 0.93, h.y * 0.93, h.z * 0.9), Kit.tone(k, 0.6))
            for z in [0.5, 1.5] as [Float] { for e in [-1, 1] as [Float] { m.box(V(0, e * h.y, h.z * z), V(h.x, 0.016, h.z * 0.44), Kit.tone(k, m.luck.any(0.92, 1.08)), r: 0.01); m.box(V(e * h.x, 0, h.z * z), V(0.016, h.y, h.z * 0.44), Kit.tone(k, m.luck.any(0.92, 1.08)), r: 0.01) } }
            for x in [-1, 1] as [Float] { for y in [-1, 1] as [Float] { m.box(V(x * h.x, y * h.y, h.z), V(0.026, 0.026, h.z * 1.05), t == 3 ? Kit.gold : Kit.tone(k, 0.8), r: 0.01) } }
            m.put(V(0, 0, h.z * 1.9), work)
        }
    }
    static func fruit(_ m: Model, _ p: V, _ r: Float, _ i: Int) { m.ball(p, r, [Mat(color: rgb(0xE23024), stuff: .gloss, shine: 0.45), Mat(color: rgb(0xFFC928), stuff: .gloss, shine: 0.4), Mat(color: rgb(0xF0552A), stuff: .gloss, shine: 0.45)][i % 3]) }
    /// A heap of round fruit in a circle of radius r.
    static func heap(_ m: Model, _ r: Float, _ s: Float, _ i: Int) {
        for k in 0..<7 { let a = Float(k) * 0.898; fruit(m, V(cos(a), sin(a), 0) * (r - s * 0.8), s, k % 3 == 2 ? i + 2 : i) }
        for k in 0..<3 { let a = Float(k) * 2.1 + 0.6; fruit(m, V(cos(a) * r * 0.35, sin(a) * r * 0.35, s * 1.1), s, i) }
    }
    static func wheel(_ m: Model, _ p: V, _ r: Float, _ wood: Mat, _ rim: Mat, spokes: Int = 6) { m.put(p, x: 90) { m.ring(.zero, r, 0.036, wood); m.ring(.zero, r + 0.022, 0.026, rim); for k in 0..<spokes { let a = Float(k) * 2 * .pi / Float(spokes); m.rod(.zero, V(cos(a), sin(a), 0) * r, 0.022, nil, wood) }; m.ball(.zero, V(0.055, 0.055, 0.06), rim) } }
    /// A cart along x with its load.
    static func cart(_ m: Model, _ p: V, turn: Float, _ t: Int, _ load: () -> Void) {
        m.put(p, z: turn) {
            m.box(V(0, 0, 0.25), V(0.36, 0.22, 0.03), Kit.pale); m.box(V(-0.35, 0, 0.34), V(0.028, 0.22, 0.09), plank(t)); m.box(V(0.35, 0, 0.34), V(0.028, 0.22, 0.09), plank(t))
            for e: Float in [-1, 1] { m.box(V(0, e * 0.22, 0.34), V(0.37, 0.028, 0.09), plank(t)); m.rod(V(0.3, e * 0.17, 0.25), V(0.7, e * 0.13, 0.1), 0.032, 0.028, Kit.oak); wheel(m, V(-0.04, e * 0.29, 0.2), 0.17, t < 2 ? Kit.oak : trim(t), band(t)) }
            m.put(V(0, 0, 0.28), load)
        }
    }
    /// A ladder from a to b; `side` points along its rungs.
    static func ladder(_ m: Model, _ a: V, _ b: V, side: V, _ n: Int, _ mat: Mat) { for s in [-1, 1] as [Float] { m.rod(a + side * s, b + side * s * 0.8, 0.03, nil, mat) }; for k in 0..<n { let p = a + (b - a) * (Float(k) + 0.7) / Float(n); m.rod(p - side, p + side, 0.022, nil, Kit.tone(mat, 1.1)) } }

    // MARK: The field

    /// Rows that ripen: 0 sprouts, 1 knee-high, 2 golden.
    private static func crop(_ m: Model, _ step: Int, x0: Float, x1: Float, _ ys: [Float]) {
        let low = rgb(0xEBA428), high = rgb(0xFFD95C)
        for y in ys {
            m.rod(V(x0, y, 0.0), V(x1, y, 0.0), 0.13, nil, Kit.tone(soil, m.luck.any(0.95, 1.1)))
            let n = Int((x1 - x0) / [0.19, 0.095, 0.082][step])
            for k in 0...n {
                let x = x0 + (x1 - x0) * Float(k) / Float(n)
                switch step {
                case 0:
                    let p = V(x + m.luck.any(-0.02, 0.02), y + m.luck.any(-0.02, 0.02), 0.11), g = Mat(color: simd_mix(rgb(0x6DB02C), rgb(0xA6DC4C), V(repeating: m.luck.next())), stuff: .plain, shine: 0.1)
                    let turn = m.luck.any(0, 90)
                    m.put(p, z: turn) { m.melt(0.01) { for s in [-1, 1] as [Float] { m.rod(.zero, V(s * 0.04, 0, 0.08), 0.018, 0.03, g); m.rod(V(s * 0.04, 0, 0.08), V(s * 0.11, 0, 0.115), 0.032, 0.008, g) } } }
                case 1:
                    for s in [-1, 0, 1] as [Float] {
                        let p = V(x + m.luck.any(-0.02, 0.02), y + s * 0.05, 0.08), g = Mat(color: simd_mix(rgb(0x3F8F26), rgb(0x9BD040), V(repeating: m.luck.next())), stuff: .plain, shine: 0.08), h = m.luck.any(0.17, 0.25), o = V(m.luck.any(-0.05, 0.05), s * 0.05 + m.luck.any(-0.02, 0.02), 0)
                        m.melt(0.01) { m.rod(p, p + o * 0.6 + V(0, 0, h * 0.7), 0.026, 0.022, g); m.rod(p + o * 0.6 + V(0, 0, h * 0.7), p + o * 1.7 + V(0, 0, h), 0.022, 0.005, g) }
                    }
                default:
                    for s in [-1, 0, 1] as [Float] {
                        let p = V(x + m.luck.any(-0.025, 0.025), y + s * 0.055, 0.08), h = m.luck.any(0.22, 0.28) + (s == 0 ? 0.04 : 0), o = V(m.luck.any(-0.03, 0.05), s * 0.045 + m.luck.any(-0.02, 0.02), 0), f = m.luck.next()
                        let ear = Mat(color: simd_mix(low, high, V(repeating: f)), stuff: .straw, shine: 0.15), top = p + o + V(0, 0, h)
                        m.rod(p, top, 0.02, 0.016, Mat(color: rgb(0xC9A23A), stuff: .straw)); m.melt(0.012) { m.rod(top - V(0, 0, 0.03), top + o * 0.5 + V(0, 0, 0.11), 0.045, 0.026, ear); m.rod(top + o * 0.5 + V(0, 0, 0.11), top + o + V(0, 0, 0.17), 0.012, 0.004, ear) }
                    }
                }
            }
        }
    }
    private static func scarecrow(_ m: Model, _ p: V, _ t: Int) {
        let coat = [Mat(color: rgb(0x9A5B3C), stuff: .cloth), Mat(color: rgb(0x3F78B5), stuff: .cloth), Mat(color: rgb(0xC43B30), stuff: .plaid), Mat(color: rgb(0x17A698), stuff: .cloth)][t]
        m.put(p, z: -45) {
            m.rod(.zero, V(0, 0, 0.95), 0.04, nil, Kit.oak); m.rod(V(-0.36, 0, 0.72), V(0.36, 0, 0.72), 0.032, nil, Kit.oak)
            m.melt(0.05) { m.rod(V(0, 0, 0.44), V(0, 0, 0.72), 0.15, 0.1, coat); for s in [-1, 1] as [Float] { m.rod(V(0, 0, 0.72), V(s * 0.28, 0, 0.72), 0.085, 0.075, coat) } }
            for s in [-1, 1] as [Float] { for k in 0..<4 { m.rod(V(s * 0.3, 0, 0.72), V(s * 0.43, Float(k - 1) * 0.03, 0.66 + Float(k) * 0.04), 0.018, 0.01, Kit.straw) } }
            for k in 0..<7 { let a = Float(k) * 0.9; m.rod(V(cos(a) * 0.1, sin(a) * 0.1, 0.36), V(cos(a) * 0.17, sin(a) * 0.17, 0.24), 0.022, 0.01, Kit.straw) }
            m.rod(V(-0.13, 0, 0.47), V(0.13, 0, 0.47), 0.05, nil, Kit.rope)
            m.ball(V(0, 0, 0.95), V(0.14, 0.13, 0.14), Kit.tone(Kit.rope, 1.1)); for s in [-1, 1] as [Float] { m.ball(V(s * 0.05, 0.125, 0.97), 0.022, dusk) }; m.rod(V(0, 0.12, 0.93), V(0, 0.2, 0.92), 0.028, 0.008, Mat(color: rgb(0xF07A2A)))
            m.put(V(0, 0, 1.04), y: 8) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.25, -0.02), SIMD2(0.25, 0.01), SIMD2(0.12, 0.04), SIMD2(0.07, 0.2), SIMD2(0, 0.22)], t < 2 ? thatch : Kit.straw, r: 0.02, rough: 0.01); m.ring(V(0, 0, 0.05), 0.115, 0.025, t == 3 ? Kit.gold : red) }
        }
    }
    /// A plough as an ox pulls it, along x.
    private static func plough(_ m: Model, _ p: V, turn: Float) {
        m.put(p, z: turn, scale: 1.1) {
            m.rod(V(-0.1, 0, 0.2), V(0.72, 0, 0.3), 0.045, 0.035, Kit.wood); m.rod(V(-0.1, 0, 0.24), V(0.05, 0, 0.05), 0.045, nil, Kit.oak)
            for s in [-1, 1] as [Float] { m.rod(V(0, s * 0.04, 0.16), V(-0.34, s * 0.14, 0.46), 0.035, 0.03, Kit.pale); m.rod(V(-0.34, s * 0.14, 0.46), V(-0.44, s * 0.14, 0.46), 0.036, nil, Kit.oak) }
            m.put(V(0.06, 0, 0.1), z: 20) { m.slab(.zero, [SIMD2(0.24, -0.09), SIMD2(0.1, 0.13), SIMD2(-0.16, 0.12), SIMD2(-0.12, -0.08)], 0.03, Kit.tone(steel, 0.85)) }
            m.rod(V(0.68, -0.28, 0.33), V(0.68, 0.28, 0.33), 0.045, nil, Kit.wood); wheel(m, V(0.46, 0.06, 0.13), 0.11, Kit.oak, Kit.iron)
            for s in [-1, 1] as [Float] { m.put(V(0.72, s * 0.17, 0.26), y: 90) { m.ring(.zero, 0.09, 0.02, Kit.rope) } }
        }
    }
    static func tractor(_ m: Model, _ p: V, turn: Float, _ t: Int, _ s: Float = 1) {
        let k = t == 3 ? teal : red, hub = t == 3 ? Kit.gold : Mat(color: rgb(0xFFD04A), stuff: .gloss, shine: 0.4)
        m.put(p, z: turn, scale: s) {
            func tire(_ x: Float, _ y: Float, _ r: Float) { let e: Float = y < 0 ? -1 : 1; m.put(V(x, y, r), x: 90) {
                m.lathe(.zero, [SIMD2(0, -0.07), SIMD2(r, -0.07), SIMD2(r, 0.07), SIMD2(0, 0.07)], rubber, r: 0.03); for i in 0..<12 { m.put(.zero, z: Float(i) * 30) { m.box(V(r + 0.015, 0, 0), V(0.02, 0.02, 0.07), rubber, r: 0.01) } }
                m.lathe(V(0, 0, -e * 0.08), [SIMD2(0, -0.02), SIMD2(r * 0.58, -0.02), SIMD2(r * 0.58, 0.02), SIMD2(0, 0.02)], hub, r: 0.015); m.ball(V(0, 0, -e * 0.11), 0.04, k) } }
            for y in [-0.24, 0.24] as [Float] { tire(-0.22, y, 0.24); tire(0.32, y * 0.92, 0.145) }
            m.melt(0.03) { m.box(V(0.2, 0, 0.36), V(0.27, 0.125, 0.12), k, r: 0.06); m.box(V(-0.2, 0, 0.32), V(0.2, 0.14, 0.09), k, r: 0.05) }
            for y in [-0.24, 0.24] as [Float] { m.put(V(-0.22, y, 0.26), x: 90) { m.melt(0.01) { for i in 1..<7 { let a = Float(i) * .pi / 8 + 0.1, b = Float(i + 1) * .pi / 8 + 0.1; m.rod(V(cos(a), sin(a), 0) * 0.3, V(cos(b), sin(b), 0) * 0.3, 0.045, nil, k) } } } }
            m.box(V(0.475, 0, 0.35), V(0.014, 0.09, 0.08), Kit.iron, r: 0.01); for y in [-0.075, 0.075] as [Float] { m.ball(V(0.48, y, 0.43), 0.035, pane) }
            m.rod(V(0.27, 0.05, 0.45), V(0.27, 0.05, 0.68), 0.025, nil, Kit.iron); m.ball(V(0.27, 0.05, 0.69), V(0.035, 0.035, 0.02), Kit.iron)
            m.box(V(-0.24, 0, 0.45), V(0.08, 0.1, 0.03), Kit.oak); m.box(V(-0.33, 0, 0.53), V(0.025, 0.1, 0.1), Kit.oak)
            m.rod(V(-0.02, 0, 0.44), V(-0.08, 0, 0.55), 0.018, nil, Kit.iron); m.put(V(-0.08, 0, 0.56), y: -25) { m.ring(.zero, 0.06, 0.015, rubber) }
            for x in [-0.38, -0.02] as [Float] { for y in [-0.13, 0.13] as [Float] { m.rod(V(x, y, 0.38), V(x, y, 0.82), 0.02, nil, t == 3 ? white : Kit.iron) } }
            m.box(V(-0.2, 0, 0.84), V(0.24, 0.18, 0.035), t == 3 ? white : k, r: 0.03); if t == 3 { m.box(V(-0.2, 0, 0.6), V(0.17, 0.125, 0.2), glass, r: 0.02) }
        }
    }
    static func silo(_ m: Model, _ p: V, _ r: Float, _ high: Float, _ t: Int) {
        let k = t == 3 ? white : steel
        m.lathe(p, [SIMD2(0, 0), SIMD2(r + 0.05, 0), SIMD2(r + 0.05, 0.08), SIMD2(0, 0.08)], stone(t)); m.lathe(p + V(0, 0, 0.08), [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, high - 0.08), SIMD2(0, high - 0.08)], k, r: 0.015)
        for i in 0..<Int(high / 0.16) { m.ring(p + V(0, 0, 0.16 + Float(i) * 0.16), r, 0.016, t == 3 && i % 3 == 2 ? Kit.gold : Kit.tone(k, 0.9)) }
        m.ball(p + V(0, 0, high), V(r + 0.01, r + 0.01, r * 0.75), roof(t)); m.ring(p + V(0, 0, high), r + 0.015, 0.03, trim(t)); m.ball(p + V(0, 0, high + r * 0.77), 0.05, band(t))
        m.put(p, z: -45) { ladder(m, V(0, r + 0.04, 0.08), V(0, r + 0.04, high), side: V(0.06, 0, 0), Int(high / 0.12), t == 3 ? Kit.gold : Kit.iron) }
    }
    private static func glasshouse(_ m: Model, _ p: V, _ hx: Float, _ hy: Float) {
        let a: Float = 0.14, b: Float = 0.5, c: Float = 0.84
        masonry(m, p, hx + 0.03, hy + 0.03, a, rows: 1, cream); m.box(p + V(0, 0, (a + b) / 2), V(hx, hy, (b - a) / 2), glass, r: 0.01)
        m.put(p + V(0, 0, b), z: 90) { m.slab(.zero, [SIMD2(-hy, 0), SIMD2(hy, 0), SIMD2(0, c - b)], hx, glass) }
        for k in 0..<9 { let f = (Float(k) + 0.5) / 9, g = Kit.tone(Mat(color: rgb(0x4FA02E), stuff: .leaf), m.luck.any(0.85, 1.25)); m.ball(p + V(-hx + 2 * hx * f, hy - 0.045, a + m.luck.any(0.06, 0.15)), V(0.08, 0.06, 0.1), g); if k % 2 == 0 { fruit(m, p + V(-hx + 2 * hx * f, hy + 0.012, a + 0.12), 0.032, 0) } }
        for k in 0..<4 { let f = (Float(k) + 0.5) / 4; m.ball(p + V(hx - 0.045, -hy + 2 * hy * f, a + m.luck.any(0.06, 0.15)), V(0.06, 0.08, 0.1), Mat(color: rgb(0x5FB036), stuff: .leaf)) }
        for k in 0...4 { let x = -hx + 2 * hx * Float(k) / 4; for s in [-1, 1] as [Float] { m.rod(p + V(x, s * hy, a), p + V(x, s * hy, b), 0.022, nil, white); m.rod(p + V(x, s * hy, b), p + V(x, 0, c), 0.022, nil, white) } }
        for s in [-1, 1] as [Float] { m.rod(p + V(-hx, s * hy, b), p + V(hx, s * hy, b), 0.028, nil, Kit.gold); m.rod(p + V(s * hx, -hy, b), p + V(s * hx, hy, b), 0.028, nil, Kit.gold) }
        m.rod(p + V(hx, 0, a), p + V(hx, 0, c), 0.02, nil, white); m.rod(p + V(-hx - 0.03, 0, c + 0.01), p + V(hx + 0.03, 0, c + 0.01), 0.04, nil, Kit.gold)
        m.lamps.append(Lamp(at: p + V(0, hy + 0.3, 0.3), color: V(1.2, 1.1, 0.6), reach: 0.9))
    }
    private static func sprinkler(_ m: Model, _ p: V) {
        let drop = Mat(color: rgb(0xD8F2FF), stuff: .gloss, shine: 0.9)
        m.rod(p, p + V(0, 0, 0.62), 0.028, nil, white); m.ball(p + V(0, 0, 0.65), 0.05, Kit.gold)
        for k in 0..<7 { let a = Float(k) * 0.898 + 0.2; for i in 1..<6 { let f = Float(i) / 5; m.ball(p + V(cos(a) * 0.46 * f, sin(a) * 0.46 * f, 0.68 + 0.3 * f - 0.5 * f * f), 0.021 + 0.007 * f, drop) } }
    }

    static func farm(_ t: Int, _ step: Int) -> Model {
        let m = Model()
        m.luck = Luck(10 + t)
        Kit.yard(m, 3, soil)
        // The far strip: a shed, later a barn, and what works the field
        let p = V(0.66, 0.5, 0.03)
        switch t {
        case 0:
            house(m, p, 0.4, 0.28, 0.5, 0.34, t, alongX: true); onY(m, p + V(0, 0.28, 0.08)) { door(m, V(-0.05, 0, 0), 0.13, 0.36, t) }; onX(m, p + V(0.4, 0, 0.2)) { window(m, .zero, 0.07, 0.17, t) }
            plough(m, V(1.72, 0.5, 0.04), turn: 12)
        case 1:
            house(m, p, 0.44, 0.3, 0.58, 0.38, t, alongX: true); onY(m, p + V(0, 0.3, 0.08)) { door(m, V(-0.14, 0, 0), 0.14, 0.4, t); window(m, V(0.2, 0, 0.16), 0.08, 0.2, t) }; onX(m, p + V(0.44, 0, 0.24)) { window(m, .zero, 0.08, 0.2, t) }
            cart(m, V(1.86, 0.52, 0.04), turn: 8, t) { for (i, x) in ([-0.2, 0.02, 0.2] as [Float]).enumerated() { m.rod(V(x, -0.17, 0.12 + Float(i % 2) * 0.08), V(x, 0.17, 0.12 + Float(i % 2) * 0.08), 0.1, nil, Kit.straw); m.put(V(x, 0, 0.12 + Float(i % 2) * 0.08), x: 90) { m.ring(.zero, 0.1, 0.02, Kit.rope) } } }
        case 2:
            house(m, p, 0.44, 0.32, 0.66, 0.42, t, alongX: true); onY(m, p + V(0, 0.32, 0.08)) { barnDoor(m, .zero, 0.24, 0.42, t) }; onX(m, p + V(0.44, 0, 0.3)) { window(m, .zero, 0.09, 0.22, t) }
            silo(m, V(1.42, 0.4, 0.03), 0.2, 1.05, t); tractor(m, V(2.2, 0.5, 0.04), turn: 10, t, 0.95)
        default:
            glasshouse(m, V(0.78, 0.5, 0.03), 0.56, 0.3); silo(m, V(1.6, 0.38, 0.03), 0.18, 1.15, t); tractor(m, V(2.3, 0.5, 0.04), turn: 10, t, 0.95)
        }
        crop(m, step, x0: 0.34, x1: 2.66, (0..<4).map { 1.16 + Float($0) * 0.49 })
        scarecrow(m, V(1.56, 1.9, 0.04), t)
        // Corner posts of the field
        for q in [V(0.16, 2.84, 0), V(2.84, 2.84, 0), V(2.84, 0.16, 0)] { if t == 3 { m.rod(q, q + V(0, 0, 0.34), 0.05, nil, white); Kit.lantern(m, q + V(0, 0, 0.42), 0.9) } else { m.rod(q, q + V(0, 0, 0.3), 0.055, 0.05, post(t)); m.ball(q + V(0, 0, 0.33), 0.06, t == 0 ? Kit.pale : band(t)) } }
        if t == 3 { sprinkler(m, V(0.72, 1.9, 0)); sprinkler(m, V(2.3, 1.42, 0)) }
        return m
    }

    // MARK: The orchard

    private static func tree(_ m: Model, _ p: V, _ s: Float, _ i: Int, _ k0: Int) {
        m.put(p, scale: s) {
            let bark = Mat(color: rgb(0x8A5A36), stuff: .wood, shine: 0.03)
            m.melt(0.06, rough: 0.01) { m.rod(.zero, V(0.01, 0, 0.42), 0.08, 0.06, bark); for k in 0..<4 { let a = Float(k) * 1.57 + 0.5; m.rod(V(0, 0, 0.07), V(cos(a) * 0.15, sin(a) * 0.15, 0), 0.05, 0.03, bark) } }
            let c = V(0, 0, 0.74), r: Float = 0.4, leaf: Float = 0.105, low = rgb(0x23681F), high = rgb(0x86C234)
            m.ball(c, V(r * 0.9, r * 0.9, r * 0.82), Mat(color: low * 0.6, stuff: .leaf, shine: 0))
            let n = 120
            for k in 0..<n {
                let z = 1 - 2 * (Float(k) + 0.5) / Float(n), a = Float(k) * 2.3999632 + Float(i), s = (1 - z * z).squareRoot(), d = V(s * cos(a), s * sin(a), z)
                if simd_dot(d, Light.toEye) < -0.35 { continue }
                let q = leaf * m.luck.any(0.85, 1.2), f = min(1, max(0, z * 0.25 + 0.2 + (simd_dot(d, Light.sun) * 0.5 + 0.5) * 0.55 + m.luck.any(-0.14, 0.14)))
                m.put(c + d * V(r, r, r * 0.92) * m.luck.any(0.93, 1.03), z: a * 180 / .pi, y: acos(z) * 180 / .pi - 24) { m.ball(.zero, V(q, q * 0.8, q * 0.42), Mat(color: simd_mix(low, high, V(repeating: f)), stuff: .leaf, shine: 0), rough: 0.01) }
            }
            // Fruit on the side toward the viewer
            for k in 0..<11 {
                let u = -1.05 + 2.1 * (Float(k) + 0.5) / 11, w = [0.1, -0.5, 0.62, -0.1, 0.4, -0.62][(k + k0) % 6] + m.luck.any(-0.08, 0.08), a = Float.pi / 4 + u, e = (1 - w * w).squareRoot()
                fruit(m, c + V(cos(a) * e, sin(a) * e, w * 0.92) * (r + 0.035), 0.07, i)
            }
        }
    }
    static func orchard(_ t: Int) -> Model {
        let m = Model()
        m.luck = Luck(30 + t)
        Kit.yard(m, 3, lawn)
        let at: [Float] = [0.48, 1.3, 2.12]
        for (j, y) in at.enumerated() { for (i, x) in at.enumerated() {
            if t > 0, i == 0, j == 0 { continue }
            let p = V(x, y, 0.03), s: Float = [0.82, 0.84, 0.87, 0.89][t] * m.luck.any(0.97, 1.03)
            switch t {
            case 0: m.ball(p, V(0.24, 0.24, 0.05), Kit.tone(soil, 1.1), rough: 0.02)
            case 1: m.ball(p, V(0.24, 0.24, 0.05), soil, rough: 0.02); for k in 0..<11 { let a = Float(k) * 0.571; m.ball(p + V(cos(a), sin(a), 0) * 0.27 + V(0, 0, 0.03), V(0.07, 0.07, 0.06), Kit.tone(Kit.stone, m.luck.any(0.85, 1.1)), rough: 0.012) }
            case 2: m.box(p + V(0, 0, 0.05), V(0.28, 0.28, 0.06), brick, r: 0.02); m.box(p + V(0, 0, 0.09), V(0.235, 0.235, 0.04), soil, r: 0.02, rough: 0.01); m.box(p + V(0, 0, 0.01), V(0.31, 0.31, 0.05), cream, r: 0.02)
            default: m.lathe(p, [SIMD2(0, 0), SIMD2(0.26, 0), SIMD2(0.31, 0.15), SIMD2(0, 0.15)], white, r: 0.02); m.ring(p + V(0, 0, 0.15), 0.3, 0.028, Kit.gold); m.ball(p + V(0, 0, 0.15), V(0.26, 0.26, 0.04), soil, rough: 0.01)
            }
            tree(m, p + V(0, 0, t == 3 ? 0.13 : t == 2 ? 0.08 : 0), s, (i + j) % 2, i * 3 + j)
        } }
        // A store for the fruit at the far corner
        if t > 0 {
            let p = V(0.55, 0.52, 0.03)
            house(m, p, 0.32, 0.3, 0.72 + Float(t) * 0.06, 0.4, t, alongX: false)
            onY(m, p + V(0, 0.3, 0.08)) { door(m, .zero, 0.13, 0.42, t) }; onX(m, p + V(0.32, 0, 0.36)) { window(m, .zero, 0.09, 0.22, t) }
        }
        // A ladder on a tree, baskets and boxes in front
        ladder(m, V(1.24, 2.8, 0.03), V(1.3, 2.44, 0.92), side: V(0.1, 0, 0), 7, [Kit.pale, Kit.pale, red, Kit.gold][t])
        let p = V(2.68, 1.5, 0.03)
        switch t {
        case 0: basket(m, V(2.66, 2.3, 0.03), 0.17) { heap(m, 0.17, 0.066, 0) }; basket(m, V(2.62, 1.84, 0.03), 0.15) { heap(m, 0.15, 0.062, 1) }
        case 1: cart(m, p, turn: -90, t) { for x in [-0.2, 0, 0.2] as [Float] { m.put(V(x, 0, 0.1)) { heap(m, 0.17, 0.064, x == 0 ? 1 : 0) } } }
        default: tractor(m, p, turn: 90, t, 0.78)
        }
        if t < 2 { basket(m, V(2.62, 2.66, 0.03), 0.17) { heap(m, 0.17, 0.066, t) }; basket(m, V(2.14, 2.7, 0.03), 0.16) { heap(m, 0.16, 0.066, 1 - t) } } else {
            crate(m, V(2.62, 2.62, 0.03), turn: 12, V(0.19, 0.17, 0.09), t) { heap(m, 0.17, 0.066, 0) }; crate(m, V(2.08, 2.7, 0.03), turn: -5, V(0.19, 0.16, 0.09), t) { heap(m, 0.16, 0.066, 1) }
        }
        let a: Float = 0.1, b: Float = 2.9
        if t < 3 { fence(m, V(a, a, 0), V(b, a, 0), t, 0.24); fence(m, V(a, a, 0), V(a, b, 0), t, 0.24) }
        if t == 3 { for q in [V(0.2, 2.72, 0), V(1.72, 2.74, 0), V(2.76, 0.3, 0)] { m.rod(q, q + V(0, 0, 0.42), 0.032, nil, white); Kit.lantern(m, q + V(0, 0, 0.5), 0.95) }; fence(m, V(a, a, 0), V(b, a, 0), t, 0.26); fence(m, V(a, a, 0), V(a, b, 0), t, 0.26) }
        return m
    }
}
