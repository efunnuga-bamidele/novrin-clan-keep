import CoreGraphics
import simd

/// The guard at home, a set of its own: the Motor Pool and the armed car it sends.
enum Guard {
    /// The car is no part of `Troops.folk` until the game has a fighter of that name.
    static let folk = [Car.folk]
    static var all: [Look] {
        (0..<4).flatMap { t in [false, true].map { foe in Look("motorpool\(t)\(foe ? ".foe" : "")", squares: 3, up: 130) { motorpool(t, foe) } } } + Troops.looks(folk) + Car.fallen
    }

    static let tar = Mat(color: rgb(0x4D494E), stuff: .plain, shine: 0.18), tread = Mat(color: rgb(0x6A656A), stuff: .plain, shine: 0.12), yellow = Mat(color: rgb(0xF6BE34), stuff: .metal, shine: 0.4), olive = Mat(color: rgb(0x8DA05A), stuff: .metal, shine: 0.25)

    /// A tyre whose axle lies along z, with its blocks and a hub in `hub`.
    static func tyre(_ m: Model, _ r: Float, _ half: Float, _ hub: Mat, blocks: Int = 10) {
        let e = min(half, r) * 0.45
        m.lathe(V(0, 0, -half), [SIMD2(r * 0.5, 0), SIMD2(r, 0), SIMD2(r, half * 2), SIMD2(r * 0.5, half * 2)], tar, r: e)
        for k in 0..<blocks { m.put(.zero, z: Float(k) * 360 / Float(blocks)) { m.box(V(r - 0.006, 0, 0), V(0.018, r * 0.17, half * 0.78), tread, r: 0.01) } }
        m.lathe(V(0, 0, -half * 0.8), [SIMD2(0, 0), SIMD2(r * 0.62, 0), SIMD2(r * 0.62, half * 1.6), SIMD2(0, half * 1.6)], hub, r: 0.012)
    }
    private static func pile(_ m: Model, _ p: V, _ n: Int, _ hub: Mat) { for k in 0..<n { m.put(p + V(m.luck.any(-0.02, 0.02), m.luck.any(-0.02, 0.02), 0.075 + Float(k) * 0.145), z: m.luck.any(0, 40)) { tyre(m, 0.215, 0.074, k == n - 1 ? Modern.soot : hub) } } }
    private static func oil(_ m: Model, _ p: V, _ k: Mat, _ band: Mat) {
        m.lathe(p, [SIMD2(0, 0), SIMD2(0.15, 0), SIMD2(0.15, 0.4), SIMD2(0, 0.4)], k, r: 0.02)
        for z in [0.02, 0.14, 0.27, 0.39] as [Float] { m.ring(p + V(0, 0, z), 0.149, 0.016, Kit.tone(k, 0.8)) }
        m.lathe(p + V(0, 0, 0.165), [SIMD2(0, 0), SIMD2(0.156, 0), SIMD2(0.156, 0.08), SIMD2(0, 0.08)], band, r: 0.008)
        m.ball(p + V(0.06, 0.04, 0.405), V(0.035, 0.035, 0.018), Modern.brass)
    }
    /// An engine with its cylinders, pipes and fan; `p` is its eye, by which it hangs.
    private static func engine(_ m: Model, _ p: V, _ k: Mat) {
        m.put(p, z: 62) {
            for s in [-1, 1] as [Float] { m.rod(V(0, 0, 0), V(s * 0.16, 0, -0.17), 0.014, nil, Kit.iron) }
            m.box(V(0, 0, -0.34), V(0.25, 0.13, 0.13), k, r: 0.035); m.box(V(0, 0, -0.49), V(0.2, 0.1, 0.05), Modern.steel, r: 0.025)
            for i in 0..<4 { let x = (Float(i) - 1.5) * 0.115; m.rod(V(x, 0, -0.24), V(x, 0, -0.155), 0.045, nil, Modern.steel); m.ball(V(x, 0, -0.15), V(0.048, 0.048, 0.02), Modern.brass); m.rod(V(x, -0.12, -0.3), V(x, -0.2, -0.37), 0.024, nil, Modern.brass) }
            m.rod(V(-0.2, -0.2, -0.37), V(0.3, -0.2, -0.37), 0.033, nil, Modern.brass)
            m.put(V(0.275, 0, -0.34), y: 90) { m.ring(.zero, 0.1, 0.02, Modern.brass); for i in 0..<4 { m.put(.zero, z: Float(i) * 90 + 20) { m.box(V(0.05, 0, 0), V(0.048, 0.026, 0.008), Modern.cream, r: 0.006) } } }
        }
    }

