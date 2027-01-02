import Foundation
import simd

/// Where materials come from and are worked, and power.
enum Industry {
    static var all: [Look] {
        func four(_ kind: String, _ n: Int, up: Int, _ work: @escaping (Int) -> Model) -> [Look] { (0..<4).map { t in Look("\(kind)\(t)", squares: n, up: up) { work(t) } } }
        return four("woodcutter", 2, up: 110, woodcutter) + four("claypit", 2, up: 120, claypit) + four("ironmine", 2, up: 130, ironmine) + four("coalmine", 2, up: 140, coalmine)
            + four("brickworks", 3, up: 170, brickworks) + four("foundry", 3, up: 180, foundry)
    }

    static let steel = Mat(color: rgb(0xB9C4CE), stuff: .metal, shine: 0.7), hole = Mat(color: rgb(0x1F1714), stuff: .plain, shine: 0), coal = Mat(color: rgb(0x2B2E36), stuff: .gloss, shine: 0.55), rust = Mat(color: rgb(0xA9482B), stuff: .stone, shine: 0.05), ore = Mat(color: rgb(0xC4552F), stuff: .metal, shine: 0.4)
    static let orange = Mat(color: rgb(0xE8803A), stuff: .earth, shine: 0.05), fired = Mat(color: rgb(0xDB5F35), stuff: .stone, shine: 0.1), pine = Mat(color: rgb(0x3F8A4C), stuff: .stone, shine: 0.25), soot = Mat(color: rgb(0x4B505B), stuff: .stone, shine: 0.25), gravel = Mat(color: rgb(0x6B6A70), stuff: .earth, shine: 0)
    static let hot = Defences.fire(0xFF7A1C), melt = Defences.fire(0xFFB638)

    // MARK: Parts

