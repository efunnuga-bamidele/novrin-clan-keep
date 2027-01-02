import Foundation
import simd

/// Animals with their houses, and the fishery, the mill and the bakery.
extension Food {
    static var more: [Look] {
        func set(_ kind: String, _ n: Int, _ up: Int, _ model: @escaping (Int) -> Model) -> [Look] { (0..<4).map { t in Look("\(kind)\(t)", squares: n, up: up) { model(t) } } }
        return set("henhouse", 2, 80, henhouse) + set("sheepfold", 3, 80, sheepfold) + set("cowshed", 3, 80, cowshed) + set("pigsty", 2, 70, pigsty)
            + set("stable", 3, 90, stable) + set("fishery", 2, 90, fishery) + set("mill", 2, 140, mill) + set("bakery", 2, 90, bakery)
    }

    // MARK: Animals, all looking to +x

    static let milk = Mat(color: rgb(0xFFF8EC), stuff: .gloss, shine: 0.12), rust = Mat(color: rgb(0xB5602C), stuff: .plain, shine: 0.1), pink = Mat(color: rgb(0xF7A6A0), stuff: .gloss, shine: 0.15), rose = Mat(color: rgb(0xE77E80), stuff: .gloss, shine: 0.2), beak = Mat(color: rgb(0xF79A1E), stuff: .gloss, shine: 0.25)
    static let wool = Mat(color: rgb(0xFFF6E2), stuff: .plain, shine: 0), face = Mat(color: rgb(0x54423F), stuff: .plain, shine: 0.1), chestnut = Mat(color: rgb(0xAE5C2B), stuff: .gloss, shine: 0.15), mane = Mat(color: rgb(0x4A2A1C), stuff: .plain, shine: 0.1), horn = Mat(color: rgb(0xEBD9AE), stuff: .gloss, shine: 0.3)
    static let mud = Mat(color: rgb(0x6B4226), stuff: .gloss, shine: 0.45)

    private static func eye(_ m: Model, _ p: V, _ d: V, _ r: Float) {
        let d = simd_normalize(d)
        m.ball(p, r, white); m.ball(p + d * r * 0.5, r * 0.72, dusk); m.ball(p + d * r * 1.08 + V(0, 0, r * 0.35), r * 0.24, white)
    }
    static func hen(_ m: Model, _ p: V, turn: Float, _ s: Float, _ coat: Mat) {
        m.put(p, z: turn, scale: s) {
            m.melt(0.05) { m.ball(V(0, 0, 0.22), V(0.18, 0.145, 0.145), coat); m.rod(V(0.08, 0, 0.27), V(0.15, 0, 0.42), 0.1, 0.078, coat); m.rod(V(-0.1, 0, 0.25), V(-0.22, 0, 0.36), 0.09, 0.05, coat) }
            for k in [-1, 0, 1] as [Float] { m.rod(V(-0.16, k * 0.04, 0.32), V(-0.3, k * 0.08, 0.44 - abs(k) * 0.04), 0.036, 0.03, Kit.tone(coat, 0.8)); m.ball(V(0.15 + k * 0.045, 0, 0.51 - abs(k) * 0.018), 0.036, red) }
            for e in [-1, 1] as [Float] {
                m.put(V(-0.03, e * 0.13, 0.23), y: 12) { m.ball(.zero, V(0.115, 0.035, 0.08), Kit.tone(coat, 0.88)); m.ball(V(-0.06, e * 0.005, -0.015), V(0.08, 0.035, 0.05), Kit.tone(coat, 0.8)) }
                m.rod(V(0.01, e * 0.06, 0.12), V(0.02, e * 0.06, 0.02), 0.017, nil, beak); m.rod(V(0, e * 0.06, 0.02), V(0.07, e * 0.075, 0.015), 0.016, 0.01, beak)
                eye(m, V(0.198, e * 0.05, 0.435), V(0.8, e, 0.1), 0.027)
            }
            m.rod(V(0.21, 0, 0.41), V(0.285, 0, 0.39), 0.032, 0.006, beak); m.ball(V(0.215, 0, 0.35), V(0.022, 0.025, 0.035), red)
        }
    }
    static func chick(_ m: Model, _ p: V, turn: Float) {
        let k = Mat(color: rgb(0xFFD338), stuff: .plain, shine: 0.05)
        m.put(p, z: turn) { m.ball(V(0, 0, 0.075), V(0.075, 0.065, 0.065), k); m.ball(V(0.045, 0, 0.15), 0.052, k); m.rod(V(0.09, 0, 0.15), V(0.12, 0, 0.145), 0.015, 0.004, beak); for e in [-1, 1] as [Float] { m.ball(V(0.08, e * 0.032, 0.165), 0.012, dusk); m.rod(V(0, e * 0.03, 0.03), V(0.01, e * 0.03, 0), 0.01, nil, beak) } }
    }
    static func egg(_ m: Model, _ p: V, _ i: Int) { m.put(p, z: Float(i) * 50, y: 60) { m.ball(.zero, V(0.042, 0.042, 0.056), i % 3 == 1 ? Mat(color: rgb(0xE8B98C), stuff: .gloss, shine: 0.2) : milk) } }

