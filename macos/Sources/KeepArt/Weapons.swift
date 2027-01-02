import Foundation
import simd

/// The newer defences, the electric fence and the Air Base.
enum Weapons {
    static var all: [Look] {
        func both(_ kind: String, _ n: Int, up: Int, _ work: @escaping (Int, Bool) -> Model) -> [Look] { (0..<4).flatMap { t in [false, true].map { foe in Look("\(kind)\(t)\(foe ? ".foe" : "")", squares: n, up: up) { work(t, foe) } } } }
        return both("flak", 2, up: 120, flak) + both("missiles", 2, up: 110, missiles) + both("radar", 2, up: 130, radar)
            + both("searchlight", 2, up: 120, searchlight) + both("mortar", 2, up: 110, mortar) + both("laser", 2, up: 130, laser) + both("hangar", 3, up: 130, hangar)
            + (0..<4).map { t in Look("mine\(t)", squares: 1, up: 40) { mine(t) } }
    }

    static let steel = Modern.steel, cream = Modern.cream, soot = Modern.soot, brass = Modern.brass, scrap = Modern.scrap, rust = Modern.rust
    static let tin = Mat(color: rgb(0xA9AFB2), stuff: .metal, shine: 0.3), dusk = Mat(color: rgb(0x3E4A5C), stuff: .metal, shine: 0.35)

