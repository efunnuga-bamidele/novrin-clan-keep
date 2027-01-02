import Foundation
import simd

/// Electric fences and the bridges of roads and rails.
enum Ways {
    static var all: [Look] {
        let fences = (0..<4).flatMap { t in (0..<16).map { mask in Look("fence\(t).\(mask)", squares: 1, up: 40) { fence(t, mask) } } }
        let bridges = [false, true].flatMap { down in (0..<3).map { t in Look("bridge\(t).\(down ? "y" : "x")", squares: 1, up: 20) { bridge(t, down) } } + [Look("railbridge.\(down ? "y" : "x")", squares: 1, up: 20) { bridge(3, down) }] }
        return fences + bridges
    }

    static func metal(_ hex: UInt32, _ shine: Float = 0.4) -> Mat { Mat(color: rgb(hex), stuff: .metal, shine: shine) }
    static func glow(_ hex: UInt32) -> Mat { Mat(color: rgb(hex), stuff: .glow) }
    static let red = metal(0xE0402F), yellow = metal(0xFFC928), white = Mat(color: rgb(0xF6F3EA), stuff: .gloss, shine: 0.4), concrete = Mat(color: rgb(0xCFCBBF), stuff: .stone), ink = Mat(color: rgb(0x2B2A33))
    static let spark = glow(0xE4FBFF)

    // MARK: Fences