    static func motorpool(_ t: Int, _ foe: Bool) -> Model {
        let m = Model(), own = Modern.clan(foe), cloth = Kit.cloth(foe), sides = [-1, 1] as [Float], high: Float = [0.96, 1.04, 1.1, 1.14][t], rise: Float = [0.3, 0.36, 0.4, 0.34][t], soot = Modern.soot, brass = Modern.brass
        let wall = [Kit.wood, Kit.pale, Mat(color: rgb(0xEAD3A2), stuff: .stone), Kit.tone(Modern.steel, 1.25)][t], roof = [Modern.rust, Kit.tone(Modern.steel, 1.15), olive, Kit.tone(Modern.steel, 0.92)][t], post = [Kit.oak, Kit.oak, olive, Kit.gold][t], beam = [Kit.pale, yellow, yellow, yellow][t]
        let x0: Float = 0.28, x1: Float = 2.02, y0: Float = 0.28, y1: Float = 1.72, g0: Float = 0.5, g1: Float = 1.62, top: Float = 0.82, mid = (g0 + g1) / 2
        Kit.yard(m, 3)
        if t > 0 { m.box(V(2.4, 1.5, 0.06), V(0.46, 1.3, 0.025), t == 1 ? Kit.tone(Defences.field, 0.95) : Kit.tone(Defences.stones(t), 0.85), r: 0.02, rough: t == 1 ? 0.008 : 0) }

        // The garage: a dark room behind a wide door
        m.box(V((x0 + x1) / 2, (y0 + 0.9) / 2, high / 2), V((x1 - x0) / 2, (0.9 - y0) / 2, high / 2), wall, r: 0.02)
        for (a, b) in [(x0, g0), (g1, x1)] { m.box(V((a + b) / 2, (0.86 + y1) / 2, high / 2), V((b - a) / 2, (y1 - 0.86) / 2, high / 2), wall, r: 0.02) }
        m.box(V(mid, (0.86 + y1) / 2, (high + top) / 2), V((g1 - g0) / 2 + 0.01, (y1 - 0.86) / 2, (high - top) / 2), wall, r: 0.01)
        m.box(V(mid, 0.9, high / 2), V((g1 - g0) / 2, 0.03, high / 2 - 0.02), Kit.tone(soot, 1.5), r: 0.01)
        // Its floor lies higher than the street, so a ramp goes down
        let floor: Float = 0.13, way = t == 0 ? Kit.pale : t == 1 ? Kit.tone(Kit.stone, 0.95) : Kit.tone(Defences.stones(t), 0.95)
        m.box(V(mid, 1.34, floor / 2 + 0.02), V((g1 - g0) / 2, 0.44, floor / 2), Kit.tone(way, 0.8), r: 0.01)
        m.put(V(mid, 0, 0), z: 90) { m.slab(.zero, [SIMD2(1.7, 0.02), SIMD2(2.88, 0.02), SIMD2(2.88, 0.07), SIMD2(1.86, floor + 0.02), SIMD2(1.7, floor + 0.02)], (g1 - g0) / 2 - 0.02, way, r: 0.012) }
        let slope = atan2(floor - 0.05, Float(1.02))
        for k in 0..<7 { let y = 1.95 + Float(k) * 0.14; m.put(V(mid, y, floor + 0.022 - (y - 1.86) * tan(slope)), x: -slope * 180 / .pi) { m.box(.zero, V((g1 - g0) / 2 - 0.05, t == 0 ? 0.058 : 0.022, 0.014), t == 0 ? Kit.tone(Kit.wood, m.luck.any(0.95, 1.25)) : Kit.tone(way, 0.72), r: 0.008) } }
        for x in [g0, g1] { m.put(V(x, 2.37, 0.1), x: -slope * 180 / .pi) { m.box(.zero, V(0.045, 0.52, 0.05), t == 0 ? Kit.oak : Kit.tone(Defences.stones(t), 1.05), r: 0.02); if t > 1 { for k in 0..<5 { m.box(V(0, -0.42 + Float(k) * 0.21, 0.045), V(0.047, 0.05, 0.012), k % 2 == 0 ? yellow : soot, r: 0.006) } } } }

        // The walls
        if t < 2 {
            for k in 0..<9 { let y = y0 + 0.08 + Float(k) * 0.16; m.box(V(x1 + 0.02, y, high / 2), V(0.03, 0.074, high / 2 - m.luck.any(0, t == 0 ? 0.04 : 0.005)), Kit.tone(k % 4 == 2 ? Kit.pale : wall, m.luck.any(0.86, 1.12)), r: 0.015, rough: 0.008) }
            for (a, n) in [(x0 + 0.06, 2), (g1 + 0.08, 3)] { for k in 0..<n { m.box(V(a + Float(k) * 0.125, y1 + 0.02, high / 2), V(0.058, 0.03, high / 2 - 0.01), Kit.tone(wall, m.luck.any(0.86, 1.12)), r: 0.015, rough: 0.008) } }
        }
        if t == 1 || t == 2 { let low: Float = t == 1 ? 0.3 : 0.4; Modern.course(m, V(x1, y0, 0), V(x1, y1, 0), low, rows: 2, Defences.stones(t)); Modern.course(m, V(g1, y1, 0), V(x1, y1, 0), low, rows: 2, Defences.stones(t)) }
        if t == 3 {
            // Plates of armour that lean against the hall
            for k in 0..<3 { let y = y0 + 0.25 + Float(k) * 0.47; m.put(V(x1 + 0.1, y, 0.46), y: -9) { m.box(.zero, V(0.045, 0.215, 0.44), Kit.tone(Modern.steel, [1.35, 1.2, 1.35][k]), r: 0.03); for s in sides { Modern.rivets(m, V(0.05, s * 0.165, -0.34), V(0.05, s * 0.165, 0.36), 4, 0.024, Kit.gold) } } }
            m.put(V((g1 + x1) / 2 + 0.02, y1 + 0.08, 0.46), x: 7) { m.box(.zero, V(0.17, 0.045, 0.44), Kit.tone(Modern.steel, 1.35), r: 0.03); for s in sides { Modern.rivets(m, V(s * 0.125, 0.05, -0.34), V(s * 0.125, 0.05, 0.36), 4, 0.024, Kit.gold) } }
            m.box(V(x1 + 0.03, (y0 + y1) / 2, high - 0.05), V(0.05, (y1 - y0) / 2, 0.05), own, r: 0.015)
        }
        for q in [V(x1, y1, 0), V(x1, y0, 0), V(x0, y1, 0)] { if t == 0 { Defences.log(m, q + V(0.02, 0.03, 0), q + V(0.02, 0.03, high), 0.07) } else { m.box(q + V(0, 0, high / 2), V(0.075, 0.075, high / 2), post, r: 0.03) } }
        // A lit window on the side
        if t < 3 { m.box(V(x1 + 0.06, 0.98, 0.64), V(0.025, 0.26, 0.15), post, r: 0.015); for s in sides { m.box(V(x1 + 0.08, 0.98 + s * 0.115, 0.64), V(0.02, 0.095, 0.105), Kit.lamp, r: 0.01) }; m.lamps.append(Lamp(at: V(x1 + 0.3, 0.98, 0.62), color: V(2.2, 1.2, 0.4), reach: 0.8)) }

        // The door: its frame with yellow and black stripes, and what closes it
        for x in [g0, g1] { m.box(V(x, y1 + 0.05, top / 2), V(0.055, 0.06, top / 2), t == 0 ? Kit.oak : yellow, r: 0.02); if t > 0 { for k in 0..<4 { m.put(V(x, y1 + 0.108, 0.12 + Float(k) * 0.19), y: 32) { m.box(.zero, V(0.055, 0.008, 0.035), soot, r: 0.005) } } } }
        m.box(V(mid, y1 + 0.06, top + 0.03), V((g1 - g0) / 2 + 0.1, 0.07, 0.08), t == 0 ? Kit.oak : yellow, r: 0.025)
        if t > 0 { for k in 0..<7 { m.put(V(g0 + 0.05 + Float(k) * (g1 - g0 - 0.1) / 6, y1 + 0.128, top + 0.03), y: 32) { m.box(.zero, V(0.038, 0.01, 0.085), soot, r: 0.006) } } }
        if t == 0 {
            m.rod(V(g1 - 0.1, y1 + 0.16, top + 0.08), V(x1 + 0.06, y1 + 0.16, top + 0.08), 0.022, nil, Kit.iron)
            m.put(V((g1 + x1) / 2 + 0.03, y1 + 0.13, 0.43)) { for k in 0..<3 { m.box(V((Float(k) - 1) * 0.125, 0, 0), V(0.06, 0.025, 0.38), Kit.tone(own, m.luck.any(0.9, 1.1)), r: 0.012) }; for z in [-0.26, 0.26] as [Float] { m.box(V(0, 0.03, z), V(0.19, 0.016, 0.035), Kit.pale, r: 0.01) } }
        } else { for k in 0..<2 { m.box(V(mid, y1 - 0.02, top - 0.07 - Float(k) * 0.065), V((g1 - g0) / 2 - 0.04, 0.025, 0.028), own, r: 0.012) } }
        // A car looks out of it, with its lamps on
        m.put(V(mid, 1.62, floor + 0.02), z: 90, scale: 0.66) { Car.build(m, Car.pose(.stand), cloth) }
        m.lamps.append(Lamp(at: V(mid, 1.5, 0.7), color: V(2.8, 1.5, 0.5), reach: 0.9)); m.lamps.append(Lamp(at: V(mid, 2.35, 0.35), color: V(2.6, 1.6, 0.6), reach: 0.8))

        // A low roof, its front side to the viewer
        let ridge = (y0 + y1) / 2 - 0.1, run = y1 - ridge, lean = atan2(rise, run), half = simd_length(SIMD2(rise, run)) / 2 + 0.08, wide = (x1 - x0) / 2, xm = (x0 + x1) / 2
        m.put(V(xm, 0, 0), z: 90) { m.slab(.zero, [SIMD2(y0, high - 0.03), SIMD2(y1, high - 0.03), SIMD2(ridge, high + rise)], wide, t == 0 ? Kit.wood : t == 3 ? Kit.tone(Modern.steel, 1.2) : wall, r: 0.01) }
        m.put(V(xm, (ridge + y1) / 2, high + rise / 2 + 0.03), x: -lean * 180 / .pi) {
            let n = t == 3 ? 4 : 7, w = (2 * wide + 0.2) / Float(n)
            for i in 0..<n { let x = (Float(i) + 0.5) * w - wide - 0.1; m.box(V(x, 0, t == 0 ? m.luck.any(0, 0.02) : 0), V(w / 2 - 0.005, half - (t == 0 ? m.luck.any(0, 0.05) : 0), 0.032), t == 0 ? Kit.tone([Modern.rust, Kit.pale, Modern.scrap, Modern.rust, Kit.tone(own, 0.75), Modern.scrap, Modern.rust][i], m.luck.any(1, 1.2)) : Kit.tone(roof, m.luck.any(0.95, 1.08)), r: 0.015)
                if t > 0 && t < 3 { m.rod(V(x - w / 2, -half, 0.03), V(x - w / 2, half, 0.03), 0.022, nil, Kit.tone(roof, 0.85)) }
                if t == 3 { for s in sides { for e in sides { m.ball(V(x + s * (w / 2 - 0.05), e * (half - 0.07), 0.035), 0.024, Kit.gold) } } } }
            m.rod(V(-wide - 0.11, half, 0), V(wide + 0.11, half, 0), 0.04, nil, t == 0 ? Kit.oak : own)
        }
        m.put(V(xm, (ridge + y0) / 2, high + rise / 2 + 0.03), x: atan2(rise, ridge - y0) * 180 / .pi) { m.box(.zero, V(wide + 0.1, simd_length(SIMD2(rise, ridge - y0)) / 2 + 0.05, 0.03), Kit.tone(roof, 0.9), r: 0.015) }
        m.rod(V(x0 - 0.1, ridge, high + rise + 0.05), V(x1 + 0.1, ridge, high + rise + 0.05), 0.05, nil, t == 0 ? Kit.oak : post)
        // The sign that is seen from afar: a great wheel on the roof
        let r: Float = [0.31, 0.34, 0.37, 0.4][t], at = V(mid, y1 - 0.02, high + r + 0.12)
        for s in sides { m.rod(V(mid + s * 0.26, y1 - 0.12, high), at + V(s * 0.1, -0.08, 0), 0.035, nil, t == 0 ? Kit.oak : Kit.iron) }
        m.put(at, x: -90) {
            tyre(m, r, 0.085, own, blocks: 14); m.ring(V(0, 0, 0.07), r * 0.62, 0.026, t == 0 ? Kit.pale : t == 3 ? Kit.gold : Modern.cream)
            for k in 0..<5 { let a = Float(k) * 2 * .pi / 5 + 0.3; m.rod(V(0, 0, 0.075), V(cos(a), sin(a), 0) * r * 0.56 + V(0, 0, 0.075), 0.034, nil, t == 0 ? Kit.pale : Modern.cream) }
            m.ball(V(0, 0, 0.09), V(0.075, 0.075, 0.035), t == 0 ? Modern.rust : Kit.gold)
        }
        // The armoured one keeps a gun on its roof
        if t == 3 { m.put(V(1.74, ridge + 0.05, high + rise + 0.03), z: 52) {
            m.lathe(.zero, [SIMD2(0, -0.1), SIMD2(0.2, -0.1), SIMD2(0.2, 0.06), SIMD2(0.14, 0.19), SIMD2(0, 0.21)], own, r: 0.02); m.ring(V(0, 0, 0.02), 0.205, 0.022, Kit.gold)
            for s in sides { Modern.pipe(m, V(0.12, s * 0.05, 0.09), V(0.45, s * 0.05, 0.11), 0.034, Kit.iron, hoops: 1, mouth: 1.3) }
        } }

        // The crane beside the hall, an engine on its hook
        let foot = V(2.5, 0.62, 0.05), up: Float = [1.3, 1.42, 1.52, 1.6][t], tip = V(2.5, 1.6, up), hook = V(2.5, 1.55, 0.98)
        if t == 0 {
            for s in sides { Defences.log(m, foot + V(s * 0.24, -0.1, 0), foot + V(0, 0, up), 0.05, beam) }
            Defences.log(m, foot + V(0, 0.55, 0), foot + V(0, 0.02, up - 0.2), 0.045, beam); Defences.log(m, foot + V(0, -0.24, up - 0.1), tip + V(0, 0.08, 0.06), 0.055, Kit.wood)
        } else {
            m.box(foot + V(0, 0, 0.05), V(0.2, 0.2, 0.06), Defences.stones(t), r: 0.03); m.box(foot + V(0, 0, up / 2), V(0.075, 0.075, up / 2), beam, r: 0.02)
            m.box(V(2.5, (foot.y + tip.y) / 2 - 0.08, up), V(0.055, (tip.y - foot.y) / 2 + 0.2, 0.06), beam, r: 0.02); m.rod(foot + V(0, 0, up - 0.45), V(2.5, 1.12, up - 0.03), 0.035, nil, beam)
            for k in 0..<5 { m.put(V(2.56, 0.66 + Float(k) * 0.22, up), x: 35) { m.box(.zero, V(0.008, 0.035, 0.07), soot, r: 0.005) } }
            m.box(V(2.5, foot.y - 0.2, up - 0.02), V(0.11, 0.1, 0.13), Kit.iron, r: 0.03)
            if t > 1 { Kit.lantern(m, tip + V(0, 0.1, -0.13), 0.9) }
        }
        m.put(V(2.5, 1.55, up - 0.1), y: 90) { m.ring(.zero, 0.065, 0.022, brass) }
        m.rod(V(2.5, 1.55, up - 0.15), hook + V(0, 0, 0.05), 0.016, nil, t == 0 ? Kit.rope : Kit.iron); m.put(hook + V(0, 0, 0.01), x: 90) { m.ring(.zero, 0.035, 0.014, Kit.iron) }
        engine(m, hook, [Modern.rust, Modern.red, Modern.red, Modern.blue][t])
        m.box(V(2.5, 1.55, 0.13), V(0.24, 0.19, 0.03), Kit.pale, r: 0.01); for s in sides { m.box(V(2.5, 1.55 + s * 0.13, 0.08), V(0.24, 0.035, 0.04), Kit.oak, r: 0.01) }

        // Barrels of oil and tyres on both sides of the ramp
        let drums = [V(2.6, 2.3, 0.05), V(2.26, 2.5, 0.05), V(2.6, 2.66, 0.05), V(2.24, 2.14, 0.05)]
        for (k, q) in drums.prefix(t == 0 ? 2 : t == 1 ? 3 : 4).enumerated() { oil(m, q, [own, Modern.red, Kit.tone(Modern.steel, 1.3), yellow][(k + (t == 0 ? 1 : 0)) % 4], t == 3 ? Kit.gold : Modern.cream) }
        if t == 0 { m.ball(V(2.5, 2.66, 0.055), V(0.17, 0.11, 0.012), soot) }
        pile(m, V(0.26, 2.06, 0.05), t == 0 ? 2 : 3, Modern.soot); if t > 0 { pile(m, V(0.27, 2.56, 0.05), t == 3 ? 3 : 2, Modern.soot) }
        m.put(V(1.86, 1.98, 0.25), x: -74) { tyre(m, 0.2, 0.065, own) }
        // The clan's flag
        let pole = V(x0 + 0.06, ridge, high + rise)
        m.rod(pole, pole + V(0, 0, 0.62), 0.022, nil, t == 3 ? Kit.gold : Kit.pale); m.ball(pole + V(0, 0, 0.64), 0.038, Kit.gold)
        m.melt(0.012) { for k in 0..<9 { let s = Float(k) / 9; m.box(pole + V(0.04 + s * 0.4, -s * 0.16 + sin(s * 6) * 0.03, 0.47 - s * 0.03), V(0.03, 0.014, 0.12), cloth, r: 0.01) } }
        return m
    }
}

