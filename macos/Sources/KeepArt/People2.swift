import Foundation
import simd

/// What a village builds for everybody: school, hospital, firehouse, town hall, and the bee it is proud of.
extension People {
    static let green = Mat(color: rgb(0x27A850), stuff: .gloss, shine: 0.4), red = Mat(color: rgb(0xD8352A), stuff: .gloss, shine: 0.45), yellow = Mat(color: rgb(0xFFC531), stuff: .gloss, shine: 0.4), sky = Mat(color: rgb(0x3C8FE0), stuff: .gloss, shine: 0.6)
    static let chrome = Mat(color: rgb(0xD5DCE2), stuff: .metal, shine: 0.7), rubber = Mat(color: rgb(0x2E333B), stuff: .plain, shine: 0.15), chalk = Mat(color: rgb(0xFFFDF4), stuff: .plain, shine: 0), board = Mat(color: rgb(0x23594A), stuff: .plain, shine: 0.1)
    static let sand = Mat(color: rgb(0xF2D590), stuff: .stone, shine: 0), road = Mat(color: rgb(0x8C929B), stuff: .stone, shine: 0.05), night = Mat(color: rgb(0x17405E), stuff: .gloss, shine: 0.5), mint = Mat(color: rgb(0x5DB88E), stuff: .stone, shine: 0.25), lime = Mat(color: rgb(0xFFF8EA), stuff: .stone, shine: 0.08)

    // MARK: Parts of big houses

