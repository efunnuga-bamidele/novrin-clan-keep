import simd

/// Engines of the new age: guns, rockets, sparks and the works that build robots.
enum Modern {
    static var all: [Look] {
        func both(_ kind: String, _ n: Int, up: Int, _ work: @escaping (Int, Bool) -> Model) -> [Look] { (0..<4).flatMap { t in [false, true].map { foe in Look("\(kind)\(t)\(foe ? ".foe" : "")", squares: n, up: up) { work(t, foe) } } } }
        return both("gunpost", 2, up: 100, gunpost) + both("rockets", 2, up: 100, rockets) + both("shock", 2, up: 140, shock) + both("works", 3, up: 130, works)
    }

    // Scrap and wood, riveted iron, red paint, pale blue steel
    static let scrap = Mat(color: rgb(0x6F6A68), stuff: .metal, shine: 0.25), rust = Mat(color: rgb(0xB5673C), stuff: .metal, shine: 0.2), red = Mat(color: rgb(0xD9573A), stuff: .metal, shine: 0.4), blue = Mat(color: rgb(0x62A6E2), stuff: .metal, shine: 0.45)
    static let steel = Mat(color: rgb(0x77818D), stuff: .metal, shine: 0.45), cream = Mat(color: rgb(0xF4E7CB), stuff: .gloss, shine: 0.35), sand = Mat(color: rgb(0xD9B77E), stuff: .cloth, shine: 0.05), soot = Mat(color: rgb(0x2E2A2C), stuff: .plain, shine: 0.05)
    static let spark = Defences.fire(0x8FE6FF), ember = Defences.fire(0xFF8A2A), brass = Defences.brass
    static func paint(_ t: Int) -> Mat { [scrap, Kit.iron, red, blue][t] }
    static func trim(_ t: Int) -> Mat { [Kit.rope, brass, brass, Kit.gold][t] }
    static func clan(_ foe: Bool) -> Mat { var m = Kit.cloth(foe); m.stuff = .metal; m.shine = 0.35; return m }