    static func sheep(_ m: Model, _ p: V, turn: Float, _ s: Float) {
        m.put(p, z: turn, scale: s) {
            for x in [-0.15, 0.15] as [Float] { for y in [-0.09, 0.09] as [Float] { m.rod(V(x, y, 0.22), V(x, y, 0.03), 0.045, 0.04, face) } }
            m.ball(V(0, 0, 0.33), V(0.25, 0.17, 0.16), Kit.tone(wool, 0.85))
            for k in 0..<58 { let z = 1 - 2 * (Float(k) + 0.5) / 58, a = Float(k) * 2.4, q = (1 - z * z).squareRoot(); m.ball(V(cos(a) * q * 0.25, sin(a) * q * 0.17, 0.33 + z * 0.155), 0.067 * m.luck.any(0.9, 1.15), Kit.tone(wool, m.luck.any(0.93, 1.03))) }
            m.ball(V(-0.31, 0, 0.36), 0.06, wool)
            m.put(V(0.32, 0, 0.45)) {
                m.melt(0.03) { m.ball(.zero, V(0.095, 0.09, 0.105), face); m.ball(V(0.075, 0, -0.05), V(0.07, 0.065, 0.055), face) }
                for e in [-1, 1] as [Float] { m.rod(V(-0.01, e * 0.07, 0.03), V(-0.02, e * 0.18, -0.005), 0.034, 0.028, face); eye(m, V(0.078, e * 0.052, 0.03), V(1, e * 0.7, 0.1), 0.028); m.ball(V(0.14, e * 0.022, -0.045), 0.01, dusk) }
                for (x, y, z) in [(0, 0, 0.11), (0.05, 0.03, 0.095), (0.05, -0.035, 0.095), (-0.05, 0.05, 0.09), (-0.05, -0.05, 0.09)] as [(Float, Float, Float)] { m.ball(V(x, y, z), 0.052, wool) }
            }
        }
    }
    static func cowHead(_ m: Model, _ k: Mat) {
        m.melt(0.04) { m.box(V(0, 0, 0.02), V(0.11, 0.1, 0.125), k, r: 0.08); m.ball(V(0.08, 0, -0.03), V(0.08, 0.08, 0.08), k) }
        m.ball(V(0.075, 0, 0.06), V(0.05, 0.036, 0.1), milk); m.ball(V(0.12, 0, -0.07), V(0.085, 0.105, 0.072), pink)
        for e in [-1, 1] as [Float] { m.ball(V(0.195, e * 0.045, -0.055), 0.017, Kit.tone(rose, 0.5)); m.rod(V(-0.01, e * 0.09, 0.07), V(-0.01, e * 0.21, 0.055), 0.045, 0.032, k); m.melt(0.01) { m.rod(V(-0.01, e * 0.06, 0.13), V(-0.01, e * 0.13, 0.17), 0.032, 0.026, horn); m.rod(V(-0.01, e * 0.13, 0.17), V(0.01, e * 0.14, 0.24), 0.026, 0.01, horn) }; eye(m, V(0.098, e * 0.07, 0.045), V(1, e * 0.7, 0.1), 0.032) }
    }
    static func cow(_ m: Model, _ p: V, turn: Float, _ s: Float, _ k: Mat, look: Float = 30) {
        m.put(p, z: turn, scale: s) {
            m.melt(0.08) { m.box(V(0, 0, 0.46), V(0.37, 0.19, 0.185), milk, r: 0.15); m.rod(V(0.26, 0, 0.52), V(0.43, 0, 0.64), 0.15, 0.1, milk) }
            for x in [-0.25, 0.25] as [Float] { for y in [-0.1, 0.1] as [Float] { m.rod(V(x, y, 0.36), V(x, y, 0.1), 0.078, 0.058, milk); m.rod(V(x, y, 0.08), V(x, y, 0.03), 0.06, 0.066, face) } }
            for e in [-1, 1] as [Float] { m.ball(V(-0.16, e * 0.155, 0.5), V(0.14, 0.05, 0.12), k); m.ball(V(0.15, e * 0.15, 0.42), V(0.09, 0.055, 0.085), k) }
            m.ball(V(0.0, 0, 0.62), V(0.17, 0.13, 0.045), k); m.ball(V(-0.17, 0, 0.28), V(0.11, 0.1, 0.07), pink)
            m.rod(V(-0.36, 0, 0.58), V(-0.44, 0, 0.32), 0.022, 0.018, milk); m.ball(V(-0.445, 0, 0.28), V(0.035, 0.035, 0.07), k)
            m.put(V(0.48, 0, 0.72), z: look) { cowHead(m, k) }
            m.put(V(0.42, 0, 0.58), y: 48) { m.ring(.zero, 0.125, 0.022, red) }; m.ball(V(0.53, 0, 0.48), V(0.05, 0.05, 0.055), Kit.gold)
        }
    }
    static func pig(_ m: Model, _ p: V, turn: Float, _ s: Float, dirty: Bool) {
        m.put(p, z: turn, scale: s) {
            m.melt(0.06) { m.ball(V(0, 0, 0.27), V(0.28, 0.19, 0.185), pink); m.ball(V(0.25, 0, 0.32), V(0.15, 0.145, 0.145), pink) }
            for x in [-0.15, 0.15] as [Float] { for y in [-0.1, 0.1] as [Float] { m.rod(V(x, y, 0.2), V(x, y, 0.06), 0.062, 0.052, pink); m.rod(V(x, y, 0.06), V(x, y, 0.03), 0.053, nil, dirty ? mud : rose) } }
            m.rod(V(0.36, 0, 0.29), V(0.425, 0, 0.29), 0.075, 0.07, rose)
            for e in [-1, 1] as [Float] {
                m.ball(V(0.49, e * 0.027, 0.3), V(0.012, 0.014, 0.022), Kit.tone(rose, 0.45)); eye(m, V(0.355, e * 0.075, 0.375), V(1, e * 0.8, 0.1), 0.028)
                m.melt(0.01) { m.rod(V(0.22, e * 0.09, 0.43), V(0.26, e * 0.14, 0.52), 0.05, 0.035, rose); m.rod(V(0.26, e * 0.14, 0.52), V(0.34, e * 0.16, 0.5), 0.035, 0.012, rose) }
                if dirty { m.ball(V(-0.1, e * 0.15, 0.22), V(0.12, 0.055, 0.07), mud); m.ball(V(0.07, e * 0.165, 0.18), V(0.07, 0.04, 0.045), mud) }
            }
            m.melt(0.005) { for i in 0..<9 { func c(_ i: Int) -> V { let a = Float(i) * 0.9; return V(-0.27 - Float(i) * 0.011, sin(a) * 0.035, 0.34 + cos(a) * 0.035) }; m.rod(c(i), c(i + 1), 0.017, nil, rose) } }
        }
    }
    static func horseHead(_ m: Model, _ k: Mat) {
        m.melt(0.04) { m.rod(.zero, V(0.19, 0, -0.13), 0.1, 0.068, k); m.ball(V(0.03, 0, -0.06), V(0.085, 0.075, 0.08), k) }
        m.ball(V(0.215, 0, -0.145), V(0.068, 0.066, 0.06), Kit.tone(k, 0.6)); m.rod(V(0.05, 0, 0.075), V(0.2, 0, -0.045), 0.032, 0.024, milk)
        for e in [-1, 1] as [Float] { m.ball(V(0.265, e * 0.034, -0.13), 0.013, dusk); m.rod(V(-0.03, e * 0.055, 0.07), V(-0.02, e * 0.065, 0.18), 0.036, 0.01, k); eye(m, V(0.08, e * 0.074, 0.005), V(0.7, e, 0.1), 0.031) }
        m.melt(0.02) { m.ball(V(-0.03, 0, 0.1), 0.055, mane); m.rod(V(0, 0, 0.1), V(0.075, 0.02, 0.06), 0.04, 0.015, mane) }
    }
    static func horse(_ m: Model, _ p: V, turn: Float, _ s: Float, _ k: Mat, _ t: Int, look: Float = 30) {
        m.put(p, z: turn, scale: s) {
            m.melt(0.08) { m.box(V(0, 0, 0.55), V(0.33, 0.15, 0.15), k, r: 0.14); m.ball(V(0.23, 0, 0.57), V(0.17, 0.165, 0.18), k); m.ball(V(-0.24, 0, 0.58), V(0.18, 0.18, 0.18), k); m.rod(V(0.28, 0, 0.65), V(0.42, 0, 0.94), 0.145, 0.09, k) }
            for x in [-0.27, 0.25] as [Float] { for y in [-0.1, 0.1] as [Float] { m.rod(V(x, y, 0.48), V(x, y, 0.2), 0.08, 0.05, k); m.rod(V(x, y, 0.2), V(x, y, 0.1), 0.055, 0.058, milk); m.rod(V(x, y, 0.07), V(x, y, 0.03), 0.06, 0.068, face) } }
            m.put(V(0.44, 0, 0.98), z: look) { horseHead(m, k) }
            m.melt(0.03) { for i in 0..<7 { let f = Float(i) / 6; m.ball(V(0.13 + 0.25 * f, 0, 0.74 + 0.33 * f), V(0.065, 0.05, 0.075), mane) } }
            m.melt(0.04) { m.rod(V(-0.39, 0, 0.66), V(-0.5, 0, 0.55), 0.05, 0.065, mane); m.rod(V(-0.5, 0, 0.55), V(-0.52, 0, 0.24), 0.07, 0.03, mane) }
            if t > 0 {
                let cloth = [red, red, Mat(color: rgb(0x2F6E9E), stuff: .cloth), Mat(color: rgb(0x17A698), stuff: .cloth)][t]
                m.ball(V(-0.02, 0, 0.56), V(0.15, 0.178, 0.17), cloth); m.melt(0.02) { m.ball(V(-0.02, 0, 0.72), V(0.13, 0.1, 0.045), Kit.oak); m.ball(V(-0.12, 0, 0.765), V(0.035, 0.085, 0.035), Kit.oak); m.ball(V(0.09, 0, 0.77), V(0.03, 0.04, 0.04), Kit.oak) }
                if t == 3 { m.put(V(0.27, 0, 0.64), y: 55) { m.ring(.zero, 0.165, 0.022, Kit.gold) } }
            }
        }
    }

    // MARK: What the yards share