    /// A disc round z.
    static func disc(_ m: Model, _ p: V, _ r: Float, _ high: Float, _ mat: Mat, r e: Float = 0.02) { m.lathe(p, [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, high), SIMD2(0, high)], mat, r: e) }
    /// The clan's rag on a pole.
    static func rag(_ m: Model, _ p: V, _ high: Float, _ foe: Bool) {
        Defences.log(m, p, p + V(0, 0, high), 0.045)
        m.put(p + V(0, 0, high - 0.1), z: -45) { m.slab(V(0.25, 0, 0), [SIMD2(-0.24, 0.06), SIMD2(0.32, 0.0), SIMD2(0.16, -0.14), SIMD2(0.32, -0.3), SIMD2(-0.24, -0.34)], 0.022, Kit.cloth(foe)) }
    }
    /// The lantern at the near corner.
    static func light(_ m: Model, _ p: V = V(1.82, 1.82, 0)) { m.rod(p, p + V(0, 0, 0.36), 0.045, 0.038, Kit.oak); Kit.lantern(m, p + V(0, 0, 0.44), 1.15) }
    /// Two cloths on the foot of an engine.
    static func cloths(_ m: Model, _ c: V, _ z: Float, _ y: Float, _ t: Int, _ foe: Bool, s: Float = 0.58) { for k in [0, 1] as [Float] { m.put(c + V(0, 0, z), z: k * -90) { Defences.banner(m, y, foe, rim: Modern.trim(t), s: s) } } }
    /// Bricks on the foot of the third step: the same work as `Modern.foot`, in red.
    static let brick = Mat(color: rgb(0xC8694A), stuff: .stone)
    static func foot(_ m: Model, _ c: V, _ t: Int, _ high: Float, _ r: Float = 0.78) {
        if t != 2 { Modern.foot(m, c, t, high, r); return }
        Defences.drum(m, c, r + 0.05, 0.14, rows: 1, across: 14, Kit.tone(Kit.stone, 0.9), deep: 0.12); Defences.drum(m, c + V(0, 0, 0.12), r, high - 0.16, rows: 3, across: 15, brick)
        disc(m, c + V(0, 0, high - 0.07), r + 0.01, 0.06, Kit.stone); m.ring(c + V(0, 0, high - 0.01), r - 0.03, 0.04, brass)
    }

    // MARK: Guns against what flies

    /// A standing round as tall as a child.
    static func shell(_ m: Model, _ p: V, _ r: Float, _ high: Float, _ tip: Mat) {
        m.lathe(p, [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, high * 0.58), SIMD2(r * 0.8, high * 0.64), SIMD2(0, high * 0.64)], brass, r: 0.01); m.ring(p + V(0, 0, 0.02), r, 0.016, brass)
        m.lathe(p + V(0, 0, high * 0.62), [SIMD2(0, 0), SIMD2(r * 0.78, 0), SIMD2(r * 0.7, high * 0.14), SIMD2(r * 0.42, high * 0.28), SIMD2(0, high * 0.38)], tip, r: 0.01)
    }
    /// A long barrel from a to b: thick where it is loaded, thin in the middle, with a wide cone at its mouth.
    static func gun(_ m: Model, _ a: V, _ b: V, _ r: Float, _ mat: Mat, _ sleeve: Mat, _ trim: Mat) {
        Defences.along(m, a, b) { l in
            m.lathe(.zero, [SIMD2(0, 0), SIMD2(r * 1.7, 0), SIMD2(r * 1.7, l * 0.3), SIMD2(r * 1.25, l * 0.36), SIMD2(0, l * 0.36)], sleeve, r: 0.012)
            m.lathe(V(0, 0, l * 0.3), [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r * 0.9, l * 0.7 - r * 4), SIMD2(r * 1.9, l * 0.7), SIMD2(r * 1.35, l * 0.7), SIMD2(r * 0.6, l * 0.7 - r * 2.6), SIMD2(0, l * 0.7 - r * 2.6)], mat, r: 0.01)
            disc(m, V(0, 0, l - r * 2.4), r * 0.95, 0.01, soot, r: 0.004)
            for z in [0.05, 0.29] as [Float] { m.ring(V(0, 0, l * z), r * 1.7, r * 0.3, trim) }; m.ring(V(0, 0, l - r * 4), r, r * 0.34, trim); m.ring(V(0, 0, l), r * 1.65, r * 0.3, trim)
        }
    }
    static func flak(_ t: Int, _ foe: Bool) -> Model {
        let m = Model(), c = V(1, 1, 0), own = Modern.clan(foe), tip = own
        Kit.yard(m, 2)
        switch t {
        case 0:
            // Two stove pipes in a wooden cradle that turns on a cart wheel
            Modern.bags(m, c, 0.82, 130, 285, rows: 2)
            disc(m, c, 0.2, 0.16, Kit.oak); m.ring(c + V(0, 0, 0.16), 0.6, 0.06, Kit.wood); m.ring(c + V(0, 0, 0.18), 0.655, 0.03, scrap)
            for k in 0..<5 { m.box(c + V(-0.46 + Float(k) * 0.23, 0, 0.18), V(0.108, [0.38, 0.56, 0.6, 0.56, 0.38][k], 0.035), Kit.tone(Kit.pale, m.luck.any(0.82, 1.05)), r: 0.02) }
            m.put(c + V(0, 0, 0.2), z: 96) {
                for y in [-0.42, 0.42] as [Float] { Defences.log(m, V(0.34, y, 0), V(0.02, y, 0.92), 0.06, Kit.wood); Defences.log(m, V(-0.36, y, 0), V(-0.02, y, 0.92), 0.06, Kit.wood); for k in 0..<3 { m.put(V(0, y, 0.8), x: 90) { m.ring(V(0, 0, Float(k - 1) * 0.05), 0.11, 0.028, Kit.rope) } } }
                m.rod(V(0, -0.52, 0.86), V(0, 0.52, 0.86), 0.055, nil, scrap)
                m.put(V(0, 0, 0.86), y: -58) {
                    m.box(V(-0.06, 0, 0), V(0.42, 0.33, 0.1), Kit.wood, r: 0.04); for x in [-0.36, 0.24] as [Float] { m.box(V(x, 0, 0), V(0.05, 0.35, 0.12), rust, r: 0.03) }
                    for y in [-0.17, 0.17] as [Float] { gun(m, V(-0.5, y, 0.12), V(1.55, y * 1.15, 0.12), 0.08, scrap, Kit.tone(scrap, 1.25), rust); for x in [0.34, 0.4, 0.46] as [Float] { m.put(V(x, y, 0.12), y: 90) { m.ring(.zero, 0.115, 0.026, Kit.rope) } } }
                    m.box(V(0.86, 0, 0.12), V(0.05, 0.27, 0.045), Kit.pale, r: 0.02)
                }
                // The crank that lifts them
                m.put(V(0, -0.56, 0.86), x: 90) { m.ring(.zero, 0.17, 0.03, Kit.pale); for k in 0..<2 { m.put(.zero, z: Float(k) * 90 + 20) { m.rod(V(-0.17, 0, 0), V(0.17, 0, 0), 0.024, nil, Kit.pale) } } }
            }
            m.box(V(1.68, 0.62, 0.14), V(0.2, 0.26, 0.12), Kit.wood, r: 0.03); for e in [-1, 1] as [Float] { m.box(V(1.68, 0.62 + e * 0.2, 0.14), V(0.22, 0.03, 0.135), rust, r: 0.015) }
            for (x, y) in [(1.6, 0.48), (1.77, 0.53), (1.6, 0.7), (1.77, 0.76)] as [(Float, Float)] { shell(m, V(x, y, 0.16), 0.068, 0.44, tip) }
            rag(m, V(0.3, 0.3, 0), 1.8, foe)
        default:
            let high: Float = [0, 0.34, 0.5, 0.56][t], mat = [scrap, Kit.iron, Modern.red, Modern.blue][t], trim = Modern.trim(t), pitch: Float = [0, 56, 58, 60][t], z: Float = [0, 0.66, 0.76, 0.8][t], w: Float = [0, 0.36, 0.42, 0.44][t]
            foot(m, c, t, high, 0.74); if t > 1 { cloths(m, c, high - 0.05, 0.76, t, foe, s: 0.56) }
            m.put(c + V(0, 0, high), z: 98) {
                Modern.fork(m, t == 1 ? 0.5 : 0.6, w, z, mat, trim); if t == 3 { m.ring(V(0, 0, 0.14), 0.5, 0.03, Modern.spark) }
                m.put(V(0, 0, z), y: -pitch) {
                    m.box(V(-0.08, 0, 0), V(0.34, w - 0.07, t == 1 ? 0.15 : 0.24), mat, r: 0.06)
                    if t == 1 {
                        for y in [-0.16, 0.16] as [Float] { gun(m, V(-0.3, y, 0.02), V(1.6, y, 0.02), 0.078, steel, Kit.tone(mat, 1.25), trim) }
                        m.box(V(0.72, 0, 0.02), V(0.05, 0.25, 0.05), trim, r: 0.02)
                        for y in [-0.15, 0.15] as [Float] { m.put(V(-0.06, y, 0.16)) { m.box(.zero, V(0.13, 0.09, 0.13), own, r: 0.03); for k in 0..<3 { m.rod(V(-0.08 + Float(k) * 0.08, 0, 0.12), V(-0.08 + Float(k) * 0.08, 0, 0.24), 0.036, 0.014, brass) } } }
                    } else {
                        for y in [-1, 1] as [Float] { for q in [-1, 1] as [Float] { gun(m, V(0, y * 0.2, q * 0.135), V(t == 2 ? 1.62 : 1.72, y * 0.24, q * 0.16), 0.068, t == 2 ? steel : cream, t == 2 ? dusk : Kit.tone(mat, 0.85), trim) } }
                        m.box(V(0.28, 0, 0), V(0.05, 0.37, 0.27), trim, r: 0.03)
                        // Rounds lie in drums on both sides
                        for e in [-1, 1] as [Float] { m.put(V(-0.1, e * (w + 0.17), 0.08), x: 90) { disc(m, V(0, 0, -0.1), 0.23, 0.2, own, r: 0.03); for q in [-0.1, 0.1] as [Float] { m.ring(V(0, 0, q), 0.22, 0.03, trim) }; m.ball(V(0, 0, -e * 0.11), 0.08, t == 2 ? brass : Modern.spark) } }
                        if t == 3 { m.box(V(0.06, 0, 0.3), V(0.18, 0.12, 0.08), cream, r: 0.05); m.ball(V(0.25, 0, 0.3), V(0.03, 0.08, 0.055), Modern.spark) }
                    }
                }
                // The gunner's seat and the ring he looks through
                if t < 3 { m.rod(V(0.1, 0, 0.1), V(-0.5, 0, 0.2), 0.045, nil, mat); m.box(V(-0.52, 0, 0.26), V(0.13, 0.15, 0.04), Kit.oak, r: 0.03); m.box(V(-0.64, 0, 0.4), V(0.035, 0.14, 0.14), Kit.oak, r: 0.03) }
            }
            for (x, y) in [(1.62, 0.2), (1.8, 0.24), (1.64, 0.38), (1.81, 0.42)] as [(Float, Float)] { shell(m, V(x, y, 0.1), 0.072, 0.5, tip) }
            m.box(V(1.72, 0.31, 0.08), V(0.2, 0.22, 0.08), t == 1 ? Kit.wood : Kit.tone(mat, 0.9), r: 0.03)
            for (x, y) in [(0.16, 1.7), (0.26, 1.84)] as [(Float, Float)] { shell(m, V(x, y, 0.03), 0.072, 0.5, tip) }
            light(m)
            if t == 3 { m.lamps.append(Lamp(at: c + V(0.55, 0.55, 1.1), color: V(0.6, 1.6, 2.2), reach: 1)) }
        }
        return m
    }

    // MARK: Great rockets

    /// A rocket that stands along z, with bands and a coloured nose.
    static func dart(_ m: Model, _ p: V, _ l: Float, _ r: Float, _ nose: Mat, _ body: Mat = cream, fins: Bool = true) { m.put(p, y: -90) { Modern.rocket(m, .zero, l, r, nose, body, fins: fins) } }

    static func missiles(_ t: Int, _ foe: Bool) -> Model {
        let m = Model(), c = V(1, 1, 0), own = Modern.clan(foe), sun = Mat(color: rgb(0xFFB92E), stuff: .gloss, shine: 0.4)
        Kit.yard(m, 2)
        switch t {
        case 0:
            // A great crate that leans on a prop, and three rockets in its straw
            for (a, b) in [(V(0.42, 0.34, 0.07), V(0.42, 1.74, 0.07)), (V(1.5, 0.34, 0.07), V(1.5, 1.74, 0.07))] { Defences.log(m, a, b, 0.075) }
            for k in 0..<5 { m.box(V(0.96, 0.44 + Float(k) * 0.29, 0.16), V(0.68, 0.135, 0.035), Kit.tone(Kit.pale, m.luck.any(0.8, 1.02)), r: 0.02) }
            m.put(V(0.96, 0.78, 0.22), z: 90) {
                for y in [-0.44, 0.44] as [Float] { Defences.log(m, V(-0.28, y * 1.2, 0), V(-0.3, y * 1.1, 0.95), 0.065, Kit.wood) }
                Defences.log(m, V(-0.32, -0.62, 0.9), V(-0.32, 0.62, 0.9), 0.06, Kit.wood)
                m.put(V(0.28, 0, 0.06), y: -28) {
                    for y in [-0.56, 0.56] as [Float] { for k in 0..<3 { m.box(V(0.02, y, 0.16 + Float(k) * 0.3), V(0.25, 0.035, 0.135), Kit.tone(Kit.wood, m.luck.any(0.85, 1.1)), r: 0.02) } }
                    for x in [-0.25, 0.29] as [Float] { for k in 0..<3 { m.box(V(x, 0, 0.16 + Float(k) * 0.3), V(0.035, 0.58, 0.135), Kit.tone(Kit.wood, m.luck.any(0.85, 1.1)), r: 0.02) } }
                    for y in [-0.56, 0.56] as [Float] { for x in [-0.26, 0.3] as [Float] { m.box(V(x, y, 0.46), V(0.055, 0.055, 0.5), rust, r: 0.025) } }
                    m.box(V(0.02, 0, 0.84), V(0.22, 0.52, 0.04), Kit.straw, r: 0.03, rough: 0.03)
                    for (k, y) in [-0.36, 0, 0.36].enumerated() as EnumeratedSequence<[Float]> { dart(m, V(0.02, y, 0.3), 1.6 + (k == 1 ? 0.16 : 0), 0.165, k == 1 ? sun : own, fins: false); m.ring(V(0.02, y, 0.98), 0.17, 0.028, Kit.rope) }
                    m.put(V(0.34, 0, 0.46), z: -90) { m.slab(.zero, [SIMD2(-0.2, 0.2), SIMD2(0.2, 0.2), SIMD2(0.2, -0.14), SIMD2(0, -0.26), SIMD2(-0.2, -0.14)], 0.025, Kit.cloth(foe)); m.ball(V(0, 0.03, 0), V(0.08, 0.03, 0.08), Kit.straw) }
                }
            }
            // One more waits on the ground
            m.put(V(1.8, 1.5, 0.15), z: -98) { Modern.rocket(m, .zero, 0.95, 0.12, sun) }
            rag(m, V(0.2, 1.0, 0), 1.75, foe)
        case 1:
            foot(m, c, t, 0.34)
            m.put(c + V(0, 0, 0.34), z: 94) {
                Modern.fork(m, 0.56, 0.54, 0.6, Kit.iron, brass)
                m.put(V(0, 0, 0.64), y: -52) { launcher(m, 0.44, 0.44, 0.62, Kit.iron, brass, [0.215], [0.215], 0.17, own, sun) }
            }
            light(m)
        case 2:
            foot(m, c, t, 0.46); cloths(m, c, 0.42, 0.79, t, foe, s: 0.52)
            m.put(c + V(0, 0, 0.46), z: 94) {
                Modern.fork(m, 0.62, 0.68, 0.66, Modern.red, brass)
                m.put(V(0, 0, 0.72), y: -50) { launcher(m, 0.58, 0.44, 0.66, Modern.red, brass, [0, 0.37], [0.2], 0.155, own, sun); m.box(V(0.0, 0, 0.47), V(0.34, 0.2, 0.03), cream, r: 0.02) }
            }
            light(m)
        default:
            foot(m, c, t, 0.5); cloths(m, c, 0.46, 0.79, t, foe, s: 0.56)
            m.put(c + V(0, 0, 0.5), z: 94) {
                disc(m, .zero, 0.62, 0.1, Modern.blue, r: 0.03); m.ring(V(0, 0, 0.1), 0.62, 0.035, Kit.gold); m.ring(V(0, 0, 0.13), 0.44, 0.03, Modern.spark)
                // The neck, with the eye that finds the target
                m.lathe(V(0, 0, 0.1), [SIMD2(0, 0), SIMD2(0.3, 0), SIMD2(0.2, 0.2), SIMD2(0.19, 0.8), SIMD2(0, 0.8)], cream, r: 0.03); m.ball(V(0, 0, 1.02), 0.25, Modern.blue); m.ring(V(0, 0, 0.9), 0.2, 0.035, Kit.gold)
                m.put(V(0, 0, 1.04), y: -50) { m.rod(V(0, -0.74, 0), V(0, 0.74, 0), 0.09, nil, Kit.gold)
                    for e in [-1, 1] as [Float] { m.put(V(0, e * 0.52, 0)) { launcher(m, 0.3, 0.52, 0.66, Modern.blue, Kit.gold, [0.0], [0, 0.32], 0.135, own, sun, rim: cream) } }
                }
                m.rod(V(-0.02, 0, 1.2), V(-0.02, 0, 1.66), 0.035, 0.02, Kit.gold); m.ball(V(-0.02, 0, 1.7), 0.07, Modern.spark)
            }
            m.lamps.append(Lamp(at: c + V(0.7, 0.7, 1.1), color: V(0.5, 1.4, 1.9), reach: 1)); light(m)
        }
        return m
    }
    /// A launcher along x, with a hole for each rocket; `ys` and `zs`: how far the holes stand from the middle, to both sides.
    static func launcher(_ m: Model, _ y: Float, _ z: Float, _ long: Float, _ mat: Mat, _ trim: Mat, _ ys: [Float], _ zs: [Float], _ r: Float, _ own: Mat, _ other: Mat, rim: Mat? = nil) {
        m.box(.zero, V(long, y, z), mat, r: 0.06)
        for x in [-long * 0.72, long * 0.5] { m.box(V(x, 0, 0), V(0.05, y + 0.03, z + 0.03), trim, r: 0.03) }
        m.box(V(long * 0.98, 0, 0), V(0.05, y + 0.025, z + 0.025), rim ?? Kit.tone(mat, 1.2), r: 0.03)
        for e in [-1, 1] as [Float] { for x in [-0.3, 0.05, 0.3] as [Float] { m.ball(V(x * long * 1.2, e * y, z * 0.75), 0.03, trim); m.ball(V(x * long * 1.2, e * y, -z * 0.75), 0.03, trim) } }
        var k = 0
        for a in ys { for p in a == 0 ? [0] : [-a, a] { for b in zs { for q in b == 0 ? [0] : [-b, b] {
            m.put(V(long, p, q), y: 90) { disc(m, V(0, 0, 0.045), r * 1.16, 0.012, soot, r: 0.005); m.ring(V(0, 0, 0.055), r * 1.18, 0.026, trim) }
            Modern.rocket(m, V(long - r * 2.4, p, q), r * 6.2, r * 0.94, k % 2 == 0 ? own : other, fins: false)
            k += 1
        } } ; k += 1 } }
    }

    // MARK: Eyes for the sky

    /// A bowl that looks along z, with its feeler on three arms; `ribs` shows how it is built.
    static func dish(_ m: Model, _ r: Float, _ mat: Mat, _ rim: Mat, _ eye: Mat, ribs: Int, _ rib: Mat, deep: Float = 0.5) {
        func h(_ x: Float) -> Float { deep * r * x * x }
        let n = 7, inside = (0...n).map { SIMD2(r * Float($0) / Float(n), h(Float($0) / Float(n))) }
        m.lathe(.zero, inside + inside.reversed().map { $0 - SIMD2(0, 0.045) }, mat, r: 0.012)
        m.ring(V(0, 0, h(1)), r, 0.04, rim)
        for k in 0..<ribs { m.put(.zero, z: Float(k) * 360 / Float(ribs)) { for j in 1..<n { let a = Float(j) / Float(n), b = Float(j + 1) / Float(n); m.rod(V(a * r, 0, h(a) + 0.012), V(b * r, 0, h(b) + 0.012), 0.018, nil, rib) } } }
        for q in [0.36, 0.7] as [Float] where ribs > 0 { m.ring(V(0, 0, h(q) + 0.012), q * r, 0.016, rib) }
        m.ball(V(0, 0, 0.02), V(r * 0.16, r * 0.16, 0.05), rim)
        for k in 0..<3 { let a = (Float(k) * 120 + 30) * .pi / 180; m.rod(V(cos(a) * r * 0.72, sin(a) * r * 0.72, h(0.72)), V(0, 0, r * 0.95), 0.022, nil, rim) }
        m.lathe(V(0, 0, r * 0.84), [SIMD2(0, 0), SIMD2(0.05, 0), SIMD2(0.09, 0.1), SIMD2(0, 0.1)], rim, r: 0.015); m.ball(V(0, 0, r * 0.84 + 0.13), 0.075, eye)
    }
    /// A lit window with its frame, on the +y side of where you are.
    static func window(_ m: Model, _ p: V, _ w: Float, _ h: Float, _ frame: Mat) { m.box(p, V(w + 0.035, 0.03, h + 0.035), frame, r: 0.015); m.box(p + V(0, 0.02, 0), V(w, 0.025, h), Kit.lamp, r: 0.01); m.box(p + V(0, 0.035, 0), V(0.014, 0.02, h), frame, r: 0.008); m.box(p + V(0, 0.035, 0), V(w, 0.02, 0.014), frame, r: 0.008) }
    static func door(_ m: Model, _ p: V, _ w: Float, _ h: Float, _ mat: Mat, _ frame: Mat) { m.box(p + V(0, 0, h / 2), V(w + 0.05, 0.035, h / 2 + 0.05), frame, r: 0.02); for k in 0..<3 { m.box(p + V((Float(k) - 1) * w * 0.66, 0.025, h / 2), V(w * 0.32, 0.03, h / 2), Kit.tone(mat, m.luck.any(0.88, 1.08)), r: 0.015) }; m.ball(p + V(w * 0.6, 0.07, h * 0.5), 0.028, brass) }

    static func radar(_ t: Int, _ foe: Bool) -> Model {
        let m = Model(), own = Modern.clan(foe)
        Kit.yard(m, 2)
        switch t {
        case 0:
            // A bowl of patched tin on a platform of logs, and the crank that turns it
            let c = V(0.95, 0.95, 0)
            for s in 0..<4 { m.put(c, z: Float(s) * 90) { let a = V(0.62, 0.62, 0), b = V(0.4, 0.4, 0.96); Defences.log(m, a, b, 0.085); Defences.lash(m, a, b, 0.86, 0.085); Defences.log(m, V(-0.58, 0.58, 0.16), V(0.45, 0.45, 0.8), 0.045, Kit.wood) } }
            for k in 0..<5 { m.box(c + V(-0.48 + Float(k) * 0.24, 0, 1.0), V(0.112, 0.6, 0.04), Kit.tone(Kit.pale, m.luck.any(0.82, 1.06)), r: 0.02) }
            Defences.log(m, c + V(0, 0, 1), c + V(0, 0, 1.62), 0.09, Kit.wood); m.ring(c + V(0, 0, 1.1), 0.17, 0.045, scrap); m.ring(c + V(0, 0, 1.5), 0.1, 0.03, Kit.rope)
            m.put(c + V(0, 0, 1.82), z: 84) { m.ball(.zero, 0.13, rust); m.put(V(0.1, 0, 0), y: 62) {
                dish(m, 0.68, tin, Kit.wood, Kit.lamp, ribs: 8, Kit.tone(Kit.pale, 0.9), deep: 0.54)
                m.put(V(0.28, -0.2, 0.075), z: 20, y: -20) { m.box(.zero, V(0.13, 0.11, 0.012), rust, r: 0.01) }; m.put(V(-0.05, 0.42, 0.13), z: -14, x: 34) { m.box(.zero, V(0.14, 0.1, 0.012), Kit.tone(scrap, 1.3), r: 0.01) }
            } }
            // Ladder and message drum
            for x in [0.74, 1.02] as [Float] { m.rod(V(x, 1.9, 0), V(x, 1.5, 1.14), 0.034, nil, Kit.pale) }; for k in 1..<5 { let f = Float(k) / 5; m.rod(V(0.7, 1.9 - 0.4 * f, 1.14 * f), V(1.06, 1.9 - 0.4 * f, 1.14 * f), 0.028, nil, Kit.pale) }
            m.put(V(1.68, 1.5, 0.03)) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.14, 0), SIMD2(0.18, 0.3), SIMD2(0, 0.3)], Kit.cloth(foe), r: 0.02); disc(m, V(0, 0, 0.3), 0.18, 0.02, Mat(color: rgb(0xF0DDB4), stuff: .cloth)); m.ring(V(0, 0, 0.3), 0.18, 0.026, Kit.oak); m.ring(V(0, 0, 0.03), 0.145, 0.026, Kit.oak) }
            m.put(c + V(0, 0, 1.0), z: -90) { Defences.banner(m, 0.62, foe, rim: nil, s: 0.8) }
            m.lamps.append(Lamp(at: c + V(0.5, 0.6, 2), color: V(1.8, 1, 0.3), reach: 0.8))
        case 1:
            // A field stone hut with a flat roof
            let c = V(0.92, 0.92, 0)
            Kit.block(m, c, 0.62, 0.92, rows: 4, across: 4, Defences.field); m.box(c + V(0, 0, 0.96), V(0.74, 0.74, 0.06), Kit.wood, r: 0.03); m.box(c + V(0, 0, 1.03), V(0.66, 0.66, 0.03), Kit.pale, r: 0.02)
            door(m, c + V(0.22, 0.66, 0.02), 0.17, 0.56, Kit.wood, Kit.oak); window(m, c + V(-0.3, 0.67, 0.5), 0.13, 0.14, Kit.oak)
            m.put(c, z: -90) { window(m, V(0.28, 0.67, 0.52), 0.13, 0.14, Kit.oak); m.put(V(-0.2, 0, 0.86)) { Defences.banner(m, 0.7, foe, rim: Kit.iron, s: 0.85) } }
            m.lathe(c + V(0, 0, 1.05), [SIMD2(0, 0), SIMD2(0.34, 0), SIMD2(0.14, 0.14), SIMD2(0.11, 0.56), SIMD2(0, 0.56)], Kit.iron, r: 0.02); m.ring(c + V(0, 0, 1.09), 0.33, 0.03, brass)
            m.put(c + V(0, 0, 1.78), z: 84) { m.ball(.zero, 0.15, Kit.iron); m.box(V(-0.2, 0, 0), V(0.16, 0.11, 0.11), Kit.iron, r: 0.03); m.put(V(0.1, 0, 0), y: 60) { dish(m, 0.76, steel, brass, Modern.ember, ribs: 10, Kit.iron) } }
            light(m)
        case 2:
            // A brick house with a red dish as wide as its roof
            let c = V(0.95, 0.95, 0)
            m.box(c + V(0, 0, 0.07), V(0.84, 0.84, 0.08), Kit.stone, r: 0.03, rough: 0.008); Kit.block(m, c + V(0, 0, 0.12), 0.68, 0.96, rows: 6, across: 5, brick, out: 0.015)
            for s in 0..<4 { m.put(c, z: Float(s) * 90) { m.box(V(0.67, 0.67, 0.6), V(0.09, 0.09, 0.5), Kit.stone, r: 0.03) } }
            m.box(c + V(0, 0, 1.12), V(0.8, 0.8, 0.06), Kit.stone, r: 0.03); m.box(c + V(0, 0, 1.19), V(0.68, 0.68, 0.03), Kit.tone(Modern.red, 0.9), r: 0.02)
            door(m, c + V(0.24, 0.71, 0.1), 0.17, 0.56, Kit.oak, Kit.stone); window(m, c + V(-0.28, 0.72, 0.66), 0.15, 0.16, Kit.stone)
            m.put(c, z: -90) { window(m, V(0.3, 0.72, 0.66), 0.15, 0.16, Kit.stone); m.put(V(-0.2, 0, 1.02)) { Defences.banner(m, 0.74, foe, rim: brass, s: 0.9) } }
            m.lathe(c + V(0, 0, 1.2), [SIMD2(0, 0), SIMD2(0.4, 0), SIMD2(0.36, 0.1), SIMD2(0.15, 0.18), SIMD2(0.13, 0.66), SIMD2(0, 0.66)], Modern.red, r: 0.02); m.ring(c + V(0, 0, 1.24), 0.4, 0.035, brass)
            m.put(c + V(0, 0, 2.0), z: 82) {
                for e in [-1, 1] as [Float] { m.box(V(-0.2, e * 0.17, -0.04), V(0.14, 0.04, 0.14), Modern.red, r: 0.03); m.ball(V(-0.24, e * 0.21, -0.04), 0.07, brass) }; m.box(V(-0.4, 0, 0), V(0.16, 0.14, 0.13), dusk, r: 0.04)
                m.put(V(0.1, 0, 0), y: 58) { dish(m, 0.88, cream, Modern.red, Modern.ember, ribs: 12, Modern.red) }
            }
            m.rod(V(0.42, 1.5, 1.2), V(0.42, 1.5, 1.86), 0.026, 0.016, brass); for k in 0..<3 { m.rod(V(0.3 + Float(k) * 0.03, 1.5, 1.5 + Float(k) * 0.12), V(0.54 - Float(k) * 0.03, 1.5, 1.5 + Float(k) * 0.12), 0.018, nil, brass) }
            light(m)
        default:
            // A white round house with a band of light, and a great bowl with a golden rim
            let c = V(0.95, 0.95, 0)
            disc(m, c, 0.86, 0.14, Defences.white, r: 0.03); m.ring(c + V(0, 0, 0.13), 0.84, 0.035, Kit.gold)
            m.lathe(c + V(0, 0, 0.14), [SIMD2(0, 0), SIMD2(0.72, 0), SIMD2(0.7, 0.4), SIMD2(0.66, 0.92), SIMD2(0, 0.92)], cream, r: 0.03)
            m.lathe(c + V(0, 0, 0.66), [SIMD2(0, 0), SIMD2(0.7, 0), SIMD2(0.685, 0.22), SIMD2(0, 0.22)], Kit.lamp, r: 0.01); for z in [0.64, 0.9] as [Float] { m.ring(c + V(0, 0, z), 0.705, 0.03, Kit.gold) }
            for k in 0..<14 { m.put(c, z: Float(k) * 360 / 14 + 5) { m.box(V(0.695, 0, 0.77), V(0.025, 0.03, 0.12), Modern.blue, r: 0.012) } }
            m.lathe(c + V(0, 0, 1.05), [SIMD2(0, 0), SIMD2(0.78, 0), SIMD2(0.74, 0.1), SIMD2(0.4, 0.22), SIMD2(0, 0.24)], Modern.blue, r: 0.03); m.ring(c + V(0, 0, 1.07), 0.78, 0.035, Kit.gold)
            m.put(c, z: 8) { m.box(V(0, 0.72, 0.36), V(0.19, 0.06, 0.26), Modern.blue, r: 0.04); m.box(V(0, 0.77, 0.34), V(0.13, 0.03, 0.2), own, r: 0.03) }
            m.put(c, z: -82) { m.put(V(0, 0, 0.6)) { Defences.banner(m, 0.74, foe, rim: Kit.gold, s: 0.58) } }
            m.lathe(c + V(0, 0, 1.25), [SIMD2(0, 0), SIMD2(0.3, 0), SIMD2(0.18, 0.12), SIMD2(0.16, 0.6), SIMD2(0, 0.6)], cream, r: 0.03); m.ring(c + V(0, 0, 1.42), 0.18, 0.03, Modern.spark); m.ring(c + V(0, 0, 1.28), 0.3, 0.03, Kit.gold)
            m.put(c + V(0, 0, 2.04), z: 82) {
                for e in [-1, 1] as [Float] { m.put(V(-0.06, e * 0.22, 0), x: 90) { disc(m, V(0, 0, -0.05), 0.2, 0.1, Modern.blue, r: 0.02); m.ring(.zero, 0.19, 0.035, Kit.gold) } }; m.ball(V(-0.22, 0, 0), V(0.3, 0.19, 0.19), Modern.blue)
                m.put(V(0.12, 0, 0), y: 58) { dish(m, 0.96, cream, Kit.gold, Modern.spark, ribs: 0, Kit.gold); m.ring(V(0, 0, 0.5 * 0.96 * 0.36 + 0.012), 0.576, 0.02, own); m.ring(V(0, 0, 0.5 * 0.96 * 0.09 + 0.012), 0.288, 0.02, own) }
            }
            m.lamps.append(Lamp(at: c + V(0.6, 0.6, 2.4), color: V(0.6, 1.6, 2.2), reach: 1)); light(m)
        }
        return m
    }
}