/// An armed car: four fat wheels, a badger at the wheel, two guns on a ring behind it.
enum Car {
    static let folk = Folk(name: "car", box: CGRect(x: -66, y: -42, width: 150, height: 130), build: Machines.build(0.98), pose: pose, dress: { build($0.m, $0.p, $0.clan) }, turned: 14, ground: ground)
    /// The wreck, which lies on the field when the car is lost.
    static var fallen: [Look] { [false, true].flatMap { foe in Side.allCases.map { side in
        var l = Look("car-\(side.rawValue)-fallen\(foe ? "-foe" : "")", size: 0, box: folk.box) {
            let m = Model(); m.put(.zero, z: folk.degrees(side), scale: folk.build.size) { build(m, pose(.stand), Kit.cloth(foe), isLost: true) }; return m
        }
        l.isTurned = true
        return l
    } } }
    /// The wheels: their radius, half of their width, their round edge, and how far they stand from the middle.
    private static let r: Float = 0.215, half: Float = 0.085, edge: Float = 0.038, axle: Float = 0.47, beside: Float = 0.35
    /// The lowest place of a tyre that is seen. `d` points down in the picture.
    static func ground(_ d: V) -> V {
        let n = simd_normalize(d), k = (r - edge) / simd_length(SIMD2(d.x, d.z))
        return V((d.x < 0 ? -axle : axle) + d.x * k + n.x * edge, (d.y < 0 ? -1 : 1) * (half - edge) + n.y * edge, r + d.z * k + n.z * edge)
    }