    /// Joined at -x, +x, -y, +y like `Defences.wall`. The wires reach the edge of the square at the same heights in every piece of a tier.
    static func fence(_ t: Int, _ mask: Int) -> Model {
        let m = Model(), c = V(0.5, 0.5, 0), isStraight = mask == 3 || mask == 12
        let wires: [Float] = [[0.24, 0.43, 0.62], [0.27, 0.45, 0.63], [0.2, 0.36, 0.52, 0.68], [0.2, 0.37, 0.54, 0.71]][t]
        let wire = [metal(0xF08A45, 0.6), metal(0x59636F, 0.5), metal(0xE3E9EE, 0.6), metal(0xF4F7FA, 0.6)][t], live = glow(0x62C8F2), out: Float = isStraight ? 0.1 : 0.135
        for (i, s) in [(0, 90), (1, 270), (2, 180), (3, 0)] as [(Int, Float)] where mask >> i & 1 == 1 { m.put(c, z: s) {
            for (k, h) in wires.enumerated() {
                // In the best fence every other wire glows
                let wire = t == 3 && k % 2 == 1 ? live : wire
                // It hangs a little and is lowest at the edge, so that it goes on without a bend
                func at(_ y: Float) -> V { let f = (0.5 - y) / 0.4; return V(0, y, h - 0.022 * (1 - f * f)) }
                for (a, b) in [(out, 0.2), (0.2, 0.34), (0.34, 0.5)] as [(Float, Float)] { m.rod(at(a), at(b), 0.021, nil, wire) }
                knob(m, V(0, out, at(out).z), t)
            }
            kerb(m, t)
        } }
        m.put(c) { post(m, t, isHeavy: !isStraight) }
        if isStraight { return m }
        // Sparks at the corners; signs where a line ends or parts, and at the corner next to the viewer
        if [0, 1, 2, 4, 8, 5, 7, 11, 13, 14].contains(mask) { sign(m, c + V(0.145, 0.145, [0.42, 0.5, 0.46, 0.46][t])) }
        if [0, 6, 9, 10, 15].contains(mask) { for (k, a) in [-20, 75, 190] .enumerated() { bolt(m, c + V(0, 0, top(t)), Float(a), k == 1 ? 0.2 : 0.16) } }
        m.lamps.append(Lamp(at: c + V(0, 0, top(t)), color: [V(0.8, 2.2, 2), V(3, 1.7, 0.6), V(3, 0.9, 0.5), V(0.9, 2, 3.2)][t], reach: 0.9))
        return m
    }
    /// Where the light on a heavy post stands.
    static func top(_ t: Int) -> Float { [0.99, 1.03, 1.05, 1.1][t] }
    /// An insulator round the wire: a glowing heart between two discs.
    static func knob(_ m: Model, _ p: V, _ t: Int) {
        let disc = [Mat(color: rgb(0x4FB79C), stuff: .gloss, shine: 0.8), Mat(color: rgb(0xF2E8D5), stuff: .gloss, shine: 0.6), white, Kit.gold][t], heart = glow([0x8DF5D8, 0xFFC65A, 0x7FE3FF, 0x6FD8FF][t])
        m.put(p, x: -90) {
            for z in [-0.034, 0.034] as [Float] { m.lathe(V(0, 0, z), [SIMD2(0, -0.006), SIMD2(0.04, -0.006), SIMD2(0.04, 0.006), SIMD2(0, 0.006)], disc, r: 0.01) }
            m.ball(.zero, V(0.046, 0.046, 0.034), heart)
        }
    }
    /// The low foot of the line, from the post to the edge.
    static func kerb(_ m: Model, _ t: Int) {
        for (k, y) in [0.14, 0.38].enumerated() as EnumeratedSequence<[Float]> {
            switch t {
            case 0: m.ball(V(m.luck.any(-0.02, 0.02), y, 0.01), V(0.075, 0.115, 0.06), Kit.tone(Defences.field, m.luck.any(0.78, 1.02)), rough: 0.012)
            case 1: m.box(V(0, y, 0.04), V(0.1, 0.117, 0.055), Kit.tone(Defences.field, m.luck.any(0.84, 1.06)), r: 0.03, rough: 0.008)
            case 2: m.box(V(0, y, 0.04), V(0.095, 0.118, 0.05), k == 0 ? concrete : Kit.tone(yellow, 0.95), r: 0.02)
            default:
                m.box(V(0, y, 0.04), V(0.1, 0.119, 0.05), white, r: 0.025)
                m.box(V(0, y, 0.088), V(0.032, 0.122, 0.014), glow(0x6FD8FF), r: 0.01)
            }
        }
    }
    static func post(_ m: Model, _ t: Int, isHeavy: Bool) {
        func drum(_ r: Float, _ a: Float, _ b: Float, _ mat: Mat, _ round: Float = 0.012) { m.lathe(.zero, [SIMD2(0, a + round), SIMD2(r - round, a + round), SIMD2(r - round, b - round), SIMD2(0, b - round)], mat, r: round) }
        switch t {
        case 0:
            let r: Float = isHeavy ? 0.1 : 0.066, h: Float = isHeavy ? 0.84 : 0.74
            m.rod(.zero, V(0, 0, h), r * 1.06, r, Kit.tone(Defences.bark, 1.05))
            for k in 0..<(isHeavy ? 5 : 3) { m.put(.zero, z: Float(k) * (isHeavy ? 72 : 120) + 20) { m.ball(V(r + 0.06, 0, 0.02), V(0.07, 0.085, 0.06), Kit.tone(Defences.field, m.luck.any(0.8, 1.05)), rough: 0.01) } }
            if isHeavy {
                for z in [0.13, 0.165, 0.74, 0.775] as [Float] { m.ring(V(0, 0, z), 0.105, 0.021, Kit.tone(Kit.rope, m.luck.any(0.92, 1.06))) }
                // A glass ball in a copper cup
                drum(0.085, 0.88, 0.94, Defences.copper); m.ball(V(0, 0, top(t)), 0.085, glow(0x8DF5D8)); m.ring(V(0, 0, top(t)), 0.085, 0.014, Defences.copper)
            } else { m.rod(V(0, 0, h), V(0, 0, h + 0.09), 0.062, 0.012, Kit.pale) }
        case 1:
            let r: Float = isHeavy ? 0.07 : 0.045, h: Float = isHeavy ? 0.9 : 0.76
            Kit.block(m, .zero, isHeavy ? 0.16 : 0.12, isHeavy ? 0.24 : 0.17, rows: isHeavy ? 2 : 1, across: isHeavy ? 2 : 1, Defences.field)
            m.box(V(0, 0, h / 2), V(r, r, h / 2), Kit.iron, r: 0.015)
            if isHeavy {
                for z in [0.27, 0.9] as [Float] { m.box(V(0, 0, z), V(0.105, 0.105, 0.028), Kit.tone(Kit.iron, 1.15), r: 0.018) }
                // A lantern under an iron hat
                m.ball(V(0, 0, top(t)), V(0.08, 0.08, 0.095), Kit.lamp)
                for k in 0..<4 { m.put(.zero, z: Float(k) * 90) { m.rod(V(0.085, 0, 0.92), V(0.085, 0, 1.12), 0.013, nil, Kit.iron) } }
                m.lathe(.zero, [SIMD2(0, 1.12), SIMD2(0.12, 1.12), SIMD2(0, 1.2)], Kit.iron, r: 0.012)
            } else { m.rod(V(0, 0, h), V(0, 0, h + 0.08), 0.06, 0.01, Kit.iron) }
        case 2:
            let r: Float = isHeavy ? 0.09 : 0.058, n = isHeavy ? 7 : 6, h: Float = 0.118
            m.box(V(0, 0, 0.07), V(r + 0.06, r + 0.06, 0.07), concrete, r: 0.025)
            for k in 0..<n { drum(r, 0.13 + Float(k) * h, 0.13 + Float(k + 1) * h, k % 2 == 0 ? yellow : red, 0.006) }
            if isHeavy {
                drum(0.115, 0.95, 0.99, Kit.iron); m.ball(V(0, 0, top(t)), V(0.08, 0.08, 0.09), glow(0xFF6A3A)); m.ring(V(0, 0, top(t)), 0.082, 0.013, Kit.iron)
            } else { m.ball(V(0, 0, 0.84), V(0.06, 0.06, 0.035), Kit.iron) }
        default:
            let r: Float = isHeavy ? 0.085 : 0.056, h: Float = isHeavy ? 0.92 : 0.82
            drum(r + 0.07, 0, 0.09, white, 0.02); m.ring(V(0, 0, 0.1), r + 0.03, 0.022, Kit.gold)
            m.lathe(.zero, [SIMD2(0, 0.08), SIMD2(r, 0.08), SIMD2(r * 0.72, h), SIMD2(0, h)], white, r: 0.012)
            // A coil under each pair of wires
            for z in isHeavy ? [0.24, 0.285, 0.33, 0.58, 0.625, 0.67] : [0.44, 0.48] as [Float] { m.ring(V(0, 0, z), r + 0.012, 0.016, glow(0x6FD8FF)) }
            if isHeavy {
                drum(0.1, 0.9, 0.95, Kit.gold); m.ball(V(0, 0, top(t)), 0.095, glow(0x8FE4FF))
                m.put(V(0, 0, top(t)), z: 45, y: 24) { m.ring(.zero, 0.135, 0.019, Kit.gold) }
            } else { m.ball(V(0, 0, 0.85), V(0.052, 0.052, 0.06), Kit.gold) }
        }
    }
    /// A plate with a flash of lightning, turned to the viewer.
    static func sign(_ m: Model, _ p: V) {
        m.put(p, z: -45) { m.put(.zero, x: 12) {
            func plate(_ r: Float, _ y: Float, _ mat: Mat) { m.slab(V(0, y, 0), [SIMD2(0, r), SIMD2(r * 0.94, 0), SIMD2(0, -r), SIMD2(-r * 0.94, 0)], 0.014, mat, r: 0.013) }
            plate(0.175, 0, ink); plate(0.138, 0.014, yellow)
            m.slab(V(0, 0.032, 0), [SIMD2(0.035, 0.1), SIMD2(-0.055, -0.012), SIMD2(-0.004, -0.012), SIMD2(-0.035, -0.1), SIMD2(0.055, 0.018), SIMD2(0.004, 0.018)], 0.012, ink, r: 0.006)
        } }
    }
    /// A jagged flash that springs from a light, in the plane of the picture; `a` in degrees from the right.
    static func bolt(_ m: Model, _ p: V, _ a: Float, _ l: Float) {
        let r = a * .pi / 180, d = Light.right * cos(r) + Light.up * sin(r), n = Light.right * -sin(r) + Light.up * cos(r)
        let way = [(0.09, 0), (0.09 + l * 0.4, 0.035), (0.09 + l * 0.5, -0.03), (0.09 + l, 0.012)].map { p + d * Float($0.0) + n * Float($0.1) }
        for k in 0..<3 { m.rod(way[k], way[k + 1], [0.022, 0.018, 0.016][k], [0.018, 0.016, 0.005][k], spark) }
    }

