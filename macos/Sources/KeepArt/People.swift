import Foundation
import simd

/// Houses, and what people share. Bridges, too.
enum People {
    static var all: [Look] {
        func four(_ kind: String, _ n: Int, up: Int, _ work: @escaping (Int) -> Model) -> [Look] { (0..<4).map { t in Look("\(kind)\(t)", squares: n, up: up) { work(t) } } }
        return four("house", 2, up: 150, house) + four("well", 1, up: 90, well) + four("park", 2, up: 110, park)
            + four("school", 3, up: 150, school) + four("hospital", 3, up: 150, hospital) + four("firehouse", 3, up: 150, firehouse) + four("townhall", 3, up: 180, townhall) + four("monument", 2, up: 150, monument)
    }

    static let clay = Mat(color: rgb(0xF0D3A0), stuff: .stone, shine: 0.04), plaster = Mat(color: rgb(0xF7E6C4), stuff: .stone, shine: 0.08), brick = Mat(color: rgb(0xC95F42), stuff: .stone, shine: 0.1), white = Mat(color: rgb(0xFBF4E8), stuff: .gloss, shine: 0.35)
    static let thatch = Mat(color: rgb(0xDDA544), stuff: .straw), tile = Defences.tile, blue = Mat(color: rgb(0x3F73A8), stuff: .stone, shine: 0.3), teal = Mat(color: rgb(0x12AFA2), stuff: .gloss, shine: 0.5)
    static let glass = Mat(color: rgb(0x66BFD6), stuff: .gloss, shine: 1), water = Mat(color: rgb(0x3FB6DA), stuff: .gloss, shine: 1), foam = Mat(color: rgb(0xE6FAFF), stuff: .gloss, shine: 0.7), black = Mat(color: rgb(0x3A4350), stuff: .metal, shine: 0.35)
    static let lawn = Mat(color: rgb(0x8DB748), stuff: .leaf, isGreen: true), leaf = Mat(color: rgb(0x5FA238), stuff: .leaf, shine: 0.05), smoke = Mat(color: rgb(0xF4EFE8), stuff: .plain, shine: 0)
    static let petals = [rgb(0xF25C78), rgb(0xFFCB3D), rgb(0xFBF2E4), rgb(0xA876DC)]

    /// What the tiers are built with.
    static func stone(_ t: Int) -> Mat { [Defences.field, Kit.stone, Kit.tone(Defences.white, 0.95), white][t] }
    static func trim(_ t: Int) -> Mat { [Kit.oak, Kit.pale, Defences.white, Kit.gold][t] }
    static func post(_ t: Int) -> Mat { [Kit.wood, Kit.oak, black, Kit.gold][t] }

    // MARK: Parts of houses