    /// `cover.x` here: how far the wheels have turned, in eighths of the steps; `aim.x`: which gun fires, 1 left, -1 right, 0 none.
    static func pose(_ f: Frame) -> Pose {
        var p = Pose()
        p.feet = [Foot(y: beside), Foot(y: -beside)]; p.aim = .zero; p.cover = .zero
        switch f {
        case .stand: break
        case .walk(let n): let a = Float(n) / 8 * 2 * .pi; p.cover.x = Float(n); p.hip.z = 0.016 * (1 + sin(2 * a)); p.lean = 2.2 * sin(a); p.roll = 2 * cos(a); p.nod = 4 * sin(a + 1); p.sway = a
        case .strike(let n):
            switch n {
            case 0: p.lean = 0.5; p.sway = 0.5
            case 1: p.lean = 1.5; p.nod = 8; p.sway = 1
            case 2: p.aim.x = 1; p.lean = -3; p.hip.x = -0.025; p.nod = -5; p.hit = 1; p.sway = 2.5
            case 3: p.aim.x = -1; p.lean = -2; p.hip.x = -0.02; p.hit = 0.8; p.sway = 3.5
            default: p.lean = 1; p.hit = 0.2; p.sway = 4.5
            }
        }
        return p
    }

    private static let sand = Mat(color: rgb(0xE8CC8C), stuff: .gloss, shine: 0.3)
    private static func wheel(_ m: Model, _ s: Float, _ own: Mat) {
        m.put(.zero, x: -s * 90) {
            Guard.tyre(m, r, half, own); m.ring(V(0, 0, half * 0.82), r * 0.6, 0.016, Modern.cream)
            for k in 0..<5 { let a = Float(k) * 2 * .pi / 5; m.rod(V(0, 0, half * 0.85), V(cos(a), sin(a), 0) * r * 0.55 + V(0, 0, half * 0.85), 0.018, nil, Modern.cream) }
            m.ball(V(0, 0, half * 0.9), V(0.045, 0.045, 0.028), Modern.brass)
        }
    }
    /// The driver: a badger in a scarf, with its goggles pushed up.
    private static func badger(_ m: Model, _ cloth: Mat, isLost: Bool) {
        let white = Mat(color: rgb(0xFFF3DE), stuff: .plain, shine: 0.1), dark = Mat(color: rgb(0x4A4450), stuff: .plain, shine: 0.15), coal = Mat(color: rgb(0x1E1A20), stuff: .gloss, shine: 0.9), brass = Modern.brass
        m.ball(V(-0.02, 0, -0.17), V(0.13, 0.16, 0.1), Troops.leather); m.ring(V(0, 0, -0.115), 0.1, 0.045, cloth)
        m.melt(0.03) { m.ball(.zero, V(0.155, 0.17, 0.15), white); m.ball(V(0.13, 0, -0.045), V(0.095, 0.075, 0.062), white) }
        for s in [Float(1), -1] {
            m.melt(0.015) { m.ball(V(0.05, s * 0.078, 0.035), V(0.118, 0.046, 0.112), dark); m.ball(V(-0.055, s * 0.085, 0.05), V(0.105, 0.06, 0.105), dark) }
            m.ball(V(-0.03, s * 0.145, 0.115), V(0.032, 0.05, 0.055), dark); m.ball(V(0.0, s * 0.152, 0.12), V(0.014, 0.03, 0.034), white)
            if isLost { m.rod(V(0.168, s * 0.055, 0.02), V(0.15, s * 0.105, 0.03), 0.012, nil, white) } else { m.ball(V(0.145, s * 0.078, 0.025), V(0.03, 0.03, 0.036), white); m.ball(V(0.16, s * 0.078, 0.025), V(0.022, 0.022, 0.028), coal); m.ball(V(0.178, s * 0.07, 0.04), 0.008, Mat(color: V(1, 1, 1), stuff: .glow)) }
            m.put(V(0.085, s * 0.062, 0.14), y: 48) { m.ring(.zero, 0.046, 0.016, brass); m.ball(.zero, V(0.042, 0.042, 0.014), Mat(color: rgb(0x8ED8F0), stuff: .gloss, shine: 0.9)) }
        }
        m.ball(V(0.222, 0, -0.022), V(0.03, 0.036, 0.026), coal)
        m.put(V(-0.01, 0, 0.065), y: 14) { m.ring(.zero, 0.147, 0.017, Troops.leather) }
    }

