import Foundation
import simd

/// Power: out of the wind and out of coal.
extension Industry {
    static var third: [Look] {
        func four(_ kind: String, _ n: Int, up: Int, _ work: @escaping (Int) -> Model) -> [Look] { (0..<4).map { t in Look("\(kind)\(t)", squares: n, up: up) { work(t) } } }
        return four("turbine", 2, up: 150, turbine) + four("powerhouse", 3, up: 170, powerhouse)
    }

    // MARK: Parts that have to do with power

    static let powerGreen = Mat(color: rgb(0x3E9C74), stuff: .gloss, shine: 0.35), powerCream = Mat(color: rgb(0xFFF3DC), stuff: .cloth, shine: 0.1), powerSail = Mat(color: rgb(0xE0593C), stuff: .cloth, shine: 0.1)
    static func powerFlash(_ s: Float) -> [SIMD2<Float>] { [(0.12, 1), (-0.52, -0.12), (-0.06, -0.12), (-0.24, -1), (0.52, 0.22), (0.08, 0.22), (0.46, 1)].map { SIMD2($0.0 * s, $0.1 * s) } }
    /// The sign of power: a bright flash on a dark disc that looks along y.
    static func powerSign(_ m: Model, _ p: V, _ r: Float, _ rim: Mat) { People.disc(m, p, r, People.night, rim); m.slab(p + V(0, 0.055, 0), powerFlash(r * 0.78), 0.03, Kit.lamp, r: 0.01) }
    /// A cable that hangs from a to b.
    static func powerCable(_ m: Model, _ a: V, _ b: V, sag: Float, _ r: Float = 0.014) { var p = a; for i in 1...7 { let f = Float(i) / 7, q = a + (b - a) * f - V(0, 0, sag * 4 * f * (1 - f)); m.rod(p, q, r, nil, People.rubber); p = q } }
    /// The places on a mast where the cables hang.
    static func powerEnds(_ p: V, _ h: Float, turn: Float) -> [V] { let a = turn * .pi / 180; return [-0.25, 0.25].map { p + V(cos(a) * $0, sin(a) * $0, h + 0.17) } }
    /// A mast with a crossbar and china on it.
    static func powerMast(_ m: Model, _ p: V, _ h: Float, turn: Float, _ t: Int) {
        let k = [Kit.wood, Kit.oak, People.black, People.white][t], cap = [Kit.pale, Modern.cream, Modern.cream, People.teal][t]
        if t < 2 { Defences.log(m, p, p + V(0, 0, h + 0.16), 0.05, k) } else if t == 2 { truss(m, p, p + V(0, 0, h + 0.16), 0.11, 0.05, k, n: 6, r: 0.02) } else { m.rod(p, p + V(0, 0, h + 0.2), 0.055, 0.04, k); m.ball(p + V(0, 0, h + 0.24), 0.055, Kit.gold) }
        m.box(p + V(0, 0, 0.05), V(0.13, 0.13, 0.05), People.stone(t))
        m.put(p + V(0, 0, h), z: turn) {
            m.box(.zero, V(0.32, 0.04, 0.04), k, r: 0.012); for e: Float in [-1, 1] { m.rod(V(e * 0.22, 0, 0), V(0, 0, -0.2), 0.02, nil, k); Modern.china(m, V(e * 0.25, 0, 0.03), 0.062, 3, 0.045, cap) }
        }
    }
    /// The box where the current is gathered, its sign toward y.
    static func powerBox(_ m: Model, _ p: V, turn: Float, _ t: Int, _ s: Float = 1) {
        m.put(p, z: turn, scale: s) {
            let k = [Kit.pale, Kit.stone, powerGreen, People.white][t], rim = [Kit.oak, Kit.iron, People.black, Kit.gold][t]
            m.box(V(0, 0, 0.04), V(0.27, 0.2, 0.04), People.stone(t)); m.box(V(0, 0, 0.32), V(0.22, 0.15, 0.25), k, r: 0.03)
            if t == 0 { for z: Float in [0.17, 0.32, 0.47] { m.box(V(0, 0.15, z + 0.07), V(0.2, 0.008, 0.005), Kit.oak) }; for e: Float in [-1, 1] { m.box(V(e * 0.2, 0.14, 0.32), V(0.03, 0.03, 0.26), rim, r: 0.01) } }
            if t == 1 { for z: Float in [0.12, 0.5] { m.box(V(0, 0, z), V(0.235, 0.165, 0.03), rim, r: 0.01) } }
            if t == 2 { for e: Float in [-1, 1] { for i in 0..<4 { m.box(V(e * 0.245, Float(i) * 0.075 - 0.11, 0.3), V(0.045, 0.018, 0.19), Kit.tone(k, 0.85), r: 0.01) } } }
            if t == 3 { for i in 0..<4 { m.box(V(-0.14 + Float(i) * 0.093, 0.155, 0.13), V(0.034, 0.012, 0.03), i < 3 ? Kit.lamp : People.teal, r: 0.008) } }
            m.box(V(0, 0, 0.59), V(0.27, 0.2, 0.03), rim, r: 0.015)
            for e: Float in [-0.13, 0.13] { Modern.china(m, V(e, 0, 0.61), 0.055, 3, 0.045, t == 3 ? People.teal : Modern.cream) }
            powerSign(m, V(0, 0.16, 0.36), 0.15, rim)
        }
    }
    /// A lamp on a post that the current lights.
    static func powerBulb(_ m: Model, _ p: V, _ h: Float, _ t: Int) {
        let k = People.post(t); if t == 0 { Defences.log(m, p, p + V(0, 0, h), 0.045, k) } else { m.rod(p, p + V(0, 0, h), 0.045, 0.032, k); m.ball(p + V(0, 0, 0.05), V(0.09, 0.09, 0.06), k) }
        m.lathe(p + V(0, 0, h - 0.02), [SIMD2(0, 0), SIMD2(0.055, 0), SIMD2(0.055, 0.07), SIMD2(0, 0.07)], Kit.iron, r: 0.01); m.ball(p + V(0, 0, h + 0.14), V(0.1, 0.1, 0.115), Kit.lamp)
        m.lamps.append(Lamp(at: m.place(p + V(0, 0, h + 0.14)), color: V(3.6, 2.2, 0.7), reach: 1.3))
    }
    /// A wing of a wheel that stands up from the hub; `tip`: the colour of its end.
    static func powerWing(_ m: Model, _ l: Float, _ w: Float, _ k: Mat, tip: Mat, from: Float = 0.72) {
        func wide(_ f: Float) -> (Float, Float) { f < 0.25 ? (-w * (0.35 + f * 0.6), w * (0.35 + f * 2.6)) : (-w * (0.5 - (f - 0.25) * 0.2), w * (1 - (f - 0.25) * 0.95)) }
        func part(_ a: Float, _ b: Float) -> [SIMD2<Float>] { let s = (0...6).map { a + (b - a) * Float($0) / 6 }; return s.map { SIMD2(wide($0).1, $0 * l) } + s.reversed().map { SIMD2(wide($0).0, $0 * l) } }
        m.slab(.zero, part(0.04, from + 0.01), 0.028, k, r: 0.02); m.slab(.zero, part(from, 1), 0.032, tip, r: 0.022)
    }