    enum Beast { case hen, sheep, cow, pig, horse }
    /// A round carved sign with the face of who lives here; y points out of the wall.
    static func sign(_ m: Model, _ p: V, _ b: Beast, _ t: Int, _ s: Float = 1) {
        m.put(p, scale: s) {
            m.put(.zero, x: 90) { m.lathe(.zero, [SIMD2(0, -0.025), SIMD2(0.2, -0.025), SIMD2(0.2, 0.025), SIMD2(0, 0.025)], [Kit.oak, Kit.tone(Kit.wood, 0.9), blue, teal][t]); m.ring(.zero, 0.2, 0.03, [Kit.rope, Kit.pale, cream, Kit.gold][t]) }
            func eyes(_ x: Float, _ y: Float, _ z: Float) { for e in [-1, 1] as [Float] { m.ball(V(e * x, y, z), 0.019, dusk) } }
            switch b {
            case .hen:
                m.ball(V(0, 0.04, -0.03), V(0.1, 0.06, 0.11), milk); for k in [-1, 0, 1] as [Float] { m.ball(V(k * 0.045, 0.05, 0.1 - abs(k) * 0.02), 0.04, red) }
                m.rod(V(0, 0.09, -0.03), V(0, 0.16, -0.05), 0.035, 0.008, beak); m.ball(V(0, 0.095, -0.09), V(0.03, 0.025, 0.04), red); eyes(0.05, 0.09, 0.01)
            case .sheep:
                for k in 0..<10 { let a = Float(k) * 0.628; m.ball(V(cos(a) * 0.1, 0.04, sin(a) * 0.1 + 0.01), 0.058, wool) }
                m.ball(V(0, 0.07, -0.02), V(0.07, 0.055, 0.095), face); for e in [-1, 1] as [Float] { m.rod(V(e * 0.06, 0.08, 0.02), V(e * 0.14, 0.08, -0.01), 0.026, 0.02, face); m.ball(V(e * 0.03, 0.118, 0.01), 0.02, white); m.ball(V(e * 0.03, 0.132, 0.01), 0.012, dusk) }
                for k in [-1, 0, 1] as [Float] { m.ball(V(k * 0.045, 0.09, 0.085), 0.04, wool) }
            case .cow:
                m.ball(V(0, 0.045, 0.02), V(0.09, 0.06, 0.115), rust); m.ball(V(0, 0.07, 0.05), V(0.032, 0.05, 0.09), milk); m.ball(V(0, 0.085, -0.07), V(0.088, 0.05, 0.058), pink); eyes(0.055, 0.095, 0.03)
                for e in [-1, 1] as [Float] { m.ball(V(e * 0.035, 0.133, -0.065), 0.014, Kit.tone(rose, 0.5)); m.rod(V(e * 0.08, 0.05, 0.05), V(e * 0.165, 0.05, 0.03), 0.034, 0.02, rust); m.rod(V(e * 0.05, 0.05, 0.11), V(e * 0.1, 0.05, 0.18), 0.026, 0.01, horn) }
            case .pig:
                m.ball(V(0, 0.04, -0.01), V(0.13, 0.06, 0.12), pink); m.rod(V(0, 0.09, -0.04), V(0, 0.13, -0.04), 0.055, nil, rose); eyes(0.06, 0.095, 0.035)
                for e in [-1, 1] as [Float] { m.ball(V(e * 0.022, 0.185, -0.035), 0.014, Kit.tone(rose, 0.45)); m.rod(V(e * 0.08, 0.06, 0.08), V(e * 0.125, 0.07, 0.15), 0.042, 0.014, rose) }
            case .horse:
                m.melt(0.03) { m.rod(V(0, 0.05, 0.06), V(0, 0.07, -0.1), 0.08, 0.056, chestnut) }; m.ball(V(0, 0.08, -0.12), V(0.06, 0.055, 0.045), Kit.tone(chestnut, 0.6)); m.rod(V(0, 0.115, 0.05), V(0, 0.12, -0.07), 0.024, 0.016, milk); eyes(0.055, 0.1, 0.03)
                for e in [-1, 1] as [Float] { m.rod(V(e * 0.045, 0.05, 0.11), V(e * 0.06, 0.05, 0.19), 0.03, 0.008, chestnut); m.ball(V(e * 0.025, 0.13, -0.12), 0.011, dusk) }; m.ball(V(0, 0.09, 0.12), V(0.04, 0.045, 0.05), mane)
            }
        }
    }
    /// An open stall with a half door; who looks out is added by `work`, turned toward the viewer.
    static func stall(_ m: Model, _ p: V, _ w: Float, _ h: Float, _ t: Int, _ work: () -> Void = {}) {
        m.slab(p, outline(w + 0.055, h + 0.055, t), 0.06, trim(t), r: 0.02); m.slab(p + V(0, 0.012, 0), outline(w, h, t), 0.06, dusk)
        for k in 0..<4 { m.box(p + V(-w + w * (Float(k) + 0.5) / 2, 0.085, h * 0.22), V(w / 4 - 0.005, 0.022, h * 0.22), Kit.tone(plank(t), m.luck.any(0.9, 1.1)), r: 0.01) }
        for z in [0.07, 0.41] as [Float] { m.box(p + V(0, 0.11, h * z), V(w, 0.015, 0.026), t < 2 ? Kit.pale : t == 2 ? cream : Kit.gold, r: 0.01) }
        m.put(p + V(0, 0.1, h * 0.64), z: 75, work)
    }
    /// A small tower for air on a ridge.
    static func cupola(_ m: Model, _ p: V, _ t: Int, _ s: Float = 1) {
        m.put(p, scale: s) {
            m.box(V(0, 0, 0.08), V(0.12, 0.12, 0.15), t == 3 ? white : cream); for a in [0, -90] as [Float] { m.put(.zero, z: a) { m.box(V(0, 0.115, 0.13), V(0.07, 0.015, 0.06), pane, r: 0.01) } }
            m.put(V(0, 0, 0.22), z: 45) { m.box(V(0, 0, 0.01), V(0.16, 0.16, 0.02), trim(t)) }
            m.lathe(V(0, 0, 0.23), [SIMD2(0, 0), SIMD2(0.19, 0), SIMD2(0.09, 0.1), SIMD2(0, 0.2)], roof(t)); m.rod(V(0, 0, 0.4), V(0, 0, 0.58), 0.016, nil, band(t)); m.ball(V(0, 0, 0.45), 0.035, band(t))
            m.put(V(0, 0, 0.58), z: -45) { m.rod(V(-0.12, 0, 0), V(0.12, 0, 0), 0.016, nil, band(t)); m.rod(V(0.12, 0, 0), V(0.18, 0, 0), 0.04, 0.005, band(t)); m.box(V(-0.13, 0, 0), V(0.045, 0.012, 0.04), band(t)) }
        }
    }
    static func trough(_ m: Model, _ p: V, turn: Float, _ l: Float, _ t: Int, _ fill: Mat) {
        let k = [Kit.wood, Kit.stone, steel, white][t]
        m.put(p, z: turn) {
            m.box(V(0, 0, 0.075), V(l - 0.02, 0.1, 0.05), fill, r: 0.01)
            for e in [-1, 1] as [Float] { m.box(V(0, e * 0.11, 0.085), V(l, 0.025, 0.085), k, r: 0.015); m.box(V(e * l, 0, 0.085), V(0.028, 0.13, 0.09), t == 3 ? Kit.gold : Kit.tone(k, 0.9), r: 0.015) }
        }
    }
    static func lampPost(_ m: Model, _ p: V, _ t: Int, _ h: Float = 0.5) { if t > 0 { m.rod(p, p + V(0, 0, h), 0.034, nil, t == 1 ? Kit.wood : t == 2 ? Kit.iron : white); Kit.lantern(m, p + V(0, 0, h + 0.08), 0.95) } }
    /// Trodden ground.
    static func path(_ m: Model, _ p: V, _ x: Float, _ y: Float, _ k: Mat = sand) { m.ball(V(p.x, p.y, 0), V(x, y, 0.045), k, rough: 0.01) }
    static let waterTop = Mat(color: rgb(0x4FB6DE), stuff: .gloss, shine: 0.9)

    // MARK: Hens

    static func henhouse(_ t: Int) -> Model {
        let m = Model(), f = Float(t)
        m.luck = Luck(50 + t)
        Kit.yard(m, 2, lawn)
        pen(m, 2, t, 0.25)
        path(m, V(1.05, 1.4, 0), 0.62, 0.42)
        // The coop stands on legs, safe from the fox
        let p = V(0.72, 0.66, 0.3), hx: Float = 0.38 + f * 0.015, hy: Float = 0.33 + f * 0.01, high: Float = 0.5 + f * 0.04
        for x in [-hx + 0.04, hx - 0.04] { for y in [-hy + 0.04, hy - 0.04] { m.rod(p + V(x, y, -0.3), p + V(x, y, 0.02), 0.06, nil, post(t)); if t > 0 { m.box(p + V(x, y, -0.25), V(0.08, 0.08, 0.05), t == 3 ? Kit.gold : stone(t)) } } }
        m.box(p + V(0, 0, 0), V(hx + 0.07, hy + 0.07, 0.035), t == 3 ? white : Kit.wood)
        house(m, p, hx, hy, high, 0.36 + f * 0.02, t, alongX: false)
        onY(m, p + V(0, hy, 0.09)) { m.slab(.zero, arch(0.155, 0.31), 0.055, trim(t)); m.slab(.zero, arch(0.11, 0.26), 0.065, dusk) }
        sign(m, p + V(0, hy + 0.2, high + 0.13), .hen, t, 0.95)
        // A board with steps to the ground
        let a = p + V(0, hy + 0.08, 0.06), b = V(p.x, p.y + hy + 0.56, 0.04), d = (b - a) / 7
        m.put(a) { let l = simd_length(b - a), lean = atan2(a.z - b.z, b.y - a.y) * 180 / .pi; m.put(.zero, x: -lean) { m.box(V(0, l / 2, 0), V(0.11, l / 2, 0.022), Kit.pale) } }
        for k in 1..<7 { m.rod(a + d * Float(k) + V(-0.105, 0, 0.03), a + d * Float(k) + V(0.105, 0, 0.03), 0.018, nil, t == 3 ? Kit.gold : Kit.oak) }
        // Nests along the wall
        onX(m, p + V(hx, 0, 0.1)) {
            m.box(V(0, 0.09, 0.02), V(0.25, 0.1, 0.025), plank(t)); m.box(V(0, 0.19, 0.06), V(0.25, 0.018, 0.045), plank(t)); for x in [-0.25, 0, 0.25] as [Float] { m.box(V(x, 0.1, 0.11), V(0.018, 0.1, 0.11), plank(t)) }
            m.put(V(0, 0.1, 0.25), x: -22) { m.box(.zero, V(0.3, 0.135, 0.02), t == 0 ? Kit.pale : roof(t)) }
            for x in [-0.125, 0.125] as [Float] { m.ball(V(x, 0.11, 0.05), V(0.1, 0.08, 0.035), Kit.straw, rough: 0.01) }; for (i, x) in ([-0.17, -0.09, 0.09, 0.16] as [Float]).enumerated() { egg(m, V(x, 0.13, 0.1), i) }
        }
        hen(m, V(1.52, 1.38, 0.03), turn: -12, 1.25, milk); hen(m, V(0.5, 1.56, 0.03), turn: 108, 1.05, Mat(color: rgb(0xC8662B), stuff: .plain, shine: 0.05))
        if t > 1 { hen(m, V(1.5, 0.62, 0.03), turn: -70, 1.0, Mat(color: rgb(0x6A4A3C), stuff: .plain, shine: 0.05)) }
        for (x, y, q) in [(1.12, 1.6, 30), (1.25, 1.68, 80), (1.34, 1.52, -20)] as [(Float, Float, Float)] { chick(m, V(x, y, 0.03), turn: q) }
        litter(m, V(1.05, 1.42, 0), 0.4, 26)
        if t == 0 { basket(m, V(1.6, 0.86, 0.03), 0.14) { for i in 0..<5 { egg(m, V(cos(Float(i) * 1.26) * 0.07, sin(Float(i) * 1.26) * 0.07, 0.03), i) } } }
        if t == 1 { trough(m, V(1.55, 0.75, 0.03), turn: 90, 0.24, t, Kit.straw) }
        if t > 1 { crate(m, V(1.66, 0.98, 0.03), turn: 8, V(0.17, 0.14, 0.07), t) { for i in 0..<6 { egg(m, V(Float(i % 3) * 0.1 - 0.1, Float(i / 3) * 0.12 - 0.06, 0.02), i) } }; cupola(m, p + V(0, -0.06, high + 0.4 + f * 0.02), t, 0.75) }
        lampPost(m, V(1.78, 0.32, 0), t, 0.55)
        return m
    }

    // MARK: Sheep

