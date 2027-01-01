import simd

/// Towers, engines and walls.
enum Defences {
    static var all: [Look] {
        let nests = (0..<4).flatMap { t in [false, true].map { foe in Look("nest\(t)\(foe ? ".foe" : "")", squares: 2, up: 110) { nest(t, foe) } } }
        let throwers = (0..<4).map { t in Look("thrower\(t)", squares: 2, up: 100) { thrower(t) } }
        let walls = (0..<4).flatMap { t in (0..<16).map { mask in Look("wall\(t).\(mask)", squares: 1, up: 40) { wall(t, mask) } } }
        let glasses = (0..<4).map { t in Look("sunglass\(t)", squares: 2, up: 110) { sunglass(t) } }
        let kites = (0..<4).flatMap { t in [false, true].map { foe in Look("kite\(t)\(foe ? ".foe" : "")", squares: 2, up: 130) { kite(t, foe) } } }
        let brambles = (0..<4).map { t in Look("bramble\(t)", squares: 2, up: 100) { bramble(t) } }
        return nests + throwers + walls + glasses + kites + brambles
    }

    // What each step is built with: logs, timber on field stone, copper on dressed stone, gold on pale stone
    static let field = Mat(color: rgb(0xB3A58C), stuff: .stone), white = Mat(color: rgb(0xEDE3CE), stuff: .stone, shine: 0.16)
    static let copper = Mat(color: rgb(0xE07A3E), stuff: .metal, shine: 0.45), mint = Mat(color: rgb(0x93CDB0), stuff: .metal, shine: 0.25)
    static let shingle = Mat(color: rgb(0x9C5B3E), stuff: .wood, shine: 0.14), tile = Mat(color: rgb(0xDC6838), stuff: .stone, shine: 0.3), bark = Mat(color: rgb(0x8F5733), stuff: .wood)
    static func stones(_ t: Int) -> Mat { [Kit.dark, field, Kit.stone, white][t] }
    static func bands(_ t: Int) -> Mat { [Kit.rope, Kit.iron, copper, Kit.gold][t] }

    /// Work at a, with z along the way to b.
    static func along(_ m: Model, _ a: V, _ b: V, _ work: (Float) -> Void) {
        let d = b - a, l = simd_length(d)
        m.put(a, z: atan2(d.y, d.x) * 180 / .pi, y: acos(d.z / l) * 180 / .pi) { work(l) }
    }
    /// A round log with pale cut ends.
    static func log(_ m: Model, _ a: V, _ b: V, _ r: Float, _ mat: Mat = bark) {
        along(m, a, b) { l in
            m.lathe(.zero, [SIMD2(0, 0), SIMD2(r * 0.8, 0), SIMD2(r * 0.8, l), SIMD2(0, l)], Kit.tone(mat, m.luck.any(0.9, 1.12)), r: r * 0.2, rough: 0.008)
            for z in [-r * 0.2, l + r * 0.2] { m.lathe(V(0, 0, z), [SIMD2(0, -0.004), SIMD2(r * 0.6, -0.004), SIMD2(r * 0.6, 0.004), SIMD2(0, 0.004)], Kit.pale, r: 0.006) }
        }
    }
    /// Turns of rope, or a metal band, round a log at a share of its length.
    static func lash(_ m: Model, _ a: V, _ b: V, _ f: Float, _ r: Float, _ mat: Mat = Kit.rope, turns: Int = 3) {
        along(m, a, b) { l in for k in 0..<turns { m.ring(V(0, 0, l * f + (Float(k) - Float(turns - 1) / 2) * 0.042), r, 0.024, Kit.tone(mat, m.luck.any(0.9, 1.08))) } }
    }
    /// Cut stones in rows round a drum.
    static func drum(_ m: Model, _ c: V, _ r: Float, _ high: Float, rows: Int, across n: Int, _ mat: Mat, deep: Float = 0.07) {
        m.lathe(c, [SIMD2(0, 0), SIMD2(r - 0.03, 0), SIMD2(r - 0.03, high - 0.01), SIMD2(0, high - 0.01)], Kit.mortar, r: 0.01)
        let h = high / Float(rows)
        for i in 0..<rows { for k in 0..<n { m.put(c + V(0, 0, h * (Float(i) + 0.5)), z: (Float(k) + (i % 2 == 0 ? 0 : 0.5)) * 360 / Float(n)) { m.box(V(r - deep + m.luck.any(0, 0.02), 0, 0), V(deep, .pi * r / Float(n) - 0.006, h / 2 - 0.006), Kit.tone(mat, m.luck.any(0.84, 1.08)), r: 0.035, rough: 0.008) } } }
    }
    /// A round roof in rows; `pick` gives each piece its stuff.
    static func cone(_ m: Model, _ c: V, _ r: Float, _ high: Float, rows: Int, wide: Float = 0.18, thick: Float = 0.03, rough: Float = 0, _ core: Mat, _ pick: () -> Mat) {
        m.lathe(c, [SIMD2(0, 0), SIMD2(r * 0.95, 0), SIMD2(0, high * 0.97)], Kit.tone(core, 0.5))
        let lean = atan2(high, r) * 180 / .pi, long = high / Float(rows) * 0.78
        for i in 0..<rows {
            let f = (Float(i) + 0.2) / Float(rows), q = r * (1 - f), n = max(5, Int(q * 2 * .pi / wide))
            for k in 0..<n { m.put(c + V(0, 0, f * high), z: (Float(k) + (i % 2 == 0 ? 0 : 0.5)) * 360 / Float(n)) { m.put(V(q, 0, 0), y: lean - 95) { m.box(V(0.02, 0, long * 0.45 + m.luck.any(-rough, rough)), V(thick, .pi * q / Float(n) * 1.05, long), Kit.tone(pick(), m.luck.any(0.84, 1.14)), r: thick * 0.85, rough: rough) } } }
        }
    }
    /// A four-sided roof with its ridges.
    static func hip(_ m: Model, _ c: V, _ half: Float, _ high: Float, rows: Int, _ mat: Mat, ridge: Mat) {
        m.box(c + V(0, 0, high * 0.48), V(half * 0.5, half * 0.5, high * 0.48), Kit.tone(mat, 0.45), r: 0.01, taper: -1.9 / high)
        let lean = atan2(high, half) * 180 / .pi, long = simd_length(SIMD2(high, half)) / Float(rows) * 0.66
        for s in 0..<4 { m.put(c, z: Float(s) * 90) {
            for i in 0..<rows {
                let f = (Float(i) + 0.25) / Float(rows), w = half * (1 - f), n = max(1, Int((w * 2 / 0.2).rounded())), e = w / Float(n)
                for k in 0..<n { m.put(V(-w + e * Float(2 * k + 1), w, f * high), x: 95 - lean) { m.box(V(0, 0.015, long * 0.35 + m.luck.any(-0.012, 0.012)), V(e * 0.97, 0.03, long), Kit.tone(mat, m.luck.any(0.82, 1.16)), r: 0.025) } }
            }
            m.rod(V(half + 0.03, half + 0.03, -0.02), V(0, 0, high + 0.05), 0.05, 0.045, ridge); m.ball(V(half + 0.04, half + 0.04, -0.02), 0.075, ridge)
        } }
    }
    /// The clan's cloth with its badge, hung on the +y side of where you are.
    static func banner(_ m: Model, _ y: Float, _ foe: Bool, rim: Mat?, s: Float = 1) {
        if let rim { m.slab(V(0, y - 0.012, 0), [SIMD2(-0.235, 0.02), SIMD2(0.235, 0.02), SIMD2(0.235, -0.475), SIMD2(0, -0.71), SIMD2(-0.235, -0.475)].map { $0 * s }, 0.025, rim) }
        m.slab(V(0, y, 0), [SIMD2(-0.2, 0), SIMD2(0.2, 0), SIMD2(0.2, -0.46), SIMD2(0, -0.66), SIMD2(-0.2, -0.46)].map { $0 * s }, 0.03, Kit.cloth(foe))
        m.ball(V(0, y + 0.03, -0.28 * s), V(0.085, 0.03, 0.085) * s, rim ?? Kit.straw)
    }
    /// A sheaf of arrows, feathers up.
    static func arrows(_ m: Model, _ p: V, _ foe: Bool) {
        m.rod(p, p + V(0, 0, 0.2), 0.085, 0.1, Kit.oak); m.ring(p + V(0, 0, 0.2), 0.1, 0.022, Kit.rope)
        for (x, y) in [(-0.05, 0.02), (0.05, 0.03), (0, -0.05), (0.01, 0.06)] as [(Float, Float)] {
            let top = p + V(x * 2.4, y * 2.4, 0.52)
            m.rod(p + V(x, y, 0.15), top, 0.016, nil, Kit.pale); m.ball(top - V(x * 0.4, y * 0.4, 0.07), V(0.036, 0.036, 0.075), x > 0 ? Kit.cloth(foe) : Kit.tone(Kit.rope, 1.1))
        }
    }

