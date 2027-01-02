import CoreGraphics
import simd

/// Where the heroes meet, and where the beasts live that are friends of the village.
enum Halls {
    static var all: [Look] {
        (0..<4).map { t in Look("guildhall\(t)", squares: 3, up: 190) { guildhall(t) } } + (0..<4).map { t in Look("beastyard\(t)", squares: 3, up: 130) { beastyard(t) } }
    }

    static let ember = Mat(color: rgb(0xFF7A22), stuff: .glow), steel = Mat(color: rgb(0xC6D2DA), stuff: .metal, shine: 0.6), bone = Mat(color: rgb(0xFBF0D8), stuff: .gloss, shine: 0.2)
    static let rock = Mat(color: rgb(0xB59E84), stuff: .stone), moss = Mat(color: rgb(0x86B03E), stuff: .leaf, shine: 0.03), cave = Mat(color: rgb(0x3A2A24), stuff: .plain, shine: 0)
    static func paint(_ hex: UInt32) -> Mat { Mat(color: rgb(hex), stuff: .gloss, shine: 0.35) }
    private static func round(_ r: Float, _ n: Int, _ work: (Float) -> Void) { for i in 0..<n { work(Float(i) * 2 * .pi / Float(n)) } }

    // MARK: Guild Hall

    /// A carved head on a bent neck; p: where the neck grows out of the ridge. It looks along y.
    static func dragon(_ m: Model, _ p: V, _ s: Float, _ k: Mat, _ comb: Mat, _ horn: Mat) {
        m.put(p, scale: s) {
            m.melt(0.05) {
                m.rod(V(0, -0.12, -0.06), V(0, 0.1, 0.08), 0.12, 0.11, k); m.rod(V(0, 0.1, 0.08), V(0, 0.15, 0.3), 0.11, 0.095, k); m.rod(V(0, 0.15, 0.3), V(0, 0.2, 0.44), 0.095, 0.1, k)
                m.ball(V(0, 0.24, 0.5), V(0.13, 0.15, 0.115), k); m.rod(V(0, 0.3, 0.5), V(0, 0.52, 0.47), 0.09, 0.07, k)
                for e: Float in [-1, 1] { m.ball(V(e * 0.045, 0.54, 0.515), 0.035, k); m.ball(V(e * 0.075, 0.27, 0.58), V(0.05, 0.07, 0.04), k) }
            }
            m.melt(0.02) { m.rod(V(0, 0.24, 0.42), V(0, 0.45, 0.33), 0.06, 0.04, Kit.tone(k, 0.9)) }
            m.rod(V(0, 0.28, 0.43), V(0, 0.5, 0.385), 0.03, 0.014, paint(0xD83F35))
            for e: Float in [-1, 1] {
                for y: Float in [0.38, 0.45, 0.52] { m.rod(V(e * 0.05, y, 0.435), V(e * 0.052, y, 0.385), 0.016, 0.004, bone) }
                m.ball(V(e * 0.105, 0.32, 0.545), 0.032, Kit.lamp); m.ball(V(e * 0.13, 0.335, 0.545), 0.014, cave)
                m.rod(V(e * 0.07, 0.18, 0.58), V(e * 0.13, 0.05, 0.68), 0.036, 0.026, horn); m.rod(V(e * 0.13, 0.05, 0.68), V(e * 0.14, -0.02, 0.8), 0.026, 0.006, horn)
                m.rod(V(e * 0.11, 0.17, 0.48), V(e * 0.22, 0.08, 0.52), 0.035, 0.008, comb)
            }
            for (y, z) in [(0.1, 0.56), (0.05, 0.43), (0.03, 0.3), (-0.02, 0.17)] as [(Float, Float)] { m.rod(V(0, y + 0.04, z - 0.02), V(0, y - 0.08, z + 0.06), 0.04, 0.008, comb) }
            for i in 0..<3 { m.put(V(0, 0.12 + Float(i) * 0.012, 0.13 + Float(i) * 0.1), x: 8) { m.ring(.zero, 0.1 - Float(i) * 0.006, 0.02, horn) } }
        }
    }
    /// Glass in many colours round a golden middle; it looks along y.
    static func rose(_ m: Model, _ p: V, _ r: Float, _ rim: Mat) {
        m.put(p, x: -90) {
            m.lathe(.zero, [SIMD2(0, -0.03), SIMD2(r, -0.03), SIMD2(r, 0.02), SIMD2(0, 0.02)], cave); m.ring(V(0, 0, 0.03), r + 0.015, 0.045, rim)
            let hues: [UInt32] = [0xFF5A4A, 0xFFC23C, 0x3CC8B4, 0x4E9CF5]
            for i in 0..<8 { m.put(.zero, z: Float(i) * 45 + 22.5) { m.ball(V(r * 0.64, 0, 0.022), V(r * 0.3, r * 0.2, 0.022), Mat(color: rgb(hues[i % 4]), stuff: .glow)) }; m.put(.zero, z: Float(i) * 45) { m.rod(V(r * 0.25, 0, 0.035), V(r, 0, 0.035), 0.012, nil, rim) } }
            m.ball(V(0, 0, 0.03), V(r * 0.26, r * 0.26, 0.04), Kit.lamp); m.ring(V(0, 0, 0.035), r * 0.28, 0.018, rim)
        }
        m.lamps.append(Lamp(at: m.place(p + V(0, 0.12, 0)), color: V(2.6, 1.5, 0.8), reach: 0.8))
    }
    /// A round shield on the wall; `i`: sword, flame, leaf, snowflake, moon.
    static func shield(_ m: Model, _ p: V, _ r: Float, _ i: Int, _ rim: Mat) {
        m.put(p, x: -90) { m.lathe(.zero, [SIMD2(0, -0.02), SIMD2(r, -0.02), SIMD2(r, 0.015), SIMD2(r * 0.5, 0.035), SIMD2(0, 0.04)], paint([0xC93C34, 0x3B3F58, 0xF3DFAE, 0x2F7FC4, 0x6A4BA8][i])); m.ring(V(0, 0, 0.015), r, 0.026, rim); round(r, 6) { a in m.ball(V(cos(a) * r, sin(a) * r, 0.04), 0.014, rim) } }
        let q = p + V(0, 0.055, 0), s = r * 0.68
        switch i {
        case 0: m.rod(q + V(0, 0, -s * 0.45), q + V(0, 0, s), 0.026, 0.01, steel); m.rod(q + V(-s * 0.5, 0.005, -s * 0.4), q + V(s * 0.5, 0.005, -s * 0.4), 0.018, nil, Kit.gold); m.rod(q + V(0, 0, -s * 0.45), q + V(0, 0, -s * 0.95), 0.016, nil, Kit.gold)
        case 1: m.slab(q, People.flame(s), 0.02, paint(0xFF8A2A), r: 0.008); m.slab(q + V(0, 0.016, -s * 0.25), People.flame(s * 0.5), 0.02, paint(0xFFD84A), r: 0.006)
        case 2: m.put(q, y: 35) { m.ball(V(0, 0, 0.01), V(s * 0.5, 0.024, s * 0.9), paint(0x4FA63A)); m.rod(V(0, 0.018, -s * 1.1), V(0, 0.022, s * 0.6), 0.01, nil, paint(0x2F7A2E)) }
        case 3: for a in 0..<3 { m.put(q, y: Float(a) * 60) { m.rod(V(0, 0, -s), V(0, 0, s), 0.014, nil, bone); for e: Float in [-1, 1] { for x: Float in [-1, 1] { m.rod(V(0, 0, e * s * 0.5), V(x * s * 0.3, 0, e * s * 0.82), 0.01, nil, bone) } } } }
        default: m.slab(q, (0...10).map { let a = (Float($0) / 10 * 250 + 55) * .pi / 180; return SIMD2(cos(a) * s, sin(a) * s) } + (0...8).map { let a = (283 - Float($0) / 8 * 206) * .pi / 180; return SIMD2(s * 0.32 + cos(a) * s * 0.7, s * 0.08 + sin(a) * s * 0.72) }, 0.02, paint(0xFFE08A), r: 0.006)
        }
    }
    /// A pole that leans outward, with the clan's cloth hanging from it.
    static func banner(_ m: Model, _ p: V, _ e: Float, _ s: Float, _ pole: Mat) {
        m.put(p, scale: s) {
            m.rod(V(-e * 0.2, 0.03, -0.2), V(e * 0.56, 0.03, 0.3), 0.022, nil, pole); m.ball(V(e * 0.58, 0.03, 0.315), 0.04, Kit.gold)
            for i in 0..<5 { let f = Float(i), x = e * (0.2 + f * 0.072), z = 0.063 + f * 0.047, l: Float = i % 2 == 0 ? 0.22 : 0.19; m.box(V(x, 0.055 + sin(f * 1.3) * 0.012, z - l), V(0.041, 0.016, l), Kit.tone(Kit.cloth(false), 1 + cos(f * 1.3) * 0.12), r: 0.012) }
            m.ball(V(e * 0.345, 0.078, 0.0), V(0.055, 0.014, 0.055), Kit.gold)
        }
    }
    static func flames(_ m: Model, _ p: V, _ s: Float) {
        m.melt(0.03) { for (x, y, h) in [(0, 0, 0.26), (0.05, 0.02, 0.17), (-0.05, 0.03, 0.19), (0.0, -0.05, 0.15)] as [(Float, Float, Float)] { m.rod(p + V(x, y, 0) * s, p + V(x * 0.5, y * 0.5, h) * s, 0.055 * s, 0.008 * s, ember) } }
        m.rod(p + V(0.03, 0.04, 0.01) * s, p + V(0.02, 0.025, 0.14) * s, 0.045 * s, 0.01 * s, Kit.lamp)
        m.lamps.append(Lamp(at: m.place(p + V(0, 0, 0.14) * s), color: V(4, 1.9, 0.5) * s, reach: 1.4 * s))
    }
    static func brazier(_ m: Model, _ p: V, _ t: Int) {
        let k = t == 3 ? Kit.gold : t == 2 ? Defences.copper : Kit.iron, foot = People.stone(t)
        m.box(p + V(0, 0, 0.13), V(0.1, 0.1, 0.13), foot, r: 0.03, rough: t == 0 ? 0.01 : 0); m.box(p + V(0, 0, 0.27), V(0.12, 0.12, 0.025), Kit.tone(foot, 0.92))
        m.lathe(p + V(0, 0, 0.29), [SIMD2(0, 0), SIMD2(0.05, 0), SIMD2(0.13, 0.11), SIMD2(0, 0.11)], k); m.ring(p + V(0, 0, 0.41), 0.13, 0.022, k); flames(m, p + V(0, 0, 0.42), 1.05)
    }
    /// A man of straw to hit.
    static func dummy(_ m: Model, _ p: V, turn: Float, _ t: Int) {
        m.put(p, z: turn, scale: 1.15) {
            m.box(V(0, 0, 0.03), V(0.16, 0.04, 0.03), Kit.oak); m.box(V(0, 0, 0.03), V(0.04, 0.16, 0.03), Kit.oak); m.rod(.zero, V(0, 0, 0.6), 0.035, nil, Kit.wood); m.rod(V(-0.26, 0, 0.47), V(0.26, 0, 0.47), 0.032, nil, Kit.wood)
            m.ball(V(0, 0, 0.38), V(0.125, 0.105, 0.17), Kit.straw, rough: 0.02); for e: Float in [-1, 1] { m.ball(V(e * 0.18, 0, 0.47), V(0.08, 0.055, 0.055), Kit.straw, rough: 0.015); m.rod(V(e * 0.25, 0, 0.47), V(e * 0.31, 0, 0.45), 0.035, 0.05, Kit.tone(Kit.straw, 1.1)) }
            m.ball(V(0, 0, 0.67), 0.1, Kit.rope, rough: 0.006); for z: Float in [0.28, 0.5] { m.ring(V(0, 0, z), 0.1, 0.018, Kit.oak) }
            m.put(V(0, 0.1, 0.39), x: -90) { for (i, r) in ([0.085, 0.057, 0.028] as [Float]).enumerated() { m.lathe(V(0, 0, Float(i) * 0.008), [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, 0.012), SIMD2(0, 0.012)], i == 1 ? bone : paint(0xD83F35), r: 0.006) } }
            if t == 0 { m.lathe(V(0, 0, 0.72), [SIMD2(0, 0), SIMD2(0.15, 0), SIMD2(0.05, 0.1), SIMD2(0, 0.12)], Kit.tone(Kit.straw, 0.85)) } else { m.lathe(V(0, 0, 0.69), [SIMD2(0, 0), SIMD2(0.12, 0), SIMD2(0.09, 0.08), SIMD2(0, 0.12)], t == 3 ? Kit.gold : steel); m.rod(V(0, 0.11, 0.7), V(0, 0.11, 0.6), 0.016, nil, t == 3 ? Kit.gold : steel); m.ball(V(0, 0, 0.83), 0.03, paint(0xD83F35)) }
        }
    }
    static func rack(_ m: Model, _ p: V, turn: Float, _ t: Int) {
        let k = t == 3 ? People.white : t == 2 ? Kit.oak : Kit.wood, tip = t == 3 ? Kit.gold : t == 0 ? Kit.iron : steel
        m.put(p, z: turn) {
            for e: Float in [-0.4, 0.4] { m.box(V(e, 0, 0.27), V(0.035, 0.04, 0.27), k); m.box(V(e, 0.02, 0.025), V(0.045, 0.14, 0.025), k); m.ball(V(e, 0, 0.56), 0.045, t < 2 ? Kit.pale : Kit.gold) }
            m.rod(V(-0.4, 0, 0.44), V(0.4, 0, 0.44), 0.028, nil, k); m.rod(V(-0.4, 0.06, 0.13), V(0.4, 0.06, 0.13), 0.028, nil, k)
            // A spear, a sword, an axe, a hammer
            m.rod(V(-0.29, 0.1, 0.06), V(-0.29, 0.02, 0.72), 0.02, nil, Kit.pale); m.rod(V(-0.29, 0.02, 0.7), V(-0.29, 0, 0.88), 0.045, 0.006, tip); m.ball(V(-0.29, 0.02, 0.7), 0.035, paint(0xD83F35))
            m.put(V(-0.1, 0.09, 0.07), x: 7) { m.box(V(0, 0, 0.22), V(0.036, 0.013, 0.23), steel, r: 0.01); m.rod(V(-0.09, 0, 0.45), V(0.09, 0, 0.45), 0.022, nil, Kit.gold); m.rod(V(0, 0, 0.45), V(0, 0, 0.57), 0.022, nil, Kit.oak); m.ball(V(0, 0, 0.59), 0.032, Kit.gold) }
            m.put(V(0.1, 0.1, 0.06), x: 7) { m.rod(.zero, V(0, 0, 0.62), 0.022, nil, Kit.pale); m.slab(V(0, 0, 0.5), [SIMD2(0, -0.04), SIMD2(0.12, -0.11), SIMD2(0.15, 0), SIMD2(0.12, 0.11), SIMD2(0, 0.04)], 0.022, tip); m.ball(V(-0.03, 0, 0.5), 0.035, tip) }
            m.put(V(0.28, 0.1, 0.06), x: 7) { m.rod(.zero, V(0, 0, 0.5), 0.022, nil, Kit.oak); m.box(V(0, 0, 0.52), V(0.1, 0.06, 0.065), tip, r: 0.02) }
        }
    }

    static func guildhall(_ t: Int) -> Model {
        let m = Model(); m.luck = Luck(300 + t); Kit.yard(m, 3)
        let z0: Float = [0.14, 0.2, 0.26, 0.28][t], c = V(1.22, 1.04, z0), hx: Float = 0.8, hy: Float = 0.82, h: Float = [0.86, 0.94, 1.02, 1.08][t], rise: Float = [1.0, 1.15, 1.25, 1.3][t], top = z0 + h, front = c.y + hy
        let marble = Mat(color: rgb(0xF6E8CC), stuff: .stone, shine: 0.25), base = [Defences.field, Kit.stone, People.stone(2), People.white][t], k = [People.thatch, People.tile, People.blue, People.teal][t], beam = [Kit.oak, Kit.oak, Kit.wood, Kit.gold][t], rim = t == 0 ? Kit.iron : Kit.gold
        let wall = [People.clay, Kit.stone, People.brick, marble][t], end = [Kit.tone(Kit.wood, 1.05), People.plaster, People.plaster, marble][t]
        m.box(V(1.5, 1.5, 0.03), V(1.36, 1.36, 0.03), People.lawn, r: 0.03, rough: 0.02); Food.path(m, V(2.45, 2.12, 0), 0.42, 0.62)
        m.box(V(c.x, c.y, z0 / 2), V(hx + 0.12, hy + 0.1, z0 / 2), base)
        if t < 3 { People.block(m, c, hx, hy, h, t, wall) } else {
            People.wall(m, c, hx, hy, h, rows: 6, wall, wide: 0.3, r: 0.02)
            for s in 0..<2 { People.side(m, c, s) { let a = s == 0 ? hx : hy, b = s == 0 ? hy : hx; for x in [-a, a] { m.box(V(x, b, h / 2), V(0.075, 0.075, h / 2), People.white, r: 0.03); for z in [0.06, h - 0.06] { m.box(V(x, b, z), V(0.095, 0.095, 0.035), Kit.gold, r: 0.02) } }; m.box(V(0, b + 0.01, h), V(a + 0.05, 0.06, 0.04), Kit.gold, r: 0.02) } }
        }
        People.roof(m, V(c.x, c.y, top), hx, hy, rise, t, k, end, alongY: true)
        // The timber of the gable, its glass and its banners
        m.put(V(c.x, front + 0.01, top)) {
            m.rod(V(-hx, 0, 0.0), V(hx, 0, 0.0), 0.05, nil, beam); for e: Float in [-1, 1] { m.rod(V(e * hx * 0.96, 0, 0.03), V(0, 0, rise - 0.02), 0.045, nil, beam) }; m.rod(V(0, 0, rise * 0.62), V(0, 0, rise), 0.04, nil, beam)
            rose(m, V(0, 0.02, rise * 0.42), 0.2 + Float(t) * 0.012, t == 0 ? Kit.pale : t == 1 ? Kit.pale : Kit.gold)
            for e: Float in [-1, 1] { banner(m, V(0, 0.05 + (e > 0 ? 0.03 : 0), 0.04), e, 1, t < 2 ? Kit.pale : Kit.gold) }
        }
        // Ridge: the dragon in front, its tail behind
        let ridge = V(c.x, front + 0.02, top + rise + 0.1), carved = [Kit.tone(Kit.wood, 1.15), Mat(color: rgb(0xC4472F), stuff: .wood, shine: 0.25), paint(0x2FA06A), Kit.gold][t], comb = [Kit.pale, Kit.gold, Kit.gold, People.teal][t], horn = t == 3 ? People.white : bone
        dragon(m, ridge, [1.0, 1.1, 1.18, 1.25][t], carved, comb, horn)
        m.melt(0.03) { var a = V(c.x, c.y - hy + 0.1, ridge.z - 0.05); for (i, d) in [V(0, -0.14, 0.06), V(0, -0.06, 0.13), V(0, 0.05, 0.12), V(0, 0.1, 0.03)].enumerated() { m.rod(a, a + d, 0.09 - Float(i) * 0.018, 0.072 - Float(i) * 0.018, carved); a += d } }
        for i in 0..<(4 + t) { let y = c.y - hy + 0.3 + Float(i) * (2 * hy - 0.5) / Float(3 + t); m.rod(V(c.x, y + 0.03, ridge.z), V(c.x, y - 0.03, ridge.z + 0.15), 0.045, 0.01, comb) }
        // Door, stair and fires
        m.put(V(c.x, front, z0)) { People.door(m, .zero, 0.2, 0.56 + Float(t) * 0.02, [Mat(color: rgb(0x8E3B2C), stuff: .wood), Mat(color: rgb(0x8E3B2C), stuff: .wood), People.teal, People.teal][t], t == 0 ? Kit.oak : t == 1 ? Kit.pale : t == 2 ? People.stone(2) : Kit.gold); for z: Float in [0.14, 0.4] { m.box(V(0, 0.085, z), V(0.19, 0.012, 0.02), rim, r: 0.008) } }
        m.box(V(c.x, front + 0.14, z0 / 2), V(0.42, 0.16, z0 / 2), base); People.steps(m, V(c.x, front + 0.34, 0), 0.36, z0, t == 0 ? 2 : 3, base)
        for e: Float in [-0.56, 0.56] { brazier(m, V(c.x + e, front + 0.34, 0.05), t) }
        People.path(m, V(c.x, t == 0 ? 2.46 : 2.56, 0), V(c.x, 2.92, 0), t, wide: 0.24)
        // Shields along the sunny side of the yard
        m.put(V(c.x + hx, c.y, z0), z: -90) { for i in 0..<5 { shield(m, V(t > 1 ? -0.69 + Float(i) * 0.285 : (Float(i) - 2) * 0.315, 0.06, 0.4 + Float(t) * 0.03), t > 1 ? 0.13 : 0.138, i, rim) }; m.box(V(0, 0.05, 0.17 + Float(t) * 0.025), V(hy - 0.04, 0.03, 0.022), beam, r: 0.01) }
        rack(m, V(2.66, 1.4, 0.05), turn: -90, t); dummy(m, V(2.5, 2.36, 0.05), turn: -42, t)
        // A round tower from the third picture on
        if t > 1 {
            let q = V(2.44, 0.46, 0), r: Float = 0.32, high: Float = t == 2 ? 1.65 : 1.85
            for i in 0..<Int(high / 0.15) { m.put(q + V(0, 0, (Float(i) + 0.5) * 0.15), z: Float(i % 2) * 15) { for j in 0..<12 { m.put(.zero, z: Float(j) * 30) { m.box(V(r - 0.03, 0, 0), V(0.06, r * 0.265, 0.072), Kit.tone(wall, m.luck.any(0.88, 1.1)), r: 0.02) } } } }
            m.lathe(q, [SIMD2(0, 0), SIMD2(r - 0.05, 0), SIMD2(r - 0.05, high), SIMD2(0, high)], Kit.tone(wall, 0.6)); for z in [0.1, high - 0.5, high] { m.ring(q + V(0, 0, z), r, 0.045, t == 3 ? Kit.gold : People.stone(2)) }
            for a: Float in [0, -90] { m.put(q, z: a) { People.window(m, V(0, r - 0.02, high - 0.36), 0.08, 0.24, t == 3 ? Kit.gold : People.stone(2), isRound: true) } }
            Kit.spire(m, q + V(0, 0, high + 0.02), r + 0.12, 0.72, rows: 5, k)
        }
        for i in 0..<3 { People.bush(m, V(0.3 + Float(i) * 0.02, 2.18 + Float(i) * 0.2, 0.05), 0.95, bloom: People.petals[(i + t) % 4]) }
        if t > 0 { People.street(m, V(0.68, 2.74, 0.05), t); People.street(m, V(1.86, 2.74, 0.05), t) } else { People.flower(m, V(1.72, 2.72, 0.05), People.petals[1]); People.flower(m, V(0.74, 2.7, 0.05), People.petals[0]) }
        return m
    }

    // MARK: Beast Yard

    /// Its toes point up; it looks along y.
    static func paw(_ m: Model, _ p: V, _ s: Float, _ k: Mat) {
        m.melt(0.02 * s) { m.ball(p + V(0, 0, -0.045) * s, V(0.085, 0.03, 0.065) * s, k); for e: Float in [-1, 1] { m.ball(p + V(e * 0.045, 0, -0.075) * s, V(0.045, 0.028, 0.04) * s, k) } }
        for (x, z) in [(-0.11, 0.035), (-0.042, 0.095), (0.042, 0.095), (0.11, 0.035)] as [(Float, Float)] { m.ball(p + V(x, 0, z) * s, V(0.034, 0.028, 0.046) * s, k) }
    }
    static func bones(_ m: Model, _ p: V, turn: Float, _ s: Float) { m.put(p, z: turn, scale: s) { m.melt(0.02) { m.rod(V(-0.13, 0, 0.045), V(0.13, 0, 0.045), 0.03, nil, bone); for x: Float in [-0.15, 0.15] { for y: Float in [-0.035, 0.035] { m.ball(V(x, y, 0.05), 0.045, bone) } } } } }
    /// Rocks that lean on each other round a dark mouth, which looks along y.
    static func den(_ m: Model, _ p: V, turn: Float, _ t: Int) {
        m.put(p, z: turn, scale: [0.9, 1, 1.08, 1.14][t]) {
            m.melt(0.07, rough: 0.016) {
                for (i, b) in [(V(-0.42, 0, 0.3), V(0.3, 0.36, 0.44)), (V(0.44, -0.02, 0.26), V(0.3, 0.34, 0.4)), (V(0, -0.16, 0.5), V(0.5, 0.42, 0.42)), (V(-0.16, 0.05, 0.84), V(0.34, 0.33, 0.2)), (V(0.24, 0, 0.74), V(0.32, 0.32, 0.2)), (V(-0.66, 0.14, 0.12), V(0.19, 0.19, 0.2)), (V(0.68, 0.16, 0.1), V(0.17, 0.18, 0.17))].enumerated() { m.ball(b.0, b.1, Kit.tone(rock, ([1, 0.94, 0.9, 1.08, 1, 1.05, 0.98] as [Float])[i])) }
                m.ball(V(0, 0.36, 0.2), V(0.27, 0.46, 0.42), cave, cut: true)
            }
            m.ball(V(0, -0.02, 0.24), V(0.3, 0.14, 0.4), cave)
            m.melt(0.06, rough: 0.025) { for b in [(V(-0.2, 0.02, 1.02), V(0.3, 0.27, 0.075)), (V(0.28, 0, 0.92), V(0.25, 0.25, 0.07)), (V(-0.5, 0.04, 0.71), V(0.2, 0.24, 0.07)), (V(0.53, 0.04, 0.63), V(0.19, 0.22, 0.065)), (V(-0.06, 0.25, 0.95), V(0.1, 0.09, 0.07)), (V(-0.67, 0.16, 0.31), V(0.13, 0.13, 0.045))] { m.ball(b.0, b.1, Kit.tone(moss, m.luck.any(0.9, 1.12))) } }
            for i in 0..<5 { People.flower(m, V(-0.4 + Float(i) * 0.19, 0.06 + Float(i % 2) * 0.08, ([0.95, 1.05, 1.03, 0.94, 0.92] as [Float])[i]), People.petals[i % 4]) }
            for (x, y) in [(-0.3, 0.42), (0.34, 0.4)] as [(Float, Float)] { m.ball(V(x, y, 0.06), V(0.11, 0.1, 0.09), Kit.tone(rock, 1.06), rough: 0.015); Kit.tuft(m, V(x * 1.35, y + 0.04, 0.02)) }
            // Straw to sleep on, deep enough to lie in
            m.melt(0.03, rough: 0.02) { round(1, 12) { a in m.ball(V(cos(a) * 0.29, 0.42 + sin(a) * 0.2, 0.05), V(0.1, 0.09, 0.06), Kit.tone(Kit.straw, m.luck.any(0.95, 1.12))) } }; m.ball(V(0, 0.42, 0.03), V(0.27, 0.18, 0.04), Kit.tone(Kit.straw, 0.9), rough: 0.015); Food.litter(m, V(0, 0.44, 0.02), 0.4, 22)
            if t > 0 { for e: Float in [-1, 1] { People.lantern(m, V(e * 0.37, 0.37, 0.52), 1.0, t == 3 ? Kit.gold : People.black); m.rod(V(e * 0.37, 0.24, 0.66), V(e * 0.37, 0.38, 0.63), 0.018, nil, t == 3 ? Kit.gold : Kit.oak) } }
            // A skull over the mouth, later with golden horns
            m.put(V(0, 0.32, 0.74), x: 12) { let horn = t == 3 ? Kit.gold : Food.horn; m.ball(.zero, V(0.09, 0.07, 0.08), bone); m.ball(V(0, 0.04, -0.07), V(0.055, 0.05, 0.05), bone); for e: Float in [-1, 1] { m.ball(V(e * 0.038, 0.062, 0.005), 0.022, cave); m.rod(V(e * 0.07, 0, 0.04), V(e * 0.16, 0.02, 0.1), 0.028, 0.02, horn); m.rod(V(e * 0.16, 0.02, 0.1), V(e * 0.17, 0.04, 0.19), 0.02, 0.005, horn) } }
        }
    }

    static func beastyard(_ t: Int) -> Model {
        let m = Model(), c = V(1.5, 1.5, 0), r: Float = 1.27; m.luck = Luck(320 + t); Kit.yard(m, 3)
        let wood = [Defences.bark, Kit.wood, Food.cream, Food.white][t], rail = [Kit.pale, Kit.tone(Kit.pale, 0.95), Kit.tone(Kit.wood, 1.1), Food.teal][t], cap = [Kit.pale, Kit.iron, Defences.brass, Kit.gold][t], high: Float = 0.38 + Float(t) * 0.02, floor: Float = 0.075
        m.box(V(1.5, 1.5, 0.03), V(1.36, 1.36, 0.03), People.lawn, r: 0.03, rough: 0.02); m.lathe(V(1.5, 1.5, 0.02), [SIMD2(0, 0), SIMD2(r + 0.05, 0), SIMD2(r, floor - 0.035), SIMD2(0, floor - 0.02)], Food.sand, rough: 0.012)
        // The ring of posts, open at the gate
        let n = 17, gap: Float = 0.235
        func at(_ i: Int, _ z: Float) -> V { let a = .pi / 2 + gap + Float(i) * (2 * .pi - 2 * gap) / Float(n); return c + V(cos(a) * r, sin(a) * r, z) }
        for i in 1..<n {
            let p = at(i, 0), q: Float = high + 0.1 + (t == 0 ? m.luck.any(-0.03, 0.04) : 0)
            m.rod(p, p + V(0, 0, q), 0.072, 0.06, Kit.tone(wood, m.luck.any(0.92, 1.1)))
            if t == 0 { m.ball(p + V(0, 0, q + 0.045), V(0.05, 0.05, 0.022), Kit.pale); m.ring(p + V(0, 0, high * 0.82), 0.07, 0.016, Kit.rope) } else { m.ball(p + V(0, 0, q + 0.05), V(0.07, 0.07, 0.05), cap); if t == 1 { m.ball(p + V(0, 0, 0.05), V(0.11, 0.11, 0.07), Kit.stone, rough: 0.015) } else { m.lathe(p, [SIMD2(0, 0), SIMD2(0.095, 0), SIMD2(0.085, 0.09), SIMD2(0, 0.09)], People.stone(t)) } }
        }
        for i in 0..<n { for z: Float in [0.45, 0.86] { let w = t == 0 ? m.luck.any(-0.025, 0.025) : 0; m.rod(at(i, high * z + w), at(i + 1, high * z - w), t == 0 ? 0.036 : 0.04, nil, Kit.tone(rail, m.luck.any(0.9, 1.08))) } }
        // The gate: two strong posts, a beam with the sign, two lanterns
        let g = V(1.5, 1.5 + r * cos(gap), 0), w = r * sin(gap), tall: Float = [0.92, 1.0, 1.06, 1.1][t]
        m.put(g) {
            for e: Float in [-1, 1] {
                m.rod(V(e * w, 0, 0), V(e * w, 0, tall), 0.085, 0.072, wood); m.ball(V(e * w, 0, 0.05), V(0.13, 0.12, 0.09), t < 2 ? Kit.stone : People.stone(t), rough: 0.01); m.ball(V(e * w, 0, tall + 0.05), 0.07, cap); m.ring(V(e * w, 0, tall - 0.14), 0.08, 0.02, t == 0 ? Kit.rope : cap)
                m.rod(V(e * w, 0, tall - 0.26), V(e * (w + 0.17), 0.03, tall - 0.22), 0.02, nil, t < 2 ? Kit.oak : cap); People.lantern(m, V(e * (w + 0.17), 0.03, tall - 0.34), 1.15, t == 3 ? Kit.gold : People.black)
                // One leaf of the gate on each side, a little open
                m.put(V(e * (w - 0.07), 0, 0), z: e * 20) { for z: Float in [0.12, 0.31] { m.box(V(-e * 0.09, 0, z), V(0.1, 0.022, 0.03), rail, r: 0.012) }; for x: Float in [0.01, 0.17] { m.box(V(-e * x, 0.01, 0.215), V(0.025, 0.024, 0.15), rail, r: 0.012) } }
            }
            m.rod(V(-w - 0.13, 0, tall - 0.05), V(w + 0.13, 0, tall - 0.05), 0.055, nil, wood)
            m.put(V(0, 0.06, tall + 0.1)) { People.disc(m, .zero, 0.23, [Kit.wood, paint(0xC8462F), People.blue, People.teal][t], [Kit.pale, Kit.pale, Kit.gold, Kit.gold][t]); paw(m, V(0, 0.06, 0), 1.25, t == 3 ? Kit.gold : bone) }
        }
        den(m, V(1.12, 0.96, floor - 0.03), turn: -32, t)
        // Tracks from the gate to the den
        for i in 0..<5 { let f = Float(i) / 5, p = V(1.52 - f * 0.08 + (i % 2 == 0 ? 0.07 : -0.07), 2.5 - f * 0.85, floor - 0.005); m.put(p, x: 90) { paw(m, .zero, 0.62, Kit.tone(Food.sand, 0.6)) } }
        bones(m, V(0.78, 2.06, floor), turn: 28, 1.15); bones(m, V(0.98, 2.2, floor), turn: -38, 0.85); if t > 0 { bones(m, V(2.08, 2.3, floor), turn: 70, 0.95) }
        Food.trough(m, V(2.34, 1.5, floor - 0.02), turn: 82, 0.3, t, Food.waterTop)
        // A ball to play with, and a trunk for claws
        m.ball(V(2.02, 1.92, floor + 0.12), 0.125, paint(0xE0483A)); m.put(V(2.02, 1.92, floor + 0.12), y: 28, x: 24) { m.ring(.zero, 0.12, 0.018, bone) }
        m.rod(V(2.06, 0.74, 0), V(2.06, 0.74, 0.62 + Float(t) * 0.05), 0.11, 0.09, Kit.tone(Defences.bark, 1.1)); for i in 0..<5 { m.ring(V(2.06, 0.74, 0.16 + Float(i) * 0.065), 0.108, 0.03, Kit.rope) }; m.ball(V(2.06, 0.74, 0.63 + Float(t) * 0.05), V(0.09, 0.09, 0.03), Kit.pale)
        if t > 1 { for p in [V(2.72, 0.3, 0), V(0.3, 2.72, 0)] { People.flag(m, p, 1.15, 1.2, t == 3 ? Kit.gold : People.white) } }
        for (i, p) in [V(0.26, 2.74, 0.04), V(2.74, 2.74, 0.04), V(2.76, 0.26, 0.04)].enumerated() { let q = t > 1 && i != 1 ? p + V(i == 0 ? 0.16 : -0.16, 0, 0) : p; People.bush(m, q, 1, bloom: People.petals[(i + t) % 4]) }
        return m
    }
}
