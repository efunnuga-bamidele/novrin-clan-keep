import CoreGraphics
import Foundation
import simd

/// What grows on the five lands. Everything stands on a point; the names begin with the land.
enum Lands {
    static var all: [Look] { vale }

    // MARK: The vale

    private static func look(_ name: String, _ x: ClosedRange<Int>, _ y: ClosedRange<Int>, _ work: @escaping (Model) -> Void) -> Look {
        Look(name, size: 0, box: CGRect(x: x.lowerBound, y: y.lowerBound, width: x.count - 1, height: y.count - 1)) { let m = Model(); work(m); return m }
    }
    private static var vale: [Look] {
        (0..<3).map { n in look("vale.oak\(n)", -72...150, -34...146) { oak($0, n) } } + (0..<3).map { n in look("vale.birch\(n)", -56...144, -26...150) { birch($0, n) } }
            + (0..<2).map { n in look("vale.rock\(n)", -50...76, -30...60) { rock($0, n) } } + (0..<2).map { n in look("vale.flower\(n)", -26...34, -18...26) { flower($0, n) } }
            + (0..<4).map { n in look("vale.bank\(n)", -52...70, -30...44) { bank($0, n) } }
            + [look("vale.tuft0", -22...30, -14...24, tuft), look("vale.bush0", -44...76, -26...60, bush), look("vale.stump0", -36...58, -24...46, stump), look("vale.log0", -58...74, -36...48, log)]
    }
    static let moss = Mat(color: rgb(0x86A83A), stuff: .leaf, shine: 0.02), bark = Mat(color: rgb(0x7E5232), stuff: .wood, shine: 0.03), pale = Mat(color: rgb(0xEFE8D8), stuff: .cloth, shine: 0.08), gray = Mat(color: rgb(0xA59E92), stuff: .stone, shine: 0.06)

