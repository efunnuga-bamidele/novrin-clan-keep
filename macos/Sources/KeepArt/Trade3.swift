import Foundation
import simd

/// The station, where trains stop, and the airfield, where planes do.
extension Trade {
    private static let coal = Mat(color: rgb(0x3A3742), stuff: .gloss, shine: 0.35), snow = Mat(color: rgb(0xFCF7EC), stuff: .gloss, shine: 0.4), mint = Mat(color: rgb(0x12A99B), stuff: .gloss, shine: 0.5), deep = Mat(color: rgb(0x1F5F78), stuff: .gloss, shine: 0.7), linen = cloth(0xFBEFD2)
    private static let sides: [Float] = [-1, 1]

    // MARK: What both use

    private static func flat(_ m: Model, _ z: Float, _ o: [SIMD2<Float>], _ half: Float, _ k: Mat, r: Float = 0.02) { m.put(V(0, 0, z), x: -90) { m.slab(.zero, o.map { SIMD2($0.x, -$0.y) }, half, k, r: r) } }
    private static func along(_ m: Model, _ p: V, _ o: [SIMD2<Float>], _ half: Float, _ k: Mat, r: Float = 0.015) { m.put(p, z: 90) { m.slab(.zero, o, half, k, r: r) } }
    private static func bow(_ w: Float, _ foot: Float, _ high: Float) -> [SIMD2<Float>] { [SIMD2(-w, 0)] + (0...10).map { let a = .pi * (1 - Float($0) / 10); return SIMD2(cos(a) * w, foot + sin(a) * (high - foot)) } + [SIMD2(w, 0)] }
    private static func light(_ m: Model, _ p: V, _ r: Float, reach: Float = 0.7) { m.ball(p, r, Kit.lamp); m.lamps.append(Lamp(at: m.place(p + V(0.08, 0, 0)), color: V(2.2, 1.4, 0.6), reach: reach)) }
    /// A clock that looks to +y.
    private static func clock(_ m: Model, _ p: V, _ r: Float, _ t: Int) {
        badge(m, p, r, t) {
            m.put(.zero, x: -90) { disc(m, V(0, 0, -0.01), r * 0.84, 0.02, snow, round: 0.008) }
            for k in 0..<12 { let a = Float(k) * .pi / 6, q = V(sin(a), 0, cos(a)) * r; m.rod(q * (k % 3 == 0 ? 0.58 : 0.66) + V(0, 0.012, 0), q * 0.73 + V(0, 0.012, 0), r * (k % 3 == 0 ? 0.045 : 0.025), nil, coal) }
            m.rod(V(0, 0.026, 0), V(-0.4 * r, 0.026, 0.25 * r), r * 0.06, r * 0.045, coal); m.rod(V(0, 0.03, 0), V(0.36 * r, 0.03, 0.54 * r), r * 0.05, r * 0.03, coal); m.ball(V(0, 0.03, 0), r * 0.08, t == 3 ? Kit.gold : red)
        }
    }
    private static func bench(_ m: Model, _ p: V, turn: Float, _ t: Int) {
        m.put(p, z: turn) { let k = t == 0 ? Kit.pale : plank(t); for y in [-0.04, 0.04] as [Float] { m.box(V(0, y, 0.14), V(0.22, 0.034, 0.016), k, r: 0.012) }; for z in [0.21, 0.28] as [Float] { m.box(V(0, -0.09, z), V(0.22, 0.014, 0.028), k, r: 0.012) }; for x in [-0.16, 0.16] as [Float] { m.box(V(x, 0, 0.07), V(0.02, 0.07, 0.07), t < 2 ? Kit.oak : Kit.iron, r: 0.01); m.rod(V(x, -0.085, 0.08), V(x, -0.1, 0.3), 0.016, nil, t < 2 ? Kit.oak : Kit.iron) } }
    }
    private static func suitcase(_ m: Model, _ p: V, turn: Float, _ s: Float, _ k: Mat) { m.put(p, z: turn, scale: s) { m.box(V(0, 0, 0.1), V(0.13, 0.05, 0.1), k, r: 0.025); for x in [-0.07, 0.07] as [Float] { m.box(V(x, 0, 0.1), V(0.014, 0.054, 0.104), Kit.pale, r: 0.008) }; m.put(V(0, 0, 0.2), x: 90) { m.ring(.zero, 0.035, 0.012, Kit.oak) } } }
    private static func flowers(_ m: Model, _ p: V, _ l: Float, _ t: Int) {
        m.box(p + V(0, 0, 0.055), V(l, 0.08, 0.055), t == 3 ? white : t == 2 ? cream : Kit.wood, r: 0.02)
        for i in 0..<Int(l / 0.035) { let x = -l + 0.05 + 0.07 * Float(i); if x > l - 0.03 { break }; m.ball(p + V(x, m.luck.any(-0.03, 0.03), 0.13), 0.05, Kit.tone(Kit.grass, m.luck.any(0.8, 1.1))); m.ball(p + V(x, m.luck.any(-0.02, 0.05), 0.185), 0.034, [red, sunny, snow][i % 3]) }
    }

    // MARK: The station