    static func nest(_ t: Int, _ foe: Bool) -> Model {
        let m = Model(), c = V(1, 1, 0)
        Kit.yard(m, 2)
        switch t {
        case 0:
            // Leaning logs, a real nest of twigs on them and a hat of straw
            for s in 0..<4 { m.put(c, z: Float(s) * 90) {
                let a = V(0.7, 0.7, 0), b = V(0.42, 0.42, 1.42)
                log(m, a, b, 0.105); lash(m, a, b, 0.88, 0.1); m.ball(V(0.74, 0.74, 0.04), V(0.17, 0.17, 0.1), Kit.tone(Kit.dark, 1.1), rough: 0.02)
                if s != 0 { let d = V(-0.62, 0.64, 0.3), e = V(0.5, 0.5, 1.14); log(m, d, e, 0.055, Kit.wood) }
                log(m, V(-0.72, 0.56, 0.78), V(0.72, 0.56, 0.78), 0.06, Kit.wood); lash(m, a, b, 0.55, 0.105, turns: 2)
            } }
            // The ladder on the lit side
            for x in [0.84, 1.16] as [Float] { m.rod(V(x, 1.98, 0), V(x, 1.62, 1.5), 0.036, nil, Kit.pale) }
            for k in 1..<7 { let f = Float(k) / 7; m.rod(V(0.8, 1.98 - 0.36 * f, 1.5 * f), V(1.2, 1.98 - 0.36 * f, 1.5 * f), 0.03, nil, Kit.pale) }
            m.lathe(c + V(0, 0, 1.32), [SIMD2(0, 0), SIMD2(0.56, 0), SIMD2(0.68, 0.14), SIMD2(0, 0.14)], Kit.oak, r: 0.03)
            m.ring(c + V(0, 0, 1.54), 0.68, 0.13, Kit.tone(Kit.wood, 0.9))
            for k in 0..<96 {
                let a = Float(k) * 0.41 + m.luck.any(0, 0.2), w = m.luck.any(0.35, 0.6), z = 1.4 + Float(k % 8) * 0.04, r = m.luck.any(0.79, 0.87) - abs(z - 1.54) * 0.3
                func at(_ a: Float, _ z: Float, _ r: Float) -> V { c + V(cos(a) * r, sin(a) * r, z) }
                m.rod(at(a, z + m.luck.any(-0.05, 0.05), r), at(a + w, z + m.luck.any(-0.05, 0.08), r), m.luck.any(0.022, 0.034), 0.014, Kit.tone([Kit.pale, Kit.wood, Kit.straw, Kit.pale, Kit.oak][k % 5], m.luck.any(0.9, 1.15)))
            }
            m.ball(c + V(0, 0, 1.5), V(0.52, 0.52, 0.07), Kit.straw, rough: 0.02)
            for s in 0..<4 { m.put(c, z: Float(s) * 90) { log(m, V(0.4, 0.4, 1.45), V(0.38, 0.38, 2.24), 0.05, Kit.wood) } }
            cone(m, c + V(0, 0, 2.14), 0.72, 0.64, rows: 4, wide: 0.24, thick: 0.055, rough: 0.011, Kit.tone(Kit.straw, 1.5)) { Kit.straw }
            m.ring(c + V(0, 0, 2.7), 0.11, 0.035, Kit.rope); m.rod(c + V(0, 0, 2.68), c + V(0, 0, 2.88), 0.065, 0.1, Kit.straw)
            arrows(m, c + V(0.42, 0.56, 1.5), foe); m.lamps.append(Lamp(at: c + V(0, 0, 1.85), color: V(3.2, 1.7, 0.5), reach: 1.2))
            m.put(c + V(0, 0, 1.62), z: -90) { banner(m, 0.85, foe, rim: nil, s: 0.9) }
        case 1:
            // A timber house on a stone foot, with a square floor and a shingle roof
            Kit.block(m, c, 0.64, 0.44, rows: 2, across: 3, field)
            m.box(c + V(0, 0, 0.47), V(0.66, 0.66, 0.045), Kit.tone(field, 1.1), r: 0.03)
            m.box(c + V(0, 0, 0.95), V(0.42, 0.42, 0.5), Kit.oak)
            for s in 0..<4 { m.put(c, z: Float(s) * 90) {
                for k in 0..<5 { m.box(V(-0.34 + Float(k) * 0.17, 0.44, 0.96), V(0.08, 0.035, 0.46), Kit.tone(Kit.wood, m.luck.any(0.86, 1.14)), r: 0.02) }
                m.box(V(0.45, 0.45, 0.96), V(0.085, 0.085, 0.48), Kit.pale, r: 0.03)
                for z in [0.57, 1.36] as [Float] { m.box(V(0, 0.47, z), V(0.42, 0.045, 0.055), Kit.pale, r: 0.02) }
                for x in [-0.45, 0.45] as [Float] { m.rod(V(x, 0.5, 1.02), V(x, 0.72, 1.4), 0.05, nil, Kit.pale) }
            } }
            m.slab(V(1, 1.47, 0.52), [SIMD2(-0.16, 0), SIMD2(0.16, 0), SIMD2(0.16, 0.4), SIMD2(0, 0.54), SIMD2(-0.16, 0.4)], 0.05, Kit.oak); m.ball(V(1.09, 1.53, 0.74), 0.03, Kit.iron)
            for (k, y) in [1.86, 1.76, 1.66].enumerated() { m.box(V(1, Float(y), 0.07 + Float(k) * 0.13), V(0.24, 0.1, 0.07 + Float(k) * 0.02), Kit.tone(field, m.luck.any(0.95, 1.1)), r: 0.03, rough: 0.008) }
            m.box(V(1.47, 1, 0.98), V(0.05, 0.14, 0.17), Kit.pale); m.box(V(1.5, 1, 0.98), V(0.04, 0.095, 0.125), Kit.lamp); m.box(V(1.53, 1, 0.98), V(0.02, 0.014, 0.13), Kit.oak); m.box(V(1.53, 1, 0.98), V(0.02, 0.1, 0.014), Kit.oak)
            Kit.lantern(m, V(1.36, 1.62, 0.95), 1.1)
            m.box(c + V(0, 0, 1.46), V(0.76, 0.76, 0.055), Kit.oak, r: 0.03)
            for s in 0..<4 { m.put(c, z: Float(s) * 90) {
                for k in 0..<8 { m.box(V(-0.63 + Float(k) * 0.18, 0.74, 1.66), V(0.083, 0.035, 0.17 + m.luck.any(0, 0.025)), Kit.tone(Kit.wood, m.luck.any(0.86, 1.16)), r: 0.025) }
                m.box(V(0, 0.77, 1.62), V(0.76, 0.03, 0.035), Kit.pale); m.box(V(0.74, 0.74, 1.7), V(0.075, 0.075, 0.26), Kit.pale, r: 0.03)
                m.rod(V(0.5, 0.5, 1.5), V(0.5, 0.5, 2.15), 0.06, nil, Kit.pale)
            } }
            m.lamps.append(Lamp(at: c + V(0, 0, 1.95), color: V(4, 2.1, 0.6), reach: 1.3))
            hip(m, c + V(0, 0, 2.1), 0.82, 0.72, rows: 5, shingle, ridge: Kit.pale)
            m.ball(c + V(0, 0, 2.87), 0.085, Kit.pale); m.rod(c + V(0, 0, 2.85), c + V(0, 0, 3.08), 0.035, 0.012, Kit.iron)
            arrows(m, c + V(0.3, 0.6, 1.62), foe)
            m.put(c + V(0, 0, 1.64), z: -90) { banner(m, 0.83, foe, rim: nil) }
        case 2:
            // A round stone tower with a toothed crown and copper on its roof
            drum(m, c, 0.7, 0.26, rows: 1, across: 12, Kit.dark, deep: 0.12)
            drum(m, c + V(0, 0, 0.24), 0.53, 1.14, rows: 5, across: 10, Kit.stone)
            for z in [0.72, 1.3] as [Float] { m.ring(c + V(0, 0, z), 0.535, 0.045, copper) }
            m.slab(V(1, 1.52, 0.24), [SIMD2(-0.23, 0), SIMD2(0.23, 0), SIMD2(0.23, 0.42), SIMD2(0, 0.63), SIMD2(-0.23, 0.42)], 0.06, Kit.tone(Kit.stone, 1.12)); m.slab(V(1, 1.55, 0.26), [SIMD2(-0.15, 0), SIMD2(0.15, 0), SIMD2(0.15, 0.36), SIMD2(0, 0.5), SIMD2(-0.15, 0.36)], 0.06, Kit.oak); m.ball(V(1.08, 1.62, 0.44), 0.03, copper)
            m.put(c, z: -8) { m.box(V(0.52, 0, 1), V(0.05, 0.14, 0.18), Kit.tone(Kit.stone, 1.12)); m.box(V(0.55, 0, 1), V(0.05, 0.09, 0.13), Kit.lamp); m.box(V(0.59, 0, 1), V(0.02, 0.013, 0.13), copper) }
            Kit.lantern(m, V(1.36, 1.56, 0.8), 1.2)
            // Stone feet carry the crown
            for k in 0..<12 { m.put(c, z: Float(k) * 30 + 15) { m.box(V(0.58, 0, 1.38), V(0.13, 0.065, 0.09), Kit.tone(Kit.dark, 1.1), r: 0.04) } }
            drum(m, c + V(0, 0, 1.45), 0.79, 0.26, rows: 1, across: 16, Kit.stone); m.ring(c + V(0, 0, 1.47), 0.79, 0.035, copper)
            for k in 0..<8 { m.put(c, z: Float(k) * 45 + 22.5) { m.box(V(0.73, 0, 1.79), V(0.085, 0.16, 0.12), Kit.tone(Kit.stone, m.luck.any(0.95, 1.1)), r: 0.04); m.box(V(0.73, 0, 1.92), V(0.1, 0.175, 0.03), copper, r: 0.025) } }
            for s in 0..<4 { m.put(c, z: Float(s) * 90) { m.rod(V(0.4, 0.4, 1.5), V(0.4, 0.4, 2.2), 0.06, nil, Kit.wood) } }
            m.lamps.append(Lamp(at: c + V(0, 0, 2), color: V(4.5, 2.4, 0.7), reach: 1.3))
            cone(m, c + V(0, 0, 2.15), 0.86, 0.82, rows: 6, tile) { m.luck.next() < 0.1 ? mint : tile }
            m.ring(c + V(0, 0, 2.16), 0.86, 0.035, copper); m.lathe(c + V(0, 0, 2.88), [SIMD2(0, 0), SIMD2(0.13, 0), SIMD2(0.05, 0.14), SIMD2(0, 0.14)], copper); m.ball(c + V(0, 0, 3.08), 0.075, copper)
            arrows(m, c + V(0.3, 0.55, 1.68), foe)
            for s in [0, 1] { m.put(c + V(0, 0, 1.66), z: Float(s) * -90) { banner(m, 0.85, foe, rim: copper, s: 0.9) } }
        default:
            drum(m, c, 0.74, 0.24, rows: 1, across: 12, Kit.tone(white, 0.8), deep: 0.12)
            Kit.block(m, c + V(0, 0, 0.2), 0.48, 1.15, rows: 5, across: 3, white)
            for s in 0..<4 { m.put(c + V(0, 0, 0.2), z: Float(s) * 90) { m.rod(V(0.49, 0.49, 0), V(0.53, 0.53, 1.2), 0.075, 0.065, Kit.wood); m.rod(V(0.5, 0.5, 0.8), V(0, 0.72, 1.2), 0.045, nil, Kit.oak); m.ring(V(0.5, 0.5, 0.3), 0.075, 0.025, Kit.gold) } }
            // Door and lamp on the lit side
            m.slab(V(1, 1.52, 0.22), [SIMD2(-0.15, 0), SIMD2(0.15, 0), SIMD2(0.15, 0.38), SIMD2(0, 0.52), SIMD2(-0.15, 0.38)], 0.05, Kit.oak); m.ball(V(1.08, 1.58, 0.42), 0.03, Kit.gold)
            m.slab(V(1, 1.49, 0.2), [SIMD2(-0.23, 0), SIMD2(0.23, 0), SIMD2(0.23, 0.42), SIMD2(0, 0.63), SIMD2(-0.23, 0.42)], 0.05, Kit.gold)
            Kit.lantern(m, V(1.33, 1.63, 0.72), 1.2)
            // The round floor, wider than the tower, with its parapet
            m.lathe(c + V(0, 0, 1.36), [SIMD2(0, 0), SIMD2(0.68, 0), SIMD2(0.8, 0.12), SIMD2(0, 0.12)], Kit.oak, r: 0.03)
            for k in 0..<18 { m.put(c + V(0, 0, 1.5), z: Float(k) * 20) { m.box(V(0.76, 0, 0.13), V(0.05, 0.122, 0.17 + m.luck.any(0, 0.03)), Kit.tone(Kit.wood, m.luck.any(0.85, 1.15)), r: 0.035) } }
            m.ring(c + V(0, 0, 1.56), 0.82, 0.03, Kit.iron); m.ring(c + V(0, 0, 1.73), 0.82, 0.03, Kit.gold)
            for s in 0..<4 { m.put(c, z: Float(s) * 90) { m.rod(V(0.44, 0.44, 1.5), V(0.44, 0.44, 2.14), 0.055, nil, Kit.wood) } }
            m.ball(c + V(0, 0, 1.55), V(0.5, 0.5, 0.08), Kit.straw); m.lamps.append(Lamp(at: c + V(0, 0, 1.95), color: V(4.5, 2.4, 0.7), reach: 1.3))
            Kit.spire(m, c + V(0, 0, 2.12), 0.8, 1.02, rows: 6, Kit.slate)
            // A little turret at either side
            for a in [135, -45] as [Float] { m.put(c, z: a) {
                let p = V(0.96, 0, 1.2)
                m.lathe(p - V(0, 0, 0.2), [SIMD2(0, 0), SIMD2(0.04, 0), SIMD2(0.2, 0.22), SIMD2(0, 0.22)], Kit.tone(white, 0.85), r: 0.02)
                drum(m, p, 0.21, 0.72, rows: 3, across: 7, white); m.ring(p + V(0, 0, 0.72), 0.22, 0.03, Kit.gold)
                m.put(p, z: a > 0 ? -60 : 60) { m.box(V(0.19, 0, 0.42), V(0.05, 0.05, 0.1), Kit.lamp, r: 0.03) }; Kit.spire(m, p + V(0, 0, 0.73), 0.28, 0.5, rows: 4, Kit.slate)
            } }
            for s in [0, 1] { m.put(c + V(0, 0, 1.62), z: Float(s) * -90) { banner(m, 0.87, foe, rim: Kit.gold) } }
        }
        return m
    }