    /// Round lobes, each covered with overlapping clumps of leaves: deep green below, warm and light towards the sun.
    private static func crown(_ m: Model, _ lobes: [(V, Float)], low: V, high: V, leaf: Float, flat: Float = 0.9) {
        let bottom = lobes.map { $0.0.z - $0.1 * flat }.min()!, top = lobes.map { $0.0.z + $0.1 * flat }.max()!
        for (i, (c, size)) in lobes.enumerated() {
            let r = size * 1.1
            m.ball(c, V(r * 0.88, r * 0.88, r * 0.88 * flat), Mat(color: low * 0.62, stuff: .leaf, shine: 0))
            let n = Int(r * r * 4 * .pi / (leaf * leaf * 1.45))
            for k in 0..<n {
                let z = 1 - 2 * (Float(k) + 0.5) / Float(n), a = Float(k) * 2.3999632 + Float(i), s = (1 - z * z).squareRoot(), d = V(s * cos(a), s * sin(a), z)
                let p = c + d * V(r, r, r * flat) * m.luck.any(0.9, 1.02)
                // What lies inside another lobe or on the far side is never seen
                if simd_dot(d, Light.toEye) < -0.45 || lobes.enumerated().contains(where: { $0.offset != i && simd_length((p - $0.element.0) / V(1, 1, flat)) < $0.element.1 * 0.94 }) { continue }
                let up = (p.z - bottom) / (top - bottom), sun = simd_dot(d, Light.sun) * 0.5 + 0.5, t = min(1, max(0, up * 0.5 + sun * 0.62 - 0.16 + m.luck.any(-0.13, 0.13))), q = leaf * m.luck.any(0.82, 1.22)
                m.put(p, z: a * 180 / .pi + m.luck.any(-22, 22), y: acos(z) * 180 / .pi - 24) { m.ball(.zero, V(q, q * 0.8, q * 0.42), Mat(color: simd_mix(low, high, V(repeating: t)), stuff: .leaf, shine: 0.05), rough: leaf * 0.12) }
            }
        }
    }
    private static func blades(_ m: Model, _ c: V, _ n: Int, _ wide: Float, _ high: Float) {
        for _ in 0..<n {
            let a = m.luck.any(0, 2 * .pi), r = m.luck.any(0.1, 1) * wide, d = V(cos(a), sin(a), 0), h = high * m.luck.any(0.55, 1.1), k = Mat(color: simd_mix(rgb(0x5E9A2C), rgb(0xA9CF4A), V(repeating: m.luck.next())), stuff: .plain, shine: 0.05), b = c + d * r * 0.45, t = c + d * r
            m.melt(0.01) { m.rod(b, simd_mix(b, t, V(repeating: 0.35)) + V(0, 0, h * 0.6), 0.021, 0.016, k); m.rod(simd_mix(b, t, V(repeating: 0.35)) + V(0, 0, h * 0.6), t + V(0, 0, h), 0.016, 0.004, k) }
        }
    }
    private static func oak(_ m: Model, _ n: Int) {
        m.luck = Luck(40 + n)
        m.melt(0.12, rough: 0.02) {
            m.rod(V(0, 0, 0), V(0.02, 0, 0.9), 0.19, 0.13, bark)
            for k in 0..<5 { let a = Float(k) * 1.26 + 0.4 + Float(n); m.rod(V(0, 0, 0.16), V(cos(a) * 0.34, sin(a) * 0.34, -0.03), 0.1, 0.05, bark) }
            m.rod(V(0, 0, 0.75), V(0.42, -0.2, 1.3), 0.1, 0.06, bark); m.rod(V(0, 0, 0.7), V(-0.3, 0.4, 1.25), 0.1, 0.06, bark); m.rod(V(0, 0, 0.8), V(0.3, 0.38, 1.25), 0.08, 0.05, bark)
        }
        let shapes: [[(V, Float)]] = [
            [(V(0, 0, 1.95), 0.72), (V(0.62, -0.42, 1.55), 0.52), (V(-0.46, 0.66, 1.5), 0.54), (V(0.5, 0.48, 1.38), 0.5), (V(-0.55, -0.3, 1.65), 0.5), (V(0.08, -0.05, 2.5), 0.46)],
            [(V(0.05, 0, 1.85), 0.74), (V(0.7, -0.5, 1.5), 0.46), (V(-0.62, 0.62, 1.62), 0.58), (V(0.44, 0.56, 1.36), 0.46), (V(0.3, -0.35, 2.3), 0.5), (V(-0.35, 0.2, 2.28), 0.46)],
            [(V(0, 0, 1.7), 0.7), (V(0.56, -0.56, 1.52), 0.56), (V(-0.58, 0.48, 1.42), 0.48), (V(0.58, 0.38, 1.4), 0.5), (V(-0.1, 0.05, 2.15), 0.56)]]
        crown(m, shapes[n], low: rgb(0x1E5A22), high: rgb(0x86BE36), leaf: 0.135)
        blades(m, V(0.25, 0.25, 0), 9, 0.2, 0.2)
    }
    private static func birch(_ m: Model, _ n: Int) {
        m.luck = Luck(60 + n)
        let lean = [V(0.1, -0.1, 0), V(-0.08, 0.1, 0), V(0.05, 0.05, 0)][n], ink = Mat(color: rgb(0x4A3F38), stuff: .plain, shine: 0)
        func at(_ z: Float) -> V { lean * z * z * 0.5 + V(0, 0, z) }
        m.melt(0.05) {
            for k in 0..<4 { m.rod(at(Float(k) * 0.55), at(Float(k + 1) * 0.55), 0.115 - Float(k) * 0.018, 0.097 - Float(k) * 0.018, pale) }
            for k in 0..<4 { let a = Float(k) * 1.57 + 0.3; m.rod(V(0, 0, 0.1), V(cos(a) * 0.2, sin(a) * 0.2, -0.03), 0.06, 0.03, Kit.tone(pale, 0.7)) }
            m.rod(at(0.95), at(1.35) + V(0.3, -0.25, 0), 0.05, 0.03, pale); m.rod(at(1.0), at(1.45) + V(-0.2, 0.3, 0), 0.05, 0.03, pale)
        }
        // Dark marks across the bark
        for k in 0..<8 { let z = 0.14 + Float(k) * 0.14 + m.luck.any(-0.03, 0.03), a = m.luck.any(0.1, 1.5), r = 0.115 - z * 0.032; m.put(at(z) + V(cos(a), sin(a), 0) * r * 0.86, z: a * 180 / .pi) { m.ball(.zero, V(0.03, m.luck.any(0.045, 0.08), 0.02), ink) } }
        let shapes: [[(V, Float)]] = [
            [(V(0, 0, 1.55), 0.5), (V(0.34, -0.3, 1.4), 0.36), (V(-0.3, 0.34, 1.34), 0.38), (V(0.1, 0.02, 2.1), 0.44), (V(0.14, -0.06, 2.6), 0.3), (V(0.24, 0.3, 1.3), 0.34)],
            [(V(0, 0, 1.6), 0.48), (V(-0.36, 0.34, 1.5), 0.4), (V(0.34, -0.2, 1.34), 0.36), (V(-0.1, 0.1, 2.2), 0.42), (V(-0.16, 0.16, 2.72), 0.28), (V(0.16, 0.32, 1.2), 0.32)],
            [(V(0, 0, 1.5), 0.5), (V(0.38, -0.34, 1.56), 0.36), (V(-0.34, 0.28, 1.28), 0.34), (V(0.04, 0.06, 2.0), 0.42), (V(0.28, 0.26, 1.24), 0.34)]]
        crown(m, shapes[n], low: rgb(0x467F26), high: rgb(0xB2D044), leaf: 0.115, flat: 1)
        blades(m, V(0.1, 0.15, 0), 9, 0.2, 0.22)
    }
    /// A weathered stone with flat faces and moss where the rain stays.
    private static func boulder(_ m: Model, _ p: V, _ s: V, turn: Float, tip: Float, _ tone: Float, moss isMossy: Bool) {
        let k = Kit.tone(gray, tone)
        m.melt(0.06, rough: 0.018) {
            m.put(p, z: turn, y: tip, x: tip * 0.7) { m.box(.zero, s, k, r: 0.09, taper: -0.5); m.put(.zero, z: 40, y: 12) { m.box(V(0, 0, -s.z * 0.1), s * V(0.88, 0.88, 0.84), k, r: 0.08) } }
            if isMossy { m.ball(p + V(-0.04, 0.02, s.z * 0.84), V(s.x * 0.72, s.y * 0.62, s.z * 0.28), moss) }
        }
    }
    private static func rock(_ m: Model, _ n: Int) {
        m.luck = Luck(80 + n)
        if n == 0 {
            boulder(m, V(0, 0, 0.24), V(0.42, 0.36, 0.42), turn: 20, tip: 8, 1, moss: true); boulder(m, V(0.34, 0.42, 0.1), V(0.22, 0.19, 0.2), turn: 55, tip: -8, 0.92, moss: false); boulder(m, V(-0.28, 0.5, 0.05), V(0.14, 0.12, 0.12), turn: 10, tip: 5, 1.05, moss: false)
        } else {
            boulder(m, V(0.1, -0.12, 0.3), V(0.3, 0.3, 0.5), turn: 50, tip: 10, 0.96, moss: false); boulder(m, V(-0.26, 0.34, 0.16), V(0.34, 0.27, 0.28), turn: 15, tip: -6, 1.04, moss: true); boulder(m, V(0.5, 0.24, 0.06), V(0.16, 0.14, 0.14), turn: 70, tip: 4, 0.9, moss: false)
        }
        for c in [V(0.1, 0.62, 0), V(0.62, 0.05, 0), V(-0.42, 0.3, 0)] { blades(m, c, 8, 0.14, 0.2) }
    }
    /// Stones in the low bank round the field; they lie along x on the screen.
    private static func bank(_ m: Model, _ n: Int) {
        m.luck = Luck(100 + n)
        let sets: [[(Float, Float, Float)]] = [[(-0.62, 0.02, 0.2), (-0.16, -0.05, 0.28), (0.34, 0.06, 0.22), (0.7, 0, 0.13)], [(-0.4, 0, 0.27), (0.12, 0.08, 0.18), (0.5, -0.02, 0.25)], [(-0.7, 0.03, 0.14), (-0.34, 0, 0.21), (0.16, 0, 0.3), (0.2, 0.34, 0.11)], [(-0.24, 0, 0.19), (0.16, 0.05, 0.24)]]
        for (i, (u, v, r)) in sets[n].enumerated() {
            // u: right on the screen, v: towards the viewer
            let p = V(0.707, -0.707, 0) * u + V(0.707, 0.707, 0) * v
            boulder(m, p + V(0, 0, r * 0.38), V(r, r * 0.82, r * 0.78), turn: m.luck.any(0, 90), tip: m.luck.any(-9, 9), m.luck.any(0.88, 1.08), moss: (i + n) % 3 == 0)
            if i % 2 == 0 { blades(m, p + V(0.707, 0.707, 0) * (r * 0.95) + V(0.1, -0.1, 0), 8, 0.13, 0.19) }
        }
    }
    private static func tuft(_ m: Model) { m.luck = Luck(7); blades(m, .zero, 24, 0.24, 0.32) }
    private static func flower(_ m: Model, _ n: Int) {
        m.luck = Luck(120 + n)
        blades(m, .zero, 16, 0.32, 0.17)
        let petals = n == 0 ? [rgb(0xFFFDF2), rgb(0xFFF1A8)] : [rgb(0xF07A9C), rgb(0xB98AF0)]
        for (i, p) in [V(-0.22, 0.14, 0.26), V(0.06, -0.16, 0.34), V(0.2, 0.16, 0.24), V(-0.04, 0.3, 0.2), V(-0.2, -0.16, 0.3)].enumerated() {
            m.rod(V(p.x * 0.7, p.y * 0.7, 0), p, 0.013, nil, Kit.grass)
            m.put(p, z: 45, y: 32) {
                for k in 0..<5 { let a = Float(k) * 1.2566; m.ball(V(cos(a), sin(a), 0.1) * 0.06, V(0.05, 0.05, 0.022), Mat(color: petals[i % 2], stuff: .plain, shine: 0.05)) }
                m.ball(V(0, 0, 0.02), V(0.036, 0.036, 0.03), Mat(color: rgb(0xF5A623), stuff: .plain))
            }
        }
    }
    private static func bush(_ m: Model) {
        m.luck = Luck(140)
        crown(m, [(V(0, 0, 0.36), 0.46), (V(0.44, -0.3, 0.26), 0.34), (V(-0.34, 0.4, 0.26), 0.36), (V(0.36, 0.3, 0.18), 0.28)], low: rgb(0x256324), high: rgb(0x7FB834), leaf: 0.12, flat: 0.86)
        for p in [V(0.3, 0.16, 0.66), V(0.02, 0.44, 0.5), V(0.62, -0.1, 0.44), V(-0.06, 0.64, 0.36), V(0.52, 0.42, 0.34), V(0.36, -0.1, 0.72)] { m.ball(p, 0.045, Mat(color: rgb(0xE2452F), stuff: .plain, shine: 0.6)) }
        blades(m, V(0.3, 0.55, 0), 9, 0.2, 0.16)
    }
    /// The cut end of a trunk with its rings, lying across z.
    private static func cutEnd(_ m: Model, _ r: Float) { for k in 0..<4 { let q = r * (1 - Float(k) * 0.24); m.lathe(V(0, 0, Float(k) * 0.004), [SIMD2(0, 0), SIMD2(q, 0), SIMD2(q, 0.02), SIMD2(0, 0.02)], Mat(color: k % 2 == 0 ? rgb(0xE3B678) : rgb(0xC98F50), stuff: .plain, shine: 0.03), r: 0.008) } }
    private static func stump(_ m: Model) {
        m.luck = Luck(160)
        m.melt(0.1, rough: 0.02) { m.rod(V(0, 0, 0), V(0, 0, 0.18), 0.3, 0.25, bark); for k in 0..<6 { let a = Float(k) * 1.05 + 0.2; m.rod(V(0, 0, 0.14), V(cos(a) * 0.46, sin(a) * 0.46, -0.02), 0.11, 0.05, bark) }; m.box(V(0, 0, 0.62), V(0.5, 0.5, 0.26), bark, cut: true) }
        m.put(V(0, 0, 0.355), y: 2) { cutEnd(m, 0.2) }
        m.ball(V(-0.16, 0.24, 0.2), V(0.15, 0.1, 0.12), moss, rough: 0.03)
        for (x, y, r) in [(0.42, 0.3, 0.085), (0.52, 0.14, 0.06), (0.3, 0.44, 0.055)] as [(Float, Float, Float)] { m.rod(V(x, y, 0), V(x, y, r * 1.5), r * 0.36, nil, pale); m.ball(V(x, y, r * 1.6), V(r, r, r * 0.62), Mat(color: rgb(0xD8532E), stuff: .plain, shine: 0.4)) }
        blades(m, V(-0.3, 0.42, 0), 9, 0.18, 0.2); blades(m, V(0.45, -0.25, 0), 7, 0.15, 0.2)
    }
    private static func log(_ m: Model) {
        m.luck = Luck(180)
        let a = V(-0.72, 0.28, 0.2), b = V(0.66, 0.5, 0.18), d = simd_normalize(b - a)
        m.melt(0.05, rough: 0.02) { m.rod(a, b, 0.21, 0.185, bark); m.rod(simd_mix(a, b, V(repeating: 0.4)), simd_mix(a, b, V(repeating: 0.46)) + V(0, 0.12, 0.34), 0.06, 0.045, bark); m.put(b + d * 0.2, z: atan2(d.y, d.x) * 180 / .pi) { m.box(.zero, V(0.2, 0.4, 0.4), bark, cut: true) } }
        m.put(b + d * 0.004, z: atan2(d.y, d.x) * 180 / .pi, y: 90) { cutEnd(m, 0.16) }
        m.melt(0.08, rough: 0.03) { for (f, r) in [(0.16, 0.13), (0.28, 0.16), (0.62, 0.13), (0.72, 0.1)] as [(Float, Float)] { m.ball(simd_mix(a, b, V(repeating: f)) + V(-0.02, 0.02, 0.15), V(r * 1.3, r, 0.08), moss) } }
        blades(m, V(-0.4, 0.62, 0), 10, 0.18, 0.2); blades(m, V(0.3, 0.74, 0), 9, 0.16, 0.18)
    }
}