    private static func rails(_ m: Model, _ t: Int) {
        let bed = Mat(color: [rgb(0xB99A6C), rgb(0xA99C88), rgb(0x9A949A), rgb(0xC9C3B8)][t], stuff: .stone, shine: 0.05)
        m.box(V(2, 3.3, 0.06), V(1.84, 0.42, 0.045), bed, r: 0.035, rough: 0.012)
        for _ in 0..<90 { let s = m.luck.any(0.022, 0.045), y = m.luck.any(0, 1) < 0.5 ? m.luck.any(2.92, 3.0) : m.luck.any(3.6, 3.72); m.ball(V(m.luck.any(0.2, 3.8), y, 0.09), V(s, s * 0.9, s * 0.7), Kit.tone(bed, m.luck.any(0.75, 1.2))) }
        for i in 0..<17 { m.box(V(0.28 + Float(i) * 0.215, 3.3, 0.115), V(0.06, 0.37, 0.025), t == 3 ? Kit.tone(cream, m.luck.any(0.84, 0.94)) : Kit.tone(Kit.oak, m.luck.any(0.9, 1.25)), r: 0.014) }
        for s in sides { m.box(V(2, 3.3 + s * 0.265, 0.145), V(1.84, 0.02, 0.015), Kit.iron, r: 0.008); m.box(V(2, 3.3 + s * 0.265, 0.17), V(1.84, 0.03, 0.014), steel, r: 0.01) }
    }
    private static func platform(_ m: Model, _ t: Int) {
        if t == 0 {
            m.box(V(1.9, 2.5, 0.08), V(1.66, 0.3, 0.06), Kit.tone(Kit.oak, 0.7))
            for i in 0..<20 { m.box(V(0.325 + Float(i) * 0.166, 2.5, 0.16), V(0.077, 0.34, 0.025), Kit.tone(Kit.pale, m.luck.any(0.84, 1.1)), r: 0.014, rough: 0.003) }
        } else {
            masonry(m, V(2, 2.5, 0.03), 1.76, 0.33, 0.16, rows: 1, t == 1 ? Kit.stone : cream, wide: 0.3)
            m.put(V(0, 0, 0.11)) { floor(m, V(0.24, 2.17, 0), V(3.76, 2.83, 0), t, 0.3) }
            m.box(V(2, 2.76, 0.2), V(1.76, 0.035, 0.006), t == 1 ? cream : sunny, r: 0.005)
        }
    }
    /// Frame, buffers and wheels below an engine or a coach.
    private static func frame(_ m: Model, _ k: Mat, _ rim: Mat, _ axles: [(Float, Float)]) {
        m.box(V(0, 0, 0.185), V(0.42, 0.13, 0.03), coal, r: 0.015)
        for d in sides { m.box(V(d * 0.415, 0, 0.19), V(0.022, 0.205, 0.045), k, r: 0.014); m.rod(V(d * 0.42, 0, 0.165), V(d * 0.49, 0, 0.165), 0.018, nil, Kit.iron); for s in sides { m.rod(V(d * 0.43, s * 0.135, 0.19), V(d * 0.455, s * 0.135, 0.19), 0.022, nil, Kit.iron); m.ball(V(d * 0.456, s * 0.135, 0.19), V(0.014, 0.044, 0.044), rim) } }
        for (x, r) in axles { m.put(V(x, 0.185, r), x: -90) {
            m.lathe(.zero, [SIMD2(0, -0.02), SIMD2(r - 0.01, -0.02), SIMD2(r - 0.01, 0.01), SIMD2(0, 0.01)], coal, r: 0.01); m.ring(V(0, 0, 0.014), r - 0.018, 0.016, k)
            for q in 0..<6 { let a = Float(q) * .pi / 3; m.rod(V(0, 0, 0.016), V(cos(a) * (r - 0.02), sin(a) * (r - 0.02), 0.016), 0.012, nil, k) }
            m.ball(V(0, 0, 0.022), V(0.032, 0.032, 0.02), rim)
        } }
    }
    private static func puff(_ m: Model, _ p: V, _ s: Float) { let k = Mat(color: rgb(0xFFFDF6), stuff: .plain, shine: 0); m.melt(0.05) { m.ball(p, 0.075 * s, k); m.ball(p + V(-0.09, 0.01, 0.1) * s, 0.1 * s, k); m.ball(p + V(-0.21, -0.02, 0.19) * s, 0.125 * s, k); m.ball(p + V(-0.1, 0.03, 0.22) * s, 0.09 * s, k); m.ball(p + V(-0.34, 0, 0.24) * s, 0.085 * s, k) } }
    /// t 0: a little engine with an open cab; t 1: the big green one.
    private static func steamer(_ m: Model, _ t: Int) {
        let body = t == 0 ? gloss(0x2F6E9E) : green, rim = t == 0 ? Defences.brass : Kit.gold
        frame(m, red, rim, t == 0 ? [(-0.24, 0.125), (0.14, 0.125)] : [(-0.27, 0.135), (0.015, 0.135), (0.28, 0.095)])
        m.rod(V(-0.25, 0.222, 0.1), V(t == 0 ? 0.15 : 0.02, 0.222, 0.1), 0.018, nil, steel); m.box(V(0.13, 0.17, 0.262), V(0.27, 0.04, 0.014), rim, r: 0.01); m.rod(V(0.22, 0.19, 0.17), V(0.34, 0.19, 0.17), 0.038, nil, body)
        m.put(V(-0.15, 0, 0.395), y: 90) {
            m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.15, 0), SIMD2(0.15, 0.48), SIMD2(0, 0.48)], body, r: 0.012)
            for z in [0.08, 0.25, 0.42] as [Float] { m.ring(V(0, 0, z), 0.156, 0.014, rim) }
            m.lathe(V(0, 0, 0.47), [SIMD2(0, 0), SIMD2(0.145, 0), SIMD2(0.145, 0.06), SIMD2(0.1, 0.09), SIMD2(0, 0.1)], coal, r: 0.012); m.ring(V(0, 0, 0.55), 0.125, 0.016, rim)
        }
        light(m, V(0.425, 0, 0.41), 0.056); m.put(V(0.42, 0, 0.41), y: 90) { m.ring(.zero, 0.06, 0.016, rim) }
        m.lathe(V(0.25, 0, 0.52), [SIMD2(0, 0), SIMD2(0.055, 0), SIMD2(0.055, 0.1), SIMD2(0.105, 0.2), SIMD2(0.105, 0.23), SIMD2(0, 0.23)], coal, r: 0.012); m.ring(V(0.25, 0, 0.745), 0.098, 0.022, rim)
        m.ball(V(0.06, 0, 0.55), V(0.075, 0.075, 0.095), rim)
        puff(m, V(0.23, 0, 0.84), t == 0 ? 0.85 : 1.05)
        if t == 0 {
            m.box(V(-0.29, 0, 0.32), V(0.145, 0.2, 0.1), body, r: 0.025); for x in [-0.41, -0.17] as [Float] { for s in sides { m.rod(V(x, s * 0.17, 0.4), V(x, s * 0.17, 0.63), 0.018, nil, rim) } }
            m.box(V(-0.29, 0.2, 0.41), V(0.15, 0.015, 0.014), rim, r: 0.01)
        } else {
            m.box(V(-0.285, 0, 0.41), V(0.145, 0.205, 0.19), body, r: 0.025); m.box(V(-0.285, 0, 0.3), V(0.15, 0.21, 0.016), rim, r: 0.01)
            m.box(V(-0.285, 0.2, 0.47), V(0.085, 0.014, 0.075), rim, r: 0.012); m.box(V(-0.285, 0.208, 0.47), V(0.067, 0.014, 0.057), Kit.lamp, r: 0.012)
        }
        along(m, V(-0.285, 0, t == 0 ? 0.62 : 0.59), bow(0.235, 0.025, 0.09), 0.185, t == 0 ? red : snow, r: 0.018)
    }
    private static func coach(_ m: Model, _ low: Mat, _ high: Mat, _ rim: Mat, _ top: Mat) {
        frame(m, rim, rim, [(-0.25, 0.095), (0.25, 0.095)])
        m.box(V(0, 0, 0.31), V(0.42, 0.195, 0.1), low, r: 0.02); m.box(V(0, 0, 0.5), V(0.415, 0.19, 0.11), high, r: 0.02); m.box(V(0, 0, 0.405), V(0.425, 0.2, 0.013), rim, r: 0.01)
        for i in 0..<4 { let x = -0.3 + Float(i) * 0.2; m.box(V(x, 0.186, 0.5), V(0.072, 0.014, 0.078), rim, r: 0.012); m.box(V(x, 0.193, 0.5), V(0.056, 0.014, 0.062), Kit.lamp, r: 0.012) }
        m.box(V(0.414, 0, 0.5), V(0.012, 0.1, 0.07), Kit.lamp, r: 0.01)
        along(m, V(0, 0, 0.6), bow(0.225, 0.02, 0.085), 0.445, top, r: 0.018); for x in [-0.22, 0.22] as [Float] { m.ball(V(x, 0, 0.69), V(0.05, 0.05, 0.03), rim) }
    }
    private static func truckload(_ m: Model) {
        frame(m, red, Defences.brass, [(-0.23, 0.105), (0.23, 0.105)]); m.box(V(0, 0, 0.25), V(0.42, 0.19, 0.03), Kit.oak)
        for z in [0.3, 0.385] as [Float] { let k = Kit.tone(Kit.wood, m.luck.any(0.95, 1.15)); for s in sides { m.box(V(0, s * 0.195, z), V(0.42, 0.018, 0.036), k, r: 0.012); m.box(V(s * 0.41, 0, z), V(0.018, 0.2, 0.036), k, r: 0.012) } }
        for x in [-0.4, -0.13, 0.13, 0.4] as [Float] { m.box(V(x, 0.215, 0.34), V(0.022, 0.012, 0.09), Kit.iron, r: 0.01) }
        for (y, z) in [(0.1, 0.36), (-0.06, 0.36), (0.02, 0.48)] as [(Float, Float)] { m.rod(V(-0.36, y, z), V(-0.16, y, z), 0.075, nil, Defences.bark); m.ball(V(-0.085, y, z), V(0.012, 0.06, 0.06), Kit.pale) }; box(m, V(0, 0.04, 0.28), turn: 6, V(0.1, 0.1, 0.11), Kit.pale, Kit.wood); barrel(m, V(0.26, 0.05, 0.28), 0.1, 1); barrel(m, V(0.24, -0.1, 0.28), 0.09, 1)
    }
    private static func diesel(_ m: Model) {
        frame(m, coal, steel, [(-0.3, 0.09), (-0.12, 0.09), (0.12, 0.09), (0.3, 0.09)]); m.box(V(0, 0, 0.16), V(0.1, 0.17, 0.06), steel, r: 0.03)
        let side: [SIMD2<Float>] = [SIMD2(-0.44, 0.22), SIMD2(0.46, 0.22), SIMD2(0.47, 0.42), SIMD2(0.41, 0.47), SIMD2(0.34, 0.66), SIMD2(0.28, 0.69), SIMD2(-0.44, 0.69)]
        m.slab(.zero, side, 0.2, red, r: 0.035)
        m.slab(.zero, [SIMD2(-0.445, 0.34), SIMD2(0.477, 0.34), SIMD2(0.478, 0.41), SIMD2(-0.445, 0.41)], 0.207, snow, r: 0.012); m.slab(.zero, [SIMD2(-0.445, 0.21), SIMD2(0.472, 0.21), SIMD2(0.474, 0.25), SIMD2(-0.445, 0.25)], 0.206, sunny, r: 0.01)
        m.put(V(0.386, 0, 0.565), y: -20) { for s in sides { m.box(V(0, s * 0.088, 0), V(0.014, 0.076, 0.075), snow, r: 0.012); m.box(V(0.008, s * 0.088, 0), V(0.014, 0.062, 0.061), deep, r: 0.012) } }
        m.box(V(0.22, 0.196, 0.56), V(0.07, 0.014, 0.07), snow, r: 0.012); m.box(V(0.22, 0.203, 0.56), V(0.056, 0.014, 0.056), deep, r: 0.012)
        for i in 0..<3 { let x = -0.34 + Float(i) * 0.17; m.box(V(x, 0.198, 0.55), V(0.062, 0.012, 0.06), coal, r: 0.01); for z in [0.515, 0.55, 0.585] as [Float] { m.box(V(x, 0.208, z), V(0.055, 0.01, 0.008), steel, r: 0.005) } }
        along(m, V(-0.08, 0, 0.67), bow(0.19, 0.01, 0.065), 0.36, steel, r: 0.015); for x in [-0.3, -0.08] as [Float] { disc(m, V(x, 0, 0.72), 0.08, 0.025, coal); m.ring(V(x, 0, 0.745), 0.08, 0.014, snow) }
        for s in sides { light(m, V(0.472, s * 0.13, 0.3), 0.036) }; light(m, V(0.33, 0, 0.7), 0.03)
    }
    /// The fast train; its nose is at x = 1, its tail at x = -1.35.
    private static func fast(_ m: Model) {
        let c = V(0.38, 0, 0.37), h = V(0.66, 0.215, 0.245)
        m.box(V(-0.42, 0, 0.13), V(0.92, 0.16, 0.05), coal, r: 0.03); m.ball(V(0.5, 0, 0.14), V(0.42, 0.17, 0.07), coal)
        m.melt(0.01) { m.ball(c, h, snow); m.box(V(0.4, 0, 0), V(1, 0.5, 0.15), snow, cut: true) }
        for (a, b) in [(-1.35, -0.5), (-0.46, 0.42)] as [(Float, Float)] {
            let x = (a + b) / 2, l = (b - a) / 2
            m.box(V(x, 0, 0.38), V(l, 0.214, 0.235), snow, r: 0.1); m.box(V(x, 0, 0.265), V(l - 0.005, 0.219, 0.032), mint, r: 0.012); m.box(V(x, 0, 0.318), V(l - 0.005, 0.218, 0.01), Kit.gold, r: 0.006)
            m.box(V(x, 0.205, 0.46), V(l - 0.05, 0.014, 0.066), deep, r: 0.013)
            for i in 0..<4 { m.box(V(a + 2 * l * (Float(i) + 0.5) / 4, 0.212, 0.46), V(l / 4 - 0.035, 0.014, 0.048), Kit.lamp, r: 0.013) }
            m.box(V(x, 0, 0.61), V(l * 0.7, 0.08, 0.022), mint, r: 0.02)
        }
        m.box(V(-0.48, 0, 0.37), V(0.05, 0.18, 0.2), coal, r: 0.05)
        // The stripe goes round the nose
        func stripe(_ lo: Float, _ hi: Float, _ g: Float, _ k: Mat) { m.melt(0.002) { m.ball(c, h * g, k); m.box(V(0.4, 0, hi + 0.5), V(1, 0.5, 0.5), k, r: 0.001, cut: true); m.box(V(0.4, 0, lo - 0.5), V(1, 0.5, 0.5), k, r: 0.001, cut: true) } }
        stripe(0.233, 0.297, 1.02, mint); stripe(0.308, 0.328, 1.018, Kit.gold)
        m.ball(V(0.6, 0, 0.44), V(0.31, 0.175, 0.185), deep)
        for s in sides { light(m, V(0.9, s * 0.115, 0.38), 0.035) }
        for x in [-1.1, -0.74, -0.22, 0.2] as [Float] { m.put(V(x, 0.15, 0.075), x: -90) { disc(m, .zero, 0.07, 0.03, steel) } }; m.box(V(-0.46, 0, 0.165), V(0.87, 0.205, 0.045), snow, r: 0.03)
    }
    private static func signal(_ m: Model, _ p: V, _ t: Int) {
        m.rod(p, p + V(0, 0, 1.15), 0.03, 0.025, t < 2 ? Kit.pale : t == 2 ? snow : white); m.ball(p + V(0, 0, 1.18), 0.045, t == 3 ? Kit.gold : red)
        if t < 2 { m.put(p + V(0, 0.03, 1), y: 0) { m.put(.zero, y: -22) { m.box(V(-0.16, 0, 0), V(0.18, 0.016, 0.042), red, r: 0.01); m.box(V(-0.26, 0.004, 0), V(0.025, 0.017, 0.043), snow, r: 0.008) } }; m.ball(p + V(0.02, 0.06, 0.85), 0.035, Kit.lamp) } else { m.box(p + V(0, 0.02, 0.98), V(0.065, 0.05, 0.14), coal, r: 0.025); m.ball(p + V(0, 0.07, 1.04), 0.035, red); m.ball(p + V(0, 0.07, 0.92), 0.038, gloss(0x4BD07A)) }
    }

    static func station(_ t: Int) -> Model {
        let m = Model()
        m.luck = Luck(340 + t)
        Kit.yard(m, 4)
        if t > 0 { floor(m, V(0.22, 0.22, 0), V(3.78, 2.2, 0), t, 0.32) } else { path(m, V(1.9, 2, 0), 1.6, 0.4) }
        rails(m, t); platform(m, t)
        switch t {
        case 0:
            let p = V(1.5, 1.2, 0.03), hx: Float = 0.9, hy: Float = 0.55, high: Float = 0.92
            house(m, p, hx, hy, high, 0.58, 0, alongX: true, over: 0.2)
            onY(m, p + V(-0.1, hy, 0.08)) { door(m, .zero, 0.17, 0.58, 0) }
            onY(m, p + V(0.5, hy, 0.36)) { window(m, .zero, 0.14, 0.32, 0) }; onY(m, p + V(-0.6, hy, 0.36)) { window(m, .zero, 0.12, 0.3, 0) }; onX(m, p + V(hx, 0, 0.36)) { window(m, .zero, 0.15, 0.32, 0) }
            m.put(p + V(-0.1, 0.32, high)) { m.box(V(0, 0, 0.06), V(0.32, 0.38, 0.24), clay, r: 0.02); m.slab(V(0, 0, 0.28), [SIMD2(-0.32, 0), SIMD2(0.32, 0), SIMD2(0, 0.34)], 0.38, clay); gable(m, V(0, 0.02, 0.66), 0.5, 0.5, 0.42, 0); for s in sides { m.rod(V(s * 0.32, 0.38, -0.16), V(s * 0.32, 0.38, 0.3), 0.04, nil, Defences.bark) }; m.rod(V(-0.34, 0.38, -0.16), V(0.34, 0.38, -0.16), 0.04, nil, Defences.bark) }
            clock(m, p + V(-0.1, 0.75, high + 0.16), 0.27, 0)
            // Water for the engine
            m.put(V(3.1, 1.35, 0.03)) {
                for x in sides { for y in sides { m.rod(V(x * 0.3, y * 0.3, 0), V(x * 0.22, y * 0.22, 0.78), 0.05, 0.045, Defences.bark) } }
                m.rod(V(-0.28, 0.28, 0.15), V(0.24, 0.24, 0.66), 0.026, nil, Kit.wood); m.rod(V(0.28, 0.28, 0.15), V(0.24, -0.24, 0.66), 0.026, nil, Kit.wood); m.box(V(0, 0, 0.78), V(0.38, 0.38, 0.035), Kit.pale)
                for k in 0..<18 { let a = Float(k) * .pi / 9; m.put(V(cos(a) * 0.3, sin(a) * 0.3, 1.05), z: Float(k) * 20) { m.box(.zero, V(0.03, 0.054, 0.25), Kit.tone(Kit.wood, m.luck.any(0.85, 1.15)), r: 0.015) } }
                disc(m, V(0, 0, 0.8), 0.3, 0.47, waterTop); for z in [0.92, 1.18] as [Float] { m.ring(V(0, 0, z), 0.325, 0.02, Kit.iron) }
                m.rod(V(0, 0.3, 0.9), V(0, 0.72, 0.84), 0.045, nil, Kit.iron); m.rod(V(0, 0.72, 0.84), V(0, 0.74, 0.58), 0.04, 0.055, linen)
            }
            bench(m, V(0.75, 2.38, 0.18), turn: 0, 0); sack(m, V(2.35, 2.35, 0.18), turn: 20, 1.1); box(m, V(0.35, 1.7, 0.04), turn: 8, V(0.15, 0.13, 0.13), Kit.pale, Kit.wood); barrel(m, V(2.62, 0.5, 0.04), 0.14, 0)
            for i in 0..<5 { let y: Float = i < 3 ? 0.62 + Float(i) * 0.15 : 0.7 + Float(i - 3) * 0.15; m.rod(V(3.2, y, i < 3 ? 0.11 : 0.23), V(3.7, y, i < 3 ? 0.11 : 0.23), 0.072, nil, Kit.tone(Defences.bark, m.luck.any(0.9, 1.15))) }
            m.put(V(2.55, 3.3, 0.185), scale: 1.4) { steamer(m, 0) }; m.put(V(1.2, 3.3, 0.185), scale: 1.4) { truckload(m) }
            signal(m, V(3.72, 2.62, 0.03), 0)
        case 1:
            let p = V(1.75, 1.15, 0.05), hx: Float = 1.3, hy: Float = 0.58, high: Float = 1.08
            house(m, p, hx, hy, high, 0.56, 1, alongX: true)
            // The middle part stands forward and carries the clock
            house(m, p + V(0, 0.2, 0), 0.48, hy + 0.04, high + 0.22, 0.5, 1, alongX: false)
            clock(m, p + V(0, hy + 0.3, high + 0.24), 0.29, 1)
            onY(m, p + V(0, hy + 0.24, 0.08)) { door(m, .zero, 0.24, 0.72, 1, Mat(color: rgb(0x2F7F6A), stuff: .wood, shine: 0.2)) }
            for x in [-0.95, 0.95] as [Float] { onY(m, p + V(x, hy, 0.34)) { window(m, .zero, 0.17, 0.48, 1) }; flowers(m, p + V(x, hy + 0.16, 0.02), 0.24, 1) }
            onX(m, p + V(hx, 0, 0.36)) { for x in [-0.24, 0.24] as [Float] { window(m, V(x, 0, 0), 0.12, 0.42, 1) } }; onX(m, p + V(hx, 0, high + 0.08)) { window(m, .zero, 0.08, 0.18, 1) }
            masonry(m, p + V(0.95, -0.25, high + 0.2), 0.11, 0.11, 0.62, rows: 5, Defences.field, wide: 0.13); m.box(p + V(0.95, -0.25, high + 0.84), V(0.15, 0.15, 0.035), Kit.stone)
            cart(m, V(3.45, 1.5, 0.06), turn: 98, 1) { suitcase(m, V(-0.18, 0, 0), turn: 84, 0.95, red); suitcase(m, V(0.02, 0.03, 0), turn: 96, 1.05, blue); suitcase(m, V(0.2, 0, 0), turn: 88, 0.9, Kit.wood) }
            bench(m, V(0.62, 2.36, 0.2), turn: 0, 1); suitcase(m, V(1, 2.4, 0.2), turn: 12, 0.9, blue); lampPost(m, V(2.55, 2.1, 0.05), 1, 0.7); m.rod(p + V(0, 0.95, high + 0.78), p + V(0, 0.95, high + 1.08), 0.03, 0.014, Kit.gold); m.ball(p + V(0, 0.95, high + 0.88), 0.055, Kit.gold); lampPost(m, V(0.3, 2.3, 0.15), 1, 0.7)
            m.put(V(2.72, 3.3, 0.185), scale: 1.5) { steamer(m, 1) }; m.put(V(1.24, 3.3, 0.185), scale: 1.5) { coach(m, green, linen, Kit.gold, Kit.tone(tile, 0.9)) }
            signal(m, V(3.74, 2.62, 0.15), 1)
        case 2:
            let p = V(2.1, 1.1, 0.05), hx: Float = 1.45, hy: Float = 0.58, high: Float = 1.15
            house(m, p, hx, hy, high, 0.5, 2, alongX: true)
            m.box(p + V(0, hy + 0.01, high - 0.08), V(hx + 0.03, 0.05, 0.05), cream, r: 0.02)
            // Tall windows with round heads, and a glass roof over the doors
            for x in [-0.42, 0.14, 0.7, 1.16] as [Float] { onY(m, p + V(x, hy, x == 0.14 ? 0.1 : 0.3)) { let h: Float = x == 0.14 ? 0.84 : 0.64, w: Float = x == 1.16 ? 0.14 : 0.19; m.slab(V(0, 0, -0.04), arch(w + 0.055, h + 0.1), 0.055, cream); m.slab(.zero, arch(w, h), 0.066, pane); for a in [-w * 0.35, w * 0.35] { m.box(V(a, 0.06, h / 2), V(0.012, 0.014, h / 2 - 0.02), cream) }; m.box(V(0, 0.06, h - w), V(w, 0.014, 0.014), cream) } }
            onX(m, p + V(hx, 0, 0.34)) { for x in [-0.25, 0.25] as [Float] { m.slab(V(x, 0, -0.04), arch(0.2, 0.68), 0.055, cream); m.slab(V(x, 0, 0), arch(0.15, 0.59), 0.066, pane); m.box(V(x, 0.06, 0.28), V(0.012, 0.014, 0.28), cream) } }
            m.put(p + V(0.14, hy, 0.98)) { m.put(.zero, x: -14) { m.box(V(0, 0.24, 0), V(0.5, 0.25, 0.018), glass, r: 0.01); for i in 0...5 { m.rod(V(-0.5 + Float(i) * 0.2, 0, 0.01), V(-0.5 + Float(i) * 0.2, 0.49, 0.01), 0.02, nil, snow) }; m.rod(V(-0.52, 0.49, 0), V(0.52, 0.49, 0), 0.032, nil, blue) }; for x in [-0.46, 0.46] as [Float] { m.rod(V(x, 0.42, -0.94), V(x, 0.42, -0.12), 0.026, nil, blue) } }
            m.put(p + V(0.42, 0.34, high + 0.29), x: -40.8) { m.box(.zero, V(0.78, 0.2, 0.05), cream, r: 0.02); m.box(V(0, 0, 0.015), V(0.74, 0.16, 0.05), glass, r: 0.015); for i in 1..<6 { m.box(V(-0.74 + Float(i) * 0.247, 0, 0.065), V(0.016, 0.17, 0.012), snow, r: 0.008) } }
            // The clock tower
            m.put(p + V(-1.12, 0.18, 0)) {
                masonry(m, .zero, 0.38, 0.5, 0.14, rows: 1, cream); masonry(m, V(0, 0, 0.14), 0.34, 0.46, 1.36, rows: 13, brick, wide: 0.2, joint: Kit.tone(cream, 0.8))
                m.box(V(0, 0, 1.06), V(0.38, 0.5, 0.035), cream, r: 0.015); m.box(V(0, 0, 1.5), V(0.4, 0.52, 0.05), cream, r: 0.02)
                m.box(V(0, 0.06, 1.83), V(0.38, 0.38, 0.3), cream, r: 0.03); m.box(V(0, 0.06, 2.13), V(0.45, 0.45, 0.045), cream, r: 0.02)
                m.put(V(0, 0.06, 2.16)) { for i in 0..<5 { let w = 0.42 - Float(i) * 0.082; m.box(V(0, 0, 0.05 + Float(i) * 0.11), V(w, w, 0.06), Kit.tone(blue, i % 2 == 0 ? 1.05 : 0.95), r: 0.02, taper: -0.9) }; m.rod(V(0, 0, 0.5), V(0, 0, 0.78), 0.03, 0.012, Kit.gold); m.ball(V(0, 0, 0.6), 0.06, Kit.gold) }
                clock(m, V(0, 0.45, 1.82), 0.27, 2); onX(m, V(0.38, 0.06, 1.82)) { clock(m, V(0, 0.01, 0), 0.27, 2) }
                onY(m, V(0, 0.46, 0.42)) { m.slab(V(0, 0, -0.03), arch(0.13, 0.47), 0.05, cream); m.slab(.zero, arch(0.09, 0.4), 0.062, pane) }
            }
            flowers(m, V(3.35, 1.95, 0.06), 0.25, 2); bench(m, V(3.2, 2.36, 0.2), turn: 0, 2); suitcase(m, V(2.78, 2.34, 0.2), turn: 12, 1, sunny); lampPost(m, V(0.34, 2.35, 0.15), 2, 0.75); lampPost(m, V(2.45, 2.3, 0.15), 2, 0.75)
            m.put(V(2.78, 3.3, 0.185), scale: 1.55) { diesel(m) }; m.put(V(1.27, 3.3, 0.185), scale: 1.55) { coach(m, red, snow, sunny, steel) }
            signal(m, V(3.78, 2.72, 0.15), 2)
        default:
            let p = V(2, 1.15, 0.05), hx: Float = 1.68, hy: Float = 0.58, high: Float = 1.1
            m.box(p + V(0, 0, 0.05), V(hx + 0.06, hy + 0.1, 0.05), cream, r: 0.02)
            m.box(p + V(0, 0, high / 2), V(hx, hy, high / 2), white, r: 0.03); m.box(p + V(0, 0, high), V(hx + 0.07, hy + 0.07, 0.045), white, r: 0.025); m.box(p + V(0, 0, high - 0.06), V(hx + 0.04, hy + 0.04, 0.02), Kit.gold, r: 0.01)
            for x in [-1.42, -1.1, 1.1, 1.42] as [Float] { onY(m, p + V(x, hy, 0.14)) { m.slab(.zero, arch(0.13, 0.78), 0.05, Kit.gold); m.slab(V(0, 0, 0.03), arch(0.1, 0.72), 0.062, pane) } }
            onX(m, p + V(hx, 0, 0.14)) { for x in [-0.36, 0, 0.36] as [Float] { m.slab(V(x, 0, 0), arch(0.14, 0.8), 0.05, Kit.gold); m.slab(V(x, 0, 0.03), arch(0.105, 0.73), 0.062, pane) } }
            for s in sides { m.put(p + V(s * 1.36, 0, high + 0.04)) { m.box(V(0, 0, 0.08), V(0.33, 0.56, 0.1), mint, r: 0.03, taper: -1.2); m.box(V(0, 0, 0.19), V(0.25, 0.47, 0.02), Kit.gold, r: 0.015); for x in [-0.2, 0, 0.2] as [Float] { m.rod(V(x * 1.45, 0.58, 0), V(x * 1.15, 0.47, 0.18), 0.018, nil, Kit.gold) } } }
            // The great vault, its round glass front toward the train
            m.put(p + V(0, 0.1, high - 0.3), z: 90) { glassVault(m, .zero, 0.86, hy + 0.16, 1.5, 5, white); m.rod(V(-0.7, 0, 1.53), V(0.7, 0, 1.53), 0.06, nil, Kit.gold) }
            m.put(p + V(0, hy + 0.27, high - 0.3)) {
                let o = (0...16).map { let a = Float($0) * .pi / 16; return V(cos(a) * 0.9, 0, sin(a) * 1.54) }; m.melt(0.01) { for i in 0..<16 { m.rod(o[i], o[i + 1], 0.075, nil, white) } }; m.melt(0.005) { for i in 0..<16 { m.rod(o[i] * 0.93 + V(0, 0.05, 0), o[i + 1] * 0.93 + V(0, 0.05, 0), 0.028, nil, Kit.gold) } }
                m.box(V(0, -0.02, -0.02), V(0.9, 0.07, 0.06), white, r: 0.02)
                clock(m, V(0, 0.06, 0.8), 0.38, 3); m.rod(V(0, 0, 1.6), V(0, 0, 2.02), 0.035, 0.014, Kit.gold); m.ball(V(0, 0, 1.68), 0.09, Kit.gold)
                for k in 1..<6 { let a = Float(k) * .pi / 6; m.rod(V(cos(a) * 0.42, 0.03, 0.8 + sin(a) * 0.42), V(cos(a) * 0.86, 0.03, sin(a) * 1.46), 0.022, nil, white) }
            }
            m.box(p + V(0, hy + 0.1, 0.33), V(0.84, 0.13, 0.33), white, r: 0.02); for x in [-0.5, 0, 0.5] as [Float] { onY(m, p + V(x, hy + 0.23, 0.1)) { m.box(V(0, 0, 0.24), V(0.2, 0.04, 0.26), Kit.gold, r: 0.015); m.box(V(0, 0.012, 0.24), V(0.17, 0.045, 0.23), pane, r: 0.01); m.box(V(0, 0.055, 0.24), V(0.012, 0.012, 0.23), Kit.gold) } }
            for s in sides { m.put(p + V(s * 0.99, hy + 0.16, 0)) { m.box(V(0, 0, 0.72), V(0.13, 0.14, 0.72), white, r: 0.03); m.box(V(0, 0.13, 0.8), V(0.05, 0.02, 0.42), mint, r: 0.015); m.box(V(0, 0, 1.44), V(0.17, 0.18, 0.045), Kit.gold, r: 0.02); m.ball(V(0, 0, 1.6), 0.13, mint); m.ring(V(0, 0, 1.5), 0.1, 0.025, Kit.gold); m.rod(V(0, 0, 1.7), V(0, 0, 1.86), 0.022, 0.01, Kit.gold) } }
            flowers(m, V(0.62, 2, 0.06), 0.3, 3); flowers(m, V(3.38, 2, 0.06), 0.3, 3); lampPost(m, V(0.34, 2.38, 0.15), 3, 0.75); lampPost(m, V(3.66, 2.38, 0.15), 3, 0.75)
            m.put(V(2.18, 3.3, 0.16), scale: 1.5) { fast(m) }
            signal(m, V(3.8, 2.7, 0.15), 3)
        }
        return m
    }

    // MARK: The airfield

    private static func propeller(_ m: Model, _ p: V, _ r: Float, _ n: Int, _ blade: Mat, _ hub: Mat) {
        m.put(p, y: 90) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(r * 0.22, 0), SIMD2(r * 0.16, r * 0.25), SIMD2(0, r * 0.42)], hub, r: 0.01); for k in 0..<n { m.put(V(0, 0, r * 0.1), z: Float(k) * 360 / Float(n) + 35) { m.put(V(r * 0.55, 0, 0), x: 20) { m.box(.zero, V(r * 0.46, r * 0.13, 0.012), blade, r: 0.011) }; m.put(V(r * 0.93, 0, 0), x: 20) { m.box(.zero, V(r * 0.1, r * 0.135, 0.014), sunny, r: 0.011) } } } }
    }
    /// A white picture of a plane for the signs; it flies up and to the right.
    private static func planeSign(_ m: Model, _ p: V, _ r: Float, _ t: Int) {
        badge(m, p, r, t) { m.put(.zero, y: -38) { m.melt(0.01) { m.rod(V(-r * 0.55, 0, 0), V(r * 0.6, 0, 0), r * 0.1, r * 0.11, snow); for s in sides { m.rod(V(r * 0.14, 0, 0), V(-r * 0.24, 0, s * r * 0.62), r * 0.13, r * 0.06, snow); m.rod(V(-r * 0.48, 0, 0), V(-r * 0.66, 0, s * r * 0.26), r * 0.08, r * 0.045, snow) } } } }
    }
    private static func windsock(_ m: Model, _ p: V, _ t: Int) {
        m.rod(p, p + V(0, 0, 1.25), 0.032, 0.024, t == 0 ? Kit.pale : white); m.ball(p + V(0, 0, 1.28), 0.045, t == 3 ? Kit.gold : red); m.ball(p + V(0, 0, 0.02), V(0.1, 0.1, 0.05), stone(t))
        m.put(p + V(0.03, 0, 1.13), y: 102) { for i in 0..<5 { let a = 0.125 - Float(i) * 0.014; m.lathe(V(0, 0, Float(i) * 0.115), [SIMD2(0, 0), SIMD2(a, 0), SIMD2(a - 0.014, 0.117), SIMD2(0, 0.117)], i % 2 == 0 ? Mat(color: rgb(0xF2652B), stuff: .cloth) : linen, r: 0.006) }; m.ring(.zero, 0.125, 0.014, steel) }
    }
    private static func legs(_ m: Model, _ x: Float, _ y: Float, _ z: Float, _ r: Float, nose: Float?) {
        for s in sides { m.rod(V(x, s * y * 0.5, 0), V(x, s * y, z + r), 0.026, nil, steel); tyre(m, V(x, s * y, z + r), r, snow) }
        if let n = nose { m.rod(V(n, 0, 0), V(n, 0, z + r * 0.8), 0.024, nil, steel); tyre(m, V(n, 0, z + r * 0.8), r * 0.8, snow) }
    }
    private static func biplane(_ m: Model) {
        m.melt(0.05) { m.ball(V(0.3, 0, 0), V(0.38, 0.17, 0.18), mint); m.rod(V(0.25, 0, 0), V(-0.8, 0, 0.09), 0.165, 0.05, mint) }
        m.put(V(0.56, 0, 0), y: 90) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.165, 0), SIMD2(0.15, 0.1), SIMD2(0, 0.11)], sunny, r: 0.02); for k in 0..<7 { let a = Float(k) * 0.9; m.ball(V(cos(a) * 0.1, sin(a) * 0.1, 0.105), 0.026, Kit.iron) } }
        propeller(m, V(0.68, 0, 0), 0.34, 2, Kit.wood, Kit.gold)
        for (z, l) in [(-0.1, 0.78), (0.42, 0.92)] as [(Float, Float)] {
            m.box(V(0.27, 0, z), V(0.19, l, 0.028), linen, r: 0.027); for i in 0...10 { m.box(V(0.27, -l * 0.94 + l * 0.188 * Float(i), z + 0.004), V(0.188, 0.011, 0.03), Kit.tone(linen, 0.84), r: 0.01) }
            for s in sides { m.box(V(0.27, s * (l - 0.09), z + 0.002), V(0.193, 0.1, 0.031), red, r: 0.029) }
        }
        for s in sides {
            for x in [0.15, 0.39] as [Float] { m.rod(V(x, s * 0.66, -0.09), V(x, s * 0.7, 0.41), 0.02, nil, Kit.wood); m.rod(V(x, s * 0.1, 0.12), V(x, s * 0.17, 0.41), 0.02, nil, Kit.wood) }
            m.rod(V(0.27, s * 0.17, 0.4), V(0.27, s * 0.66, -0.08), 0.008, nil, Kit.iron); m.rod(V(0.27, s * 0.12, -0.08), V(0.27, s * 0.68, 0.4), 0.008, nil, Kit.iron)
        }
        flat(m, 0.1, [SIMD2(-0.62, -0.3), SIMD2(-0.62, 0.3), SIMD2(-0.72, 0.36), SIMD2(-0.86, 0.34), SIMD2(-0.86, -0.34), SIMD2(-0.72, -0.36)], 0.02, linen); m.slab(.zero, [SIMD2(-0.6, 0.1), SIMD2(-0.88, 0.08), SIMD2(-0.94, 0.32), SIMD2(-0.84, 0.4), SIMD2(-0.72, 0.34)], 0.024, red, r: 0.02)
        // The pilot
        m.put(V(-0.1, 0, 0.13)) { m.ring(V(0, 0, 0.02), 0.105, 0.03, Kit.oak); m.ball(V(0, 0, 0.13), 0.095, Mat(color: rgb(0xF0B98C), stuff: .skin)); m.ball(V(-0.018, 0, 0.155), V(0.1, 0.103, 0.09), Kit.wood); for s in sides { m.ball(V(0.082, s * 0.04, 0.14), 0.033, deep) }; m.ring(V(0, 0, 0.045), 0.06, 0.03, red); m.rod(V(-0.05, 0.03, 0.05), V(-0.3, 0.06, 0.13), 0.03, 0.045, red) }
        legs(m, 0.32, 0.24, -0.38, 0.115, nose: nil); m.rod(V(-0.78, 0, 0.05), V(-0.84, 0, -0.1), 0.02, nil, Kit.wood)
    }
    private static func flyer(_ m: Model) {
        m.melt(0.05) { m.ball(V(0.25, 0, 0), V(0.45, 0.185, 0.185), snow); m.rod(V(0.2, 0, 0), V(-0.82, 0, 0.09), 0.18, 0.055, snow) }
        m.melt(0.003) { m.ball(V(0.25, 0, -0.01), V(0.455, 0.19, 0.19), red); m.box(V(0, 0, 0.54), V(1, 0.5, 0.5), red, r: 0.001, cut: true); m.box(V(0, 0, -0.56), V(1, 0.5, 0.5), red, r: 0.001, cut: true) }
        for s in sides { m.put(V(0.2, s * 0.1, -0.1), x: s * 5) { m.box(V(0, s * 0.42, 0), V(0.19, 0.46, 0.03), mint, r: 0.029); m.box(V(0, s * 0.66, 0.002), V(0.193, 0.055, 0.032), snow, r: 0.02); m.ball(V(0, s * 0.87, 0), V(0.185, 0.06, 0.035), mint) }; for x in [-0.14, -0.3] as [Float] { m.ball(V(x, s * (0.13 + x * 0.06), 0.07), V(0.045, 0.03, 0.045), deep) } }
        flat(m, 0.1, [SIMD2(-0.66, -0.3), SIMD2(-0.6, 0), SIMD2(-0.66, 0.3), SIMD2(-0.76, 0.35), SIMD2(-0.85, 0.3), SIMD2(-0.85, -0.3), SIMD2(-0.76, -0.35)], 0.022, mint); m.slab(.zero, [SIMD2(-0.55, 0.1), SIMD2(-0.84, 0.08), SIMD2(-0.93, 0.42), SIMD2(-0.8, 0.44)], 0.026, mint, r: 0.02); m.slab(.zero, [SIMD2(-0.72, 0.26), SIMD2(-0.885, 0.25), SIMD2(-0.9, 0.32), SIMD2(-0.75, 0.33)], 0.032, sunny, r: 0.008)
        m.ball(V(0.14, 0, 0.15), V(0.22, 0.14, 0.13), deep); for x in [0.08, 0.22] as [Float] { m.put(V(x, 0, 0.15), y: 90) { m.ring(.zero, 0.13, 0.015, snow) } }
        m.put(V(0.6, 0, 0), y: 90) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.14, 0), SIMD2(0.12, 0.08), SIMD2(0, 0.09)], sunny, r: 0.015) }; propeller(m, V(0.69, 0, 0), 0.32, 3, coal, red)
        legs(m, 0.24, 0.27, -0.36, 0.11, nose: nil); m.rod(V(-0.78, 0, 0.05), V(-0.83, 0, -0.1), 0.02, nil, steel)
    }
    /// A body along x from tail to nose, with windows and a stripe.
    private static func hull(_ m: Model, _ r: Float, _ front: Float, _ back: Float, _ n: Int, _ line: Mat) {
        m.melt(0.04) { m.rod(V(front, 0, 0), V(back, 0, 0), r, nil, snow); m.ball(V(front + 0.02, 0, -0.015), V(r * 1.9, r, r * 0.97), snow); m.rod(V(back, 0, 0), V(back - 0.55, 0, r * 0.55), r, r * 0.3, snow) }
        for s in sides { m.box(V((front + back) / 2, s * (r - 0.006), -0.035), V((front - back) / 2 + 0.05, 0.014, 0.022), line, r: 0.01); for i in 0..<n { m.ball(V(mix(back - 0.05, front - 0.08, (Float(i) + 0.5) / Float(n)), s * r * 0.965, 0.045), V(0.03, 0.018, 0.036), deep) } }
        m.ball(V(front + r * 0.9, 0, r * 0.4), V(r * 0.72, r * 0.68, r * 0.5), deep)
    }
    private static func twin(_ m: Model) {
        hull(m, 0.19, 0.5, -0.42, 6, mint)
        for s in sides { m.put(V(0.1, s * 0.12, -0.06), x: s * 4) {
            flat(m, 0, [SIMD2(0.2, 0), SIMD2(0.12, s * 0.8), SIMD2(0.04, s * 0.88), SIMD2(-0.12, s * 0.85), SIMD2(-0.2, 0)], 0.028, snow, r: 0.027); flat(m, 0.002, [SIMD2(0.145, s * 0.64), SIMD2(0.11, s * 0.82), SIMD2(0.04, s * 0.89), SIMD2(-0.125, s * 0.86), SIMD2(-0.16, s * 0.64)], 0.031, mint, r: 0.027)
            m.ball(V(0.1, s * 0.33, 0.01), V(0.3, 0.095, 0.095), mint); m.put(V(0.31, s * 0.33, 0.01), y: 90) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.09, 0), SIMD2(0.075, 0.07), SIMD2(0, 0.08)], sunny, r: 0.012) }; propeller(m, V(0.385, s * 0.33, 0.01), 0.25, 3, coal, red)
        } }
        flat(m, 0.12, [SIMD2(-0.72, -0.34), SIMD2(-0.66, 0), SIMD2(-0.72, 0.34), SIMD2(-0.92, 0.36), SIMD2(-0.94, -0.36)], 0.022, snow); m.slab(.zero, [SIMD2(-0.58, 0.12), SIMD2(-0.92, 0.1), SIMD2(-1.02, 0.52), SIMD2(-0.87, 0.54)], 0.028, mint, r: 0.022); m.slab(.zero, [SIMD2(-0.78, 0.33), SIMD2(-0.965, 0.32), SIMD2(-0.985, 0.4), SIMD2(-0.82, 0.41)], 0.034, sunny, r: 0.008)
        legs(m, 0.05, 0.42, -0.36, 0.1, nose: 0.55)
    }
    private static func jet(_ m: Model) {
        hull(m, 0.2, 0.66, -0.5, 9, Kit.gold)
        for s in sides {
            m.put(V(0.05, s * 0.12, -0.08), x: s * 5) {
                flat(m, 0, [SIMD2(0.3, 0), SIMD2(-0.24, s * 0.82), SIMD2(-0.3, s * 0.88), SIMD2(-0.44, s * 0.88), SIMD2(-0.3, s * 0.32), SIMD2(-0.3, 0)], 0.026, snow, r: 0.025); flat(m, 0.002, [SIMD2(-0.14, s * 0.68), SIMD2(-0.24, s * 0.83), SIMD2(-0.3, s * 0.89), SIMD2(-0.44, s * 0.89), SIMD2(-0.395, s * 0.68)], 0.029, mint, r: 0.025)
                m.slab(V(0, s * 0.89, 0), [SIMD2(-0.3, 0), SIMD2(-0.45, 0), SIMD2(-0.5, 0.17), SIMD2(-0.42, 0.17)], 0.018, mint, r: 0.014)
                // The engine hangs before the wing
                m.put(V(0.04, s * 0.38, -0.085), y: 90) { m.lathe(.zero, [SIMD2(0, -0.12), SIMD2(0.07, -0.12), SIMD2(0.105, 0.05), SIMD2(0.105, 0.2), SIMD2(0, 0.2)], mint, r: 0.015); m.ring(V(0, 0, 0.2), 0.09, 0.022, Kit.gold); disc(m, V(0, 0, 0.18), 0.078, 0.03, coal); m.ball(V(0, 0, 0.21), 0.028, snow) }
            }
            for (x, y) in [(0.84, 0.1)] as [(Float, Float)] { light(m, V(x + 0.09, s * y, -0.08), 0.026, reach: 0.5) }
        }
        flat(m, 0.13, [SIMD2(-0.74, 0), SIMD2(-0.94, -0.4), SIMD2(-1.06, -0.4), SIMD2(-0.98, 0), SIMD2(-1.06, 0.4), SIMD2(-0.94, 0.4)], 0.022, snow)
        m.slab(.zero, [SIMD2(-0.55, 0.15), SIMD2(-0.98, 0.13), SIMD2(-1.16, 0.64), SIMD2(-1.0, 0.66)], 0.03, mint, r: 0.024); m.put(V(-0.93, 0, 0.42), x: -90) { disc(m, V(0, 0, -0.04), 0.075, 0.08, Kit.gold, round: 0.01) }
        legs(m, -0.12, 0.2, -0.38, 0.095, nose: 0.62)
    }

    /// Grass, gravel or tar with its marks.
    private static func runway(_ m: Model, _ t: Int) {
        let y: Float = 3.18, w: Float = 0.56
        if t == 0 {
            m.box(V(2, 2.95, 0.045), V(1.84, 0.84, 0.045), Kit.tone(lawn, 0.9), r: 0.04, rough: 0.01)
            for i in 0..<11 { m.box(V(0.335 + Float(i) * 0.333, y, 0.085), V(0.165, w, 0.018), Kit.tone(lawn, i % 2 == 0 ? 1.22 : 0.88), r: 0.012, rough: 0.006) }
            for i in 0..<9 { for e in [-1, 1] as [Float] { m.ball(V(0.3 + Float(i) * 0.425, y + e * (w + 0.06), 0.1), V(0.065, 0.055, 0.05), snow, rough: 0.008) } }
            return
        }
        let k = t == 1 ? Mat(color: rgb(0xC9B48E), stuff: .earth, shine: 0) : t == 2 ? tar : Kit.tone(tar, 0.88)
        m.box(V(2, y, 0.065), V(1.84, w + 0.05, 0.045), t == 1 ? Kit.tone(Kit.stone, 0.85) : t == 2 ? cream : white, r: 0.02); m.box(V(2, y, 0.085), V(1.82, w, 0.035), k, r: 0.015, rough: t == 1 ? 0.01 : 0)
        if t == 1 { for _ in 0..<130 { let s = m.luck.any(0.012, 0.03); m.ball(V(m.luck.any(0.22, 3.78), m.luck.any(y - w, y + w), 0.12), V(s, s, s * 0.6), Kit.tone(Kit.stone, m.luck.any(0.8, 1.2))) } }
        for i in 0..<6 { m.box(V(0.95 + Float(i) * 0.43, y, 0.122), V(0.13, 0.035, 0.006), snow, r: 0.005) }
        for e in [0.36, 3.64] as [Float] { for i in 0..<6 { m.box(V(e, y - 0.42 + Float(i) * 0.168, 0.122), V(0.13, 0.045, 0.006), snow, r: 0.005) } }
        for i in 0..<8 { let p = V(0.3 + Float(i) * 0.486, y + w + 0.03, 0.11); if t == 1 { m.ball(p, V(0.065, 0.05, 0.05), snow, rough: 0.008) } else { m.rod(p, p + V(0, 0, 0.05), 0.022, nil, steel); m.ball(p + V(0, 0, 0.07), 0.036, Kit.lamp) } }
    }
    /// The glass room on top of a tower.
    private static func cab(_ m: Model, _ p: V, _ r: Float, _ t: Int) {
        let rim = t == 3 ? Kit.gold : cream, o = r * 1.25, h: Float = 0.42
        disc(m, p - V(0, 0, 0.06), r * 1.22, 0.07, t == 3 ? white : cream); m.ring(p, r * 1.22, 0.03, rim)
        m.lathe(p, [SIMD2(0, 0), SIMD2(r, 0), SIMD2(o, h), SIMD2(0, h)], t == 3 ? glass : Kit.tone(glass, 0.95)); m.lathe(p + V(0, 0, 0.01), [SIMD2(0, 0), SIMD2(r + 0.006, 0), SIMD2(r + 0.03, 0.1), SIMD2(0, 0.1)], t == 3 ? mint : blue, r: 0.01)
        for k in 0..<12 { let a = Float(k) * .pi / 6; m.rod(p + V(cos(a) * r, sin(a) * r, 0), p + V(cos(a) * o, sin(a) * o, h), 0.018, nil, snow) }
        disc(m, p + V(0, 0, h), o + 0.09, 0.08, t == 3 ? white : blue, round: 0.03); m.ring(p + V(0, 0, h + 0.02), o + 0.08, 0.025, rim)
        m.lathe(p + V(0, 0, h + 0.07), [SIMD2(0, 0), SIMD2(o * 0.7, 0), SIMD2(o * 0.45, 0.09), SIMD2(0, 0.12)], t == 3 ? mint : Kit.tone(blue, 1.1))
        m.lamps.append(Lamp(at: m.place(p + V(0.2, 0.75, 0.2)), color: V(1.8, 1.3, 0.7), reach: 0.8))
        let q = p + V(0, 0, h + 0.17); m.rod(q, q + V(0, 0, 0.42), 0.022, 0.012, snow); m.ball(q + V(0, 0, 0.44), 0.04, red)
        m.put(q + V(-0.14, 0.14, 0), z: 25) { m.rod(V(0, 0, -0.05), V(0, 0, 0.1), 0.018, nil, steel); m.box(V(0, 0, 0.14), V(0.17, 0.025, 0.045), rim, r: 0.02) }
    }
    private static func tower(_ m: Model, _ p: V, _ t: Int) { m.put(p) {
        switch t {
        case 0:
            for x in sides { for y in sides { m.rod(V(x * 0.42, y * 0.42, 0), V(x * 0.3, y * 0.3, 1.2), 0.055, 0.05, Defences.bark) } }
            for s in sides { m.rod(V(s * 0.4, 0.4, 0.15), V(-s * 0.33, 0.33, 0.95), 0.028, nil, Kit.wood); m.rod(V(0.4, s * 0.4, 0.15), V(0.33, -s * 0.33, 0.95), 0.028, nil, Kit.wood) }
            m.box(V(0, 0, 1.2), V(0.46, 0.46, 0.04), Kit.oak); for i in 0..<7 { m.box(V(-0.42 + Float(i) * 0.14, 0, 1.24), V(0.065, 0.47, 0.02), Kit.tone(Kit.pale, m.luck.any(0.88, 1.1)), r: 0.012) }
            m.box(V(0, 0, 1.42), V(0.31, 0.31, 0.16), Kit.wood); for i in 0..<5 { let a = -0.25 + Float(i) * 0.125; m.box(V(a, 0.31, 1.42), V(0.057, 0.02, 0.17), Kit.tone(mint, m.luck.any(0.85, 1.05)), r: 0.012); m.box(V(0.31, a, 1.42), V(0.02, 0.057, 0.17), Kit.tone(mint, m.luck.any(0.85, 1.05)), r: 0.012) }
            m.box(V(0, 0, 1.72), V(0.25, 0.25, 0.15), pane, r: 0.02); for (x, y) in [(1, 1), (-1, 1), (1, -1)] as [(Float, Float)] { m.rod(V(x * 0.3, y * 0.3, 1.25), V(x * 0.3, y * 0.3, 1.95), 0.035, nil, Kit.oak) }
            for e in [1.59, 1.88] as [Float] { m.box(V(0, 0.3, e), V(0.33, 0.035, 0.025), Kit.pale, r: 0.012); m.box(V(0.3, 0, e), V(0.035, 0.33, 0.025), Kit.pale, r: 0.012) }
            m.put(V(0, 0, 1.92), z: 90) { m.slab(.zero, [SIMD2(-0.3, 0), SIMD2(0.3, 0), SIMD2(0, 0.28)], 0.3, clay); gable(m, V(0, 0, 0.32), 0.46, 0.4, 0.44, 0) }
            for s in sides { m.rod(V(-0.05 + s * 0.1, 0.78, 0), V(-0.05 + s * 0.1, 0.48, 1.32), 0.025, nil, Kit.pale) }; for i in 1..<8 { let f = Float(i) / 8; m.rod(V(-0.16, 0.78 - 0.3 * f, 1.32 * f), V(0.06, 0.78 - 0.3 * f, 1.32 * f), 0.018, nil, Kit.pale) }
        case 1:
            masonry(m, .zero, 0.46, 0.46, 0.12, rows: 1, Kit.stone); masonry(m, V(0, 0, 0.12), 0.38, 0.38, 1.2, rows: 8, Defences.field, wide: 0.26)
            onY(m, V(0, 0.38, 0.1)) { door(m, .zero, 0.15, 0.48, 1, Kit.tone(mint, 0.9)) }; onX(m, V(0.38, 0, 0.62)) { window(m, .zero, 0.08, 0.26, 1) }; onY(m, V(0, 0.38, 0.84)) { window(m, .zero, 0.08, 0.24, 1) }
            m.box(V(0, 0, 1.34), V(0.54, 0.54, 0.045), Kit.pale, r: 0.015); for x in [-0.44, -0.15, 0.15, 0.44] as [Float] { m.rod(V(x, 0.36, 1.12), V(x, 0.5, 1.31), 0.032, nil, Kit.oak); m.rod(V(0.36, x, 1.12), V(0.5, x, 1.31), 0.032, nil, Kit.oak) }
            m.box(V(0, 0, 1.66), V(0.36, 0.36, 0.28), pane, r: 0.02); m.box(V(0, 0, 1.45), V(0.39, 0.39, 0.09), Kit.tone(mint, 0.9), r: 0.015)
            for a in [-0.38, -0.13, 0.13, 0.38] as [Float] { m.box(V(a, 0.38, 1.66), V(0.026, 0.026, 0.29), Kit.pale, r: 0.012); m.box(V(0.38, a, 1.66), V(0.026, 0.026, 0.29), Kit.pale, r: 0.012) }
            m.box(V(0, 0, 1.94), V(0.42, 0.42, 0.03), Kit.oak); Kit.spire(m, V(0, 0, 1.96), 0.6, 0.55, rows: 5, tile)
        case 2:
            masonry(m, .zero, 0.44, 0.44, 0.14, rows: 1, cream); masonry(m, V(0, 0, 0.14), 0.36, 0.36, 1.46, rows: 14, brick, wide: 0.2, joint: Kit.tone(cream, 0.8))
            for (x, y) in [(1, 1), (-1, 1), (1, -1)] as [(Float, Float)] { m.box(V(x * 0.36, y * 0.36, 0.85), V(0.055, 0.055, 0.74), cream, r: 0.02) }; m.box(V(0, 0, 1.6), V(0.44, 0.44, 0.045), cream, r: 0.02)
            onY(m, V(0, 0.36, 0.12)) { door(m, .zero, 0.15, 0.46, 2) }; for z in [0.74, 1.14] as [Float] { onX(m, V(0.36, 0, z - 0.2)) { window(m, .zero, 0.09, 0.26, 2) }; onY(m, V(0, 0.36, z)) { window(m, .zero, 0.09, 0.26, 2) } }
            cab(m, V(0, 0, 1.72), 0.42, 2)
        default:
            disc(m, .zero, 0.5, 0.12, cream); m.ring(V(0, 0, 0.12), 0.46, 0.03, Kit.gold)
            m.lathe(V(0, 0, 0.1), [SIMD2(0, 0), SIMD2(0.36, 0), SIMD2(0.27, 0.35), SIMD2(0.235, 0.9), SIMD2(0.25, 1.5), SIMD2(0.42, 1.86), SIMD2(0, 1.86)], white, r: 0.03)
            for z in [0.5, 1.5] as [Float] { m.ring(V(0, 0, z), z < 1 ? 0.27 : 0.25, 0.026, Kit.gold) }; for k in 0..<5 { let a = Float(k) * 0.5 - 0.22; m.rod(V(cos(a) * 0.245, sin(a) * 0.245, 0.62), V(cos(a) * 0.24, sin(a) * 0.24, 1.38), 0.022, nil, mint) }
            onY(m, V(0, 0.28, 0.12)) { door(m, .zero, 0.13, 0.42, 3) }
            cab(m, V(0, 0, 2.02), 0.44, 3)
        }
    } }
    /// The nose of a second plane looks out of the hangar.
    private static func nose(_ m: Model, _ p: V, _ k: Mat) { m.put(p, z: 90) { m.ball(V(-0.1, 0, 0), V(0.3, 0.17, 0.17), k); m.put(V(0.1, 0, 0), y: 90) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.14, 0), SIMD2(0.12, 0.08), SIMD2(0, 0.09)], coal, r: 0.015); m.ring(V(0, 0, 0.02), 0.14, 0.02, snow) }; propeller(m, V(0.19, 0, 0), 0.27, 3, Kit.pale, red) } }
    private static func hangar(_ m: Model, _ p: V, _ t: Int) { m.put(p) {
        let hx: Float = [0.86, 0.95, 1, 1][t], hy: Float = [0.66, 0.7, 0.72, 0.7][t], high: Float = [0.84, 0.95, 0.9, 1][t], w: Float = 0.52
        if t < 2 {
            house(m, .zero, hx, hy, high, 0.6, t, alongX: false, over: 0.16, t == 0 ? Kit.tone(Kit.wood, 1.05) : nil)
            m.slab(V(0, hy, 0.02), [SIMD2(-w - 0.06, 0), SIMD2(w + 0.06, 0), SIMD2(w + 0.06, 0.82), SIMD2(-w - 0.06, 0.82)], 0.07, Kit.pale); m.box(V(0, hy + 0.02, 0.41), V(w, 0.07, 0.37), dusk)
            for s in sides { m.put(V(s * (w + 0.04), hy + 0.1, 0.04), z: s * 62) { let n = 3; for i in 0..<n { m.box(V(s * (0.07 + Float(i) * 0.14), 0, 0.37), V(0.066, 0.022, 0.37), Kit.tone(t == 0 ? Kit.pale : Kit.tone(mint, 0.9), m.luck.any(0.88, 1.08)), r: 0.012) }; for z in [0.1, 0.64] as [Float] { m.box(V(s * 0.21, 0.028, z), V(0.2, 0.012, 0.035), t == 0 ? Kit.wood : linen, r: 0.01) } } }
            nose(m, V(0, hy + 0.02, 0.36), t == 0 ? sunny : red); planeSign(m, V(0, hy + 0.2, high + 0.17), 0.24, t)
            onX(m, V(hx, 0, 0.36)) { for x in [-0.3, 0.3] as [Float] { window(m, V(x, 0, 0), 0.13, 0.32, t) } }
        } else {
            masonry(m, .zero, hx + 0.04, hy + 0.04, 0.1, rows: 1, cream); masonry(m, V(0, 0, 0.1), hx, hy, high - 0.1, rows: 8, brick, wide: 0.2, joint: Kit.tone(cream, 0.8))
            m.put(V(0, 0, high), z: 90) { glassVault(m, .zero, hx + 0.06, hy + 0.08, 0.62, 6, cream, Kit.tone(blue, 1.05)) }
            let o = (0...12).map { let a = Float($0) * .pi / 12; return SIMD2(cos(a) * hx, sin(a) * 0.56) }; m.slab(V(0, hy + 0.06, high), o, 0.06, brick); m.box(V(0, hy + 0.04, high), V(hx + 0.05, 0.07, 0.04), cream, r: 0.015)
            m.box(V(0, hy, 0.42), V(w + 0.07, 0.07, 0.42), cream, r: 0.02); m.box(V(0, hy + 0.015, 0.4), V(w, 0.07, 0.38), dusk)
            for s in sides { for i in 0..<2 { m.box(V(s * (w + 0.1 + Float(i) * 0.17), hy + 0.1, 0.41), V(0.082, 0.025, 0.38), Kit.tone(mint, 0.95 + Float(i) * 0.06), r: 0.015); m.box(V(s * (w + 0.1 + Float(i) * 0.17), hy + 0.125, 0.56), V(0.05, 0.012, 0.09), pane, r: 0.01) } }
            nose(m, V(0, hy + 0.04, 0.38), sunny); planeSign(m, V(0, hy + 0.14, high + 0.27), 0.24, 2)
            onX(m, V(hx, 0, 0.36)) { for x in [-0.42, 0, 0.42] as [Float] { window(m, V(x, 0, 0), 0.13, 0.32, 2) } }
        }
    } }
    /// The glass hall of the last tier under a roof like a wing.
    private static func terminal(_ m: Model, _ p: V) { m.put(p) {
        let hx: Float = 1.12, hy: Float = 0.66
        func top(_ x: Float) -> Float { 1.12 + 0.2 * cos((x + 0.25) * 2.1) + 0.1 * x }
        func sheet(_ a: Float, _ b: Float, _ lo: Float, _ hi: Float) -> [SIMD2<Float>] { let n = 16; return (0...n).map { let x = mix(a, b, Float($0) / Float(n)); return SIMD2(x, lo < -0.5 ? 0.1 : top(x) + lo) } + (0...n).reversed().map { let x = mix(a, b, Float($0) / Float(n)); return SIMD2(x, top(x) + hi) } }
        m.box(V(0, 0.04, 0.05), V(hx + 0.1, hy + 0.12, 0.05), cream, r: 0.02); m.box(V(0, 0.04, 0.1), V(hx + 0.08, hy + 0.1, 0.014), Kit.gold, r: 0.01)
        m.slab(.zero, sheet(-hx, hx, -1, 0), hy, glass)
        // Warm light below, sky above
        for i in 0..<7 { let x = -0.96 + Float(i) * 0.32; m.box(V(x, hy, 0.34), V(0.135, 0.02, 0.2), pane, r: 0.01) }
        for i in 0..<4 { m.box(V(hx, -0.48 + Float(i) * 0.32, 0.34), V(0.02, 0.135, 0.2), pane, r: 0.01) }
        for i in 0...7 { let x = -hx + Float(i) * 0.32; m.rod(V(x, hy + 0.02, 0.1), V(x, hy + 0.02, top(x)), i % 7 == 0 ? 0.04 : 0.024, nil, white) }; for i in 0...4 { m.rod(V(hx + 0.02, -0.64 + Float(i) * 0.32, 0.1), V(hx + 0.02, -0.64 + Float(i) * 0.32, top(hx)), 0.024, nil, white) }
        for z in [0.6, 0.86] as [Float] { m.box(V(0, hy + 0.015, z), V(hx + 0.03, 0.03, z < 0.7 ? 0.04 : 0.014), white, r: 0.012); m.box(V(hx + 0.015, 0, z), V(0.03, hy + 0.03, z < 0.7 ? 0.04 : 0.014), white, r: 0.012) }
        m.slab(V(0, 0.06, 0), sheet(-hx - 0.2, hx + 0.2, 0, 0.085), hy + 0.2, white, r: 0.035); m.slab(V(0, 0.06, 0), sheet(-hx - 0.21, hx + 0.21, 0.02, 0.06), hy + 0.215, Kit.gold, r: 0.012)
        for x in [-0.78, -0.08, 0.62] as [Float] { m.slab(V(0, -0.02, 0), sheet(x - 0.24, x + 0.24, 0.05, 0.135), 0.52, Kit.gold); m.slab(V(0, -0.02, 0), sheet(x - 0.21, x + 0.21, 0.05, 0.15), 0.49, mint) }
        // Doors and the sign
        m.box(V(0, hy + 0.2, 0.62), V(0.46, 0.2, 0.03), white, r: 0.02); m.box(V(0, hy + 0.2, 0.655), V(0.44, 0.18, 0.012), mint, r: 0.01); for s in sides { m.rod(V(s * 0.4, hy + 0.34, 0.05), V(s * 0.4, hy + 0.34, 0.6), 0.026, nil, Kit.gold) }
        planeSign(m, V(0, hy + 0.28, 0.9), 0.27, 3)
    } }
    private static func luggage(_ m: Model, _ p: V, turn: Float) { m.put(p, z: turn) {
        for (i, x) in ([0.42, -0.08, -0.54] as [Float]).enumerated() {
            for a in [-0.13, 0.13] as [Float] { for s in sides { tyre(m, V(x + a, s * 0.13, 0.07), 0.065, snow) } }
            if i == 0 { m.box(V(x, 0, 0.15), V(0.21, 0.14, 0.07), mint, r: 0.04); m.box(V(x - 0.1, 0, 0.26), V(0.06, 0.12, 0.05), coal, r: 0.03); for a in [-0.17, 0.05] as [Float] { for s in sides { m.rod(V(x + a, s * 0.11, 0.2), V(x + a, s * 0.11, 0.46), 0.015, nil, white) } }; m.box(V(x - 0.06, 0, 0.47), V(0.17, 0.15, 0.022), white, r: 0.02); light(m, V(x + 0.21, 0, 0.16), 0.03, reach: 0.4)
            } else { m.box(V(x, 0, 0.13), V(0.2, 0.14, 0.025), white, r: 0.015); m.rod(V(x + 0.2, 0, 0.12), V(x + 0.3, 0, 0.12), 0.014, nil, Kit.iron); suitcase(m, V(x - 0.08, 0.02, 0.155), turn: 84, 0.9, i == 1 ? red : blue); suitcase(m, V(x + 0.07, -0.01, 0.155), turn: 94, 1, i == 1 ? sunny : Kit.wood) }
        }
    } }

    static func airfield(_ t: Int) -> Model {
        let m = Model()
        m.luck = Luck(360 + t)
        Kit.yard(m, 4, t == 0 ? lawn : Kit.earth)
        if t == 0 { path(m, V(1.35, 1.9, 0.03), 0.8, 0.42); path(m, V(3, 1.4, 0.03), 0.62, 0.72) } else {
            m.box(V(2, 1.2, 0.04), V(1.8, 1, 0.045), Kit.tone(lawn, 1.05), r: 0.03, rough: 0.01); floor(m, V(0.24, 1.55, 0.02), V(3.76, 2.58, 0), t, 0.32)
            if t > 1 { m.box(V(1.35, 2.25, 0.09), V(0.03, 0.34, 0.005), sunny, r: 0.004) }
        }
        runway(m, t)
        let ground: Float = t == 0 ? 0.1 : 0.12
        tower(m, V(3.08, 0.98, 0.05), t)
        if t < 3 { hangar(m, V(1.32, 1, 0.05), t) } else { terminal(m, V(1.42, 1, 0.05)) }
        windsock(m, V(0.36, 2.34, 0.05), t)
        switch t {
        case 0:
            m.put(V(2.1, 3.02, ground + 0.495), scale: 1) { biplane(m) }
            barrel(m, V(2.5, 1.72, 0.05), 0.13, 0); barrel(m, V(2.62, 2, 0.05), 0.12, 0); crate(m, V(3.55, 2.02, 0.05), turn: 12, V(0.16, 0.13, 0.1), 0) { sack(m, V(0, 0, -0.06), turn: 20, 0.9) }; bench(m, V(3.62, 1.5, 0.05), turn: -90, 0)
        case 1:
            m.put(V(2.08, 3.02, ground + 0.47), scale: 1.06) { flyer(m) }
            barrel(m, V(2.42, 1.75, 0.08), 0.13, 1); barrel(m, V(2.62, 1.95, 0.08), 0.12, 1); box(m, V(3.5, 2.05, 0.08), turn: 10, V(0.15, 0.12, 0.12), Kit.pale, Kit.wood); suitcase(m, V(3.2, 2.08, 0.08), turn: 20, 1, red); lampPost(m, V(3.7, 2.45, 0.03), 1, 0.6)
        case 2:
            m.put(V(2.12, 3.02, ground + 0.44), scale: 1.08) { twin(m) }
            luggage(m, V(3.2, 2.1, 0.08), turn: 6); lampPost(m, V(3.72, 2.48, 0.03), 2, 0.6); flowers(m, V(3.5, 1.62, 0.06), 0.22, 2)
        default:
            m.put(V(2.12, 3.0, ground + 0.47), scale: 1.12) { jet(m) }
            luggage(m, V(3.2, 2.1, 0.08), turn: 6); lampPost(m, V(3.72, 2.48, 0.03), 3, 0.6); flowers(m, V(3.5, 1.62, 0.06), 0.22, 3)
        }
        return m
    }
}