    static func sheepfold(_ t: Int) -> Model {
        let m = Model(), f = Float(t)
        m.luck = Luck(60 + t)
        Kit.yard(m, 3, lawn)
        pen(m, 3, t, 0.3)
        let p = V(1.0, 0.82, 0.03), hx: Float = 0.58 + f * 0.03, hy: Float = 0.5, high: Float = 0.6 + f * 0.07
        path(m, V(1.1, 1.75, 0), 0.6, 0.75)
        house(m, p, hx, hy, high, 0.5 + f * 0.03, t, alongX: false)
        onY(m, p + V(0, hy, 0.08)) { barnDoor(m, .zero, 0.28, 0.44 + f * 0.04, t) }
        sign(m, p + V(0, hy + 0.19, high + 0.17), .sheep, t, 1.25)
        onX(m, p + V(hx, 0, 0.28)) { for x in [-0.24, 0.24] as [Float] { window(m, V(x, 0, 0), 0.09, 0.22, t) } }
        sheep(m, V(2.15, 1.5, 0.03), turn: -18, 1.4); sheep(m, V(1.72, 2.42, 0.03), turn: 140, 1.25); sheep(m, V(2.45, 2.25, 0.03), turn: 100, 0.8)
        if t > 1 { sheep(m, V(0.62, 2.2, 0.03), turn: 75, 1.15) }
        // Wool, ready for the weaver
        func fleece(_ p: V, _ r: Float) { for k in 0..<9 { let a = Float(k) * 0.9; m.ball(p + V(cos(a) * r * 0.6, sin(a) * r * 0.6, k % 2 == 0 ? 0 : 0.05), r * 0.5, Kit.tone(wool, m.luck.any(0.95, 1.03))) }; m.ball(p + V(0, 0, r * 0.5), r * 0.55, wool) }
        switch t {
        case 0: basket(m, V(0.55, 2.3, 0.03), 0.2) { fleece(.zero, 0.19) }; haystack(m, V(2.25, 0.6, 0.03), 0.34, 0.6)
        case 1: cart(m, V(2.2, 0.66, 0.03), turn: 10, t) { for x in [-0.18, 0.16] as [Float] { m.put(V(x, 0, 0.12)) { fleece(.zero, 0.2) } } }; basket(m, V(0.55, 2.3, 0.03), 0.2) { fleece(.zero, 0.19) }
        default:
            for (x, y, z) in [(2.0, 0.55, 0), (2.5, 0.6, 0), (2.25, 0.56, 0.26)] as [(Float, Float, Float)] { m.put(V(x, y, 0.03 + z), z: 6) { m.box(V(0, 0, 0.13), V(0.22, 0.17, 0.125), wool, r: 0.07, rough: 0.02); for e in [-0.1, 0.1] as [Float] { m.box(V(e, 0, 0.13), V(0.02, 0.177, 0.132), t == 3 ? teal : red, r: 0.01) } } }
            cupola(m, p + V(0, -0.1, high + 0.54 + f * 0.03), t)
        }
        trough(m, V(2.62, 1.3, 0.03), turn: 90, 0.28, t, waterTop); litter(m, V(1.1, 1.8, 0), 0.5, 24)
        lampPost(m, V(2.76, 0.28, 0), t, 0.6)
        return m
    }

    // MARK: Cows

    static func milkCan(_ m: Model, _ p: V, _ t: Int) {
        let k = t == 0 ? Kit.pale : steel
        m.lathe(p, [SIMD2(0, 0), SIMD2(0.095, 0), SIMD2(0.095, 0.18), SIMD2(0.055, 0.24), SIMD2(0.065, 0.29), SIMD2(0, 0.29)], k); m.ball(p + V(0, 0, 0.3), V(0.07, 0.07, 0.03), t == 3 ? Kit.gold : Kit.tone(k, 0.85))
        for z in [0.05, 0.16] as [Float] { m.ring(p + V(0, 0, z), 0.096, 0.012, t == 0 ? Kit.iron : t == 3 ? Kit.gold : Kit.tone(k, 0.8)) }
    }
    static func cowshed(_ t: Int) -> Model {
        let m = Model(), f = Float(t)
        m.luck = Luck(70 + t)
        Kit.yard(m, 3, lawn)
        pen(m, 3, t, 0.3)
        let p = V(1.12, 0.78, 0.03), hx: Float = 0.78, hy: Float = 0.48, high: Float = 0.66 + f * 0.06, rise: Float = 0.46 + f * 0.03
        path(m, V(1.2, 1.55, 0), 0.9, 0.5)
        house(m, p, hx, hy, high, rise, t, alongX: true)
        onY(m, p + V(0, hy, 0.08)) { barnDoor(m, V(0.36, 0, 0), 0.25, 0.47 + f * 0.04, t); stall(m, V(-0.36, 0, 0), 0.2, 0.52 + f * 0.04, t) { m.put(V(0.04, 0, 0)) { cowHead(m, face) } } }
        sign(m, p + V(0, hy + 0.2, high + 0.2), .cow, t, 1.35)
        onX(m, p + V(hx, 0, 0.26)) { window(m, .zero, 0.11, 0.24, t) }
        cow(m, V(2.05, 1.95, 0.03), turn: -28, 1.28, rust, look: 40)
        if t > 0 { cow(m, V(0.85, 2.3, 0.03), turn: 128, 0.82, face, look: -40) }
        switch t {
        case 0: haystack(m, V(2.45, 0.62, 0.03), 0.3, 0.5); milkCan(m, V(0.62, 1.55, 0.03), t); milkCan(m, V(0.85, 1.7, 0.03), t)
        case 1: for (x, y, z) in [(2.35, 0.42, 0), (2.4, 0.75, 0), (2.38, 0.58, 0.26)] as [(Float, Float, Float)] { bale(m, V(x, y, 0.03 + z), turn: 4) }; for x in [0.38, 0.62] as [Float] { milkCan(m, V(x, 1.58, 0.03), t) }
        default: silo(m, V(2.42, 0.58, 0.03), 0.25, t == 3 ? 1.3 : 1.15, t); for x in [0.36, 0.6, 0.48] as [Float] { milkCan(m, V(x, x == 0.48 ? 1.78 : 1.55, 0.03), t) }; cupola(m, p + V(-0.1, 0, high + rise + 0.02), t)
        }
        if t == 3 {
            // A tank keeps the milk cool
            m.put(V(2.55, 1.18, 0.03)) { m.rod(V(0, -0.14, 0.24), V(0, 0.14, 0.24), 0.16, nil, steel); for y in [-0.14, 0.14] as [Float] { m.put(V(0, y, 0.24), x: 90) { m.ring(.zero, 0.16, 0.02, Kit.gold) }; m.rod(V(0, y, 0.12), V(0, y, 0), 0.05, nil, white) } }
        } else { trough(m, V(2.62, 1.28, 0.03), turn: 90, 0.26, t, waterTop) }
        roundBale(m, V(2.62, 2.62, 0.03), turn: 30, 0.17); litter(m, V(1.1, 1.6, 0), 0.5, 24)
        lampPost(m, V(0.3, 2.72, 0), t, 0.55)
        return m
    }

    // MARK: Pigs

    static func pigsty(_ t: Int) -> Model {
        let m = Model(), f = Float(t)
        m.luck = Luck(80 + t)
        Kit.yard(m, 2, Kit.tone(soil, 1.12))
        pen(m, 2, t, 0.24)
        let p = V(0.68, 0.64, 0.03), hx: Float = 0.43 + f * 0.01, hy: Float = 0.36, high: Float = 0.44 + f * 0.05
        house(m, p, hx, hy, high, 0.36 + f * 0.02, t, alongX: false)
        onY(m, p + V(0, hy, 0.06)) { m.slab(.zero, arch(0.24, 0.35), 0.055, trim(t)); m.slab(.zero, arch(0.18, 0.3), 0.065, dusk); m.ball(V(0, 0.08, 0), V(0.19, 0.1, 0.05), Kit.straw, rough: 0.015) }
        sign(m, p + V(0, hy + 0.19, high + 0.13), .pig, t, 1.05)
        onX(m, p + V(hx, 0, 0.18)) { window(m, .zero, 0.08, 0.18, t) }
        // The bath of mud, with a better rim at every step
        let c = V(1.26, 1.44, 0.03), rx: Float = 0.56, ry: Float = 0.4
        m.ball(c, V(rx, ry, 0.035), mud, rough: t == 0 ? 0.01 : 0)
        if t == 3 { m.melt(0.01) { for k in 0..<28 { func q(_ k: Int) -> V { let a = Float(k) * 2 * .pi / 28; return c + V(cos(a) * (rx + 0.02), sin(a) * (ry + 0.02), 0.03) }; m.rod(q(k), q(k + 1), 0.045, nil, white) } }; for k in 0..<28 { func q(_ k: Int) -> V { let a = Float(k) * 2 * .pi / 28; return c + V(cos(a) * (rx + 0.02), sin(a) * (ry + 0.02), 0.075) }; m.rod(q(k), q(k + 1), 0.014, nil, Kit.gold) } }
        if t == 1 || t == 2 { let n = t == 1 ? 20 : 28; for k in 0..<n { let a = Float(k) * 2 * .pi / Float(n), q = c + V(cos(a) * (rx + 0.03), sin(a) * (ry + 0.03), 0.02); if t == 1 { m.ball(q, V(0.075, 0.075, 0.055), Kit.tone(Kit.stone, m.luck.any(0.85, 1.1)), rough: 0.01) } else { m.put(q, z: a * 180 / .pi) { m.box(.zero, V(0.06, 0.048, 0.045), Kit.tone(brick, m.luck.any(0.88, 1.12)), r: 0.015) } } } }
        pig(m, V(1.26, 1.26, 0.0), turn: -8, 1.08, dirty: true)
        pig(m, V(0.46, 1.5, 0.03), turn: 95, 0.72, dirty: false); if t > 0 { pig(m, V(1.62, 0.78, 0.03), turn: -62, 0.72, dirty: false) }
        trough(m, V(1.45, 0.42, 0.03), turn: 0, 0.24, t, Mat(color: rgb(0xE8B04A), stuff: .plain)); for (i, x) in ([1.3, 1.44, 1.58] as [Float]).enumerated() { fruit(m, V(x, 0.42, 0.17), 0.055, i) }
        if t == 3 { m.rod(V(0.95, 1.1, 0), V(0.95, 1.1, 0.72), 0.03, nil, white); m.rod(V(0.95, 1.1, 0.72), V(1.15, 1.28, 0.76), 0.026, nil, Kit.gold); m.lathe(V(1.17, 1.3, 0.69), [SIMD2(0, 0), SIMD2(0.08, 0), SIMD2(0.03, 0.06), SIMD2(0, 0.06)], Kit.gold); for k in 0..<6 { let a = Float(k) * 1.05; for j in 0..<2 { m.ball(V(1.17 + cos(a) * 0.05, 1.3 + sin(a) * 0.05, 0.63 - Float(j) * 0.07), 0.015, waterTop) } } }
        litter(m, V(0.68, 1.12, 0), 0.26, 16); lampPost(m, V(1.8, 0.26, 0), t, 0.55)
        return m
    }

