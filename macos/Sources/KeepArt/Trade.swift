import Foundation
import simd

/// Market, Depot, Harbour, Station and Airport. All five grow from clay and thatch to white walls with teal and gold, as the farms do.
enum Trade {
    static var all: [Look] {
        func set(_ kind: String, _ n: Int, _ up: [Int], _ model: @escaping (Int) -> Model) -> [Look] { up.enumerated().map { t, u in Look("\(kind)\(t)", squares: n, up: u) { model(t) } } }
        return set("market", 3, [60, 90, 100, 110], market) + set("depot", 3, [60, 70, 80, 90], depot) + set("harbour", 3, [60, 80, 90, 90], harbour)
            + set("station", 4, [60, 70, 90, 80], station) + set("airfield", 4, [60, 70, 80, 90], airfield)
    }

    // MARK: What they are built with (the farms have the same walls and roofs)

    static let thatch = Mat(color: rgb(0xDDA640), stuff: .straw), tile = Mat(color: rgb(0xDC6838), stuff: .stone, shine: 0.3), blue = Mat(color: rgb(0x2F6E9E), stuff: .metal, shine: 0.35), teal = Mat(color: rgb(0x17A698), stuff: .metal, shine: 0.4)
    static let clay = Mat(color: rgb(0xE0B57C), stuff: .stone, shine: 0.03), brick = Mat(color: rgb(0xC4583C), stuff: .stone, shine: 0.08), white = Mat(color: rgb(0xF7F1E4), stuff: .gloss, shine: 0.25), cream = Mat(color: rgb(0xF3E6CA), stuff: .stone, shine: 0.15)
    static let pane = Mat(color: rgb(0xFFB93E), stuff: .glow), glass = Mat(color: rgb(0x6DBFD2), stuff: .gloss, shine: 0.9), dusk = Mat(color: rgb(0x3A241B), stuff: .plain, shine: 0), red = Mat(color: rgb(0xD23F2E), stuff: .gloss, shine: 0.5), rubber = Mat(color: rgb(0x34323A), stuff: .plain, shine: 0.2), steel = Mat(color: rgb(0xB9C4CC), stuff: .metal, shine: 0.55)
    static let lawn = Mat(color: rgb(0x86B944), stuff: .leaf, shine: 0, isGreen: true), sand = Mat(color: rgb(0xE3C48A), stuff: .earth, shine: 0)
    static let waterTop = Mat(color: rgb(0x4FB6DE), stuff: .gloss, shine: 0.9), sunny = Mat(color: rgb(0xFFC93A), stuff: .gloss, shine: 0.4), green = Mat(color: rgb(0x2F8A58), stuff: .gloss, shine: 0.45), tar = Mat(color: rgb(0x66646C), stuff: .stone, shine: 0.05), paved = Mat(color: rgb(0xD8C9AC), stuff: .stone, shine: 0.1)
    static let crust = Mat(color: rgb(0xD98B3C), stuff: .gloss, shine: 0.25), baked = Mat(color: rgb(0xEBAF5A), stuff: .gloss, shine: 0.25), horn = Mat(color: rgb(0xEBD9AE), stuff: .gloss, shine: 0.3)
    static func cloth(_ hex: UInt32) -> Mat { Mat(color: rgb(hex), stuff: .cloth, shine: 0.05) }
    static func gloss(_ hex: UInt32) -> Mat { Mat(color: rgb(hex), stuff: .gloss, shine: 0.45) }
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
    static func lampPost(_ m: Model, _ p: V, _ t: Int, _ h: Float = 0.55) { if t > 0 { m.rod(p, p + V(0, 0, h), 0.034, nil, t == 1 ? Kit.wood : t == 2 ? Kit.iron : white); m.ball(p + V(0, 0, 0.05), V(0.06, 0.06, 0.05), band(t)); Kit.lantern(m, p + V(0, 0, h + 0.08), 1) } }
    static func path(_ m: Model, _ p: V, _ x: Float, _ y: Float, _ k: Mat = sand) { m.ball(V(p.x, p.y, 0.02), V(x, y, 0.04), k, rough: 0.01) }
    static func disc(_ m: Model, _ p: V, _ r: Float, _ high: Float, _ k: Mat, round: Float = 0.015) { m.lathe(p, [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, high), SIMD2(0, high)], k, r: round) }
    /// The ground of the place: trodden earth, field stones, slabs, pale slabs with a rim.
    static func floor(_ m: Model, _ a: V, _ b: V, _ t: Int, _ step: Float = 0.3) {
        let nx = max(1, Int(((b.x - a.x) / step).rounded())), ny = max(1, Int(((b.y - a.y) / step).rounded())), w = (b.x - a.x) / Float(nx), d = (b.y - a.y) / Float(ny)
        m.box(V((a.x + b.x) / 2, (a.y + b.y) / 2, 0.04), V((b.x - a.x) / 2, (b.y - a.y) / 2, 0.03), Kit.tone(paved, t == 1 ? 0.62 : 0.78), r: 0.02)
        for i in 0..<nx { for j in 0..<ny {
            let g: Float = t == 1 ? 0.016 : 0.007, e = t == 1 ? m.luck.any(0, 0.014) : 0
            m.box(V(a.x + w * (Float(i) + 0.5), a.y + d * (Float(j) + 0.5), 0.06 + e / 2), V(w / 2 - g - e, d / 2 - g - e, 0.025), Kit.tone(t == 1 ? Defences.field : paved, m.luck.any(t == 1 ? 0.86 : 0.95, 1.07)), r: t == 1 ? 0.024 : 0.01, rough: t == 1 ? 0.006 : 0)
        } }
    }
    static func sack(_ m: Model, _ p: V, turn: Float, _ s: Float = 1, tie: Mat = red) {
        let k = Kit.tone(cloth(0xE8D3A4), m.luck.any(0.9, 1.06))
        m.put(p, z: turn, scale: s) { m.melt(0.03) { m.box(V(0, 0, 0.12), V(0.115, 0.085, 0.12), k, r: 0.07); m.rod(V(0, 0, 0.22), V(0, 0, 0.3), 0.045, 0.06, k) }; m.ring(V(0, 0, 0.255), 0.045, 0.016, tie) }
    }
    static func barrel(_ m: Model, _ p: V, _ r: Float, _ t: Int) {
        m.lathe(p, [SIMD2(0, 0), SIMD2(r * 0.8, 0), SIMD2(r, r * 1.1), SIMD2(r * 0.8, r * 2.2), SIMD2(0, r * 2.2)], t == 3 ? teal : t == 2 ? Kit.tone(blue, 1.2) : Kit.wood); for z in [0.4, 1.8] as [Float] { m.ring(p + V(0, 0, r * z), r * 0.9, 0.018, band(max(1, t))) }; disc(m, p + V(0, 0, r * 2.15), r * 0.66, 0.02, Kit.tone(Kit.pale, 0.9))
    }
    /// A shut box for the road.
    static func box(_ m: Model, _ p: V, turn: Float, _ h: V, _ k: Mat, _ rim: Mat) {
        m.put(p, z: turn) {
            m.box(V(0, 0, h.z), h, k, r: 0.02); for z in [0.02, 2 * h.z - 0.02] { for e in [-1, 1] as [Float] { m.box(V(0, e * h.y, z), V(h.x + 0.012, 0.016, 0.022), rim, r: 0.01); m.box(V(e * h.x, 0, z), V(0.016, h.y + 0.012, 0.022), rim, r: 0.01) } }
            for x in [-1, 1] as [Float] { for y in [-1, 1] as [Float] { m.box(V(x * h.x, y * h.y, h.z), V(0.022, 0.022, h.z), rim, r: 0.01) } }
        }
    }
    /// A round board with a picture on it; it looks to +y.
    static func badge(_ m: Model, _ p: V, _ r: Float, _ t: Int, _ work: () -> Void) {
        m.put(p) { m.put(.zero, x: -90) { disc(m, V(0, 0, -0.025), r, 0.05, [Kit.oak, Kit.tone(Kit.wood, 0.9), blue, teal][t]); m.ring(.zero, r, r * 0.14, [Kit.rope, Kit.pale, cream, Kit.gold][t]) }; m.put(V(0, 0.04, 0), work) }
    }
    /// A striped awning; p: the middle of its upper edge at the wall. It goes out along y and down, with a hem of half rounds.
    static func awning(_ m: Model, _ p: V, _ w: Float, out: Float, down: Float, _ a: Mat, _ b: Mat, _ t: Int) {
        let n = max(3, Int((w * 2 / 0.13).rounded())) | 1, e = w / Float(n), long = (out * out + down * down).squareRoot()
        for k in 0..<n {
            let x = -w + e * (2 * Float(k) + 1), mat = k % 2 == 0 ? a : b
            m.put(p + V(x, 0, 0), x: -atan2(down, out) * 180 / .pi) { m.box(V(0, long / 2, 0), V(e + 0.002, long / 2, 0.022), mat, r: 0.015) }
            m.slab(p + V(x, out, -down), [SIMD2(e, 0.015), SIMD2(e, -0.045), SIMD2(e * 0.7, -0.08), SIMD2(0, -0.095), SIMD2(-e * 0.7, -0.08), SIMD2(-e, -0.045), SIMD2(-e, 0.015)], 0.018, mat)
        }
        if t == 3 { m.rod(p + V(-w, 0, 0.02), p + V(w, 0, 0.02), 0.03, nil, Kit.gold) }
    }
    /// A light vault along x over a floor of 2w by 2l: panes between ribs, and glass at both ends.
    static func glassVault(_ m: Model, _ p: V, _ w: Float, _ l: Float, _ rise: Float, _ n: Int, _ rib: Mat, _ skin: Mat = glass) {
        m.put(p, z: 90) {
            func half(_ w: Float, _ h: Float) -> [SIMD2<Float>] { (0...14).map { let a = Float($0) * .pi / 14; return SIMD2(cos(a) * w, sin(a) * h) } }
            for k in 0..<n { m.slab(V(0, -l + 2 * l * (Float(k) + 0.5) / Float(n), 0), half(w, rise), l / Float(n), Kit.tone(skin, k % 2 == 0 ? 1.05 : 0.93)) }
            func hoop(_ y: Float, _ r: Float, _ o: Float) { m.melt(0.004) { let q = half(w + o, rise + o); for k in 0..<14 { m.rod(V(q[k].x, y, q[k].y), V(q[k + 1].x, y, q[k + 1].y), r, nil, rib) } } }
            for k in 0...n { hoop(-l + 2 * l * Float(k) / Float(n), k == 0 || k == n ? 0.045 : 0.024, 0.005) }
            for a in [35, 62, 90, 118, 145] as [Float] { let q = a * .pi / 180; m.rod(V(cos(q) * w, -l, sin(q) * rise), V(cos(q) * w, l, sin(q) * rise), a == 90 ? 0.035 : 0.018, nil, rib) }
            for s in [-1, 1] as [Float] { for a in [45, 90, 135] as [Float] { let q = a * .pi / 180; m.rod(V(0, s * (l + 0.01), 0), V(cos(q) * w, s * (l + 0.01), sin(q) * rise), 0.02, nil, rib) }; m.box(V(0, s * l, 0), V(w + 0.03, 0.04, 0.035), rib) }
        }
    }

    // MARK: The market

    enum Ware { case fruit, greens, bread, cloth, cheese, flowers, pots }
    static func loaf(_ m: Model, _ p: V, turn: Float, _ s: Float = 1, _ k: Mat = crust) { m.put(p, z: turn, scale: s) { m.ball(V(0, 0, 0.05), V(0.13, 0.07, 0.07), k); for x in [-0.06, 0, 0.06] as [Float] { m.rod(V(x - 0.02, -0.035, 0.108 - abs(x) * 0.18), V(x + 0.02, 0.035, 0.108 - abs(x) * 0.18), 0.013, nil, horn) } } }
    static func apple(_ m: Model, _ p: V, _ r: Float, _ k: Mat = gloss(0xE23024)) {
        m.put(p) { m.melt(r * 0.3) { for e in [-1, 1] as [Float] { m.ball(V(e * r * 0.3, 0, 0), V(r * 0.78, r * 0.8, r * 0.92), k) } }; m.rod(V(0, 0, r * 0.7), V(r * 0.12, 0, r * 1.35), r * 0.1, nil, Kit.oak); m.put(V(r * 0.45, 0, r * 1.2), y: -25) { m.ball(.zero, V(r * 0.42, r * 0.2, r * 0.18), gloss(0x67A832)) } }
    }
    static func pot(_ m: Model, _ p: V, _ s: Float, _ k: Mat, _ rim: Mat) { m.lathe(p, [SIMD2(0, 0), SIMD2(0.07 * s, 0), SIMD2(0.13 * s, 0.11 * s), SIMD2(0.1 * s, 0.21 * s), SIMD2(0.06 * s, 0.25 * s), SIMD2(0.085 * s, 0.29 * s), SIMD2(0, 0.29 * s)], k); m.ring(p + V(0, 0, 0.13 * s), 0.126 * s, 0.014 * s, rim); m.ring(p + V(0, 0, 0.285 * s), 0.075 * s, 0.014 * s, rim) }
    static func bunch(_ m: Model, _ p: V, _ s: Float, _ k: Mat) {
        m.lathe(p, [SIMD2(0, 0), SIMD2(0.06 * s, 0), SIMD2(0.085 * s, 0.13 * s), SIMD2(0, 0.13 * s)], Kit.tone(tile, 0.95)); m.ball(p + V(0, 0, 0.17 * s), V(0.09, 0.09, 0.06) * s, Kit.tone(green, 1.15))
        for k2 in 0..<7 { let a = Float(k2) * 1.047, r: Float = k2 == 6 ? 0 : 0.075 * s, q = p + V(cos(a) * r, sin(a) * r, (k2 == 6 ? 0.27 : 0.215) * s); m.ball(q, 0.042 * s, k); m.ball(q + V(0.015, 0.015, 0.028) * s, 0.015 * s, sunny) }
    }
    static let blooms = [gloss(0xF2568A), gloss(0xFFC93A), gloss(0xF7F1E4), gloss(0x9B5BD0), gloss(0xF0552A)], dyes = [cloth(0xD8392F), cloth(0x12AFA2), cloth(0xF2B32E), cloth(0x7A4FB5), cloth(0x2F7FC2), cloth(0xF08AA8)]
    /// Wares on a sloping board of 2w by 0.4, its lower edge at y 0.4.
    static func wares(_ m: Model, _ w: Float, _ t: Int, _ kind: Ware) {
        func lot(_ n: Int, _ work: (Int) -> Void) { for k in 0..<n { m.put(V(-w + 2 * w * (Float(k) + 0.5) / Float(n), 0.2, 0)) { work(k) } } }
        switch kind {
        case .fruit, .greens:
            let kinds = kind == .fruit ? [gloss(0xE23024), gloss(0xF58A1F), gloss(0xFFD23A), gloss(0x8CC63F)] : [gloss(0x8CC63F), gloss(0xE23024), gloss(0x7A3F8E), gloss(0xF58A1F)], n = max(2, Int(w * 2 / 0.27))
            lot(n) { k in
                let h = V(w / Float(n) - 0.012, 0.19, 0.035), c = kinds[k % 4]; crate(m, .zero, turn: 0, h, t)
                for i in 0..<3 { for j in 0..<4 { let r: Float = 0.052; m.ball(V((Float(i) - 1) * (h.x - r * 0.9) * 0.95, (Float(j) - 1.5) * 0.098, 0.085 + m.luck.any(0, 0.02)), r, Kit.tone(c, m.luck.any(0.9, 1.1))) } }
                for i in 0..<2 { m.ball(V(Float(i) * 0.09 - 0.045, Float(i) * 0.1 - 0.06, 0.16), 0.052, c) }
            }
        case .bread:
            lot(3) { k in
                if k == 1 { for j in 0..<3 { loaf(m, V(0, Float(j) * 0.12 - 0.12, 0), turn: 12, 1.05, j == 1 ? baked : crust) } } else { basket(m, V(0, 0.02, 0), 0.12) { for j in 0..<4 { let a = Float(j) * 1.57; m.rod(V(cos(a) * 0.04, sin(a) * 0.04, -0.03), V(cos(a) * 0.1, sin(a) * 0.1 + 0.02, 0.17), 0.033, 0.026, j % 2 == 0 ? crust : baked) } } }
            }
        case .cloth:
            for j in 0..<3 { for i in 0..<(j == 2 ? 2 : 3) { let k = dyes[(i + j * 2) % 6], x = (Float(i) - (j == 2 ? 0.5 : 1)) * w * 0.63; m.put(V(x, 0.2 + (j == 2 ? 0.05 : 0), 0.06 + (j == 0 ? 0 : 0))) { let y: Float = j == 0 ? 0.11 : j == 1 ? -0.07 : 0.02, z: Float = j == 2 ? 0.11 : 0; m.rod(V(-w * 0.27, y, z), V(w * 0.27, y, z), 0.06, nil, k); for e in [-1, 1] as [Float] { m.rod(V(e * w * 0.24, y, z), V(e * (w * 0.27 + 0.062), y, z), 0.02, nil, Kit.pale) } } } }
        case .cheese:
            for (x, y, r) in [(-0.68, 0.14, 0.12), (-0.68, 0.14, 0.1), (0.0, 0.24, 0.13), (0.68, 0.12, 0.12)] as [(Float, Float, Float)] { let z: Float = r == 0.1 ? 0.1 : 0.0; disc(m, V(x * w, y, z), r, 0.1, r == 0.13 ? gloss(0xE0452E) : gloss(0xFFCB45), round: 0.025) }
            m.put(V(0.42 * w, 0.32, 0.03), z: 90, x: 90) { m.slab(.zero, [SIMD2(-0.07, -0.07), SIMD2(0.09, -0.07), SIMD2(-0.07, 0.07)], 0.035, gloss(0xFFD964)) }
        case .flowers: for j in 0..<2 { lot(4 - j) { k in bunch(m, V(0, j == 0 ? 0.1 : -0.08, j == 0 ? 0 : 0.05), 1.05, blooms[(k + j * 2) % 5]) } }
        case .pots: lot(4) { k in pot(m, V(0, k % 2 == 0 ? 0.05 : -0.06, 0), 1, k % 2 == 0 ? tile : blue, k % 2 == 0 ? cream : sunny) }
        }
    }
    /// A stall that looks to +y: a counter with its wares under a striped roof of cloth.
    static func stall(_ m: Model, _ p: V, turn: Float, _ t: Int, _ kind: Ware, _ a: Mat, _ b: Mat, _ w: Float = 0.42) {
        let post = post(t), top: Float = 0.98, low: Float = 0.74
        m.put(p, z: turn) {
            for x in [-w, w] {
                m.rod(V(x, -0.26, 0), V(x, -0.26, top + 0.02), 0.034, nil, post); m.rod(V(x, 0.3, 0), V(x, 0.3, low + 0.02), 0.032, nil, post)
                if t > 1 { m.ball(V(x, -0.26, top + 0.06), 0.045, band(t)) }
            }
            // The counter: boards, later a painted front
            m.box(V(0, 0.13, 0.17), V(w - 0.02, 0.18, 0.15), t < 2 ? Kit.tone(Kit.wood, 0.75) : t == 2 ? plank(2) : white, r: 0.02)
            let n = Int(w * 2 / 0.12); for k in 0..<n { m.box(V(-w + 2 * w * (Float(k) + 0.5) / Float(n), 0.32, 0.17), V(w / Float(n) - 0.006, 0.02, 0.15), Kit.tone(t < 2 ? Kit.wood : t == 2 ? plank(2) : white, m.luck.any(0.9, 1.12)), r: 0.012) }
            if t > 0 { m.box(V(0, 0.335, 0.31), V(w + 0.02, 0.025, 0.028), t == 1 ? Kit.pale : t == 2 ? cream : Kit.gold, r: 0.01) }
            m.box(V(0, 0.08, 0.34), V(w + 0.02, 0.27, 0.02), Kit.pale, r: 0.012)
            m.put(V(0, -0.02, 0.42), x: -12) { wares(m, w - 0.03, t, kind) }
            awning(m, V(0, -0.3, top), w + 0.07, out: 0.72, down: top - low, a, b, t)
        }
    }
    /// The market's sign: a red apple.
    static func appleSign(_ m: Model, _ p: V, _ r: Float, _ t: Int) { badge(m, p, r, t) { apple(m, V(0, 0, -r * 0.1), r * 0.62) } }
    static func pumpkin(_ m: Model, _ p: V, _ r: Float) { m.melt(r * 0.12) { for k in 0..<7 { let a = Float(k) * 0.898; m.ball(p + V(cos(a) * r * 0.5, sin(a) * r * 0.5, r * 0.7), V(r * 0.55, r * 0.55, r * 0.7), gloss(0xF58A1F)) } }; m.rod(p + V(0, 0, r * 1.3), p + V(r * 0.15, 0, r * 1.75), r * 0.14, r * 0.1, green) }

    static func market(_ t: Int) -> Model {
        let m = Model(), snow = cloth(0xFBF1DC), rot = cloth(0xE0402F), tq = cloth(0x17B3A4), gelb = cloth(0xF4B52C), blau = cloth(0x2F7FC2), pink = cloth(0xF27BA0)
        m.luck = Luck(200 + t)
        Kit.yard(m, 3)
        if t > 0 { floor(m, V(0.22, 0.22, 0), V(2.78, 2.78, 0), t, t == 1 ? 0.28 : 0.32) }
        switch t {
        case 0:
            stall(m, V(0.98, 0.62, 0.03), turn: 0, t, .fruit, rot, snow, 0.46); stall(m, V(2.14, 0.62, 0.03), turn: 0, t, .bread, gelb, snow, 0.42); stall(m, V(0.6, 1.86, 0.03), turn: -90, t, .cloth, tq, snow, 0.46)
            // A cloth on the ground with pots and pumpkins
            m.put(V(1.98, 1.72, 0.05), z: 8) { m.box(.zero, V(0.48, 0.34, 0.015), blau, r: 0.012); for e in [-1, 1] as [Float] { m.box(V(e * 0.36, 0, 0.006), V(0.035, 0.34, 0.015), snow, r: 0.01) }; for (x, y, i) in [(-0.3, -0.16, 0), (0, -0.2, 1), (0.28, -0.14, 0), (-0.18, 0.1, 1)] as [(Float, Float, Int)] { pot(m, V(x, y, 0.01), 1.1, i == 0 ? tile : blue, i == 0 ? cream : sunny) }; pumpkin(m, V(0.16, 0.14, 0.01), 0.13) }
            basket(m, V(1.32, 1.5, 0.03), 0.17) { heap(m, 0.15, 0.06, 0) }; crate(m, V(1.3, 2.28, 0.03), turn: 14, V(0.19, 0.14, 0.08), t) { heap(m, 0.15, 0.055, 1) }; bunch(m, V(1.66, 2.52, 0.03), 1.3, blooms[0]); bunch(m, V(1.9, 2.6, 0.03), 1.2, blooms[2])
            path(m, V(1.5, 2.1, 0.0), 1.15, 0.72)
            pumpkin(m, V(2.55, 1.42, 0.03), 0.15); pumpkin(m, V(2.68, 1.16, 0.03), 0.12)
            m.rod(V(2.36, 2.4, 0), V(2.36, 2.4, 0.86), 0.045, nil, Defences.bark); m.put(V(2.36, 2.4, 0.84), z: -45) { appleSign(m, V(0, 0.04, 0), 0.24, t) }
        case 1:
            // An open hall: a tiled roof on pillars of stone
            let p = V(1.42, 0.72, 0.05), hx: Float = 1.0, hy: Float = 0.42, high: Float = 1.08
            m.box(p + V(0, 0, 0.05), V(hx + 0.1, hy + 0.12, 0.05), Kit.stone, r: 0.02)
            for x in [-1, -0.33, 0.33, 1] as [Float] { for y in [-1, 1] as [Float] { Kit.block(m, p + V(x * hx, y * hy, 0.08), 0.085, high - 0.2, rows: 5, across: 1, Kit.stone, out: 0.01); m.box(p + V(x * hx, y * hy, high - 0.1), V(0.12, 0.12, 0.035), Kit.pale) } }
            for y in [-1, 1] as [Float] { m.box(p + V(0, y * hy, high - 0.03), V(hx + 0.12, 0.06, 0.05), Kit.wood) }; m.box(p + V(hx, 0, high - 0.03), V(0.06, hy, 0.05), Kit.wood)
            m.put(p + V(0, 0, high), z: 90) { m.slab(.zero, [SIMD2(-hy, 0), SIMD2(hy, 0), SIMD2(0, 0.5)], hx, Kit.tone(Kit.pale, 0.95)); gable(m, V(0, 0, 0.55), hy + 0.17, 0.62, hx + 0.17, t) }
            for x in [-0.66, 0, 0.66] as [Float] { m.put(p + V(x * hx, 0.0, 0.1)) { m.box(V(0, 0.1, 0.13), V(0.26, 0.2, 0.13), Kit.wood); m.put(V(0, -0.08, 0.28), x: -12) { wares(m, 0.24, t, x < 0 ? .greens : x == 0 ? .cheese : .pots) } }; m.ball(p + V(x * hx, 0.3, 0.82), 0.055, Kit.lamp) }
            m.lamps.append(Lamp(at: p + V(0, 0.55, 0.7), color: V(3.2, 1.9, 0.7), reach: 1.3))
            appleSign(m, p + V(0, hy + 0.27, high + 0.28), 0.27, t)
            stall(m, V(0.52, 1.98, 0.05), turn: -90, t, .cloth, tq, snow, 0.46); stall(m, V(1.66, 2.34, 0.05), turn: 0, t, .fruit, rot, snow, 0.46)
            barrel(m, V(2.56, 1.6, 0.06), 0.13, t); basket(m, V(2.5, 1.94, 0.06), 0.15) { heap(m, 0.13, 0.055, 1) }; bunch(m, V(0.86, 2.66, 0.06), 1.3, blooms[0]); bunch(m, V(0.58, 2.66, 0.06), 1.2, blooms[1])
            lampPost(m, V(2.6, 2.6, 0), t)
        case 2:
            // A hall of brick under iron and glass
            let p = V(1.42, 0.76, 0.05), hx: Float = 1.02, hy: Float = 0.5, high: Float = 1.08
            masonry(m, p, hx + 0.05, hy + 0.05, 0.1, rows: 1, cream, wide: 0.3); masonry(m, p + V(0, 0, 0.1), hx, hy, high - 0.1, rows: 9, brick, wide: 0.2, joint: Kit.tone(cream, 0.8))
            for (x, y) in [(hx, hy), (-hx, hy), (hx, -hy)] { m.box(p + V(x, y, high / 2), V(0.07, 0.07, high / 2 + 0.03), cream, r: 0.025) }
            m.box(p + V(0, 0, high), V(hx + 0.1, hy + 0.1, 0.05), cream, r: 0.02); glassVault(m, p + V(0, 0, high + 0.04), hy + 0.02, hx + 0.02, 0.56, 6, blue)
            for (i, x) in ([-0.64, 0, 0.64] as [Float]).enumerated() { onY(m, p + V(x, hy, 0.1)) {
                m.slab(.zero, [SIMD2(-0.27, 0), SIMD2(0.27, 0), SIMD2(0.27, 0.62), SIMD2(-0.27, 0.62)], 0.06, cream); m.slab(V(0, 0.01, 0), [SIMD2(-0.22, 0), SIMD2(0.22, 0), SIMD2(0.22, 0.57), SIMD2(-0.22, 0.57)], 0.062, pane)
                if i != 1 { m.box(V(0, 0.16, 0.12), V(0.24, 0.13, 0.12), plank(2)); m.put(V(0, 0.0, 0.25), x: -12) { wares(m, 0.22, t, i == 0 ? .cheese : .greens) } } else { for s in [-1, 1] as [Float] { m.box(V(s * 0.115, 0.07, 0.28), V(0.09, 0.02, 0.26), plank(2)); m.box(V(s * 0.115, 0.09, 0.38), V(0.06, 0.012, 0.12), pane); m.ball(V(s * 0.04, 0.1, 0.24), 0.025, Kit.gold) } }
                awning(m, V(0, 0.04, 0.78), 0.3, out: 0.34, down: 0.16, [gelb, blau, rot][i], snow, t)
            } }
            onX(m, p + V(hx, 0, 0.24)) { window(m, V(-0.2, 0, 0.08), 0.085, 0.4, t); window(m, V(0.2, 0, 0.08), 0.085, 0.4, t) }
            appleSign(m, p + V(0, hy + 0.1, high + 0.34), 0.29, t)
            stall(m, V(0.52, 1.98, 0.05), turn: -90, t, .cloth, tq, snow, 0.46); stall(m, V(1.66, 2.36, 0.05), turn: 0, t, .fruit, rot, snow, 0.46)
            for (k, x) in ([0, 1, 2] as [Int]).map({ ($0, V(2.58, 1.62 + Float($0) * 0.24, 0.06)) }) { bunch(m, x, 1.25, blooms[k]) }; barrel(m, V(0.86, 2.64, 0.06), 0.12, t)
            lampPost(m, V(2.62, 2.62, 0), t); lampPost(m, V(0.34, 2.72, 0), t)
        default:
            // White arcades under a vault of glass and gold
            let p = V(1.42, 0.8, 0.05), hx: Float = 1.08, hy: Float = 0.54, high: Float = 1.24
            m.box(p + V(0, 0, 0.05), V(hx + 0.08, hy + 0.08, 0.05), Kit.tone(cream, 1.02), r: 0.02); m.box(p + V(0, 0, high / 2), V(hx, hy, high / 2), white, r: 0.03)
            m.box(p + V(0, 0, high), V(hx + 0.1, hy + 0.1, 0.055), white, r: 0.025); m.box(p + V(0, 0, high - 0.05), V(hx + 0.07, hy + 0.07, 0.022), Kit.gold, r: 0.01)
            glassVault(m, p + V(0, 0, high + 0.05), hy + 0.03, hx + 0.03, 0.66, 6, Kit.gold, gloss(0x7FDCE0))
            for (i, x) in ([-0.68, 0, 0.68] as [Float]).enumerated() { onY(m, p + V(x, hy, 0.1)) {
                m.slab(.zero, arch(0.3, 0.8), 0.05, Kit.gold); m.slab(V(0, 0.01, 0), arch(0.26, 0.76), 0.055, pane)
                if i != 1 { m.box(V(0, 0.16, 0.12), V(0.25, 0.13, 0.12), white); m.box(V(0, 0.29, 0.22), V(0.26, 0.012, 0.02), Kit.gold, r: 0.01); m.put(V(0, 0.0, 0.25), x: -12) { wares(m, 0.23, t, i == 0 ? .cheese : .greens) } } else { for s in [-1, 1] as [Float] { m.box(V(s * 0.125, 0.07, 0.26), V(0.1, 0.018, 0.25), teal); m.box(V(s * 0.125, 0.085, 0.34), V(0.065, 0.012, 0.13), glass); m.rod(V(s * 0.04, 0.11, 0.2), V(s * 0.04, 0.11, 0.34), 0.014, nil, Kit.gold) } }
                awning(m, V(0, 0.04, 0.86), 0.31, out: 0.36, down: 0.17, [gelb, tq, pink][i], snow, t)
            } }
            onX(m, p + V(hx, 0, 0.1)) { for x in [-0.25, 0.25] as [Float] { m.slab(V(x, 0, 0.1), arch(0.18, 0.66), 0.045, Kit.gold); m.slab(V(x, 0.01, 0.1), arch(0.145, 0.62), 0.05, x < 0 ? teal : pane); m.box(V(x, 0.055, 0.4), V(0.012, 0.012, 0.3), Kit.gold, r: 0.008); if x < 0 { m.box(V(x, 0.05, 0.5), V(0.09, 0.014, 0.1), pane); m.ball(V(x + 0.05, 0.07, 0.34), 0.022, Kit.gold) } else { m.box(V(x, 0.055, 0.36), V(0.14, 0.012, 0.012), Kit.gold, r: 0.008) } } }
            m.put(p + V(0, 0, high + 0.68)) {
                m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.24, 0), SIMD2(0.24, 0.2), SIMD2(0, 0.2)], pane); disc(m, V(0, 0, -0.04), 0.28, 0.07, white); for k in 0..<8 { let a = Float(k) * .pi / 4; m.rod(V(cos(a) * 0.24, sin(a) * 0.24, 0), V(cos(a) * 0.24, sin(a) * 0.24, 0.22), 0.022, nil, white) }
                m.ball(V(0, 0, 0.22), V(0.29, 0.29, 0.24), teal); m.ring(V(0, 0, 0.22), 0.29, 0.035, Kit.gold); for k in 0..<4 { m.put(V(0, 0, 0.22), z: Float(k) * 45, x: 90) { m.melt(0.004) { for j in 0..<8 { let a = Float(j) * .pi / 8, b = Float(j + 1) * .pi / 8; m.rod(V(cos(a) * 0.29, sin(a) * 0.24, 0), V(cos(b) * 0.29, sin(b) * 0.24, 0), 0.014, nil, Kit.gold) } } } }
                m.rod(V(0, 0, 0.44), V(0, 0, 0.66), 0.022, 0.012, Kit.gold); m.ball(V(0, 0, 0.52), 0.05, Kit.gold); m.ball(V(0, 0, 0.68), 0.03, Kit.gold)
            }
            appleSign(m, p + V(0, hy + 0.12, high + 0.4), 0.32, t)
            for e in [-1, 1] as [Float] { m.rod(p + V(e * hx, hy, high), p + V(e * hx, hy, high + 0.24), 0.04, nil, white); m.ball(p + V(e * hx, hy, high + 0.28), 0.06, Kit.gold) }
            stall(m, V(0.52, 1.98, 0.05), turn: -90, t, .cloth, tq, snow, 0.46); stall(m, V(1.66, 2.36, 0.05), turn: 0, t, .fruit, rot, snow, 0.46)
            for k in 0..<3 { bunch(m, V(2.58, 1.66 + Float(k) * 0.25, 0.06), 1.35, blooms[k]) }
            basket(m, V(0.86, 2.62, 0.06), 0.14) { heap(m, 0.12, 0.05, 0) }; lampPost(m, V(2.62, 2.62, 0), t); lampPost(m, V(0.34, 2.72, 0), t)
        }
        return m
    }
}