    static func arch(_ w: Float, _ h: Float) -> [SIMD2<Float>] { [SIMD2(-w, 0), SIMD2(w, 0)] + (0...8).map { let a = Float($0) / 8 * .pi; return SIMD2(w * cos(a), h - w + w * sin(a)) } }
    /// The two sides one sees: 0 looks to the lower left, where the sun is, 1 to the lower right. y points out of the wall.
    static func side(_ m: Model, _ c: V, _ s: Int, _ work: () -> Void) { m.put(c, z: s == 0 ? 0 : -90, work) }
    /// Stones or bricks in rows round a block.
    static func wall(_ m: Model, _ c: V, _ hx: Float, _ hy: Float, _ high: Float, rows: Int, _ mat: Mat, wide: Float = 0.3, r round: Float = 0.03) {
        m.box(c + V(0, 0, high / 2), V(hx * 0.97, hy * 0.97, high / 2), Kit.tone(mat, 0.62), r: 0.02)
        let h = high / Float(rows)
        for i in 0..<rows { for s in 0..<4 { m.put(c + V(0, 0, h * (Float(i) + 0.5)), z: Float(s) * 90) {
            let a = s % 2 == 0 ? hx : hy, b = s % 2 == 0 ? hy : hx, w = 2 * a / max(1, (2 * a / wide).rounded())
            var x = -a, left = i % 2 == 0 ? w : w / 2
            while x < a - 0.01 { left = min(left, a - x); m.box(V(x + left / 2, b - 0.03, 0), V(left / 2 - 0.005, 0.05 + m.luck.any(0, 0.015), h / 2 - 0.005), Kit.tone(mat, m.luck.any(0.86, 1.1)), r: round, rough: 0.005); x += left; left = w }
        } } }
    }
    /// A roof with two slopes; p: the middle of its ridge, which runs along y.
    static func gable(_ m: Model, _ p: V, _ w: Float, _ rise: Float, _ long: Float, rows: Int, _ mat: Mat, trim: Mat) {
        let l = (w * w + rise * rise).squareRoot(), isStraw = mat.stuff == .straw, n = max(2, Int(2 * long / (isStraw ? 0.13 : 0.2))), d = l / Float(rows), e = long / Float(n), k: Float = isStraw ? 0.055 : 0.035
        for s in 0..<2 { m.put(p, z: Float(s) * 180) { m.put(.zero, y: atan2(rise, w) * 180 / .pi) {
            m.box(V(l / 2, 0, 0), V(l / 2, long, 0.03), Kit.tone(mat, 0.5))
            for i in 0..<rows { for j in 0..<n { m.put(V(d * (Float(i) + 0.5), -long + e * Float(2 * j + 1), k + 0.01), y: -5) { m.box(.zero, V(d * 0.62 + (isStraw ? m.luck.any(0, 0.03) : 0), e + (isStraw ? 0.012 : -0.004), k), Kit.tone(mat, m.luck.any(0.82, 1.16)), r: 0.03, rough: isStraw ? 0.018 : 0) } } }
            for q in [-long, long] { m.box(V(l / 2 + 0.01, q, 0), V(l / 2 + 0.05, 0.045, 0.07), trim, r: 0.03) }
        } } }
        m.rod(p + V(0, -long - 0.02, 0.07), p + V(0, long + 0.04, 0.07), isStraw ? 0.085 : 0.06, nil, isStraw ? Kit.tone(mat, 0.8) : trim)
    }
    /// A window that shines at night, with its frame and its sill.
    static func window(_ m: Model, _ p: V, _ w: Float, _ h: Float, _ frame: Mat, isRound: Bool = false, shutters: Mat? = nil, box: Bool = false, pane: Mat = Kit.lamp) {
        let o = isRound ? arch(w, h) : [SIMD2(-w, 0), SIMD2(w, 0), SIMD2(w, h), SIMD2(-w, h)], big = isRound ? arch(w + 0.04, h + 0.08) : [SIMD2(-w - 0.04, 0), SIMD2(w + 0.04, 0), SIMD2(w + 0.04, h + 0.08), SIMD2(-w - 0.04, h + 0.08)]
        m.slab(p - V(0, 0, 0.04), big, 0.045, frame); m.slab(p, o, 0.056, pane)
        m.box(p + V(0, 0.056, h / 2), V(0.013, 0.013, h / 2), frame); m.box(p + V(0, 0.056, h * 0.52), V(w, 0.013, 0.013), frame)
        m.box(p + V(0, 0.05, -0.05), V(w + 0.07, 0.06, 0.026), frame)
        if let k = shutters { for e: Float in [-1, 1] { m.box(p + V(e * (w + 0.1), 0.04, h / 2), V(0.055, 0.028, h / 2 + 0.02), k, r: 0.015) } }
        if box { m.box(p + V(0, 0.1, -0.05), V(w + 0.05, 0.06, 0.045), Kit.wood); for k in 0..<5 { m.ball(p + V((Float(k) - 2) * w * 0.45, 0.11, 0.03 + m.luck.any(0, 0.03)), 0.045, k % 2 == 0 ? leaf : Mat(color: petals[k % 4], stuff: .leaf)) } }
    }
    static func door(_ m: Model, _ p: V, _ w: Float, _ h: Float, _ mat: Mat, _ frame: Mat) {
        m.slab(p, arch(w + 0.06, h + 0.06), 0.06, frame, r: 0.02); m.slab(p, arch(w, h), 0.075, mat)
        for e: Float in [-0.45, 0, 0.45] { m.box(p + V(e * w, 0.078, h * 0.42), V(0.007, 0.006, h * 0.4), Kit.tone(mat, 0.55), r: 0.003) }
        m.ball(p + V(w * 0.6, 0.095, h * 0.45), 0.026, Kit.gold)
    }
    static func chimney(_ m: Model, _ p: V, _ high: Float, _ mat: Mat, puffs: Int = 0) {
        wall(m, p, 0.1, 0.1, high, rows: max(2, Int(high / 0.12)), mat, wide: 0.14); m.box(p + V(0, 0, high), V(0.135, 0.135, 0.04), Kit.tone(mat, 0.8)); m.rod(p + V(0, 0, high), p + V(0, 0, high + 0.08), 0.06, nil, Kit.tone(tile, 0.8))
        if puffs > 0 { for k in 0..<puffs { let f = Float(k), q = p + V(0.03 + f * f * 0.035, -0.03 - f * f * 0.035, high + 0.17 + f * 0.17), r = 0.055 + f * 0.022; m.melt(0.03) { m.ball(q, r, smoke); for a in [0.4, 2.3, 4.4] as [Float] { m.ball(q + V(cos(a), sin(a), 0.25 * cos(a * 2)) * r * 0.75, r * 0.72, smoke) } } } }
    }
    static func lantern(_ m: Model, _ p: V, _ s: Float = 1, _ metal: Mat = black) {
        m.ball(p, V(0.055, 0.055, 0.07) * s, Kit.lamp); for z: Float in [-0.065, 0.065] { m.ring(p + V(0, 0, z * s), 0.04 * s, 0.018 * s, metal) }
        m.lamps.append(Lamp(at: m.place(p), color: V(3.4, 1.9, 0.6) * s, reach: 1.1 * s))
    }

    // MARK: Gardens and streets

