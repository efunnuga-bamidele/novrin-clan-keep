import Foundation
import simd

/// Searchlight, mortar, laser, mine and the Air Base.
extension Weapons {
    static let violet = Defences.fire(0xB663FF), shine = Defences.fire(0xDDA6FF), gem = Mat(color: rgb(0xA855F7), stuff: .gloss, shine: 0.7), bright = Defences.fire(0xFFF6CF), sunny = Mat(color: rgb(0xFFB92E), stuff: .gloss, shine: 0.4)
    private static func paint(_ t: Int) -> Mat { [scrap, Kit.iron, Modern.red, Modern.blue][t] }

    // MARK: The light that finds them

    /// A short deep drum that shines along z, its top at -x, with bars before the glass.
    static func drumLight(_ m: Model, _ r: Float, _ l: Float, _ mat: Mat, _ trim: Mat, _ bar: Mat, bars: Int, _ glass: Mat) {
        m.lathe(.zero, [SIMD2(0, -l * 0.66), SIMD2(r * 0.45, -l * 0.66), SIMD2(r * 0.84, -l * 0.54), SIMD2(r, -l * 0.34), SIMD2(r, l * 0.4), SIMD2(r * 0.9, l * 0.4), SIMD2(r * 0.9, l * 0.24), SIMD2(0, l * 0.24)], mat, r: 0.015)
        m.lathe(.zero, [SIMD2(0, l * 0.2), SIMD2(r * 0.88, l * 0.2), SIMD2(r * 0.86, l * 0.27), SIMD2(0, l * 0.34)], glass, r: 0.008); m.ball(V(0, 0, l * 0.31), V(r * 0.42, r * 0.42, 0.045), bright)
        m.ring(V(0, 0, l * 0.4), r * 0.97, 0.055, trim); for z in [-0.34, 0.06] as [Float] { m.ring(V(0, 0, l * z), r, 0.03, trim) }
        for k in 0..<bars { let y = (Float(k) - Float(bars - 1) / 2) * 1.5 * r / Float(bars), x = (r * r - y * y).squareRoot() * 0.95; m.rod(V(-x, y, l * 0.43), V(x, y, l * 0.43), 0.026, nil, bar) }
        // The chimney for its heat
        m.box(V(-r - 0.03, 0, -l * 0.04), V(0.08, r * 0.3, l * 0.3), mat, r: 0.03); for k in 0..<3 { m.box(V(-r - 0.1, 0, l * (Float(k) * 0.16 - 0.2)), V(0.035, r * 0.36, l * 0.05), trim, r: 0.015) }
    }
    static func searchlight(_ t: Int, _ foe: Bool) -> Model {
        let m = Model(), c = V(0.96, 0.96, 0), own = Modern.clan(foe), yaw: Float = 66, trim = Modern.trim(t), mat = paint(t)
        Kit.yard(m, 2)
        if t == 0 {
            // An old oil drum with a fire in it, in a cradle on a cart wheel
            disc(m, c, 0.2, 0.16, Kit.oak); m.ring(c + V(0, 0, 0.15), 0.62, 0.065, Kit.wood); m.ring(c + V(0, 0, 0.17), 0.68, 0.03, scrap)
            for k in 0..<5 { m.box(c + V(-0.46 + Float(k) * 0.23, 0, 0.19), V(0.108, [0.38, 0.56, 0.6, 0.56, 0.38][k], 0.035), Kit.tone(Kit.pale, m.luck.any(0.82, 1.05)), r: 0.02) }
            m.put(c + V(0, 0, 0.2), z: yaw) {
                for y in [-0.58, 0.58] as [Float] { for x in [-0.34, 0.34] as [Float] { Defences.log(m, V(x, y, 0), V(x * 0.05, y, 0.84), 0.06, Kit.wood) }; m.put(V(0, y, 0.76), x: 90) { for k in 0..<3 { m.ring(V(0, 0, Float(k - 1) * 0.05), 0.1, 0.026, Kit.rope) } } }
                m.rod(V(0, -0.66, 0.8), V(0, 0.66, 0.8), 0.055, nil, rust)
                m.put(V(0, 0, 0.84), y: 76) { drumLight(m, 0.46, 0.84, Kit.tone(scrap, 1.25), rust, Kit.tone(scrap, 0.7), bars: 4, Defences.fire(0xFFC850)) }
            }
            // Its wood, and the can of oil
            for (k, p) in [V(1.62, 0.3, 0.1), V(1.62, 0.47, 0.1), V(1.62, 0.385, 0.24)].enumerated() { Defences.log(m, p - V(0.18, 0, 0), p + V(0.2, 0, 0), 0.085, k == 1 ? Kit.wood : Defences.bark) }
            disc(m, V(0.34, 1.66, 0.04), 0.13, 0.26, own); m.ring(V(0.34, 1.66, 0.06), 0.13, 0.02, scrap); m.ring(V(0.34, 1.66, 0.28), 0.13, 0.02, scrap); m.ring(V(0.34, 1.66, 0.36), 0.05, 0.016, scrap)
            rag(m, V(0.24, 0.5, 0), 1.9, foe)
        } else {
            let high: Float = [0, 0.34, 0.52, 0.58][t], r: Float = [0, 0.5, 0.56, 0.6][t], z: Float = r + 0.2
            foot(m, c, t, high, 0.76); if t > 1 { cloths(m, c, high - 0.05, 0.78, t, foe, s: 0.58) }
            m.put(c + V(0, 0, high), z: yaw) {
                Modern.fork(m, 0.58, r + 0.09, z, mat, trim); if t == 3 { m.ring(V(0, 0, 0.14), 0.48, 0.03, bright) }
                m.put(V(0, 0, z), y: [0, 74, 72, 70][t]) {
                    drumLight(m, r, [0, 0.84, 0.92, 0.94][t], t == 3 ? cream : mat, trim, t == 3 ? Kit.tone(Modern.blue, 0.62) : Kit.tone(Kit.iron, 0.75), bars: [0, 5, 5, 4][t], Defences.fire(0xFFE27A))
                    m.ring(V(0, 0, 0.17), r + 0.005, 0.045, own)
                    if t == 2 { for k in 0..<3 { m.ring(V(0, 0, -0.38 - Float(k) * 0.07), r * (0.93 - Float(k) * 0.11), 0.03, dusk) } }
                    if t == 3 {
                        // Two flaps that hold the light together, and a small eye that seeks for it
                        for e in [-1, 1] as [Float] { m.put(V(0, e * 0.6, 0.38), x: e * -24) { m.box(V(0, 0, 0.13), V(0.34, 0.03, 0.15), Modern.blue, r: 0.03); m.rod(V(-0.3, 0, 0), V(0.3, 0, 0), 0.04, nil, Kit.gold) } }
                        m.put(V(-0.82, 0, 0.0)) { disc(m, V(0, 0, -0.16), 0.14, 0.34, Modern.blue, r: 0.03); m.ring(V(0, 0, 0.18), 0.135, 0.03, Kit.gold); m.ball(V(0, 0, 0.17), V(0.11, 0.11, 0.05), bright) }
                    }
                }
            }
            // The engine that feeds it
            m.put(V(1.7, 0.33, 0.05)) {
                m.box(V(0, 0, 0.17), V(0.17, 0.2, 0.15), t == 1 ? Kit.iron : Kit.tone(mat, 0.9), r: 0.04); m.box(V(0, 0, 0.33), V(0.19, 0.22, 0.03), trim, r: 0.02); for k in 0..<3 { m.box(V(0.17, Float(k) * 0.11 - 0.11, 0.16), V(0.015, 0.03, 0.08), soot, r: 0.01) }
                m.rod(V(-0.06, -0.08, 0.34), V(-0.06, -0.08, 0.56), 0.04, nil, steel); m.ring(V(-0.06, -0.08, 0.56), 0.04, 0.018, trim); m.ball(V(0.07, 0.1, 0.38), 0.05, own)
                for k in 0..<4 { let a = Float(k) / 4, b = Float(k + 1) / 4; m.rod(V(-0.1 - a * 0.25, 0.22 + a * 0.16, 0.04 + 0.07 * (1 - a)), V(-0.1 - b * 0.25, 0.22 + b * 0.16, 0.04 + 0.07 * (1 - b)), 0.028, nil, soot) }
            }
            light(m)
        }
        let a = yaw * .pi / 180, top: Float = [1.1, 1.1, 1.4, 1.5][t]
        m.lamps.append(Lamp(at: c + V(cos(a) * 0.85, sin(a) * 0.85, top), color: V(3.6, 2.8, 1.3), reach: 1.3))
        return m
    }