    /// A log with pale ends; l: half its length.
    static func log(_ m: Model, _ p: V, _ l: Float, _ r: Float, alongY: Bool, _ k: Mat = Defences.bark) {
        m.put(p, z: alongY ? 0 : -90, x: -90) {
            m.lathe(.zero, [SIMD2(0, -l), SIMD2(r, -l), SIMD2(r, l), SIMD2(0, l)], Kit.tone(k, m.luck.any(0.88, 1.12)), r: 0.012, rough: 0.006)
            m.lathe(.zero, [SIMD2(0, -l), SIMD2(r * 0.8, -l), SIMD2(r * 0.8, l + 0.01), SIMD2(0, l + 0.01)], Kit.tone(Kit.pale, 1.12), r: 0.006); m.ring(V(0, 0, l + 0.01), r * 0.42, 0.007, Kit.wood)
        }
    }
    static func logs(_ m: Model, _ p: V, _ l: Float, _ r: Float, _ rows: Int, _ wide: Int, alongY: Bool) {
        for i in 0..<rows { for j in 0..<(wide - i) { let o = (Float(j) - Float(wide - i - 1) / 2) * r * 2.02, z = r + Float(i) * r * 1.74; log(m, p + (alongY ? V(o, m.luck.any(-0.03, 0.03), z) : V(m.luck.any(-0.03, 0.03), o, z)), l, r, alongY: alongY) } }
    }
    /// Sawn boards, with air between the layers.
    static func planks(_ m: Model, _ p: V, _ l: Float, _ layers: Int) {
        for i in 0..<layers { let z = 0.03 + Float(i) * 0.07; for j in 0..<3 { m.box(p + V(Float(j - 1) * 0.115, m.luck.any(-0.025, 0.025), z), V(0.052, l, 0.022), Kit.tone(Kit.pale, m.luck.any(1, 1.22)), r: 0.01) }; for e: Float in [-0.6, 0.6] where i < layers - 1 { m.box(p + V(0, e * l, z + 0.035), V(0.16, 0.02, 0.014), Kit.oak, r: 0.008) } }
    }
    /// A round saw that looks along y.
    static func blade(_ m: Model, _ p: V, _ r: Float, _ k: Mat, _ hub: Mat) {
        let n = 18; var o: [SIMD2<Float>] = []
        for i in 0..<n { let a = -Float(i) / Float(n) * 2 * .pi, b = a - 0.25; o.append(SIMD2(cos(a), sin(a)) * r * 0.86); o.append(SIMD2(cos(b), sin(b)) * r * 1.04) }
        m.slab(p, o.reversed(), 0.02, k, r: 0.004); disc(m, p, r * 0.5, 0.027, Kit.tone(k, 0.86)); disc(m, p, r * 0.24, 0.05, hub); m.ball(p + V(0, 0.05, 0), r * 0.1, People.black)
    }
    static func disc(_ m: Model, _ p: V, _ r: Float, _ half: Float, _ k: Mat) { m.put(p, x: -90) { m.lathe(.zero, [SIMD2(0, -half), SIMD2(r, -half), SIMD2(r, half), SIMD2(0, half)], k, r: 0.008) } }
    static func wheel(_ m: Model, _ p: V, _ r: Float, _ k: Mat, _ rim: Mat) {
        m.put(p, x: -90) { m.ring(.zero, r, r * 0.13, rim); for i in 0..<4 { let a = Float(i) * .pi / 4 + 0.2, d = V(cos(a), sin(a), 0) * r; m.rod(-d, d, r * 0.06, nil, k) } }; disc(m, p, r * 0.2, 0.06, k)
    }
    /// A beam of four bars with lattice between them.
    static func truss(_ m: Model, _ a: V, _ b: V, _ w: Float, _ w2: Float, _ k: Mat, n: Int, r: Float = 0.02) {
        let d = simd_normalize(b - a), u = simd_normalize(simd_cross(d, abs(d.z) > 0.9 ? V(0, 1, 0) : V(0, 0, 1))), v = simd_cross(u, d)
        func q(_ i: Int, _ f: Float) -> V { let s = w + (w2 - w) * f, e = i % 4; let x: Float = e == 0 || e == 3 ? -s : s, y: Float = e < 2 ? -s : s; return a + (b - a) * f + u * x + v * y }
        for i in 0..<4 { m.rod(q(i, 0), q(i, 1), r, nil, k); for j in 0..<n { let f = Float(j) / Float(n), g = Float(j + 1) / Float(n); m.rod(j % 2 == 0 ? q(i, f) : q(i + 1, f), j % 2 == 0 ? q(i + 1, g) : q(i, g), r * 0.65, nil, k) } }
    }
    static func ladder(_ m: Model, _ a: V, _ b: V, _ side: V, _ k: Mat) { m.rod(a - side, b - side, 0.02, nil, k); m.rod(a + side, b + side, 0.02, nil, k); let n = max(3, Int(simd_length(b - a) / 0.09)); for i in 1..<n { let p = a + (b - a) * Float(i) / Float(n); m.rod(p - side, p + side, 0.014, nil, k) } }
    /// A heap of lumps.
    static func heap(_ m: Model, _ p: V, _ r: Float, _ h: Float, _ k: Mat, lump: Float = 0.065) {
        m.lathe(p, [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r * 0.72, h * 0.34), SIMD2(r * 0.3, h * 0.82), SIMD2(0, h)], Kit.tone(k, 0.8), r: 0.02, rough: 0.03)
        for i in 0..<Int(r * 130) { let f = m.luck.any(0, 1).squareRoot(), a = m.luck.any(0, 6.28), s = lump * m.luck.any(0.6, 1.15); m.put(p + V(cos(a) * r * f, sin(a) * r * f, max(0.02, h * (1 - f) * 0.97)), z: m.luck.any(0, 90), y: m.luck.any(-40, 40), x: m.luck.any(-40, 40)) { m.box(.zero, V(s, s * 0.8, s * 0.75), Kit.tone(k, i % 5 == 0 ? 1.5 : m.luck.any(0.85, 1.2)), r: s * 0.3) } }
    }
    static func smoke(_ m: Model, _ p: V, _ n: Int, _ s: Float = 1, _ k: Mat = People.smoke) {
        for i in 0..<n { let f = Float(i), q = p + V(0.03 + f * f * 0.035, -0.03 - f * f * 0.035, 0.1 + f * 0.18) * s, r = (0.065 + f * 0.026) * s; m.melt(0.03) { m.ball(q, r, k); for a in [0.4, 2.3, 4.4] as [Float] { m.ball(q + V(cos(a), sin(a), 0.25 * cos(a * 2)) * r * 0.75, r * 0.72, k) } } }
    }
    /// A tall round chimney with bands.
    static func stack(_ m: Model, _ p: V, _ r: Float, _ h: Float, _ k: Mat, _ band: Mat, puffs: Int = 0, _ cloud: Mat = People.smoke) {
        m.box(p + V(0, 0, 0.12), V(r * 1.35, r * 1.35, 0.12), Kit.tone(k, 0.85)); m.lathe(p, [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r * 0.72, h), SIMD2(0, h)], k, rough: k.stuff == .stone ? 0.004 : 0)
        for f: Float in [0.35, 0.68, 0.9] { m.ring(p + V(0, 0, h * f), r * (1 - 0.28 * f), 0.03, band) }
        m.lathe(p + V(0, 0, h - 0.06), [SIMD2(0, 0), SIMD2(r * 0.9, 0), SIMD2(r, 0.1), SIMD2(0, 0.1)], band); m.lathe(p + V(0, 0, h + 0.03), [SIMD2(0, 0), SIMD2(r * 0.68, 0), SIMD2(r * 0.68, 0.025), SIMD2(0, 0.025)], hole, r: 0.004)
        if puffs > 0 { smoke(m, p + V(0, 0, h), puffs, 1 + r, cloud) }
    }
    /// The same of stones in rows, in the form of a bottle.
    static func bottle(_ m: Model, _ c: V, _ r: Float, _ h: Float, rows: Int, _ k: Mat, _ band: Mat, smooth: Bool = false) {
        let form: [SIMD2<Float>] = [SIMD2(0, 1), SIMD2(0.3, 1.04), SIMD2(0.46, 0.92), SIMD2(0.62, 0.62), SIMD2(0.76, 0.4), SIMD2(1, 0.34)]
        func wide(_ f: Float) -> Float { for i in 1..<form.count where f <= form[i].x { let a = form[i - 1], b = form[i]; return r * (a.y + (b.y - a.y) * (f - a.x) / (b.x - a.x)) }; return r * 0.34 }
        m.lathe(c, [SIMD2(0, 0)] + form.map { SIMD2(r * $0.y - (smooth ? 0 : 0.03), $0.x * h) } + [SIMD2(0, h)], smooth ? k : Kit.tone(k, 0.6))
        if !smooth { let d = h / Float(rows); for i in 0..<rows { let f = (Float(i) + 0.5) / Float(rows), w = wide(f), n = max(7, Int(2 * .pi * w / 0.19)); for j in 0..<n { let a = (Float(j) + (i % 2 == 0 ? 0 : 0.5)) / Float(n) * 2 * .pi; if cos(a) + sin(a) > -0.7 { m.put(c + V(cos(a) * w, sin(a) * w, f * h), z: a * 180 / .pi) { m.box(V(-0.03, 0, 0), V(0.05, .pi * w / Float(n) - 0.005, d / 2 - 0.005), Kit.tone(k, m.luck.any(0.84, 1.12)), r: 0.02) } } } } }
        for f: Float in [0.3, 0.62, 0.97] { m.ring(c + V(0, 0, f * h), wide(f) + 0.005, 0.035, band) }
        m.lathe(c + V(0, 0, h), [SIMD2(0, 0), SIMD2(r * 0.27, 0), SIMD2(r * 0.27, 0.03), SIMD2(0, 0.03)], hole, r: 0.004)
    }
    /// Bricks on a pallet.
    static func bricks(_ m: Model, _ p: V, _ nx: Int, _ ny: Int, _ nz: Int, turn: Float = 0, _ k: Mat = fired) {
        m.put(p, z: turn) {
            let a = Float(nx) * 0.1, b = Float(ny) * 0.055; for e: Float in [-0.7, 0.7] { m.box(V(a * e, 0, 0.02), V(0.03, b + 0.01, 0.02), Kit.oak, r: 0.008) }; m.box(V(0, 0, 0.05), V(a + 0.02, b + 0.02, 0.014), Kit.pale, r: 0.008)
            for z in 0..<nz { for x in 0..<nx { for y in 0..<ny where z < nz - 1 || (x * 3 + y) % 4 != 1 { m.box(V(Float(x) * 0.2 + 0.1 - a, Float(y) * 0.11 + 0.055 - b, 0.105 + Float(z) * 0.085), V(0.094, 0.049, 0.038), Kit.tone(k, m.luck.any(0.84, 1.16)), r: 0.012) } } }
        }
    }
    /// Rails along y.
    static func rails(_ m: Model, _ x: Float, _ y0: Float, _ y1: Float, _ t: Int, z: Float = 0.06) {
        let n = Int((y1 - y0) / 0.13); for i in 0..<n { m.box(V(x, y0 + (Float(i) + 0.5) * (y1 - y0) / Float(n), z), V(0.19, 0.035, 0.022), t == 3 ? People.stone(2) : Kit.oak, r: 0.012) }
        for e: Float in [-0.12, 0.12] { m.box(V(x + e, (y0 + y1) / 2, z + 0.035), V(0.016, (y1 - y0) / 2, 0.022), t == 0 ? Kit.wood : steel, r: 0.008) }
    }
    /// A cart on rails, full of something.
    static func cart(_ m: Model, _ p: V, turn: Float, _ t: Int, _ load: Mat, s: Float = 1) {
        m.put(p, z: turn, scale: s) {
            let k = [Kit.wood, Kit.pale, People.red, People.white][t], rim = [Kit.oak, Kit.iron, People.black, Kit.gold][t]
            m.box(V(0, 0, 0.27), V(0.15, 0.21, 0.12), k, r: 0.025, taper: 0.9); m.box(V(0, 0, 0.14), V(0.13, 0.23, 0.025), People.black)
            for e: Float in [-1, 1] { m.rod(V(e * 0.17, -0.235, 0.39), V(e * 0.17, 0.235, 0.39), 0.022, nil, rim); m.rod(V(-0.17, e * 0.235, 0.39), V(0.17, e * 0.235, 0.39), 0.022, nil, rim); for y: Float in [-0.12, 0.12] { m.put(V(e * 0.13, y, 0.08), y: 90) { m.lathe(.zero, [SIMD2(0, -0.02), SIMD2(0.07, -0.02), SIMD2(0.07, 0.02), SIMD2(0, 0.02)], rim) } } }
            if t > 0 { for y: Float in [-0.12, 0.12] { m.box(V(0, y, 0.27), V(0.17, 0.018, 0.12), rim, r: 0.01, taper: 0.9) } }
            heap(m, V(0, 0, 0.36), 0.16, 0.15, load, lump: 0.06)
        }
    }
    /// A belt that carries something up from a to b.
    static func belt(_ m: Model, _ a: V, _ b: V, _ k: Mat, _ load: Mat) {
        let d = b - a, flat = (d.x * d.x + d.y * d.y).squareRoot(), l = simd_length(d) / 2
        m.put((a + b) / 2, z: atan2(d.y, d.x) * 180 / .pi, y: -atan2(d.z, flat) * 180 / .pi) {
            m.box(.zero, V(l, 0.09, 0.025), People.rubber); for e: Float in [-0.1, 0.1] { m.box(V(0, e, 0.01), V(l + 0.03, 0.02, 0.05), k, r: 0.012) }
            for i in 0..<Int(l / 0.07) { m.ball(V(-l + 0.07 + Float(i) * 0.14, m.luck.any(-0.03, 0.03), 0.05), V(0.05, 0.045, 0.04), Kit.tone(load, m.luck.any(0.9, 1.3)), rough: 0.01) }
        }
        for f: Float in [0.35, 0.75] { let p = a + d * f; m.rod(V(p.x, p.y, 0), p, 0.026, nil, k) }
    }
    static func glow(_ m: Model, _ p: V, _ reach: Float = 1.5) { m.lamps.append(Lamp(at: m.place(p), color: V(4.2, 1.7, 0.4), reach: reach)) }
    static func ground(_ m: Model, _ n: Float, _ k: Mat) { Kit.yard(m, n); m.box(V(n / 2, n / 2, 0.03), V(n / 2 - 0.13, n / 2 - 0.13, 0.03), k, r: 0.03, rough: 0.02) }

    // MARK: Woodcutter

    static func woodcutter(_ t: Int) -> Model {
        let m = Model(); m.luck = Luck(300 + t); ground(m, 2, People.lawn)
        let c = V(0.68, 0.56, 0), hx: Float = 0.44, hy: Float = 0.34, h: Float = [0.58, 0.66, 0.92, 0.95][t]
        if t < 2 {
            // A hut of logs
            let z0: Float = t == 0 ? 0.05 : 0.16, r: Float = 0.058, n = Int((h - z0) / (r * 1.85)); m.box(c + V(0, 0, h / 2), V(hx - 0.02, hy - 0.02, h / 2), Kit.oak)
            if t == 1 { People.wall(m, c, hx + 0.05, hy + 0.05, 0.16, rows: 1, Kit.stone) }
            for i in 0..<n { let z = z0 + r + Float(i) * r * 1.85; log(m, c + V(0, hy, z), hx + 0.1, r, alongY: false); log(m, c + V(hx, 0, z + r * 0.5), hy + 0.1, r, alongY: true) }
            People.roof(m, c + V(0, 0, h), hx, hy, 0.44, t, [People.thatch, pine][t], Kit.wood)
        } else {
            People.block(m, c, hx, hy, h, t)
            if t == 2 { People.roof(m, c + V(0, 0, h), hx, hy, 0.4, t, pine, People.brick) } else { People.garden(m, c + V(0, 0, h), hx, hy); for x: Float in [-0.36, -0.12, 0.12, 0.36] { m.box(c + V(x, hy + 0.03, 0.72), V(0.035, 0.03, 0.2), Kit.pale) }; People.tree(m, c + V(-0.15, -0.05, h + 0.1), 0.6, Mat(color: rgb(0x3F8A4C), stuff: .leaf)) }
        }
        People.side(m, c, 0) { People.door(m, V(-0.16, hy + 0.05, 0.04), 0.12, 0.42, [Kit.oak, pine, pine, People.teal][t], People.trim(t)); if t < 3 { People.window(m, V(0.22, hy + 0.05, 0.27), 0.08, 0.17, People.trim(t)) } }
        if t < 3 { People.side(m, c, 1) { People.window(m, V(0, hx + 0.05, 0.27), 0.09, 0.18, People.trim(t)) } }
        if t == 1 { People.chimney(m, c + V(-0.25, -0.1, h), 0.56, Kit.stone, puffs: 2) }; if t == 2 { stack(m, V(0.26, 0.3, 0), 0.11, 1.75, People.brick, People.stone(2), puffs: 3) }
        // The pile, which grows
        logs(m, V(1.52, 0.62, 0.05), 0.36, [0.085, 0.085, 0.088, 0.088][t], [3, 3, 4, 4][t], 4, alongY: true)
        for e: Float in [-1, 1] { m.rod(V(1.52 + e * 0.38, 0.95, 0), V(1.52 + e * 0.38, 0.95, 0.34), 0.03, nil, People.post(t)) }
        // Where the logs are sawn
        if t == 0 {
            for x: Float in [0.95, 1.5] { for e: Float in [-1, 1] { m.rod(V(x, 1.42 + e * 0.15, 0.04), V(x, 1.42 - e * 0.1, 0.46), 0.03, nil, Kit.oak) } }
            log(m, V(1.22, 1.42, 0.42), 0.46, 0.1, alongY: false)
            m.put(V(1.25, 1.55, 0.5), y: -12) { var o: [SIMD2<Float>] = [SIMD2(0.42, 0.06), SIMD2(-0.42, 0.06)]; for i in 0...14 { o.append(SIMD2(-0.42 + Float(i) * 0.06, i % 2 == 0 ? -0.02 : -0.07)) }; m.slab(.zero, o, 0.014, steel, r: 0.004); for e: Float in [-1, 1] { m.rod(V(e * 0.43, 0, -0.04), V(e * 0.43, 0, 0.2), 0.028, nil, Kit.pale) } }
        } else {
            let k = [Kit.oak, Kit.oak, People.red, People.white][t], top: Float = 0.27, r: Float = [0, 0.27, 0.34, 0.38][t]
            m.box(V(1.14, 1.4, top), V(0.66, 0.19, 0.03), t == 3 ? People.white : Kit.pale); for x: Float in [0.56, 1.14, 1.72] { for y: Float in [1.26, 1.54] { m.box(V(x, y, top / 2), V(0.035, 0.03, top / 2), k) } }
            if t > 1 { m.box(V(1.14, 1.57, top), V(0.67, 0.025, 0.05), t == 3 ? Kit.gold : People.red) }
            log(m, V(1.42, 1.38, top + 0.13), 0.3, 0.1, alongY: false); for e: Float in [-0.04, 0.04] { m.box(V(0.7, 1.38 + e, top + 0.1), V(0.22, 0.03, 0.06), Kit.tone(Kit.pale, 1.2)) }
            blade(m, V(1.02, 1.42, top + 0.14), r, t == 3 ? Kit.gold : steel, t == 2 ? People.red : t == 3 ? People.teal : Kit.oak)
            if t == 2 { m.box(V(0.88, 1.16, 0.17), V(0.16, 0.1, 0.17), People.black); wheel(m, V(0.88, 1.28, 0.2), 0.13, People.red, People.red) }
            if t == 1 { wheel(m, V(1.02, 1.2, top + 0.14), 0.12, Kit.iron, Kit.iron) }
        }
        planks(m, V(0.38, 1.38, 0.06), 0.34, [2, 4, 6, 7][t])
        // A block with an axe in it
        let q = V(1.62, 1.72, 0.05); m.lathe(q, [SIMD2(0, 0), SIMD2(0.13, 0), SIMD2(0.11, 0.17), SIMD2(0, 0.17)], Defences.bark, rough: 0.008); m.lathe(q + V(0, 0, 0.16), [SIMD2(0, 0), SIMD2(0.095, 0), SIMD2(0.095, 0.02), SIMD2(0, 0.02)], Kit.pale, r: 0.005)
        m.rod(q + V(0.02, 0, 0.24), q + V(-0.24, 0.05, 0.46), 0.022, nil, Kit.pale); m.put(q + V(0.02, 0, 0.23), y: 35) { m.slab(.zero, [SIMD2(-0.05, -0.1), SIMD2(0.06, -0.1), SIMD2(0.03, 0.06), SIMD2(-0.03, 0.06)], 0.025, steel) }
        for i in 0..<5 { let a = m.luck.any(0, 360); m.put(V(1.18 + Float(i % 3) * 0.12, 1.74 + Float(i / 3) * 0.1, 0.08 + Float(i / 3) * 0.04), z: a) { m.box(.zero, V(0.085, 0.03, 0.03), Kit.tone(Kit.pale, m.luck.any(0.95, 1.2)), r: 0.012) } }
        People.tree(m, V(0.2, 1.02, 0.03), 0.9, Mat(color: rgb(0x3F8A4C), stuff: .leaf)); if t < 2 { People.tree(m, V(1.2, 0.2, 0.03), 1.0, Mat(color: rgb(0x4B9646), stuff: .leaf)) }
        if t > 0 { People.street(m, V(0.72, 1.8, 0.03), t, high: 0.45) }; People.bush(m, V(0.2, 1.82, 0.04), 0.8, bloom: People.petals[t])
        return m
    }

    // MARK: Clay pit

    static func claypit(_ t: Int) -> Model {
        let m = Model(); m.luck = Luck(320 + t); ground(m, 2, Kit.tone(orange, 0.85))
        let n = t == 0 ? 3 : 4, h: Float = [0.19, 0.19, 0.21, 0.22][t], top = Float(n) * h
        func round(_ i: Int) -> (V, Float) { (V(1.35 + Float(i) * 0.07, 1.35 + Float(i) * 0.07, 0), 0.6 + Float(i + 4 - n) * 0.25) }
        func layer(_ i: Int, _ z: Float, _ half: Float, _ k: Mat, rough: Float, more: Float = 0) {
            let (c, r) = round(i); m.melt(0.02, rough: rough) { m.box(V(1, 1, z), V(0.9, 0.9, half), k, r: 0.05); m.lathe(V(c.x, c.y, z - half - 0.1), [SIMD2(0, 0), SIMD2(r + more, 0), SIMD2(r + more + 0.04, half * 2 + 0.2), SIMD2(0, half * 2 + 0.2)], k, cut: true); m.box(V(1.75, 1.75, z), V(0.42, 0.42, half + 0.1), k, cut: true) }
        }
        for i in 0..<n { layer(i, h * (Float(i) + 0.5), h / 2 + 0.01, Kit.tone(orange, [0.82, 1.02, 0.9, 1.12][i]), rough: 0.018) }
        layer(n - 1, top + 0.015, 0.03, People.lawn, rough: 0.02, more: 0.05)
        m.ball(V(1.18, 1.18, 0.055), V(0.3, 0.27, 0.025), Mat(color: rgb(0x4FB9C4), stuff: .gloss, shine: 1))
        // Ways down: a ladder, later steps
        func step(_ a: Float, _ i: Int) { let (c, r) = round(i), d = V(cos(a), sin(a), 0); for j in 0..<2 { let z = h * (Float(i) + Float(2 - j) / 3); m.put(c + d * (r - 0.05 - Float(j) * 0.09) + V(0, 0, 0), z: a * 180 / .pi) { m.box(V(0, 0, z / 2), V(0.05, 0.13, z / 2), Kit.tone([Kit.pale, Kit.stone, People.stone(2), People.white][t], j == 0 ? 1 : 0.92), r: 0.015) } } }
        if t == 0 { let (c, r) = round(0), a: Float = -1.75, d = V(cos(a), sin(a), 0); ladder(m, c + d * (r - 0.2) + V(0, 0, 0.04), c + d * (r + 0.05) + V(0, 0, h * 2 + 0.16), V(0.08, 0, 0), Kit.pale) } else { for i in 0..<n { step(-1.75, i) } }
        // The crane on the left, its bucket over the pit
        let q = V(0.3, 0.86, top + 0.03), tip = V(1.22, 0.92, top + [0.95, 1.0, 1.15, 1.25][t]), low = V(tip.x, tip.y, [0.42, 0.46, 0.5, 0.52][t])
        switch t {
        case 0:
            for e: Float in [-1, 1] { m.rod(q + V(0.12, e * 0.2, -0.05), q + V(0.16, 0, 0.72), 0.042, nil, Kit.oak) }
            m.rod(q + V(-0.2, 0, 0.5), tip, 0.045, 0.03, Kit.wood); Defences.boulder(m, q + V(-0.14, 0, 0.4), 0.13); m.ball(q + V(0.16, 0, 0.7), 0.07, Kit.rope)
        case 1:
            m.box(q + V(0, 0, 0.02), V(0.18, 0.18, 0.04), Kit.oak); m.rod(q, q + V(0, 0, 0.95), 0.06, nil, Kit.wood); m.rod(q + V(0, 0, 0.35), tip, 0.045, 0.035, Kit.wood); m.rod(q + V(0, 0, 0.9), tip, 0.015, nil, Kit.rope); wheel(m, q + V(0.03, 0.16, 0.3), 0.23, Kit.oak, Kit.pale); wheel(m, q + V(0.03, 0.08, 0.3), 0.23, Kit.oak, Kit.pale)
        case 2:
            m.lathe(q, [SIMD2(0, 0), SIMD2(0.22, 0), SIMD2(0.2, 0.08), SIMD2(0, 0.08)], People.black); m.box(q + V(-0.04, 0, 0.25), V(0.2, 0.16, 0.17), People.red); m.box(q + V(-0.04, 0, 0.44), V(0.24, 0.2, 0.025), People.black); m.box(q + V(0.0, 0.155, 0.3), V(0.1, 0.015, 0.07), Kit.lamp, r: 0.01)
            m.lathe(q + V(-0.14, -0.06, 0.44), [SIMD2(0, 0), SIMD2(0.055, 0), SIMD2(0.05, 0.28), SIMD2(0.075, 0.32), SIMD2(0, 0.32)], People.black); smoke(m, q + V(-0.14, -0.06, 0.76), 3, 0.9)
            truss(m, q + V(0.14, 0, 0.2), tip, 0.075, 0.03, People.red, n: 7); m.rod(q + V(-0.1, 0, 0.46), tip, 0.012, nil, steel)
        default:
            m.lathe(q, [SIMD2(0, 0), SIMD2(0.2, 0), SIMD2(0.17, 0.1), SIMD2(0, 0.1)], People.white); truss(m, q + V(0, 0, 0.05), q + V(0, 0, 1.2), 0.07, 0.07, Kit.gold, n: 7); m.box(q + V(0, 0.03, 1.02), V(0.12, 0.13, 0.12), People.teal); m.box(q + V(0.05, 0.1, 1.04), V(0.08, 0.075, 0.07), Kit.lamp)
            let y = V(0, 0, tip.z - q.z); truss(m, q + y - V(0.14, 0, 0), tip + V(0.18, 0.01, 0), 0.05, 0.035, Kit.gold, n: 10, r: 0.016); m.box(q + y - V(0.16, 0, 0.05), V(0.08, 0.08, 0.1), People.white); let peak = q + y + V(0, 0, 0.26); m.rod(q + y, peak, 0.03, nil, People.white); m.rod(peak, tip, 0.012, nil, People.white); m.rod(peak, q + y - V(0.14, 0, 0), 0.012, nil, People.white)
        }
        m.rod(tip, low + V(0, 0, 0.22), 0.012, nil, t < 2 ? Kit.rope : steel)
        if t < 3 { m.lathe(low - V(0, 0, 0.06), [SIMD2(0, 0), SIMD2(0.09, 0), SIMD2(0.12, 0.17), SIMD2(0, 0.17)], [Kit.pale, Kit.wood, People.black][t]); heap(m, low + V(0, 0, 0.1), 0.1, 0.08, orange, lump: 0.045); for e: Float in [-0.11, 0.11] { m.rod(low + V(e, 0, 0.11), low + V(0, 0, 0.24), 0.01, nil, t < 2 ? Kit.rope : steel) } } else {
            m.box(low + V(0, 0, 0.2), V(0.06, 0.05, 0.04), Kit.gold); for e: Float in [-1, 1] { m.put(low + V(e * 0.03, 0, 0.17), y: e * 24) { m.box(V(e * 0.05, 0, -0.09), V(0.065, 0.1, 0.1), People.teal, r: 0.03) } }; m.ball(low - V(0, 0, 0.04), V(0.08, 0.07, 0.06), orange, rough: 0.02)
        }
        // The pitmen's hut
        if t > 0 { let c = V(0.42, 0.36, top); People.block(m, c, 0.24, 0.2, [0, 0.34, 0.42, 0.5][t], t); if t < 3 { People.roof(m, c + V(0, 0, [0, 0.34, 0.42][t]), 0.24, 0.2, 0.22, t, People.tile, [Kit.stone, Kit.stone, People.brick][t]); People.side(m, c, 1) { People.window(m, V(0, 0.25, 0.13), 0.06, 0.12, People.trim(t)) } } else { People.garden(m, c + V(0, 0, 0.5), 0.24, 0.2) } }
        // What was dug, and a cart
        let y0: Float = 1.66; if t > 0 { rails(m, 1.5, 1.28, 1.92, t) }; cart(m, V(1.5, t == 0 ? 1.55 : y0, t == 0 ? 0.04 : 0.09), turn: t == 0 ? 24 : 0, t, Kit.tone(orange, 1.12)); for i in 0..<3 { m.put(V(1.02 + Float(i) * 0.02, 1.62 + Float(i % 2) * 0.16, 0.1), z: Float(i) * 30) { m.box(.zero, V(0.085, 0.07, 0.06), Kit.tone(orange, 1.15), r: 0.03, rough: 0.01) } }
        m.rod(V(1.2, 1.78, 0.05), V(1.24, 1.72, 0.5), 0.018, nil, Kit.pale); m.box(V(1.2, 1.78, 0.1), V(0.055, 0.02, 0.08), steel, r: 0.015); m.rod(V(1.18, 1.72, 0.5), V(1.3, 1.72, 0.5), 0.02, nil, Kit.pale)
        People.bush(m, V(1.1, 0.24, top + 0.02), 0.7, bloom: People.petals[1]); People.bush(m, V(1.66, 0.2, top), 0.6); if t > 0 { People.street(m, V(0.22, 1.5, top), t, high: 0.4) } else { People.tree(m, V(0.34, 0.34, top), 0.8) }
        return m
    }

    // MARK: Iron mine

    static func ironmine(_ t: Int) -> Model {
        let m = Model(); m.luck = Luck(340 + t); ground(m, 2, Mat(color: rgb(0xB77B55), stuff: .earth, shine: 0))
        // The hill: broad steps of rock, red from the ore
        let balls: [(V, V)] = [(V(0.62, 0.58, 0.1), V(0.5, 0.48, 1.3)), (V(1.02, 0.5, 0.1), V(0.52, 0.42, 1.02)), (V(0.38, 0.95, 0.05), V(0.3, 0.44, 0.8)), (V(1.42, 0.42, 0), V(0.42, 0.34, 0.62)), (V(0.84, 0.85, 0), V(0.5, 0.32, 0.9))]
        m.melt(0.12, rough: 0.05) { for (i, b) in balls.enumerated() { m.ball(b.0, b.1, Kit.tone(rust, [0.95, 1.08, 0.88, 1, 1.05][i])) } }
        for i in 0..<46 { let b = balls[i % 5], a = m.luck.any(-0.9, 2.5), u = m.luck.any(0.1, 0.92), w = (1 - u * u).squareRoot(), p = b.0 + V(cos(a) * w, sin(a) * w, u) * b.1, s = m.luck.any(0.06, 0.13); if p.x > 0.12 && p.y > 0.12 && p.y < 1.22 { m.put(p, z: m.luck.any(0, 90), y: m.luck.any(-25, 25), x: m.luck.any(-25, 25)) { m.box(.zero, V(s, s * 0.85, s * 0.75), i % 4 == 0 ? ore : Kit.tone(rust, m.luck.any(0.7, 1.3)), r: s * 0.25, rough: 0.008) } } }
        for p in [V(0.5, 0.42, 1.36), V(0.72, 0.6, 1.34), V(1.1, 0.4, 1.08)] { m.ball(p, V(0.2, 0.17, 0.06), People.lawn, rough: 0.03) }; People.tree(m, V(0.5, 0.42, 1.34), 0.62, Mat(color: rgb(0x4B9646), stuff: .leaf))
        // The way in
        let x: Float = 0.82, y: Float = 1.2, w: Float = [0.21, 0.22, 0.24, 0.25][t], h: Float = [0.56, 0.6, 0.66, 0.68][t], p = V(x, y, 0.04)
        m.box(V(x, y - 0.14, h / 2 + 0.06), V(w + 0.13, 0.16, h / 2 + 0.07), Kit.tone(rust, 0.8), rough: 0.02)
        switch t {
        case 0:
            m.box(p + V(0, 0.01, h / 2), V(w, 0.03, h / 2), hole); for e: Float in [-1, 1] { log(m, p + V(e * (w + 0.03), 0.06, 0.14), 0.05, 0.07, alongY: true); Defences.log(m, p + V(e * (w + 0.06), 0.06, 0), p + V(e * w, 0.06, h), 0.065, Kit.wood) }; log(m, p + V(0, 0.07, h + 0.05), w + 0.17, 0.075, alongY: false)
        default:
            let k = [Kit.stone, Kit.stone, People.brick, People.white][t], n = 9
            People.wall(m, V(x, y - 0.03, 0.04), w + 0.17, 0.08, h + 0.2, rows: 5, k, wide: 0.2); m.slab(p + V(0, 0.07, 0), People.arch(w, h), 0.045, hole)
            for i in 0...n { let a = Float(i) / Float(n) * .pi; m.put(p + V(cos(a) * (w + 0.04), 0.1, h - w + sin(a) * (w + 0.04)), y: 90 - a * 180 / .pi) { m.box(.zero, V(0.045, 0.07, 0.06), t == 3 ? Kit.gold : Kit.tone([Kit.pale, Kit.pale, People.stone(2)][t], i % 2 == 0 ? 1 : 0.9), r: 0.015) } }
            for e: Float in [-1, 1] { m.box(p + V(e * (w + 0.04), 0.1, (h - w) / 2), V(0.06, 0.07, (h - w) / 2), t == 3 ? Kit.gold : [Kit.pale, Kit.pale, People.stone(2)][t]) }
            m.box(V(x, y - 0.02, h + 0.26), V(w + 0.24, 0.13, 0.04), t == 1 ? Kit.pale : t == 2 ? People.stone(2) : Kit.gold)
            // The sign: crossed picks
            let g = V(x, y + 0.08, h + 0.4); disc(m, g - V(0, 0.04, 0), 0.17, 0.04, t == 3 ? People.teal : t == 2 ? People.black : Kit.oak); for e: Float in [-1, 1] { m.rod(g + V(-0.1 * e, 0.02, -0.1), g + V(0.09 * e, 0.02, 0.09), 0.017, nil, Kit.pale); m.rod(g + V(0.02 * e, 0.03, 0.12), g + V(0.13 * e, 0.03, 0.02), 0.02, nil, steel) }
        }
        for e: Float in [-1, 1] where t > 0 || e > 0 { People.lantern(m, p + V(e * (w + 0.12), 0.18, h - 0.05), 0.95, t == 3 ? Kit.gold : People.black) }; m.ball(p + V(0, 0.12, 0.3), 0.001, hole); glow(m, p + V(0, 0.2, 0.4), 0.8)
        rails(m, x, y + 0.02, 1.9, t); cart(m, V(x, 1.66, 0.09), turn: 0, t, ore, s: [0.95, 1, 1.05, 1.1][t])
        // On the right: the ore, and the house of the engine
        heap(m, V(1.5, [1.25, 1.35, 1.42, 1.5][t], 0.04), [0.32, 0.32, 0.33, 0.3][t], [0.32, 0.36, 0.42, 0.4][t], ore, lump: 0.08)
        switch t {
        case 0: m.rod(V(1.3, 1.72, 0.05), V(1.36, 1.6, 0.5), 0.022, nil, Kit.pale); m.rod(V(1.22, 1.58, 0.44), V(1.5, 1.62, 0.44), 0.025, nil, steel)
        case 1:
            let c = V(1.5, 0.78, 0); for e: Float in [-1, 1] { for f: Float in [-1, 1] { m.rod(c + V(e * 0.24, f * 0.2, 0), c + V(e * 0.24, f * 0.2, 0.56), 0.035, nil, Kit.oak) } }; People.roof(m, c + V(0, 0, 0.56), 0.26, 0.22, 0.26, 1, People.tile, Kit.wood); m.box(c + V(0, 0, 0.16), V(0.2, 0.15, 0.12), Kit.oak); heap(m, c + V(0, 0, 0.27), 0.16, 0.1, ore)
        default:
            let c = V(1.5, 0.66, 0), hh: Float = t == 2 ? 0.74 : 0.95; People.block(m, c, 0.3, 0.28, hh, t); People.row(m, c, 0.3, 0.28, 0, 0.24, 0.26, t, w: 0.09); People.row(m, c, 0.3, 0.28, 1, 0.24, 0.26, t, w: 0.09)
            if t == 2 { People.roof(m, c + V(0, 0, hh), 0.3, 0.28, 0.3, 2, soot, People.brick); stack(m, V(1.72, 0.24, 0), 0.1, 1.7, People.brick, People.stone(2), puffs: 3) } else { People.garden(m, c + V(0, 0, hh), 0.3, 0.28); belt(m, V(1.5, 1.52, 0.35), V(1.5, 0.94, 0.8), Kit.gold, ore) }
        }
        People.bush(m, V(0.24, 1.6, 0.04), 0.9); People.bush(m, V(0.34, 1.78, 0.04), 0.7, bloom: People.petals[t]); if t > 0 { People.street(m, V(1.24, 1.8, 0.03), t, high: 0.45) }
        return m
    }

    // MARK: Coal mine

    static func coalmine(_ t: Int) -> Model {
        let m = Model(); m.luck = Luck(360 + t); ground(m, 2, gravel)
        let s = V(1.22, 0.72, 0), high: Float = [1.2, 1.75, 2.15, 2.3][t], a: Float = [0.26, 0.26, 0.26, 0.24][t], k = [Kit.wood, Kit.wood, People.red, People.white][t], c = V(0.5, 0.55, 0), h: Float = [0.5, 0.62, 0.84, 0.95][t]
        // The winding house
        if t > 0 {
            People.block(m, c, 0.34, 0.36, h, t); People.row(m, c, 0.34, 0.36, 1, 0.26, 0.24, t, w: 0.09)
            People.side(m, c, 0) { People.door(m, V(0, 0.39, 0.04), 0.12, 0.42, [Kit.oak, People.blue, People.blue, People.teal][t], People.trim(t)) }
            if t < 3 { People.roof(m, c + V(0, 0, h), 0.34, 0.36, 0.34, t, soot, [Kit.stone, Kit.stone, People.brick][t]) } else { People.garden(m, c + V(0, 0, h), 0.34, 0.36) }
            if t == 1 { People.chimney(m, c + V(-0.18, -0.2, h), 0.6, Kit.stone, puffs: 2) }; if t == 2 { stack(m, V(0.24, 0.2, 0), 0.12, 2.0, People.brick, People.stone(2), puffs: 3, Kit.tone(People.smoke, 0.75)) }
        } else { People.tree(m, V(0.34, 0.36, 0.03), 0.95) }
        // The shaft
        People.wall(m, s, a + 0.12, a + 0.12, 0.14, rows: 1, People.stone(t), wide: 0.2); m.box(s + V(0, 0, 0.135), V(a - 0.03, a - 0.03, 0.02), hole)
        let top = s + V(0, 0, high), r: Float = [0.13, 0.25, 0.29, 0.34][t]
        switch t {
        case 0:
            // A windlass under a roof of straw
            for e: Float in [-1, 1] { Defences.log(m, s + V(e * (a + 0.06), 0, 0.1), s + V(e * (a + 0.06), 0, high), 0.06, Kit.wood); for f: Float in [-1, 1] { m.rod(s + V(e * (a + 0.06), f * 0.28, 0.1), s + V(e * (a + 0.06), 0, 0.75), 0.035, nil, Kit.oak) } }
            m.put(s + V(0, 0, 0.78), z: -90, x: -90) { m.lathe(.zero, [SIMD2(0, -0.3), SIMD2(0.085, -0.3), SIMD2(0.085, 0.3), SIMD2(0, 0.3)], Kit.pale); for i in 0..<6 { m.ring(V(0, 0, Float(i) * 0.045 - 0.11), 0.095, 0.022, Kit.rope) } }
            m.rod(s + V(a, 0, 0.78), s + V(a + 0.2, 0, 0.78), 0.022, nil, Kit.iron); m.rod(s + V(a + 0.2, 0, 0.78), s + V(a + 0.2, 0.12, 0.62), 0.022, nil, Kit.iron); m.rod(s + V(a + 0.2, 0.12, 0.62), s + V(a + 0.32, 0.12, 0.62), 0.028, nil, Kit.pale)
            m.rod(s + V(0, 0.09, 0.78), s + V(0, 0.09, 0.48), 0.014, nil, Kit.rope); m.lathe(s + V(0, 0.09, 0.28), [SIMD2(0, 0), SIMD2(0.08, 0), SIMD2(0.11, 0.17), SIMD2(0, 0.17)], Kit.pale); heap(m, s + V(0, 0.09, 0.44), 0.09, 0.07, coal, lump: 0.045)
            People.roof(m, top, a + 0.1, 0.26, 0.28, 0, People.thatch, Kit.wood)
        default:
            func leg(_ x: Float, _ y: Float) { let p = s + V(x * a, y * a, 0.1), q = top + V(x * a * 0.55, y * a * 0.55, 0); t == 1 ? Defences.log(m, p, q, 0.055, k) : t == 2 ? m.rod(p, q, 0.042, nil, k) : m.rod(p, q, 0.05, nil, k) }
            for e: Float in [-1, 1] { for f: Float in [-1, 1] { leg(e, f) } }
            let n = t == 1 ? 3 : 4
            func at(_ i: Int, _ z: Float) -> V { let e: [(Float, Float)] = [(-1, 1), (1, 1), (1, -1), (-1, -1)]; let w = a * (1 - 0.45 * z); return s + V(e[i % 4].0 * w, e[i % 4].1 * w, 0.1 + (high - 0.1) * z) }
            for j in 0..<n { let z = Float(j) / Float(n), y = Float(j + 1) / Float(n); for i in 0..<4 { m.rod(at(i, y), at(i + 1, y), 0.03, nil, k); if i < 2 { m.rod(at(i, z), at(i + 1, y), 0.02, nil, t == 3 ? Kit.gold : k); m.rod(at(i + 1, z), at(i, y), 0.02, nil, t == 3 ? Kit.gold : k) } } }
            // The long legs that lean against the pull of the rope
            for f: Float in [-1, 1] { m.rod(top + V(0, f * a * 0.5, -0.05), V(s.x - 0.02, 0, 0.05) + V(-0.62, s.y + f * 0.2, 0), t == 1 ? 0.045 : 0.038, nil, k) }
            m.box(top, V(a * 0.55 + 0.12, a * 0.55 + 0.12, 0.035), t == 1 ? Kit.pale : t == 2 ? People.black : Kit.gold)
            let g = top + V(0, 0.05, r + 0.06), rim = [Kit.iron, Kit.iron, People.black, Kit.gold][t]
            for f: Float in [-0.09, 0.17] { m.rod(top + V(-0.13, f, 0), g + V(0, f - 0.05, 0), 0.028, nil, k); m.rod(top + V(0.13, f, 0), g + V(0, f - 0.05, 0), 0.028, nil, k) }
            wheel(m, g, r, rim, rim); m.rod(g + V(r, 0, 0), s + V(r, 0.05, 0.3), 0.013, nil, steel); m.rod(g + V(-r * 0.6, 0, r * 0.8), c + V(0.1, 0, h + 0.2), 0.013, nil, steel)
            if t > 1 { m.box(s + V(0, 0.02, 0.38), V(0.13, 0.13, 0.17), t == 2 ? Kit.gold : People.teal); m.box(s + V(0, 0.145, 0.38), V(0.09, 0.02, 0.12), Kit.lamp); glow(m, s + V(0, 0.3, 0.4), 0.8) }
            if t == 3 { m.put(top + V(0, 0, r * 2 + 0.2)) { m.box(.zero, V(0.22, 0.2, 0.03), People.white); m.box(V(0, 0, 0.02), V(0.23, 0.21, 0.012), Kit.gold, r: 0.01) }; for e: Float in [-0.19, 0.19] { m.rod(top + V(e, -0.1, 0), top + V(e, -0.1, r * 2 + 0.2), 0.022, nil, People.white) } }
        }
        // Black heaps, and a cart
        let big: Float = [0.3, 0.33, 0.36, 0.36][t]; heap(m, V(0.5, 1.5, 0.04), big + 0.03, big * 1.25, coal, lump: 0.085); heap(m, V(1.62, 1.42, 0.04), big * 0.75, big, coal, lump: 0.075); if t == 3 { belt(m, V(1.24, 1.1, 0.2), V(0.62, 1.42, 0.66), Kit.gold, coal) }
        rails(m, 1.12, 1.12, 1.9, t); cart(m, V(1.12, 1.62, 0.09), turn: 0, t, coal, s: 1.05); if t == 0 { m.rod(V(0.86, 1.82, 0.05), V(0.8, 1.66, 0.5), 0.02, nil, Kit.pale); m.box(V(0.86, 1.83, 0.1), V(0.06, 0.02, 0.085), steel, r: 0.015) }
        if t > 0 { People.street(m, V(1.5, 1.8, 0.03), t, high: 0.45) } else { m.rod(V(1.5, 1.78, 0), V(1.5, 1.78, 0.45), 0.03, nil, Kit.oak); People.lantern(m, V(1.5, 1.86, 0.38), 1) }
        return m
    }

    // MARK: Brickworks

    static func brickworks(_ t: Int) -> Model {
        let m = Model(); m.luck = Luck(380 + t); ground(m, 3, Mat(color: rgb(0xD9AE78), stuff: .earth, shine: 0))
        let band = [Kit.wood, Kit.iron, Kit.iron, Kit.gold][t]
        func mouth(_ c: V, _ r: Float, _ w: Float, _ h: Float, _ s: Int) { People.side(m, c, s) { m.slab(V(0, r, 0.04), People.arch(w + 0.07, h + 0.08), 0.1, [Defences.field, Kit.stone, People.stone(2), People.white][t]); m.slab(V(0, r + 0.02, 0.04), People.arch(w, h), 0.1, hole); m.slab(V(0, r + 0.035, 0.04), People.arch(w * 0.75, h * 0.72), 0.1, hot); m.slab(V(0, r + 0.045, 0.04), People.arch(w * 0.45, h * 0.42), 0.1, melt); glow(m, V(0, r + 0.35, 0.25), 1.3) } }
        switch t {
        case 0:
            // A dome of clay
            let c = V(0.95, 0.95, 0); Defences.drum(m, c, 0.7, 0.2, rows: 1, across: 16, Defences.field); m.ball(c + V(0, 0, 0.16), V(0.66, 0.66, 0.84), Kit.tone(orange, 0.95), rough: 0.02); for z: Float in [0.45, 0.72] { let q = ((1 - pow((z - 0.16) / 0.84, 2)).squareRoot()) * 0.66; m.ring(c + V(0, 0, z), q, 0.035, Kit.tone(orange, 0.75)) }
            m.lathe(c + V(0, 0, 0.92), [SIMD2(0, 0), SIMD2(0.2, 0), SIMD2(0.15, 0.36), SIMD2(0.19, 0.42), SIMD2(0, 0.42)], Kit.tone(orange, 0.8), rough: 0.01); smoke(m, c + V(0, 0, 1.34), 4, 1.4); mouth(c, 0.62, 0.17, 0.42, 0)
        case 1: let c = V(0.95, 0.95, 0); bottle(m, c, 0.66, 1.9, rows: 15, People.brick, band); mouth(c, 0.64, 0.18, 0.5, 0); smoke(m, c + V(0, 0, 1.92), 4, 1.5)
        case 2: for (i, c) in [V(0.72, 1.5, 0), V(1.5, 0.78, 0)].enumerated() { bottle(m, c, 0.56, [1.9, 2.3][i], rows: [15, 18][i], People.brick, band); mouth(c, 0.55, 0.16, 0.48, 0); smoke(m, c + V(0, 0, [1.92, 2.32][i]), 3, 1.4) }
        default: for (i, c) in [V(0.72, 1.5, 0), V(1.5, 0.78, 0)].enumerated() { bottle(m, c, 0.56, [2.0, 2.5][i], rows: 1, Mat(color: rgb(0xE56A3A), stuff: .gloss, shine: 0.5), band, smooth: true); mouth(c, 0.55, 0.16, 0.48, 0); m.lathe(c, [SIMD2(0, 0), SIMD2(0.63, 0), SIMD2(0.61, 0.13), SIMD2(0, 0.13)], People.white); smoke(m, c + V(0, 0, [2.02, 2.52][i]), 2, 1.3) }
        }
        // The shed where wet bricks dry
        let d = V(2.3, 0.85, 0), dx: Float = t < 2 ? 0.5 : 0.42, dy: Float = 0.6, dh: Float = [0.72, 0.8, 0.95, 1.05][t], k = [Kit.oak, Kit.oak, People.black, People.white][t]
        for e: Float in [-1, 1] { for f: Float in [-1, 0, 1] { m.rod(d + V(e * dx, f * dy, 0), d + V(e * dx, f * dy, dh), 0.045, nil, k) } }
        for (i, z) in ([0.16, 0.42, 0.68] as [Float]).enumerated() where z < dh - 0.15 { m.box(d + V(0, 0, z), V(dx - 0.02, dy, 0.02), t == 3 ? Kit.gold : Kit.pale); for j in 0..<7 { m.box(d + V(dx - 0.1, Float(j) * 0.17 - 0.51, z + 0.075), V(0.09, 0.06, 0.055), Kit.tone(i == 0 ? fired : orange, m.luck.any(0.95, 1.2)), r: 0.015) }; for j in 0..<4 { m.box(d + V(Float(j) * 0.19 - 0.32, dy - 0.07, z + 0.075), V(0.07, 0.08, 0.055), Kit.tone(i == 0 ? fired : orange, m.luck.any(0.95, 1.2)), r: 0.015) } }
        if t < 3 { People.roof(m, d + V(0, 0, dh), dx, dy, 0.36, t, [People.thatch, People.tile, soot][t], [Kit.wood, Kit.wood, People.brick][t], alongY: true) } else { m.box(d + V(0, 0, dh + 0.04), V(dx + 0.12, dy + 0.12, 0.05), People.white); m.box(d + V(0, 0, dh + 0.04), V(dx + 0.13, dy + 0.13, 0.016), Kit.gold, r: 0.01); for j in 0..<3 { m.put(d + V(0, Float(j) * 0.38 - 0.38, dh + 0.17), y: 14) { m.box(.zero, V(0.38, 0.16, 0.02), People.night); for x: Float in [-0.13, 0.13] { m.box(V(x, 0, 0.012), V(0.008, 0.155, 0.014), People.chrome, r: 0.005) } } } }
        if t > 1 { stack(m, V(0.4, 0.4, 0), 0.19, [0, 0, 2.9, 3.0][t], t == 2 ? People.brick : People.white, t == 2 ? People.stone(2) : Kit.gold, puffs: 3) }
        // Stacks of bricks, more with every step
        let places: [(Float, Float, Int)] = [(2.45, 2.0, 4), (1.85, 2.45, 3), (1.3, 2.5, 5), (2.5, 2.55, 3), (0.7, 2.55, 4)]
        for i in 0..<[3, 4, 5, 5][t] { bricks(m, V(places[i].0, places[i].1, 0.05), 2, 4, places[i].2 + t / 2, turn: t == 0 ? m.luck.any(-12, 12) : 0) }
        // The table where clay becomes bricks
        let q = V(1.75, 1.75, 0.04); m.box(q + V(0, 0, 0.26), V(0.27, 0.16, 0.025), t == 3 ? People.white : Kit.pale); for e: Float in [-1, 1] { for f: Float in [-1, 1] { m.rod(q + V(e * 0.22, f * 0.11, 0), q + V(e * 0.22, f * 0.11, 0.26), 0.026, nil, k) } }; m.ball(q + V(-0.13, 0, 0.32), V(0.11, 0.1, 0.08), orange, rough: 0.015); for i in 0..<2 { m.box(q + V(0.05 + Float(i) * 0.13, 0.02, 0.325), V(0.05, 0.09, 0.04), Kit.tone(orange, 1.1), r: 0.012) }
        People.bush(m, V(0.25, 2.3, 0.04), 1, bloom: People.petals[t]); if t < 2 { People.tree(m, V(0.35, 1.95, 0.03), 0.9); People.tree(m, V(1.65, 0.28, 0.03), 0.95) }
        if t > 0 { People.street(m, V(2.1, 2.78, 0.03), t); People.street(m, V(0.35, 2.78, 0.03), t) }
        return m
    }

    // MARK: Foundry

    static func foundry(_ t: Int) -> Model {
        let m = Model(); m.luck = Luck(400 + t); ground(m, 3, [Kit.tone(gravel, 1.15), Kit.tone(gravel, 1.1), Kit.tone(People.road, 0.75), Kit.tone(People.road, 0.95)][t])
        let k = [Kit.oak, Kit.iron, People.black, People.white][t], band = [Kit.rope, Kit.iron, People.red, Kit.gold][t], ash = Kit.tone(People.smoke, 0.62)
        func gate(_ c: V, _ r: Float, _ w: Float, _ h: Float, _ s: Int, _ x: Float = 0) { People.side(m, c, s) { m.slab(V(x, r, 0.04), People.arch(w + 0.09, h + 0.1), 0.07, [Defences.field, Kit.pale, People.stone(2), Kit.gold][t]); m.slab(V(x, r + 0.01, 0.04), People.arch(w, h), 0.08, hole); m.slab(V(x, r + 0.02, 0.04), People.arch(w * 0.84, h * 0.84), 0.08, hot); m.slab(V(x, r + 0.03, 0.04), People.arch(w * 0.55, h * 0.56), 0.08, melt); glow(m, V(x, r + 0.4, 0.4), 1.8) } }
        if t == 0 {
            // A furnace of clay and stones, with bellows, and a shelter
            let c = V(1.0, 0.95, 0); Defences.drum(m, c, 0.6, 0.45, rows: 3, across: 15, Defences.field); m.lathe(c + V(0, 0, 0.4), [SIMD2(0, 0), SIMD2(0.56, 0), SIMD2(0.42, 0.7), SIMD2(0.3, 1.35), SIMD2(0.34, 1.45), SIMD2(0, 1.45)], Kit.tone(People.clay, 0.68), rough: 0.02); for z: Float in [0.55, 1.05, 1.5] { m.ring(c + V(0, 0, 0.4 + z * 0.95), 0.56 - z * 0.18, 0.035, Kit.oak) }
            m.lathe(c + V(0, 0, 1.84), [SIMD2(0, 0), SIMD2(0.25, 0), SIMD2(0.25, 0.03), SIMD2(0, 0.03)], melt, r: 0.004); glow(m, c + V(0, 0, 2.0), 1); smoke(m, c + V(0, 0, 1.95), 3, 1.5, ash); gate(c, 0.56, 0.2, 0.48, 0)
            let d = V(2.2, 0.8, 0); for e: Float in [-1, 1] { for f: Float in [-1, 1] { Defences.log(m, d + V(e * 0.45, f * 0.42, 0), d + V(e * 0.45, f * 0.42, 0.82), 0.055, Kit.wood) } }; People.roof(m, d + V(0, 0, 0.82), 0.47, 0.44, 0.42, 0, People.thatch, Kit.wood)
            m.put(d + V(-0.28, 0.05, 0.3)) { m.box(.zero, V(0.3, 0.2, 0.03), Kit.pale); m.put(V(0, 0, 0.12), y: 14) { m.box(.zero, V(0.3, 0.2, 0.03), Kit.pale) }; m.box(V(0.05, 0, 0.06), V(0.23, 0.17, 0.07), Kit.tone(Kit.wood, 0.7)); m.rod(V(-0.28, 0, 0.04), V(-0.62, 0, -0.02), 0.06, 0.035, Kit.iron) }; heap(m, d + V(0.3, 0.3, 0.02), 0.2, 0.2, coal)
        } else {
            let c = V(1.72, 0.82, 0), hx: Float = 0.98, hy: Float = 0.52, h: Float = [0, 1.0, 1.25, 1.35][t], wall = t == 1 ? Kit.tone(Kit.dark, 1.05) : t == 2 ? Kit.tone(People.brick, 0.74) : nil
            People.block(m, c, hx, hy, h, t, wall); gate(c, hy, 0.3, 0.78, 0, -0.35)
            if t < 3 { People.side(m, c, 0) { for x: Float in [0.28, 0.66] { People.window(m, V(x, hy + 0.01, 0.34), 0.12, 0.42, People.trim(t), isRound: t == 2) } }; People.row(m, c, hx, hy, 1, 0.34, 0.42, t, w: 0.12) }
            if t == 1 { People.roof(m, c + V(0, 0, h), hx, hy, 0.5, 1, soot, Kit.dark); m.box(c + V(0, 0, h + 0.56), V(0.5, 0.14, 0.12), Kit.oak); m.box(c + V(0, 0.06, h + 0.56), V(0.42, 0.1, 0.06), hot); m.box(c + V(0, 0, h + 0.71), V(0.58, 0.22, 0.035), soot) } else {
                // A roof like the teeth of a saw, light on its steep sides
                for i in 0..<4 { let w = hx / 4, p = c + V(Float(i) * w * 2 - hx + w, 0, h + 0.05); m.slab(p, [SIMD2(-w, 0), SIMD2(w, 0), SIMD2(w, 0.36), SIMD2(w - 0.05, 0.36)], hy + 0.03, t == 2 ? soot : People.white); m.box(p + V(w - 0.01, 0, 0.19), V(0.02, hy - 0.05, 0.12), i % 2 == 0 ? Kit.lamp : People.glass, r: 0.01); m.rod(p + V(w - 0.03, -hy, 0.37), p + V(w - 0.03, hy + 0.03, 0.37), 0.028, nil, t == 2 ? Defences.copper : Kit.gold) }
            }
            // The chimneys
            let at = [[V(0.42, 0.5, 0)], [V(0.42, 0.5, 0)], [V(0.4, 0.38, 0), V(0.4, 0.92, 0), V(0.4, 1.46, 0)], [V(0.4, 0.38, 0), V(0.4, 0.92, 0), V(0.4, 1.46, 0)]][t]
            for (i, p) in at.enumerated() { let high = [2.5, 2.9, 3.1][t - 1] - Float(i) * 0.38; stack(m, p, t == 1 ? 0.25 : 0.2, high, [Kit.dark, Kit.dark, soot, People.white][t], band, puffs: i == 1 ? 2 : 3, t == 3 ? People.smoke : ash); m.lathe(p + V(0, 0, high + 0.05), [SIMD2(0, 0), SIMD2(0.12, 0), SIMD2(0.12, 0.02), SIMD2(0, 0.02)], hot, r: 0.004) }
        }
        // The ladle hangs from a beam and pours
        let y: Float = 1.95, x0: Float = 0.62, x1: Float = 2.5, z: Float = [1.2, 1.4, 1.6, 1.7][t], l = V(1.35, y, [0.72, 0.78, 0.86, 0.9][t]), s: Float = [0.8, 1, 1.2, 1.3][t]
        for x in [x0, x1] { if t < 2 { for e: Float in [-1, 1] { m.rod(V(x, y + e * 0.24, 0), V(x, y, z), 0.05, nil, t == 0 ? Kit.wood : Kit.oak) } } else { truss(m, V(x, y, 0), V(x, y, z), 0.08, 0.08, t == 2 ? People.red : People.white, n: 6, r: 0.024); m.box(V(x, y, 0.06), V(0.15, 0.15, 0.06), People.stone(2)) } }
        if t < 2 { Defences.log(m, V(x0 - 0.12, y, z), V(x1 + 0.12, y, z), 0.07, Kit.wood) } else { m.box(V((x0 + x1) / 2, y, z + 0.06), V((x1 - x0) / 2 + 0.16, 0.08, 0.075), t == 2 ? People.yellow : Kit.gold); m.box(V(l.x, y, z - 0.01), V(0.16, 0.13, 0.08), t == 2 ? People.black : People.teal) }
        m.put(l, y: 24, scale: s) {
            m.lathe(V(0, 0, -0.2), [SIMD2(0, 0), SIMD2(0.19, 0), SIMD2(0.25, 0.4), SIMD2(0, 0.4)], [Kit.iron, Kit.iron, People.black, People.chrome][t]); for g: Float in [-0.1, 0.17] { m.ring(V(0, 0, g), 0.225 + g * 0.1, 0.028, t == 3 ? Kit.gold : t == 2 ? People.red : Kit.iron) }
            m.lathe(V(0, 0, 0.19), [SIMD2(0, 0), SIMD2(0.2, 0), SIMD2(0.2, 0.025), SIMD2(0, 0.025)], melt, r: 0.004); m.ball(V(0.25, 0, 0.18), V(0.07, 0.07, 0.035), melt)
        }
        for e: Float in [-1, 1] { m.rod(l + V(0, e * 0.25 * s, 0.05), V(l.x, y + e * 0.06, z), 0.02, nil, Kit.iron) }
        // The melt falls into a basin and runs on into the moulds
        let f = l + V(0.34, 0, 0.06) * s, b = V(f.x + 0.06, y, 0.2); m.rod(f, f + V(0.05, 0, -0.1), 0.045, nil, melt); m.rod(f + V(0.05, 0, -0.1), b, 0.045, 0.055, melt)
        m.box(V(b.x, y, 0.11), V(0.24, 0.2, 0.09), People.stone(t)); m.box(V(b.x, y, 0.2), V(0.18, 0.14, 0.015), melt, r: 0.01); m.box(V(b.x, 2.32, 0.09), V(0.09, 0.26, 0.05), People.stone(t)); m.box(V(b.x, 2.32, 0.14), V(0.045, 0.26, 0.014), hot, r: 0.01); glow(m, V(b.x, y + 0.2, 0.5), 2)
        m.box(V(1.55, 2.58, 0.08), V(1.05, 0.2, 0.045), Kit.tone(gravel, 0.7)); for i in 0..<6 { let p = V(0.72 + Float(i) * 0.335, 2.58, 0.13); m.box(p, V(0.135, 0.17, 0.05), [Kit.dark, Kit.iron, People.black, People.chrome][t]); m.box(p + V(0, 0, 0.045), V(0.095, 0.13, 0.014), [hot, melt, hot, melt, melt, hot][i], r: 0.01) }; glow(m, V(1.5, 2.6, 0.5), 1.6)
        for i in 0..<9 { let a = Float(i) * 0.7; m.ball(V(b.x + cos(a) * m.luck.any(0.12, 0.26), y + sin(a) * m.luck.any(0.12, 0.26), m.luck.any(0.28, 0.5)), 0.018, melt) }
        // Bars that are done
        for i in 0..<3 { for j in 0..<(3 - i) { m.box(V(0.34 + Float(j) * 0.14 + Float(i) * 0.07, 2.2, 0.11 + Float(i) * 0.095), V(0.06, 0.2, 0.042), t == 3 ? Kit.gold : steel, r: 0.018) } }
        if t > 0 { People.street(m, V(2.8, 2.4, 0.03), t); People.street(m, V(0.3, 2.8, 0.03), t) }
        return m
    }
}