    static func rivets(_ m: Model, _ a: V, _ b: V, _ n: Int, _ r: Float = 0.026, _ mat: Mat = brass) { for k in 0..<n { m.ball(a + (b - a) * (n > 1 ? Float(k) / Float(n - 1) : 0.5), r, mat) } }
    /// A filled sack with its tied end.
    static func bag(_ m: Model, _ p: V, _ turn: Float, _ s: Float = 1) {
        let k = Kit.tone(sand, m.luck.any(0.86, 1.08))
        m.put(p, z: turn + m.luck.any(-5, 5), scale: s) { m.melt(0.05, rough: 0.008) { m.box(.zero, V(0.19, 0.115, 0.08), k, r: 0.075); m.ball(V(0.2, 0, 0.01), V(0.035, 0.05, 0.035), Kit.tone(k, 0.9)) } }
    }
    /// Rows of sacks on a part of a circle, in degrees.
    static func bags(_ m: Model, _ c: V, _ r: Float, _ from: Float, _ to: Float, rows: Int) {
        for i in 0..<rows {
            let inset = Float(i) * 10, n = max(1, Int(((to - from - inset * 2) * .pi / 180 * r / 0.37).rounded()))
            for k in 0..<n { let a = from + inset + (Float(k) + 0.5) * (to - from - inset * 2) / Float(n), q = r - Float(i) * 0.025; bag(m, c + V(cos(a * .pi / 180) * q, sin(a * .pi / 180) * q, 0.1 + Float(i) * 0.135), a + 90) }
        }
    }
    /// A hollow pipe with hoops and a wide mouth.
    static func pipe(_ m: Model, _ a: V, _ b: V, _ r: Float, _ mat: Mat, hoops: Int = 0, _ hoop: Mat = brass, mouth: Float = 1.3) {
        Defences.along(m, a, b) { l in
            m.lathe(.zero, [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, l - r * 1.5), SIMD2(r * mouth, l - r * 0.9), SIMD2(r * mouth, l), SIMD2(r * 0.62, l), SIMD2(r * 0.62, l - r), SIMD2(0, l - r)], mat, r: 0.012)
            m.lathe(V(0, 0, l - r * 0.95), [SIMD2(0, 0), SIMD2(r * 0.6, 0), SIMD2(r * 0.6, 0.01), SIMD2(0, 0.01)], soot, r: 0.004)
            for k in 0..<hoops { m.ring(V(0, 0, l * (Float(k) + 0.6) / Float(hoops + 1)), r, r * 0.24, hoop) }
        }
    }
    /// A belt of brass rounds that hangs between two places; the rounds lie along x.
    static func belt(_ m: Model, _ a: V, _ b: V, sag: Float, _ n: Int) {
        for k in 0..<n { let f = Float(k) / Float(n - 1), p = a + (b - a) * f - V(0, 0, sag * sin(f * .pi)); m.rod(p - V(0.085, 0, 0), p + V(0.05, 0, 0), 0.036, nil, brass); m.rod(p + V(0.05, 0, 0), p + V(0.125, 0, 0), 0.03, 0.01, Defences.copper) }
    }
    /// A box of rounds with a stripe in the clan's colour.
    static func ammo(_ m: Model, _ p: V, _ half: V, _ t: Int, _ foe: Bool) {
        m.box(p, half, t == 0 ? Kit.wood : Kit.tone(paint(t), 0.85), r: 0.03); m.box(p + V(0, 0, half.z * 0.1), V(half.x * 1.03, half.y * 1.03, half.z * 0.24), t == 0 ? Kit.cloth(foe) : clan(foe), r: 0.01)
        for x in [-1, 1] as [Float] { m.box(p + V(x * half.x * 0.8, 0, 0), V(0.025, half.y * 1.08, half.z * 1.05), t == 0 ? scrap : trim(t), r: 0.012) }
        for k in 0..<4 { m.rod(p + V((Float(k) - 1.5) * half.x * 0.42, 0, half.z * 0.6), p + V((Float(k) - 1.5) * half.x * 0.42, 0, half.z + 0.06), 0.04, 0.018, brass) }
    }
    /// The round foot of an engine: nothing, field stone, dressed stone, pale stone with gold.
    static func foot(_ m: Model, _ c: V, _ t: Int, _ high: Float, _ r: Float = 0.8) {
        let low: Float = 0.16
        Defences.drum(m, c, r + 0.05, low, rows: 1, across: 14, Kit.tone(Defences.stones(t), 0.85), deep: 0.12); Defences.drum(m, c + V(0, 0, low - 0.02), r, high - low, rows: t == 1 ? 1 : 2, across: 12, Defences.stones(t))
        m.lathe(c + V(0, 0, high - 0.03), [SIMD2(0, 0), SIMD2(r - 0.1, 0), SIMD2(r - 0.1, 0.03), SIMD2(0, 0.03)], Kit.tone(Defences.stones(t), 0.95), r: 0.01)
        m.ring(c + V(0, 0, high - 0.01), r - 0.03, 0.045, t == 1 ? Kit.iron : t == 2 ? red : Kit.gold)
        if t < 3 { for k in 0..<12 { let a = Float(k) * .pi / 6; m.ball(c + V(cos(a) * (r - 0.03), sin(a) * (r - 0.03), high + 0.035), 0.026, brass) } }
    }
    /// Plates that stand across x, seen from their front: an outline of y and z.
    static func shield(_ m: Model, _ p: V, _ o: [SIMD2<Float>], _ mat: Mat, _ rim: Mat, turn: Float = 0) {
        m.put(p, z: 90 + turn) {
            let mid = o.reduce(.zero, +) / Float(o.count)
            m.slab(V(0, 0.02, 0), o.map { mid + ($0 - mid) * 1.1 }, 0.035, rim, r: 0.03); m.slab(.zero, o, 0.06, mat, r: 0.03)
            for q in o { let e = mid + (q - mid) * 0.82; m.ball(V(e.x, -0.06, e.y), 0.032, brass) }
        }
    }

    static func gunpost(_ t: Int, _ foe: Bool) -> Model {
        let m = Model(), c = V(1, 1, 0)
        Kit.yard(m, 2)
        switch t {
        case 0:
            // A stove pipe on three poles behind sacks
            bags(m, c, 0.77, 40, 232, rows: 3)
            let top = c + V(0, 0, 0.84)
            for a in [70, 190, 310] as [Float] { let q = a * .pi / 180; Defences.log(m, c + V(cos(q) * 0.42, sin(q) * 0.42, 0.05), top, 0.07, Kit.wood) }
            for k in 0..<3 { m.ring(top + V(0, 0, -0.14 + Float(k) * 0.05), 0.12, 0.033, Kit.rope) }
            m.put(c + V(0, 0, 0.98), z: 118) { m.put(.zero, y: -6) {
                pipe(m, V(0.1, 0, 0), V(1.06, 0, 0), 0.115, scrap, hoops: 0, mouth: 1.5); for x in [0.5, 0.56, 0.62] as [Float] { m.put(V(x, 0, 0), y: 90) { m.ring(.zero, 0.118, 0.027, Kit.rope) } }
                for x in [0.3, 0.9] as [Float] { m.put(V(x, 0, 0), y: 90) { m.ring(.zero, 0.112, 0.032, rust) } }
                m.box(V(-0.14, 0, 0), V(0.33, 0.16, 0.16), Kit.wood, r: 0.04); for x in [-0.36, 0.08] as [Float] { m.box(V(x, 0, 0), V(0.05, 0.18, 0.18), rust, r: 0.03) }
                m.box(V(-0.14, -0.165, 0.02), V(0.13, 0.02, 0.1), scrap, r: 0.015); m.rod(V(-0.45, 0, 0), V(-0.68, 0, 0.06), 0.045, nil, Kit.pale); m.rod(V(-0.68, -0.16, 0.06), V(-0.68, 0.16, 0.06), 0.045, nil, Kit.pale)
                m.box(V(0.08, 0, 0.24), V(0.03, 0.03, 0.07), rust, r: 0.015)
                belt(m, V(-0.14, -0.2, 0.02), V(-0.14, -0.52, -0.62), sag: 0.06, 9)
            } }
            m.put(V(1.56, 1.2, 0.2), z: 28) { ammo(m, .zero, V(0.2, 0.15, 0.15), t, foe) }
            // A rag on a pole
            Defences.log(m, V(0.42, 0.42, 0), V(0.42, 0.42, 1.72), 0.045); m.put(V(0.42, 0.42, 1.62), z: -45) { m.slab(V(0.25, 0, 0), [SIMD2(-0.24, 0.06), SIMD2(0.32, 0.0), SIMD2(0.16, -0.14), SIMD2(0.32, -0.3), SIMD2(-0.24, -0.34)], 0.022, Kit.cloth(foe)) }
        case 1:
            foot(m, c, t, 0.34); bags(m, c + V(0, 0, 0.3), 0.66, 120, 250, rows: 2); bag(m, c + V(0.55, 0.32, 0.4), 120)
            m.lathe(c + V(0, 0, 0.33), [SIMD2(0, 0), SIMD2(0.3, 0), SIMD2(0.14, 0.14), SIMD2(0.13, 0.6), SIMD2(0, 0.6)], Kit.iron, r: 0.02)
            m.put(c + V(0, 0, 1.08), z: 100) {
                m.box(V(-0.16, 0, 0), V(0.36, 0.16, 0.17), Kit.iron, r: 0.04); pipe(m, V(0.1, 0, 0), V(1.0, 0, 0), 0.12, steel, hoops: 4)
                shield(m, V(0.3, 0, 0), [SIMD2(-0.52, -0.3), SIMD2(0.52, -0.3), SIMD2(0.56, 0.16), SIMD2(0.3, 0.48), SIMD2(-0.3, 0.48), SIMD2(-0.56, 0.16)], Kit.iron, brass)
                m.put(V(0.37, 0, 0.3), z: 90) { m.slab(.zero, [SIMD2(-0.2, 0.12), SIMD2(0.2, 0.12), SIMD2(0.13, -0.08), SIMD2(0, -0.15), SIMD2(-0.13, -0.08)], 0.03, clan(foe)) }
                for y in [-0.1, 0.1] as [Float] { m.rod(V(-0.5, y, -0.02), V(-0.66, y, 0.02), 0.035, nil, brass); m.rod(V(-0.66, y, -0.07), V(-0.66, y, 0.12), 0.045, nil, Kit.oak) }
                belt(m, V(-0.16, -0.18, 0.02), V(-0.16, -0.46, -0.5), sag: 0.05, 8); m.rod(V(-0.16, -0.1, 0.17), V(-0.16, 0.1, 0.17), 0.05, nil, brass)
            }
            m.put(V(1.5, 1.08, 0.46), z: 10) { ammo(m, .zero, V(0.19, 0.14, 0.14), t, foe) }
        case 2:
            foot(m, c, t, 0.56, 0.78)
            for s in [0, 1] as [Float] { m.put(c + V(0, 0, 0.5), z: s * -90) { Defences.banner(m, 0.8, foe, rim: brass, s: 0.62) } }
            m.lathe(c + V(0, 0, 0.55), [SIMD2(0, 0), SIMD2(0.42, 0), SIMD2(0.4, 0.1), SIMD2(0.17, 0.18), SIMD2(0.15, 0.55), SIMD2(0, 0.55)], red, r: 0.03); m.ring(c + V(0, 0, 0.62), 0.42, 0.035, brass)
            m.put(c + V(0, 0, 1.28), z: 100) {
                m.box(V(-0.16, 0, 0), V(0.38, 0.26, 0.18), red, r: 0.06); m.box(V(-0.2, 0, 0.19), V(0.2, 0.16, 0.04), Kit.tone(red, 0.8), r: 0.03)
                for y in [-0.15, 0.15] as [Float] { pipe(m, V(0.1, y, 0), V(1.06, y, 0), 0.105, steel, hoops: 4) }
                m.box(V(0.84, 0, 0), V(0.045, 0.27, 0.06), brass, r: 0.025)
                let wing: [SIMD2<Float>] = [SIMD2(0.02, -0.34), SIMD2(0.42, -0.24), SIMD2(0.5, 0.2), SIMD2(0.34, 0.46), SIMD2(0.02, 0.54)]
                shield(m, V(0.3, 0.03, 0), wing, red, brass, turn: 22); shield(m, V(0.3, -0.03, 0), wing.reversed().map { SIMD2(-$0.x, $0.y) }, red, brass, turn: -22)
                for e in [-1, 1] as [Float] { m.put(V(0.22, e * 0.29, 0.26), z: 90 + e * 22) { m.box(.zero, V(0.13, 0.075, 0.07), cream, r: 0.02) } }
                m.put(V(-0.16, -0.42, -0.02), x: 90) { m.lathe(V(0, 0, -0.14), [SIMD2(0, 0), SIMD2(0.23, 0), SIMD2(0.23, 0.28), SIMD2(0, 0.28)], clan(foe), r: 0.03); for z in [-0.13, 0.13] as [Float] { m.ring(V(0, 0, z), 0.22, 0.032, brass) }; m.ball(V(0, 0, 0.15), 0.07, brass) }
                belt(m, V(-0.02, -0.34, 0.22), V(-0.08, -0.1, 0.22), sag: -0.06, 4)
            }
            m.put(V(1.5, 0.7, 0.71), z: 10) { ammo(m, .zero, V(0.15, 0.11, 0.13), t, foe) }
        default:
            foot(m, c, t, 0.6, 0.78)
            for s in [0, 1] as [Float] { m.put(c + V(0, 0, 0.54), z: s * -90) { Defences.banner(m, 0.8, foe, rim: Kit.gold, s: 0.62) } }
            m.lathe(c + V(0, 0, 0.6), [SIMD2(0, 0), SIMD2(0.6, 0), SIMD2(0.6, 0.08), SIMD2(0, 0.08)], Kit.iron, r: 0.02); m.ring(c + V(0, 0, 0.71), 0.56, 0.035, spark)
            m.put(c + V(0, 0, 0.74), z: 102) {
                m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.58, 0), SIMD2(0.61, 0.16), SIMD2(0.54, 0.4), SIMD2(0.36, 0.58), SIMD2(0.16, 0.65), SIMD2(0, 0.66)], blue, r: 0.03)
                m.ring(V(0, 0, 0.08), 0.6, 0.04, Kit.gold); m.ring(V(0, 0, 0.47), 0.475, 0.035, clan(foe)); m.ring(V(0, 0, 0.53), 0.43, 0.022, Kit.gold)
                for k in 0..<10 where k > 0 { m.put(.zero, z: Float(k) * 36) { m.ball(V(0.605, 0, 0.26), 0.032, Kit.gold) } }
                for a in [-100, -25, 62, 150] as [Float] { m.put(.zero, z: a) { for (p, q) in [(V(0.6, 0, 0.17), V(0.535, 0, 0.42)), (V(0.44, 0, 0.53), V(0.16, 0, 0.66))] { m.rod(p, q, 0.022, nil, Kit.gold) } } }
                for a in [-62, -44] as [Float] { m.put(.zero, z: a) { m.put(V(0.47, 0, 0.5), y: 40) { m.box(.zero, V(0.05, 0.06, 0.035), spark, r: 0.03) } } }
                // The housing of the barrels, and the barrels
                m.box(V(0.46, 0, 0.3), V(0.24, 0.27, 0.25), blue, r: 0.09); m.put(V(0.66, 0, 0.3), y: 90) {
                    m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.25, 0), SIMD2(0.25, 0.1), SIMD2(0, 0.1)], Kit.gold, r: 0.03); m.ring(V(0, 0, 0.13), 0.2, 0.04, spark)
                    for k in 0..<6 { let a = (Float(k) + 0.5) * .pi / 3; pipe(m, V(cos(a) * 0.145, sin(a) * 0.145, 0.08), V(cos(a) * 0.145, sin(a) * 0.145, 0.78), 0.062, steel, mouth: 1.1) }
                    for z in [0.34, 0.66] as [Float] { m.lathe(V(0, 0, z), [SIMD2(0, 0), SIMD2(0.235, 0), SIMD2(0.235, 0.055), SIMD2(0, 0.055)], Kit.gold, r: 0.02) }; m.ball(V(0, 0, 0.72), 0.07, Kit.gold)
                }
                // A drum of rounds at its side
                m.put(V(0.02, -0.66, 0.3), x: 90) { m.lathe(V(0, 0, -0.14), [SIMD2(0, 0), SIMD2(0.25, 0), SIMD2(0.25, 0.26), SIMD2(0, 0.26)], clan(foe), r: 0.03); for z in [-0.12, 0.1] as [Float] { m.ring(V(0, 0, z), 0.245, 0.032, Kit.gold) }; m.ball(V(0, 0, 0.13), V(0.1, 0.1, 0.05), spark) }
                belt(m, V(0.22, -0.56, 0.52), V(0.42, -0.24, 0.52), sag: -0.05, 5)
                m.rod(V(-0.2, 0, 0.55), V(-0.2, 0, 1.0), 0.025, 0.015, Kit.gold); m.ball(V(-0.2, 0, 1.02), 0.055, spark)
            }
            m.lamps.append(Lamp(at: c + V(0.6, 0.6, 1.1), color: V(0.7, 1.9, 2.6), reach: 1.1))
        }
        if t > 0 { m.rod(V(1.82, 1.82, 0), V(1.82, 1.82, 0.36), 0.045, 0.038, Kit.oak); Kit.lantern(m, V(1.82, 1.82, 0.44), 1.15) }
        return m
    }

    /// A fat rocket that points along x: a belly, a stripe, a coloured nose and four fins.
    static func rocket(_ m: Model, _ p: V, _ l: Float, _ r: Float, _ nose: Mat, _ body: Mat = cream, fins: Bool = true) {
        m.put(p, y: 90) {
            m.lathe(.zero, [SIMD2(0, 0), SIMD2(r * 0.72, 0), SIMD2(r * 0.98, l * 0.14), SIMD2(r, l * 0.62), SIMD2(0, l * 0.62)], body, r: 0.015)
            m.ball(V(0, 0, l * 0.62), V(r * 1.05, r * 1.05, l * 0.37), nose); m.ball(V(0, 0, l * 0.98), r * 0.24, brass)
            m.ring(V(0, 0, l * 0.59), r, r * 0.16, brass); m.lathe(V(0, 0, -r * 0.5), [SIMD2(0, 0), SIMD2(r * 0.8, 0), SIMD2(r * 0.45, r * 0.55), SIMD2(0, r * 0.55)], steel, r: 0.015)
            if fins { for k in 0..<4 { m.put(.zero, z: 45 + Float(k) * 90) { m.slab(.zero, [SIMD2(r * 0.8, l * 0.3), SIMD2(r * 1.75, l * 0.08), SIMD2(r * 1.75, -l * 0.08), SIMD2(r * 0.7, l * 0.02)], 0.024, nose, r: 0.015) } } }
        }
    }
    /// A four-sided hoop that stands across x.
    static func frame(_ m: Model, _ x: Float, _ y: Float, _ z: Float, _ mat: Mat, _ w: Float = 0.045) {
        for e in [-1, 1] as [Float] { m.box(V(x, e * y, 0), V(w, w, z + w), mat, r: 0.02); m.box(V(x, 0, e * z), V(w, y + w, w), mat, r: 0.02); for q in [-1, 1] as [Float] { m.ball(V(x + w, e * y, q * z), 0.03, brass) } }
    }
    /// A turntable with two arms that hold what swings between them.
    static func fork(_ m: Model, _ r: Float, _ y: Float, _ high: Float, _ mat: Mat, _ rim: Mat) {
        m.lathe(.zero, [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, 0.07), SIMD2(r * 0.8, 0.13), SIMD2(0, 0.13)], mat, r: 0.02); m.ring(V(0, 0, 0.06), r, 0.032, rim)
        for e in [-1, 1] as [Float] {
            m.put(V(0, e * y, 0)) { m.box(V(0, 0, high * 0.5 + 0.04), V(0.13, 0.045, high * 0.5), mat, r: 0.03); m.put(V(0, 0, high), x: 90) { m.lathe(V(0, 0, -0.06), [SIMD2(0, 0), SIMD2(0.17, 0), SIMD2(0.17, 0.12), SIMD2(0, 0.12)], mat, r: 0.02); m.ring(.zero, 0.165, 0.03, rim); for q in [-0.06, 0.06] as [Float] { m.ball(V(0, 0, q), 0.06, rim) } } }
        }
    }

    static func rockets(_ t: Int, _ foe: Bool) -> Model {
        let m = Model(), c = V(1, 1, 0), own = clan(foe), sun = Mat(color: rgb(0xFFB92E), stuff: .gloss, shine: 0.4)
        Kit.yard(m, 2)
        switch t {
        case 0:
            // Two rockets on a ladder that leans on a cart wheel
            bags(m, c, 0.8, 150, 262, rows: 2)
            m.lathe(c + V(0, 0, 0.04), [SIMD2(0, 0), SIMD2(0.16, 0), SIMD2(0.16, 0.16), SIMD2(0, 0.16)], Kit.oak, r: 0.02); m.ring(c + V(0, 0, 0.14), 0.6, 0.065, Kit.wood); m.ring(c + V(0, 0, 0.17), 0.65, 0.03, scrap)
            for k in 0..<8 { let a = Float(k) * .pi / 4; m.rod(c + V(0, 0, 0.13), c + V(cos(a) * 0.6, sin(a) * 0.6, 0.13), 0.04, nil, Kit.pale) }
            m.put(c, z: 100) {
                for y in [-0.3, 0.3] as [Float] { Defences.log(m, V(0.5, y * 1.1, 0.16), V(0.22, y, 1.16), 0.055, Kit.wood); Defences.log(m, V(-0.05, y, 0.16), V(0.26, y, 1.04), 0.045, Kit.wood) }
                m.put(V(0.06, 0, 0.82), y: -38) {
                    for y in [-0.33, 0.0, 0.33] as [Float] { Defences.log(m, V(-0.66, y, -0.1), V(0.62, y, -0.1), 0.045, Kit.wood) }
                    for x in [-0.55, 0, 0.5] as [Float] { m.rod(V(x, -0.4, -0.15), V(x, 0.4, -0.15), 0.045, nil, Kit.pale) }
                    rocket(m, V(-0.55, -0.19, 0.1), 1.36, 0.175, own); rocket(m, V(-0.55, 0.19, 0.1), 1.36, 0.175, sun)
                    for x in [-0.14, 0.1] as [Float] { for y in [-0.19, 0.19] as [Float] { m.put(V(x, y, 0.1), y: 90) { m.ring(.zero, 0.178, 0.028, Kit.rope) } } }
                }
            }
            m.put(V(1.62, 1.3, 0.16), z: 20) { ammo(m, .zero, V(0.17, 0.14, 0.13), t, foe) }
        case 1:
            foot(m, c, t, 0.34)
            m.put(c + V(0, 0, 0.34), z: 100) {
                fork(m, 0.5, 0.42, 0.66, Kit.iron, brass)
                m.put(V(0, 0, 0.72), y: -36) {
                    for x in [-0.32, 0.16] as [Float] { frame(m, x, 0.33, 0.33, steel) }
                    for z in [-0.33, 0.33] as [Float] { m.box(V(-0.08, 0, z), V(0.3, 0.3, 0.025), Kit.iron, r: 0.015) }; m.box(V(-0.08, 0, 0), V(0.28, 0.32, 0.025), Kit.iron, r: 0.015)
                    for y in [-1, 1] as [Float] { for z in [-1, 1] as [Float] { rocket(m, V(-0.5, y * 0.165, z * 0.165), 1.3, 0.145, y * z > 0 ? own : sun) } }
                }
            }
            bag(m, c + V(0.48, 0.42, 0.42), 130); bag(m, c + V(0.62, 0.12, 0.42), 100)
        case 2:
            foot(m, c, t, 0.5, 0.78)
            for s in [0, 1] as [Float] { m.put(c + V(0, 0, 0.44), z: s * -90) { Defences.banner(m, 0.8, foe, rim: brass, s: 0.56) } }
            m.put(c + V(0, 0, 0.5), z: 100) {
                fork(m, 0.56, 0.56, 0.68, red, brass)
                m.put(V(0, 0, 0.74), y: -34) {
                    for z in [-0.34, 0.34] as [Float] { m.box(V(-0.12, 0, z), V(0.4, 0.48, 0.035), red, r: 0.025) }; for y in [-0.47, 0.47] as [Float] { m.box(V(-0.12, y, 0), V(0.4, 0.035, 0.34), red, r: 0.025) }
                    m.box(V(-0.12, 0, 0), V(0.36, 0.46, 0.025), Kit.tone(red, 0.8), r: 0.015)
                    for x in [-0.5, 0.26] as [Float] { frame(m, x, 0.47, 0.34, brass, 0.04) }
                    m.box(V(-0.12, 0, 0.385), V(0.3, 0.16, 0.02), cream, r: 0.015)
                    for y in [-1, 0, 1] as [Float] { for z in [-1, 1] as [Float] { rocket(m, V(-0.56, y * 0.3, z * 0.165), 1.28, 0.136, (Int(y) + (z > 0 ? 1 : 0)) % 2 == 0 ? own : sun) } }
                }
            }
        default:
            foot(m, c, t, 0.54, 0.78)
            for s in [0, 1] as [Float] { m.put(c + V(0, 0, 0.48), z: s * -90) { Defences.banner(m, 0.8, foe, rim: Kit.gold, s: 0.6) } }
            m.put(c + V(0, 0, 0.54), z: 92) {
                fork(m, 0.58, 0.58, 0.72, blue, Kit.gold); m.ring(V(0, 0, 0.14), 0.46, 0.03, spark)
                m.put(V(0, 0, 0.8), y: -30) { m.put(V(-0.5, 0, 0), y: 90) {
                    m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.3, 0), SIMD2(0.48, 0.1), SIMD2(0.52, 0.2), SIMD2(0.52, 0.84), SIMD2(0.47, 0.84), SIMD2(0.47, 0.76), SIMD2(0, 0.76)], blue, r: 0.02)
                    m.lathe(V(0, 0, 0.75), [SIMD2(0, 0), SIMD2(0.46, 0), SIMD2(0.46, 0.02), SIMD2(0, 0.02)], soot, r: 0.005)
                    m.ring(V(0, 0, 0.84), 0.5, 0.045, Kit.gold); m.ring(V(0, 0, 0.2), 0.515, 0.035, Kit.gold); m.lathe(V(0, 0, 0.5), [SIMD2(0, 0), SIMD2(0.545, 0), SIMD2(0.545, 0.16), SIMD2(0, 0.16)], own, r: 0.02); m.ring(V(0, 0, 0.0), 0.24, 0.05, spark)
                    for k in 0..<12 { let a = Float(k) * .pi / 6; m.ball(V(cos(a) * 0.52, sin(a) * 0.52, 0.3), 0.03, Kit.gold) }
                    m.put(.zero, y: -90) { for k in 0..<8 { let a = (Float(k) + 0.5) * .pi / 4; rocket(m, V(0.3, cos(a) * 0.33, sin(a) * 0.33), 0.86, 0.118, k % 2 == 0 ? own : sun, fins: false) }; rocket(m, V(0.3, 0, 0), 1.0, 0.165, cream, fins: false) }
                } }
            }
            // A small dish that looks round
            m.rod(V(1.66, 0.34, 0), V(1.66, 0.34, 1.4), 0.055, 0.04, Kit.gold); m.ball(V(1.66, 0.34, 1.4), 0.08, blue); m.box(V(1.66, 0.34, 0.06), V(0.13, 0.13, 0.08), Defences.white, r: 0.03)
            m.put(V(1.66, 0.34, 1.44), z: 38) { m.put(.zero, y: 52) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.12, 0.01), SIMD2(0.24, 0.07), SIMD2(0.3, 0.16), SIMD2(0.27, 0.17), SIMD2(0.21, 0.11), SIMD2(0.1, 0.06), SIMD2(0, 0.05)], cream, r: 0.01); m.ring(V(0, 0, 0.165), 0.285, 0.028, Kit.gold); m.rod(.zero, V(0, 0, 0.24), 0.022, nil, Kit.gold); m.ball(V(0, 0, 0.26), 0.06, spark) } }
            m.lamps.append(Lamp(at: c + V(0.6, 0.6, 1.0), color: V(0.5, 1.4, 1.9), reach: 1))
        }
        if t > 0 { m.rod(V(1.82, 1.82, 0), V(1.82, 1.82, 0.36), 0.045, 0.038, Kit.oak); Kit.lantern(m, V(1.82, 1.82, 0.44), 1.15) }
        return m
    }

    /// A jagged spark between two places.
    static func bolt(_ m: Model, _ a: V, _ b: V, _ n: Int = 5, _ r: Float = 0.026, wild: Float = 0.1) {
        var p = a
        let side = simd_normalize(simd_cross(b - a, V(1, 1, 0.8)))
        for k in 1...n { let q = k == n ? b : a + (b - a) * Float(k) / Float(n) + side * m.luck.any(0.6, 1.1) * wild * (k % 2 == 0 ? 1 : -1); m.rod(p, q, r, k == n ? r * 0.3 : r, spark); p = q }
    }
    /// A stack of round china plates.
    static func china(_ m: Model, _ p: V, _ r: Float, _ n: Int, _ step: Float = 0.085, _ mat: Mat = cream) {
        m.rod(p, p + V(0, 0, Float(n) * step), r * 0.55, nil, mat)
        for k in 0..<n { m.lathe(p + V(0, 0, Float(k) * step), [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r * 0.92, step * 0.45), SIMD2(r * 0.5, step * 0.75), SIMD2(0, step * 0.75)], mat, r: 0.014) }
    }

    static func shock(_ t: Int, _ foe: Bool) -> Model {
        let m = Model(), c = V(1, 1, 0), own = clan(foe), copper = Defences.copper
        Kit.yard(m, 2)
        var ball = V.zero, big: Float = 0.2
        switch t {
        case 0:
            // Wire round a post, a kettle on top, and jars that feed it
            bags(m, c, 0.74, 95, 262, rows: 2)
            m.lathe(c, [SIMD2(0, 0), SIMD2(0.3, 0), SIMD2(0.36, 0.2), SIMD2(0.36, 0.3), SIMD2(0.3, 0.5), SIMD2(0, 0.5)], Kit.wood, r: 0.02); for (z, r) in [(0.1, 0.33), (0.42, 0.33)] as [(Float, Float)] { m.ring(c + V(0, 0, z), r, 0.035, rust) }
            Defences.log(m, c + V(0, 0, 0.3), c + V(0, 0, 1.5), 0.11)
            for k in 0..<3 { m.ring(c + V(0, 0, 0.56 + Float(k) * 0.05), 0.12, 0.03, Kit.rope) }
            for k in 0..<5 { m.put(c + V(0, 0, 0.8 + Float(k) * 0.115), y: 5) { m.ring(.zero, 0.215, 0.05, copper) } }
            ball = c + V(0, 0, 1.68); big = 0.24
            m.ball(ball, V(big, big, big * 0.92), scrap, rough: 0.02); m.ring(ball, big * 0.99, 0.03, rust); m.ball(ball + V(0, 0, big * 0.95), 0.055, rust)
            m.put(ball, z: 100) { m.rod(V(0.18, 0, -0.03), V(0.4, 0, 0.14), 0.05, 0.032, scrap); m.put(V(-0.25, 0, 0.02), x: 90) { m.ring(.zero, 0.11, 0.026, rust) } }
            for (x, y) in [(1.62, 1.1), (1.5, 1.45)] as [(Float, Float)] { m.lathe(V(x, y, 0.03), [SIMD2(0, 0), SIMD2(0.13, 0), SIMD2(0.13, 0.24), SIMD2(0.08, 0.3), SIMD2(0, 0.3)], own, r: 0.03); m.rod(V(x, y, 0.32), V(x, y, 0.42), 0.035, nil, brass); m.rod(V(x, y, 0.4), c + V(0.2, 0.06, 0.86), 0.02, nil, copper) }
            Defences.log(m, V(0.42, 0.42, 0), V(0.42, 0.42, 1.5), 0.045); m.put(V(0.42, 0.42, 1.42), z: -45) { m.slab(V(0.25, 0, 0), [SIMD2(-0.24, 0.06), SIMD2(0.32, 0.0), SIMD2(0.16, -0.14), SIMD2(0.32, -0.3), SIMD2(-0.24, -0.34)], 0.022, Kit.cloth(foe)) }
        case 1:
            foot(m, c, t, 0.34)
            m.lathe(c + V(0, 0, 0.33), [SIMD2(0, 0), SIMD2(0.46, 0), SIMD2(0.42, 0.1), SIMD2(0.26, 0.2), SIMD2(0.2, 0.5), SIMD2(0, 0.5)], Kit.iron, r: 0.03); m.ring(c + V(0, 0, 0.38), 0.45, 0.035, brass)
            china(m, c + V(0, 0, 0.8), 0.2, 9, 0.1)
            for k in 0..<3 { m.ring(c + V(0, 0, 0.95 + Float(k) * 0.26), 0.31 - Float(k) * 0.025, 0.075, copper) }
            ball = c + V(0, 0, 1.96); big = 0.32; m.ball(ball, big, steel); m.ring(ball, big, 0.035, brass); m.lathe(ball - V(0, 0, 0.34), [SIMD2(0, 0), SIMD2(0.17, 0), SIMD2(0.13, 0.1), SIMD2(0, 0.1)], brass, r: 0.015)
            m.put(c + V(0, 0, 0.76), z: 0) { for s in [0, 1] as [Float] { m.put(.zero, z: s * -90) { Defences.banner(m, 0.27, foe, rim: brass, s: 0.5) } } }
            for a in [20, 75, 200] as [Float] { let q = c + V(cos(a * .pi / 180), sin(a * .pi / 180), 0) * 0.6 + V(0, 0, 0.36); china(m, q, 0.095, 3); m.ball(q + V(0, 0, 0.32), 0.085, brass) }
        case 2:
            foot(m, c, t, 0.5, 0.78)
            for s in [0, 1] as [Float] { m.put(c + V(0, 0, 0.44), z: s * -90) { Defences.banner(m, 0.8, foe, rim: brass, s: 0.56) } }
            m.lathe(c + V(0, 0, 0.5), [SIMD2(0, 0), SIMD2(0.52, 0), SIMD2(0.52, 0.1), SIMD2(0.4, 0.2), SIMD2(0, 0.2)], red, r: 0.03); m.ring(c + V(0, 0, 0.58), 0.52, 0.035, brass)
            // Four legs lean to the collar under the ball
            for k in 0..<4 { let a = (Float(k) * 90 + 10) * .pi / 180, u = V(cos(a), sin(a), 0), low = c + u * 0.6 + V(0, 0, 0.56), high = c + u * 0.2 + V(0, 0, 2.02); m.rod(low, high, 0.065, 0.05, red); m.ball(low, 0.095, brass) }
            china(m, c + V(0, 0, 0.66), 0.15, 13, 0.105)
            for k in 0..<4 { m.ring(c + V(0, 0, 0.86 + Float(k) * 0.3), 0.37 - Float(k) * 0.045, 0.08, copper) }
            ball = c + V(0, 0, 2.4); big = 0.39; m.lathe(c + V(0, 0, 1.97), [SIMD2(0, 0), SIMD2(0.25, 0), SIMD2(0.25, 0.07), SIMD2(0.15, 0.12), SIMD2(0, 0.12)], brass, r: 0.02)
            m.ball(ball, big, cream); m.ring(ball, big, 0.05, brass); m.lathe(ball + V(0, 0, big * 0.8), [SIMD2(0, 0), SIMD2(big * 0.62, 0), SIMD2(big * 0.3, big * 0.24), SIMD2(0, big * 0.26)], red, r: 0.03); m.ball(ball + V(0, 0, big * 1.1), 0.06, brass)
            for a in [55, 145, 325] as [Float] { let q = c + V(cos(a * .pi / 180), sin(a * .pi / 180), 0) * 0.62 + V(0, 0, 0.5); china(m, q, 0.095, 3); m.ball(q + V(0, 0, 0.33), 0.1, copper) }
        default:
            foot(m, c, t, 0.54, 0.78)
            for s in [0, 1] as [Float] { m.put(c + V(0, 0, 0.48), z: s * -90) { Defences.banner(m, 0.8, foe, rim: Kit.gold, s: 0.6) } }
            m.lathe(c + V(0, 0, 0.54), [SIMD2(0, 0), SIMD2(0.56, 0), SIMD2(0.56, 0.12), SIMD2(0.42, 0.26), SIMD2(0.26, 0.36), SIMD2(0.2, 0.9), SIMD2(0.16, 1.66), SIMD2(0, 1.66)], blue, r: 0.03)
            m.ring(c + V(0, 0, 0.66), 0.555, 0.04, Kit.gold); m.ring(c + V(0, 0, 0.81), 0.42, 0.028, spark)
            for k in 0..<5 { let z = 1.02 + Float(k) * 0.24, r = 0.47 - Float(k) * 0.045; m.ring(c + V(0, 0, z), r, 0.075, k % 2 == 0 ? copper : Kit.gold); m.lathe(c + V(0, 0, z - 0.03), [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, 0.05), SIMD2(0, 0.05)], cream, r: 0.015); if k < 4 { m.ring(c + V(0, 0, z + 0.12), 0.225, 0.026, spark) } }
            ball = c + V(0, 0, 2.7); big = 0.44
            m.lathe(c + V(0, 0, 2.14), [SIMD2(0, 0), SIMD2(0.16, 0), SIMD2(0.34, 0.12), SIMD2(0.34, 0.17), SIMD2(0, 0.17)], Kit.gold, r: 0.02)
            m.ball(ball, big, blue); m.ring(ball, big, 0.05, Kit.gold); m.put(ball, x: 90) { m.ring(.zero, big, 0.035, Kit.gold) }; m.put(ball, y: 90) { m.ring(.zero, big, 0.035, Kit.gold) }
            m.rod(ball + V(0, 0, big), ball + V(0, 0, big + 0.16), 0.04, 0.015, Kit.gold)
            m.put(ball, x: 16) { m.ring(.zero, 0.62, 0.03, Kit.gold); for a in [20, 140, 260] as [Float] { m.ball(V(cos(a * .pi / 180), sin(a * .pi / 180), 0) * 0.62, 0.075, own) } }
            for a in [12, 80, 190] as [Float] { let q = c + V(cos(a * .pi / 180), sin(a * .pi / 180), 0) * 0.64 + V(0, 0, 0.54); china(m, q, 0.1, 4); m.ball(q + V(0, 0, 0.43), 0.11, Kit.gold) }
        }
        // Sparks jump from the ball into the air and down to a helper
        let far = big + 0.34 + Float(t) * 0.03
        for u in [V(1, -0.8, 0.3), V(-0.7, 1, 0.45), V(-0.3, -0.3, 1)].prefix(t == 3 ? 3 : 2) { let w = simd_normalize(u); bolt(m, ball + w * big * 0.95, ball + w * far, 5, 0.021, wild: 0.06) }
        if t > 0 { let a = [0, 20, 325, 12][t] as Float * .pi / 180, u = V(cos(a), sin(a), 0), low = c + u * [0, 0.6, 0.62, 0.64][t] + V(0, 0, [0, 0.76, 0.92, 1.06][t]); bolt(m, ball + simd_normalize(u - V(0, 0, 0.5)) * big, low, 7, 0.024, wild: 0.06) }
        m.lamps.append(Lamp(at: ball + V(0.35, 0.35, 0.1), color: V(0.6, 1.7, 2.3) * (0.6 + Float(t) * 0.2), reach: 0.9 + Float(t) * 0.15))
        if t > 0 { m.rod(V(1.82, 1.82, 0), V(1.82, 1.82, 0.36), 0.045, 0.038, Kit.oak); Kit.lantern(m, V(1.82, 1.82, 0.44), 1.15) }
        return m
    }

    /// A cogwheel that lies flat round z.
    static func gear(_ m: Model, _ p: V, _ r: Float, _ n: Int, _ mat: Mat, _ hub: Mat, turn: Float = 0) {
        m.put(p, z: turn) {
            m.ring(.zero, r * 0.8, r * 0.15, mat); m.lathe(V(0, 0, -0.03), [SIMD2(0, 0), SIMD2(r * 0.78, 0), SIMD2(r * 0.78, 0.04), SIMD2(0, 0.04)], Kit.tone(mat, 0.6), r: 0.01)
            for k in 0..<n { m.put(.zero, z: Float(k) * 360 / Float(n)) { m.box(V(r * 0.97, 0, 0), V(r * 0.13, r * 0.14, 0.045), mat, r: 0.018) } }
            for k in 0..<3 { m.put(.zero, z: Float(k) * 60) { m.box(.zero, V(r * 0.78, r * 0.09, 0.035), mat, r: 0.015) } }
            m.lathe(V(0, 0, -0.03), [SIMD2(0, 0), SIMD2(r * 0.3, 0), SIMD2(r * 0.26, 0.1), SIMD2(0, 0.1)], hub, r: 0.015)
        }
    }
    /// The upper half of a robot that looks along y and lifts one arm.
    static func robot(_ m: Model, _ p: V, _ s: Float, _ t: Int, _ foe: Bool) {
        let own = clan(foe), face = t == 0 ? Kit.tone(scrap, 1.3) : cream, joint = t == 0 ? rust : trim(t)
        m.put(p, z: -14, scale: s) {
            m.box(V(0, 0, 0.16), V(0.24, 0.15, 0.2), own, r: 0.07); m.lathe(V(0, 0, 0.34), [SIMD2(0, 0), SIMD2(0.08, 0), SIMD2(0.08, 0.08), SIMD2(0, 0.08)], steel, r: 0.01); m.put(V(0, 0.15, 0.18), x: -90) { m.ring(.zero, 0.07, 0.022, joint); m.ball(.zero, 0.055, t == 3 ? spark : ember) }
            m.box(V(0, 0.02, 0.55), V(0.21, 0.17, 0.155), face, r: 0.06); m.box(V(0, 0.18, 0.575), V(0.165, 0.02, 0.07), soot, r: 0.018)
            for x in [-0.08, 0.08] as [Float] { m.ball(V(x, 0.195, 0.575), V(0.045, 0.02, 0.045), spark) }
            for x in [-0.06, 0, 0.06] as [Float] { m.box(V(x, 0.19, 0.45), V(0.018, 0.012, 0.025), soot, r: 0.008) }
            for x in [-0.22, 0.22] as [Float] { m.put(V(x, 0.02, 0.55), y: 90) { m.lathe(V(0, 0, -0.03), [SIMD2(0, 0), SIMD2(0.07, 0), SIMD2(0.07, 0.06), SIMD2(0, 0.06)], joint, r: 0.01) } }
            m.rod(V(0, 0, 0.7), V(0, 0, 0.82), 0.02, nil, steel); m.ball(V(0, 0, 0.84), 0.045, joint)
            // One arm waves, the other hangs out of the gate
            for (a, b, h) in [(V(0.28, 0.02, 0.28), V(0.46, 0.22, 0.34), V(0.47, 0.36, 0.66)), (V(-0.28, 0.02, 0.28), V(-0.38, 0.22, 0.1), V(-0.3, 0.46, 0.06))] {
                m.ball(a, 0.095, joint); m.rod(a, b, 0.05, nil, steel); m.ball(b, 0.07, joint); m.rod(b, h, 0.06, 0.07, face); m.ball(h, 0.075, joint)
                let w = simd_normalize(h - b); for x in [-1, 0, 1] as [Float] { let q = h + w * 0.07 + V(x * 0.06, 0, 0); m.rod(h, q, 0.034, nil, joint); m.rod(q, q + w * 0.09 - V(x * 0.02, 0, 0), 0.032, 0.024, joint) }
            }
        }
    }
    /// Rows of stones on the outside of a wall from a to b, seen from its right hand.
    static func course(_ m: Model, _ a: V, _ b: V, _ high: Float, rows: Int, _ mat: Mat) {
        let d = b - a, l = simd_length(d), h = high / Float(rows)
        m.put(a, z: atan2(d.y, d.x) * 180 / .pi) { for k in 0..<rows { var x: Float = 0, w: Float = k % 2 == 0 ? 0.3 : 0.16; while x < l - 0.01 { w = min(w * m.luck.any(0.85, 1.15), l - x); if l - x - w < 0.09 { w = l - x }; m.box(V(x + w / 2, 0, h * (Float(k) + 0.5)), V(w / 2 - 0.007, 0.05 + m.luck.any(0, 0.02), h / 2 - 0.006), Kit.tone(mat, m.luck.any(0.84, 1.1)), r: 0.035, rough: 0.008); x += w; w = 0.3 } } }
    }

    static func works(_ t: Int, _ foe: Bool) -> Model {
        let m = Model(), own = clan(foe), high: Float = [0.98, 1.08, 1.14, 1.2][t], teeth = [1, 2, 3, 3][t], rise: Float = [0.5, 0.46, 0.34, 0.36][t]
        let wall = [Kit.wood, Kit.tone(steel, 1.3), cream, cream][t], roof = [scrap, Kit.tone(steel, 0.95), red, Kit.tone(blue, 0.8)][t], rib = [Kit.oak, brass, red, blue][t], edge = [rust, brass, brass, Kit.gold][t], stone = Defences.stones(t)
        let x0: Float = 0.34, x1: Float = 2.6, y0: Float = 0.34, y1: Float = 2.36, g0: Float = 0.56, g1: Float = 1.7, top: Float = high - 0.1
        Kit.yard(m, 3)
        // The hall: a solid back, and a front with a deep gate
        m.box(V((x0 + x1) / 2, (y0 + 1.72) / 2, high / 2), V((x1 - x0) / 2, (1.72 - y0) / 2, high / 2), wall, r: 0.02)
        m.box(V((x0 + g0) / 2, 2, high / 2), V((g0 - x0) / 2, y1 - 2, high / 2), wall, r: 0.02); m.box(V((g1 + x1) / 2, 2, high / 2), V((x1 - g1) / 2, y1 - 2, high / 2), wall, r: 0.02)
        m.box(V((g0 + g1) / 2, 2, (high + top) / 2), V((g1 - g0) / 2, y1 - 2, (high - top) / 2), wall, r: 0.01); m.box(V((g0 + g1) / 2, 1.72, high / 2), V((g1 - g0) / 2, 0.03, high / 2 - 0.02), Kit.tone(soot, 1.3), r: 0.01)
        m.box(V((g0 + g1) / 2, 2.1, 0.05), V((g1 - g0) / 2, 0.38, 0.03), t == 0 ? Kit.pale : steel, r: 0.015)
        if t == 0 {
            // Boards with gaps, and posts at the corners
            for k in 0..<13 { let y = y0 + 0.08 + Float(k) * 0.155; m.box(V(x1 + 0.02, y, high / 2), V(0.03, 0.07, high / 2 - m.luck.any(0, 0.05)), Kit.tone(k % 5 == 3 ? Kit.pale : Kit.wood, m.luck.any(0.85, 1.15)), r: 0.015, rough: 0.008) }
            for k in 0..<5 { m.box(V(g1 + 0.13 + Float(k) * 0.17, y1 + 0.02, high / 2), V(0.078, 0.03, high / 2 - m.luck.any(0, 0.05)), Kit.tone(Kit.wood, m.luck.any(0.85, 1.15)), r: 0.015, rough: 0.008) }
            for q in [V(x1, y1, 0), V(x1, y0, 0), V(x0, y1, 0), V(g1, y1, 0), V(g0, y1, 0)] { Defences.log(m, q + V(0.02, 0.03, 0), q + V(0.02, 0.03, high + 0.02), 0.075) }
            Defences.log(m, V(g0 - 0.2, y1 + 0.06, top), V(g1 + 0.2, y1 + 0.06, top), 0.085); m.box(V(x1 + 0.06, 0.62, 0.3), V(0.02, 0.2, 0.2), rust, r: 0.01)
        } else {
            let low: Float = 0.42
            course(m, V(x1, y0, 0), V(x1, y1, 0), low, rows: 2, stone); course(m, V(g1, y1, 0), V(x1, y1, 0), low, rows: 2, stone); course(m, V(x0, y1, 0), V(g0, y1, 0), low, rows: 2, stone)
            m.box(V(x1 + 0.03, (y0 + y1) / 2, low), V(0.05, (y1 - y0) / 2 + 0.03, 0.03), rib, r: 0.015); m.box(V((g1 + x1) / 2, y1 + 0.03, low), V((x1 - g1) / 2, 0.05, 0.03), rib, r: 0.015)
            m.box(V(x1 + 0.02, (y0 + y1) / 2, high - 0.04), V(0.05, (y1 - y0) / 2 + 0.04, 0.05), rib, r: 0.015); m.box(V((x0 + x1) / 2, y1 + 0.02, high - 0.04), V((x1 - x0) / 2 + 0.03, 0.05, 0.05), rib, r: 0.015)
            rivets(m, V(x1 + 0.075, y0 + 0.08, high - 0.04), V(x1 + 0.075, y1 - 0.08, high - 0.04), 11); rivets(m, V(x0 + 0.08, y1 + 0.075, high - 0.04), V(x1 - 0.08, y1 + 0.075, high - 0.04), 12)
            for q in [V(x1, y1, 0), V(x1, y0, 0), V(x0, y1, 0)] { m.box(q + V(0, 0, high / 2), V(0.085, 0.085, high / 2 + 0.02), t == 1 ? Kit.iron : t == 2 ? red : Defences.white, r: 0.03) }
            // The frame of the gate, with warning stripes
            for x in [g0, g1] { m.box(V(x, y1 + 0.04, top / 2), V(0.07, 0.07, top / 2), edge, r: 0.025) }
            m.box(V((g0 + g1) / 2, y1 + 0.05, top), V((g1 - g0) / 2 + 0.1, 0.07, 0.075), edge, r: 0.025)
            for k in 0..<6 { m.put(V(g0 + 0.1 + Float(k) * (g1 - g0 - 0.2) / 5, y1 + 0.115, top), y: 30) { m.box(.zero, V(0.032, 0.012, 0.07), t == 3 ? own : soot, r: 0.006) } }
        }
        robot(m, V((g0 + g1) / 2 - 0.04, 2.13, 0.05), 1.06, t, foe)
        m.lamps.append(Lamp(at: V(1.5, 2.15, 0.75), color: V(3.2, 1.7, 0.6), reach: 0.9))
        // The saw teeth: a steep side of glass, a long side of sheets
        let long = (y1 - y0) / Float(teeth), lean = atan2(rise, long)
        for k in 0..<teeth {
            let b = y1 - Float(k) * long, f = b - long
            m.put(V((x0 + x1) / 2, 0, high), z: 90) { m.slab(.zero, [SIMD2(f, -0.02), SIMD2(b, -0.02), SIMD2(b, rise), SIMD2(b - 0.06, rise)], (x1 - x0) / 2, t == 0 ? Kit.wood : Kit.tone(roof, 0.95), r: 0.01) }
            m.put(V((x0 + x1) / 2, (b + f) / 2, high + rise / 2 + 0.035), x: lean * 180 / .pi) {
                let half = simd_length(SIMD2(rise, long)) / 2 + 0.045
                for i in 0..<6 { let w = (x1 - x0 + 0.16) / 6, x = (Float(i) - 2.5) * w; m.box(V(x, 0, t == 0 ? m.luck.any(0, 0.025) : 0), V(w / 2 - 0.004, half - (t == 0 ? m.luck.any(0, 0.06) : 0), 0.032), t == 0 ? Kit.tone([scrap, rust, Kit.pale, Kit.tone(own, 0.62), scrap, rust][i], m.luck.any(0.95, 1.15)) : Kit.tone(roof, m.luck.any(0.94, 1.08)), r: 0.015); if t > 0, i > 0 { m.rod(V(x - w / 2, -half, 0.03), V(x - w / 2, half, 0.03), 0.022, nil, Kit.tone(roof, 0.85)) } }
                m.rod(V(-(x1 - x0) / 2 - 0.09, half, 0), V((x1 - x0) / 2 + 0.09, half, 0), 0.045, nil, edge)
                if t > 1 { for e in [-1, 1] as [Float] { m.rod(V(e * ((x1 - x0) / 2 + 0.08), -half, 0), V(e * ((x1 - x0) / 2 + 0.08), half, 0), 0.04, nil, edge) } }
            }
            if k > 0 { for i in 0..<5 { let w = (x1 - x0 - 0.2) / 5, x = x0 + 0.1 + (Float(i) + 0.5) * w; m.box(V(x, b + 0.01, high + rise * 0.5), V(w / 2 - 0.03, 0.02, rise * 0.33), t == 3 ? spark : Kit.lamp, r: 0.015) } }
        }
        // The sign over the gate: a cogwheel on the clan's colour
        let sign = V(t == 0 ? 1.3 : (g0 + g1) / 2, y1 + 0.03, high + max(rise, 0.42) * 0.5)
        if t == 0 { m.put(sign + V(0, 0.03, 0), y: 4) { m.box(.zero, V(0.42, 0.03, 0.17), own, r: 0.02) } } else { m.box(sign, V(0.5, 0.03, 0.19), edge, r: 0.03); m.box(sign + V(0, 0.02, 0), V(0.46, 0.03, 0.15), own, r: 0.02) }
        m.put(sign + V(0, 0.09, 0), x: -90) { gear(m, .zero, [0.18, 0.2, 0.19, 0.22][t], 8, t == 0 ? Kit.pale : edge, t == 0 ? rust : cream) }
        // The furnace behind its window
        let fire = V(x1 + 0.05, t == 0 ? 1.02 : 0.95, 0.52)
        m.put(fire, z: -90) {
            func arch(_ w: Float, _ h: Float) -> [SIMD2<Float>] { [SIMD2(-w, -h), SIMD2(w, -h)] + (0...6).map { k in let a = Float(k) * .pi / 6; return SIMD2(cos(a) * w, h * 0.3 + sin(a) * w) } }
            m.slab(V(0, 0.01, 0), arch(0.31, 0.3), 0.06, t == 0 ? rust : t == 1 ? Kit.iron : edge, r: 0.03); m.slab(V(0, 0.05, 0), arch(0.23, 0.22), 0.035, ember, r: 0.01); m.slab(V(0, 0.062, -0.06), arch(0.13, 0.12), 0.035, Kit.lamp, r: 0.01)
            for x in [-0.1, 0.1] as [Float] { m.rod(V(x, 0.11, -0.24), V(x, 0.11, 0.24), 0.02, nil, soot) }; m.rod(V(-0.24, 0.11, 0.02), V(0.24, 0.11, 0.02), 0.02, nil, soot)
        }
        m.lamps.append(Lamp(at: fire + V(0.3, 0, 0), color: V(4, 1.5, 0.3), reach: 1.1))
        // Cogwheels on the side wall
        m.put(V(x1 + 0.12, 1.78, 0.62), y: 90) { gear(m, .zero, 0.3, 10, t == 0 ? Kit.pale : edge, t == 0 ? rust : own); if t > 0 { gear(m, V(-0.36, 0.3, 0), 0.19, 7, Defences.copper, edge, turn: 12) }; if t > 1 { gear(m, V(0.3, 0.32, 0), 0.17, 7, t == 2 ? steel : blue, edge, turn: 20) } }
        // Chimneys, with embers at the mouth
        for (k, q) in [V(0.72, 0.66, 0), V(1.5, 0.56, 0)].prefix(t == 3 ? 2 : 1).enumerated() {
            let h = [1.95, 2.25, 2.6, 2.85][t] as Float - Float(k) * 0.35, w = [0.15, 0.24, 0.25, 0.24][t] as Float, skin = [scrap, Defences.field, Defences.tile, blue][t]
            m.lathe(q, [SIMD2(0, 0), SIMD2(w * 1.2, 0), SIMD2(w, h * 0.96), SIMD2(w * 1.3, h * 0.97), SIMD2(w * 1.3, h), SIMD2(w * 0.8, h), SIMD2(w * 0.8, h - 0.1), SIMD2(0, h - 0.1)], skin, r: 0.015)
            m.lathe(q + V(0, 0, h - 0.1), [SIMD2(0, 0), SIMD2(w * 0.78, 0), SIMD2(w * 0.78, 0.03), SIMD2(0, 0.03)], ember, r: 0.005)
            for f in [0.72, 0.88] as [Float] { m.ring(q + V(0, 0, h * f), w * 1.05, 0.035, edge) }; if t > 1 { m.lathe(q + V(0, 0, h * 0.76), [SIMD2(0, 0), SIMD2(w * 1.1, 0), SIMD2(w * 1.08, h * 0.08), SIMD2(0, h * 0.08)], own, r: 0.01) }
            m.lamps.append(Lamp(at: q + V(0.1, 0.1, h + 0.15), color: V(2.4, 1.0, 0.3), reach: 0.6))
        }
        // A crane beam with its hook
        let arm = V(x1, 0.44, high + 0.1), tip = arm + V(0.5, 0, 0.1), beam = t == 0 ? Kit.oak : t == 1 ? Kit.iron : edge
        m.box(arm - V(0, 0, 0.12), V(0.09, 0.1, 0.26), beam, r: 0.03); m.rod(arm, tip, 0.075, 0.06, beam); m.rod(arm + V(0.02, 0, -0.34), arm + V(0.34, 0, 0.06), 0.045, nil, beam); m.put(tip, x: 90) { m.ring(.zero, 0.1, 0.042, edge) }
        m.rod(tip + V(0.1, 0, 0), tip + V(0.1, 0, -0.42), 0.024, nil, t == 0 ? Kit.rope : soot); let hook = tip + V(0.1, 0, -0.46)
        m.box(hook, V(0.085, 0.085, 0.08), own, r: 0.025); m.put(hook - V(0, 0, 0.22), z: -45) { var p = V(0, 0, 0.15); for k in 1...6 { let a = (90 - Float(k) * 45) * .pi / 180, q = V(cos(a) * 0.14, 0, sin(a) * 0.14); m.rod(p, q, 0.045, nil, edge); p = q } }
        // Parts that wait in the yard
        m.put(V(2.42, 2.72, 0.16), z: 20) { ammo(m, .zero, V(0.18, 0.13, 0.12), t, foe) }
        m.put(V(2.78, 2.3, 0.1), y: 8) { gear(m, .zero, 0.17, 8, t == 0 ? rust : steel, edge) }
        if t > 0 { m.rod(V(2.82, 2.82, 0), V(2.82, 2.82, 0.4), 0.045, 0.038, Kit.oak); Kit.lantern(m, V(2.82, 2.82, 0.48), 1.15) }
        return m
    }
}