    // MARK: Shells from above

    /// A fat shell that stands on its fins.
    static func bomb(_ m: Model, _ p: V, _ r: Float, _ mat: Mat, _ nose: Mat) {
        m.lathe(p, [SIMD2(0, 0), SIMD2(r * 0.42, 0), SIMD2(r * 0.36, r * 1.1), SIMD2(r * 0.9, r * 2), SIMD2(r, r * 2.7), SIMD2(r * 0.84, r * 3.5), SIMD2(r * 0.42, r * 4.1), SIMD2(0, r * 4.1)], mat, r: 0.02); m.ring(p + V(0, 0, r * 2.7), r, r * 0.14, nose)
        m.lathe(p + V(0, 0, r * 4), [SIMD2(0, 0), SIMD2(r * 0.42, 0), SIMD2(r * 0.2, r * 0.6), SIMD2(0, r * 0.6)], nose, r: 0.015)
        for k in 0..<4 { m.put(p, z: 45 + Float(k) * 90) { m.slab(.zero, [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, r * 0.8), SIMD2(r * 0.3, r * 1.4), SIMD2(0, r * 1.4)], 0.018, steel, r: 0.01) } }
    }
    /// A hollow barrel along z, from its round end to its wide mouth.
    static func pot(_ m: Model, _ r: Float, _ l: Float, _ mat: Mat, _ rim: Mat) {
        m.lathe(.zero, [SIMD2(0, -r * 0.7), SIMD2(r * 0.6, -r * 0.6), SIMD2(r * 1.08, -r * 0.1), SIMD2(r * 1.12, l * 0.3), SIMD2(r * 0.98, l * 0.38), SIMD2(r * 0.95, l * 0.8), SIMD2(r * 1.16, l * 0.88), SIMD2(r * 1.16, l), SIMD2(r * 0.74, l), SIMD2(r * 0.7, l * 0.55), SIMD2(0, l * 0.55)], mat, r: 0.02)
        m.lathe(V(0, 0, l * 0.56), [SIMD2(0, 0), SIMD2(r * 0.72, 0), SIMD2(r * 0.72, 0.012), SIMD2(0, 0.012)], soot, r: 0.004)
        m.ring(V(0, 0, l), r * 0.95, r * 0.16, rim); m.ring(V(0, 0, l * 0.34), r * 1.06, r * 0.12, rim)
    }
    static func mortar(_ t: Int, _ foe: Bool) -> Model {
        let m = Model(), c = V(0.94, 0.94, 0), own = Modern.clan(foe), yaw: Float = 62, trim = Modern.trim(t), mat = paint(t)
        Kit.yard(m, 2)
        if t == 0 {
            // A hollow trunk with iron hoops that leans on a fork of logs
            Modern.bags(m, c, 0.78, 110, 345, rows: 2)
            for k in 0..<5 { m.box(c + V(-0.44 + Float(k) * 0.22, 0, 0.08), V(0.103, 0.52, 0.04), Kit.tone(Kit.pale, m.luck.any(0.8, 1.05)), r: 0.02) }
            m.put(c + V(0, 0, 0.12), z: yaw) {
                for y in [-0.44, 0.44] as [Float] { Defences.log(m, V(0.42, y, 0), V(0.14, y * 0.95, 0.72), 0.065, Kit.wood); Defences.log(m, V(-0.3, y, 0), V(0.16, y * 0.95, 0.62), 0.055, Kit.wood) }
                Defences.log(m, V(0.2, -0.56, 0.58), V(0.2, 0.56, 0.58), 0.06, Kit.wood)
                m.put(V(-0.12, 0, 0.26), y: 24) { pot(m, 0.33, 1.02, Defences.bark, Kit.pale); for z in [0.1, 0.5, 0.74] as [Float] { m.ring(V(0, 0, z), z < 0.3 ? 0.365 : 0.325, 0.036, z == 0.5 ? Kit.rope : rust) } }
            }
            // Round bombs with a fuse
            for (x, y, z) in [(1.66, 0.34, 0.16), (1.78, 0.58, 0.16), (1.58, 0.58, 0.16), (1.67, 0.5, 0.37)] as [(Float, Float, Float)] { m.ball(V(x, y, z), 0.125, dusk); m.ring(V(x, y, z + 0.12), 0.035, 0.018, rust); m.rod(V(x, y, z + 0.12), V(x + 0.03, y + 0.03, z + 0.2), 0.016, nil, Kit.rope) }
            m.ball(V(0.42, 1.72, 0.16), 0.125, dusk); m.ring(V(0.42, 1.72, 0.28), 0.035, 0.018, rust)
            rag(m, V(0.24, 0.4, 0), 1.75, foe)
        } else {
            let high: Float = [0, 0.24, 0.42, 0.48][t], r: Float = [0, 0.32, 0.36, 0.38][t], z: Float = [0, 0.4, 0.44, 0.46][t], lean: Float = 24
            foot(m, c, t, high, 0.72); if t > 1 { cloths(m, c, high - 0.04, 0.74, t, foe, s: 0.5) }
            Modern.bags(m, V(1, 1, 0), 0.86, 135, 315, rows: t == 1 ? 2 : 3)
            m.put(c + V(0, 0, high), z: yaw) {
                Modern.fork(m, 0.56, r + 0.14, z, mat, trim)
                m.put(V(0, 0, z), y: lean) {
                    pot(m, r, [0, 1.0, 1.06, 1.1][t], t == 3 ? cream : mat, trim)
                    m.lathe(V(0, 0, 0.46), [SIMD2(0, 0), SIMD2(r * 1.03, 0), SIMD2(r * 1.03, 0.2), SIMD2(0, 0.2)].map { SIMD2($0.x == 0 ? r * 0.85 : $0.x, $0.y) }, own, r: 0.015)
                    // The springs that take its kick
                    if t > 1 { for e in [-1, 1] as [Float] { m.rod(V(r * 0.95, e * r * 0.62, -0.05), V(r * 0.95, e * r * 0.62, 0.68), 0.06, nil, t == 2 ? dusk : Modern.blue); m.rod(V(r * 0.95, e * r * 0.62, 0.68), V(r * 0.95, e * r * 0.62, 0.84), 0.035, nil, trim); m.ring(V(r * 0.95, e * r * 0.62, 0.66), 0.06, 0.022, trim) } }
                    if t == 3 { m.ring(V(0, 0, 0.86), r * 1.05, 0.035, Modern.ember) }
                }
                // The wheel that lifts it
                m.put(V(0, -r - 0.27, z), x: 90) { m.ring(.zero, 0.17, 0.028, trim); for k in 0..<2 { m.put(.zero, z: Float(k) * 90 + 20) { m.rod(V(-0.17, 0, 0), V(0.17, 0, 0), 0.022, nil, trim) } } }
            }
            for (x, y, z, a) in [(1.36, 1.8, 0.1, 8), (1.0, 1.84, 0.1, -4), (1.18, 1.81, 0.235, 3)] as [(Float, Float, Float, Float)] { Modern.bag(m, V(x, y, z), a) }
            let own2 = t == 1 ? steel : own
            m.box(V(1.72, 0.44, 0.08), V(0.18, 0.32, 0.05), t == 1 ? Kit.wood : Kit.tone(mat, 0.9), r: 0.03)
            for (k, y) in [0.24, 0.45, 0.66].enumerated() as EnumeratedSequence<[Float]> { bomb(m, V(1.72, y, 0.12), 0.1, k == 1 ? sunny : own2, k == 1 ? own : brass) }
            bomb(m, V(0.3, 1.74, 0.04), 0.1, own2, brass); if t > 1 { bomb(m, V(0.54, 1.8, 0.04), 0.1, sunny, own) }
            if t == 1 { rag(m, V(0.2, 0.62, 0), 1.7, foe) }
            light(m)
        }
        return m
    }

    // MARK: The violet ray

    /// A cut stone along z with a point at each end, widest at 0.
    static func jewel(_ m: Model, _ r: Float, _ front: Float, _ back: Float) {
        let q = r * 0.72, e = front * 0.56, f = (front - e) / 2, b = (back - r * 0.3) / 2, h = (e + r * 0.3) / 2
        m.put(.zero, z: 20) {
            m.box(V(0, 0, e - h), V(q, q, h), gem, r: 0.012)
            m.box(V(0, 0, e + f), V(q / 1.86, q / 1.86, f), Kit.tone(gem, 1.3), r: 0.008, taper: -0.86 / f); m.box(V(0, 0, -r * 0.3 - b), V(q / 1.8, q / 1.8, b), gem, r: 0.008, taper: 0.8 / b)
            // Its edges shine
            for x in [-1, 1] as [Float] { for y in [-1, 1] as [Float] { m.rod(V(x * q, y * q, e), V(x * q * 0.06, y * q * 0.06, front), 0.02, nil, shine); m.rod(V(x * q, y * q, -r * 0.3), V(x * q, y * q, e), 0.02, nil, shine) }; m.rod(V(x * q, -q, e), V(x * q, q, e), 0.02, nil, shine); m.rod(V(-q, x * q, e), V(q, x * q, e), 0.02, nil, shine) }
        }
        m.ball(V(0, 0, front - 0.02), 0.055, Defences.fire(0xE9C8FF))
    }
    static func laser(_ t: Int, _ foe: Bool) -> Model {
        let m = Model(), c = V(0.96, 0.96, 0), yaw: Float = 112, trim = Modern.trim(t), mat = paint(t), own = Modern.clan(foe)
        Kit.yard(m, 2)
        /// A few small stones of the same kind that grow beside it
        func sprouts(_ p: V, _ s: Float) { for (x, y, h, a) in [(0, 0, 0.42, 0), (0.12, 0.05, 0.28, 24), (-0.1, 0.06, 0.3, -22), (0.02, 0.14, 0.2, 10)] as [(Float, Float, Float, Float)] { m.put(p + V(x, y, 0) * s, z: a * 3, y: a) { m.box(V(0, 0, h * s * 0.35), V(0.065, 0.065, h * 0.4) * s, Kit.tone(gem, 1.2), r: 0.01); m.box(V(0, 0, h * s * 0.9), V(0.036, 0.036, h * 0.16) * s, violet, r: 0.005, taper: -0.8 / (h * 0.16 * s)) } } }
        if t == 0 {
            // A raw stone tied into a forked trunk on a table of logs
            for s in 0..<4 { m.put(c, z: Float(s) * 90) { let a = V(0.6, 0.6, 0), b = V(0.4, 0.4, 0.62); Defences.log(m, a, b, 0.085); Defences.lash(m, a, b, 0.8, 0.085); Defences.log(m, V(-0.56, 0.56, 0.14), V(0.45, 0.45, 0.5), 0.045, Kit.wood) } }
            for k in 0..<5 { m.box(c + V(-0.48 + Float(k) * 0.24, 0, 0.66), V(0.112, 0.6, 0.04), Kit.tone(Kit.pale, m.luck.any(0.82, 1.06)), r: 0.02) }
            m.ring(c + V(0, 0, 0.74), 0.42, 0.05, Kit.wood); m.ring(c + V(0, 0, 0.76), 0.47, 0.025, scrap)
            m.put(c + V(0, 0, 0.7), z: yaw) {
                for e in [-1, 1] as [Float] { Defences.log(m, V(0, e * 0.18, 0), V(0, e * 0.42, 0.74), 0.08, Kit.wood) }; Defences.log(m, V(-0.36, 0, 0), V(-0.05, 0, 0.4), 0.06, Kit.wood)
                m.rod(V(0, -0.5, 0.66), V(0, 0.5, 0.66), 0.045, nil, rust)
                m.put(V(0, 0, 0.66), y: 62) { jewel(m, 0.27, 0.9, 0.5); for z in [-0.16, -0.1, 0.0, 0.06] as [Float] { m.ring(V(0, 0, z), 0.28 - abs(z) * 0.25, 0.03, Kit.rope) } }
            }
            sprouts(V(1.68, 0.4, 0.03), 1); rag(m, V(0.22, 0.42, 0), 2.0, foe)
        } else {
            let high: Float = [0, 0.5, 0.66, 0.72][t], r: Float = [0, 0.3, 0.33, 0.37][t], z: Float = [0, 0.62, 0.68, 0.72][t], w = r + 0.2
            foot(m, c, t, high, 0.72); cloths(m, c, high - 0.05, 0.74, t, foe, s: t == 1 ? 0.56 : 0.66)
            m.put(c + V(0, 0, high), z: yaw) {
                Modern.fork(m, 0.56, w, z, mat, trim); m.ring(V(0, 0, 0.14), 0.44, 0.03, violet)
                m.put(V(0, 0, z), y: [0, 64, 64, 62][t]) {
                    // The stone sits in a collar with claws; behind it the jar that holds the force
                    jewel(m, r, [0, 0.96, 1.08, 1.2][t], 0.34)
                    m.ring(.zero, r + 0.08, 0.055, t == 3 ? Kit.gold : mat); m.ring(V(0, 0, 0.05), r + 0.08, 0.03, trim)
                    for k in 0..<4 { m.put(.zero, z: Float(k) * 90 + 45) { m.rod(V(r + 0.08, 0, 0), V(r * 0.72, 0, 0.36), 0.045, 0.025, trim) } }
                    m.lathe(V(0, 0, -0.52), [SIMD2(0, -0.06), SIMD2(r * 0.6, -0.06), SIMD2(r * 0.98, 0.06), SIMD2(r * 1.05, 0.34), SIMD2(0, 0.34)], t == 3 ? cream : mat, r: 0.03); m.ring(V(0, 0, -0.2), r * 1.02, 0.035, trim); m.ring(V(0, 0, -0.34), r * 1.03, 0.032, own)
                    for e in [-1, 1] as [Float] { m.rod(V(0, e * w * 0.95, 0), V(0, e * (r + 0.08), 0), 0.05, nil, trim) }
                    if t > 1 { for k in 0..<3 { m.ring(V(0, 0, 0.3 + Float(k) * 0.14), r * 1.05, 0.03, k == 1 ? violet : trim) }
                        for e in [-1, 1] as [Float] { m.rod(V(-r * 0.5, e * (r + 0.05), 0.04), V(-r * 0.45, e * r * 0.95, 0.6), 0.03, nil, trim) } }
                    if t == 3 { for k in 0..<3 { m.put(.zero, z: Float(k) * 120 + 60) { m.slab(V(0, 0, 0), [SIMD2(r + 0.05, -0.34), SIMD2(r + 0.18, -0.5), SIMD2(r + 0.2, -0.3), SIMD2(r + 0.12, 0.12)], 0.035, Modern.blue, r: 0.02) } } }
                }
            }
            sprouts(V(1.7, 0.3, 0.03), 0.95); if t > 1 { sprouts(V(0.3, 1.72, 0.03), 0.8) }; light(m)
        }
        let a = yaw * .pi / 180, top: Float = [1.7, 1.5, 1.7, 1.8][t]
        m.lamps.append(Lamp(at: c + V(cos(a) * 0.8 + 0.2, sin(a) * 0.8, top), color: V(1.7, 0.6, 2.9), reach: 1.1))
        return m
    }

    // MARK: What lies in the ground

    static func mine(_ t: Int) -> Model {
        let m = Model(), c = V(0.48, 0.48, 0), mat = [Kit.wood, Kit.iron, Modern.red, Modern.blue][t], trim = [rust, brass, brass, Kit.gold][t], alarm = Defences.fire(0xFF4A2E), dirt = Kit.tone(Kit.earth, 0.78)
        Kit.yard(m, 1)
        m.lathe(c + V(0, 0, 0.02), [SIMD2(0, 0), SIMD2(0.38, 0), SIMD2(0.33, 0.06), SIMD2(0.27, 0.07), SIMD2(0, 0.05)], dirt, r: 0.02, rough: 0.02)
        for k in 0..<7 { let a = Float(k) * 0.9 + 0.3, q = m.luck.any(0.3, 0.37), s = m.luck.any(0.025, 0.045); m.ball(c + V(cos(a) * q, sin(a) * q, 0.07), s, Kit.tone(k % 2 == 0 ? dirt : Kit.stone, 0.95), rough: 0.01) }
        if t == 0 {
            // A keg that is dug in up to its lid
            m.lathe(c + V(0, 0, 0.04), [SIMD2(0, 0), SIMD2(0.27, 0), SIMD2(0.25, 0.12), SIMD2(0, 0.12)], mat, r: 0.01); m.ring(c + V(0, 0, 0.13), 0.255, 0.026, rust)
            for k in 0..<5 { let y = (Float(k) - 2) * 0.09; m.box(c + V(0, y, 0.165), V((0.056 - y * y).squareRoot(), 0.04, 0.014), Kit.tone(Kit.pale, m.luck.any(0.85, 1.08)), r: 0.01) }
            for k in 0..<4 { let a = Float(k) * .pi / 2 + 0.4; m.rod(c + V(cos(a) * 0.15, sin(a) * 0.15, 0.17), c + V(cos(a) * 0.17, sin(a) * 0.17, 0.25), 0.024, 0.01, scrap) }
            m.ball(c + V(0, 0, 0.19), V(0.055, 0.055, 0.04), rust)
        } else {
            m.lathe(c + V(0, 0, 0.03), [SIMD2(0, 0), SIMD2(0.3, 0), SIMD2(0.3, 0.06), SIMD2(0.25, 0.12), SIMD2(0.15, 0.16), SIMD2(0, 0.16)], mat, r: 0.02); m.ring(c + V(0, 0, 0.085), 0.3, 0.026, trim)
            let n = [0, 6, 8, 8][t]
            for k in 0..<n { let a = Float(k) * 2 * .pi / Float(n) + 0.2; if t == 1 { m.rod(c + V(cos(a) * 0.2, sin(a) * 0.2, 0.15), c + V(cos(a) * 0.25, sin(a) * 0.25, 0.23), 0.026, 0.02, brass) } else { m.ball(c + V(cos(a) * 0.225, sin(a) * 0.225, 0.165), 0.028, t == 3 && k % 2 == 0 ? alarm : trim) } }
            disc(m, c + V(0, 0, 0.18), 0.12, 0.035, t == 3 ? cream : Kit.tone(mat, 1.25), r: 0.01); m.ring(c + V(0, 0, 0.2), 0.12, 0.016, trim); m.ball(c + V(0, 0, 0.225), V(0.06, 0.06, 0.045), t == 2 ? Kit.lamp : alarm)
            m.lamps.append(Lamp(at: c + V(0, 0, 0.4), color: V(2.2, 0.5, 0.25), reach: 0.35))
        }
        // The small flag that warns its own people
        let p = V(0.2, 0.74, 0.03), up: Float = [0.44, 0.44, 0.48, 0.5][t]
        m.rod(p, p + V(0, 0, up), 0.02, 0.016, t == 0 ? Kit.oak : trim); m.put(p + V(0, 0, up - 0.02), z: -45) { m.slab(.zero, [SIMD2(0, 0), SIMD2(0.25, -0.085), SIMD2(0, -0.17)], 0.014, Mat(color: rgb(0xFF7A1F), stuff: .cloth), r: 0.01) }; m.ball(p + V(0, 0, up + 0.01), 0.026, t == 0 ? Kit.pale : trim)
        return m
    }

    // MARK: The Air Base

    /// The outline of a vault: straight to `low`, round up to `top`; with `thick`, only its shell.
    private static func vault(_ w: Float, _ low: Float, _ top: Float, thick: Float = 0) -> [SIMD2<Float>] {
        func line(_ w: Float, _ top: Float) -> [SIMD2<Float>] { [SIMD2(w, 0)] + (0...12).map { let a = Float($0) * .pi / 12; return SIMD2(cos(a) * w, low + sin(a) * (top - low)) } + [SIMD2(-w, 0)] }
        return thick == 0 ? line(w, top) : line(w, top) + line(w - thick, top - thick).reversed()
    }
    /// An aircraft along x, its nose at 0, on wheels.
    private static func plane(_ m: Model, _ t: Int, _ own: Mat) {
        let hull = [Kit.pale, cream, Modern.red, cream][t], trim = Modern.trim(t)
        if t < 3 {
            m.put(V(-0.95, 0, 0), y: 90) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.08, 0), SIMD2(0.17, 0.4), SIMD2(0.19, 0.76), SIMD2(0.15, 0.9), SIMD2(0, 0.9)], hull, r: 0.02); m.ring(V(0, 0, 0.72), 0.185, 0.035, own); m.ring(V(0, 0, 0.88), 0.15, 0.03, t == 0 ? Kit.rope : trim) }
            m.box(V(-0.42, 0, 0.0), V(0.15, 0.7, 0.028), t == 2 ? cream : own, r: 0.02)
            if t == 0 { m.box(V(-0.42, 0, 0.34), V(0.15, 0.7, 0.028), own, r: 0.02); for y in [-0.55, -0.25, 0.25, 0.55] as [Float] { m.rod(V(-0.36, y, 0), V(-0.36, y, 0.34), 0.018, nil, Kit.oak) } }
            m.ball(V(0.0, 0, 0), V(0.1, 0.085, 0.085), t == 0 ? Kit.oak : trim)
            m.put(V(0.03, 0, 0), x: 32) { for e in [-1, 1] as [Float] { m.box(V(0, e * 0.19, 0), V(0.016, 0.17, 0.045), Kit.oak, r: 0.014); m.box(V(0, e * 0.33, 0), V(0.018, 0.035, 0.046), sunny, r: 0.014) } }
            m.ball(V(-0.4, 0, 0.17), V(0.14, 0.09, 0.08), Modern.spark)
        } else {
            m.put(V(-1, 0, 0), y: 90) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.19, 0), SIMD2(0.2, 0.5), SIMD2(0.16, 0.78), SIMD2(0.08, 1.0), SIMD2(0, 1.12)], hull, r: 0.02); m.ring(V(0, 0, 0.84), 0.14, 0.03, own) }
            m.ball(V(0.1, 0, 0), V(0.1, 0.05, 0.05), Kit.gold); m.ball(V(-0.34, 0, 0.14), V(0.25, 0.1, 0.11), Mat(color: rgb(0x2E6FC4), stuff: .gloss, shine: 0.7))
            for e in [-1, 1] as [Float] { m.box(V(-0.5, e * 0.22, -0.02), V(0.26, 0.08, 0.1), Modern.blue, r: 0.04); m.box(V(-0.235, e * 0.22, -0.02), V(0.01, 0.055, 0.07), soot, r: 0.008); m.box(V(-0.62, e * 0.5, -0.02), V(0.18, 0.26, 0.022), own, r: 0.02) }
        }
        for e in [-1, 1] as [Float] { m.rod(V(-0.26, e * 0.1, -0.08), V(-0.22, e * 0.2, -0.24), 0.022, nil, steel); m.put(V(-0.22, e * 0.22, -0.25), x: 90) { disc(m, V(0, 0, -0.03), 0.085, 0.06, soot); disc(m, V(0, 0, -0.04), 0.035, 0.08, brass) } }
    }
    /// A helicopter along x, standing on its skids.
    private static func heli(_ m: Model, _ t: Int, _ own: Mat) {
        let hull = [cream, Kit.tone(Kit.iron, 1.25), Modern.red, cream][t], trim = Modern.trim(t), glass = Mat(color: rgb(0x8FD4F2), stuff: .gloss, shine: 0.8)
        for e in [-1, 1] as [Float] { m.rod(V(-0.3, e * 0.2, 0.03), V(0.32, e * 0.2, 0.03), 0.026, nil, trim); m.ball(V(0.35, e * 0.2, 0.05), 0.035, trim); for x in [-0.16, 0.18] as [Float] { m.rod(V(x, e * 0.2, 0.03), V(x, e * 0.1, 0.18), 0.022, nil, steel) } }
        m.melt(0.05) { m.ball(V(0, 0, 0.34), V(0.36, 0.22, 0.22), hull); m.rod(V(-0.2, 0, 0.4), V(-0.78, 0, 0.47), 0.1, 0.045, hull); m.box(V(-0.05, 0, 0.54), V(0.17, 0.1, 0.06), hull, r: 0.04) }
        m.ball(V(0.16, 0, 0.37), V(0.25, 0.19, 0.18), glass); m.put(V(0.0, 0, 0.35), y: 90) { m.ring(.zero, 0.215, 0.028, own) }; m.box(V(-0.13, 0, 0.32), V(0.08, 0.222, 0.1), own, r: 0.03)
        m.slab(V(-0.8, 0, 0.47), [SIMD2(0.08, -0.02), SIMD2(-0.1, 0.24), SIMD2(-0.18, 0.24), SIMD2(-0.06, -0.1)], 0.022, own); m.box(V(-0.68, 0, 0.46), V(0.05, 0.17, 0.016), own, r: 0.012)
        m.put(V(-0.84, -0.05, 0.52), x: 90) { m.ball(.zero, 0.035, trim); for k in 0..<2 { m.put(.zero, z: Float(k) * 90 + 30) { m.box(.zero, V(0.14, 0.022, 0.01), steel, r: 0.008) } } }
        m.rod(V(-0.05, 0, 0.56), V(-0.05, 0, 0.72), 0.035, nil, steel); m.ball(V(-0.05, 0, 0.73), 0.065, trim)
        let n = t == 1 ? 2 : 4
        for k in 0..<n { m.put(V(-0.05, 0, 0.72), z: Float(k) * 360 / Float(n) + 28) { m.box(V(0.34, 0, 0), V(0.32, 0.05, 0.014), dusk, r: 0.012); m.box(V(0.61, 0, 0), V(0.05, 0.052, 0.016), sunny, r: 0.012) } }
        if t > 1 { for e in [-1, 1] as [Float] { m.rod(V(-0.02, e * 0.2, 0.24), V(-0.02, e * 0.32, 0.22), 0.025, nil, steel); m.rod(V(-0.14, e * 0.33, 0.21), V(0.12, e * 0.33, 0.21), 0.06, nil, t == 2 ? dusk : Modern.blue); m.ball(V(0.14, e * 0.33, 0.21), 0.05, sunny) } }
    }
    static func hangar(_ t: Int, _ foe: Bool) -> Model {
        let m = Model(), own = Modern.clan(foe), trim = Modern.trim(t), white = Mat(color: rgb(0xFFF6E0), stuff: .stone)
        Kit.yard(m, 3)
        let ground = [Kit.tone(Kit.earth, 1.12), Kit.tone(Defences.field, 0.85), Mat(color: rgb(0x6C6A70), stuff: .stone), Mat(color: rgb(0x6F8296), stuff: .stone, shine: 0.2)][t]
        if t > 0 { m.box(V(1.5, 1.5, 0.055), V(1.36, 1.36, 0.03), ground, r: 0.03, rough: t == 1 ? 0.008 : 0) }

        // The hall: a vault along y, open to the sunny side
        let w: Float = [0.8, 0.84, 0.88, 0.9][t], low: Float = [0.36, 0.42, 0.5, 0.54][t], top: Float = [1.12, 1.22, 1.34, 1.42][t], a: Float = 0.2, b: Float = 1.42, n = 9, step = (b - a) / Float(n), x0: Float = 1.08
        let roof = [Kit.straw, tin, Modern.red, Modern.blue][t]
        for k in 0..<n {
            let odd = k % 2 == 1, y = a + (Float(k) + 0.5) * step
            let mat = t == 0 ? Kit.tone(Mat(color: rgb(0xD9B77E), stuff: .cloth), m.luck.any(0.88, 1.05)) : t == 3 && odd ? cream : Kit.tone(roof, odd ? 0.86 : 1.02)
            m.slab(V(x0, y, 0.05), vault(w + (odd ? 0 : 0.025), low, top + (odd ? 0 : 0.025), thick: 0.1), step / 2 + 0.006, mat, r: 0.015)
        }
        m.slab(V(x0, a + 0.05, 0.05), vault(w - 0.05, low, top - 0.05), 0.04, Kit.tone(Kit.oak, 0.8)); m.box(V(x0, (a + b) / 2, 0.08), V(w - 0.06, (b - a) / 2, 0.02), t == 0 ? Kit.wood : Kit.tone(Kit.iron, 0.8), r: 0.01)
        // Walls up to the spring of the vault
        for k in 0..<4 { let y = a + (Float(k) + 0.5) * (b - a) / 4; for i in 0..<2 { let h = low / 2 - 0.02; m.box(V(x0 + w + 0.02, y + (i == 1 ? 0.02 : 0), 0.07 + h * (Float(i) + 0.5)), V(0.055, (b - a) / 8 - 0.008, h / 2 - 0.006), Kit.tone([Kit.wood, Defences.field, brick, Defences.white][t], m.luck.any(0.88, 1.08)), r: 0.025, rough: 0.006) } }
        // Its front: a broad frame, and doors that stand open at its sides
        m.slab(V(x0, b + 0.02, 0.05), vault(w + 0.07, low, top + 0.07, thick: 0.16), 0.06, [Kit.wood, Kit.iron, cream, cream][t], r: 0.03)
        if t > 0 { m.slab(V(x0, b + 0.065, 0.05), vault(w + 0.02, low, top + 0.02, thick: 0.05), 0.03, trim, r: 0.015) } else { for k in 0..<7 { let q = Float(k) * .pi / 6; m.ball(V(x0 + cos(q) * w, b + 0.08, 0.05 + low + sin(q) * (top - low)), 0.05, Kit.rope) } }
        for e in [-1, 1] as [Float] { m.box(V(x0 + e * (w - 0.1), b + 0.06, 0.05 + low * 0.62), V(0.1, 0.035, low * 0.62), [Kit.pale, Kit.tone(Kit.iron, 1.2), Modern.red, Modern.blue][t], r: 0.02); m.box(V(x0 + e * (w - 0.1), b + 0.1, 0.05 + low * 0.62), V(0.085, 0.012, 0.03), trim, r: 0.01) }
        // Wings over the gate
        m.put(V(x0, b + 0.11, top + 0.06)) { for e in [-1, 1] as [Float] { m.slab(.zero, [SIMD2(0, 0.07), SIMD2(0.42, 0.15), SIMD2(0.34, 0.03), SIMD2(0.26, -0.02), SIMD2(0.16, -0.07), SIMD2(0, -0.09)].map { SIMD2($0.x * e, $0.y) }, 0.03, t == 0 ? Kit.pale : trim) }; m.put(.zero, x: 90) { disc(m, V(0, 0, -0.05), 0.13, 0.1, own); m.ring(V(0, 0, -0.05), 0.125, 0.025, t == 0 ? Kit.rope : trim) } }
        for x in [-0.42, 0.42] as [Float] { m.ball(V(x0 + x, 1.1, top - 0.28), 0.07, Kit.lamp) }; m.lamps.append(Lamp(at: V(x0, 1.15, top - 0.3), color: V(3.2, 2.0, 0.9), reach: 1.1))
        m.put(V(x0 - 0.06, b + 0.24, 0.44), z: 90) { plane(m, t, own) }

        // The pad
        let p = V(2.1, 2.14, 0.05)
        if t == 0 {
            disc(m, p, 0.7, 0.04, Kit.tone(Modern.sand, 0.72), r: 0.02); for k in 0..<16 { let q = Float(k) * .pi / 8; m.ball(p + V(cos(q) * 0.7, sin(q) * 0.7, 0.03), V(0.075, 0.075, 0.055), Kit.tone(Defences.white, m.luck.any(0.85, 1.05)), rough: 0.01) }
        } else { disc(m, p, 0.74, 0.07, [white, Kit.stone, Defences.field, Defences.white][t], r: 0.02); disc(m, p + V(0, 0, 0.08), 0.66, 0.012, [white, Kit.tone(Kit.iron, 0.95), Kit.tone(Modern.red, 0.8), Kit.tone(Modern.blue, 0.8)][t], r: 0.005); m.ring(p + V(0, 0, 0.1), 0.55, 0.018, white)
            for k in 0..<8 { let q = Float(k) * .pi / 4 + 0.2; m.ball(p + V(cos(q) * 0.7, sin(q) * 0.7, 0.1), 0.035, t == 3 ? Modern.spark : Kit.lamp) } }
        m.put(p + V(0, 0, t == 0 ? 0.065 : 0.1), z: 135) { for e in [-1, 1] as [Float] { m.box(V(e * 0.2, 0, 0), V(0.05, 0.3, 0.01), white, r: 0.008) }; m.box(.zero, V(0.18, 0.05, 0.01), white, r: 0.008) }
        if t > 0 { m.put(p + V(0, 0, 0.1), z: 126, scale: [1, 0.9, 0.96, 1][t]) { heli(m, t, own) } }

        // The tower that speaks to them
        let c = V(2.48, 0.52, 0.04), high: Float = [1.1, 1.24, 1.42, 1.6][t], r: Float = 0.27
        switch t {
        case 0: for s in 0..<4 { m.put(c, z: Float(s) * 90) { Defences.log(m, V(0.32, 0.32, 0), V(0.24, 0.24, high), 0.06); Defences.log(m, V(-0.3, 0.3, 0.14), V(0.26, 0.26, high - 0.2), 0.035, Kit.wood) } }
        case 1: Kit.block(m, c, r, high, rows: 6, across: 2, Defences.field)
        case 2: Kit.block(m, c, r, high, rows: 9, across: 3, brick, out: 0.015); for s in 0..<4 { m.put(c, z: Float(s) * 90) { m.box(V(r, r, high / 2), V(0.045, 0.045, high / 2), Kit.stone, r: 0.02) } }
        default: m.lathe(c, [SIMD2(0, 0), SIMD2(0.36, 0), SIMD2(0.26, 0.2), SIMD2(0.21, high * 0.7), SIMD2(0.34, high), SIMD2(0, high)], cream, r: 0.03); for z in [0.2, high * 0.7] { m.ring(c + V(0, 0, z), z < 0.5 ? 0.27 : 0.22, 0.03, Kit.gold) }
        }
        m.put(c + V(0, 0, high)) {
            let s: Float = [0.36, 0.38, 0.42, 0.44][t], body = [Kit.wood, Kit.iron, Modern.red, Modern.blue][t]
            if t < 3 {
                m.box(V(0, 0, 0.03), V(s + 0.07, s + 0.07, 0.04), t == 0 ? Kit.pale : t == 1 ? Kit.wood : Kit.stone, r: 0.02); m.box(V(0, 0, 0.14), V(s, s, 0.1), body, r: 0.03); m.box(V(0, 0, 0.35), V(s - 0.03, s - 0.03, 0.14), Kit.lamp, r: 0.02)
                for q in 0..<4 { m.put(.zero, z: Float(q) * 90) { m.box(V(s - 0.02, s - 0.02, 0.35), V(0.035, 0.035, 0.15), body, r: 0.015); m.box(V(0, s - 0.02, 0.35), V(0.02, 0.025, 0.14), body, r: 0.012) } }
                m.put(V(0, 0, 0.49)) { if t == 0 { Defences.hip(m, .zero, s + 0.1, 0.34, rows: 3, Kit.straw, ridge: Kit.oak) } else { m.box(V(0, 0, 0.03), V(s + 0.08, s + 0.08, 0.045), t == 1 ? Kit.tone(Kit.iron, 1.1) : cream, r: 0.03); m.box(V(0, 0, 0.09), V(s - 0.06, s - 0.06, 0.04), body, r: 0.03) } }
            } else {
                m.ring(V(0, 0, 0.02), 0.38, 0.05, Kit.gold); m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.38, 0), SIMD2(0.42, 0.14), SIMD2(0, 0.14)], body, r: 0.02); m.lathe(V(0, 0, 0.14), [SIMD2(0, 0), SIMD2(0.39, 0), SIMD2(0.45, 0.28), SIMD2(0, 0.28)], Kit.lamp, r: 0.01)
                for k in 0..<10 { m.put(.zero, z: Float(k) * 36 + 9) { m.rod(V(0.395, 0, 0.14), V(0.455, 0, 0.42), 0.022, nil, cream) } }
                m.lathe(V(0, 0, 0.42), [SIMD2(0, 0), SIMD2(0.53, 0), SIMD2(0.5, 0.07), SIMD2(0.2, 0.19), SIMD2(0, 0.2)], body, r: 0.03); m.ring(V(0, 0, 0.44), 0.52, 0.03, Kit.gold)
            }
            let z: Float = [0.84, 0.6, 0.62, 0.6][t]
            m.rod(V(0, 0, z - 0.06), V(0, 0, z + 0.3), 0.026, 0.016, t == 0 ? Kit.oak : trim); m.ball(V(0, 0, z + 0.33), 0.05, t == 0 ? Kit.lamp : Defences.fire(0xFF5A3A))
            if t > 0 { m.put(V(0.16, 0.16, z), z: 50, y: 50) { m.scaleDish(0.16, t == 3 ? cream : tin, trim) } }
            for k in [0, 1] as [Float] { m.put(V(0, 0, -0.06), z: k * -90) { Defences.banner(m, t == 3 ? 0.3 : 0.31, foe, rim: t == 0 ? nil : trim, s: 0.82) } }
            m.lamps.append(Lamp(at: V(0, 0, 0) + m.place(V(0.45, 0.45, 0.3)), color: V(2.2, 1.4, 0.5), reach: 0.7))
        }

        // The sack that shows the wind, and what they burn
        let q = V(0.34, 2.56, 0.04)
        m.rod(q, q + V(0, 0, 1.1), 0.035, 0.026, t == 0 ? Kit.oak : Kit.tone(white, 0.95)); m.ball(q + V(0, 0, 1.12), 0.045, t == 0 ? Kit.pale : trim)
        m.put(q + V(0, 0, 1.0), z: -40, y: 8) { for k in 0..<4 { let f = Float(k); m.rod(V(0.1 + f * 0.13, 0, 0), V(0.2 + f * 0.13, 0, 0), 0.105 - f * 0.014, 0.096 - f * 0.014, k % 2 == 0 ? Kit.cloth(foe) : Mat(color: rgb(0xFFF1D8), stuff: .cloth)) } }
        for (k, d) in [V(0.3, 1.9, 0.06), V(0.56, 2.04, 0.06), V(0.34, 2.18, 0.06)].enumerated() { let mat = t == 0 ? Kit.wood : k == 1 ? sunny : own; disc(m, d, 0.12, 0.32, mat, r: 0.02); for z in [0.05, 0.16, 0.28] as [Float] { m.ring(d + V(0, 0, z), 0.12, 0.016, t == 0 ? scrap : Kit.tone(mat, 0.75)) } }
        light(m, V(2.84, 2.84, 0))
        return m
    }
}
private extension Model {
    /// A small bowl for the roof.
    func scaleDish(_ r: Float, _ mat: Mat, _ rim: Mat) { lathe(.zero, [SIMD2(0, 0), SIMD2(r * 0.6, r * 0.14), SIMD2(r, r * 0.45), SIMD2(r * 0.96, r * 0.55), SIMD2(r * 0.5, r * 0.26), SIMD2(0, r * 0.14)], mat, r: 0.008); ring(V(0, 0, r * 0.5), r, 0.018, rim); rod(.zero, V(0, 0, r * 0.8), 0.014, nil, rim); ball(V(0, 0, r * 0.85), 0.03, rim) }
}