    // MARK: Horses

    /// Bars to jump over.
    private static func hurdle(_ m: Model, _ p: V, turn: Float, _ t: Int) {
        m.put(p, z: turn) {
            for e in [-0.42, 0.42] as [Float] { m.box(V(e, 0, 0.24), V(0.035, 0.05, 0.25), white); m.box(V(e, 0, 0.02), V(0.05, 0.15, 0.025), white); m.ball(V(e, 0, 0.52), 0.05, band(t)) }
            for z in [0.2, 0.4] as [Float] { for k in 0..<7 { let x = -0.4 + 0.8 * Float(k) / 7; m.rod(V(x, 0.05, z), V(x + 0.8 / 7, 0.05, z), 0.034, nil, k % 2 == 0 ? (t == 3 ? teal : red) : white) } }
        }
    }

    static func stable(_ t: Int) -> Model {
        let m = Model(), f = Float(t)
        m.luck = Luck(90 + t)
        Kit.yard(m, 3, sand)
        pen(m, 3, t, 0.32)
        let p = V(1.24, 0.76, 0.03), hx: Float = 0.94, hy: Float = 0.46, high: Float = 0.74 + f * 0.05, rise: Float = 0.42 + f * 0.03, y = hy + 0.32
        house(m, p, hx, hy, high, rise, t, alongX: true)
        let coats = [chestnut, Mat(color: rgb(0xE9D9BC), stuff: .gloss, shine: 0.15), Mat(color: rgb(0x6B3E28), stuff: .gloss, shine: 0.15)]
        onY(m, p + V(0, hy, 0.08)) { for (i, x) in ([-0.62, 0, 0.62] as [Float]).enumerated() { stall(m, V(x, 0, 0), 0.2, 0.62 + f * 0.03, t) { if i != 2 { m.put(V(0.1, 0, 0.06), scale: 1.15) { horseHead(m, coats[i + 1]) } } } } }
        onX(m, p + V(hx, 0, 0.3)) { window(m, .zero, 0.11, 0.26, t) }
        // The sign stands in a small gable of its own over the stalls
        sign(m, p + V(0, y - 0.1, high + 0.24), .horse, t, 1.35)
        horse(m, V(1.95, 1.92, 0.03), turn: -30, 1.22, chestnut, t, look: 42)
        switch t {
        case 0: haystack(m, V(2.55, 0.62, 0.03), 0.26, 0.5); basket(m, V(0.62, 1.78, 0.03), 0.17) { heap(m, 0.17, 0.066, 0) }
        case 1: cart(m, V(0.82, 2.22, 0.03), turn: -38, t) { m.put(V(0, 0, -0.01), z: 90) { bale(m, V(0, -0.15, 0), turn: 0, 0.9); bale(m, V(0, 0.15, 0), turn: 0, 0.9) } }; for (x, z) in [(0.42, 0), (0.72, 0), (0.57, 0.26)] as [(Float, Float)] { bale(m, V(2.56, x, 0.03 + z), turn: 2) }
        default: hurdle(m, V(0.82, 2.2, 0.03), turn: -45, t); for (x, z) in [(0.42, 0), (0.72, 0), (0.57, 0.26)] as [(Float, Float)] { bale(m, V(2.56, x, 0.03 + z), turn: 2) }; cupola(m, p + V(-0.3, 0, high + rise + 0.02), t, 1.15)
        }
        trough(m, V(2.62, 1.34, 0.03), turn: 90, 0.28, t, waterTop); litter(m, V(1.2, 1.5, 0), 0.5, 26)
        lampPost(m, V(0.32, 2.72, 0), t, 0.55); lampPost(m, V(2.74, 2.74, 0), t > 1 ? t : 0, 0.5)
        return m
    }

    // MARK: Fish

    /// A fish along x with its nose at +x.
    static func fish(_ m: Model, _ k: Mat, _ s: Float = 1) {
        m.put(.zero, scale: s) {
            m.melt(0.015) { m.ball(.zero, V(0.12, 0.035, 0.055), k); m.rod(V(-0.09, 0, 0), V(-0.16, 0, 0.045), 0.024, 0.016, k); m.rod(V(-0.09, 0, 0), V(-0.16, 0, -0.045), 0.024, 0.016, k) }
            m.ball(V(0.01, 0, -0.022), V(0.09, 0.037, 0.03), milk); m.rod(V(-0.03, 0, 0.04), V(0.03, 0, 0.065), 0.016, 0.008, Kit.tone(k, 0.8)); for e in [-1, 1] as [Float] { m.ball(V(0.075, e * 0.027, 0.015), 0.015, white); m.ball(V(0.078, e * 0.038, 0.016), 0.009, dusk) }
        }
    }
    private static let silver = Mat(color: rgb(0x7FA9C4), stuff: .gloss, shine: 0.6), salmon = Mat(color: rgb(0xF0845A), stuff: .gloss, shine: 0.5)
    private static func boat(_ m: Model, _ p: V, turn: Float, _ t: Int) {
        let hull = [Kit.wood, Mat(color: rgb(0xC94A35), stuff: .wood, shine: 0.2), Mat(color: rgb(0x2F6E9E), stuff: .gloss, shine: 0.3), white][t], rim = [Kit.pale, Kit.pale, cream, Kit.gold][t]
        m.put(p, z: turn) {
            m.melt(0) { m.ball(V(0, 0, 0.14), V(0.52, 0.2, 0.18), hull); m.box(V(0, 0, 0.29), V(0.7, 0.4, 0.15), hull, cut: true); m.ball(V(0, 0, 0.17), V(0.46, 0.155, 0.14), Kit.tone(Kit.pale, 0.8), cut: true) }
            m.melt(0.01) { for k in 0..<30 { func q(_ k: Int) -> V { let a = Float(k) * 2 * .pi / 30, c = cos(a); return V(c * 0.515, sin(a) * 0.195, 0.145 + c * c * c * c * 0.035) }; m.rod(q(k), q(k + 1), 0.026, nil, rim) } }
            if t == 3 { m.melt(0.005) { for k in 0..<30 { func q(_ k: Int) -> V { let a = Float(k) * 2 * .pi / 30; return V(cos(a) * 0.495, sin(a) * 0.193, 0.09) }; m.rod(q(k), q(k + 1), 0.018, nil, teal) } } }
            for x in t < 2 ? [-0.2, 0.14] : [-0.3] as [Float] { m.box(V(x, 0, 0.12), V(0.045, 0.16, 0.014), Kit.pale) }
            if t < 2 { for e in [-1, 1] as [Float] { m.rod(V(-0.08, e * 0.12, 0.19), V(0.14, e * 0.36, 0.07), 0.016, nil, Kit.pale); m.ball(V(0.17, e * 0.39, 0.055), V(0.07, 0.045, 0.014), Kit.pale) } } else {
                m.box(V(0.08, 0, 0.27), V(0.13, 0.11, 0.15), t == 3 ? white : cream, r: 0.03); m.box(V(0.08, 0, 0.32), V(0.137, 0.085, 0.05), glass, r: 0.01); m.box(V(0.08, 0, 0.32), V(0.1, 0.117, 0.05), glass, r: 0.01); m.box(V(0.06, 0, 0.43), V(0.18, 0.14, 0.022), t == 3 ? teal : red, r: 0.02)
                m.rod(V(-0.02, 0, 0.43), V(-0.02, 0, 0.72), 0.018, nil, rim); m.ball(V(-0.02, 0, 0.73), 0.03, pane); m.rod(V(-0.02, 0, 0.66), V(-0.42, 0, 0.2), 0.008, nil, Kit.rope)
            }
            if t > 0 { m.put(V(-0.2, 0.04, 0.16), z: 30) { fish(m, silver) } }
        }
    }
    static func fishery(_ t: Int) -> Model {
        let m = Model(), f = Float(t)
        m.luck = Luck(100 + t)
        Kit.yard(m, 2, sand)
        // Its own piece of the river at the near left
        m.box(V(1.0, 1.52, 0.04), V(0.96, 0.44, 0.05), waterTop, r: 0.03); for k in 0..<9 { m.rod(V(0.1 + Float(k) * 0.22, 1.1 + m.luck.any(-0.02, 0.02), 0.08), V(0.22 + Float(k) * 0.22, 1.1 + m.luck.any(-0.02, 0.02), 0.08), 0.03, 0.02, white) }
        for (x, y, w) in [(0.9, 1.86, 0.1), (1.75, 1.3, 0.08), (1.7, 1.84, 0.09)] as [(Float, Float, Float)] { m.rod(V(x - w, y, 0.09), V(x + w, y, 0.09), 0.011, nil, white) }
        let p = V(0.64, 0.56, 0.03), hx: Float = 0.42 + f * 0.015, hy: Float = 0.34, high: Float = 0.54 + f * 0.05, rise: Float = 0.38 + f * 0.02
        house(m, p, hx, hy, high, rise, t, alongX: false)
        onY(m, p + V(0, hy, 0.07)) { door(m, V(-0.14, 0, 0), 0.12, 0.38 + f * 0.02, t); window(m, V(0.2, 0, 0.17), 0.08, 0.18, t) }; onX(m, p + V(hx, 0, 0.24)) { window(m, .zero, 0.09, 0.2, t) }
        // A big fish over the door
        m.put(p + V(0, hy + 0.2, high + 0.15)) { m.put(.zero, x: 90) { m.lathe(.zero, [SIMD2(0, -0.025), SIMD2(0.21, -0.025), SIMD2(0.21, 0.025), SIMD2(0, 0.025)], [Kit.oak, Kit.tone(Kit.wood, 0.9), blue, teal][t]); m.ring(.zero, 0.21, 0.03, [Kit.rope, Kit.pale, cream, Kit.gold][t]) }; m.put(V(0.03, 0.045, 0), y: -12) { fish(m, t == 3 ? Kit.gold : t == 2 ? salmon : silver, 1.35) } }
        // The jetty, and the boat beside it
        let w: Float = 0.17, x0: Float = 0.5
        for k in 0..<9 { m.box(V(x0, 0.98 + Float(k) * 0.108, 0.15), V(w, 0.048, 0.02), Kit.tone(t == 3 ? white : Kit.pale, m.luck.any(0.88, 1.1)), r: 0.012) }
        for y in [1.05, 1.44, 1.84] as [Float] { for s in [-1, 1] as [Float] { m.rod(V(x0 + s * w, y, 0), V(x0 + s * w, y, y > 1.8 ? 0.34 : 0.24), 0.042, nil, t == 3 ? white : Kit.wood); m.ball(V(x0 + s * w, y, y > 1.8 ? 0.35 : 0.25), 0.046, t == 0 ? Kit.pale : band(t)) } }
        boat(m, V(1.27, 1.56, 0.05), turn: -14, t)
        m.melt(0.005) { m.rod(V(0.67, 1.44, 0.2), V(0.74, 1.6, 0.13), 0.012, nil, Kit.rope); m.rod(V(0.74, 1.6, 0.13), V(0.82, 1.67, 0.17), 0.012, nil, Kit.rope) }
        // Fish drying on a bar
        let a = V(1.34, 0.9, 0), b = V(1.82, 0.42, 0), h: Float = 0.62
        for q in [a, b] { m.rod(q, q + V(0, 0, h + 0.03), 0.036, nil, post(t)); m.ball(q + V(0, 0, h + 0.05), 0.046, band(t)) }
        m.rod(a + V(0, 0, h - 0.04), b + V(0, 0, h - 0.04), 0.022, nil, t == 3 ? Kit.gold : Kit.pale)
        for k in 0..<4 { m.put(a + (b - a) * (Float(k) + 0.7) / 4.4 + V(0, 0, h - 0.24), z: -45) { m.rod(V(0, 0, 0.14), V(0, 0, 0.2), 0.008, nil, Kit.rope); m.put(.zero, y: 90) { fish(m, k % 2 == 0 ? silver : salmon, 1.05) } } }
        // A net over the fence rail, with its floats
        m.put(V(1.28, 0.3, 0.03)) {
            for x in [-0.28, 0.28] as [Float] { m.rod(V(x, 0, 0), V(x, 0, 0.5), 0.032, nil, post(t)) }; m.rod(V(-0.3, 0, 0.48), V(0.3, 0, 0.48), 0.022, nil, Kit.pale)
            for k in 0..<9 { let x = -0.26 + Float(k) * 0.065; m.rod(V(x, 0.03, 0.48), V(min(0.28, x + 0.2), 0.08, 0.08), 0.008, nil, Kit.rope); m.rod(V(x, 0.03, 0.48), V(max(-0.28, x - 0.2), 0.08, 0.08), 0.008, nil, Kit.rope) }
            for k in 0..<5 { m.ball(V(-0.24 + Float(k) * 0.12, 0.085, 0.07), 0.033, k % 2 == 0 ? red : white) }
        }
        let fill = { for i in 0..<4 { m.put(V(Float(i % 2) * 0.1 - 0.05, Float(i / 2) * 0.1 - 0.05, 0.03), z: Float(i) * 40 - 20, x: 70) { fish(m, i % 2 == 0 ? silver : salmon, 0.95) } } }
        if t < 2 { basket(m, V(1.02, 0.98, 0.03), 0.15, fill) } else { crate(m, V(1.06, 0.98, 0.03), turn: -8, V(0.17, 0.12, 0.06), t, fill) }
        if t > 0 { m.lathe(p + V(0.2, -0.16, high + 0.1), [SIMD2(0, 0), SIMD2(0.075, 0), SIMD2(0.075, 0.42), SIMD2(0, 0.42)], t == 1 ? Kit.stone : t == 2 ? brick : white); m.ring(p + V(0.2, -0.16, high + 0.52), 0.07, 0.025, band(t)) }
        lampPost(m, V(0.24, 1.0, 0), t, 0.55)
        if t == 3 { Kit.lantern(m, V(x0 + w, 1.84, 0.42), 0.8) }
        return m
    }

