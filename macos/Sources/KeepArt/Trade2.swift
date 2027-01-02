import Foundation
import simd

/// The depot, where goods leave by road, and the harbour, where they leave by water.
extension Trade {
    private static let orange = gloss(0xF08A2C), navy = gloss(0x2B4C74), mint = Mat(color: rgb(0x17A698), stuff: .gloss, shine: 0.45), coal = Mat(color: rgb(0x3E3A44), stuff: .gloss, shine: 0.3)
    private static let snow = cloth(0xFBF1DC), coat = Mat(color: rgb(0xAE5C2B), stuff: .gloss, shine: 0.15), sock = Mat(color: rgb(0xFFF8EC), stuff: .gloss, shine: 0.12), mane = Mat(color: rgb(0x4A2A1C), stuff: .plain, shine: 0.1), hoof = Mat(color: rgb(0x54423F), stuff: .plain, shine: 0.1)

    // MARK: What both use

    static func tyre(_ m: Model, _ p: V, _ r: Float, _ hub: Mat) {
        m.put(p, x: 90) { m.lathe(V(0, 0, -0.055), [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, 0.11), SIMD2(0, 0.11)], rubber, r: 0.03); for e in [-1, 1] as [Float] { m.ball(V(0, 0, e * 0.05), V(r * 0.55, r * 0.55, 0.025), hub); m.ball(V(0, 0, e * 0.07), V(r * 0.2, r * 0.2, 0.02), coal) } }
    }
    /// A plump bag that lies broad on its foot, its tied end short.
    private static func bag(_ m: Model, _ p: V, turn: Float, _ s: Float = 1, tie: Mat = red) {
        let k = Kit.tone(cloth(0xE0C48C), m.luck.any(0.88, 1.06))
        m.put(p, z: turn, scale: s) { m.box(V(0, 0, 0.105), V(0.15, 0.105, 0.11), k, r: 0.085); m.put(V(0.04, 0, 0.19), y: 28) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.045, 0), SIMD2(0.03, 0.035), SIMD2(0.065, 0.085), SIMD2(0, 0.07)], k, r: 0.008); m.ring(V(0, 0, 0.035), 0.033, 0.014, tie) } }
    }
    /// Upright boards on a wall, as on the sheds.
    private static func boards(_ m: Model, _ w: Float, _ h: Float, _ k: Mat) { let n = Int(w * 2 / 0.13); for i in 0..<n { m.box(V(-w + 2 * w * (Float(i) + 0.5) / Float(n), 0.01, h / 2), V(w / Float(n) - 0.005, 0.03, h / 2), Kit.tone(k, m.luck.any(0.84, 1.14)), r: 0.012, rough: 0.003) } }
    /// An open doorway: dark inside, with goods at its edge.
    private static func bay(_ m: Model, _ w: Float, _ h: Float, _ t: Int) {
        m.slab(.zero, outline(w + 0.06, h + 0.06, t), 0.06, trim(t), r: 0.02); m.slab(V(0, 0.01, 0), outline(w, h, t), 0.062, dusk)
        m.ball(V(0, 0.07, h * 0.8), 0.045, Kit.lamp); m.lamps.append(Lamp(at: m.place(V(0, 0.25, h * 0.7)), color: V(3, 1.8, 0.7), reach: 1))
    }
    /// The depot's sign: a wheel with eight spokes.
    private static func wheelSign(_ m: Model, _ p: V, _ r: Float, _ t: Int) {
        let k = [Kit.pale, cream, cream, white][t], rim = [Kit.pale, Kit.gold, sunny, Kit.gold][t]
        badge(m, p, r, t) { m.put(V(0, 0.01, 0), x: 90) { m.ring(.zero, r * 0.64, r * 0.12, k); for i in 0..<8 { let a = Float(i) * .pi / 4; m.rod(.zero, V(cos(a), sin(a), 0) * r * 0.62, r * 0.055, nil, k) }; m.ball(.zero, V(r * 0.2, r * 0.2, r * 0.16), rim) } }
    }
    /// The harbour's sign: an anchor.
    private static func anchorSign(_ m: Model, _ p: V, _ r: Float, _ t: Int) {
        let k = [Kit.pale, cream, cream, white][t], a = r * 0.095
        badge(m, p, r, t) {
            m.rod(V(0, 0.01, r * 0.35), V(0, 0.01, -r * 0.6), a, nil, k); m.rod(V(-r * 0.3, 0.01, r * 0.2), V(r * 0.3, 0.01, r * 0.2), a * 0.85, nil, k); m.put(V(0, 0.01, r * 0.5), x: 90) { m.ring(.zero, r * 0.14, a * 0.7, k) }
            m.melt(0.005) { for i in 0..<8 { func q(_ i: Int) -> V { let b = .pi * (1.12 + 0.76 * Float(i) / 8); return V(cos(b) * r * 0.52, 0.01, sin(b) * r * 0.5 - r * 0.1) }; m.rod(q(i), q(i + 1), a, nil, k) } }
            for e in [-1, 1] as [Float] { m.rod(V(e * r * 0.5, 0.01, -r * 0.3), V(e * r * 0.56, 0.01, -r * 0.05), a * 1.7, a * 0.3, k) }
        }
    }
    /// Two sides of a box of steel with ribs, for ships and lorries.
    static func container(_ m: Model, _ p: V, _ k: Mat, turn: Float = 0, _ s: Float = 1) {
        let h = V(0.3, 0.135, 0.135)
        m.put(p, z: turn, scale: s) {
            m.box(V(0, 0, h.z), h - 0.012, k, r: 0.012)
            for i in 0..<9 { let x = -0.25 + Float(i) * 0.0625; for e in [-1, 1] as [Float] { m.box(V(x, e * h.y * 0.95, h.z), V(0.014, 0.014, h.z * 0.86), Kit.tone(k, 1.12), r: 0.008) } }
            for z in [0.012, h.z * 2 - 0.012] { for e in [-1, 1] as [Float] { m.box(V(0, e * h.y, z), V(h.x, 0.014, 0.016), Kit.tone(k, 0.85), r: 0.006); m.box(V(e * h.x, 0, z), V(0.014, h.y, 0.016), Kit.tone(k, 0.85), r: 0.006) } }
            for x in [-1, 1] as [Float] { for y in [-1, 1] as [Float] { m.box(V(x * h.x, y * h.y, h.z), V(0.016, 0.016, h.z), Kit.tone(k, 0.85), r: 0.006) }; m.box(V(x * h.x, 0, h.z), V(0.012, 0.01, h.z * 0.9), Kit.tone(k, 0.8)); for y in [-0.05, 0.05] as [Float] { m.rod(V(x * (h.x + 0.008), y, 0.03), V(x * (h.x + 0.008), y, 0.24), 0.008, nil, steel) } }
        }
    }
    /// A beam of four thin bars with struts from a to b.
    private static func lattice(_ m: Model, _ a: V, _ b: V, _ w: Float, _ w2: Float, _ n: Int, _ k: Mat) {
        let d = simd_normalize(b - a), side = simd_normalize(simd_cross(d, abs(d.z) > 0.95 ? V(1, 0, 0) : V(0, 0, 1))), up = simd_cross(side, d)
        func q(_ i: Int, _ c: Int) -> V { let f = Float(i) / Float(n), r = mix(w, w2, f); return a + (b - a) * f + side * (c == 0 || c == 3 ? -r : r) + up * (c < 2 ? -r : r) }
        for c in 0..<4 { m.rod(q(0, c), q(n, c), 0.022, 0.018, k); for i in 0..<n { m.rod(q(i, (c + i % 2) % 4), q(i + 1, (c + 1 - i % 2) % 4), 0.012, nil, Kit.tone(k, 0.92)) } }
    }
    private static func horse(_ m: Model, _ p: V, _ s: Float) {
        let k = coat
        m.put(p, scale: s) {
            m.melt(0.08) { m.box(V(0, 0, 0.55), V(0.33, 0.15, 0.15), k, r: 0.14); m.ball(V(0.23, 0, 0.57), V(0.17, 0.165, 0.18), k); m.ball(V(-0.24, 0, 0.58), V(0.18, 0.18, 0.18), k); m.rod(V(0.28, 0, 0.65), V(0.42, 0, 0.94), 0.145, 0.09, k) }
            for x in [-0.27, 0.25] as [Float] { for y in [-0.1, 0.1] as [Float] { m.rod(V(x, y, 0.48), V(x, y, 0.2), 0.08, 0.05, k); m.rod(V(x, y, 0.2), V(x, y, 0.1), 0.055, 0.058, sock); m.rod(V(x, y, 0.07), V(x, y, 0.03), 0.06, 0.068, hoof) } }
            m.put(V(0.44, 0, 0.98), z: 38) {
                m.melt(0.04) { m.rod(.zero, V(0.19, 0, -0.13), 0.1, 0.068, k); m.ball(V(0.03, 0, -0.06), V(0.085, 0.075, 0.08), k) }
                m.ball(V(0.215, 0, -0.145), V(0.068, 0.066, 0.06), Kit.tone(k, 0.6)); m.rod(V(0.05, 0, 0.075), V(0.2, 0, -0.045), 0.032, 0.024, sock)
                for e in [-1, 1] as [Float] { m.ball(V(0.265, e * 0.034, -0.13), 0.013, dusk); m.rod(V(-0.03, e * 0.055, 0.07), V(-0.02, e * 0.065, 0.18), 0.036, 0.01, k); m.ball(V(0.08, e * 0.078, 0.005), 0.03, dusk); m.ball(V(0.095, e * 0.1, 0.018), 0.01, white) }
                m.melt(0.02) { m.ball(V(-0.03, 0, 0.1), 0.055, mane); m.rod(V(0, 0, 0.1), V(0.075, 0.02, 0.06), 0.04, 0.015, mane) }
            }
            m.melt(0.03) { for i in 0..<7 { let f = Float(i) / 6; m.ball(V(0.13 + 0.25 * f, 0, 0.74 + 0.33 * f), V(0.065, 0.05, 0.075), mane) } }
            m.melt(0.04) { m.rod(V(-0.39, 0, 0.66), V(-0.5, 0, 0.55), 0.05, 0.065, mane); m.rod(V(-0.5, 0, 0.55), V(-0.52, 0, 0.24), 0.07, 0.03, mane) }
            // Its collar and a strap round the belly
            m.put(V(0.29, 0, 0.66), y: 62) { m.ring(.zero, 0.165, 0.04, red) }; m.ball(V(-0.05, 0, 0.56), V(0.05, 0.172, 0.172), Kit.oak)
        }
    }

    // MARK: The depot

    static func depot(_ t: Int) -> Model {
        let m = Model()
        m.luck = Luck(300 + t)
        Kit.yard(m, 3)
        if t == 1 { floor(m, V(0.22, 0.22, 0), V(2.78, 2.78, 0), t, 0.3) }
        if t > 1 {
            floor(m, V(0.22, 0.22, 0), V(2.78, 1.5, 0), t, 0.32); m.box(V(1.5, 2.14, 0.05), V(1.28, 0.64, 0.035), tar, r: 0.015)
            for e in [1.53, 2.75] as [Float] { m.box(V(1.5, e, 0.07), V(1.28, 0.035, 0.035), t == 3 ? white : cream, r: 0.012) }
        }
        switch t {
        case 0:
            let p = V(1.42, 0.78, 0.03), hx: Float = 0.94, hy: Float = 0.46, high: Float = 0.78, rise: Float = 0.5
            house(m, p, hx, hy, high, rise, 0, alongX: true, Kit.tone(Kit.wood, 0.6))
            onY(m, p + V(0, hy, 0.1)) { boards(m, hx - 0.04, high - 0.12, Kit.wood) }; onX(m, p + V(hx, 0, 0.1)) { boards(m, hy - 0.04, high - 0.12, Kit.wood) }
            onX(m, p + V(hx, 0, high)) { for i in 0..<7 { let x = -0.36 + Float(i) * 0.12; m.box(V(x, 0.01, (rise - abs(x) * rise / hy) / 2), V(0.055, 0.03, (rise - abs(x) * rise / hy) / 2), Kit.tone(Kit.wood, m.luck.any(0.85, 1.12)), r: 0.012) }; m.slab(V(0, 0.02, 0.1), arch(0.1, 0.22), 0.04, Kit.pale); m.slab(V(0, 0.03, 0.12), arch(0.07, 0.17), 0.04, pane) }
            onY(m, p + V(0.38, hy, 0.06)) { bay(m, 0.34, 0.66, 2); bag(m, V(-0.17, 0.14, 0), turn: 10, 1.15); bag(m, V(0.14, 0.12, 0), turn: -14, 1.2); bag(m, V(0, 0.1, 0.26), turn: 20, 1.05) }
            onY(m, p + V(-0.42, hy, 0.06)) { barnDoor(m, .zero, 0.34, 0.62, 0) }
            wheelSign(m, p + V(0, hy + 0.3, high + 0.16), 0.27, 0)
            path(m, V(1.5, 2.05, 0), 1.2, 0.62)
            m.put(V(1.42, 2.12, 0.03), z: -8, scale: 1.45) { cart(m, .zero, turn: 0, 0) { bag(m, V(-0.2, 0.08, 0), turn: 12, 0.95); bag(m, V(-0.2, -0.09, 0), turn: -20, 0.95); bag(m, V(0.04, 0.08, 0), turn: 80, 0.95, tie: teal); bag(m, V(0.06, -0.09, 0), turn: 30, 0.95); bag(m, V(-0.08, 0, 0.2), turn: 50, 0.95); box(m, V(0.24, 0, 0), turn: 4, V(0.07, 0.12, 0.07), Kit.pale, Kit.wood) } }
            crate(m, V(0.46, 1.72, 0.03), turn: 10, V(0.19, 0.15, 0.1), 0) { heap(m, 0.15, 0.055, 1) }; bag(m, V(0.42, 2.42, 0.03), turn: -30, 1.25); bag(m, V(0.66, 2.56, 0.03), turn: 24, 1.2, tie: teal)
            barrel(m, V(2.66, 1.3, 0.03), 0.14, 0); barrel(m, V(2.62, 1.62, 0.03), 0.13, 0)
        case 1:
            let p = V(1.42, 0.78, 0.05), hx: Float = 1.06, hy: Float = 0.5, high: Float = 0.96, rise: Float = 0.52
            house(m, p, hx, hy, high, rise, 1, alongX: true)
            for x in [-0.68, 0, 0.68] as [Float] { onY(m, p + V(x, hy, 0.06)) { if x == 0 { bay(m, 0.26, 0.74, 1); box(m, V(-0.1, 0.12, 0), turn: 5, V(0.11, 0.09, 0.1), Kit.pale, Kit.wood); box(m, V(0.13, 0.12, 0), turn: -8, V(0.09, 0.08, 0.08), Kit.wood, Kit.pale); bag(m, V(-0.1, 0.1, 0.2), turn: 20, 0.8) } else { door(m, .zero, 0.26, 0.74, 1, Mat(color: rgb(0x2F7F6A), stuff: .wood, shine: 0.2)) } } }
            onX(m, p + V(hx, 0, 0.36)) { window(m, .zero, 0.13, 0.34, 1) }; onX(m, p + V(hx, 0, high + 0.1)) { window(m, .zero, 0.07, 0.15, 1) }
            // The sign has a small roof of its own
            m.put(p + V(0, 0.3, high + 0.3)) { m.box(V(0, -0.06, -0.06), V(0.3, 0.28, 0.26), Kit.tone(Kit.pale, 0.95)); m.slab(V(0, -0.06, 0.18), [SIMD2(-0.3, 0), SIMD2(0.3, 0), SIMD2(0, 0.22)], 0.28, Kit.tone(Kit.pale, 0.95)); gable(m, V(0, -0.02, 0.44), 0.4, 0.3, 0.34, 1) }
            wheelSign(m, p + V(0, 0.3 + 0.27, high + 0.3), 0.27, 1)
            // The wagon under its cloth, and the horse before it
            m.put(V(1.02, 2.2, 0.06)) {
                m.box(V(0, 0, 0.32), V(0.56, 0.24, 0.035), Kit.pale); for e in [-1, 1] as [Float] { m.box(V(0, e * 0.25, 0.43), V(0.57, 0.03, 0.1), blue); m.box(V(0, e * 0.265, 0.53), V(0.58, 0.035, 0.022), Kit.pale); m.box(V(e * 0.55, 0, 0.43), V(0.03, 0.25, 0.1), blue) }
                for (x, r) in [(-0.34, 0.24), (0.38, 0.19)] as [(Float, Float)] { m.rod(V(x, -0.33, r), V(x, 0.33, r), 0.035, nil, Kit.iron); for e in [-1, 1] as [Float] { wheel(m, V(x, e * 0.33, r), r - 0.03, Kit.pale, Kit.iron, spokes: 8) } }
                let hoop = (0...12).map { let a = Float($0) * .pi / 12; return SIMD2(cos(a) * 0.27, sin(a) * 0.36) }
                m.put(V(-0.14, 0, 0.56), z: 90) { for i in 0..<4 { m.slab(V(0, 0.315 - Float(i) * 0.21, 0), hoop, 0.1, Kit.tone(snow, i % 2 == 0 ? 1 : 0.96), r: 0.03) }; m.slab(V(0, -0.39, 0), hoop.map { $0 * 0.86 }, 0.035, dusk); for y in [-0.42, -0.21, 0, 0.21, 0.42] as [Float] { m.melt(0.004) { for j in 0..<12 { m.rod(V(hoop[j].x * 1.02, y, hoop[j].y * 1.02), V(hoop[j + 1].x * 1.02, y, hoop[j + 1].y * 1.02), 0.02, nil, Kit.tone(snow, 0.86)) } } } }
                bag(m, V(0.4, 0.08, 0.35), turn: 80, 0.95); bag(m, V(0.4, -0.12, 0.35), turn: 60, 0.95, tie: teal)
                for e in [-1, 1] as [Float] { m.rod(V(0.55, e * 0.2, 0.32), V(1.36, e * 0.2, 0.5), 0.028, 0.024, Kit.oak) }
            }
            horse(m, V(2.12, 2.2, 0.06), 0.98)
            box(m, V(0.4, 1.62, 0.07), turn: 6, V(0.16, 0.13, 0.13), Kit.pale, Kit.wood); box(m, V(2.62, 0.5, 0.07), turn: 0, V(0.12, 0.13, 0.13), Kit.pale, Kit.wood); barrel(m, V(2.66, 0.86, 0.07), 0.13, 1); barrel(m, V(2.62, 1.16, 0.07), 0.13, 1)
            lampPost(m, V(2.68, 1.62, 0), 1); lampPost(m, V(0.34, 2.72, 0), 1, 0.5)
        case 2:
            let p = V(1.42, 0.78, 0.05), hx: Float = 1.1, hy: Float = 0.5, high: Float = 1.06, rise: Float = 0.46
            house(m, p, hx, hy, high, rise, 2, alongX: true)
            m.box(p + V(0, hy + 0.12, 0.05), V(hx + 0.05, 0.14, 0.055), cream, r: 0.02)
            for x in [-0.72, 0, 0.72] as [Float] { onY(m, p + V(x, hy, 0.1)) { if x == 0.72 { bay(m, 0.27, 0.66, 2); box(m, V(-0.1, 0.11, 0), turn: 4, V(0.12, 0.09, 0.11), Kit.pale, Kit.wood); box(m, V(0.14, 0.12, 0), turn: -6, V(0.09, 0.08, 0.08), blue, cream); box(m, V(-0.08, 0.1, 0.22), turn: 10, V(0.09, 0.08, 0.07), red, cream) } else { barnDoor(m, .zero, 0.27, 0.66, 2) }; awning(m, V(0, 0.03, 0.86), 0.32, out: 0.24, down: 0.1, red, snow, 2) } }
            onX(m, p + V(hx, 0, 0.36)) { for x in [-0.22, 0.22] as [Float] { window(m, V(x, 0, 0), 0.1, 0.4, 2) } }; onX(m, p + V(hx, 0, high + 0.06)) { m.put(V(0, 0.03, 0.1), x: 90) { m.ring(.zero, 0.09, 0.025, cream) }; m.ball(V(0, 0.02, 0.1), V(0.085, 0.03, 0.085), pane) }
            // A stepped gable with the sign
            m.slab(p + V(0, hy - 0.04, high - 0.02), [SIMD2(-0.42, 0), SIMD2(0.42, 0), SIMD2(0.42, 0.24), SIMD2(0.3, 0.24), SIMD2(0.3, 0.5), SIMD2(0.17, 0.5), SIMD2(0.17, 0.66), SIMD2(-0.17, 0.66), SIMD2(-0.17, 0.5), SIMD2(-0.3, 0.5), SIMD2(-0.3, 0.24), SIMD2(-0.42, 0.24)], 0.08, brick)
            for (x, z, w) in [(0.36, 0.24, 0.085), (-0.36, 0.24, 0.085), (0.235, 0.5, 0.085), (-0.235, 0.5, 0.085), (0, 0.66, 0.2)] as [(Float, Float, Float)] { m.box(p + V(x, hy - 0.04, high - 0.01 + z), V(w, 0.11, 0.03), cream, r: 0.015) }
            wheelSign(m, p + V(0, hy + 0.08, high + 0.3), 0.25, 2)
            lorry(m, V(1.5, 2.16, 0.085))
            box(m, V(2.66, 1.66, 0.07), turn: 8, V(0.12, 0.12, 0.12), Kit.pale, Kit.wood); barrel(m, V(0.34, 1.66, 0.07), 0.12, 2)
            lampPost(m, V(2.72, 1.36, 0), 2); lampPost(m, V(0.3, 2.74, 0), 2)
        default:
            // A white hall on a raised dock, its roof a flat vault of teal
            let p = V(1.45, 0.78, 0.05), hx: Float = 1.16, hy: Float = 0.54, high: Float = 1.2, dock: Float = 0.28
            m.box(p + V(0, 0.08, dock / 2), V(hx + 0.06, hy + 0.12, dock / 2), Kit.tone(cream, 0.98), r: 0.02); m.box(p + V(0, hy + 0.205, dock - 0.05), V(hx + 0.06, 0.02, 0.035), sunny, r: 0.01)
            m.box(p + V(0, 0, high / 2), V(hx, hy, high / 2), white, r: 0.03); m.box(p + V(0, 0, high), V(hx + 0.08, hy + 0.08, 0.05), white, r: 0.025); m.box(p + V(0, 0, high - 0.055), V(hx + 0.05, hy + 0.05, 0.02), Kit.gold, r: 0.01)
            glassVault(m, p + V(0, 0, high + 0.04), hy + 0.02, hx + 0.02, 0.38, 6, Kit.gold, mint)
            for x in [-0.74, 0, 0.74] as [Float] { onY(m, p + V(x, hy, dock)) {
                m.box(V(0, 0.02, 0.33), V(0.31, 0.06, 0.35), Kit.gold, r: 0.02)
                if x == 0 { m.box(V(0, 0.03, 0.31), V(0.27, 0.06, 0.31), pane); m.box(V(0, 0.05, 0.56), V(0.27, 0.06, 0.06), teal, r: 0.02); box(m, V(-0.1, 0.12, 0), turn: 0, V(0.11, 0.08, 0.1), Kit.pale, Kit.wood); box(m, V(0.13, 0.12, 0), turn: 0, V(0.09, 0.08, 0.08), sunny, white); box(m, V(-0.08, 0.11, 0.2), turn: 8, V(0.08, 0.07, 0.06), red, white); m.lamps.append(Lamp(at: m.place(V(0, 0.35, 0.4)), color: V(3, 1.9, 0.8), reach: 1)) } else { for i in 0..<6 { m.box(V(0, 0.07, 0.05 + Float(i) * 0.104), V(0.265, 0.02, 0.047), Kit.tone(teal, i % 2 == 0 ? 1 : 1.1), r: 0.015) }; m.box(V(0, 0.09, 0.42), V(0.16, 0.012, 0.045), pane, r: 0.01) }
                for e in [-1, 1] as [Float] { m.box(V(e * 0.3, 0.24, -0.1), V(0.035, 0.025, 0.08), rubber, r: 0.015) }
            } }
            m.put(p + V(0, hy + 0.2, high - 0.17)) { m.box(.zero, V(hx + 0.02, 0.22, 0.025), glass, r: 0.015); m.rod(V(-hx - 0.02, 0.22, 0), V(hx + 0.02, 0.22, 0), 0.028, nil, Kit.gold) }
            onX(m, p + V(hx, 0, 0.34)) { m.box(V(0, 0.005, 0.32), V(0.38, 0.045, 0.3), Kit.gold, r: 0.02); m.box(V(0, 0.012, 0.32), V(0.35, 0.05, 0.27), glass, r: 0.015); for x in [-0.12, 0.12] as [Float] { m.box(V(x, 0.06, 0.32), V(0.012, 0.012, 0.27), white) }; m.box(V(0, 0.06, 0.32), V(0.35, 0.012, 0.012), white) }
            m.box(p + V(0, hy + 0.03, high + 0.2), V(0.5, 0.05, 0.17), white, r: 0.04); wheelSign(m, p + V(0, hy + 0.12, high + 0.3), 0.33, 3)
            truck(m, V(0.71, 2.12, 0.085)); forklift(m, V(1.86, 2.1, 0.085), turn: 28)
            for x in [0.34, 1.08, 1.82, 2.56] as [Float] { m.box(V(x, 2.02, 0.088), V(0.018, 0.5, 0.006), sunny, r: 0.004) }
            lampPost(m, V(2.74, 1.62, 0), 3); lampPost(m, V(0.3, 2.74, 0), 3)
        }
        return m
    }
    /// The red lorry along x, loaded.
    private static func lorry(_ m: Model, _ p: V) {
        m.put(p, scale: 1.08) {
            m.box(V(0, 0, 0.22), V(0.95, 0.15, 0.04), coal)
            for x in [-0.62, 0.66] as [Float] { for e in [-1, 1] as [Float] { tyre(m, V(x, e * 0.25, 0.16), 0.16, cream) } }
            m.box(V(-0.44, 0, 0.31), V(0.54, 0.3, 0.035), Kit.pale)
            for e in [-1, 1] as [Float] { for z in [0.4, 0.5] as [Float] { m.box(V(-0.44, e * 0.3, z), V(0.55, 0.022, 0.042), red, r: 0.012) }; for x in [-0.96, -0.62, -0.28, 0.08] as [Float] { m.box(V(x, e * 0.315, 0.43), V(0.028, 0.025, 0.13), Kit.tone(red, 0.8), r: 0.01) } }
            for x in [-0.97, 0.09] as [Float] { m.box(V(x, 0, 0.45), V(0.022, 0.3, 0.1), red, r: 0.012) }
            m.melt(0.03) { m.box(V(0.34, 0, 0.5), V(0.22, 0.28, 0.25), red, r: 0.06); m.box(V(0.74, 0, 0.4), V(0.25, 0.2, 0.15), red, r: 0.08) }
            m.box(V(0.34, 0, 0.66), V(0.19, 0.25, 0.14), red, r: 0.05); m.box(V(0.34, 0, 0.83), V(0.24, 0.29, 0.035), cream, r: 0.03)
            m.box(V(0.53, 0, 0.68), V(0.02, 0.2, 0.09), glass, r: 0.015); for e in [-1, 1] as [Float] { m.box(V(0.36, e * 0.25, 0.68), V(0.12, 0.02, 0.09), glass, r: 0.015); m.box(V(0.22, e * 0.285, 0.5), V(0.05, 0.01, 0.014), cream) }
            for e in [-1, 1] as [Float] { m.ball(V(0.66, e * 0.25, 0.3), V(0.23, 0.08, 0.1), Kit.tone(red, 0.85)); m.ball(V(0.97, e * 0.19, 0.42), V(0.045, 0.06, 0.06), pane); m.ring(V(0.97, e * 0.19, 0.42), 0.01, 0.02, cream) }
            m.box(V(0.99, 0, 0.39), V(0.02, 0.11, 0.11), cream, r: 0.02); for i in 0..<4 { m.box(V(1.01, -0.07 + Float(i) * 0.047, 0.39), V(0.01, 0.009, 0.09), coal) }; m.box(V(1.02, 0, 0.22), V(0.03, 0.28, 0.035), steel, r: 0.02)
            m.put(V(-0.44, 0, 0.345)) { box(m, V(-0.33, 0.06, 0), turn: 4, V(0.15, 0.17, 0.15), Kit.pale, Kit.wood); box(m, V(0.02, -0.1, 0), turn: 0, V(0.13, 0.13, 0.13), blue, cream); barrel(m, V(0.03, 0.15, 0), 0.11, 2); barrel(m, V(0.28, 0.14, 0), 0.11, 2); bag(m, V(0.34, -0.1, 0), turn: 80, 1.1); box(m, V(-0.3, 0.04, 0.3), turn: -12, V(0.11, 0.11, 0.08), sunny, Kit.wood) }
        }
    }
    /// The white lorry with its back to the dock; it looks to +y.
    private static func truck(_ m: Model, _ p: V) {
        m.put(p, z: 90) {
            m.box(V(0, 0, 0.2), V(0.68, 0.15, 0.045), coal); for x in [-0.46, -0.16, 0.5] as [Float] { for e in [-1, 1] as [Float] { tyre(m, V(x, e * 0.23, 0.13), 0.13, x == 0.5 ? Kit.gold : steel) } }
            m.box(V(-0.17, 0, 0.6), V(0.5, 0.29, 0.34), white, r: 0.04); for e in [-1, 1] as [Float] { m.box(V(-0.17, e * 0.285, 0.36), V(0.495, 0.015, 0.07), mint, r: 0.012); m.box(V(-0.17, e * 0.288, 0.455), V(0.495, 0.014, 0.014), Kit.gold, r: 0.008); m.put(V(-0.17, e * 0.29, 0.69), z: e < 0 ? 180 : 0) { m.put(.zero, x: 90) { m.ring(.zero, 0.13, 0.028, mint); for i in 0..<8 { let a = Float(i) * .pi / 4; m.rod(.zero, V(cos(a), sin(a), 0) * 0.125, 0.012, nil, mint) }; m.ball(.zero, V(0.04, 0.04, 0.03), Kit.gold) } } }
            m.melt(0.03) { m.box(V(0.5, 0, 0.44), V(0.17, 0.27, 0.21), mint, r: 0.07); m.box(V(0.48, 0, 0.66), V(0.14, 0.25, 0.14), mint, r: 0.08) }; m.ball(V(0.42, 0, 0.82), V(0.15, 0.22, 0.1), white)
            m.put(V(0.625, 0, 0.64), y: -10) { m.box(.zero, V(0.02, 0.21, 0.1), glass, r: 0.018) }; for e in [-1, 1] as [Float] { m.box(V(0.5, e * 0.252, 0.64), V(0.09, 0.02, 0.085), glass, r: 0.018); m.ball(V(0.67, e * 0.19, 0.36), V(0.03, 0.055, 0.035), pane); m.rod(V(0.6, e * 0.26, 0.7), V(0.64, e * 0.33, 0.68), 0.012, nil, coal); m.box(V(0.64, e * 0.34, 0.63), V(0.02, 0.02, 0.055), coal, r: 0.015) }
            m.box(V(0.67, 0, 0.45), V(0.012, 0.14, 0.03), white, r: 0.01); m.box(V(0.67, 0, 0.24), V(0.03, 0.27, 0.045), white, r: 0.02)
        }
    }
    private static func forklift(_ m: Model, _ p: V, turn: Float) {
        m.put(p, z: turn, scale: 1.05) {
            for x in [-0.17, 0.14] as [Float] { for e in [-1, 1] as [Float] { tyre(m, V(x, e * 0.14, 0.08), 0.08, cream) } }
            m.box(V(-0.08, 0, 0.18), V(0.2, 0.14, 0.09), sunny, r: 0.04); m.box(V(-0.23, 0, 0.27), V(0.07, 0.14, 0.09), sunny, r: 0.04); m.box(V(-0.03, 0, 0.31), V(0.07, 0.08, 0.03), coal, r: 0.02)
            for x in [-0.2, 0.1] as [Float] { for e in [-1, 1] as [Float] { m.rod(V(x, e * 0.12, 0.25), V(x * 0.9, e * 0.12, 0.6), 0.016, nil, coal) } }; m.box(V(-0.045, 0, 0.61), V(0.17, 0.15, 0.018), sunny, r: 0.015); m.ball(V(-0.05, 0, 0.65), 0.028, red)
            for e in [-1, 1] as [Float] { m.rod(V(0.19, e * 0.08, 0.05), V(0.19, e * 0.08, 0.66), 0.018, nil, coal); m.box(V(0.34, e * 0.07, 0.17), V(0.16, 0.02, 0.01), steel, r: 0.008) }
            box(m, V(0.38, 0, 0.18), turn: 0, V(0.14, 0.15, 0.11), Kit.pale, Kit.wood); box(m, V(0.38, 0, 0.4), turn: 6, V(0.1, 0.1, 0.07), red, white)
        }
    }

    // MARK: The harbour

    /// The outline of a ship from above: a round stern at -l, the bow at l.
    private static func plan(_ l: Float, _ w: Float, from: Float = -1) -> [SIMD2<Float>] {
        func half(_ x: Float) -> Float { let u = x / l; return w * (u < -0.7 ? 1 - 0.35 * (( -0.7 - u) / 0.3) * ((-0.7 - u) / 0.3) : u < 0.25 ? 1 : max(0.02, 1 - powf((u - 0.25) / 0.75, 1.9))) }
        let xs = (0...18).map { l * (from + (1 - from) * Float($0) / 18) }
        return xs.map { SIMD2($0, -half($0)) } + xs.reversed().map { SIMD2($0, half($0)) }
    }
    /// The hull of a ship along x in layers from the keel up, its bow at +x raised; the deck lies `deep` under the rim.
    private static func hull(_ m: Model, _ l: Float, _ w: Float, _ high: Float, _ n: Int, deep: Float, bow: Float, stern: Float = 0, deck: Mat, rim: Mat, _ k: (Int) -> Mat) {
        func flat(_ z: Float, _ o: [SIMD2<Float>], _ h: Float, _ k: Mat, cut: Bool = false) { m.put(V(0, 0, z), x: 90) { m.slab(.zero, o, h, k, r: 0.015, cut: cut) } }
        let h = high / Float(n)
        for i in 0..<n {
            let f = Float(i + 1) / Float(n), a = mix(0.86, 1, f), b = mix(0.72, 1, f.squareRoot()), z = h * (Float(i) + 0.5)
            if high - z < deep { m.melt(0) { flat(z, plan(l * a, w * b), h / 2 + 0.004, k(i)); flat(z, plan(l * a - 0.07, w * b - 0.05), h, deck, cut: true) } } else { flat(z, plan(l * a, w * b), h / 2 + 0.004, k(i)) }
        }
        func edge(_ o: [SIMD2<Float>], _ z: Float) { m.melt(0.004) { for i in 0..<(o.count - 1) { m.rod(V(o[i].x, o[i].y, z), V(o[i + 1].x, o[i + 1].y, z), 0.024, nil, rim) } } }
        let all = plan(l, w); edge(all + [all[0]], high)
        // The raised bow and stern
        if bow > 0 { let o = plan(l * 1.02, w * 1.03, from: 0.48); flat(high + bow / 2, o, bow / 2, k(n - 1)); edge(o + [o[0]], high + bow) }
        if stern > 0 { let o = [SIMD2(-l * 0.58, -w * 1.01), SIMD2(-l * 0.58, w * 1.01), SIMD2(-l * 0.9, w * 0.96), SIMD2(-l * 1.01, w * 0.72), SIMD2(-l * 1.01, -w * 0.72), SIMD2(-l * 0.9, -w * 0.96)]; flat(high + stern / 2, o, stern / 2, k(n - 1)); edge(o + [o[0]], high + stern) }
    }
    /// A sail of cloth strips that the wind fills; corners as x at the foot and at the top.
    private static func sail(_ m: Model, _ a: (Float, Float), _ b: (Float, Float), _ z0: Float, _ z1: Float, _ n: Int, belly: Float, _ k: (Int) -> Mat) {
        func y(_ f: Float) -> Float { sin(f * .pi) * belly }
        for i in 0..<n {
            let f = Float(i) / Float(n), g = Float(i + 1) / Float(n), z = mix(z0, z1, f), h = (z1 - z0) / Float(n)
            m.put(V(0, y(f), z), x: -atan2(y(g) - y(f), h) * 180 / .pi) { m.slab(.zero, [SIMD2(mix(a.0, b.0, f), 0), SIMD2(mix(a.1, b.1, f), 0), SIMD2(mix(a.1, b.1, g), h + 0.012), SIMD2(mix(a.0, b.0, g), h + 0.012)], 0.016, k(i), r: 0.008) }
        }
    }
    private static func rope(_ m: Model, _ a: V, _ b: V, sag: Float, _ r: Float = 0.014, _ k: Mat = Kit.rope) { func q(_ i: Int) -> V { let f = Float(i) / 6; return a + (b - a) * f - V(0, 0, sag * sin(f * .pi)) }; m.melt(0.004) { for i in 0..<6 { m.rod(q(i), q(i + 1), r, nil, k) } } }
    private static func bollard(_ m: Model, _ p: V, _ t: Int) { m.rod(p, p + V(0, 0, 0.1), 0.045, 0.04, t == 1 ? Kit.wood : t == 2 ? coal : Kit.gold); m.ball(p + V(0, 0, 0.12), V(0.062, 0.062, 0.035), t == 1 ? Kit.oak : t == 2 ? coal : Kit.gold) }
    private static func lifeRing(_ m: Model, _ p: V, _ r: Float) { m.put(p, x: 90) { m.ring(.zero, r, r * 0.3, white); for k in 0..<4 { m.put(V(cos(Float(k) * .pi / 2 + 0.78) * r, sin(Float(k) * .pi / 2 + 0.78) * r, 0), z: Float(k) * 90 + 45) { m.box(.zero, V(r * 0.33, r * 0.3, r * 0.33), red, r: r * 0.25) } } } }
    /// A net between two poles with its floats.
    private static func net(_ m: Model, _ a: V, _ b: V, _ h: Float) {
        for q in [a, b] { m.rod(q, q + V(0, 0, h + 0.06), 0.036, 0.03, Defences.bark) }; m.rod(a + V(0, 0, h), b + V(0, 0, h), 0.024, nil, Kit.wood)
        let n = 9, k = Kit.tone(Kit.rope, 0.95); func q(_ i: Int, _ j: Int) -> V { let f = Float(i) / Float(n), g = Float(j) / 5; return a + (b - a) * (0.06 + 0.88 * f) + V(0, 0, h - g * (h * 0.72 + 0.07 * sin(f * 9))) }
        for i in 0...n { for j in 0..<5 { if i < n { m.rod(q(i, j), q(i + 1, j + 1), 0.009, nil, k); m.rod(q(i + 1, j), q(i, j + 1), 0.009, nil, k) } } }
        for i in 0...n where i % 2 == 0 { m.ball(q(i, 5), 0.035, i % 4 == 0 ? red : sunny) }
    }

    static func harbour(_ t: Int) -> Model {
        let m = Model()
        m.luck = Luck(400 + t)
        // Its ground as `Kit.yard` makes it, but grass grows only on the land and stones lie round the water
        let shore: Float = 1.74
        var ground = sand; ground.isGround = true
        m.box(V(1.5, 1.5, 0), V(1.4, 1.4, 0.05), ground, r: 0.045, rough: 0.03)
        for i in 0..<58 {
            let side = i % 4, a = m.luck.any(0.12, 2.88), e = m.luck.any(0.08, 0.14), p = side == 0 ? V(a, e, 0.03) : side == 1 ? V(e, a, 0.03) : side == 2 ? V(a, 3 - e, 0.03) : V(3 - e, a, 0.03)
            if p.y > shore || i % 3 == 0 { let s = m.luck.any(0.055, 0.11); m.ball(p, V(s, s * 0.9, s * 0.8), Kit.tone(Kit.stone, m.luck.any(0.78, 1.02)), rough: 0.015) } else { Kit.tuft(m, p) }
        }
        // Its own water at the near left
        m.box(V(1.5, (shore + 2.91) / 2, 0.035), V(1.4, (2.91 - shore) / 2, 0.055), waterTop, r: 0.03)
        for k in 0..<13 { m.rod(V(0.12 + Float(k) * 0.22, shore + 0.03 + m.luck.any(-0.02, 0.02), 0.085), V(0.25 + Float(k) * 0.22, shore + 0.03 + m.luck.any(-0.02, 0.02), 0.085), 0.03, 0.02, white) }
        for (x, y, w) in [(0.4, 2.8, 0.13), (1.3, 2.76, 0.1), (2.3, 2.8, 0.13), (2.74, 2.5, 0.08), (2.66, 2.02, 0.1), (0.3, 2.06, 0.09), (1.8, 2.74, 0.07)] as [(Float, Float, Float)] { m.rod(V(x - w, y, 0.09), V(x + w, y, 0.09), 0.011, nil, white) }
        // The quay stands over the water
        let z: Float = t == 0 ? 0.03 : 0.3
        if t > 0 {
            masonry(m, V(1.5, 0.93, 0), 1.32, 0.79, 0.24, rows: 2, t == 1 ? Defences.field : Kit.tone(paved, t == 2 ? 0.92 : 1.05), wide: 0.3)
            m.put(V(0, 0, 0.215)) { floor(m, V(0.18, 0.14, 0), V(2.82, 1.72, 0), t, 0.32) }
            m.box(V(1.5, 1.7, 0.27), V(1.34, 0.06, 0.045), t == 1 ? Kit.stone : t == 2 ? cream : white, r: 0.02); if t == 3 { m.box(V(1.5, 1.765, 0.27), V(1.34, 0.01, 0.018), Kit.gold, r: 0.006) }
            for x in [0.4, 1.95, 2.66] as [Float] { bollard(m, V(x, 1.58, 0.3), t) }
            if t > 1 { for x in [0.62, 1.2, 1.78, 2.36] as [Float] { m.ball(V(x, 1.79, 0.16), V(0.07, 0.04, 0.07), rubber) } }
        }
        switch t {
        case 0:
            house(m, V(2.02, 0.62, z), 0.46, 0.36, 0.62, 0.42, 0, alongX: false)
            onY(m, V(2.02, 0.98, z + 0.07)) { door(m, V(-0.14, 0, 0), 0.13, 0.42, 0); window(m, V(0.22, 0, 0.19), 0.08, 0.18, 0) }; onX(m, V(2.48, 0.62, z + 0.24)) { window(m, .zero, 0.09, 0.2, 0) }
            anchorSign(m, V(2.02, 1.16, z + 0.78), 0.23, 0)
            net(m, V(0.42, 1.18, 0), V(1.24, 0.62, 0), 0.62)
            // The jetty of planks
            let w: Float = 0.2, x0: Float = 2.1
            for k in 0..<13 { m.box(V(x0 + m.luck.any(-0.012, 0.012), 1.5 + Float(k) * 0.108, 0.25), V(w + 0.03, 0.048, 0.022), Kit.tone(Kit.pale, m.luck.any(0.86, 1.1)), r: 0.012) }
            m.put(V(x0, 1.4, 0.14), x: 32) { m.box(.zero, V(w, 0.14, 0.02), Kit.pale) }
            for y in [1.62, 2.18, 2.8] as [Float] { for s in [-1, 1] as [Float] { m.rod(V(x0 + s * (w + 0.02), y, 0), V(x0 + s * (w + 0.02), y, 0.42), 0.048, nil, Kit.wood); m.ball(V(x0 + s * (w + 0.02), y, 0.43), V(0.052, 0.052, 0.03), Kit.pale); m.ring(V(x0 + s * (w + 0.02), y, 0.35), 0.046, 0.014, Kit.rope) } }
            m.put(V(1.02, 2.34, 0.05), z: -6) {
                hull(m, 0.72, 0.25, 0.27, 3, deep: 0.12, bow: 0.05, deck: Kit.tone(Kit.pale, 0.85), rim: Kit.pale) { i in Kit.tone([Kit.wood, Kit.wood, Mat(color: rgb(0x17A698), stuff: .wood, shine: 0.2)][i], 1 + Float(i) * 0.04) }
                for x in [-0.42, -0.1] as [Float] { m.box(V(x, 0, 0.22), V(0.05, 0.22, 0.016), Kit.pale) }
                m.rod(V(0.12, 0, 0.1), V(0.12, 0, 1.38), 0.032, 0.022, Kit.pale); m.rod(V(0.12, 0, 0.42), V(-0.56, 0.03, 0.4), 0.022, nil, Kit.pale); m.ball(V(0.12, 0, 1.4), 0.035, Kit.oak)
                sail(m, (-0.54, 0.09), (0.0, 0.09), 0.45, 1.28, 7, belly: 0.09) { $0 % 3 == 1 ? cloth(0xE0402F) : snow }
                sail(m, (0.18, 0.68), (0.16, 0.19), 0.38, 1.16, 5, belly: 0.06) { _ in snow }
                m.rod(V(0.71, 0, 0.33), V(0.13, 0, 1.3), 0.008, nil, Kit.rope)
            }
            rope(m, V(1.72, 2.25, 0.32), V(1.88, 2.18, 0.36), sag: 0.05)
            barrel(m, V(2.68, 1.24, 0.03), 0.13, 0); basket(m, V(2.62, 1.52, 0.03), 0.13); crate(m, V(1.5, 1.36, 0.03), turn: 12, V(0.17, 0.13, 0.08), 0) { for k in 0..<5 { m.ball(V(-0.1 + Float(k) * 0.05, k % 2 == 0 ? 0.04 : -0.05, 0.02), V(0.1, 0.034, 0.035), steel) } }; barrel(m, V(1.16, 1.3, 0.03), 0.12, 0)
        case 1:
            house(m, V(2.16, 0.68, z), 0.5, 0.42, 0.82, 0.46, 1, alongX: false)
            onY(m, V(2.16, 1.1, z + 0.07)) { door(m, V(-0.16, 0, 0), 0.17, 0.54, 1, blue); window(m, V(0.26, 0, 0.2), 0.09, 0.26, 1) }; onX(m, V(2.66, 0.68, z + 0.28)) { window(m, .zero, 0.11, 0.28, 1) }
            anchorSign(m, V(2.16, 1.27, z + 0.98), 0.25, 1)
            // The crane of oak with its tread wheel
            m.put(V(0.98, 1.16, z)) {
                Kit.block(m, .zero, 0.24, 0.16, rows: 1, across: 2); m.rod(V(0, 0, 0.1), V(0, 0, 1.42), 0.075, 0.06, Kit.wood); for a in [45, 135, 225, 315] as [Float] { m.put(.zero, z: a) { m.rod(V(0.25, 0, 0.16), V(0.02, 0, 0.62), 0.036, nil, Kit.oak) } }
                m.rod(V(0, -0.42, 1.14), V(0, 1.14, 1.5), 0.06, 0.045, Kit.wood); m.rod(V(0, 0.05, 0.78), V(0, 0.62, 1.34), 0.042, nil, Kit.oak); for z in [0.72, 1.24] as [Float] { m.ring(V(0, 0, z), 0.07, 0.022, Kit.iron) }
                m.put(V(0, 1.1, 1.4), z: 90) { wheel(m, .zero, 0.07, Kit.pale, Kit.iron, spokes: 4) }; m.rod(V(0, 1.16, 1.4), V(0, 1.16, 0.86), 0.014, nil, Kit.rope)
                for x in [0.1, 0.24] as [Float] { m.put(V(x, -0.02, 0.5), z: 90) { m.put(.zero, x: 90) { m.ring(.zero, 0.3, 0.034, Kit.pale); for k in 0..<4 { let a = Float(k) * .pi / 4; m.rod(-V(cos(a), sin(a), 0) * 0.29, V(cos(a), sin(a), 0) * 0.29, 0.02, nil, Kit.wood) } } } }; for k in 0..<12 { let a = Float(k) * .pi / 6; m.rod(V(0.1, -0.02 + cos(a) * 0.29, 0.5 + sin(a) * 0.29), V(0.24, -0.02 + cos(a) * 0.29, 0.5 + sin(a) * 0.29), 0.02, nil, Kit.pale) }
                m.put(V(0, 1.16, 0.56)) { box(m, .zero, turn: 10, V(0.13, 0.12, 0.1), Kit.pale, Kit.wood); for x in [-1, 1] as [Float] { m.rod(V(x * 0.12, 0, 0.2), V(0, 0, 0.32), 0.012, nil, Kit.rope) } }
            }
            m.put(V(1.4, 2.36, 0.04)) {
                hull(m, 1.1, 0.32, 0.38, 4, deep: 0.13, bow: 0.13, stern: 0.16, deck: Kit.tone(Kit.pale, 0.85), rim: Kit.gold) { i in [Kit.oak, Kit.wood, Kit.tone(Kit.wood, 1.1), Mat(color: rgb(0xC94A35), stuff: .wood, shine: 0.2)][i] }
                m.rod(V(0.3, 0, 0.2), V(0.3, 0, 1.6), 0.045, 0.03, Kit.pale); m.ball(V(0.3, 0, 1.62), 0.045, Kit.gold)
                m.rod(V(-0.16, 0.05, 1.36), V(0.76, 0.05, 1.36), 0.028, nil, Kit.wood); sail(m, (-0.1, 0.7), (-0.12, 0.72), 0.66, 1.35, 6, belly: 0.14) { $0 % 2 == 0 ? snow : cloth(0x2F7FC2) }
                m.slab(V(0.32, 0, 1.46), [SIMD2(0, 0), SIMD2(0.22, 0.06), SIMD2(0, 0.13)], 0.012, red)
                m.rod(V(1.08, 0, 0.5), V(1.3, 0, 0.64), 0.028, 0.018, Kit.pale); m.rod(V(1.24, 0, 0.6), V(0.3, 0, 1.56), 0.009, nil, Kit.rope); m.rod(V(-0.95, 0, 0.56), V(0.3, 0, 1.56), 0.009, nil, Kit.rope)
                barrel(m, V(-0.1, 0.1, 0.25), 0.1, 1); bag(m, V(-0.48, 0.1, 0.25), turn: 30, 0.9); bag(m, V(-0.3, -0.08, 0.25), turn: 60, 0.9, tie: teal); Kit.lantern(m, V(-1.0, 0, 0.66), 0.9)
                for x in [-0.9, -0.72] as [Float] { m.box(V(x, 0.305, 0.46), V(0.05, 0.02, 0.045), pane, r: 0.01) }
            }
            rope(m, V(0.4, 1.58, 0.4), V(0.5, 2.06, 0.44), sag: 0.07)
            box(m, V(0.46, 0.5, z), turn: 5, V(0.18, 0.16, 0.15), Kit.pale, Kit.wood); box(m, V(0.86, 0.5, z), turn: -6, V(0.15, 0.14, 0.12), Kit.wood, Kit.pale); barrel(m, V(1.28, 0.5, z), 0.13, 1); bag(m, V(0.44, 0.94, z), turn: 30, 1.1); bag(m, V(1.5, 1.5, z), turn: -10, 1.05, tie: teal); barrel(m, V(2.5, 1.38, z), 0.12, 1)
            lampPost(m, V(1.56, 1.24, z), 1, 0.55)
        case 2:
            house(m, V(2.2, 0.68, z), 0.5, 0.42, 0.98, 0.44, 2, alongX: false)
            onY(m, V(2.2, 1.1, z + 0.07)) { door(m, V(-0.18, 0, 0), 0.15, 0.52, 2); window(m, V(0.22, 0, 0.18), 0.11, 0.3, 2) }; onX(m, V(2.7, 0.68, z + 0.3)) { window(m, V(-0.18, 0, 0), 0.09, 0.36, 2); window(m, V(0.18, 0, 0), 0.09, 0.36, 2) }
            anchorSign(m, V(2.2, 1.27, z + 1.12), 0.25, 2)
            // The steel crane turns on a foot of four legs
            m.put(V(1.22, 1.0, z), scale: 1.14) {
                let k = sunny
                for x in [-1, 1] as [Float] { for y in [-1, 1] as [Float] { m.rod(V(x * 0.3, y * 0.3, 0), V(x * 0.17, y * 0.17, 0.52), 0.045, nil, blue); m.box(V(x * 0.3, y * 0.3, 0.03), V(0.07, 0.07, 0.035), coal) }; m.rod(V(x * 0.25, -0.25, 0.2), V(x * 0.25, 0.25, 0.2), 0.025, nil, blue); m.rod(V(-0.25, x * 0.25, 0.2), V(0.25, x * 0.25, 0.2), 0.025, nil, blue) }
                disc(m, V(0, 0, 0.5), 0.27, 0.07, blue); disc(m, V(0, 0, 0.56), 0.2, 0.06, coal)
                m.box(V(0, -0.08, 0.8), V(0.2, 0.27, 0.19), k, r: 0.04); m.box(V(0, -0.1, 1.01), V(0.23, 0.3, 0.03), cream, r: 0.02); m.box(V(0, 0.1, 0.84), V(0.205, 0.1, 0.09), glass, r: 0.015); m.box(V(0, -0.4, 0.76), V(0.17, 0.08, 0.14), coal, r: 0.03)
                lattice(m, V(0, 0.12, 0.72), V(0, 1.16, 1.68), 0.09, 0.04, 8, k); m.rod(V(0, -0.25, 1.0), V(0, -0.1, 1.42), 0.03, nil, k); m.rod(V(0, -0.1, 1.42), V(0, 1.14, 1.68), 0.012, nil, coal); m.rod(V(0, -0.1, 1.42), V(0, -0.4, 0.88), 0.012, nil, coal)
                m.put(V(0, 1.18, 1.68), z: 90) { wheel(m, .zero, 0.06, k, coal, spokes: 4) }; m.rod(V(0, 1.25, 1.66), V(0, 1.25, 0.98), 0.014, nil, coal); m.ball(V(0, 1.25, 0.98), V(0.04, 0.04, 0.055), red)
                m.put(V(0, 1.25, 0.66)) { box(m, .zero, turn: 12, V(0.15, 0.13, 0.11), Kit.pale, Kit.wood); for x in [-1, 1] as [Float] { m.rod(V(x * 0.13, 0, 0.22), V(0, 0, 0.32), 0.012, nil, coal) } }
            }
            m.put(V(1.5, 2.36, 0.04)) {
                hull(m, 1.28, 0.33, 0.4, 5, deep: 0.1, bow: 0.12, deck: Kit.pale, rim: cream) { i in i < 2 ? red : navy }
                m.box(V(-0.62, 0, 0.45), V(0.4, 0.23, 0.15), cream, r: 0.03); m.box(V(-0.62, 0, 0.61), V(0.44, 0.27, 0.022), Kit.pale, r: 0.015)
                m.box(V(-0.36, 0, 0.74), V(0.13, 0.2, 0.13), cream, r: 0.03); m.box(V(-0.36, 0, 0.78), V(0.138, 0.17, 0.05), glass, r: 0.01); m.box(V(-0.36, 0, 0.78), V(0.1, 0.207, 0.05), glass, r: 0.01); m.box(V(-0.36, 0, 0.885), V(0.17, 0.24, 0.022), red, r: 0.02)
                for x in [-0.9, -0.72, -0.54, -0.36] as [Float] { m.ball(V(x, 0.225, 0.47), V(0.045, 0.025, 0.045), pane); m.put(V(x, 0.235, 0.47), x: 90) { m.ring(.zero, 0.048, 0.012, Defences.brass) } }
                m.put(V(-0.74, 0, 0.6), y: -5) { disc(m, .zero, 0.13, 0.5, red); disc(m, V(0, 0, 0.26), 0.137, 0.1, cream); disc(m, V(0, 0, 0.44), 0.14, 0.1, coal) }
                m.rod(V(0.72, 0, 0.4), V(0.72, 0, 1.05), 0.026, 0.018, cream); m.rod(V(0.72, 0, 1.0), V(-0.36, 0, 0.92), 0.008, nil, coal); m.rod(V(0.72, 0, 1.0), V(1.22, 0, 0.56), 0.008, nil, coal); m.ball(V(0.72, 0, 1.07), 0.03, pane)
                box(m, V(0.0, 0.05, 0.3), turn: 0, V(0.14, 0.16, 0.13), Kit.pale, Kit.wood); box(m, V(0.34, 0.1, 0.3), turn: 6, V(0.12, 0.11, 0.1), blue, cream); barrel(m, V(0.32, -0.12, 0.3), 0.1, 2)
                lifeRing(m, V(-0.2, 0.235, 0.47), 0.06)
            }
            rope(m, V(2.66, 1.58, 0.4), V(2.5, 2.2, 0.5), sag: 0.08)
            for (x, y, h, k) in [(0.4, 0.44, 0, 0), (0.78, 0.44, 0, 1), (0.58, 0.44, 1, 2), (1.2, 0.42, 0, 0), (0.72, 1.4, 0, 2), (0.36, 1.3, 0, 0)] as [(Float, Float, Float, Int)] { box(m, V(x, y, z + h * 0.3), turn: m.luck.any(-8, 8), V(0.16, 0.15, 0.15) * (y > 1 ? 0.85 : 1), [Kit.pale, blue, green][k], k == 0 ? Kit.wood : cream) }
            barrel(m, V(1.78, 1.32, z), 0.11, 2); lampPost(m, V(2.56, 1.42, z), 2, 0.5)
        default:
            let kinds = [red, mint, sunny, navy, orange, white]
            for (x, y, h, k) in [(0.52, 0.38, 0, 3), (0.52, 0.38, 1, 0), (0.52, 0.38, 2, 2), (1.16, 0.38, 0, 1), (1.16, 0.38, 1, 4), (1.8, 0.38, 0, 0), (1.8, 0.38, 1, 1), (0.52, 0.7, 0, 1), (0.52, 0.7, 1, 4), (1.8, 0.7, 0, 2)] as [(Float, Float, Float, Int)] { container(m, V(x, y, z + h * 0.272), kinds[k]) }
            // The little lighthouse
            m.put(V(2.5, 0.58, z)) {
                disc(m, .zero, 0.33, 0.1, Kit.tone(cream, 1.02)); for i in 0..<5 { let a = 0.25 - Float(i) * 0.022, h: Float = 0.24; m.lathe(V(0, 0, 0.08 + Float(i) * h), [SIMD2(0, 0), SIMD2(a, 0), SIMD2(a - 0.022, h), SIMD2(0, h)], i % 2 == 0 ? white : mint, r: 0.006) }
                disc(m, V(0, 0, 1.27), 0.22, 0.05, white); m.ring(V(0, 0, 1.4), 0.205, 0.013, Kit.gold); for k in 0..<10 { let a = Float(k) * .pi / 5; m.rod(V(cos(a) * 0.205, sin(a) * 0.205, 1.3), V(cos(a) * 0.205, sin(a) * 0.205, 1.4), 0.011, nil, Kit.gold) }
                m.lathe(V(0, 0, 1.31), [SIMD2(0, 0), SIMD2(0.12, 0), SIMD2(0.12, 0.22), SIMD2(0, 0.22)], pane); for k in 0..<6 { let a = Float(k) * .pi / 3; m.rod(V(cos(a) * 0.125, sin(a) * 0.125, 1.31), V(cos(a) * 0.125, sin(a) * 0.125, 1.53), 0.013, nil, white) }
                m.lathe(V(0, 0, 1.53), [SIMD2(0, 0), SIMD2(0.18, 0), SIMD2(0.13, 0.09), SIMD2(0, 0.17)], teal); m.ball(V(0, 0, 1.72), 0.038, Kit.gold); m.lamps.append(Lamp(at: m.place(V(0.1, 0.25, 1.42)), color: V(4.5, 3, 1.2), reach: 1.6))
                m.put(.zero, z: -45) { onY(m, V(0, 0.235, 0.08)) { door(m, .zero, 0.085, 0.3, 3) } }; m.put(.zero, z: -20) { anchorSign(m, V(0, 0.23, 0.72), 0.17, 3) }
            }
            // The gantry crane: two gates and a long arm over the ship
            m.put(V(1.16, 1.18, z)) {
                for y in [-0.24, 0.3] as [Float] { for x in [-1, 1] as [Float] { m.box(V(x * 0.4, y, 0.68), V(0.045, 0.045, 0.66), white, r: 0.02); m.box(V(x * 0.4, y, 0.05), V(0.075, 0.09, 0.055), mint, r: 0.025) }; m.box(V(0, y, 1.3), V(0.45, 0.05, 0.05), white, r: 0.02) }
                for x in [-1, 1] as [Float] { m.box(V(x * 0.4, 0.03, 0.46), V(0.035, 0.3, 0.035), mint, r: 0.015); m.rod(V(x * 0.4, -0.22, 0.5), V(x * 0.4, 0.28, 1.25), 0.024, nil, white); m.box(V(x * 0.11, 0.42, 1.38), V(0.035, 1.1, 0.055), mint, r: 0.02) }
                for i in 0..<9 { m.rod(V(-0.1, -0.64 + Float(i) * 0.265, 1.38), V(0.1, -0.5 + Float(i) * 0.265, 1.38), 0.018, nil, white) }; for y in [-0.66, 1.5] as [Float] { m.box(V(0, y, 1.38), V(0.15, 0.035, 0.06), Kit.gold, r: 0.015) }
                for x in [-1, 1] as [Float] { m.rod(V(x * 0.2, 0.3, 1.34), V(x * 0.05, 0.22, 1.84), 0.035, nil, white); m.rod(V(x * 0.05, 0.22, 1.82), V(x * 0.11, 1.3, 1.42), 0.014, nil, Kit.gold); m.rod(V(x * 0.05, 0.22, 1.82), V(x * 0.11, -0.58, 1.42), 0.014, nil, Kit.gold) }; m.ball(V(0, 0.22, 1.85), 0.06, Kit.gold)
                m.box(V(0, -0.42, 1.55), V(0.17, 0.17, 0.12), white, r: 0.03); m.box(V(0, -0.42, 1.68), V(0.19, 0.19, 0.02), teal, r: 0.015)
                // The cab and the box it carries
                m.box(V(0, 1.16, 1.3), V(0.13, 0.12, 0.05), coal, r: 0.02); m.box(V(0.2, 1.16, 1.24), V(0.08, 0.1, 0.1), white, r: 0.025); m.box(V(0.2, 1.17, 1.25), V(0.085, 0.085, 0.06), glass, r: 0.01)
                for x in [-0.2, 0.2] as [Float] { m.rod(V(x * 0.4, 1.16, 1.28), V(x, 1.16, 1.02), 0.011, nil, coal) }; m.box(V(0, 1.16, 1.0), V(0.28, 0.06, 0.022), sunny, r: 0.012); container(m, V(0, 1.16, 0.71), orange)
            }
            m.put(V(1.5, 2.36, 0.04)) {
                hull(m, 1.32, 0.34, 0.42, 6, deep: 0.08, bow: 0.13, deck: Kit.tone(cream, 0.95), rim: Kit.gold) { i in i < 2 ? mint : white }
                m.box(V(-0.95, 0, 0.56), V(0.2, 0.27, 0.22), white, r: 0.035); m.box(V(-0.95, 0, 0.84), V(0.16, 0.3, 0.1), white, r: 0.03); m.box(V(-0.95, 0, 0.86), V(0.168, 0.27, 0.045), glass, r: 0.01); m.box(V(-0.95, 0, 0.86), V(0.13, 0.307, 0.045), glass, r: 0.01); m.box(V(-0.95, 0, 0.955), V(0.18, 0.32, 0.02), mint, r: 0.015)
                for zz in [0.5, 0.64] as [Float] { for x in [-1.07, -0.95, -0.83] as [Float] { m.box(V(x, 0.27, zz), V(0.035, 0.012, 0.03), pane, r: 0.01) }; for y in [-0.14, 0, 0.14] as [Float] { m.box(V(-0.75, y, zz), V(0.012, 0.035, 0.03), pane, r: 0.01) } }
                disc(m, V(-1.0, 0, 0.97), 0.07, 0.16, mint); m.ring(V(-1.0, 0, 1.1), 0.072, 0.016, Kit.gold); m.rod(V(-0.86, 0, 0.97), V(-0.86, 0, 1.24), 0.014, nil, white); m.ball(V(-0.86, 0, 1.25), 0.025, pane)
                for (x, y, h, k) in [(-0.4, -0.14, 0, 1), (-0.4, 0.14, 0, 0), (0.24, -0.14, 0, 3), (0.24, 0.14, 0, 2), (0.24, -0.14, 1, 0)] as [(Float, Float, Float, Int)] { container(m, V(x, y, 0.36 + h * 0.272), kinds[k]) }
                m.rod(V(0.98, 0, 0.5), V(0.98, 0, 0.86), 0.022, 0.016, white); m.ball(V(0.98, 0, 0.88), 0.03, pane)
            }
            rope(m, V(2.66, 1.58, 0.4), V(2.56, 2.2, 0.52), sag: 0.08)
            lampPost(m, V(0.36, 1.36, z), 3, 0.5); lampPost(m, V(2.68, 1.3, z), 3, 0.5)
        }
        return m
    }
}