    static func tree(_ m: Model, _ p: V, _ s: Float = 1, _ k: Mat = leaf) {
        m.put(p, z: m.luck.any(0, 360), scale: s) {
            m.rod(.zero, V(0.02, 0, 0.45), 0.06, 0.045, Kit.oak)
            let lobes = [V(0, 0, 0.66), V(0.15, 0.06, 0.56), V(-0.13, 0.1, 0.54), V(0.0, -0.16, 0.55), V(0.02, 0.02, 0.83)]
            m.melt(0.08, rough: 0.02) { m.ball(V(0, 0, 0.64), V(0.25, 0.24, 0.22), Kit.tone(k, 0.95)); for (i, q) in lobes.enumerated() { m.ball(q, [0.24, 0.18, 0.19, 0.18, 0.17][i], Kit.tone(k, 0.84 + q.z * 0.25)) } }
            for i in 0..<26 { let q = lobes[i % 5], a = m.luck.any(0, 6.28), u = m.luck.any(-0.1, 1), c = (1 - u * u).squareRoot(); m.ball(q + V(cos(a) * c, sin(a) * c, u) * [0.235, 0.175, 0.185, 0.175, 0.165][i % 5], V(0.055, 0.055, 0.04), Kit.tone(k, m.luck.any(0.95, 1.35))) }
        }
    }
    static func bush(_ m: Model, _ p: V, _ s: Float = 1, bloom: V? = nil) {
        m.melt(0.04, rough: 0.02) { for k in 0..<4 { m.ball(p + V(m.luck.any(-0.08, 0.08), m.luck.any(-0.08, 0.08), 0.06 + Float(k % 2) * 0.05) * s, 0.095 * s, Kit.tone(leaf, m.luck.any(0.85, 1.25))) } }
        if let c = bloom { for _ in 0..<7 { m.ball(p + V(m.luck.any(-0.12, 0.14), m.luck.any(-0.12, 0.14), m.luck.any(0.11, 0.19)) * s, 0.03 * s, Mat(color: c, stuff: .leaf)) } }
    }
    static func flower(_ m: Model, _ p: V, _ c: V) { m.rod(p, p + V(0, 0, 0.11), 0.013, nil, leaf); m.ball(p + V(0, 0, 0.13), V(0.045, 0.045, 0.032), Mat(color: c, stuff: .leaf)); m.ball(p + V(0.01, 0.01, 0.152), 0.018, Kit.gold) }
    /// A low fence: pickets, or iron bars.
    static func fence(_ m: Model, _ a: V, _ b: V, _ t: Int) {
        let n = max(2, Int(simd_length(b - a) / (t < 2 ? 0.12 : 0.09))), k = t == 0 ? Kit.pale : t == 1 ? white : t == 2 ? black : Kit.gold, h: Float = 0.2
        for z: Float in [0.08, 0.16] { m.rod(a + V(0, 0, z), b + V(0, 0, z), 0.016, nil, k) }
        for i in 0...n { let p = a + (b - a) * Float(i) / Float(n), q = h + (t == 0 ? m.luck.any(-0.02, 0.03) : 0); if t < 2 { m.box(p + V(0, 0, q / 2), V(0.032, 0.032, q / 2), Kit.tone(k, m.luck.any(0.9, 1.08)), r: 0.02) } else { m.rod(p, p + V(0, 0, q), 0.013, nil, k); m.ball(p + V(0, 0, q + 0.015), 0.024, t == 2 ? Kit.gold : k) } }
    }
    static func street(_ m: Model, _ p: V, _ t: Int, high: Float = 0.62) {
        let k = [Kit.oak, black, black, white][t]
        m.rod(p, p + V(0, 0, 0.07), 0.055, 0.035, k); m.rod(p, p + V(0, 0, high), 0.024, nil, k); m.ball(p + V(0, 0, high + 0.1), 0.085, Kit.lamp); m.ring(p + V(0, 0, high + 0.03), 0.045, 0.022, t == 3 ? Kit.gold : k); m.ball(p + V(0, 0, high + 0.19), V(0.055, 0.055, 0.03), t == 3 ? Kit.gold : k)
        m.lamps.append(Lamp(at: m.place(p + V(0, 0, high + 0.1)), color: V(3.4, 1.9, 0.6), reach: 1.3))
    }
    /// Its seat looks along y.
    static func bench(_ m: Model, _ p: V, turn: Float, _ t: Int) {
        m.put(p, z: turn) {
            for e: Float in [-0.17, 0.17] { m.box(V(e, 0, 0.065), V(0.025, 0.08, 0.065), t == 0 ? Kit.oak : t == 1 ? Kit.stone : t == 2 ? black : white); m.rod(V(e, -0.07, 0.1), V(e, -0.11, 0.3), 0.02, nil, t == 0 ? Kit.oak : black) }
            for y: Float in [-0.045, 0.045] { m.box(V(0, y, 0.145), V(0.24, 0.038, 0.02), Kit.pale, r: 0.015) }
            for z: Float in [0.2, 0.275] { m.box(V(0, -0.085 - (z - 0.2) * 0.25, z), V(0.24, 0.018, 0.03), Kit.pale, r: 0.015) }
        }
    }
    /// Flat stones from a to b.
    static func path(_ m: Model, _ a: V, _ b: V, _ t: Int, wide: Float = 0.12) {
        let n = max(1, Int((simd_length(b - a) / 0.19).rounded())), d = atan2(b.y - a.y, b.x - a.x) * 180 / .pi
        for i in 0..<n { m.put(a + (b - a) * (Float(i) + 0.5) / Float(n) + V(0, 0, 0.055), z: d + (t == 0 ? m.luck.any(-16, 16) : 0)) { m.box(.zero, V(0.085, t == 0 ? wide * m.luck.any(0.7, 1) : wide, 0.02), Kit.tone(stone(t), m.luck.any(0.88, 1.06)), r: 0.018, rough: t == 0 ? 0.01 : 0) } }
    }
    /// A round basin, full of water to its rim.
    static func basin(_ m: Model, _ c: V, _ r: Float, _ high: Float, _ t: Int) {
        if t < 3 { Defences.drum(m, c, r, high, rows: high > 0.2 ? 2 : 1, across: Int(r * 26), stone(t)) } else { m.lathe(c, [SIMD2(0, 0), SIMD2(r * 0.9, 0), SIMD2(r, high), SIMD2(0, high)], white) }
        if t > 1 { m.ring(c + V(0, 0, high), r - 0.04, 0.045, t == 3 ? Kit.gold : stone(t)) }
        m.lathe(c + V(0, 0, high), [SIMD2(0, 0), SIMD2(r - 0.09, 0), SIMD2(r - 0.09, 0.03), SIMD2(0, 0.03)], water, r: 0.005)
    }
    /// Water that rises from p and falls back in `n` bows.
    static func jets(_ m: Model, _ p: V, _ out: Float, _ high: Float, down: Float, _ n: Int) {
        m.rod(p, p + V(0, 0, high), 0.03, 0.02, foam); m.ball(p + V(0, 0, high), 0.05, foam)
        // Drops that grow as they fall, so that it looks like water and not like bars
        for k in 0..<n { let a = (Float(k) + 0.5) * 2 * .pi / Float(n), d = V(cos(a), sin(a), 0) * out
            for i in 1..<8 { let f = Float(i) / 8, w = 0.013 + f * 0.012; m.ball(p + d * f + V(0, 0, high * (0.9 + 1.1 * f) * (1 - f) - down * f * f), V(w, w, w * 1.25), i % 2 == 0 ? foam : Kit.tone(water, 1.25)) }
            m.ball(p + d - V(0, 0, down), V(0.05, 0.05, 0.015), foam)
        }
    }