    // MARK: Flour

    static func sack(_ m: Model, _ p: V, turn: Float, _ s: Float = 1) {
        let k = Mat(color: rgb(0xF1E2BF), stuff: .cloth)
        m.put(p, z: turn, scale: s) { m.melt(0.03) { m.box(V(0, 0, 0.12), V(0.115, 0.085, 0.12), k, r: 0.07); m.rod(V(0, 0, 0.22), V(0, 0, 0.3), 0.045, 0.06, k) }; m.ring(V(0, 0, 0.255), 0.045, 0.014, red); m.put(V(0, 0.082, 0.12)) { m.melt(0.004) { for e in [-1, 1] as [Float] { for j in 0..<3 { m.ball(V(e * 0.018, 0, Float(j) * 0.03 - 0.02), V(0.014, 0.01, 0.018), Kit.gold) } }; m.rod(V(0, 0, -0.06), V(0, 0, 0.06), 0.007, nil, Kit.gold) } } }
    }
    static func mill(_ t: Int) -> Model {
        let m = Model(), f = Float(t)
        m.luck = Luck(110 + t)
        Kit.yard(m, 2, lawn)
        path(m, V(1.2, 1.25, 0), 0.5, 0.5)
        let c = V(0.78, 0.78, 0.03), high: Float = 1.18 + f * 0.1, r0: Float = 0.5, r1: Float = 0.34
        func radius(_ z: Float) -> Float { r0 + (r1 - r0) * z / high }
        switch t {
        case 0:
            // A wooden mill of boards on a foot of clay
            m.lathe(c, [SIMD2(0, 0), SIMD2(r0 + 0.05, 0), SIMD2(r0 - 0.02, 0.4), SIMD2(0, 0.4)], clay, r: 0.03, rough: 0.02)
            m.lathe(c + V(0, 0, 0.38), [SIMD2(0, 0), SIMD2(radius(0.38), 0), SIMD2(r1, high - 0.38), SIMD2(0, high - 0.38)], Kit.dark)
            for k in 0..<26 { let a = Float(k) * 2 * .pi / 26, d = V(cos(a), sin(a), 0); if d.x + d.y < -0.8 { continue }; m.put(c, z: a * 180 / .pi) { let q = V(radius(0.38) + 0.01, 0, 0.38), e = V(r1 + 0.01, 0, high); m.melt(0) { for s in [-0.028, 0, 0.028] as [Float] { m.rod(q + V(0, s, 0), e + V(0, s * 0.7, 0), 0.024, 0.02, Kit.tone(Kit.wood, 0.85 + 0.3 * abs(sin(Float(k) * 2.7)))) } } } }
            m.ring(c + V(0, 0, 0.4), radius(0.4) + 0.02, 0.04, Defences.bark)
        case 1, 2:
            let rows = t == 1 ? 9 : 14, h = high / Float(rows), mat = wall(t)
            m.lathe(c, [SIMD2(0, 0), SIMD2(r0 - 0.01, 0), SIMD2(r1 - 0.01, high), SIMD2(0, high)], t == 1 ? Kit.mortar : Kit.tone(cream, 0.8))
            for j in 0..<rows { let z = h * (Float(j) + 0.5), r = radius(z), n = Int(2 * .pi * r / (t == 1 ? 0.25 : 0.18)); for k in 0..<n { let a = (Float(k) + Float(j % 2) * 0.5) * 2 * .pi / Float(n); if cos(a) + sin(a) < -0.6 { continue }; m.put(c + V(0, 0, z), z: a * 180 / .pi) { m.put(V(r - 0.01, 0, 0), y: -7) { m.box(.zero, V(0.035, .pi * r / Float(n) - 0.007, h / 2 - 0.006), Kit.tone(mat, m.luck.any(0.84, 1.13)), r: 0.02) } } } }
            m.ring(c + V(0, 0, 0.03), r0 + 0.02, 0.06, stone(t))
        default:
            m.lathe(c, [SIMD2(0, 0), SIMD2(r0, 0), SIMD2(radius(0.5) - 0.02, 0.5), SIMD2(r1, high), SIMD2(0, high)], white, r: 0.02); for z in [0.05, 0.5, high - 0.05] as [Float] { m.ring(c + V(0, 0, z), radius(z) + (z < 0.4 ? 0.02 : 0), 0.03, Kit.gold) }
        }
        // A walk round the tower
        if t > 0 {
            let z: Float = 0.52, r = radius(z) + 0.15
            m.lathe(c + V(0, 0, z), [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, 0.035), SIMD2(0, 0.035)], t == 1 ? Kit.pale : cream)
            for k in 0..<18 { let a = Float(k) * 2 * .pi / 18, q = c + V(cos(a) * (r - 0.02), sin(a) * (r - 0.02), z); m.rod(q, q + V(0, 0, 0.17), 0.018, nil, post(t)) }; m.ring(c + V(0, 0, z + 0.18), r - 0.02, 0.022, t == 3 ? Kit.gold : post(t))
            for k in 0..<8 { let a = Float(k) * .pi / 4 + 0.39, d = V(cos(a), sin(a), 0); m.rod(c + d * (radius(z - 0.2)) + V(0, 0, z - 0.2), c + d * (r - 0.04) + V(0, 0, z), 0.026, nil, post(t)) }
        }
        // The cap
        let top = c + V(0, 0, high), lid = r1 + 0.1
        if t == 0 {
            m.lathe(top, [SIMD2(0, 0), SIMD2(lid - 0.05, 0), SIMD2(0, 0.42)], Kit.tone(thatch, 0.5))
            for i in 0..<4 { let g = Float(i) / 4, q = lid * (1 - g); let n = max(6, Int(q * 62)); for k in 0..<n { let a = Float(k) * 2 * .pi / Float(n), d = V(cos(a), sin(a), 0); m.rod(top + d * (q - lid * 0.27) + V(0, 0, 0.03 + (g + 0.27) * 0.42), top + d * (q + 0.03) + V(0, 0, g * 0.42 - 0.02), 0.032, 0.042, Kit.tone(thatch, m.luck.any(0.8, 1.16))) } }
            m.ball(top + V(0, 0, 0.44), V(0.08, 0.08, 0.07), Kit.tone(thatch, 0.85))
        } else if t == 1 {
            m.lathe(top, [SIMD2(0, 0), SIMD2(lid - 0.04, 0), SIMD2(0, 0.44)], Kit.tone(tile, 0.5))
            for i in 0..<5 { let g = Float(i) / 5, q = lid * (1 - g) - 0.02, n = max(6, Int(q * 38)); for k in 0..<n { let a = (Float(k) + Float(i % 2) * 0.5) * 360 / Float(n); m.put(top + V(0, 0, g * 0.44 + 0.03), z: a) { m.put(V(q, 0, 0), y: 44) { m.box(.zero, V(0.075, .pi * q / Float(n) - 0.002, 0.024), Kit.tone(tile, m.luck.any(0.82, 1.14)), r: 0.02) } } } }
            m.ball(top + V(0, 0, 0.46), 0.06, Kit.iron)
        } else {
            m.lathe(top, [SIMD2(0, 0), SIMD2(lid, 0), SIMD2(lid * 0.93, 0.14), SIMD2(lid * 0.66, 0.3), SIMD2(lid * 0.25, 0.4), SIMD2(0, 0.42)], roof(t), r: 0.02); m.ring(top + V(0, 0, 0.01), lid, 0.032, trim(t)); m.ball(top + V(0, 0, 0.45), 0.055, band(t)); m.rod(top + V(0, 0, 0.45), top + V(0, 0, 0.62), 0.016, 0.008, band(t))
        }
        // Door, windows and sails look toward the viewer
        m.put(c, z: -45) {
            let y0 = radius(0.1)
            door(m, V(0, y0 - 0.02, 0.05), 0.13, 0.36, t); if t == 0 { m.put(V(0, radius(0.66), 0.55), x: 8) { window(m, .zero, 0.07, 0.17, t) } } else { m.put(V(0, radius(0.72), 0.66), x: 8) { window(m, .zero, 0.075, 0.18, t) } }
            let hub = V(0, r1 + 0.24, high + 0.07), long: Float = 0.84 + f * 0.03
            m.rod(V(0, 0.1, high + 0.1), hub + V(0, 0.05, 0), 0.06, nil, t == 3 ? Kit.gold : Kit.oak)
            for k in 0..<4 { m.put(hub, y: Float(k) * 90 + 24) {
                let spar = [Kit.oak, Kit.oak, cream, white][t]
                m.rod(.zero, V(0, 0, long), 0.034, 0.024, spar)
                if t == 3 { m.put(.zero, z: 14) { m.slab(.zero, [SIMD2(-0.03, 0.16), SIMD2(0.2, 0.26), SIMD2(0.17, long), SIMD2(-0.03, long + 0.03)], 0.022, white, r: 0.018); m.slab(.zero, [SIMD2(-0.035, long - 0.17), SIMD2(0.181, long - 0.17), SIMD2(0.172, long + 0.01), SIMD2(-0.035, long + 0.035)], 0.026, teal, r: 0.018) } } else {
                    let cloth = [Mat(color: rgb(0xF3E4C2), stuff: .cloth), Mat(color: rgb(0xFBF3E2), stuff: .cloth), red][t]
                    m.box(V(0.13, -0.012, (long + 0.2) / 2), V(0.09, 0.008, (long - 0.2) / 2 - 0.02), cloth, r: 0.006)
                    for e in [0.04, 0.225] as [Float] { m.rod(V(e, 0, 0.2), V(e, 0, long - 0.01), 0.014, nil, spar) }; for j in 0...5 { let z = 0.2 + (long - 0.21) * Float(j) / 5; m.rod(V(-0.03, 0.008, z), V(0.235, 0.008, z), 0.014, nil, spar) }
                }
            } }
            m.ball(hub + V(0, 0.04, 0), V(0.085, 0.07, 0.085), band(t))
        }
        // Flour and grain
        for (x, y, q, z) in [(1.62, 1.1, -35, 0), (1.75, 0.86, -60, 0), (1.5, 0.82, -45, 0)] as [(Float, Float, Float, Float)] { sack(m, V(x, y, 0.03 + z), turn: q, 1.15) }
        switch t {
        case 0: basket(m, V(0.86, 1.72, 0.03), 0.16) { m.ball(.zero, V(0.145, 0.145, 0.07), beak, rough: 0.01) }
        case 1: cart(m, V(0.78, 1.68, 0.03), turn: -14, t) { for x in [-0.2, 0.03, 0.24] as [Float] { sack(m, V(x, 0, 0), turn: 4) } }
        default:
            silo(m, V(1.68, 0.36, 0.03), 0.2, t == 3 ? 1.1 : 0.85, t); if t == 3 { m.melt(0.02) { m.rod(V(1.68, 0.36, 1.2), V(1.2, 0.56, 0.95), 0.04, nil, Kit.gold) } }
            m.put(V(0.62, 1.66, 0.03), z: -10) { m.box(V(0, 0, 0.05), V(0.3, 0.2, 0.03), Kit.pale); for x in [-0.15, 0.13] as [Float] { sack(m, V(x, 0, 0.08), turn: 0, 1.1) } }
        }
        // An old millstone leans at the near corner
        m.put(V(1.62, 1.62, 0.05)) { m.lathe(.zero, [SIMD2(0.05, 0), SIMD2(0.2, 0), SIMD2(0.2, 0.09), SIMD2(0.05, 0.09)], Kit.stone); m.ring(V(0, 0, 0.09), 0.13, 0.012, Kit.tone(Kit.stone, 0.7)); m.ball(V(0, 0, 0.05), V(0.05, 0.05, 0.045), dusk) }
        let a: Float = 0.12, b: Float = 1.88
        fence(m, V(a, a, 0), V(b, a, 0), t, 0.24); fence(m, V(a, a, 0), V(a, b, 0), t, 0.24); lampPost(m, V(1.84, 1.34, 0), t, 0.5)
        return m
    }

    // MARK: Bread

    private static let crust = Mat(color: rgb(0xD98A35), stuff: .gloss, shine: 0.25), baked = Mat(color: rgb(0xB0602A), stuff: .gloss, shine: 0.45)
    /// What a pretzel is bent of; in the plane of x and z.
    private static func pretzel(_ m: Model, _ p: V, _ s: Float) {
        let o: [(Float, Float)] = [(-0.44, -0.66), (-0.24, -0.36), (0, -0.04), (0.17, 0.3), (0.38, 0.58), (0.64, 0.64), (0.88, 0.46), (0.96, 0.12), (0.86, -0.26), (0.62, -0.58), (0.32, -0.76), (0, -0.82)]
        m.put(p, scale: s) {
            for e in [-1, 1] as [Float] { m.melt(0.04) { for k in 0..<(o.count - 1) { let t0: Float = k < 1 ? 0.09 : k < 3 ? 0.115 : 0.16, t1: Float = k < 2 ? 0.115 : k < 3 ? 0.13 : 0.165, y0: Float = k < 3 ? 0.09 + e * 0.05 : 0, y1: Float = k < 2 ? 0.09 + e * 0.05 : 0; m.rod(V(e * o[k].0, y0, o[k].1), V(e * o[k + 1].0, y1, o[k + 1].1), t0, t1, baked) } } }
            for k in 0..<12 { let a = Float(k) * 0.42 - 2.3; m.ball(V(sin(a) * 0.9, 0.15, -cos(a) * 0.74 - 0.04), 0.032, white) }
        }
    }
    private static func loaf(_ m: Model, _ p: V, turn: Float, _ s: Float = 1) { m.put(p, z: turn, scale: s) { m.ball(V(0, 0, 0.05), V(0.13, 0.075, 0.07), crust); for x in [-0.06, 0, 0.06] as [Float] { m.rod(V(x - 0.02, -0.035, 0.108 - abs(x) * 0.18), V(x + 0.02, 0.035, 0.108 - abs(x) * 0.18), 0.012, nil, horn) } } }
    /// Bread in rows on a board.
    private static func loaves(_ m: Model, _ n: Int, _ w: Float) { for k in 0..<n { let x = -w + 2 * w * (Float(k) + 0.5) / Float(n); if k % 2 == 0 { loaf(m, V(x, 0, 0), turn: 80, 0.85) } else { m.ball(V(x, 0.03, 0.045), V(0.068, 0.068, 0.055), baked); m.ball(V(x, -0.06, 0.045), V(0.06, 0.06, 0.05), crust) } } }

    static func bakery(_ t: Int) -> Model {
        let m = Model(), f = Float(t)
        m.luck = Luck(120 + t)
        Kit.yard(m, 2, t == 0 ? sand : Kit.tone(Kit.stone, t == 1 ? 1.0 : 1.15))
        let p = V(0.66, 0.66, 0.03), hx: Float = 0.5, hy: Float = 0.42, high: Float = 0.62 + f * 0.07, rise: Float = 0.44 + f * 0.02
        house(m, p, hx, hy, high, rise, t, alongX: false)
        onY(m, p + V(0, hy, 0.07)) {
            door(m, V(0.3, 0, 0), 0.12, 0.4 + f * 0.03, t, t == 0 ? nil : t == 3 ? teal : red)
            window(m, V(-0.17, 0, 0.17), 0.2, 0.24 + f * 0.02, t); m.box(V(-0.17, 0.12, 0.14), V(0.26, 0.09, 0.02), t == 3 ? white : Kit.pale); m.put(V(-0.17, 0.13, 0.16)) { loaves(m, 4, 0.24) }
            // Striped cloth over the window
            if t > 0 { let n = 7; for k in 0..<n { let w: Float = 0.58 / Float(n); m.put(V(-0.17 - 0.29 + w * (Float(k) + 0.5), 0.05, 0.53 + f * 0.03), x: -32) { m.box(V(0, 0.12, 0), V(w / 2, 0.13, 0.016), k % 2 == 0 ? (t == 3 ? teal : t == 2 ? blue : red) : milk, r: 0.01); m.ball(V(0, 0.245, -0.012), V(w / 2, 0.02, 0.035), k % 2 == 0 ? (t == 3 ? teal : t == 2 ? blue : red) : milk) } } }
        }
        pretzel(m, p + V(0, hy + 0.2, high + 0.27 + f * 0.02), 0.25 + f * 0.01)
        // The oven, always lit
        let q = V(1.48, 0.62, 0.03), r: Float = 0.34 + f * 0.01, dome = [clay, Kit.stone, brick, white][t]
        m.lathe(q, [SIMD2(0, 0), SIMD2(r + 0.06, 0), SIMD2(r + 0.04, 0.24), SIMD2(0, 0.24)], [Kit.stone, Kit.stone, cream, cream][t], r: 0.03, rough: t < 2 ? 0.02 : 0)
        m.ring(q + V(0, 0, 0.25), r + 0.03, 0.035, trim(t))
        m.ball(q + V(0, 0, 0.26), V(r, r, 0.36), t == 1 || t == 2 ? Kit.tone(cream, 0.75) : dome, rough: t == 0 ? 0.015 : 0)
        if t == 1 || t == 2 { for i in 0..<6 { let e = (Float(i) + 0.5) / 6.4 * .pi / 2, n = max(4, Int(cos(e) * (t == 1 ? 11 : 15))); for k in 0..<n { let a = (Float(k) + Float(i % 2) * 0.5) * 2 * .pi / Float(n); m.put(q + V(0, 0, 0.26), z: a * 180 / .pi) { m.put(V(cos(e) * r, 0, sin(e) * 0.36), y: -e * 180 / .pi) { m.box(.zero, V(0.025, .pi * r * cos(e) / Float(n) - 0.006, 0.042), Kit.tone(dome, m.luck.any(0.85, 1.14)), r: 0.018) } } } } }
        if t == 3 { for z in [0.12, 0.24] as [Float] { m.ring(q + V(0, 0, 0.26 + z), r * (1 - (z / 0.36) * (z / 0.36)).squareRoot(), 0.018, Kit.gold) } }
        m.put(q, z: -30) {
            m.slab(V(0, r - 0.06, 0.25), arch(0.2, 0.28), 0.1, t == 3 ? Kit.gold : t == 2 ? cream : Kit.dark, r: 0.02); m.slab(V(0, r - 0.045, 0.25), arch(0.145, 0.225), 0.1, dusk); m.slab(V(0, r - 0.04, 0.255), arch(0.12, 0.17), 0.1, pane)
            m.box(V(0, r + 0.1, 0.22), V(0.22, 0.09, 0.025), stone(t)); loaf(m, V(0, r + 0.12, 0.24), turn: 12, 0.95)
            m.lamps.append(Lamp(at: m.place(V(0, r + 0.25, 0.35)), color: V(1.5, 0.8, 0.3), reach: 0.9))
            let z: Float = 0.5, h: Float = 0.62 + f * 0.05
            if t == 2 { masonry(m, V(0, -0.12, z), 0.095, 0.095, h, rows: 7, brick, wide: 0.12, joint: Kit.tone(cream, 0.8)) } else { m.lathe(V(0, -0.12, z), [SIMD2(0, 0), SIMD2(0.11, 0), SIMD2(0.085, h), SIMD2(0, h)], dome, r: 0.02, rough: t < 2 ? 0.015 : 0) }
            m.box(V(0, -0.12, z + h), V(0.125, 0.125, 0.03), t == 0 ? Kit.stone : trim(t)); m.lathe(V(0, -0.12, z + h + 0.03), [SIMD2(0, 0), SIMD2(0.06, 0), SIMD2(0.06, 0.07), SIMD2(0, 0.07)], dusk)
        }
        // A table with fresh bread, flour sacks, and wood for the fire
        m.put(V(0.72, 1.56, 0.03), z: -4) {
            if t < 2 { for x in [-0.34, 0.34] as [Float] { for y in [-0.12, 0.12] as [Float] { m.rod(V(x, y, 0), V(x * 0.94, y, 0.24), 0.034, nil, Kit.oak) } } } else { m.box(V(0, 0, 0.12), V(0.36, 0.14, 0.12), t == 3 ? white : plank(2), r: 0.02); m.box(V(0, 0.14, 0.12), V(0.32, 0.012, 0.07), t == 3 ? teal : cream, r: 0.01) }
            m.box(V(0, 0, 0.26), V(0.42, 0.19, 0.026), t == 3 ? Kit.gold : Kit.pale)
            m.put(V(0, -0.06, 0.28)) { loaves(m, 6, 0.38) }; m.put(V(0.02, 0.1, 0.28)) { for k in 0..<3 { m.rod(V(-0.3 + Float(k) * 0.24, 0, 0.04), V(-0.12 + Float(k) * 0.24, 0.03, 0.04), 0.038, 0.03, crust) } }
        }
        sack(m, V(1.2, 1.2, 0.03), turn: -45, 1.05); if t > 0 { sack(m, V(1.02, 1.24, 0.03), turn: -30, 0.95) }
        m.put(V(1.66, 1.16, 0.03), z: 80) { for (x, z) in [(-0.1, 0.05), (0, 0.05), (0.1, 0.05), (-0.05, 0.135), (0.05, 0.135)] as [(Float, Float)] { m.put(V(0, x, z)) { m.rod(V(-0.15, 0, 0), V(0.15, 0, 0), 0.048, nil, Defences.bark); for e in [-0.19, 0.19] as [Float] { m.ball(V(e, 0, 0), V(0.014, 0.04, 0.04), Kit.pale) } } } }
        switch t {
        case 0: basket(m, V(1.5, 1.62, 0.03), 0.18) { for k in 0..<4 { let a = Float(k) * 1.57; m.rod(V(cos(a) * 0.07, sin(a) * 0.07, -0.05), V(cos(a) * 0.14, sin(a) * 0.14, 0.24), 0.04, 0.032, crust) }; m.ball(V(0, 0, 0.06), 0.08, baked) }
        case 1: cart(m, V(1.5, 1.62, 0.03), turn: -45, t) { for x in [-0.2, 0.05] as [Float] { loaf(m, V(x, 0.06, 0.06), turn: 80, 1.2); loaf(m, V(x + 0.12, -0.06, 0.06), turn: 95, 1.2) } }
        default:
            // A small table under a parasol
            m.put(V(1.5, 1.6, 0.03)) {
                m.rod(.zero, V(0, 0, 0.8), 0.022, nil, white); m.lathe(V(0, 0, 0.27), [SIMD2(0, 0), SIMD2(0.19, 0), SIMD2(0.19, 0.03), SIMD2(0, 0.03)], t == 3 ? white : Kit.pale); m.ring(V(0, 0, 0.285), 0.19, 0.018, band(t)); m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.11, 0), SIMD2(0.11, 0.03), SIMD2(0, 0.03)], band(t))
                m.lathe(V(0, 0, 0.68), [SIMD2(0, 0), SIMD2(0.36, 0), SIMD2(0, 0.17)], milk, r: 0.01)
                for k in 0..<8 where k % 2 == 0 { m.melt(0.01) { for j in 0..<4 { let a = (Float(k) + (Float(j) + 0.5) / 4) * .pi / 4, d = V(cos(a), sin(a), 0); m.rod(V(0, 0, 0.845), d * 0.35 + V(0, 0, 0.685), 0.008, 0.038, t == 3 ? teal : red) } } }
                m.ball(V(0, 0, 0.87), 0.035, band(t)); m.ball(V(0.1, 0.06, 0.32), V(0.05, 0.05, 0.035), baked); m.lathe(V(-0.03, 0.12, 0.3), [SIMD2(0, 0), SIMD2(0.03, 0), SIMD2(0.035, 0.05), SIMD2(0, 0.05)], white)
                for (x, y) in [(0.3, -0.06), (-0.1, 0.28)] as [(Float, Float)] { m.rod(V(x, y, 0), V(x, y, 0.16), 0.028, nil, band(t)); m.lathe(V(x, y, 0.16), [SIMD2(0, 0), SIMD2(0.085, 0), SIMD2(0.085, 0.035), SIMD2(0, 0.035)], t == 3 ? teal : red) }
            }
        }
        lampPost(m, V(0.2, 1.78, 0), t, 0.55)
        return m
    }
}