    /// The middles of the bays of a wall that is 2a wide.
    static func bays(_ a: Float) -> [Float] { let n = max(1, Int((a / 0.25).rounded())); return (0..<n).map { a * ((Float($0) * 2 + 1) / Float(n) - 1) } }
    /// The walls of a big house, in the way of its tier.
    static func block(_ m: Model, _ c: V, _ hx: Float, _ hy: Float, _ h: Float, _ t: Int, _ mat: Mat? = nil, floors: Int = 1, smooth: Bool = false) {
        let cream = stone(2)
        func sides(_ work: (_ a: Float, _ b: Float) -> Void) { for s in 0..<2 { side(m, c, s) { s == 0 ? work(hx, hy) : work(hy, hx) } } }
        switch t {
        case 0:
            wall(m, c, hx + 0.03, hy + 0.03, 0.16, rows: 1, Defences.field, wide: 0.22); m.box(c + V(0, 0, h / 2), V(hx, hy, h / 2), mat ?? clay, r: 0.05, rough: 0.01)
            sides { a, b in
                let n = bays(a).count
                for i in 0...n { let x = a * (Float(i) / Float(n) * 2 - 1); m.rod(V(x, b, 0.1), V(x, b, h), 0.048, nil, Kit.oak) }
                m.rod(V(-a, b + 0.01, h), V(a, b + 0.01, h), 0.05, nil, Kit.oak)
            }
        case 1:
            if smooth { wall(m, c, hx + 0.03, hy + 0.03, 0.2, rows: 1, Kit.stone, wide: 0.28); m.box(c + V(0, 0, h / 2), V(hx, hy, h / 2), mat ?? plaster) } else { wall(m, c, hx, hy, h, rows: max(3, Int(h / 0.17)), mat ?? Kit.stone, wide: 0.28) }
            m.box(c + V(0, 0, h), V(hx + 0.06, hy + 0.06, 0.045), Kit.pale)
        case 2:
            wall(m, c, hx + 0.04, hy + 0.04, 0.16, rows: 1, cream); if smooth { m.box(c + V(0, 0, h / 2), V(hx, hy, h / 2), mat ?? plaster) } else { wall(m, c + V(0, 0, 0.16), hx, hy, h - 0.16, rows: Int((h - 0.16) / 0.11), mat ?? brick, wide: 0.22, r: 0.018) }
            sides { a, b in
                for e: Float in [-1, 1] { for i in 0..<Int((h - 0.2) / 0.19) { m.box(V(e * (a - 0.05), b - 0.02, 0.27 + Float(i) * 0.19), V(i % 2 == 0 ? 0.07 : 0.045, 0.065, 0.082), cream, r: 0.025) } }
                for f in 1..<max(2, floors) where floors > 1 { m.box(V(0, b + 0.01, h * Float(f) / Float(floors)), V(a + 0.03, 0.055, 0.03), cream, r: 0.02) }
            }
            m.box(c + V(0, 0, h - 0.05), V(hx + 0.05, hy + 0.05, 0.035), cream); m.box(c + V(0, 0, h + 0.02), V(hx + 0.1, hy + 0.1, 0.05), cream)
        default:
            m.box(c + V(0, 0, h / 2), V(hx - 0.02, hy - 0.02, h / 2), glass, r: 0.02)
            let d = h / Float(floors)
            sides { a, b in
                let q = bays(a), w = a / Float(q.count)
                for (i, x) in q.enumerated() {
                    m.rod(V(x + w, b, 0), V(x + w, b, h), 0.024, nil, white)
                    for f in 0..<floors where (i * 3 + f * 5) % 7 < 3 { m.box(V(x, b - 0.015, d * (Float(f) + 0.5)), V(w * 0.72, 0.02, d * 0.3), Kit.lamp, r: 0.01) }
                }
                m.box(V(-a, b, h / 2), V(0.05, 0.05, h / 2), white); m.box(V(a, b, h / 2), V(0.05, 0.05, h / 2), white)
            }
            for f in 0...floors { m.box(c + V(0, 0, d * Float(f) + (f == 0 ? 0.05 : 0)), V(hx + 0.07, hy + 0.07, 0.045), white); m.box(c + V(0, 0, d * Float(f) + (f == 0 ? 0.05 : 0)), V(hx + 0.082, hy + 0.082, 0.013), Kit.gold, r: 0.01) }
        }
    }
    /// A row of windows, one in each bay, but not where `skip` says so. Glass houses need none.
    static func row(_ m: Model, _ c: V, _ hx: Float, _ hy: Float, _ s: Int, _ z: Float, _ h: Float, _ t: Int, w: Float = 0.12, shutters: Mat? = nil, box: Bool = false, skip: (Float) -> Bool = { _ in false }) {
        guard t < 3 else { return }
        side(m, c, s) { for x in bays(s == 0 ? hx : hy) where !skip(x) { window(m, V(x, (s == 0 ? hy : hx) + 0.01, z), w, h, [Kit.oak, white, stone(2)][t], isRound: t == 2, shutters: shutters, box: box) } }
    }
    /// A roof with two slopes on a block that ends at c; its ridge runs along x, or along y.
    static func roof(_ m: Model, _ c: V, _ hx: Float, _ hy: Float, _ rise: Float, _ t: Int, _ mat: Mat, _ end: Mat, alongY: Bool = false) {
        let w = alongY ? hx : hy, l = alongY ? hy : hx, o = w + 0.13, k = rise / w
        m.put(c, z: alongY ? 0 : 90) {
            m.slab(.zero, [SIMD2(-w, 0), SIMD2(w, 0), SIMD2(0, rise)], l, end)
            gable(m, V(0, 0, rise + 0.06), o, o * k, l + 0.1, rows: max(3, Int((o * o * (1 + k * k)).squareRoot() / 0.19)), mat, trim: [Kit.wood, Kit.pale, Defences.copper, Kit.gold][t])
        }
    }
    /// A flat roof with a garden on it.
    static func garden(_ m: Model, _ c: V, _ hx: Float, _ hy: Float) {
        m.box(c + V(0, 0, 0.04), V(hx + 0.1, hy + 0.1, 0.06), white); m.box(c + V(0, 0, 0.05), V(hx + 0.113, hy + 0.113, 0.016), Kit.gold, r: 0.012); m.box(c + V(0, 0, 0.1), V(hx, hy, 0.03), lawn, r: 0.025, rough: 0.015)
        for s in 0..<2 { side(m, c, s) { let a = s == 0 ? hx : hy, b = s == 0 ? hy : hx, n = Int(a / 0.13); for i in 0..<n { bush(m, V(a * ((Float(i) * 2 + 1) / Float(n) - 1), b - 0.1, 0.1), 0.72, bloom: i % 2 == 0 ? petals[i / 2 % 4] : nil) } } }
    }
    static func disc(_ m: Model, _ p: V, _ r: Float, _ k: Mat, _ rim: Mat) { m.put(p, x: -90) { m.lathe(.zero, [SIMD2(0, -0.03), SIMD2(r, -0.03), SIMD2(r, 0.05), SIMD2(0, 0.05)], k); m.ring(V(0, 0, 0.045), r, r * 0.13, rim) } }
    static func heart(_ r: Float) -> [SIMD2<Float>] { (0..<26).map { let a = Float($0) / 26 * 2 * .pi, s = sin(a); return SIMD2(16 * s * s * s, 13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a) + 2.5) * (r / 16) } }
    /// The sign of help: a green heart with a white cross.
    static func help(_ m: Model, _ p: V, _ r: Float, _ rim: Mat) {
        disc(m, p, r, white, rim); m.slab(p + V(0, 0.07, 0), heart(r * 0.72), 0.045, green, r: 0.02)
        for q in [V(r * 0.3, 0.02, r * 0.1), V(r * 0.1, 0.02, r * 0.3)] { m.box(p + V(0, 0.115, r * 0.04), q, chalk, r: 0.012) }
    }
    static func clock(_ m: Model, _ p: V, _ r: Float, _ rim: Mat) {
        disc(m, p, r, night, rim)
        for k in 0..<12 { let a = Float(k) * .pi / 6; m.ball(p + V(sin(a) * r * 0.76, 0.055, cos(a) * r * 0.76), r * (k % 3 == 0 ? 0.085 : 0.05), chalk) }
        m.rod(p + V(0, 0.07, 0), p + V(-r * 0.42, 0.07, r * 0.26), r * 0.085, r * 0.06, Kit.gold); m.rod(p + V(0, 0.075, 0), p + V(r * 0.36, 0.075, r * 0.56), r * 0.065, r * 0.045, Kit.gold); m.ball(p + V(0, 0.08, 0), r * 0.13, Kit.gold)
    }
    static func bell(_ m: Model, _ p: V, _ s: Float) {
        m.lathe(p, [SIMD2(0, 0), SIMD2(0.15, 0), SIMD2(0.14, 0.03), SIMD2(0.105, 0.09), SIMD2(0.09, 0.18), SIMD2(0.05, 0.235), SIMD2(0, 0.24)].map { $0 * s }, Kit.gold); m.ball(p + V(0, 0, -0.015) * s, 0.04 * s, black); m.rod(p + V(0, 0, 0.23) * s, p + V(0, 0, 0.32) * s, 0.02 * s, nil, black)
    }
    /// An open place for a bell on top of a tower, with its roof.
    static func belfry(_ m: Model, _ p: V, _ a: Float, _ t: Int, _ k: Mat, rise: Float = 0.5) {
        let q = [Kit.oak, Kit.pale, stone(2), white][t], h: Float = 0.6
        m.box(p + V(0, 0, 0.03), V(a + 0.06, a + 0.06, 0.045), q); m.box(p + V(0, 0, h), V(a + 0.04, a + 0.04, 0.045), q)
        for x in [-a + 0.03, a - 0.03] { for y in [-a + 0.03, a - 0.03] { m.rod(p + V(x, y, 0.05), p + V(x, y, h), 0.042, nil, q) } }
        bell(m, p + V(0, 0, 0.17), a * 4)
        if t == 0 { gable(m, p + V(0, 0, h + rise * 0.8), a + 0.14, rise * 0.8, a + 0.1, rows: 3, thatch, trim: Kit.wood) } else { Defences.hip(m, p + V(0, 0, h + 0.04), a + 0.08, rise, rows: 4, k, ridge: t == 3 ? Kit.gold : t == 2 ? Defences.copper : Kit.pale); m.ball(p + V(0, 0, h + rise + 0.1), 0.055, Kit.gold) }
    }
    /// A flag that waves to the right.
    static func flag(_ m: Model, _ p: V, _ high: Float, _ s: Float = 1, _ k: Mat = white) {
        m.rod(p, p + V(0, 0, high), 0.022, 0.016, k); m.ball(p + V(0, 0, high + 0.02), 0.035, Kit.gold)
        for i in 0..<8 { let f = Float(i); m.box(p + V((0.03 + f * 0.05) * s, sin(f * 0.9) * 0.02 * s, high - 0.15 * s - f * 0.006), V(0.034, 0.026, 0.13 - f * 0.004) * s, Kit.tone(Kit.cloth(false), 1 + cos(f * 0.9) * 0.1), r: 0.012) }
    }
    static func steps(_ m: Model, _ p: V, _ w: Float, _ high: Float, _ n: Int, _ k: Mat) { for i in 0..<n { let z = high * Float(n - i) / Float(n + 1); m.box(p + V(0, Float(i) * 0.1, z / 2), V(w, 0.075, z / 2), Kit.tone(k, i % 2 == 0 ? 1 : 0.93), r: 0.015) } }

    // MARK: On wheels

    static func wheels(_ m: Model, _ x: Float, _ ys: [Float], _ r: Float, _ hub: Mat) { for y in ys { for e: Float in [-1, 1] { m.put(V(e * x, y, r), y: 90) { m.lathe(.zero, [SIMD2(0, -0.05), SIMD2(r, -0.05), SIMD2(r, 0.05), SIMD2(0, 0.05)], rubber, r: 0.025); m.lathe(.zero, [SIMD2(0, -0.062), SIMD2(r * 0.5, -0.062), SIMD2(r * 0.5, 0.062), SIMD2(0, 0.062)], hub) } } } }
    /// It looks along y.
    static func engine(_ m: Model, _ p: V, turn: Float, _ t: Int) {
        let k = t == 1 ? Kit.gold : chrome
        m.put(p, z: turn) {
            m.box(V(0, 0, 0.16), V(0.25, 0.58, 0.05), black); m.box(V(0, -0.2, 0.36), V(0.27, 0.42, 0.19), red, r: 0.04); m.box(V(0, 0.38, 0.41), V(0.275, 0.21, 0.26), red, r: 0.07)
            m.box(V(0, 0.565, 0.5), V(0.215, 0.035, 0.1), glass); m.box(V(0, 0.39, 0.5), V(0.284, 0.12, 0.09), glass); m.box(V(0, 0, 0.29), V(0.282, 0.585, 0.028), white, r: 0.01)
            for e: Float in [-1, 1] { for y: Float in [-0.45, -0.2, 0.02] { m.box(V(e * 0.27, y, 0.41), V(0.012, 0.095, 0.06), k, r: 0.01) }; m.ball(V(e * 0.2, 0.59, 0.24), V(0.05, 0.03, 0.05), Kit.lamp) }
            m.box(V(0, 0.62, 0.14), V(0.29, 0.05, 0.05), k); m.box(V(0, 0.585, 0.25), V(0.11, 0.025, 0.05), k)
            if t == 1 { bell(m, V(0, 0.5, 0.68), 0.5) } else { m.box(V(0, 0.42, 0.68), V(0.2, 0.05, 0.022), chrome); for e: Float in [-0.12, 0.12] { m.ball(V(e, 0.42, 0.71), V(0.07, 0.05, 0.05), sky) } }
            let w = t == 1 ? Kit.pale : chrome, a = V(0, -0.66, 0.62), b = V(0, 0.3, 0.8)
            for e: Float in [-0.11, 0.11] { m.rod(a + V(e, 0, 0), b + V(e, 0, 0), 0.024, nil, w) }; for i in 0..<8 { let q = a + (b - a) * (Float(i) + 0.5) / 8; m.rod(q - V(0.11, 0, 0), q + V(0.11, 0, 0), 0.016, nil, w) }
            m.box(V(0, 0.1, 0.64), V(0.06, 0.06, 0.09), black); wheels(m, 0.24, [-0.34, 0.36], 0.125, k)
        }
    }
    static func ambulance(_ m: Model, _ p: V, turn: Float) {
        m.put(p, z: turn) {
            m.box(V(0, 0, 0.15), V(0.24, 0.54, 0.05), black); m.box(V(0, -0.14, 0.4), V(0.265, 0.42, 0.25), white, r: 0.05); m.box(V(0, 0.38, 0.31), V(0.25, 0.2, 0.17), white, r: 0.06)
            m.put(V(0, 0.37, 0.43), x: -28) { m.box(V(0, 0.04, 0), V(0.21, 0.13, 0.09), glass, r: 0.04) }; m.box(V(0, 0.34, 0.4), V(0.256, 0.08, 0.06), glass)
            m.box(V(0, 0.01, 0.25), V(0.272, 0.56, 0.04), green, r: 0.015)
            for e: Float in [-1, 1] { for q in [V(0.012, 0.11, 0.037), V(0.012, 0.037, 0.11)] { m.box(V(e * 0.268, -0.14, 0.46), q, green, r: 0.01) }; m.ball(V(e * 0.18, 0.57, 0.27), V(0.045, 0.03, 0.045), Kit.lamp); m.ball(V(e * 0.13, 0.2, 0.68), V(0.075, 0.05, 0.045), green) }
            m.box(V(0, 0.2, 0.655), V(0.2, 0.05, 0.02), chrome); m.box(V(0, 0.58, 0.14), V(0.26, 0.04, 0.04), chrome); wheels(m, 0.225, [-0.34, 0.34], 0.115, chrome)
        }
    }

    // MARK: School

    static func letters(_ m: Model, _ p: V, _ s: Float, _ k: Mat) {
        let strokes: [[(Float, Float)]] = [[(-1.15, 0), (-0.85, 1), (-0.55, 0)], [(-1.03, 0.36), (-0.67, 0.36)], [(-0.25, 0), (-0.25, 1), (0.1, 1), (0.24, 0.78), (0.1, 0.54), (-0.25, 0.54)], [(0.1, 0.54), (0.3, 0.27), (0.1, 0), (-0.25, 0)], [(1.12, 0.84), (0.88, 1), (0.64, 0.85), (0.55, 0.5), (0.64, 0.15), (0.88, 0), (1.12, 0.16)]]
        for q in strokes { for i in 1..<q.count { m.rod(p + V(q[i - 1].0, 0, q[i - 1].1) * s, p + V(q[i].0, 0, q[i].1) * s, 0.085 * s, nil, k) } }
    }
    static func swing(_ m: Model, _ p: V, _ k: Mat, _ seat: [Mat]) {
        m.put(p) {
            for e: Float in [-0.38, 0.38] { for y: Float in [-0.17, 0.17] { m.rod(V(e * 1.06, y, 0), V(e, 0, 0.66), 0.034, nil, k) } }; m.rod(V(-0.42, 0, 0.66), V(0.42, 0, 0.66), 0.036, nil, k)
            for i in 0..<2 { let x = Float(i) * 0.34 - 0.17, y: Float = i == 0 ? 0.14 : -0.1; for e: Float in [-0.08, 0.08] { m.rod(V(x + e, 0, 0.65), V(x + e, y, 0.23), 0.012, nil, Kit.rope) }; m.box(V(x, y, 0.22), V(0.11, 0.06, 0.022), seat[i]) }
        }
    }
    static func slide(_ m: Model, _ p: V, turn: Float, _ k: Mat, _ rail: Mat) {
        m.put(p, z: turn) {
            for e: Float in [-0.12, 0.12] { m.rod(V(e, -0.46, 0), V(e, -0.28, 0.78), 0.024, nil, rail); m.rod(V(e, -0.14, 0), V(e, -0.14, 0.78), 0.024, nil, rail); m.rod(V(e, -0.28, 0.78), V(e, -0.14, 0.78), 0.024, nil, rail) }
            for i in 1..<5 { let f = Float(i) / 6; m.rod(V(-0.12, -0.46 + 0.18 * f, 0.78 * f), V(0.12, -0.46 + 0.18 * f, 0.78 * f), 0.018, nil, rail) }
            m.box(V(0, -0.21, 0.56), V(0.13, 0.1, 0.025), k)
            m.put(V(0, 0.13, 0.33), x: -39.5) { m.box(.zero, V(0.125, 0.37, 0.022), k); for e: Float in [-0.13, 0.13] { m.box(V(e, 0, 0.035), V(0.02, 0.37, 0.05), Kit.tone(k, 0.9)) } }; m.box(V(0, 0.46, 0.09), V(0.125, 0.08, 0.022), k)
        }
    }
    static func seesaw(_ m: Model, _ p: V, turn: Float, _ k: Mat) {
        m.put(p, z: turn) { m.rod(V(0, -0.1, 0.02), V(0, 0, 0.2), 0.04, nil, Kit.oak); m.rod(V(0, 0.1, 0.02), V(0, 0, 0.2), 0.04, nil, Kit.oak); m.put(V(0, 0, 0.22), y: 14) { m.box(.zero, V(0.48, 0.065, 0.025), k); for e: Float in [-1, 1] { m.rod(V(e * 0.3, 0, 0), V(e * 0.3, 0, 0.14), 0.016, nil, black); m.rod(V(e * 0.3, -0.07, 0.14), V(e * 0.3, 0.07, 0.14), 0.016, nil, black); m.box(V(e * 0.42, 0, 0.035), V(0.055, 0.075, 0.015), red) } } }
    }
    static func rainbow(_ m: Model, _ p: V, turn: Float) { m.put(p, z: turn) { for (i, k) in [red, yellow, green, sky].enumerated() { let r = 0.44 - Float(i) * 0.072; for j in 0..<12 { let a = Float(j) / 12 * .pi, b = Float(j + 1) / 12 * .pi; m.rod(V(cos(a) * r, 0, sin(a) * r), V(cos(b) * r, 0, sin(b) * r), 0.038, nil, k) } } } }
    static func bricks(_ m: Model, _ p: V) { for (i, q) in [V(0, 0, 0.08), V(0.18, 0.02, 0.08), V(0.09, 0, 0.235)].enumerated() { m.put(p + q, z: [8, -14, 20][i]) { m.box(.zero, V(0.078, 0.078, 0.078), [red, sky, yellow][i], r: 0.02); m.ball(V(0, 0.078, 0), V(0.035, 0.01, 0.035), chalk) } } }

    static func school(_ t: Int) -> Model {
        let m = Model(); m.luck = Luck(100 + t); Kit.yard(m, 3)
        let c = V(1.5, 0.84, 0), hx: Float = 1.2, hy: Float = 0.56, h: Float = [0.76, 0.92, 1.5, 1.4][t], k = [thatch, tile, blue, teal][t]
        m.box(V(1.5, 1.5, 0.03), V(1.36, 1.36, 0.03), lawn, r: 0.03, rough: 0.02)
        for x: Float in [0.74, 2.28] { m.box(V(x, 2.28, 0.05), V(0.52, 0.42, 0.02), sand, r: 0.018, rough: 0.012) }
        block(m, c, hx, hy, h, t, floors: 2)
        for z in t == 2 ? [0.27, 0.9] : [0.3] as [Float] { row(m, c, hx, hy, 0, z, t == 2 ? 0.38 : 0.33, t, w: 0.14, box: t == 1) { abs($0) < 0.2 }; row(m, c, hx, hy, 1, z, t == 2 ? 0.38 : 0.33, t, w: 0.14) }
        if t < 3 { roof(m, c + V(0, 0, h), hx, hy, [0.62, 0.62, 0.5][t], t, k, [clay, Kit.stone, brick][t]) } else { garden(m, c + V(0, 0, h), hx, hy); tree(m, c + V(0.75, -0.1, h + 0.1), 0.62); tree(m, c + V(-0.8, -0.1, h + 0.1), 0.55, Mat(color: rgb(0x8BC34A), stuff: .leaf)) }
        // The bell tower stands before the house, and one goes in through it
        let q = V(1.5, 1.42, 0), a: Float = 0.32, th: Float = [1.36, 1.72, 2.2, 2.25][t]
        if t < 3 { block(m, q, a, a, th, t) } else { m.box(q + V(0, 0, th / 2), V(a, a, th / 2), white, r: 0.04); for s in 0..<2 { side(m, q, s) { m.box(V(0, a, 1.62), V(0.09, 0.02, 0.42), glass); for e: Float in [-0.11, 0.11] { m.box(V(e, a + 0.01, 1.62), V(0.016, 0.02, 0.44), Kit.gold, r: 0.01) } } } }
        side(m, q, 0) {
            door(m, V(0, a + 0.02, 0.05), 0.15, 0.5, [Mat(color: rgb(0x2FA79A), stuff: .wood), Mat(color: rgb(0x3D8F9E), stuff: .wood), teal, teal][t], trim(t)); m.box(V(0, a + 0.14, 0.03), V(0.24, 0.13, 0.04), stone(t))
            m.box(V(0, a + 0.05, 0.84), V(0.36, 0.035, 0.18), t == 3 ? Kit.gold : t == 2 ? stone(2) : Kit.pale); m.box(V(0, a + 0.065, 0.84), V(0.32, 0.035, 0.14), board); letters(m, V(0, a + 0.1, 0.755), 0.17, chalk)
            if t < 3 { window(m, V(0, a + 0.02, t == 0 ? 1.1 : t == 1 ? 1.24 : 1.4), 0.085, t == 0 ? 0.16 : 0.28, trim(t), isRound: true) }; if t == 2 { window(m, V(0, a + 0.02, 1.84), 0.07, 0.16, trim(2), isRound: true) }
        }
        belfry(m, q + V(0, 0, th), a - 0.02, t, k, rise: [0.5, 0.56, 0.72, 0.5][t])
        path(m, V(1.5, 1.92, 0), V(1.5, 2.9, 0), t, wide: 0.17)
        // The yard
        swing(m, V(0.72, 2.3, 0.06), [Kit.wood, Kit.oak, red, white][t], [t == 0 ? Kit.pale : yellow, t == 0 ? Kit.pale : sky])
        switch t {
        case 0: seesaw(m, V(2.28, 2.36, 0.06), turn: 20, Kit.pale); bush(m, V(2.72, 1.72, 0.04), 1, bloom: petals[1])
        case 1: slide(m, V(2.1, 2.3, 0.06), turn: -25, yellow, Kit.oak); bricks(m, V(2.48, 2.5, 0.06))
        case 2: slide(m, V(2.06, 2.28, 0.06), turn: -25, yellow, red); seesaw(m, V(2.56, 2.34, 0.06), turn: 70, sky)
        default: slide(m, V(2.0, 2.24, 0.06), turn: -20, teal, Kit.gold); rainbow(m, V(2.48, 2.12, 0.06), turn: -38); bricks(m, V(2.4, 2.56, 0.06))
        }
        for s in [(0.16, 1.2), (1.8, 2.84)] as [(Float, Float)] { fence(m, V(s.0, 2.84, 0.03), V(s.1, 2.84, 0.03), t) }; fence(m, V(2.84, 2.84, 0.03), V(2.84, 1.6, 0.03), t)
        if t > 0 { for x: Float in [1.2, 1.8] { street(m, V(x, 2.84, 0.03), t) } }; for i in 0..<4 { let x: Float = [0.4, 0.75, 2.2, 2.6][i]; bush(m, V(x, 1.6, 0.04), 0.85, bloom: petals[i]) }
        return m
    }

    // MARK: Hospital

    static func hospital(_ t: Int) -> Model {
        let m = Model(); m.luck = Luck(120 + t); Kit.yard(m, 3)
        let a = V(0.78, 1.34, 0), b = V(1.78, 0.78, 0), ha: Float = [0.78, 0.98, 1.45, 0.95][t], hb: Float = [0.78, 0.98, 1.95, 2.5][t], ax: Float = 0.52, ay: Float = 1.08, bx: Float = 1.0, by: Float = 0.52
        let mat = [lime, lime, lime, white][t], k = [thatch, mint, mint, mint][t], rim = [Kit.pale, Kit.pale, green, Kit.gold][t]
        m.box(V(1.5, 1.5, 0.03), V(1.36, 1.36, 0.03), lawn, r: 0.03, rough: 0.02)
        block(m, b, bx, by, hb, t, mat, floors: t == 3 ? 5 : 3, smooth: true); block(m, a, ax, ay, ha, t, mat, floors: 2, smooth: true)
        for z in t == 2 ? [0.26, 0.9] : [0.3] as [Float] { let high: Float = t == 2 ? 0.34 : 0.33; row(m, a, ax, ay, 0, z, high, t, w: 0.11, shutters: t == 1 ? green : nil); row(m, a, ax, ay, 1, z, high, t, w: 0.11) { $0 > 0.1 } }
        for z in t == 2 ? [0.26, 0.82, 1.45] : [0.3] as [Float] { row(m, b, bx, by, 0, z, 0.32, t, w: 0.11) { $0 < -0.4 || (z < 0.5 && abs($0 - 0.25) < 0.2) }; row(m, b, bx, by, 1, z, 0.32, t, w: 0.11, shutters: nil) }
        if t < 3 {
            roof(m, b + V(0, 0, hb), bx, by, [0.58, 0.58, 0.5][t], t, k, mat); roof(m, a + V(0, 0, ha), ax, ay, [0.66, 0.66, 0.6][t], t, k, mat, alongY: true)
            side(m, a, 0) { help(m, V(0, ay + 0.1, ha + [0.12, 0.12, 0.14][t]), [0.33, 0.35, 0.39][t], rim) }
        } else {
            garden(m, a + V(0, 0, ha), ax, ay); garden(m, b + V(0, 0, hb), bx, by)
            // A place to land on, and the heart high above the town
            let q = a + V(0, 0.42, ha + 0.12); m.lathe(q, [SIMD2(0, 0), SIMD2(0.4, 0), SIMD2(0.4, 0.05), SIMD2(0, 0.05)], white); m.ring(q + V(0, 0, 0.075), 0.33, 0.022, green); for g in [V(0.2, 0.065, 0.015), V(0.065, 0.2, 0.015)] { m.box(q + V(0, 0, 0.08), g, green, r: 0.01) }
            side(m, a, 0) { m.box(V(0, ay + 0.05, 0.5), V(0.2, 0.03, 0.2), white); help(m, V(0, ay + 0.1, 0.52), 0.27, Kit.gold) }
            for e: Float in [-0.25, 0.25] { m.rod(b + V(e, 0.3, hb + 0.08), b + V(e, 0.3, hb + 0.4), 0.035, nil, Kit.gold) }; help(m, b + V(0, 0.34, hb + 0.62), 0.46, Kit.gold)
            tree(m, b + V(0.72, -0.05, hb + 0.1), 0.55)
        }
        // The entrance, wide and under a green roof
        side(m, b, 0) {
            let x: Float = 0.25, f = [Kit.oak, Kit.pale, stone(2), Kit.gold][t]
            if t < 2 { door(m, V(x, by + 0.02, 0.05), 0.17, 0.52, green, f) } else { m.box(V(x, by + 0.03, 0.27), V(0.27, 0.05, 0.27), f); for e: Float in [-0.12, 0.12] { m.box(V(x + e, by + 0.05, 0.26), V(0.105, 0.05, 0.23), Kit.lamp) } }
            m.put(V(x, by + 0.24, 0.66), x: -9) { m.box(.zero, V(0.38, 0.24, 0.035), green); for i in 0..<3 where t < 3 { m.box(V(Float(i) * 0.25 - 0.25, 0, 0.012), V(0.055, 0.243, 0.03), white, r: 0.01) } }
            for e: Float in [-0.32, 0.32] { m.rod(V(x + e, by + 0.42, 0.04), V(x + e, by + 0.42, 0.62), 0.03, nil, [Kit.oak, white, white, Kit.gold][t]) }; m.box(V(x, by + 0.22, 0.03), V(0.36, 0.24, 0.04), stone(t))
        }
        if t < 2 {
            path(m, V(2.03, 1.78, 0), V(2.03, 2.9, 0), t, wide: 0.17)
            // Herbs for the sick, in beds
            for i in 0..<3 { let y = 1.86 + Float(i) * 0.3; m.box(V(1.6, y, 0.06), V(0.2, 0.1, 0.045), Kit.tone(Kit.oak, 0.85), r: 0.03); for j in 0..<4 { let p = V(1.47 + Float(j) * 0.09, y, 0.1); if i == 1 { flower(m, p, petals[3]) } else { m.ball(p, 0.055, Kit.tone(leaf, m.luck.any(0.9, 1.35)), rough: 0.02) } } }
            bench(m, V(2.5, 1.55, 0.05), turn: 0, t); tree(m, V(2.7, 2.72, 0.03), 0.62)
        } else {
            m.box(V(2.12, 2.14, 0.05), V(0.74, 0.34, 0.025), road, r: 0.02); for i in 0..<5 { m.box(V(1.56 + Float(i) * 0.28, 2.44, 0.07), V(0.08, 0.018, 0.012), chalk, r: 0.008) }
            ambulance(m, V(2.1, 2.12, 0.075), turn: -90); for i in 0..<5 { bush(m, V(1.5 + Float(i) * 0.27, 2.7, 0.04), 0.85, bloom: petals[(i + 2) % 4]) }; street(m, V(1.45, 1.55, 0.03), t); street(m, V(2.78, 1.6, 0.03), t)
        }
        for i in 0..<4 { bush(m, V(0.4 + Float(i) * 0.25, 2.62, 0.04), 0.8, bloom: petals[i % 2 == 0 ? 2 : 0]) }
        return m
    }

    // MARK: Firehouse

    static func flame(_ r: Float) -> [SIMD2<Float>] { [(0, -0.95), (0.5, -0.8), (0.74, -0.35), (0.72, 0.1), (0.56, 0.62), (0.38, 0.12), (0.2, 0.55), (-0.04, 1.15), (-0.2, 0.5), (-0.36, 0.1), (-0.58, 0.45), (-0.74, 0), (-0.72, -0.4), (-0.48, -0.8)].map { SIMD2(Float($0.0), Float($0.1)) * r } }
    static func firehouse(_ t: Int) -> Model {
        let m = Model(); m.luck = Luck(140 + t); Kit.yard(m, 3)
        let c = V(1.8, 0.92, 0), hx: Float = 1.02, hy: Float = 0.68, h: Float = [1.0, 1.05, 1.6, 1.65][t], q = V(0.5, 0.86, 0), a: Float = 0.31, th: Float = [1.95, 2.2, 2.6, 2.7][t], k = [thatch, tile, Kit.tone(tile, 0.86), red][t]
        m.box(V(1.5, 1.5, 0.03), V(1.36, 1.36, 0.03), lawn, r: 0.03, rough: 0.02)
        m.box(V(1.8, 2.24, 0.045), V(1.0, 0.62, 0.025), [Kit.earth, Kit.stone, road, road][t], r: 0.02, rough: t == 0 ? 0.015 : 0)
        if t > 1 { for x: Float in [0.86, 1.8, 2.74] { m.box(V(x, 2.24, 0.068), V(0.025, 0.56, 0.01), yellow, r: 0.006) } }
        block(m, c, hx, hy, h, t, floors: 2)
        row(m, c, hx, hy, 1, 0.34, 0.34, t, w: 0.12); if t == 2 { row(m, c, hx, hy, 0, 1.02, 0.34, t, w: 0.13); row(m, c, hx, hy, 1, 1.02, 0.34, t, w: 0.13) }
        side(m, c, 0) { for x: Float in [-0.5, 0.5] {
            m.box(V(x, hy + 0.02, 0.44), V(0.45, 0.05, 0.45), t == 0 ? Kit.oak : t == 3 ? white : Kit.pale); m.box(V(x, hy + 0.035, 0.42), V(0.385, 0.05, 0.42), Kit.dark)
            if x < 0 {
                // The door that is shut: planks and a brace, later panels with windows
                for i in 0..<6 { m.box(V(x + (Float(i) - 2.5) * 0.128, hy + 0.06, 0.42), V(0.061, 0.045, 0.41), Kit.tone(red, i % 2 == 0 ? 1 : 0.92), r: 0.012) }
                if t < 2 { for e: Float in [-1, 1] { let p = V(x + e * 0.19, hy + 0.11, 0); for z: Float in [0.1, 0.5] { m.box(p + V(0, 0, z), V(0.18, 0.018, 0.03), white) }; m.rod(p + V(-0.15 * e, 0, 0.13), p + V(0.15 * e, 0, 0.47), 0.026, nil, white) } } else { for z: Float in [0.22, 0.42] { m.box(V(x, hy + 0.1, z), V(0.37, 0.012, 0.014), Kit.tone(red, 0.65), r: 0.008) } }
                for i in 0..<3 { m.box(V(x + Float(i - 1) * 0.24, hy + 0.1, 0.66), V(0.085, 0.02, 0.075), white); m.box(V(x + Float(i - 1) * 0.24, hy + 0.112, 0.66), V(0.065, 0.02, 0.055), Kit.lamp, r: 0.01) }
            } else if t < 2 { m.box(V(x - 0.42, hy + 0.24, 0.43), V(0.03, 0.2, 0.39), red); for z: Float in [0.16, 0.7] { m.box(V(x - 0.385, hy + 0.24, z), V(0.015, 0.19, 0.03), white, r: 0.01) } } else { m.box(V(x, hy + 0.07, 0.79), V(0.38, 0.05, 0.05), red); m.box(V(x, hy + 0.075, 0.73), V(0.385, 0.055, 0.016), yellow, r: 0.01) }
        } }
        if t == 0 {
            // No engine yet: a barrel with a pump on a cart
            m.put(V(2.3, 1.98, 0.06)) {
                m.box(V(0, 0, 0.19), V(0.2, 0.36, 0.03), Kit.pale); wheels(m, 0.24, [-0.2, 0.2], 0.14, Kit.oak); m.lathe(V(0, -0.05, 0.22), [SIMD2(0, 0), SIMD2(0.17, 0), SIMD2(0.21, 0.19), SIMD2(0.17, 0.38), SIMD2(0, 0.38)], red); for z: Float in [0.29, 0.53] { m.ring(V(0, -0.05, z), 0.186, 0.02, Kit.iron) }
                m.rod(V(0, -0.05, 0.6), V(0, -0.05, 0.76), 0.035, nil, Kit.iron); m.rod(V(-0.26, -0.05, 0.84), V(0.26, -0.05, 0.7), 0.025, nil, Kit.pale); m.rod(V(-0.1, 0.3, 0.2), V(-0.1, 0.72, 0.1), 0.025, nil, Kit.oak); m.rod(V(0.1, 0.3, 0.2), V(0.1, 0.72, 0.1), 0.025, nil, Kit.oak); m.put(V(0, 0.27, 0.27)) { m.ring(.zero, 0.07, 0.03, Kit.rope); m.ring(V(0, 0, 0.05), 0.065, 0.03, Kit.rope) }
            }
            for i in 0..<4 { let p = V(1.0 + Float(i) * 0.24, 1.86, 0.07); m.lathe(p, [SIMD2(0, 0), SIMD2(0.065, 0), SIMD2(0.09, 0.15), SIMD2(0, 0.15)], red); m.lathe(p + V(0, 0, 0.14), [SIMD2(0, 0), SIMD2(0.07, 0), SIMD2(0.07, 0.02), SIMD2(0, 0.02)], water, r: 0.004) }
        } else { engine(m, V(2.3, 2.0, 0.07), turn: 0, t) }
        // Roof, and the sign of the flame
        func sign(_ p: V, _ r: Float) { disc(m, p, r, red, Kit.gold); m.slab(p + V(0, 0.06, 0), flame(r * 0.76), 0.03, yellow, r: 0.008); m.slab(p + V(0, 0.085, -r * 0.24), flame(r * 0.36), 0.03, Defences.copper, r: 0.008) }
        if t < 2 { roof(m, c + V(0, 0, h), hx, hy, 0.66, t, k, t == 0 ? clay : Kit.stone); roof(m, c + V(0, 0.34, h), 0.42, 0.42, 0.5, t, k, t == 0 ? clay : Kit.stone, alongY: true); sign(c + V(0, 0.84, h + 0.14), 0.23) } else if t == 2 {
            m.box(c + V(0, 0, h + 0.1), V(hx, hy, 0.05), Kit.tone(road, 0.9)); for x: Float in [-0.45, 0.45] { m.box(c + V(x, -0.08, h + 0.2), V(0.3, 0.3, 0.07), stone(2)); m.box(c + V(x, -0.08, h + 0.25), V(0.25, 0.25, 0.05), glass); for g in [V(0.25, 0.018, 0.055), V(0.018, 0.25, 0.055)] { m.box(c + V(x, -0.08, h + 0.255), g, stone(2)) } }; for s in 0..<4 { m.put(c, z: Float(s) * 90) { let x = s % 2 == 0 ? hx : hy, y = s % 2 == 0 ? hy : hx; m.box(V(0, y, h + 0.15), V(x + 0.05, 0.06, 0.12), brick); m.box(V(0, y, h + 0.28), V(x + 0.1, 0.09, 0.03), stone(2)) } }
            m.slab(c + V(0, hy + 0.03, h + 0.05), arch(0.42, 0.62), 0.08, stone(2)); sign(c + V(0, hy + 0.14, h + 0.3), 0.26)
        } else { garden(m, c + V(0, 0, h), hx, hy); m.box(c + V(0, 0, 0.93), V(hx + 0.1, hy + 0.1, 0.06), red); tree(m, c + V(0.6, -0.15, h + 0.1), 0.6); m.box(c + V(0, hy + 0.1, h + 0.05), V(0.14, 0.05, 0.2), white); sign(c + V(0, hy + 0.17, h + 0.12), 0.31) }
        // The tower, where the hoses hang to dry
        if t < 3 { block(m, q, a, a, th, t) } else { m.box(q + V(0, 0, th / 2), V(a, a, th / 2), white, r: 0.04); for z: Float in [0.93, 2.5] { m.box(q + V(0, 0, z), V(a + 0.02, a + 0.02, 0.06), red) }; side(m, q, 1) { m.box(V(0, a, 2.0), V(0.1, 0.02, 0.32), glass) } }
        side(m, q, 0) {
            door(m, V(0, a + 0.02, 0.05), 0.13, 0.46, red, trim(t)); m.box(V(0, a + 0.06, th - 0.16), V(0.26, 0.09, 0.03), trim(t))
            for i in 0..<3 { let x = Float(i - 1) * 0.15, z: Float = [0.9, 0.76, 1.0][i]; m.rod(V(x, a + 0.11, th - 0.14), V(x, a + 0.11, z), 0.036, nil, Kit.tone(yellow, i == 1 ? 0.92 : 1)); m.rod(V(x, a + 0.11, z), V(x, a + 0.11, z - 0.1), 0.042, 0.022, Kit.gold) }
        }
        if t < 3 { side(m, q, 1) { window(m, V(0, a + 0.02, th - 0.62), 0.085, 0.24, trim(t), isRound: true) } }
        belfry(m, q + V(0, 0, th), a - 0.02, t, k, rise: [0.5, 0.56, 0.62, 0.42][t])
        // A hydrant, and a hedge beside it
        if t > 0 { let p = V(0.52, 2.3, 0.05); m.lathe(p, [SIMD2(0, 0), SIMD2(0.11, 0), SIMD2(0.11, 0.04), SIMD2(0.075, 0.05), SIMD2(0.075, 0.25), SIMD2(0.095, 0.26), SIMD2(0.07, 0.34), SIMD2(0, 0.37)], red); m.rod(p + V(-0.12, 0, 0.19), p + V(0.12, 0, 0.19), 0.035, nil, yellow); m.rod(p, p + V(0, 0.11, 0.19), 0.04, nil, yellow); m.ball(p + V(0, 0, 0.38), 0.03, yellow) } else { tree(m, V(0.48, 2.3, 0.03), 0.8) }
        path(m, V(0.5, 1.4, 0), V(0.5, t == 0 ? 1.8 : 2.0, 0), t); for i in 0..<3 { bush(m, V(0.3 + Float(i) * 0.19, 2.68, 0.04), 0.85, bloom: petals[i]) }; if t > 0 { street(m, V(0.76, 2.78, 0.03), t) }
        return m
    }

    // MARK: Town hall

    static func townhall(_ t: Int) -> Model {
        let m = Model(); m.luck = Luck(160 + t); Kit.yard(m, 3)
        let z0: Float = [0.14, 0.2, 0.26, 0.26][t], c = V(1.5, 0.96, z0), hx: Float = 1.16, hy: Float = 0.62, h: Float = [0.86, 1.0, 1.3, 1.3][t], marble = Mat(color: rgb(0xF6E8CC), stuff: .stone, shine: 0.25)
        let mat = [clay, Kit.stone, marble, white][t], k = [thatch, tile, blue, teal][t], base = [Defences.field, Kit.stone, stone(2), white][t], top = z0 + h
        m.box(V(1.5, 1.5, 0.03), V(1.36, 1.36, 0.03), lawn, r: 0.03, rough: 0.02); if t > 0 { m.box(V(1.5, 2.55, 0.045), V(1.0, 0.33, 0.025), Kit.tone(stone(t), 0.9), r: 0.02) }
        m.box(V(1.5, 0.96, z0 / 2), V(hx + 0.12, hy + 0.1, z0 / 2), base); m.box(V(1.5, 1.86, z0 / 2), V(0.86, 0.36, z0 / 2), base); steps(m, V(1.5, 2.26, 0), 0.8, z0, t == 0 ? 2 : 3, base)
        block(m, c, hx, hy, h, t, mat, floors: 2)
        for z in t == 2 ? [0.24, 0.82] : [0.3] as [Float] { row(m, c, hx, hy, 0, z, 0.36, t, w: 0.13) { abs($0) < 0.8 }; row(m, c, hx, hy, 1, z, 0.36, t, w: 0.12) }
        side(m, c, 0) { door(m, V(0, hy + 0.02, 0), 0.19, 0.62, [Mat(color: rgb(0x2FA79A), stuff: .wood), teal, teal, teal][t], trim(t)); for e: Float in [-0.35, 0.35] { lantern(m, V(e, hy + 0.1, 0.5), 0.9, t == 3 ? Kit.gold : black) } }
        if t < 3 { roof(m, c + V(0, 0, h), hx, hy, [0.6, 0.56, 0.5][t], t, k, mat) } else { garden(m, c + V(0, 0, h), hx, hy) }
        // The porch: columns and a gable over them
        let y: Float = 2.08, deep: Float = 0.34, at: [Float] = t < 2 ? [-0.7, -0.28, 0.28, 0.7] : [-0.72, -0.5, -0.27, 0.27, 0.5, 0.72]
        for x in at {
            let p = V(1.5 + x, y, z0), r: Float = t < 2 ? 0.085 : 0.07
            if t == 0 { Defences.log(m, p, p + V(0, 0, h - 0.04), r, Kit.wood) } else {
                m.lathe(p, [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r * 0.84, h - 0.08), SIMD2(0, h - 0.08)], base); m.box(p + V(0, 0, 0.035), V(r + 0.035, r + 0.035, 0.035), base); m.ring(p + V(0, 0, 0.09), r, 0.025, t == 3 ? Kit.gold : base); m.ring(p + V(0, 0, h - 0.14), r * 0.9, 0.025, t == 3 ? Kit.gold : base); m.box(p + V(0, 0, h - 0.09), V(r + 0.035, r + 0.035, 0.035), base)
            }
        }
        m.box(V(1.5, 1.84, top), V(0.84, deep, 0.07), t == 0 ? Kit.oak : base); if t == 3 { m.box(V(1.5, 1.84, top), V(0.85, deep + 0.012, 0.016), Kit.gold, r: 0.01) }
        roof(m, V(1.5, 1.8, top + 0.05), 0.76, 0.34, 0.42, t, k, mat, alongY: true)
        m.slab(V(1.5, 2.15, top + 0.2), (0..<6).map { let b = (Float($0) + 0.5) * .pi / 3; return SIMD2(0.11 * cos(b), 0.11 * sin(b)) }, 0.03, t == 0 ? Kit.pale : Kit.gold)
        // Cloth between the outer columns
        for e: Float in [-1, 1] { let x = 1.5 + e * (t < 2 ? 0.49 : 0.385), w: Float = t < 2 ? 0.1 : 0.075; m.slab(V(x, y, top - 0.62), [SIMD2(-w, 0), SIMD2(0, 0.08), SIMD2(w, 0), SIMD2(w, 0.56), SIMD2(-w, 0.56)], 0.018, Kit.cloth(false)); m.ball(V(x, y + 0.02, top - 0.32), V(0.045, 0.012, 0.045), Kit.gold) }
        // The clock tower
        let q = V(1.5, 0.98, 0), a: Float = 0.34, th: Float = [2.14, 2.5, 2.95, 3.0][t], low = top - 0.1
        if t == 0 { m.box(q + V(0, 0, (low + th) / 2), V(a, a, (th - low) / 2), clay); for s in 0..<2 { side(m, q, s) { for e in [-a, a] { m.rod(V(e, a, low), V(e, a, th), 0.05, nil, Kit.oak) }; for z in [th - 0.58, th] { m.rod(V(-a, a, z), V(a, a, z), 0.045, nil, Kit.oak) } } } } else if t < 3 { wall(m, q + V(0, 0, low), a, a, th - low, rows: Int((th - low) / 0.15), mat, wide: 0.24, r: 0.02); for z in [th - 0.62, th] { m.box(q + V(0, 0, z), V(a + 0.06, a + 0.06, 0.04), t == 1 ? Kit.pale : stone(2)) } } else { m.box(q + V(0, 0, (low + th) / 2), V(a, a, (th - low) / 2), white, r: 0.04); for z in [th - 0.62, th] { m.box(q + V(0, 0, z), V(a + 0.06, a + 0.06, 0.035), Kit.gold) } }
        for s in 0..<2 { side(m, q, s) { clock(m, V(0, a + 0.05, th - 0.3), 0.25, t == 0 ? Kit.pale : t == 3 ? Kit.gold : t == 2 ? Kit.gold : Kit.pale); if t > 1 { for e: Float in [-0.14, 0.14] { window(m, V(e, a + 0.01, th - 0.98), 0.065, 0.24, trim(t), isRound: true) } } } }
        var tip = th
        if t < 2 { Defences.hip(m, q + V(0, 0, th + 0.03), a + 0.1, [0.5, 0.66][t], rows: 4, k, ridge: t == 0 ? Kit.wood : Kit.pale); tip += [0.5, 0.68][t] } else {
            let dome = t == 2 ? mint : Kit.gold
            m.lathe(q + V(0, 0, th + 0.03), [SIMD2(0, 0), SIMD2(0.33, 0), SIMD2(0.33, 0.1), SIMD2(0, 0.1)], t == 2 ? stone(2) : white)
            m.lathe(q + V(0, 0, th + 0.12), [SIMD2(0, 0)] + (0...9).map { let b = Float($0) / 9 * .pi / 2; return SIMD2(0.35 * cos(b), 0.4 * sin(b)) }, dome)
            for i in 0..<10 { let b = Float(i) * .pi / 5; for j in 0..<6 { let u = Float(j) / 6 * 1.45, v = Float(j + 1) / 6 * 1.45; m.rod(q + V(cos(b) * cos(u) * 0.355, sin(b) * cos(u) * 0.355, th + 0.12 + sin(u) * 0.405), q + V(cos(b) * cos(v) * 0.355, sin(b) * cos(v) * 0.355, th + 0.12 + sin(v) * 0.405), 0.018, nil, t == 2 ? Kit.gold : white) } }
            m.lathe(q + V(0, 0, th + 0.5), [SIMD2(0, 0), SIMD2(0.09, 0), SIMD2(0.08, 0.12), SIMD2(0, 0.16)], t == 2 ? Kit.gold : white); tip += 0.62
        }
        flag(m, q + V(0, 0, tip - 0.02), 0.6, 1.25, t == 0 ? Kit.oak : Kit.gold)
        for x: Float in [0.38, 2.5] { m.box(V(x, 2.32, 0.07), V(0.1, 0.1, 0.06), base); flag(m, V(x, 2.32, 0.1), 1.35, 1.45, t == 0 ? Kit.oak : t == 3 ? Kit.gold : white) }
        if t == 0 { path(m, V(1.5, 2.5, 0), V(1.5, 2.92, 0), 0, wide: 0.2) } else { for x: Float in [0.62, 2.38] { street(m, V(x, 2.72, 0.05), t) } }
        for e: Float in [-1, 1] { for i in 0..<3 { bush(m, V(1.5 + e * (0.98 + Float(i) * 0.15), 1.86 + Float(i % 2) * 0.05, 0.04), 0.9, bloom: petals[(i + t) % 4]) } }; if t > 1 { for x: Float in [0.24, 2.76] { tree(m, V(x, 2.08, 0.03), 0.5) } }
        return m
    }

    // MARK: Monument

    /// A block with six sides; p: the middle of its foot.
    static func hex(_ m: Model, _ p: V, _ r: Float, _ high: Float, _ k: Mat, round: Float = 0.02) { m.put(p + V(0, 0, high / 2), x: -90) { m.slab(.zero, (0..<6).map { let a = Float($0) * .pi / 3; return SIMD2(r * cos(a), r * sin(a)) }, high / 2, k, r: round) } }
    /// It looks along y.
    static func bee(_ m: Model, _ p: V, turn: Float, _ s: Float, _ gold: Mat, _ dark: Mat, _ wing: Mat) {
        func r(_ z: Float) -> Float { 0.235 * max(0, 1 - pow((z + 0.25) / 0.34, 2)).squareRoot() }
        m.put(p, z: turn, x: 8, scale: s) {
            m.put(V(0, 0, 0.34), x: -90) {
                func piece(_ a: Float, _ b: Float, _ more: Float, _ k: Mat) { m.lathe(.zero, [SIMD2(0, a)] + (0...8).map { let z = a + (b - a) * Float($0) / 8; return SIMD2(r(z) + more, z) } + [SIMD2(0, b)], k, r: 0.008) }
                piece(-0.585, 0.08, 0, gold); for (a, b) in [(-0.52, -0.45), (-0.37, -0.27), (-0.18, -0.08)] as [(Float, Float)] { piece(a, b, 0.012, dark) }
                m.rod(V(0, 0, -0.57), V(0, 0.01, -0.7), 0.035, 0.006, dark)
            }
            m.ball(V(0, 0.14, 0.37), V(0.2, 0.19, 0.19), gold, rough: 0.012); m.ball(V(0, 0.4, 0.39), V(0.165, 0.145, 0.155), gold)
            for e: Float in [-1, 1] {
                m.ball(V(e * 0.1, 0.475, 0.42), V(0.062, 0.05, 0.075), dark); m.ball(V(e * 0.105, 0.52, 0.45), 0.018, chalk)
                m.rod(V(e * 0.06, 0.45, 0.52), V(e * 0.1, 0.53, 0.66), 0.02, nil, dark); m.rod(V(e * 0.1, 0.53, 0.66), V(e * 0.14, 0.63, 0.7), 0.02, nil, dark); m.ball(V(e * 0.14, 0.63, 0.7), 0.038, gold)
                for i in 0..<3 { let y = 0.24 - Float(i) * 0.12, f = V(e * 0.26, y + [0.06, 0, -0.1][i], 0.13); m.rod(V(e * 0.12, y, 0.27), f, 0.028, nil, dark); m.rod(f, V(e * 0.24, f.y + 0.01, 0), 0.026, 0.02, dark) }
                // Two wings on each side, lifted
                m.put(V(e * 0.08, 0.14, 0.53), z: e * -28, y: e * -40) { m.ball(V(e * 0.32, 0, 0), V(0.34, 0.15, 0.022), wing); m.rod(V(0, 0.07, 0), V(e * 0.55, 0.08, 0), 0.018, 0.01, gold); m.rod(V(0, 0, 0.01), V(e * 0.56, -0.02, 0.01), 0.014, 0.008, gold) }
                m.put(V(e * 0.08, 0.02, 0.51), z: e * 22, y: e * -26) { m.ball(V(e * 0.23, 0, 0), V(0.24, 0.11, 0.02), wing); m.rod(V(0, 0, 0.01), V(e * 0.4, 0, 0.01), 0.013, 0.008, gold) }
            }
        }
    }
    static func monument(_ t: Int) -> Model {
        let m = Model(), c = V(1, 1, 0); m.luck = Luck(180 + t); Kit.yard(m, 2)
        m.box(V(1, 1, 0.03), V(0.88, 0.88, 0.035), lawn, r: 0.035, rough: 0.025)
        let base = [Defences.field, Kit.stone, stone(2), white][t], band = t == 0 ? Kit.pale : t == 1 ? Defences.copper : Kit.gold, high: Float = [0.62, 0.78, 0.95, 1.05][t], honey = Mat(color: rgb(0xF2A51E), stuff: .gloss, shine: 0.8)
        for a in 0..<2 { path(m, c + (a == 0 ? V(0, 0.6, 0) : V(0.6, 0, 0)), c + (a == 0 ? V(0, 0.92, 0) : V(0.92, 0, 0)), t, wide: 0.16) }
        if t == 3 {
            // The plinth stands in water
            hex(m, c, 0.82, 0.16, white); hex(m, c + V(0, 0, 0.155), 0.74, 0.02, water, round: 0.005); for i in 0..<6 { let a = Float(i) * .pi / 3, b = a + .pi / 3, p = c + V(cos(a) * 0.79, sin(a) * 0.79, 0.17); m.rod(p, c + V(cos(b) * 0.79, sin(b) * 0.79, 0.17), 0.035, nil, Kit.gold); let j = c + V(cos(a + 0.52) * 0.56, sin(a + 0.52) * 0.56, 0.17); m.rod(j, j + V(0, 0, 0.2), 0.022, 0.014, foam); m.ball(j + V(0, 0, 0.21), 0.04, foam); m.ball(j, V(0.08, 0.08, 0.015), foam) }
        } else { hex(m, c, 0.7, 0.1, Kit.tone(base, 0.92)) }
        hex(m, c, 0.54, 0.2, base); hex(m, c + V(0, 0, 0.2), 0.43, 0.3, base); hex(m, c + V(0, 0, 0.48), 0.47, 0.06, t == 0 ? base : band)
        let col: Float = 0.25, z: Float = 0.54
        hex(m, c + V(0, 0, z), col, high, t == 0 ? Kit.oak : base); hex(m, c + V(0, 0, z), col + 0.05, 0.07, band); hex(m, c + V(0, 0, z + high - 0.12), col + 0.04, 0.05, band); hex(m, c + V(0, 0, z + high - 0.05), col + 0.16 + Float(t) * 0.035, 0.1, t == 0 ? Kit.pale : base); if t > 1 { hex(m, c + V(0, 0, z + high - 0.02), col + 0.175 + Float(t) * 0.035, 0.03, Kit.gold) }
        // Honeycomb on the sides that one sees
        for a: Float in [-30, 30, 90, 150] { m.put(c, z: a - 90) {
            func cell(_ x: Float, _ y: Float, _ z: Float, _ r: Float, _ k: Mat) { m.slab(V(x, y, z), (0..<6).map { let b = (Float($0) + 0.5) * .pi / 3; return SIMD2(r * cos(b), r * sin(b)) }, 0.02, k, r: 0.01) }
            let f: Float = 0.43 * 0.866, g = col * 0.866
            for (i, q) in [SIMD2<Float>(0, 0.35), SIMD2(-0.115, 0.35), SIMD2(0.115, 0.35)].enumerated() where t > 0 || i == 0 { cell(q.x, f, q.y, t == 0 ? 0.09 : 0.06, band); cell(q.x, f + 0.008, q.y, t == 0 ? 0.065 : 0.042, t == 3 ? Kit.lamp : honey) }
            if t > 0 { let n = Int((high - 0.3) / 0.16); for i in 0..<n { let z1 = z + 0.19 + Float(i) * 0.16; cell(0, g, z1, 0.075, band); cell(0, g + 0.008, z1, 0.054, t == 3 && i % 2 == 0 ? Kit.lamp : honey) } }
        } }
        bee(m, c + V(0, -0.02, z + high + 0.06), turn: -14, [0.98, 1.1, 1.22, 1.4][t], t == 0 ? Mat(color: rgb(0xFFC233), stuff: .gloss, shine: 0.25) : Kit.gold, t == 0 ? Kit.tone(Kit.wood, 0.75) : rubber, t == 0 ? Kit.pale : t == 1 ? foam : Mat(color: rgb(0xCFF3FA), stuff: .gloss, shine: 1))
        // Flowers, for a bee
        if t < 3 { for i in 0..<(12 + t * 6) { let a = Float(i) * 2 * .pi / Float(12 + t * 6) + 0.13; if abs(sin(2 * a)) > 0.45 { flower(m, c + V(cos(a), sin(a), 0) * m.luck.any(0.78, 0.86) + V(0, 0, 0.05), petals[i % 4]) } } }
        for p in [V(1.72, 1.72, 0.04), V(0.28, 1.72, 0.04), V(1.72, 0.28, 0.04)] { bush(m, p, t == 0 ? 0.8 : 1.05, bloom: petals[t]); if t > 0 { for a: Float in [0, 2.1, 4.2] { bush(m, p + V(cos(a), sin(a), 0) * 0.12, 0.6, bloom: petals[(t + 1) % 4]) } } }
        if t > 0 { for p in [V(0.6, 1.8, 0.04), V(1.8, 0.6, 0.04)] { street(m, p, t, high: 0.45) } }
        return m
    }
}