    // MARK: House

    static func house(_ t: Int) -> Model {
        let m = Model(); m.luck = Luck(40 + t); Kit.yard(m, 2)
        m.box(V(1, 1, 0.03), V(0.82, 0.82, 0.03), lawn, r: 0.03, rough: 0.02)
        switch t {
        case 0:
            let c = V(0.82, 0.78, 0), h: Float = 0.66
            wall(m, c, 0.57, 0.53, 0.16, rows: 1, Defences.field, wide: 0.2)
            m.box(c + V(0, 0, 0.36), V(0.53, 0.49, 0.32), clay, r: 0.05, rough: 0.012)
            m.slab(c + V(0, 0, h), [SIMD2(-0.53, 0), SIMD2(0.53, 0), SIMD2(0, 0.56)], 0.49, clay)
            for s in 0..<2 { side(m, c, s) { let a: Float = s == 0 ? 0.53 : 0.49, b: Float = s == 0 ? 0.49 : 0.53; for e in [-a, a] { m.rod(V(e, b, 0.1), V(e, b, h + 0.04), 0.055, nil, Kit.oak) }; m.rod(V(-a, b + 0.01, h), V(a, b + 0.01, h), 0.045, nil, Kit.oak) } }
            side(m, c, 0) { door(m, V(-0.14, 0.49, 0.04), 0.14, 0.47, Mat(color: rgb(0x2FA79A), stuff: .wood), Kit.oak); window(m, V(0.28, 0.49, 0.27), 0.1, 0.2, Kit.oak, box: true); window(m, V(0, 0.49, 0.82), 0.075, 0.16, Kit.oak, isRound: true); lantern(m, V(0.1, 0.57, 0.5), 0.7) }
            side(m, c, 1) { for x: Float in [-0.24, 0.24] { window(m, V(x, 0.53, 0.27), 0.1, 0.2, Kit.oak, shutters: Mat(color: rgb(0x2FA79A), stuff: .wood)) } }
            gable(m, c + V(0, 0, 1.3), 0.74, 0.74, 0.63, rows: 5, thatch, trim: Kit.wood)
            chimney(m, c + V(0.3, -0.3, 0.75), 0.64, Defences.field, puffs: 4)
            path(m, V(0.68, 1.36, 0), V(0.68, 1.88, 0), 0)
            // The garden: cabbages and carrots in beds
            for i in 0..<2 { let y = 1.48 + Float(i) * 0.2; m.box(V(1.3, y, 0.06), V(0.36, 0.075, 0.04), Kit.tone(Kit.oak, 0.8), r: 0.035, rough: 0.02); for k in 0..<4 { let p = V(1.03 + Float(k) * 0.18, y, 0.11); if i == 0 { m.ball(p, V(0.07, 0.07, 0.055), Kit.tone(leaf, 1.25), rough: 0.02); m.ball(p + V(0, 0, 0.03), 0.045, Mat(color: rgb(0xBFDD7E), stuff: .leaf)) } else { m.ball(p, 0.035, Defences.copper); for e: Float in [-0.03, 0, 0.03] { m.rod(p, p + V(e, -e, 0.12), 0.014, 0.006, leaf) } } } }
            fence(m, V(0.9, 1.84, 0.02), V(1.84, 1.84, 0.02), 0); fence(m, V(1.84, 1.84, 0.02), V(1.84, 0.95, 0.02), 0); fence(m, V(0.2, 1.84, 0.02), V(0.48, 1.84, 0.02), 0)
            for k in 0..<5 { flower(m, V(0.24 + Float(k % 3) * 0.1, 1.46 + Float(k / 3) * 0.14, 0.05), petals[k % 4]) }
            tree(m, V(1.62, 0.42, 0), 0.85); bush(m, V(1.6, 1.05, 0.03), 0.9, bloom: petals[0])
        case 1:
            let c = V(0.86, 0.8, 0), h: Float = 0.62, h2: Float = 1.16, k = Mat(color: rgb(0x3D8F9E), stuff: .wood)
            wall(m, c, 0.56, 0.54, h, rows: 4, Kit.stone, wide: 0.27)
            m.box(c + V(0, 0, (h + h2) / 2), V(0.62, 0.6, (h2 - h) / 2), plaster, r: 0.02); m.slab(c + V(0, 0, h2), [SIMD2(-0.62, 0), SIMD2(0.62, 0), SIMD2(0, 0.62)], 0.6, plaster)
            for s in 0..<2 { side(m, c, s) { let a: Float = s == 0 ? 0.62 : 0.6, b: Float = s == 0 ? 0.6 : 0.62
                for z in [h, h2] { m.box(V(0, b, z), V(a + 0.03, 0.045, 0.05), Kit.oak) }; for e in [-a, 0, a] { m.box(V(e, b, (h + h2) / 2), V(0.045, 0.04, (h2 - h) / 2), Kit.oak) }
                for e: Float in [-1, 1] { m.rod(V(e * (a - 0.03), b + 0.01, h + 0.04), V(e * (a - 0.16), b + 0.01, h2 - 0.04), 0.03, nil, Kit.oak); window(m, V(e * 0.27, b, h + 0.15), 0.1, 0.27, white, shutters: nil, box: s == 0) }
            } }
            side(m, c, 0) { door(m, V(-0.22, 0.56, 0.04), 0.14, 0.44, k, Kit.pale); window(m, V(0.25, 0.56, 0.2), 0.12, 0.27, white, isRound: true); window(m, V(0, 0.6, 1.31), 0.085, 0.22, white, isRound: true); lantern(m, V(0.02, 0.66, 0.42), 0.8); m.box(V(-0.22, 0.68, 0.03), V(0.2, 0.1, 0.04), Kit.stone) }
            side(m, c, 1) { for x: Float in [-0.27, 0.27] { window(m, V(x, 0.58, 0.2), 0.12, 0.25, white, shutters: k) } }
            gable(m, c + V(0, 0, 1.91), 0.84, 0.78, 0.74, rows: 6, tile, trim: Kit.pale)
            // A dormer in the roof
            m.put(c + V(0.42, 0, 1.4), z: -90) { m.box(V(0, -0.02, 0.05), V(0.15, 0.24, 0.2), plaster); window(m, V(0, 0.2, 0), 0.08, 0.17, white); gable(m, V(0, -0.05, 0.42), 0.24, 0.2, 0.3, rows: 2, tile, trim: Kit.pale) }
            chimney(m, c + V(-0.3, -0.2, 1.5), 0.55, brick, puffs: 3)
            path(m, V(0.64, 1.5, 0), V(0.64, 1.9, 0), 1)
            fence(m, V(0.9, 1.84, 0.02), V(1.84, 1.84, 0.02), 1); fence(m, V(1.84, 1.84, 0.02), V(1.84, 0.3, 0.02), 1); fence(m, V(0.18, 1.84, 0.02), V(0.44, 1.84, 0.02), 1)
            for i in 0..<5 { bush(m, V(1.0 + Float(i) * 0.17, 1.68, 0.04), 0.75, bloom: petals[i % 4]) }; tree(m, V(1.66, 1.32, 0), 0.72, Mat(color: rgb(0x7DB53E), stuff: .leaf)); bush(m, V(1.66, 0.85, 0.03), 0.9, bloom: petals[2]); bush(m, V(1.66, 0.5, 0.03), 0.9, bloom: petals[1])
        case 2:
            let c = V(0.9, 0.84, 0), a: Float = 0.6, h: Float = 1.74, cream = stone(2)
            wall(m, c, a + 0.05, a + 0.05, 0.16, rows: 1, cream); wall(m, c + V(0, 0, 0.16), a, a, h - 0.16, rows: 15, brick, wide: 0.2, r: 0.018)
            for s in 0..<2 { side(m, c, s) {
                for e: Float in [-1, 1] { for i in 0..<8 { m.box(V(e * (a - 0.05), a - 0.02, 0.27 + Float(i) * 0.195), V(i % 2 == 0 ? 0.07 : 0.045, 0.065, 0.085), cream, r: 0.025) } }
                for z: Float in [0.7, 1.24] { m.box(V(0, a + 0.01, z), V(a + 0.03, 0.055, 0.03), cream, r: 0.02) }
                for z: Float in [0.82, 1.34] { for x: Float in [-0.27, 0.27] { window(m, V(x * 0.82, a + 0.01, z), 0.085, 0.3, cream, isRound: z < 1) } }
            } }
            side(m, c, 0) {
                door(m, V(-0.24, a + 0.02, 0.15), 0.15, 0.48, Mat(color: rgb(0x1E8F86), stuff: .gloss, shine: 0.4), cream); window(m, V(0.24, a + 0.01, 0.26), 0.16, 0.34, cream, isRound: true)
                for i in 0..<3 { m.box(V(-0.24, a + 0.33 - Float(i) * 0.1, 0.045 + Float(i) * 0.025), V(0.22, 0.07, 0.045 + Float(i) * 0.025), cream) }
                lantern(m, V(0.0, a + 0.1, 0.48), 0.8)
            }
            side(m, c, 1) { for x: Float in [-0.27, 0.27] { window(m, V(x * 0.85, a + 0.01, 0.26), 0.11, 0.34, cream, isRound: true) }
                // An iron balcony
                m.box(V(0, a + 0.14, 0.72), V(0.48, 0.17, 0.03), cream); for i in 0...10 { let x = -0.46 + Float(i) * 0.092; m.rod(V(x, a + 0.29, 0.74), V(x, a + 0.29, 0.94), 0.012, nil, black) }; m.rod(V(-0.46, a + 0.29, 0.95), V(0.46, a + 0.29, 0.95), 0.022, nil, black); for e: Float in [-0.46, 0.46] { m.rod(V(e, a, 0.95), V(e, a + 0.29, 0.95), 0.02, nil, black) }; for x: Float in [-0.32, 0, 0.32] { bush(m, V(x, a + 0.2, 0.76), 0.6, bloom: petals[0]) } }
            m.box(c + V(0, 0, h + 0.03), V(a + 0.1, a + 0.1, 0.06), cream); m.box(c + V(0, 0, h - 0.05), V(a + 0.05, a + 0.05, 0.04), cream)
            // A steep slate roof with windows in it
            Defences.hip(m, c + V(0, 0, h + 0.1), a + 0.05, 0.72, rows: 5, blue, ridge: Defences.copper)
            for s in 0..<2 { side(m, c + V(0, 0, h + 0.1), s) { m.box(V(0, 0.38, 0.17), V(0.14, 0.18, 0.19), cream); window(m, V(0, 0.55, 0.08), 0.08, 0.2, cream, isRound: true); gable(m, V(0, 0.4, 0.5), 0.22, 0.16, 0.22, rows: 2, blue, trim: Defences.copper) } }
            chimney(m, c + V(-0.38, 0.05, h + 0.1), 0.66, brick); m.ball(c + V(0, 0, h + 0.9), 0.07, Kit.gold)
            fence(m, V(1.0, 1.84, 0.02), V(1.84, 1.84, 0.02), 2); fence(m, V(1.84, 1.84, 0.02), V(1.84, 0.3, 0.02), 2); fence(m, V(0.18, 1.84, 0.02), V(0.42, 1.84, 0.02), 2)
            path(m, V(0.66, 1.72, 0), V(0.66, 1.92, 0), 2, wide: 0.2); street(m, V(1.7, 1.7, 0.03), 2); for i in 0..<3 { bush(m, V(1.1 + Float(i) * 0.19, 1.66, 0.04), 0.85, bloom: petals[i]) }; for i in 0..<3 { bush(m, V(1.72, 0.45 + Float(i) * 0.4, 0.04), 0.8) }
        default:
            let c = V(0.94, 0.94, 0), r: Float = 0.5, f: Float = 0.46, n = 5, foot: Float = 0.5
            m.lathe(c + V(0, 0, 0.03), [SIMD2(0, 0), SIMD2(0.8, 0), SIMD2(0.8, 0.05), SIMD2(0, 0.05)], stone(2)); m.lathe(c, [SIMD2(0, 0), SIMD2(0.6, 0), SIMD2(0.6, foot), SIMD2(0, foot)], glass)
            for k in 0..<14 { let a = Float(k) * .pi / 7; m.rod(c + V(cos(a), sin(a), 0) * 0.61, c + V(cos(a) * 0.61, sin(a) * 0.61, foot), 0.03, nil, white) }
            func floor(_ z: Float, _ q: Float) { m.lathe(c + V(0, 0, z), [SIMD2(0, 0), SIMD2(q, 0), SIMD2(q, 0.06), SIMD2(0, 0.06)], white, r: 0.025); m.ring(c + V(0, 0, z + 0.07), q - 0.005, 0.02, Kit.gold) }
            floor(foot, 0.7)
            m.lathe(c + V(0, 0, foot), [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, f * Float(n)), SIMD2(0, f * Float(n))], glass)
            for i in 0..<n {
                let z = foot + Float(i) * f
                if i > 0 { floor(z, r + 0.07) }
                for k in 0..<12 { let a = Float(k) * 30 + 15; m.put(c + V(0, 0, z + f / 2 + 0.03), z: a) { m.rod(V(r, 0, -f / 2), V(r, 0, f / 2), 0.022, nil, white); if (k * 5 + i * 3) % 7 < 2 { m.put(.zero, z: 15) { m.box(V(r + 0.005, 0, 0), V(0.03, 0.09, 0.14), Kit.lamp, r: 0.01) } } } }
                // Balconies full of plants, by turns to the left and to the right
                if i < n - 0 { m.put(c + V(0, 0, z + 0.01), z: i % 2 == 0 ? 78 : 12) {
                    let q: Float = 0.3, o = V(r - 0.02, 0, 0)
                    if i > 0 { m.lathe(o, [SIMD2(0, 0), SIMD2(q, 0), SIMD2(q, 0.06), SIMD2(0, 0.06)], white, r: 0.025) }
                    m.melt(0.004) { m.lathe(o + V(0, 0, 0.08), [SIMD2(0, 0), SIMD2(q - 0.01, 0), SIMD2(q - 0.01, 0.13), SIMD2(0, 0.13)], Kit.tone(glass, 1.15), r: 0.008); m.lathe(o + V(0, 0, 0.1), [SIMD2(0, 0), SIMD2(q - 0.05, 0), SIMD2(q - 0.05, 0.3), SIMD2(0, 0.3)], white, r: 0.005, cut: true) }
                    m.ring(o + V(0, 0, 0.23), q - 0.01, 0.018, Kit.gold)
                    for k in 0..<5 { let a = (Float(k) - 2) * 0.55; bush(m, o + V(cos(a), sin(a), 0) * 0.2 + V(0, 0, 0.1), 0.62, bloom: k % 2 == 0 ? petals[(i + k) % 4] : nil) }
                } }
            }
            let top = foot + f * Float(n)
            floor(top, r + 0.12); m.lathe(c + V(0, 0, top + 0.07), [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, 0.05), SIMD2(0, 0.05)], lawn, rough: 0.015)
            for k in 0..<12 { let a = Float(k) * .pi / 6; m.rod(c + V(cos(a), sin(a), 0) * 0.58 + V(0, 0, top + 0.06), c + V(cos(a), sin(a), 0) * 0.58 + V(0, 0, top + 0.24), 0.014, nil, Kit.gold) }; m.ring(c + V(0, 0, top + 0.24), 0.58, 0.018, Kit.gold)
            tree(m, c + V(-0.15, -0.1, top + 0.1), 0.72); tree(m, c + V(0.24, -0.12, top + 0.1), 0.5, Mat(color: rgb(0x8BC34A), stuff: .leaf)); for k in 0..<4 { let a = Float(k) * 0.6 - 0.1; bush(m, c + V(cos(a) * 0.38, sin(a) * 0.38, top + 0.1), 0.8, bloom: petals[k]) }
            // The entrance under its teal roof
            side(m, c, 0) { m.box(V(0, 0.64, 0.19), V(0.17, 0.05, 0.19), Kit.lamp); m.box(V(0, 0.69, 0.19), V(0.012, 0.012, 0.19), Kit.gold); m.box(V(0, 0.78, 0.43), V(0.3, 0.2, 0.035), teal); for e: Float in [-0.25, 0.25] { m.rod(V(e, 0.92, 0.04), V(e, 0.92, 0.42), 0.022, nil, Kit.gold) } }
            path(m, V(0.94, 1.66, 0), V(0.94, 1.92, 0), 3, wide: 0.24); tree(m, V(1.66, 1.0, 0.02), 0.62); tree(m, V(0.36, 1.66, 0.02), 0.5, Mat(color: rgb(0x8BC34A), stuff: .leaf)); street(m, V(1.72, 1.5, 0.03), 3)
            for i in 0..<5 { bush(m, V(1.28 + Float(i) * 0.115, 1.76 - Float(i) * 0.02, 0.04), 0.75, bloom: petals[i % 4]) }
        }
        return m
    }

    // MARK: Well

    static func well(_ t: Int) -> Model {
        let m = Model(), c = V(0.5, 0.5, 0); m.luck = Luck(60 + t); Kit.yard(m, 1, t == 0 ? Kit.earth : stone(min(t, 2)))
        func bucket(_ p: V, _ s: Float = 1) { m.lathe(p, [SIMD2(0, 0), SIMD2(0.07 * s, 0), SIMD2(0.09 * s, 0.15 * s), SIMD2(0, 0.15 * s)], Kit.pale); m.lathe(p + V(0, 0, 0.14 * s), [SIMD2(0, 0), SIMD2(0.07 * s, 0), SIMD2(0.07 * s, 0.03), SIMD2(0, 0.03)], water, r: 0.004); for z: Float in [0.03, 0.11] { m.ring(p + V(0, 0, z * s), 0.083 * s, 0.014, Kit.iron) } }
        if t == 0 {
            basin(m, c, 0.33, 0.3, 0)
            for e: Float in [-0.3, 0.3] { Defences.log(m, c + V(0, e, 0.05), c + V(0, e, 0.9), 0.055, Kit.wood) }
            m.rod(c + V(0, -0.34, 0.68), c + V(0, 0.38, 0.68), 0.05, nil, Kit.pale); for k in 0..<5 { m.ring(c + V(0, 0, 0.68), 0.01, 0.01, Kit.rope); m.put(c + V(0, Float(k) * 0.04 - 0.08, 0.68), x: 90) { m.ring(.zero, 0.055, 0.022, Kit.rope) } }
            m.rod(c + V(0, 0.38, 0.68), c + V(0.1, 0.4, 0.58), 0.025, nil, Kit.iron); m.rod(c + V(0.1, 0.4, 0.58), c + V(0.1, 0.47, 0.58), 0.025, nil, Kit.oak)
            m.rod(c + V(0.05, 0, 0.66), c + V(0.05, 0, 0.5), 0.016, nil, Kit.rope); bucket(c + V(0.05, 0, 0.34), 1.05)
            gable(m, c + V(0, 0, 1.18), 0.42, 0.34, 0.4, rows: 3, thatch, trim: Kit.wood); bucket(V(0.82, 0.8, 0.04), 0.9)
        } else if t == 1 {
            // A pump of iron over a stone trough
            wall(m, V(0.42, 0.42, 0), 0.26, 0.26, 0.22, rows: 1, Kit.stone, wide: 0.24)
            let p = V(0.42, 0.42, 0.2), k = Mat(color: rgb(0x1F9488), stuff: .metal, shine: 0.45)
            m.lathe(p, [SIMD2(0, 0), SIMD2(0.15, 0), SIMD2(0.1, 0.08), SIMD2(0.085, 0.5), SIMD2(0.12, 0.53), SIMD2(0.12, 0.6), SIMD2(0.07, 0.7), SIMD2(0, 0.72)], k); for z: Float in [0.1, 0.48] { m.ring(p + V(0, 0, z), 0.095, 0.025, Kit.gold) }; m.ball(p + V(0, 0, 0.75), 0.05, Kit.gold)
            m.melt(0.03) { m.rod(p + V(0, 0.06, 0.38), p + V(0, 0.27, 0.38), 0.05, nil, k); m.rod(p + V(0, 0.27, 0.38), p + V(0, 0.3, 0.28), 0.045, nil, k) }; m.rod(p + V(0, 0.3, 0.27), p + V(0, 0.31, 0.0), 0.028, nil, foam)
            m.rod(p + V(0.04, 0, 0.62), p + V(0.3, 0, 0.7), 0.028, nil, black); m.rod(p + V(0.3, 0, 0.7), p + V(0.42, 0, 0.5), 0.028, nil, black); m.ball(p + V(0.42, 0, 0.5), 0.045, Kit.pale)
            m.melt(0.01) { m.box(V(0.42, 0.76, 0.12), V(0.3, 0.14, 0.12), Kit.stone); m.box(V(0.42, 0.76, 0.2), V(0.25, 0.09, 0.1), Kit.dark, cut: true) }; m.box(V(0.42, 0.76, 0.15), V(0.25, 0.09, 0.03), water, r: 0.005); bucket(V(0.84, 0.66, 0.04)); bush(m, V(0.82, 0.25, 0.03), 0.8, bloom: petals[0])
        } else {
            basin(m, c, 0.4, 0.2, t)
            let k = t == 3 ? Kit.gold : stone(2), h: Float = t == 3 ? 0.5 : 0.42
            m.lathe(c + V(0, 0, 0.1), [SIMD2(0, 0), SIMD2(0.13, 0), SIMD2(0.06, 0.1), SIMD2(0.055, h - 0.14), SIMD2(0.1, h - 0.1), SIMD2(0, h - 0.1)], t == 3 ? white : stone(2))
            m.lathe(c + V(0, 0, h), [SIMD2(0, -0.05), SIMD2(0.1, -0.05), SIMD2(0.22, 0.05), SIMD2(0, 0.05)], t == 3 ? white : stone(2)); m.ring(c + V(0, 0, h + 0.05), 0.205, 0.026, k); m.lathe(c + V(0, 0, h + 0.05), [SIMD2(0, 0), SIMD2(0.17, 0), SIMD2(0.17, 0.02), SIMD2(0, 0.02)], water, r: 0.004)
            if t == 3 { m.lathe(c + V(0, 0, h + 0.05), [SIMD2(0, 0), SIMD2(0.04, 0), SIMD2(0.035, 0.2), SIMD2(0.12, 0.27), SIMD2(0, 0.27)], white); m.ring(c + V(0, 0, h + 0.32), 0.11, 0.02, Kit.gold); jets(m, c + V(0, 0, h + 0.3), 0.29, 0.2, down: 0.62, 6) } else { jets(m, c + V(0, 0, h + 0.05), 0.3, 0.16, down: 0.28, 6) }
            for p in [V(0.86, 0.3, 0.04), V(0.3, 0.88, 0.04)] { bush(m, p, 0.6, bloom: petals[t - 2]) }; if t == 3 { for a in [0.35, 1.22] as [Float] { lantern(m, c + V(cos(a), sin(a), 0) * 0.46 + V(0, 0, 0.12), 0.7, Kit.gold) } }
        }
        return m
    }

    // MARK: Park

    static func park(_ t: Int) -> Model {
        let m = Model(), c = V(1.16, 1.14, 0); m.luck = Luck(80 + t); Kit.yard(m, 2)
        m.box(V(1, 1, 0.03), V(0.88, 0.88, 0.035), lawn, r: 0.035, rough: 0.025)
        let light = Mat(color: rgb(0x86BE42), stuff: .leaf)
        if t < 2 {
            let r: Float = t == 0 ? 0.36 : 0.4
            m.lathe(c + V(0, 0, 0.05), [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, 0.03), SIMD2(0, 0.03)], water, r: 0.01)
            for k in 0..<15 { let a = Float(k) * 2 * .pi / 15, s = m.luck.any(0.06, 0.09); m.ball(c + V(cos(a), sin(a), 0) * (r + 0.02) + V(0, 0, 0.06), V(s, s, s * 0.7), Kit.tone(stone(t), m.luck.any(0.85, 1.08)), rough: 0.012) }
            for (k, q) in [V(0.12, 0.06, 0.09), V(-0.12, 0.14, 0.09), V(-0.02, -0.16, 0.09)].enumerated() { m.ball(c + q, V(0.07, 0.07, 0.012), light); if k < 2 { m.ball(c + q + V(0, 0, 0.03), 0.032, Mat(color: petals[k * 2], stuff: .leaf)) } }
            // A duck
            m.put(c + V(0.14, -0.1, 0.1), z: 60) { m.ball(.zero, V(0.085, 0.055, 0.05), white); m.ball(V(0.07, 0, 0.075), 0.04, white); m.rod(V(0.1, 0, 0.07), V(0.135, 0, 0.065), 0.018, 0.012, Defences.copper); m.ball(V(-0.08, 0, 0.03), V(0.03, 0.025, 0.02), white) }
        } else {
            basin(m, c + V(0, 0, 0.04), 0.42, 0.14, t)
            m.lathe(c + V(0, 0, 0.1), [SIMD2(0, 0), SIMD2(0.12, 0), SIMD2(0.06, 0.1), SIMD2(0.06, 0.22), SIMD2(0.2, 0.3), SIMD2(0, 0.3)], stone(t)); m.ring(c + V(0, 0, 0.4), 0.19, 0.024, t == 3 ? Kit.gold : stone(2)); m.lathe(c + V(0, 0, 0.39), [SIMD2(0, 0), SIMD2(0.16, 0), SIMD2(0.16, 0.02), SIMD2(0, 0.02)], water, r: 0.004)
            jets(m, c + V(0, 0, 0.4), 0.31, t == 3 ? 0.38 : 0.24, down: 0.24, t == 3 ? 8 : 6)
        }
        // Paths meet at the water
        let r: Float = t < 2 ? 0.44 : 0.46
        for a in 0..<2 { let d = a == 0 ? V(0, 1, 0) : V(1, 0, 0); path(m, c + d * r, c + d * 0.78, t, wide: 0.13) }
        for k in 0..<14 { let a = Float(k) * 2 * .pi / 14; m.put(c + V(cos(a), sin(a), 0) * (r + 0.1) + V(0, 0, 0.06), z: a * 180 / .pi) { m.box(.zero, V(0.075, 0.1, 0.02), Kit.tone(stone(t), m.luck.any(0.88, 1.06)), r: 0.018) } }
        tree(m, V(0.4, 0.42, 0.03), 1.25); tree(m, V(0.38, 1.1, 0.03), 0.95, light); tree(m, V(1.1, 0.36, 0.03), 1.0, t == 0 ? leaf : Mat(color: t == 3 ? rgb(0xF29BB4) : rgb(0xE59A3A), stuff: .leaf)); if t > 0 { tree(m, V(1.7, 0.42, 0.03), 0.75, light) }
        bench(m, V(1.72, 0.84, 0.05), turn: 90, t); bench(m, V(0.84, 1.72, 0.05), turn: 180, t); if t > 0 { bench(m, V(0.66, 0.72, 0.05), turn: -45, t) }
        if t > 0 { street(m, V(1.78, 1.36, 0.04), t); street(m, V(0.3, 1.74, 0.04), t) }
        let n = [7, 12, 16, 18][t]; for k in 0..<n { let f = Float(k % (n / 2 + 1)), p = k <= n / 2 ? V(1.42 + f * 0.03, 1.56 + (f.truncatingRemainder(dividingBy: 3)) * 0.1, 0.05) : V(0.5 + f * 0.06, 1.45 + (f.truncatingRemainder(dividingBy: 2)) * 0.1, 0.05); flower(m, p, petals[k % 4]) }
        if t > 1 { for k in 0..<5 { m.box(V(0.22, 0.5 + Float(k) * 0.28, 0.13), V(0.07, 0.135, 0.11), Kit.tone(leaf, m.luck.any(0.85, 1.05)), r: 0.05, rough: 0.03); m.box(V(0.5 + Float(k) * 0.28, 0.2, 0.13), V(0.135, 0.07, 0.11), Kit.tone(leaf, m.luck.any(0.85, 1.05)), r: 0.05, rough: 0.03) } }
        return m
    }
}