    // MARK: Bridges

    /// The way runs along x, or along y if `down`; 3 is the railway. The deck lies at the height of the ground and throws no shadow on the next piece.
    static func bridge(_ t: Int, _ down: Bool) -> Model {
        let m = Model(), near: Float = down ? -1 : 1
        /// What is below the ground is not drawn. So the near side stands closer to the eye, where it covers the same place in the picture.
        func below(_ deep: Float, _ work: () -> Void) { m.put(V(0.5, 0.5, 0) + Light.toEye * (deep * 2), z: down ? 90 : 0) { work() } }
        /// A flat way from edge to edge; its ends dip into the ground, so that no seam is seen.
        func bed(_ y: Float, _ half: Float, _ mat: Mat, _ z: Float = 0.005) { m.slab(V(0, y, 0), [SIMD2(-0.5, z), SIMD2(0.5, z), SIMD2(0.55, -0.02), SIMD2(0.55, -0.1), SIMD2(-0.55, -0.1), SIMD2(-0.55, -0.02)], half, mat, r: 0.001) }
        func ripple(_ p: V, _ r: Float) { m.ring(p, r, 0.012, Mat(color: rgb(0xD8F4F2), stuff: .gloss)) }
        /// A pillar in the water, with foam at its foot.
        func pier(_ p: V, _ half: Float, _ high: Float, _ mat: Mat) { m.box(p + V(0, 0, high / 2), V(half, 0.016, high / 2), mat, r: 0.012); m.box(p, V(half + 0.018, 0.036, 0.008), Mat(color: rgb(0xD8F4F2), stuff: .gloss), r: 0.007) }
        let sides = [-1, 1] as [Float]
        m.put(V(0.5, 0.5, 0), z: down ? 90 : 0) {
            switch t {
            case 0:
                bed(0, 0.33, Kit.tone(Kit.oak, 0.5), 0.002)
                for k in 0..<6 { m.box(V((Float(k) + 0.5) / 6 - 0.5, m.luck.any(-0.01, 0.01), -0.012), V(0.079, 0.36, 0.03), Kit.tone(Kit.pale, m.luck.any(0.8, 1.05)), r: 0.012, rough: 0.005) }
                for s in sides {
                    m.rod(V(-0.5, s * 0.36, 0.03), V(0.5, s * 0.36, 0.03), 0.038, nil, Kit.wood)
                    for x in [-0.25, 0.25] as [Float] { m.rod(V(x, s * 0.4, 0), V(x, s * 0.4, 0.27), 0.043, 0.04, Kit.wood); m.ball(V(x, s * 0.4, 0.29), V(0.046, 0.046, 0.025), Kit.pale); m.ring(V(x, s * 0.4, 0.2), 0.042, 0.016, Kit.rope) }
                    m.rod(V(-0.5, s * 0.4, 0.2), V(0.5, s * 0.4, 0.2), 0.026, nil, Kit.pale)
                }
            case 1:
                bed(0, 0.34, Kit.tone(Kit.mortar, 0.9), 0.002)
                // Cobbles in rows across the way
                for i in 0..<8 { for k in 0..<6 {
                    let off: Float = i % 2 == 0 ? 0 : 0.5, y = (Float(k) + 0.5 + off) / 6.5 * 0.68 - 0.34
                    m.box(V((Float(i) + 0.5) / 8 - 0.5, y, -0.015), V(0.057, 0.048, 0.03), Kit.tone(Mat(color: rgb(0xB5AD9D), stuff: .stone), m.luck.any(0.78, 1.1)), r: 0.02)
                } }
                for s in sides {
                    for k in 0..<4 { m.box(V(Float(k) * 0.25 - 0.375, s * 0.4, 0.08), V(0.122, 0.055, 0.09), Kit.tone(Kit.stone, m.luck.any(0.86, 1.08)), r: 0.025, rough: 0.006) }
                    for k in 0..<2 { m.box(V(Float(k) * 0.5 - 0.25, s * 0.4, 0.19), V(0.247, 0.078, 0.028), Kit.tone(Kit.stone, m.luck.any(1.08, 1.16)), r: 0.02) }
                }
            case 2:
                bed(0, 0.28, Mat(color: rgb(0x555A62), shine: 0.05))
                m.box(V(0, 0, 0), V(0.24, 0.028, 0.009), Mat(color: rgb(0xF3EFE2)), r: 0.004)
                for s in sides {
                    bed(s * 0.325, 0.045, Mat(color: rgb(0xB9B5AA)), 0.025)
                    for x in [-0.25, 0.25] as [Float] { m.box(V(x, s * 0.385, 0.14), V(0.026, 0.026, 0.14), metal(0x4D86A8), r: 0.012); m.ball(V(x, s * 0.385, 0.295), 0.033, Kit.gold) }
                    for z in [0.13, 0.235] as [Float] { m.rod(V(-0.5, s * 0.385, z), V(0.5, s * 0.385, z), z > 0.2 ? 0.026 : 0.019, nil, metal(0xE8EDF0, 0.5)) }
                }
            default:
                bed(0, 0.35, metal(0x4B5159, 0.15), 0.002)
                for k in 0..<5 { m.box(V((Float(k) + 0.5) / 5 - 0.5, 0, 0), V(0.045, 0.27, 0.02), Kit.tone(Kit.oak, m.luck.any(0.85, 1.05)), r: 0.01) }
                for s in sides {
                    bed(s * 0.17, 0.034, metal(0x5C646C), 0.022); bed(s * 0.17, 0.015, metal(0xD5DBE0, 0.5), 0.036)
                    // A girder of crossed bars
                    let y = s * 0.39, k = metal(0x9A4634, 0.3)
                    for z in [0.03, 0.29] as [Float] { m.rod(V(-0.5, y, z), V(0.5, y, z), 0.034, nil, k) }
                    for x in [-0.25, 0.25] as [Float] {
                        m.box(V(x, y, 0.16), V(0.03, 0.036, 0.15), Kit.tone(k, 1.1), r: 0.012)
                    }
                    for x in [-0.5, 0, 0.5] as [Float] { for e in sides where abs(x + e * 0.25) < 0.5 { m.rod(V(x, y, 0.27), V(x + e * 0.25, y, 0.05), 0.02, nil, Kit.tone(k, 0.88)) } }
                }
            }
        }
        switch t {
        case 0: below(0.13) { for x in [-0.25, 0.25] as [Float] { m.rod(V(x, near * 0.4, -0.13), V(x, near * 0.4, 0), 0.046, 0.043, Kit.tone(Kit.wood, 0.72)); ripple(V(x, near * 0.4, -0.13), 0.062) } }
        case 1: below(0.17) {
            // One arch in each square, dark below
            let y = near * 0.442, arch = (0...12).map { k -> SIMD2<Float> in let a = Float(k) / 12 * Float.pi; return SIMD2(cos(a) * 0.3, sin(a) * 0.1 - 0.17) }
            for s in sides { for (x, w) in [(0.44, 0.058), (0.19, 0.187)] as [(Float, Float)] { for z in [-0.127, -0.042] as [Float] { m.box(V(s * x, y, z), V(w, 0.014, 0.041), Kit.tone(Kit.stone, m.luck.any(0.84, 0.98)), r: 0.015, rough: 0.005) } } }
            m.slab(V(0, y + near * 0.006, 0), arch, 0.012, Mat(color: rgb(0x12262E), shine: 0))
            for k in 0..<9 { let a = (Float(k) + 0.5) / 9 * Float.pi, lean: Float = atan2(sin(a) * 0.3, cos(a) * 0.1) * 180 / .pi; m.put(V(cos(a) * 0.3, y + near * 0.01, sin(a) * 0.1 - 0.165), y: 90 - lean) { m.box(.zero, V(0.052, 0.02, 0.028), Kit.tone(Kit.stone, m.luck.any(1, 1.14)), r: 0.012) } }
        }
        case 2: below(0.15) {
            m.box(V(0, near * 0.37, -0.035), V(0.5, 0.03, 0.035), metal(0x4D86A8), r: 0.008)
            // Plates with bolts cover the joints
            for x in [-0.5, 0.5] as [Float] { m.box(V(x, near * 0.395, -0.035), V(0.05, 0.014, 0.034), metal(0x3F7190), r: 0.008); for e in sides { m.ball(V(x + e * 0.028, near * 0.41, -0.035), 0.012, metal(0xDDE5EA)) } }
            pier(V(0, near * 0.375, -0.15), 0.11, 0.1, Kit.tone(concrete, 0.85))
        }
        default: below(0.16) { pier(V(0, near * 0.405, -0.16), 0.12, 0.175, Kit.tone(Kit.dark, 1.1)) }
        }
        return m
    }
}