    /// The arm: a cup with its boulder up at the left, the weight at the other end.
    static func arm(_ m: Model, _ low: V, _ high: V, _ t: Int) {
        m.rod(low, high, 0.115, 0.08, t == 0 ? bark : Kit.oak)
        for f in [0.3, 0.68] as [Float] { lash(m, low, high, f, 0.118 - f * 0.03, t == 3 ? Kit.rope : bands(t), turns: t == 1 ? 1 : 3) }
        if t == 0 {
            // A basket
            for k in 0..<5 { m.ring(high + V(0, 0, -0.08 + Float(k) * 0.055), 0.15 + Float(k) * 0.032, 0.036, Kit.tone(k % 2 == 0 ? Kit.pale : Kit.straw, 0.95)) }
            m.ball(high, V(0.2, 0.2, 0.12), Kit.oak)
        } else {
            m.melt(0.03) { m.ball(high, V(0.3, 0.3, 0.2), Kit.wood); m.ball(high + V(0, 0, 0.17), V(0.27, 0.27, 0.2), Kit.oak, cut: true) }
            m.ring(high + V(0, 0, 0.03), 0.27, 0.035, bands(t))
        }
        boulder(m, high + V(0, 0, 0.17), 0.24)
    }
    /// A boulder with dents and corners.
    static func boulder(_ m: Model, _ p: V, _ r: Float) {
        let k = Kit.tone(Kit.stone, m.luck.any(0.88, 1))
        m.melt(r * 0.35, rough: 0.01) {
            m.box(p, V(r * 0.72, r * 0.68, r * 0.68), k, r: r * 0.3)
            for i in 0..<4 { let a = Float(i) * 1.7 + m.luck.any(0, 1), z = m.luck.any(-0.3, 0.35); m.ball(p + V(cos(a) * 0.36, sin(a) * 0.36, z) * r, r * m.luck.any(0.56, 0.68), Kit.tone(k, m.luck.any(0.92, 1.06))) }
        }
    }
    static func thrower(_ t: Int) -> Model {
        let m = Model(), c = V(1, 1, 0)
        Kit.yard(m, 2)
        var low = V(1.55, 0.86, 0.72), high = V(0.3, 1.14, 1.98)
        func heap(_ p: V, _ s: Float) { for (x, y, z) in [(-0.08, -0.07, 0), (0.09, 0.04, 0), (-0.05, 0.1, 0), (0.02, 0, 0.08)] as [(Float, Float, Float)] { m.ball(p + V(x, y, z) * s, 0.1 * s, Kit.tone(Kit.stone, m.luck.any(0.7, 0.95)), rough: 0.01) } }
        switch t {
        case 0:
            // Crossed poles on a raft of logs, everything tied with rope
            low = V(1.5, 0.9, 0.62); high = V(0.38, 1.1, 1.72)
            for x in [0.42, 1.0, 1.58] as [Float] { log(m, V(x, 0.28, 0.13), V(x, 1.72, 0.13), 0.1, Kit.wood) }
            for y in [0.6, 1.4] as [Float] {
                log(m, V(0.2, y, 0.29), V(1.8, y, 0.29), 0.095); for x in [0.42, 1.58] as [Float] { lash(m, V(0.2, y, 0.29), V(1.8, y, 0.29), (x - 0.2) / 1.6, 0.1) }
                let a = V(0.55, y, 0.34), b = V(1.22, y, 1.46), d = V(1.5, y, 0.34), e = V(0.83, y, 1.46)
                log(m, a, b, 0.075); log(m, d, e, 0.075); m.put(V(1.025, y, 1.14), x: 90) { for k in -1...1 { m.ring(V(0, 0, Float(k) * 0.05), 0.1, 0.035, Kit.rope) } }
            }
            log(m, V(1.02, 0.42, 1.2), V(1.02, 1.58, 1.2), 0.06, Kit.wood)
            arm(m, low, high, t)
            // A net of stones
            m.rod(low, low - V(0, 0, 0.16), 0.03, nil, Kit.rope); heap(low - V(0, 0, 0.22), 1.35)
            for k in 0..<4 { m.put(low - V(0, 0, 0.18), z: Float(k) * 45) { m.put(.zero, x: 90) { m.ring(.zero, 0.235, 0.018, Kit.rope) } } }
            m.ring(low - V(0, 0, 0.18), 0.24, 0.02, Kit.rope)
        case 1:
            // A cart with great wheels, a gate of beams on it
            for k in 0..<11 { m.put(c, z: Float(k) * 360 / 11 + 8) { m.ball(V(0.84, 0, 0.05), V(0.12, 0.17, 0.1), Kit.tone(field, m.luck.any(0.8, 1.1)), rough: 0.012) } }
            for y in [0.56, 1.44] as [Float] { m.box(V(1, y, 0.42), V(0.78, 0.085, 0.085), Kit.pale, r: 0.03); for x in [0.28, 1.72] as [Float] { m.box(V(x, y, 0.42), V(0.045, 0.1, 0.1), Kit.iron, r: 0.025) } }
            for k in 0..<6 { m.box(V(0.45 + Float(k) * 0.22, 1, 0.49), V(0.1, 0.42, 0.035), Kit.tone(Kit.wood, m.luck.any(0.85, 1.12)), r: 0.02) }
            for (x, y) in [(0.5, 1.64), (1.5, 1.64), (0.5, 0.36), (1.5, 0.36)] as [(Float, Float)] { m.put(V(x, y, 0.34), x: 90) { wheel(m, 0.32) } }
            for y in [0.56, 1.44] as [Float] {
                m.box(V(1.05, y, 0.9), V(0.085, 0.075, 0.48), Kit.pale, r: 0.03); m.rod(V(0.55, y, 0.5), V(0.98, y, 1.1), 0.055, nil, Kit.wood); m.rod(V(1.55, y, 0.5), V(1.12, y, 1.1), 0.055, nil, Kit.wood)
                m.box(V(1.05, y, 1.3), V(0.11, 0.1, 0.09), Kit.iron, r: 0.035)
            }
            m.rod(V(1.05, 0.5, 1.3), V(1.05, 1.5, 1.3), 0.06, nil, Kit.iron)
            arm(m, low, high, t)
            // A crate of stones
            for z in [-0.2, -0.06] as [Float] { m.box(low + V(0, 0, z), V(0.22, 0.22, 0.062), Kit.tone(Kit.wood, m.luck.any(0.9, 1.1)), r: 0.02) }
            for (x, y) in [(-1, -1), (-1, 1), (1, -1), (1, 1)] as [(Float, Float)] { m.box(low + V(x * 0.21, y * 0.21, -0.11), V(0.04, 0.04, 0.17), Kit.iron, r: 0.015) }
            heap(low + V(0, 0, 0.06), 1.15)
        case 2:
            // A tread wheel winds the arm down; stone floor with a copper hoop
            drum(m, c, 0.84, 0.28, rows: 1, across: 16, Kit.stone, deep: 0.13); m.ring(c + V(0, 0, 0.06), 0.86, 0.035, copper)
            m.lathe(c + V(0, 0, 0.27), [SIMD2(0, 0), SIMD2(0.66, 0), SIMD2(0.66, 0.02), SIMD2(0, 0.02)], Kit.tone(Kit.stone, 0.85), r: 0.01)
            for y in [0.58, 1.3] as [Float] {
                m.rod(V(0.56, y, 0.32), V(1.05, y, 1.36), 0.09, 0.08, Kit.wood); m.rod(V(1.5, y, 0.32), V(1.05, y, 1.36), 0.09, 0.08, Kit.wood)
                m.ball(V(1.05, y, 1.36), 0.14, copper); for x in [0.56, 1.5] as [Float] { lash(m, V(x, y, 0.32), V(1.05, y, 1.36), 0.16, 0.092, copper, turns: 2) }
            }
            m.rod(V(1.05, 0.5, 1.36), V(1.05, 1.4, 1.36), 0.06, nil, copper)
            m.put(V(1.0, 1.6, 0.76), x: 90) {
                for z in [-0.11, 0.11] as [Float] { m.ring(V(0, 0, z), 0.46, 0.042, Kit.pale); for k in 0..<4 { m.put(V(0, 0, z), z: Float(k) * 45 + 10) { m.rod(V(-0.45, 0, 0), V(0.45, 0, 0), 0.026, nil, Kit.wood) } } }
                for k in 0..<20 { m.put(.zero, z: Float(k) * 18) { m.box(V(0.45, 0, 0), V(0.02, 0.05, 0.12), Kit.tone(Kit.wood, m.luck.any(0.85, 1.15)), r: 0.012) } }
                m.rod(V(0, 0, -0.2), V(0, 0, 0.3), 0.06, nil, copper); m.ball(V(0, 0, -0.19), 0.095, copper)
            }
            low.z += 0.06; high.z += 0.08
            arm(m, low, high, t)
            // A copper kettle of stones
            m.lathe(low - V(0, 0, 0.34), [SIMD2(0, 0), SIMD2(0.14, 0), SIMD2(0.24, 0.14), SIMD2(0.24, 0.32), SIMD2(0, 0.32)], copper, r: 0.03); m.ring(low - V(0, 0, 0.01), 0.25, 0.04, Kit.tone(copper, 1.15)); heap(low + V(0, 0, 0.03), 1.3)
        default:
            // A round stone floor under a heavy frame
            drum(m, c, 0.84, 0.28, rows: 1, across: 14, white, deep: 0.13); m.ring(c + V(0, 0, 0.27), 0.76, 0.03, Kit.gold)
            for k in 0..<7 { m.box(V(0.5 + Float(k) * 0.167, 1, 0.3), V(0.077, [0.42, 0.58, 0.64, 0.66, 0.64, 0.58, 0.42][k], 0.035), Kit.tone(Kit.pale, m.luck.any(0.85, 1.1)), r: 0.02) }
            for y in [0.62, 1.38] as [Float] {
                m.rod(V(0.58, y, 0.34), V(1.05, y, 1.3), 0.085, 0.075, Kit.wood); m.rod(V(1.5, y, 0.34), V(1.05, y, 1.3), 0.085, 0.075, Kit.wood); m.rod(V(0.74, y, 0.72), V(1.36, y, 0.72), 0.055, nil, Kit.oak)
                m.ball(V(1.05, y, 1.3), 0.13, Kit.gold); for x in [0.58, 1.5] as [Float] { lash(m, V(x, y, 0.34), V(1.05, y, 1.3), 0.16, 0.088, Kit.gold, turns: 2) }
                // Blue shields on the frame
                let e: Float = y > 1 ? 1 : -1
                m.slab(V(1.05, y + e * 0.1, 0.72), [SIMD2(-0.24, 0.22), SIMD2(0.24, 0.22), SIMD2(0.2, -0.1), SIMD2(0, -0.28), SIMD2(-0.2, -0.1)], 0.03, Kit.gold, r: 0.02); m.slab(V(1.05, y + e * 0.125, 0.72), [SIMD2(-0.19, 0.17), SIMD2(0.19, 0.17), SIMD2(0.155, -0.08), SIMD2(0, -0.22), SIMD2(-0.155, -0.08)], 0.03, Kit.slate, r: 0.02); m.ball(V(1.05, y + e * 0.16, 0.73), V(0.07, 0.03, 0.07), Kit.gold)
            }
            m.rod(V(1.05, 0.55, 1.3), V(1.05, 1.45, 1.3), 0.06, nil, Kit.iron)
            arm(m, low, high, t)
            m.box(low - V(0, 0, 0.1), V(0.23, 0.23, 0.2), Kit.iron, r: 0.05, taper: 0.5); m.ring(low + V(0, 0, 0.08), 0.24, 0.03, Kit.gold); heap(low + V(0, 0, 0.12), 1)
        }
        // Boulders ready at the front, and a lamp from the second step on
        for (p, r) in [(V(0.36, 1.74, 0.17), 0.17), (V(0.68, 1.84, 0.14), 0.13), (V(1.78, 0.5, 0.15), 0.15)] as [(V, Float)] { boulder(m, p, r) }
        if t > 0 { m.rod(V(1.82, 1.82, 0), V(1.82, 1.82, 0.36), 0.045, 0.038, Kit.oak); Kit.lantern(m, V(1.82, 1.82, 0.44), 1.15) }
        return m
    }
    /// A wooden wheel round z, with an iron tyre.
    static func wheel(_ m: Model, _ r: Float) {
        m.ring(.zero, r - 0.03, 0.05, Kit.oak); m.ring(.zero, r, 0.032, Kit.iron)
        m.lathe(V(0, 0, -0.03), [SIMD2(0, 0), SIMD2(r - 0.06, 0), SIMD2(r - 0.06, 0.06), SIMD2(0, 0.06)], Kit.wood, r: 0.01)
        for k in 0..<3 { m.put(.zero, z: Float(k) * 60 + 15) { m.box(.zero, V(r - 0.06, 0.035, 0.06), Kit.pale, r: 0.02) } }
        m.ball(.zero, V(0.085, 0.085, 0.1), Kit.iron)
    }
    /// Joined at -x, +x, -y, +y like `BuildingArt.wallPiece`. Each piece ends at the edge of its square, where its neighbour goes on.
    static func wall(_ t: Int, _ mask: Int) -> Model {
        // Straight pieces are low and plain, so that corners, ends and gates of the line stand out
        let m = Model(), isStraight = mask == 3 || mask == 12, mid: Float = isStraight ? 0.2525 : 0.36, long: Float = isStraight ? 0.25 : 0.1425
        for (i, s) in [(0, 90), (1, 270), (2, 180), (3, 0)] as [(Int, Float)] where mask >> i & 1 == 1 { m.put(V(0.5, 0.5, 0), z: s) {
            switch t {
            case 0:
                // Withies go round the stakes, now on this side, now on the other; halfway between two stakes they cross
                for k in (isStraight ? 0 : 1)..<4 {
                    let y = 0.0625 + Float(k) * 0.125, h = 0.56 + m.luck.any(-0.02, 0.05)
                    m.rod(V(0, y, 0), V(0, y, h), 0.046, 0.042, Kit.tone(bark, m.luck.any(0.85, 1.1))); m.rod(V(0, y, h), V(0, y, h + 0.1), 0.044, 0.008, Kit.pale)
                    for r in 0..<6 {
                        let z = 0.06 + Float(r) * 0.084, e: Float = (k + r) % 2 == 0 ? 0.05 : -0.05, k = Kit.tone(Kit.pale, [0.92, 0.78, 1, 0.8, 0.95, 1.05][r] * m.luck.any(0.95, 1.05))
                        m.rod(V(0, y - 0.0625, z), V(e, y, z), 0.045, nil, k); m.rod(V(e, y, z), V(0, y + 0.0625, z), 0.045, nil, k)
                    }
                }
            case 1:
                for e in isStraight ? [-0.125, 0.125] : [0] as [Float] { m.box(V(0, mid + e, 0.07), V(0.17, isStraight ? 0.122 : long, 0.08), Kit.tone(field, m.luck.any(0.8, 1.05)), r: 0.045, rough: 0.01) }
                for k in (isStraight ? 0 : 1)..<4 {
                    let y = 0.0625 + Float(k) * 0.125, h = 0.6 + m.luck.any(-0.025, 0.03), k = Kit.tone(Kit.wood, m.luck.any(0.84, 1.14))
                    m.rod(V(0, y, 0.1), V(0, y, h), 0.068, 0.066, k); m.rod(V(0, y, h), V(0, y, h + 0.13), 0.064, 0.01, Kit.tone(Kit.pale, 1.05))
                    for e in [-1, 1] as [Float] { m.ball(V(e * 0.115, y, 0.43), 0.02, Kit.iron) }
                }
                for e in [-1, 1] as [Float] { m.box(V(e * 0.08, mid, 0.43), V(0.03, long, 0.05), Kit.pale, r: 0.015) }
            default:
                let k = t == 2 ? Kit.stone : white
                m.box(V(0, mid, 0.27), V(0.19, long, 0.27), Kit.tone(Kit.mortar, t == 2 ? 1 : 1.4))
                for r in 0..<3 { for e in [-1, 1] as [Float] {
                    // The middle row shows its joint at another place
                    let cuts: [(Float, Float)] = !isStraight ? [(mid, long)] : r == 1 ? [(0.065, 0.06), (0.25, 0.12), (0.4375, 0.0625)] : [(0.1275, 0.122), (0.3775, 0.122)]
                    for (y, l) in cuts { m.box(V(e * 0.16, y, 0.09 + Float(r) * 0.17), V(0.07, l, 0.08), Kit.tone(k, m.luck.any(0.82, 1.08)), r: 0.03, rough: 0.006) }
                } }
                if t == 2 {
                    m.box(V(0, mid, 0.57), V(0.26, long, 0.045), Kit.tone(Kit.stone, 1.12), r: 0.03)
                    // Teeth, each under a copper cap
                    if isStraight { m.box(V(0, 0.25, 0.69), V(0.17, 0.125, 0.1), Kit.tone(Kit.stone, m.luck.any(0.95, 1.08)), r: 0.035, rough: 0.006); m.box(V(0, 0.25, 0.805), V(0.2, 0.15, 0.032), Kit.tone(copper, 0.9), r: 0.028) }
                } else {
                    // A small roof of slate with a golden ridge
                    for e in [-1, 1] as [Float] { m.put(V(e * 0.15, mid, 0.615), y: e * 38) { for y in isStraight ? [-0.125, 0.125] : [0] as [Float] { m.box(V(0, y, 0), V(0.17, isStraight ? 0.123 : long, 0.035), Kit.tone(Kit.slate, m.luck.any(0.88, 1.14)), r: 0.025) } } }
                    m.box(V(0, mid, 0.72), V(0.045, long, 0.035), Kit.gold, r: 0.03)
                }
            }
        } }
        if isStraight { return m }
        let c = V(0.5, 0.5, 0)
        func peak(_ z: Float, _ half: Float, _ high: Float, _ mat: Mat) { 
            m.lathe(c + V(0, 0, z), [SIMD2(0, 0), SIMD2(half * 0.9, 0), SIMD2(0, high * 0.9)], Kit.tone(mat, 0.7))
            for s in 0..<4 { m.put(c + V(0, 0, z), z: Float(s) * 90) { m.put(V(0, half - 0.02, 0), x: 90 - atan2(high, half) * 180 / .pi) { m.slab(.zero, [SIMD2(0, simd_length(SIMD2(half, high))), SIMD2(half, 0), SIMD2(-half, 0)], 0.022, Kit.tone(mat, m.luck.any(0.94, 1.08))) } } }
        }
        switch t {
        case 0:
            // Three logs in one bundle, held by stones
            for k in 0..<4 { m.put(c, z: Float(k) * 90 + 45) { m.ball(V(0.27, 0, 0.03), V(0.1, 0.13, 0.085), Kit.tone(field, m.luck.any(0.8, 1.05)), rough: 0.01) } }
            for (k, h) in [(0, 0.8), (1, 0.7), (2, 0.74)] as [(Int, Float)] {
                let a = Float(k) * 2.094 + 3.4, p = c + V(cos(a), sin(a), 0) * 0.092
                m.rod(p, p + V(0, 0, h), 0.1, 0.094, Kit.tone(bark, m.luck.any(0.92, 1.1))); m.rod(p + V(0, 0, h), p + V(0, 0, h + 0.13), 0.09, 0.012, Kit.pale)
            }
            for z in [0.24, 0.29, 0.58, 0.63] as [Float] { m.ring(c + V(0, 0, z), 0.178, 0.032, Kit.tone(Kit.rope, m.luck.any(0.92, 1.06))) }
        case 1:
            Kit.block(m, c, 0.23, 0.72, rows: 3, across: 2, field)
            m.box(c + V(0, 0, 0.76), V(0.3, 0.3, 0.05), Kit.pale, r: 0.03); peak(0.8, 0.29, 0.24, shingle); m.ball(c + V(0, 0, 1.03), 0.055, Kit.iron)
        case 2:
            Kit.block(m, c, 0.25, 0.8, rows: 4, across: 2, Kit.stone, wide: 0.1)
            m.box(c + V(0, 0, 0.85), V(0.33, 0.33, 0.055), Kit.tone(Kit.stone, 1.12), r: 0.04); m.box(c + V(0, 0, 0.92), V(0.28, 0.28, 0.035), copper, r: 0.03); peak(0.94, 0.25, 0.17, copper); m.ball(c + V(0, 0, 1.12), 0.07, copper)
        default:
            Kit.block(m, c, 0.25, 0.86, rows: 4, across: 2, white, wide: 0.1)
            m.box(c + V(0, 0, 0.9), V(0.33, 0.33, 0.05), Kit.gold, r: 0.035); peak(0.94, 0.3, 0.3, Kit.slate); m.ball(c + V(0, 0, 1.25), 0.08, Kit.gold)
        }
        return m
    }
    static let brass = Mat(color: rgb(0xDDA53C), stuff: .metal, shine: 0.5)
    static func fire(_ hex: UInt32) -> Mat { Mat(color: rgb(hex), stuff: .glow) }
    /// The burning glass in its ring, hotter towards its middle; it looks along z, and -x is up.
    static func lens(_ m: Model, _ r: Float, _ t: Int) {
        let ring = t == 3 ? Kit.gold : brass, n = [0, 0, 8, 12][t]
        m.ring(.zero, r + 0.04, 0.075, ring)
        if t > 0 { m.ring(V(0, 0, 0.07), r + 0.02, 0.03, Kit.tone(ring, 1.15)) }
        m.ball(.zero, V(r, r, 0.06), fire(0xE8761C)); m.ball(.zero, V(r * 0.84, r * 0.84, 0.085), fire(0xFF9C2A))
        // A sun is cut into the better glasses
        for k in 0..<n { m.put(.zero, z: Float(k) * 360 / Float(n)) { m.ball(V(r * 0.6, 0, 0.055), V(r * 0.33, r * (t == 3 ? 0.08 : 0.11), 0.055), fire(0xFFD661)) } }
        m.ball(.zero, V(r * 0.52, r * 0.52, 0.115), fire(0xFFC445)); m.ball(.zero, V(r * 0.3, r * 0.3, 0.135), fire(0xFFF0B0))
        m.ball(V(-r * 0.5, r * 0.42, 0.075), V(r * 0.2, r * 0.13, 0.05), fire(0xFFFBE8)); m.ball(V(-r * 0.24, r * 0.66, 0.06), V(r * 0.07, r * 0.07, 0.04), fire(0xFFFBE8))
        // Rays round the ring
        for k in 0..<n { m.put(.zero, z: (Float(k) + 0.5) * 360 / Float(n)) { let l: Float = t == 3 && k % 2 == 1 ? 0.06 : t == 3 ? 0.12 : 0.2; m.rod(V(r + 0.1, 0, 0), V(r + 0.1 + l, 0, 0), 0.055, 0.012, t == 2 ? copper : Kit.gold) } }
    }
    static func sunglass(_ t: Int) -> Model {
        let m = Model(), c = V(1, 1, 0), r: Float = [0.42, 0.48, 0.52, 0.55][t], z: Float = [1.7, 1.86, 2, 2.04][t], wide = r + 0.17
        Kit.yard(m, 2)
        /// An open arc of metal under the glass.
        func fork(_ q: Float, _ thick: Float, _ mat: Mat) { for k in 0..<12 { func at(_ k: Int) -> V { let a = Float(k) * .pi / 12; return V(0, cos(a) * q, z - sin(a) * q) }; m.rod(at(k), at(k + 1), thick, nil, mat) } }
        if t == 0 { for (x, y, r) in [(0.4, 1.66, 0.14), (0.62, 1.8, 0.1), (1.7, 0.42, 0.13), (1.72, 1.66, 0.11)] as [(Float, Float, Float)] { boulder(m, V(x, y, r * 0.8), r) } }
        m.put(c, z: 74) {
            switch t {
            case 0:
                // A forked trunk turns in a great stump
                m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.56, 0), SIMD2(0.44, 0.12), SIMD2(0.42, 0.4), SIMD2(0, 0.4)], bark, r: 0.04)
                m.lathe(V(0, 0, 0.42), [SIMD2(0, 0), SIMD2(0.4, 0), SIMD2(0.4, 0.03), SIMD2(0, 0.03)], Kit.pale, r: 0.01); for q in [0.2, 0.3] as [Float] { m.ring(V(0, 0, 0.452), q, 0.012, Kit.wood) }
                for k in 0..<5 { m.put(.zero, z: Float(k) * 72 + 20) { m.rod(V(0.38, 0, 0.16), V(0.7, 0.05, 0.02), 0.1, 0.05, bark) } }
                m.rod(V(0, 0, 0.4), V(0, 0, 1.06), 0.13, 0.12, Kit.wood)
                for e in [-1, 1] as [Float] {
                    m.rod(V(0, 0, 1.02), V(0, e * wide, z - 0.18), 0.1, 0.075, Kit.wood); m.rod(V(0, e * wide, z - 0.18), V(0, e * (wide + 0.03), z + 0.24), 0.075, 0.06, Kit.wood); m.ball(V(0, e * (wide + 0.03), z + 0.27), V(0.055, 0.055, 0.03), Kit.pale)
                    for k in -1...1 { m.put(V(0, e * (wide - 0.05), z + Float(k) * 0.05)) { m.ring(.zero, 0.1, 0.03, Kit.rope) } }
                }
                // The bar to turn it by
                log(m, V(0.12, -0.84, 0.66), V(0.12, 0.84, 0.66), 0.06); for k in 0..<4 { m.ring(V(0.02, 0, 0.58 + Float(k) * 0.052), 0.17, 0.03, Kit.tone(Kit.rope, m.luck.any(0.9, 1.08))) }
            case 1:
                // A turntable of planks on field stone, with bars to push
                drum(m, .zero, 0.76, 0.34, rows: 2, across: 12, field, deep: 0.1)
                m.lathe(V(0, 0, 0.35), [SIMD2(0, 0), SIMD2(0.66, 0), SIMD2(0.66, 0.09), SIMD2(0, 0.09)], Kit.oak, r: 0.02); m.ring(V(0, 0, 0.4), 0.67, 0.035, Kit.iron)
                for k in 0..<7 { m.box(V(-0.51 + Float(k) * 0.17, 0, 0.46), V(0.079, [0.36, 0.52, 0.6, 0.62, 0.6, 0.52, 0.36][k], 0.025), Kit.tone(Kit.wood, m.luck.any(0.86, 1.14)), r: 0.015) }
                for k in 0..<4 { m.put(V(0, 0, 0.56), z: Float(k) * 90 + 45) { m.rod(V(0.2, 0, 0), V(0.86, 0, 0), 0.045, nil, Kit.pale); m.ball(V(0.86, 0, 0), 0.06, Kit.pale) } }
                for e in [-1, 1] as [Float] {
                    m.box(V(0, e * wide, 1.21), V(0.085, 0.075, 0.77), Kit.pale, r: 0.03); m.box(V(0, e * wide, z), V(0.115, 0.1, 0.1), Kit.iron, r: 0.04)
                    m.rod(V(0.34, e * wide * 0.9, 0.5), V(0.04, e * wide, 1.16), 0.055, nil, Kit.wood); m.rod(V(-0.34, e * wide * 0.9, 0.5), V(-0.04, e * wide, 1.16), 0.055, nil, Kit.wood)
                    peakCap(m, V(0, e * wide, 2.0))
                }
                m.box(V(0, 0, 1.06), V(0.06, wide, 0.07), Kit.oak, r: 0.025)
            case 2:
                drum(m, .zero, 0.8, 0.24, rows: 1, across: 14, Kit.dark, deep: 0.12); drum(m, V(0, 0, 0.22), 0.56, 0.54, rows: 3, across: 11, Kit.stone); m.ring(V(0, 0, 0.3), 0.57, 0.04, copper)
                cone(m, V(0, 0, 0.74), 0.74, 0.62, rows: 4, tile) { m.luck.next() < 0.1 ? mint : tile }
                m.ring(V(0, 0, 0.75), 0.74, 0.035, copper)
                m.lathe(V(0, 0, 1.08), [SIMD2(0, 0), SIMD2(0.24, 0), SIMD2(0.13, 0.16), SIMD2(0, 0.16)], copper, r: 0.03); fork(wide + 0.03, 0.062, copper)
                for e in [-1, 1] as [Float] { m.ball(V(0, e * (wide + 0.02), z), 0.11, copper); m.rod(V(0, e * (wide + 0.02), z), V(0, e * (wide + 0.04), z + 0.28), 0.06, 0.02, copper) }
            default:
                drum(m, .zero, 0.82, 0.22, rows: 1, across: 14, Kit.tone(white, 0.85), deep: 0.12); m.ring(V(0, 0, 0.22), 0.72, 0.03, Kit.gold); drum(m, V(0, 0, 0.2), 0.5, 0.6, rows: 3, across: 10, white)
                // Pillars under the edge of the roof
                for k in 0..<6 { m.put(.zero, z: Float(k) * 60 + 30) { m.rod(V(0.66, 0, 0.24), V(0.66, 0, 0.78), 0.055, nil, white); m.ring(V(0.66, 0, 0.28), 0.06, 0.026, Kit.gold); m.ring(V(0.66, 0, 0.74), 0.06, 0.026, Kit.gold) } }
                m.lathe(V(0, 0, 0.78), [SIMD2(0, 0), SIMD2(0.76, 0), SIMD2(0.76, 0.05), SIMD2(0, 0.05)], Kit.gold, r: 0.02); cone(m, V(0, 0, 0.82), 0.78, 0.58, rows: 4, Kit.slate) { Kit.slate }
                m.lathe(V(0, 0, 1.08), [SIMD2(0, 0), SIMD2(0.24, 0), SIMD2(0.12, 0.1), SIMD2(0, 0.1)], Kit.gold, r: 0.03)
                // A whole ring stands round the glass
                m.put(V(0, 0, z), y: 90) { m.ring(.zero, 0.84, 0.05, Kit.gold) }
                for e in [-1, 1] as [Float] { m.rod(V(0, e * (r + 0.1), z), V(0, e * 0.84, z), 0.045, nil, Kit.gold); m.ball(V(0, e * 0.84, z), 0.1, Kit.slate) }
                m.ball(V(0, 0, z + 0.86), 0.09, Kit.slate); m.rod(V(0, 0, z + 0.9), V(0, 0, z + 1.1), 0.045, 0.012, Kit.gold)
            }
            m.put(V(0, 0, z), y: 66) { lens(m, r, t); m.lamps.append(Lamp(at: m.place(V(0, 0, 0.42)), color: V(5, 2.7, 0.7) * (0.8 + Float(t) * 0.12), reach: 1.9)) }
        }
        return m
    }
    static func peakCap(_ m: Model, _ p: V) { m.box(p, V(0.12, 0.11, 0.035), Kit.iron, r: 0.025); m.ball(p + V(0, 0, 0.07), 0.06, Kit.iron) }
    /// A small kite on its line; it faces the one who looks.
    static func flyer(_ m: Model, _ from: V, _ p: V, _ t: Int, _ foe: Bool) {
        let s: Float = [0.95, 1.05, 1.15, 1.25][t], rim = t < 2 ? Kit.pale : bands(t), sag = (from + p) / 2 - V(0, 0, 0.1)
        m.rod(from, sag, 0.014, nil, Kit.rope); m.rod(sag, p, 0.014, nil, Kit.rope)
        m.put(p, z: -45, y: 18, scale: s) {
            let top = SIMD2<Float>(0, 0.34), right = SIMD2<Float>(0.27, 0.08), left = SIMD2<Float>(-0.27, 0.08), low = SIMD2<Float>(0, -0.42), cream = Mat(color: rgb(0xF6EAD0), stuff: .cloth)
            m.slab(.zero, [top, right, low], 0.022, Kit.cloth(foe)); m.slab(.zero, [top, low, left], 0.022, cream)
            func stick(_ a: SIMD2<Float>, _ b: SIMD2<Float>, _ r: Float) { m.rod(V(a.x, 0.01, a.y), V(b.x, 0.01, b.y), r, nil, rim) }
            stick(top, low, 0.022); stick(left, right, 0.022)
            if t > 0 { for (a, b) in [(top, right), (right, low), (low, left), (left, top)] { stick(a, b, 0.024) } }
            if t > 1 { m.ball(V(0, 0.03, 0.08), V(0.075, 0.035, 0.075), rim) }
            // Its tail with bows
            var q = V(0, 0, -0.42)
            for k in 0..<(3 + t / 2) { let n = V(k % 2 == 0 ? 0.08 : -0.05, 0, -0.56 - Float(k) * 0.14); m.rod(q, n, 0.014, nil, Kit.rope); for e in [-1, 1] as [Float] { m.put(n, y: e * 25) { m.ball(V(e * 0.05, 0, 0), V(0.055, 0.02, 0.034), k % 2 == 0 ? Kit.cloth(foe) : cream) } }; q = n }
        }
    }
    /// The giant crossbow: x is the way the lance flies, y along the bow.
    static func crossbow(_ m: Model, _ t: Int, _ foe: Bool) {
        let limb = [bark, Kit.wood, copper, Kit.gold][t], band = bands(t)
        if t == 0 { log(m, V(-0.68, 0, 0), V(0.72, 0, 0), 0.095, Kit.wood) } else {
            m.box(V(0.05, 0, 0), V(0.76, 0.085, 0.075), Kit.wood, r: 0.03); for e in [-1, 1] as [Float] { m.box(V(0.05, e * 0.075, 0.08), V(0.72, 0.025, 0.03), t == 1 ? Kit.pale : band, r: 0.015) }
            for x in [-0.45, 0.2, 0.74] as [Float] { m.box(V(x, 0, 0), V(0.035, 0.105, 0.095), band, r: 0.02) }
        }
        func at(_ f: Float, _ e: Float) -> V { V(0.6 - 0.5 * f * f + (t > 1 ? 3.4 * pow(max(0, f - 0.7), 2) : 0), e * (0.04 + 0.98 * f), 0.05) }
        for e in [-1, 1] as [Float] {
            for k in 0..<10 { let f = Float(k) / 10; m.rod(at(f, e), at(f + 0.1, e), 0.1 - f * 0.05, 0.1 - (f + 0.1) * 0.05, limb) }
            for f in t == 0 ? [0.14, 0.2, 0.55, 0.6] : [0.18, 0.5, 0.78] as [Float] { lash(m, at(f - 0.05, e), at(f + 0.05, e), 0.5, 0.1 - f * 0.05, t == 2 ? Kit.tone(Kit.iron, 1.1) : t == 3 ? Kit.slate : band, turns: 1) }
            if t > 0 { m.ball(at(1, e), 0.062, t == 3 ? Kit.slate : band) }
            m.rod(at(0.97, e), V(-0.3, 0, 0.12), 0.018, nil, Kit.tone(Kit.rope, 1.15))
            // Handles to wind the string back
            m.rod(V(-0.56, 0, 0), V(-0.56, e * 0.24, 0), 0.06, nil, t == 0 ? Kit.pale : band)
            if t > 0 { m.put(V(-0.56, e * 0.25, 0), x: 90) { wheel(m, 0.19) } } else { m.rod(V(-0.56, e * 0.2, -0.16), V(-0.56, e * 0.2, 0.16), 0.035, nil, Kit.pale) }
        }
        for y in t == 3 ? [-0.15, 0, 0.15] : [0] as [Float] {
            let long: Float = y == 0 ? 1.08 : 0.86, r: Float = t == 3 ? 0.042 : 0.05, z: Float = 0.15
            m.rod(V(-0.3, y, z), V(long, y, z), r, nil, Kit.pale); m.rod(V(long, y, z), V(long + 0.3, y, z), r * 2.1, 0.008, t == 0 ? Kit.tone(Kit.stone, 1.05) : Mat(color: rgb(0xC9D3DC), stuff: .metal, shine: 0.5))
            lash(m, V(long - 0.1, y, z), V(long, y, z), 0.6, r, band, turns: 2)
            for a in [0, 120, 240] as [Float] { m.put(V(-0.2, y, z), x: a) { m.box(V(0, 0, 0.075), V(0.13, 0.014, 0.065), Kit.cloth(foe), r: 0.01) } }
        }
    }
    static func kite(_ t: Int, _ foe: Bool) -> Model {
        let m = Model(), c = V(1, 1, 0), z: Float = [1.12, 1.24, 1.42, 1.66][t]
        Kit.yard(m, 2)
        switch t {
        case 0:
            // Four logs lean together on a square of logs
            for s in 0..<4 { m.put(c, z: Float(s) * 90) { log(m, V(-0.78, 0.58, 0.1 + Float(s % 2) * 0.12), V(0.78, 0.58, 0.1 + Float(s % 2) * 0.12), 0.09); let a = V(0.58, 0.58, 0.1), b = V(0.06, 0.06, z - 0.06); log(m, a, b, 0.085, Kit.wood); lash(m, a, b, 0.16, 0.085) } }
            for k in 0..<4 { m.ring(c + V(0, 0, z - 0.34 + Float(k) * 0.055), 0.2 - Float(k) * 0.022, 0.035, Kit.tone(Kit.rope, m.luck.any(0.9, 1.08))) }
        case 1:
            // A timber frame on field stone
            Kit.block(m, c, 0.7, 0.34, rows: 2, across: 4, field); m.box(c + V(0, 0, 0.37), V(0.72, 0.72, 0.045), Kit.tone(field, 1.1), r: 0.03)
            for s in 0..<4 { m.put(c, z: Float(s) * 90) { m.rod(V(0.5, 0.5, 0.4), V(0.16, 0.16, z - 0.1), 0.085, 0.075, Kit.pale); m.box(V(0, 0.42, 0.62), V(0.42, 0.05, 0.05), Kit.wood, r: 0.02); m.box(V(0.5, 0.5, 0.46), V(0.11, 0.11, 0.06), Kit.iron, r: 0.03) } }
            m.box(c + V(0, 0, z - 0.14), V(0.25, 0.25, 0.05), Kit.iron, r: 0.03)
        case 2:
            // A round bastion with copper teeth
            drum(m, c, 0.8, 0.22, rows: 1, across: 14, Kit.dark, deep: 0.12); drum(m, c + V(0, 0, 0.2), 0.62, 0.56, rows: 3, across: 12, Kit.stone); m.ring(c + V(0, 0, 0.3), 0.63, 0.04, copper)
            drum(m, c + V(0, 0, 0.74), 0.72, 0.14, rows: 1, across: 14, Kit.tone(Kit.stone, 1.08))
            for k in 0..<8 { m.put(c, z: Float(k) * 45 + 10) { m.box(V(0.64, 0, 0.94), V(0.08, 0.14, 0.09), Kit.tone(Kit.stone, m.luck.any(0.95, 1.08)), r: 0.03); m.box(V(0.64, 0, 1.045), V(0.1, 0.16, 0.03), copper, r: 0.025) } }
            m.lathe(c + V(0, 0, 0.86), [SIMD2(0, 0), SIMD2(0.3, 0), SIMD2(0.12, 0.44), SIMD2(0, 0.44)], copper, r: 0.03)
        default:
            // A white tower with a skirt of slate
            drum(m, c, 0.82, 0.2, rows: 1, across: 14, Kit.tone(white, 0.85), deep: 0.12); Kit.block(m, c + V(0, 0, 0.18), 0.5, 0.7, rows: 3, across: 3, white)
            for s in 0..<4 { m.put(c, z: Float(s) * 90) { m.box(V(0.5, 0.5, 0.52), V(0.075, 0.075, 0.34), Kit.gold, r: 0.03) } }
            m.box(c + V(0, 0, 0.88), V(0.7, 0.7, 0.035), Kit.gold, r: 0.025); hip(m, c + V(0, 0, 0.9), 0.72, 0.62, rows: 4, Kit.slate, ridge: Kit.gold)
            m.lathe(c + V(0, 0, 1.3), [SIMD2(0, 0), SIMD2(0.24, 0), SIMD2(0.13, 0.3), SIMD2(0, 0.3)], Kit.gold, r: 0.03)
            m.put(c + V(0, 0, 0.76)) { banner(m, 0.58, foe, rim: Kit.gold, s: 0.75) }; m.put(c + V(0, 0, 0.76), z: -90) { banner(m, 0.58, foe, rim: Kit.gold, s: 0.75) }
        }
        m.ball(c + V(0, 0, z), 0.13, t == 0 ? Kit.rope : bands(t))
        flyer(m, c + V(0.12, -0.1, z), V(1.62, 0.42, z + 1.12), t, foe)
        m.put(c + V(0, 0, z + 0.1), z: 148) { m.put(.zero, y: -34) { crossbow(m, t, foe) } }
        return m
    }
    /// A thicket of thorns that lives: arches round its heart, and tendrils that whip and curl.
    static func bramble(_ t: Int) -> Model {
        let m = Model(), c = V(1, 1, 0), foot: Float = [0.02, 0.12, 0.3, 0.32][t], isLast = t == 3
        let vine = Mat(color: [rgb(0x7D7A38), rgb(0x5F8038), rgb(0x3F7D48), rgb(0x8450C8)][t], stuff: .leaf, shine: 0.3), leaf = Mat(color: [rgb(0x86B23E), rgb(0x5FA03C), rgb(0x3C9455), rgb(0x5B3FA8)][t], stuff: .leaf, shine: 0.25)
        let spike = [Kit.pale, Kit.tone(Kit.pale, 1.15), copper, Kit.gold][t], berry = isLast ? Kit.lamp : Mat(color: rgb(0xE5284A), shine: 0.9)
        Kit.yard(m, 2)
        switch t {
        case 0:
            for k in 0..<3 { m.put(c, z: Float(k) * 120 + 40) { log(m, V(0.62, 0, 0), V(-0.1, 0.03, 1.2), 0.06) } }
            for k in 0..<3 { m.ring(c + V(0, 0, 0.98 + Float(k) * 0.05), 0.12, 0.035, Kit.rope) }
        case 1:
            for k in 0..<14 { m.put(c, z: Float(k) * 360 / 14) { m.ball(V(0.82, 0, 0.07), V(0.12, 0.17, 0.13), Kit.tone(field, m.luck.any(0.8, 1.08)), rough: 0.012) } }
            for s in 0..<4 { m.put(c, z: Float(s) * 90) { m.box(V(0.6, 0.6, 0.38), V(0.075, 0.075, 0.38), Kit.pale, r: 0.03); m.box(V(0.6, 0.6, 0.79), V(0.095, 0.095, 0.035), Kit.iron, r: 0.02); m.box(V(0, 0.6, 0.52), V(0.6, 0.035, 0.05), Kit.wood, r: 0.02) } }
        case 2:
            drum(m, c, 0.86, 0.34, rows: 2, across: 15, Kit.stone, deep: 0.13); m.ring(c + V(0, 0, 0.33), 0.84, 0.05, copper)
            for k in 0..<4 { m.put(c, z: Float(k) * 90 + 45) { m.rod(V(0.58, 0, 0.3), V(0, 0, 1.55), 0.04, nil, copper) } }
            m.ball(c + V(0, 0, 1.58), 0.11, copper)
        default:
            drum(m, c, 0.86, 0.36, rows: 2, across: 15, white, deep: 0.13); m.ring(c + V(0, 0, 0.35), 0.84, 0.055, Kit.gold)
            for k in 0..<6 { m.put(c, z: Float(k) * 60 + 15) { m.box(V(0.83, 0, 0.22), V(0.07, 0.07, 0.24), Kit.slate, r: 0.03); m.ball(V(0.83, 0, 0.52), 0.085, Kit.gold) } }
        }
        m.ball(c + V(0, 0, foot), V(0.66, 0.66, 0.4), Kit.tone(leaf, 0.45))
        func thorn(_ p: V, _ d: V, _ s: Float) { m.rod(p, p + d * s, 0.24 * s, 0.004, spike) }
        // Arches, each a little over the next
        for k in 0..<11 {
            let a = Float(k) * 0.571 + m.luck.any(-0.1, 0.1), q: Float = k % 2 == 0 ? 0.64 : 0.46, h = m.luck.any(0.4, 0.52) + (k % 2 == 0 ? 0 : 0.26), r: Float = 0.072
            func at(_ f: Float) -> V { let b = a + f * (k % 2 == 0 ? 1.5 : 2.2); return c + V(cos(b) * q, sin(b) * q, foot + sin(f * .pi) * h) }
            let k = Kit.tone(vine, m.luck.any(0.8, 1.1))
            for i in 0..<12 {
                let f = Float(i) / 12, p = at(f); m.rod(p, at(f + 1 / 12), r, nil, k)
                if i > 0 { let out = simd_normalize(V(p.x - 1, p.y - 1, 0)); thorn(p, simd_normalize(out * (i % 2 == 0 ? 1 : 0.15) + V(0, 0, i % 2 == 0 ? 0.35 : 1)), 0.17) }
            }
        }
        for _ in 0..<110 {
            let a = m.luck.any(0, 360), up = m.luck.any(0.05, 1.35), g = Kit.tone(leaf, m.luck.any(0.75, 1.2))
            m.put(c + V(0, 0, foot), z: a) { m.put(V(cos(up) * 0.64, 0, sin(up) * 0.52), y: m.luck.any(10, 70), x: m.luck.any(-40, 40)) { m.ball(.zero, V(0.11, 0.062, 0.02), g) } }
        }
        for _ in 0..<[7, 9, 11, 12][t] {
            let a = m.luck.any(-0.6, 2.2), up = m.luck.any(0.25, 1.2), p = c + V(cos(a) * cos(up) * 0.72, sin(a) * cos(up) * 0.72, foot + sin(up) * 0.6)
            for d in [V(0, 0, 0), V(0.07, -0.07, 0.02), V(0.01, 0.01, 0.095)] { m.ball(p + d, 0.058, berry) }
        }
        // Tendrils
        for k in 0..<[4, 5, 6, 8][t] {
            let n = 26, long = [1.25, 1.5, 1.7, 2.0][t] * (k % 2 == 0 ? 1 : 0.8) as Float, r: Float = isLast ? 0.085 : 0.075, mat = Kit.tone(vine, m.luck.any(0.95, 1.2))
            m.put(c + V(0, 0, foot + 0.2), z: Float(k) * 360 / Float([4, 5, 6, 8][t]) + 20) {
                var p = V(0.24, 0, 0), a: Float = 1.5
                for i in 0..<n {
                    let f = Float(i) / Float(n), e = f + 1 / Float(n); a -= (0.35 + 15 * f * f * f) / Float(n) * 1.25
                    let q = p + V(cos(a), 0, sin(a)) * long / Float(n)
                    m.rod(p, q, r * (1 - 0.55 * f), r * (1 - 0.55 * e), mat)
                    if i % 3 == 1, f < 0.72 { let s: Float = i % 2 == 0 ? 1 : -1; thorn(q, V(-sin(a), 0, cos(a)) * s, 0.15 * (1 - f * 0.4)) }
                    p = q
                }
                m.ball(p, isLast ? 0.07 : 0.045, isLast ? berry : mat)
            }
        }
        if isLast { m.lamps.append(Lamp(at: c + V(0.55, 0.55, 1.1), color: V(3.4, 1.9, 0.6), reach: 1.4)) }
        return m
    }
}