    // MARK: Turbine

    /// A wheel in the wind, the box and the lamp that it feeds.
    static func turbine(_ t: Int) -> Model {
        let m = Model(); m.luck = Luck(700 + t); ground(m, 2, [Kit.tone(People.lawn, 0.95), People.lawn, People.lawn, Kit.tone(People.lawn, 1.06)][t])
        let c = V(0.82, 0.82, 0), hub: Float = [1.65, 1.95, 2.4, 2.9][t], turn: Float = [-30, -26, -38, -38][t]
        let box = V(1.58, 1.0, 0.05), bulb = V(0.5, 1.62, 0.05), high: Float = [0.75, 0.85, 0.95, 1.0][t]
        switch t {
        case 0:
            for a: Float in [20, 140, 260] { let d = V(cos(a * .pi / 180), sin(a * .pi / 180), 0); Defences.log(m, c + d * 0.48, c + V(0, 0, 0.95), 0.05, Kit.wood); m.ball(c + d * 0.5 + V(0, 0, 0.05), V(0.11, 0.1, 0.08), Defences.field, rough: 0.015) }
            Defences.log(m, c, c + V(0, 0, hub), 0.085, Kit.oak); for z: Float in [0.9, 0.98] { m.ring(c + V(0, 0, z), 0.09, 0.03, Kit.rope) }
        case 1:
            Defences.drum(m, c, 0.5, 0.5, rows: 3, across: 13, Kit.stone); m.lathe(c + V(0, 0, 0.5), [SIMD2(0, 0), SIMD2(0.54, 0), SIMD2(0.54, 0.07), SIMD2(0, 0.07)], Kit.dark)
            truss(m, c + V(0, 0, 0.55), c + V(0, 0, hub - 0.06), 0.27, 0.07, Kit.oak, n: 4, r: 0.036); m.rod(c + V(0, 0, 0.5), c + V(0, 0, hub), 0.03, nil, Kit.iron)
            People.side(m, c, 0) { People.door(m, V(0, 0.5, 0.05), 0.11, 0.34, Kit.wood, Kit.dark) }
        case 2:
            m.lathe(c, [SIMD2(0, 0), SIMD2(0.42, 0), SIMD2(0.36, 0.2), SIMD2(0, 0.2)], People.stone(2)); m.lathe(c, [SIMD2(0, 0.1), SIMD2(0.2, 0.1), SIMD2(0.1, hub), SIMD2(0, hub)], People.chrome)
            for f: Float in [0.1, 0.38, 0.68] { m.ring(c + V(0, 0, hub * f), 0.205 - 0.1 * f, 0.026, People.black) }; m.lathe(c + V(0, 0, hub * 0.69), [SIMD2(0, 0), SIMD2(0.136, 0), SIMD2(0.122, 0.26), SIMD2(0, 0.26)], People.red, r: 0.004)
            for i in 0..<8 { let a = Float(i) * .pi / 4; m.ball(c + V(cos(a) * 0.3, sin(a) * 0.3, 0.21), 0.03, Kit.iron) }; ladder(m, c + V(0.23, 0.1, 0.18), c + V(0.14, 0.06, hub - 0.2), V(-0.03, 0.055, 0), People.black)
        default:
            for (r, z, k) in [(0.52, 0.06, People.white), (0.42, 0.12, People.teal), (0.34, 0.2, People.white)] as [(Float, Float, Mat)] { m.lathe(c, [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, z), SIMD2(0, z)], k) }
            m.lathe(c, [SIMD2(0, 0.1), SIMD2(0.23, 0.1), SIMD2(0.165, 0.5), SIMD2(0.085, hub), SIMD2(0, hub)], People.white); for (z, r) in [(0.22, 0.215), (0.56, 0.165), (hub - 0.14, 0.095)] as [(Float, Float)] { m.ring(c + V(0, 0, z), r, 0.024, Kit.gold) }
            m.put(c, z: -45) { m.slab(V(0, 0.16, 0.14), People.arch(0.085, 0.32), 0.06, Kit.gold); m.slab(V(0, 0.18, 0.14), People.arch(0.06, 0.28), 0.06, People.teal); m.slab(V(0, 0.15, 1.12), powerFlash(0.19), 0.03, Kit.gold, r: 0.01) }
        }
        // The head, the wheel in front of it
        m.put(c + V(0, 0, hub), z: turn) {
            switch t {
            case 0:
                m.box(V(0, 0.02, 0.02), V(0.12, 0.26, 0.1), Kit.wood); m.rod(V(0, -0.2, 0.02), V(0, 0.42, 0.02), 0.05, nil, Kit.oak); for y: Float in [-0.14, -0.06, 0.02] { m.put(V(0, y, 0.02), x: -90) { m.ring(.zero, 0.15, 0.036, Defences.copper) } }
                m.put(V(0, 0.34, 0.02)) {
                    for i in 0..<6 { m.put(.zero, y: Float(i) * 60 + 12) { m.rod(.zero, V(0, 0, 0.86), 0.03, 0.022, Kit.oak); m.put(.zero, x: -4) { m.slab(V(0, 0.0, 0), [SIMD2(0.02, 0.84), SIMD2(0.02, 0.16), SIMD2(0.42, 0.34)], 0.016, i % 2 == 0 ? powerSail : powerCream, r: 0.01) }; m.rod(V(0, 0, 0.84), V(0.73, 0, 0.42), 0.01, nil, Kit.rope) } }
                    disc(m, .zero, 0.13, 0.06, Kit.pale); m.ball(V(0, 0.08, 0), 0.06, Defences.copper)
                }
            case 1:
                m.box(V(0, 0, 0.02), V(0.1, 0.22, 0.1), Kit.iron); m.rod(V(0, 0.1, 0.02), V(0, 0.34, 0.02), 0.05, nil, Kit.iron); m.rod(V(0, -0.1, 0.04), V(0, -0.95, 0.1), 0.032, nil, Kit.oak)
                m.put(V(0, -1.0, 0.12), z: 90) { m.slab(.zero, [SIMD2(-0.3, -0.24), SIMD2(0.22, -0.1), SIMD2(0.22, 0.1), SIMD2(-0.3, 0.24), SIMD2(-0.2, 0)], 0.02, powerSail) }
                m.put(V(0, 0.32, 0.02)) {
                    for i in 0..<14 { m.put(.zero, y: Float(i) * 360 / 14) { m.put(.zero, z: 24) { m.slab(.zero, [SIMD2(-0.055, 0.3), SIMD2(0.055, 0.3), SIMD2(0.15, 0.86), SIMD2(-0.15, 0.86)], 0.014, Kit.tone(i % 2 == 0 ? Kit.pale : Modern.cream, 1), r: 0.01) } } }
                    for i in 0..<7 { let a = Float(i) * .pi / 7 * 2; m.rod(.zero, V(cos(a) * 0.8, -0.02, sin(a) * 0.8), 0.016, nil, Kit.iron) }; m.put(V(0, -0.03, 0), x: -90) { m.ring(.zero, 0.33, 0.02, Kit.iron); m.ring(.zero, 0.74, 0.02, Kit.iron) }
                    disc(m, .zero, 0.14, 0.06, People.red); m.ball(V(0, 0.07, 0), 0.065, Modern.brass)
                }
            case 2:
                m.box(V(0, -0.08, 0.05), V(0.14, 0.36, 0.14), People.chrome, r: 0.06); m.box(V(0, -0.1, 0.1), V(0.146, 0.3, 0.03), People.red, r: 0.01); m.rod(V(0, -0.34, 0.18), V(0, -0.34, 0.36), 0.014, nil, People.black); m.ball(V(0, -0.34, 0.38), 0.035, People.red)
                m.put(V(0, 0.34, 0.05)) { for i in 0..<3 { m.put(.zero, y: Float(i) * 120 + 14) { m.put(.zero, z: 14) { powerWing(m, 1.14, 0.23, People.chrome, tip: People.red) } } }; disc(m, .zero, 0.14, 0.07, People.black); m.ball(V(0, 0.06, 0), V(0.11, 0.12, 0.11), People.red) }
            default:
                m.melt(0.05) { m.ball(V(0, -0.1, 0.06), V(0.15, 0.42, 0.15), People.white); m.ball(V(0, 0.16, 0.06), V(0.14, 0.18, 0.14), People.white) }; m.put(V(0, -0.02, 0.06), x: -90) { m.ring(.zero, 0.14, 0.025, People.teal) }
                m.put(V(0, 0.36, 0.06)) { for i in 0..<3 { m.put(.zero, y: Float(i) * 120 + 14) { m.put(.zero, z: 14) { powerWing(m, 1.32, 0.23, People.white, tip: People.teal, from: 0.78) }; m.rod(V(0, 0, 0.1), V(0, 0, 0.3), 0.06, 0.05, Kit.gold) } }; disc(m, .zero, 0.17, 0.07, People.white); m.ball(V(0, 0.07, 0), V(0.15, 0.22, 0.15), Kit.gold) }
            }
        }
        // The current: from the foot to the box, from the box to the lamp
        powerBox(m, box, turn: -38, t, [1, 1.05, 1.1, 1.15][t]); let out = box + V(-0.1, 0.08, 0.78)
        powerCable(m, c + V(0.1, 0.06, [1.3, 1.25, 0.95, 0.95][t]), box + V(0.1, -0.08, 0.78), sag: 0.12, 0.018); powerCable(m, out, bulb + V(0, 0, high), sag: 0.14, 0.018); powerBulb(m, bulb, high, t)
        switch t {
        case 0: People.bush(m, V(0.3, 0.9, 0.05), 0.7); People.bush(m, V(1.6, 0.4, 0.05), 0.6); m.ball(V(1.1, 1.7, 0.08), V(0.12, 0.1, 0.08), Defences.field, rough: 0.015)
        case 1: People.path(m, V(0.82, 1.4, 0.06), V(1.3, 1.8, 0.06), t); People.bush(m, V(0.24, 0.9, 0.05), 0.7); People.bush(m, V(1.65, 0.4, 0.05), 0.7)
        case 2: People.fence(m, V(0.2, 1.84, 0.05), V(1.84, 1.84, 0.05), t); People.fence(m, V(1.84, 1.84, 0.05), V(1.84, 0.2, 0.05), t); People.bush(m, V(0.28, 1.0, 0.05), 0.7)
        default: for (i, p) in [V(1.1, 1.72, 0.06), V(1.28, 1.66, 0.06), V(1.02, 1.56, 0.06), V(0.25, 1.1, 0.06), V(0.3, 1.28, 0.06), V(1.74, 0.5, 0.06)].enumerated() { People.flower(m, p, People.petals[i % 4]) }; People.bush(m, V(1.7, 0.3, 0.05), 0.75); People.bush(m, V(0.26, 0.85, 0.05), 0.7)
        }
        return m
    }

    // MARK: Powerhouse

    /// Coal on a belt, fire under the boilers, one thick chimney, current on the masts.
    static func powerhouse(_ t: Int) -> Model {
        let m = Model(); m.luck = Luck(740 + t); ground(m, 3, [Kit.tone(gravel, 1.25), Kit.tone(gravel, 1.25), Kit.tone(People.road, 0.9), Kit.tone(People.road, 1.1)][t])
        let c = V(1.2, 0.85, 0), hx: Float = 0.92, hy: Float = 0.55, h: Float = [0.85, 1.05, 1.3, 1.35][t], front = c.y + hy
        let rim = [Kit.oak, Kit.iron, People.black, Kit.gold][t], wall = [Kit.tone(People.clay, 0.92), Kit.stone, Kit.tone(People.brick, 0.95), People.white][t], ash = Kit.tone(People.smoke, 0.7)
        func fire(_ x: Float, _ y: Float, _ z: Float, _ w: Float, _ high: Float) {
            m.slab(V(x, y, z), People.arch(w + 0.07, high + 0.08), 0.06, [Defences.field, Kit.dark, People.stone(2), Kit.gold][t]); m.slab(V(x, y + 0.01, z), People.arch(w, high), 0.07, hot); m.slab(V(x, y + 0.02, z), People.arch(w * 0.62, high * 0.6), 0.07, melt)
            for e: Float in [-0.5, 0, 0.5] { m.rod(V(x + e * w, y + 0.1, z + 0.02), V(x + e * w, y + 0.1, z + high * (e == 0 ? 0.96 : 0.84)), 0.014, nil, hole) }; m.rod(V(x - w, y + 0.1, z + high * 0.45), V(x + w, y + 0.1, z + high * 0.45), 0.018, nil, hole); glow(m, V(x, y + 0.4, z + 0.35), 1.7)
        }
        // The hall
        if t == 0 { m.box(c + V(0, 0, h / 2), V(hx, hy, h / 2), wall, r: 0.05, rough: 0.012); for e: Float in [-1, 1] { for f: Float in [-1, 1] { Defences.log(m, c + V(e * hx, f * hy, 0), c + V(e * hx, f * hy, h + 0.02), 0.07, Kit.wood) } }; Defences.log(m, c + V(-hx, hy, h - 0.06), c + V(hx, hy, h - 0.06), 0.05, Kit.wood) }
        else { People.block(m, c, hx, hy, h, t, wall) }
        switch t {
        case 0: People.roof(m, c + V(0, 0, h), hx, hy, 0.5, 0, People.thatch, Kit.wood)
        case 1: People.roof(m, c + V(0, 0, h), hx, hy, 0.5, 1, People.blue, Kit.stone)
        case 2:
            People.roof(m, c + V(0, 0, h), hx, hy, 0.42, 2, soot, Kit.tone(People.brick, 0.95)); m.box(c + V(0, 0, h + 0.44), V(0.6, 0.17, 0.11), Kit.lamp); for i in 0..<7 { m.box(c + V(Float(i) * 0.2 - 0.6, 0, h + 0.44), V(0.02, 0.18, 0.12), People.black, r: 0.006) }; m.box(c + V(0, 0, h + 0.58), V(0.68, 0.24, 0.035), soot)
        default:
            m.box(c + V(0, 0, h + 0.05), V(hx + 0.05, hy + 0.05, 0.06), People.white); m.box(c + V(0, 0, h + 0.1), V(hx + 0.06, hy + 0.06, 0.022), Kit.gold, r: 0.01); m.box(c + V(0, -0.05, h + 0.22), V(hx - 0.14, hy - 0.16, 0.12), People.glass); m.box(c + V(0, -0.05, h + 0.36), V(hx - 0.08, hy - 0.1, 0.035), People.teal); for i in 0..<4 { let q = c + V(Float(i) * 0.4 - 0.6, -0.05, h + 0.38); i % 2 == 0 ? m.box(q, V(0.14, 0.3, 0.03), Kit.lamp) : m.lathe(q, [SIMD2(0, 0), SIMD2(0.13, 0), SIMD2(0.11, 0.16), SIMD2(0, 0.16)], People.white); if i % 2 == 1 { m.ring(q + V(0, 0, 0.16), 0.1, 0.025, Kit.gold) } }
        }
        // Fire behind the doors, over them the sign on its own gable
        let doors: [Float] = t == 0 ? [1.28] : [1.05, 1.56]; for x in doors { fire(x, front, 0.06, [0.24, 0.17, 0.18, 0.18][t], [0.58, 0.58, 0.66, 0.66][t]) }
        let sx: Float = 1.32, sr: Float = [0.27, 0.29, 0.31, 0.33][t], sz = h + [0.26, 0.22, 0.2, 0.24][t]
        m.slab(V(sx, front + [0.1, 0.06, 0.03, 0][t], sz), [SIMD2(-sr * 1.35, -sr), SIMD2(sr * 1.35, -sr), SIMD2(sr * 1.35, sr * 0.55), SIMD2(0, sr * 1.65), SIMD2(-sr * 1.35, sr * 0.55)], 0.07, t == 0 ? Kit.pale : wall); for e: Float in [-1, 1] { m.rod(V(sx + e * sr * 1.45, front + 0.06, sz + sr * 0.5), V(sx, front + 0.06, sz + sr * 1.7), 0.04, nil, t == 0 ? Kit.wood : rim) }
        powerSign(m, V(sx, front + [0.19, 0.15, 0.12, 0.09][t], sz + sr * 0.18), sr * 0.95, [Kit.pale, Modern.brass, Modern.brass, Kit.gold][t])
        if t > 0 { People.row(m, c, hx, hy, 1, 0.36, 0.42, t, w: 0.13) }
        // The chimney
        let p = V(2.5, 0.52, 0), tall: Float = [2.3, 2.85, 3.4, 3.6][t]
        let wide: Float = [0.33, 0.35, 0.36, 0.33][t], lip = wide * 0.84; stack(m, p, wide, tall, [Kit.tone(People.clay, 0.78), Kit.dark, Kit.tone(People.brick, 0.85), People.white][t], [Kit.oak, Kit.iron, People.black, Kit.gold][t])
        m.lathe(p + V(0, 0, tall + 0.03), [SIMD2(0, 0), SIMD2(lip, 0), SIMD2(lip, 0.03), SIMD2(0, 0.03)], hole, r: 0.004); m.ring(p + V(0, 0, tall + 0.05), lip + 0.02, 0.045, [Kit.oak, Kit.iron, People.black, Kit.gold][t])
        if t > 1 { for f: Float in [0.52, 0.79] { let a = wide * (1 - 0.28 * f) + 0.03, b = wide * (1 - 0.28 * (f + 0.09)) + 0.03; m.lathe(p + V(0, 0, tall * f), [SIMD2(0, 0), SIMD2(a, 0), SIMD2(b, tall * 0.09), SIMD2(0, tall * 0.09)], t == 2 ? People.white : People.teal, r: 0.004) } }
        smoke(m, p + V(0, 0, tall + 0.02), 4, t == 0 ? 1.6 : 1.9, t == 3 ? People.smoke : ash)
        // Coal, and the belt that takes it to the bunker under the roof
        let x: Float = 0.52; heap(m, V(x, 2.42, 0.05), 0.42, 0.42, coal, lump: 0.075); belt(m, V(x, 2.32, 0.34), V(x, front + 0.02, h + 0.16), [Kit.wood, Kit.oak, People.red, People.teal][t], coal)
        m.box(V(x, front - 0.1, h + 0.12), V(0.2, 0.2, 0.24), [Kit.pale, Kit.wood, soot, People.white][t]); m.box(V(x, front + 0.1, h + 0.17), V(0.13, 0.02, 0.12), hole); m.box(V(x, front - 0.08, h + 0.39), V(0.25, 0.27, 0.035), rim)
        // What turns fire into current
        let g = V(2.47, t == 3 ? 1.5 : 1.56, 0.05)
        if t < 2 {
            m.box(g + V(0, 0, 0.16), V(0.42, 0.26, 0.16), People.stone(t)); let r: Float = 0.3, k = t == 0 ? Defences.copper : Kit.iron
            m.put(g + V(0, 0, 0.56), z: -90, x: -90) { m.lathe(.zero, [SIMD2(0, -0.48), SIMD2(r * 0.8, -0.46), SIMD2(r, -0.38), SIMD2(r, 0.38), SIMD2(r * 0.8, 0.46), SIMD2(0, 0.48)], k); for z: Float in [-0.3, 0, 0.3] { m.ring(V(0, 0, z), r, 0.026, t == 0 ? Kit.iron : Modern.brass) } }
            m.lathe(g + V(0.16, 0, 0.84), [SIMD2(0, 0), SIMD2(0.1, 0), SIMD2(0.1, 0.1), SIMD2(0.05, 0.16), SIMD2(0, 0.17)], Modern.brass); m.rod(g + V(-0.16, 0, 0.82), g + V(-0.16, 0, 1.08), 0.05, nil, k); m.rod(g + V(-0.16, 0, 1.08), g + V(-0.16, -0.95, 1.08), 0.05, nil, k); m.ball(g + V(-0.16, 0, 1.08), 0.065, Modern.brass)
            m.slab(g + V(t == 0 ? 0 : -0.22, 0.25, 0.02), People.arch(0.13, 0.24), 0.04, hot); glow(m, g + V(0, 0.5, 0.25), 1.1)
            if t == 1 { m.put(g + V(0.2, 0.38, 0.4)) { wheel(m, .zero, 0.32, People.red, Kit.iron); m.rod(V(0, -0.2, 0), .zero, 0.05, nil, Modern.brass) } }
        } else if t == 2 {
            m.box(g + V(0, 0, 0.08), V(0.46, 0.32, 0.08), People.stone(2)); m.put(g + V(0, 0, 0.46), z: -90, x: -90) { m.lathe(.zero, [SIMD2(0, -0.44), SIMD2(0.3, -0.42), SIMD2(0.3, -0.05), SIMD2(0.22, 0), SIMD2(0.22, 0.34), SIMD2(0.1, 0.44), SIMD2(0, 0.44)], powerGreen); for i in 0..<5 { m.ring(V(0, 0, 0.05 + Float(i) * 0.065), 0.225, 0.034, Defences.copper) }; m.ring(V(0, 0, -0.4), 0.27, 0.03, Modern.brass); m.ring(V(0, 0, -0.08), 0.29, 0.03, Modern.brass) }
            m.rod(g + V(-0.25, 0, 0.7), g + V(-0.25, 0, 1.0), 0.07, nil, Kit.iron); m.rod(g + V(-0.25, 0, 1.0), g + V(-0.25, -0.9, 1.0), 0.07, nil, Kit.iron); m.ball(g + V(-0.25, 0, 1.0), 0.085, Modern.brass)
        } else {
            // The cooling tower, slim in its waist
            func wide(_ f: Float) -> Float { 0.29 + 0.5 * (f - 0.68) * (f - 0.68) }; let high: Float = 1.6, n = 7; m.lathe(g, [SIMD2(0, 0), SIMD2(0.54, 0), SIMD2(0.54, 0.06), SIMD2(0, 0.06)], People.stone(3))
            for i in 0..<n { let s = (0...4).map { (Float(i) + Float($0) / 4) / Float(n) }; m.lathe(g + V(0, 0, 0.08), [SIMD2(0, s[0] * high)] + s.map { SIMD2(wide($0), $0 * high) } + [SIMD2(0, s[4] * high)], i % 2 == 0 ? People.white : People.teal, r: 0.004) }
            m.ring(g + V(0, 0, high + 0.08), wide(1) - 0.01, 0.035, Kit.gold); m.lathe(g + V(0, 0, high + 0.08), [SIMD2(0, 0), SIMD2(wide(1) - 0.03, 0), SIMD2(wide(1) - 0.03, 0.015), SIMD2(0, 0.015)], hole, r: 0.004); smoke(m, g + V(0, 0, high + 0.02), 2, 1.6)
        }
        // Masts take the current away
        let a = V(2.78, 2.28, 0.05), b = V(1.3, 2.74, 0.05), up: Float = [1.15, 1.3, 1.5, 1.5][t], ea = powerEnds(a, up, turn: 70), eb = powerEnds(b, up, turn: 70)
        powerMast(m, a, up, turn: 70, t); powerMast(m, b, up, turn: 70, t); for i in 0..<2 { powerCable(m, ea[i], eb[i], sag: 0.16); powerCable(m, eb[i], V(1.95 - Float(i) * 0.14, front + 0.05, h - 0.08), sag: 0.1) }
        if t > 0 { powerBox(m, V(2.05, 2.55, 0.05), turn: -30, t, 0.95) } else { cart(m, V(1.95, 2.45, 0.05), turn: -62, 0, coal, s: 1.05); logs(m, V(2.45, 2.75, 0.05), 0.2, 0.055, 2, 3, alongY: false) }
        return m
    }
}