    /// The car looks along x. A lost one lies on its right wheels, and the left one in front has come off.
    static func build(_ m: Model, _ p: Pose, _ cloth: Mat, isLost: Bool = false) {
        var own = cloth; own.stuff = .metal; own.shine = 0.35
        let body = isLost ? Kit.tone(sand, 0.72) : sand, paint = isLost ? Kit.tone(own, 0.75) : own, iron = Kit.iron, steel = Modern.steel, brass = Modern.brass, cream = Modern.cream, soot = Modern.soot, sides = [Float(1), -1]
        func all() {
            for x in [axle, -axle] { for s in sides where !(isLost && x > 0 && s > 0) { m.put(V(x, s * beside, r), y: 18 * p.cover.x) { wheel(m, s, paint) } } }
            for x in [axle, -axle] { m.rod(V(x, -beside, r), V(x, beside, r), 0.035, nil, iron) }
            m.put(p.hip + V(0, 0, 0.25), y: p.lean, x: p.roll) { m.put(V(0, 0, -0.25)) {
                // The hull: a tub with a long sloping nose, a band of the clan's colour along it
                m.slab(.zero, [SIMD2(-0.7, 0.26), SIMD2(-0.6, 0.17), SIMD2(0.62, 0.17), SIMD2(0.78, 0.29), SIMD2(0.72, 0.42), SIMD2(0.3, 0.5), SIMD2(0.24, 0.56), SIMD2(-0.62, 0.56), SIMD2(-0.74, 0.44)], 0.265, body, r: 0.035)
                for s in sides {
                    m.box(V(-0.02, s * 0.275, 0.4), V(0.22, 0.03, 0.115), paint, r: 0.025); Modern.rivets(m, V(-0.19, s * 0.308, 0.47), V(0.15, s * 0.308, 0.47), 4, 0.018); m.ball(V(0.1, s * 0.312, 0.39), V(0.04, 0.014, 0.016), cream)
                    m.box(V(0, s * 0.33, 0.215), V(0.21, 0.07, 0.022), iron, r: 0.015)
                    // Round guards over the wheels
                    for x in [axle, -axle] { m.melt(0.02) { for k in 0..<7 { let a = (Float(k) * 24 + 18) * .pi / 180; m.put(V(x + cos(a) * 0.265, s * beside, r + sin(a) * 0.255), y: 90 - a * 180 / .pi) { m.box(.zero, V(0.07, 0.105, 0.018), paint, r: 0.014) } } } }
                    // Lamps
                    m.put(V(0.755, s * 0.185, 0.385), y: 90) { m.lathe(V(0, 0, -0.06), [SIMD2(0, 0), SIMD2(0.045, 0), SIMD2(0.072, 0.06), SIMD2(0.072, 0.095), SIMD2(0, 0.095)], brass, r: 0.01); m.ball(V(0, 0, 0.035), V(0.056, 0.056, 0.024), isLost ? soot : Kit.lamp) }
                }
                // The grille, the bumper, louvres on the bonnet
                m.put(V(0.775, 0, 0.3), y: 8) { m.box(.zero, V(0.02, 0.1, 0.075), soot, r: 0.012); for k in 0..<4 { m.box(V(0.015, (Float(k) - 1.5) * 0.05, 0), V(0.016, 0.011, 0.075), cream, r: 0.006) } }
                m.rod(V(0.83, -0.3, 0.2), V(0.83, 0.3, 0.2), 0.036, nil, iron); for s in sides { m.ball(V(0.83, s * 0.3, 0.2), 0.045, brass) }
                m.put(V(0.52, 0, 0.463), y: 10.5) { m.box(V(0, 0, 0.006), V(0.17, 0.085, 0.014), paint, r: 0.01); for s in sides { for k in 0..<3 { m.box(V(-0.1 + Float(k) * 0.08, s * 0.16, 0.008), V(0.024, 0.045, 0.014), Kit.tone(body, 0.72), r: 0.008) } } }
                // The open seat: a windscreen in front, the badger behind it
                m.box(V(0.1, 0, 0.56), V(0.17, 0.2, 0.014), soot, r: 0.01)
                m.put(V(0.285, 0, 0.6), y: -22) { for s in sides { m.rod(V(0, s * 0.215, -0.05), V(0, s * 0.215, 0.09), 0.018, nil, brass) }; m.rod(V(0, -0.215, 0.09), V(0, 0.215, 0.09), 0.018, nil, brass); m.box(V(0, 0, 0.01), V(0.01, 0.2, 0.07), Mat(color: rgb(0xA9DDEE), stuff: .gloss, shine: 0.9), r: 0.006) }
                m.put(V(0.1, 0, 0.8), z: isLost ? 20 : 5, y: isLost ? 26 : p.nod, scale: 0.98) { badger(m, cloth, isLost: isLost) }
                // Behind hangs a wheel, and a box with a rolled blanket
                m.put(V(-0.77, 0, 0.43), y: -84) { m.put(.zero, scale: 0.86) { Guard.tyre(m, r, 0.07, paint); m.ring(V(0, 0, 0.06), r * 0.6, 0.018, cream); m.ball(V(0, 0, 0.065), 0.045, brass) } }
                for s in sides { m.rod(V(-0.6, s * 0.23, 0.22), V(-0.82, s * 0.23, 0.2), 0.032, nil, iron) }

                // The ring with its two guns, higher than the driver's head, so that they shoot over it
                m.put(V(-0.34, 0, 0.56), y: isLost ? 16 : 0) {
                    m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.255, 0), SIMD2(0.255, 0.05), SIMD2(0, 0.05)], iron, r: 0.012); m.ring(V(0, 0, 0.055), 0.245, 0.022, brass)
                    m.lathe(V(0, 0, 0.05), [SIMD2(0, 0), SIMD2(0.22, 0), SIMD2(0.235, 0.12), SIMD2(0.2, 0.38), SIMD2(0.12, 0.45), SIMD2(0, 0.46)], paint, r: 0.03)
                    for k in 0..<8 { let a = (Float(k) + 0.5) * .pi / 4; m.ball(V(cos(a) * 0.235, sin(a) * 0.235, 0.15), 0.019, brass) }
                    m.lathe(V(0, 0, 0.5), [SIMD2(0, 0), SIMD2(0.1, 0), SIMD2(0.1, 0.03), SIMD2(0, 0.04)], iron, r: 0.01); m.ball(V(0, 0, 0.55), 0.024, brass)
                    m.box(V(0.19, 0, 0.35), V(0.045, 0.19, 0.095), cream, r: 0.03)
                    for s in sides {
                        let isHot = p.aim.x == s, b: Float = isHot ? 0.07 : 0, a = V(0.2 - b, s * 0.115, 0.36), e = V(0.72 - b, s * 0.115, 0.375)
                        Modern.pipe(m, a, e, 0.046, steel, hoops: 2, mouth: 1.35)
                        // Its box of rounds
                        m.box(V(0.06, s * 0.255, 0.33), V(0.085, 0.045, 0.075), Kit.tone(iron, 1.1), r: 0.018); for k in 0..<4 { m.rod(V(0.0 + Float(k) * 0.04, s * 0.255, 0.41), V(0.0 + Float(k) * 0.04, s * 0.2, 0.42), 0.014, nil, brass) }
                        if isHot {
                            Machines.flash(m, e, p.hit, 0.8)
                            for k in 0..<2 { let u = Float(k) * 0.13; m.put(V(0.02 - u, s * (0.33 + u * 0.7), 0.5 + u * 0.5), z: 40, y: Float(k) * 70) { m.rod(V(-0.03, 0, 0), V(0.03, 0, 0), 0.017, nil, brass) } }
                        } else if p.hit > 0, p.hit < 0.5 { m.melt(0.03) { m.ball(e + V(0.05, 0, 0.03), 0.04, cream); m.ball(e + V(0.07, 0.01, 0.09), 0.048, cream) } }
                    }
                }
                // The aerial with the clan's pennant
                let o = V(-0.62, 0.2, 0.54)
                m.rod(o, o + V(-0.05, 0, 0.74), 0.014, nil, brass); m.ball(o + V(-0.05, 0, 0.76), 0.028, Kit.gold)
                m.melt(0.012) { for k in 0..<8 { let t = Float(k) / 8; m.box(o + V(-0.07 - t * 0.26, sin(t * 6 - p.sway) * 0.04 * t, 0.64 - t * 0.02), V(0.026, 0.012, 0.085 * (1 - t) + 0.008), cloth, r: 0.01) } }
            } }
        }
        guard isLost else { return all() }
        m.put(V(-0.04, 0, -0.05), y: 9, x: -15) { all() }
        m.put(V(0.62, 0.66, 0.1), z: 20, x: 8) { m.put(.zero) { wheel(m, 1, paint) } }
        // Smoke from the bonnet, and what has burnt
        let smoke = Mat(color: rgb(0x8C8890), stuff: .plain, shine: 0)
        m.melt(0.05) { for (q, w) in [(V(0.5, 0.02, 0.5), Float(0.09)), (V(0.44, 0, 0.64), 0.12), (V(0.36, -0.03, 0.82), 0.13), (V(0.45, -0.04, 0.95), 0.09), (V(0.33, -0.02, 1.05), 0.065)] { m.ball(q, w, smoke, rough: 0.01) } }
        m.ball(V(0.56, 0.1, 0.45), V(0.07, 0.07, 0.05), Modern.ember); m.ball(V(0.6, -0.08, 0.42), V(0.05, 0.05, 0.035), Modern.ember)
        m.ball(V(0.3, 0.52, 0.008), V(0.2, 0.13, 0.01), soot)
    }
}
