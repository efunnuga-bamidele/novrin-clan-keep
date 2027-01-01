import CoreGraphics
import Foundation
import simd

/// What grows on the five lands. Everything stands on a point; the names begin with the land.
enum Lands {
    static var all: [Look] { vale + shore + moor + cliffs + fells }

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
    static let moss = Mat(color: rgb(0x86A83A), stuff: .leaf, shine: 0.02), bark = Mat(color: rgb(0x7E5232), stuff: .wood, shine: 0.03), pale = Mat(color: rgb(0xEFE8D8), stuff: .cloth, shine: 0.08), gray = Mat(color: rgb(0x8B8375), stuff: .stone, shine: 0.06)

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
                m.put(p, z: a * 180 / .pi + m.luck.any(-22, 22), y: acos(z) * 180 / .pi - 24) { m.ball(.zero, V(q, q * 0.8, q * 0.42), Mat(color: simd_mix(low, high, V(repeating: t)), stuff: .leaf, shine: 0), rough: leaf * 0.12) }
            }
        }
    }
    private static func blades(_ m: Model, _ c: V, _ n: Int, _ wide: Float, _ high: Float, _ low: V = rgb(0x5E9A2C), _ top: V = rgb(0xA9CF4A)) {
        for _ in 0..<n {
            let a = m.luck.any(0, 2 * .pi), r = m.luck.any(0.1, 1) * wide, d = V(cos(a), sin(a), 0), h = high * m.luck.any(0.55, 1.1), k = Mat(color: simd_mix(low, top, V(repeating: m.luck.next())), stuff: .plain, shine: 0.05), b = c + d * r * 0.45, t = c + d * r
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
        crown(m, shapes[n], low: rgb(0x1E5A22), high: rgb(0x6CAA2C), leaf: 0.135)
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
        crown(m, shapes[n], low: rgb(0x467F26), high: rgb(0x9AC038), leaf: 0.115, flat: 1)
        blades(m, V(0.1, 0.15, 0), 9, 0.2, 0.22)
    }
    /// A weathered stone with flat faces and moss where the rain stays.
    private static func boulder(_ m: Model, _ p: V, _ s: V, turn: Float, tip: Float, _ tone: Float, moss isMossy: Bool, of stone: Mat = gray, cap: Mat = moss) {
        let k = Kit.tone(stone, tone)
        m.melt(0.06, rough: 0.018) {
            m.put(p, z: turn, y: tip, x: tip * 0.7) { m.box(.zero, s, k, r: 0.09, taper: -0.5); m.put(.zero, z: 40, y: 12) { m.box(V(0, 0, -s.z * 0.1), s * V(0.88, 0.88, 0.84), k, r: 0.08) } }
            if isMossy { m.ball(p + V(-0.04, 0.02, s.z * 0.84), V(s.x * 0.72, s.y * 0.62, s.z * 0.28), cap) }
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
        crown(m, [(V(0, 0, 0.36), 0.46), (V(0.44, -0.3, 0.26), 0.34), (V(-0.34, 0.4, 0.26), 0.36), (V(0.36, 0.3, 0.18), 0.28)], low: rgb(0x256324), high: rgb(0x64A02C), leaf: 0.12, flat: 0.86)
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


// MARK: The shore

extension Lands {
    private static func tint(_ h: UInt32, _ s: Stuff = .plain, _ shine: Float = 0.06) -> Mat { Mat(color: rgb(h), stuff: s, shine: shine) }
    private static let marram = (rgb(0x8FA04A), rgb(0xD9D58A)), bleached = tint(0xA58E70, .wood, 0.08), sandstone = tint(0xD9A468, .stone, 0.05)
    private static var shore: [Look] {
        (0..<3).map { n in look("shore.palm\(n)", -90...190, -44...170) { palm($0, n) } } + (0..<3).map { n in look("shore.pine\(n)", -60...190, -44...140) { pine($0, n) } }
            + (0..<2).map { n in look("shore.bush\(n)", -50...84, -32...60) { buckthorn($0, n) } } + (0..<2).map { n in look("shore.rock\(n)", -62...90, -40...76) { ledge($0, n) } }
            + (0..<2).map { n in look("shore.pebble\(n)", -40...56, -26...32) { pebbles($0, n) } } + (0..<4).map { n in look("shore.bank\(n)", -56...74, -32...44) { strand($0, n) } }
            + (0..<2).map { n in look("shore.shell\(n)", -22...28, -16...20) { shell($0, n) } } + (0..<2).map { n in look("shore.flower\(n)", -26...34, -18...28) { thrift($0, n) } }
            + (0..<2).map { n in look("shore.reed\(n)", -36...70, -24...84) { reeds($0, n) } } + (0..<2).map { n in look("shore.tuft\(n)", -30...44, -20...40) { seaGrass($0, n) } }
            + [look("shore.drift0", -62...80, -40...54, drift), look("shore.boat0", -80...110, -56...66, boat), look("shore.rack0", -80...130, -56...100, rack), look("shore.wreck0", -90...130, -62...92, wreck)]
    }
    /// A long leaf from one point to another.
    private static func leaf(_ m: Model, _ a: V, _ b: V, _ wide: Float, _ thick: Float, _ k: Mat, roll: Float = 0) {
        let d = b - a, l = simd_length(d)
        m.put((a + b) / 2, z: atan2(d.y, d.x) * 180 / .pi, y: -asin(max(-1, min(1, d.z / l))) * 180 / .pi, x: roll) { m.ball(.zero, V(l * 0.54, wide, thick), k) }
    }
    private static func seaGrass(_ m: Model, _ n: Int) {
        m.luck = Luck(210 + n)
        blades(m, .zero, n == 0 ? 26 : 18, 0.3, n == 0 ? 0.48 : 0.34, marram.0, marram.1)
        if n == 1 { blades(m, V(0.3, 0.1, 0), 12, 0.2, 0.3, marram.0, marram.1) }
    }
    private static func palm(_ m: Model, _ n: Int) {
        m.luck = Luck(220 + n)
        let stems: [[(V, V, Float)]] = [[(.zero, V(0.75, -0.55, 0), 2.5)], [(.zero, V(-0.5, 0.75, 0), 2.1), (V(0.14, -0.1, 0), V(0.75, -0.5, 0), 1.6)], [(.zero, V(0.2, 0.3, 0), 1.5)]]
        for (i, (foot, lean, high)) in stems[n].enumerated() {
            func at(_ t: Float) -> V { foot + lean * t * t + V(0, 0, high * t) }
            let steps = Int(high * 5)
            for k in 0..<steps { let t = Float(k) / Float(steps), r = 0.15 - t * 0.05; m.rod(at(t), at(t + 1 / Float(steps)), r * 0.9, r * 1.16, tint(k % 2 == 0 ? 0xB98A58 : 0xA37345, .wood, 0.05)) }
            m.melt(0.08) { m.ball(foot + V(0, 0, 0.04), V(0.25, 0.25, 0.13), tint(0x8A6038, .wood)) }
            let top = at(1), size: Float = [0.98, 0.82, 1.05][n] * (i == 0 ? 1 : 0.9)
            for k in 0..<3 { let a = Float(k) * 2.1 + 0.7; m.ball(top + V(cos(a) * 0.13, sin(a) * 0.13, -0.08), 0.105, tint(0x8A5228, .wood, 0.3)) }
            // Two rings of leaves: the lower hang, the upper stand up
            for k in 0..<13 {
                let isUp = k >= 8, a = Float(isUp ? k - 8 : k) * 2 * .pi / (isUp ? 5 : 8) + m.luck.any(-0.14, 0.14) + Float(i), l = size * (isUp ? 0.8 : 1) * m.luck.any(0.92, 1.08), out = V(cos(a), sin(a), 0), side = V(-sin(a), cos(a), 0)
                func rib(_ t: Float) -> V { top + out * l * t * (1 - 0.12 * t) + V(0, 0, (isUp ? 0.75 : 0.42) * t - (isUp ? 0.95 : 1.12) * t * t) * size }
                let low = rgb(0x2B7E3A), high = rgb(0x9CCB3E), warm = simd_mix(low, high, V(repeating: min(1, (isUp ? 0.6 : 0.2) + 0.35 * max(0, simd_dot(out, Light.sun)) + m.luck.any(0, 0.15))))
                for q in 0..<5 { let t = Float(q) / 5; m.rod(rib(t), rib(t + 0.2), 0.03 - t * 0.016, 0.027 - t * 0.016, tint(0xB9CC55)) }
                for q in 1..<9 { for s in [Float(-1), 1] {
                    let t = Float(q) / 9, p = rib(t), on = simd_normalize(rib(min(1, t + 0.1)) - rib(t - 0.1)), w = l * 0.36 * sin(.pi * (0.16 + t * 0.78))
                    leaf(m, p, p + on * w * 0.62 + side * s * w * 0.82 - V(0, 0, w * 0.3), 0.05 * size, 0.017, Mat(color: warm * m.luck.any(0.9, 1.1), stuff: .plain, shine: 0.16), roll: s * 16)
                } }
                leaf(m, rib(0.92), rib(1.1), 0.05 * size, 0.017, Mat(color: warm, stuff: .plain, shine: 0.16))
            }
        }
        blades(m, V(0.24, 0.2, 0), 10, 0.22, 0.28, marram.0, marram.1)
    }
    /// A pine that the wind has bent, with flat cushions of needles.
    private static func pine(_ m: Model, _ n: Int) {
        m.luck = Luck(240 + n)
        let wood = tint(0x8A5A3C, .wood, 0.03)
        let bends: [[V]] = [[.zero, V(0.02, -0.02, 0.6), V(0.24, -0.2, 1.1), V(0.62, -0.5, 1.5), V(1.0, -0.8, 1.75)], [.zero, V(-0.1, 0.08, 0.55), V(0.06, -0.06, 1.1), V(0.32, -0.28, 1.65), V(0.7, -0.6, 2.1)], [.zero, V(0.16, -0.12, 0.35), V(0.5, -0.4, 0.62), V(0.9, -0.74, 0.86), V(1.2, -1.0, 1.0)]]
        let b = bends[n], twigs: [[(Int, V)]] = [[(2, V(-0.3, 0.3, 1.55)), (3, V(0.45, 0.1, 1.9))], [(1, V(0.5, -0.3, 1.1)), (2, V(-0.35, 0.34, 1.6)), (3, V(0.2, 0.1, 2.2))], [(2, V(0.3, 0.2, 1.0))]]
        m.melt(0.08, rough: 0.02) {
            for k in 0..<4 { m.rod(b[k], b[k + 1], 0.16 - Float(k) * 0.028, 0.135 - Float(k) * 0.028, wood) }
            for k in 0..<4 { let a = Float(k) * 1.57 + 0.5; m.rod(V(0, 0, 0.14), V(cos(a) * 0.32, sin(a) * 0.32, -0.03), 0.09, 0.04, wood) }
            for (k, to) in twigs[n] { m.rod(b[k], to, 0.07, 0.04, wood) }
        }
        let caps: [[(V, Float)]] = [[(V(1.0, -0.8, 1.9), 0.6), (V(0.45, -0.3, 2.1), 0.56), (V(-0.28, 0.3, 1.72), 0.48), (V(0.7, -0.25, 1.6), 0.4)], [(V(0.72, -0.6, 2.3), 0.56), (V(0.15, 0.06, 2.45), 0.52), (V(-0.36, 0.36, 1.78), 0.46), (V(0.56, -0.36, 1.26), 0.42)], [(V(1.2, -1.0, 1.16), 0.52), (V(0.66, -0.4, 1.3), 0.56), (V(0.24, 0.22, 1.12), 0.42)]]
        crown(m, caps[n], low: rgb(0x1D5A4A), high: rgb(0x7DAE4A), leaf: 0.115, flat: 0.5)
        blades(m, V(0.1, 0.28, 0), 10, 0.22, 0.26, marram.0, marram.1)
    }
    private static func buckthorn(_ m: Model, _ n: Int) {
        m.luck = Luck(260 + n)
        let lobes: [(V, Float)] = ([[(V(0, 0, 0.36), 0.44), (V(0.44, -0.34, 0.26), 0.33), (V(-0.36, 0.38, 0.24), 0.34), (V(0.3, 0.34, 0.18), 0.27)], [(V(0.1, -0.1, 0.3), 0.38), (V(-0.34, 0.3, 0.28), 0.38), (V(0.16, 0.36, 0.16), 0.25)]] as [[(V, Float)]])[n]
        crown(m, lobes, low: rgb(0x4C7C58), high: rgb(0xB4C886), leaf: 0.105, flat: 0.84)
        for (c, r) in lobes { for _ in 0..<7 { let a = m.luck.any(-0.5, 2.1), z = m.luck.any(0.15, 0.85), s = (1 - z * z).squareRoot(); m.ball(c + V(s * cos(a), s * sin(a), z * 0.84) * r * 1.2, 0.042, tint(0xF58A1F, .plain, 0.6)) } }
        blades(m, V(0.3, 0.5, 0), 10, 0.22, 0.24, marram.0, marram.1)
    }
    /// Sandstone in layers, each worn back by the sea.
    private static func ledge(_ m: Model, _ n: Int) {
        m.luck = Luck(270 + n)
        func pile(_ p: V, _ wide: Float, _ layers: Int, _ turn: Float) {
            var z: Float = -0.04
            for k in 0..<layers {
                let h = m.luck.any(0.085, 0.14), w = wide * (1 - Float(k) * 0.13) * m.luck.any(0.9, 1.06), c = [0xE2B071, 0xCB8450, 0xEFC98E, 0xD79A60][k % 4] as UInt32
                m.put(p + V(m.luck.any(-0.05, 0.05), m.luck.any(-0.05, 0.05), z + h), z: turn + m.luck.any(-9, 9), y: 3) { m.melt(0.03, rough: 0.022) { m.box(.zero, V(w, w * 0.78, h), tint(c, .stone, 0.06), r: 0.07); m.put(.zero, z: 42) { m.box(.zero, V(w * 0.84, w * 0.8, h * 0.96), tint(c, .stone, 0.06), r: 0.07) } } }
                z += h * 1.86
            }
        }
        if n == 0 { pile(V(-0.05, -0.1, 0), 0.52, 4, 20); pile(V(0.52, 0.4, 0), 0.28, 2, 50); pile(V(-0.46, 0.5, 0), 0.2, 1, 10) } else { pile(V(0.1, -0.2, 0), 0.38, 5, 40); pile(V(-0.3, 0.34, 0), 0.4, 3, 12); pile(V(0.56, 0.16, 0), 0.2, 1, 30) }
        blades(m, V(0.14, 0.66, 0), 10, 0.18, 0.28, marram.0, marram.1)
    }
    private static let pebbleTones: [UInt32] = [0xC9C3B4, 0x8C9AA3, 0xE9DCC2, 0xB97F5E, 0xA9ADA6, 0xF2ECDC]
    private static func pebble(_ m: Model, _ p: V, _ r: Float, _ k: Int) { m.put(p + V(0, 0, r * 0.36), z: m.luck.any(0, 180), y: m.luck.any(-8, 8)) { m.ball(.zero, V(r, r * m.luck.any(0.72, 0.9), r * m.luck.any(0.56, 0.7)), tint(pebbleTones[k % 6], .plain, 0.32)) } }
    private static func pebbles(_ m: Model, _ n: Int) {
        m.luck = Luck(280 + n)
        for (i, (x, y, r)) in ([(0, 0, 0.27), (0.38, 0.1, 0.18), (-0.3, 0.26, 0.2), (0.1, 0.4, 0.14), (-0.1, -0.34, 0.13), (0.42, -0.24, 0.1), (-0.42, -0.04, 0.09), (0.36, 0.4, 0.08)] as [(Float, Float, Float)]).enumerated() where n == 0 || i != 0 { pebble(m, V(x, y, 0), r, i * (n + 1) + n) }
    }
    /// What lies along the edge of the field: sandstone and round pebbles.
    private static func strand(_ m: Model, _ n: Int) {
        m.luck = Luck(290 + n)
        let sets: [[(Float, Float, Float, Bool)]] = [[(-0.6, 0.02, 0.2, false), (-0.16, -0.05, 0.28, true), (0.32, 0.06, 0.2, false), (0.62, 0, 0.12, false), (0.1, 0.34, 0.1, false)], [(-0.4, 0, 0.26, true), (0.1, 0.08, 0.17, false), (0.46, -0.02, 0.24, true), (-0.06, 0.3, 0.09, false)], [(-0.66, 0.03, 0.14, false), (-0.32, 0, 0.2, false), (0.16, 0, 0.29, true), (0.24, 0.36, 0.11, false)], [(-0.24, 0, 0.18, false), (0.16, 0.05, 0.22, false), (0.44, 0.1, 0.1, false)]]
        for (i, (u, v, r, isStone)) in sets[n].enumerated() {
            let p = V(0.707, -0.707, 0) * u + V(0.707, 0.707, 0) * v
            if isStone { boulder(m, p + V(0, 0, r * 0.34), V(r, r * 0.84, r * 0.68), turn: m.luck.any(0, 90), tip: m.luck.any(-7, 7), m.luck.any(0.94, 1.12), moss: false, of: sandstone) } else { pebble(m, p, r, i + n * 2) }
            if i % 2 == 0 { blades(m, p + V(0.707, 0.707, 0) * r + V(0.1, -0.1, 0), 9, 0.15, 0.27, marram.0, marram.1) }
        }
    }
    private static func star(_ m: Model, _ p: V, _ r: Float, _ k: UInt32) { m.melt(0.05) { for i in 0..<5 { let a = Float(i) * 1.2566 + 0.3; m.rod(p + V(0, 0, 0.035), p + V(cos(a) * r, sin(a) * r, 0.015), 0.055, 0.022, tint(k, .stone, 0.2)) } } }
    private static func shell(_ m: Model, _ n: Int) {
        m.luck = Luck(300 + n)
        if n == 0 {
            m.put(V(-0.06, 0.02, 0.05), z: 45, y: 24) { m.melt(0.02) { for k in 0..<7 { let a = (Float(k) - 3) * 0.32; m.put(V(0, sin(a) * 0.1, 0), z: a * 57) { m.ball(V(0.12, 0, 0), V(0.14, 0.04, 0.045), tint(k % 2 == 0 ? 0xFBE3D0 : 0xF0A98C, .plain, 0.4)) } } } }
            star(m, V(0.3, -0.16, 0), 0.18, 0xEE7A3C); pebble(m, V(-0.3, -0.16, 0), 0.06, 2)
        } else {
            for k in 0..<5 { let t = Float(k) / 5; m.ball(V(-0.1 + t * 0.3, 0.06 - t * 0.2, 0.09 - t * 0.05), V(0.11, 0.11, 0.1) * (1 - t * 0.72), tint(k % 2 == 0 ? 0xFFF3E0 : 0xE0A070, .plain, 0.45)) }
            star(m, V(-0.26, 0.28, 0), 0.13, 0xD8587A); pebble(m, V(0.28, 0.2, 0), 0.07, 1); pebble(m, V(0.2, 0.3, 0), 0.045, 4)
        }
    }
    private static func thrift(_ m: Model, _ n: Int) {
        m.luck = Luck(310 + n)
        blades(m, .zero, 22, 0.28, 0.16, rgb(0x6F9A48), rgb(0xB9CB72))
        for p in [V(-0.22, 0.14, 0.26), V(0.06, -0.16, 0.36), V(0.2, 0.16, 0.25), V(-0.04, 0.3, 0.22), V(-0.2, -0.16, 0.31), V(0.02, 0.05, 0.4)] {
            m.rod(V(p.x * 0.6, p.y * 0.6, 0), p, 0.014, nil, tint(0x8FA650))
            let k = n == 0 ? simd_mix(rgb(0xE8639A), rgb(0xFFB3CE), V(repeating: m.luck.next())) : simd_mix(rgb(0xF2C22E), rgb(0xFFF0A0), V(repeating: m.luck.next()))
            for i in 0..<7 { let a = Float(i) * 1.047; m.ball(p + (i == 6 ? V(0, 0, 0.035) : V(cos(a) * 0.045, sin(a) * 0.045, 0)), 0.036, Mat(color: k, stuff: .plain, shine: 0.08)) }
        }
    }
    private static func reeds(_ m: Model, _ n: Int) {
        m.luck = Luck(320 + n)
        for i in 0..<16 {
            let a = m.luck.any(0, 2 * .pi), r = m.luck.any(0.04, 0.42), f = V(cos(a) * r, sin(a) * r, 0), h = m.luck.any(0.9, 1.55), t = f * 1.5 + V(0.1, -0.08, h), k = simd_mix(rgb(0x5C8A3A), rgb(0xB9C25A), V(repeating: m.luck.next()))
            m.rod(f, t, 0.024, 0.016, Mat(color: k, stuff: .plain))
            if i % 3 == n % 3 { m.rod(t - V(0, 0, 0.2), t + V(0, 0, 0.06), 0.056, nil, tint(0x80502C, .cloth)); m.rod(t, t + V(0, 0, 0.18), 0.014, 0.006, tint(0xD8C27A)) } else { let b = V(cos(a + 0.6), sin(a + 0.6), 0); leaf(m, f + V(0, 0, h * 0.25), f + b * 0.36 + V(0, 0, h * 0.72), 0.03, 0.01, Mat(color: k * 1.08, stuff: .plain)) }
        }
    }
    private static func drift(_ m: Model) {
        m.luck = Luck(330)
        m.melt(0.06, rough: 0.018) {
            m.rod(V(-0.78, 0.4, 0.12), V(0.05, 0.1, 0.17), 0.1, 0.15, bleached); m.rod(V(0.05, 0.1, 0.17), V(0.72, -0.28, 0.2), 0.15, 0.17, bleached)
            m.rod(V(-0.1, 0.16, 0.2), V(-0.3, -0.02, 0.62), 0.075, 0.035, bleached); m.rod(V(-0.26, 0.02, 0.5), V(-0.1, -0.16, 0.76), 0.04, 0.02, bleached); m.rod(V(-0.45, 0.28, 0.14), V(-0.38, 0.62, 0.24), 0.055, 0.025, bleached)
            for k in 0..<5 { let a = Float(k) * 1.25; m.rod(V(0.68, -0.26, 0.2), V(0.92 + cos(a) * 0.06, -0.38 + sin(a) * 0.3, 0.24 + cos(a) * 0.26), 0.07, 0.025, bleached) }
        }
        pebble(m, V(0.2, 0.44, 0), 0.1, 0); pebble(m, V(0.4, 0.36, 0), 0.07, 3); blades(m, V(-0.1, 0.5, 0), 10, 0.18, 0.26, marram.0, marram.1)
    }
    /// A boat drawn up on the sand, its keel to the sky.
    private static func boat(_ m: Model) {
        m.luck = Luck(340)
        m.put(V(0, 0, 0), z: -24, x: 7) {
            // Planks that overlap, each ring a little smaller
            for k in 0..<6 {
                let t = Float(k) / 6, l = 1.32 - t * 0.2, w = 0.54 * (1 - t * t).squareRoot() * (1 - t * 0.16), c: UInt32 = k == 0 ? 0xE9A32C : k == 1 ? 0xFFF4DC : 0x3E8FC4
                // Both ends run to a point
                m.melt(0.02) { for s in [Float(-1), 1] { m.ball(V(0, 0, 0.08 + t * 0.52), V(l, w, 0.075), tint(c, .wood, 0.3)); m.rod(V(s * l * 0.7, 0, 0.08 + t * 0.52), V(s * l * 1.02, 0, 0.08 + t * 0.52), w * 0.34, 0.05, tint(c, .wood, 0.3)) } }
            }
            m.melt(0.03) { m.rod(V(-1.06, 0, 0.56), V(1.06, 0, 0.56), 0.05, nil, Kit.pale); m.rod(V(1.06, 0, 0.56), V(1.34, 0, 0.08), 0.05, nil, Kit.pale); m.rod(V(-1.06, 0, 0.56), V(-1.34, 0, 0.08), 0.05, nil, Kit.pale) }
        }
        // Its oars lean on it
        for (a, b) in [(V(0.1, 0.96, 0.03), V(0.5, 0.1, 0.72)), (V(0.5, 0.86, 0.03), V(0.66, -0.06, 0.66))] { m.rod(a, b, 0.032, nil, Kit.pale); leaf(m, a + (b - a) * 0.02, a + (b - a) * 0.34, 0.085, 0.025, tint(0xE9A32C, .wood, 0.25)) }
        pebble(m, V(-0.7, 0.9, 0), 0.1, 2); pebble(m, V(-0.54, 1.02, 0), 0.07, 1); blades(m, V(-1.0, 0.62, 0), 12, 0.2, 0.3, marram.0, marram.1)
    }
    /// A net hung up to dry, with its floats and a lantern.
    private static func rack(_ m: Model) {
        m.luck = Luck(350)
        let a = V(-0.9, 0.7, 0), b = V(0.9, -0.7, 0), along = simd_normalize(b - a), out = V(along.y, -along.x, 0) * -1
        for p in [a, b] { m.rod(p + out * 0.3, p - out * 0.06 + V(0, 0, 1.5), 0.06, 0.05, Kit.wood); m.rod(p - out * 0.3, p + out * 0.06 + V(0, 0, 1.5), 0.06, 0.05, Kit.wood); m.ball(p + V(0, 0, 1.3), 0.085, Kit.rope) }
        m.rod(a - along * 0.2 + V(0, 0, 1.36), b + along * 0.2 + V(0, 0, 1.36), 0.055, nil, Kit.pale)
        func net(_ u: Float, _ v: Float) -> V { a + (b - a) * (0.07 + u * 0.86) + out * (0.06 + 0.16 * v * v + 0.05 * sin(u * 9)) + V(0, 0, 1.36 - v * (0.86 + 0.2 * sin(u * .pi))) }
        let twine = tint(0xEBDDB8, .cloth)
        for i in 0...11 { for j in 0..<6 { let u = Float(i) / 11, v = Float(j) / 6; m.rod(net(u, v), net(u, v + 1 / 6), 0.013, nil, twine); if i < 11 { m.rod(net(u, v + 1 / 6), net(u + 1 / 11, v + 1 / 6), 0.013, nil, twine) } } }
        for i in 0..<6 { m.ball(net((Float(i) + 0.5) / 6, 1.02), 0.085, tint(i % 2 == 0 ? 0xF07A2A : 0xFFF4DC, .plain, 0.5)) }
        Kit.lantern(m, b + along * 0.14 + V(0, 0, 1.1), 1)
        blades(m, a + out * 0.4, 10, 0.2, 0.3, marram.0, marram.1); pebble(m, b + out * 0.4, 0.1, 0)
    }
    /// The ribs of an old ship in the sand.
    private static func wreck(_ m: Model) {
        m.luck = Luck(360)
        let old = tint(0x93765A, .wood, 0.05), a = V(-1.2, 0.85, 0.04), b = V(1.1, -0.8, 0.1), along = simd_normalize(b - a), side = V(-along.y, along.x, 0)
        m.melt(0.04, rough: 0.02) { m.rod(a, b, 0.1, 0.09, old); m.rod(b, b + along * 0.34 + V(0, 0, 0.55), 0.1, 0.085, old); m.rod(b + along * 0.34 + V(0, 0, 0.55), b + along * 0.42 + V(0, 0, 1.3), 0.085, 0.07, old) }
        for k in 0..<6 { for s in [Float(-1), 1] {
            let t = 0.1 + Float(k) * 0.15, c = a + (b - a) * t, w = 0.5 * sin(.pi * (0.2 + t * 0.62)), h = (s > 0 ? 0.9 : 0.66) * m.luck.any(0.6, 1.15)
            m.melt(0.03, rough: 0.016) { m.rod(c, c + side * s * w * 0.8 + V(0, 0, 0.16), 0.065, nil, old); m.rod(c + side * s * w * 0.8 + V(0, 0, 0.16), c + side * s * w * 1.08 + V(0, 0, h), 0.065, 0.045, old) }
        } }
        // One plank still holds
        m.rod(a + (b - a) * 0.36 - side * 0.48 + V(0, 0, 0.42), a + (b - a) * 0.88 - side * 0.4 + V(0, 0, 0.44), 0.05, nil, Kit.tone(old, 1.15))
        m.ball(a + (b - a) * 0.3 + side * 0.1, V(0.5, 0.34, 0.1), tint(0xE8CF98, .earth, 0)); for p in [V(0.3, 0.7, 0), V(0.5, 0.55, 0), V(-0.7, 1.0, 0)] { pebble(m, p, 0.09, Int(p.x * 10 + 10)) }
    }
}

// MARK: The moor

extension Lands {
    private static let mist = (rgb(0x9A9A52), rgb(0xE0D9A0)), lichen = tint(0x9A9A48, .leaf, 0.02), granite = tint(0x686B78, .stone, 0.06), turf = tint(0x5A3E30, .earth, 0), bare = tint(0x75604F, .wood, 0.03)
    private static let violet = (rgb(0x5A2A70), rgb(0xB866BC)), rust = (rgb(0x7E3619), rgb(0xD8803A))
    private static var moor: [Look] {
        (0..<3).map { n in look("moor.thorn\(n)", -70...160, -44...136) { thorn($0, n) } } + (0..<2).map { n in look("moor.rowan\(n)", -62...140, -36...124) { rowan($0, n) } } + (0..<2).map { n in look("moor.fir\(n)", -50...140, -32...136) { mooredFir($0, n) } }
            + (0..<3).map { n in look("moor.heather\(n)", -50...76, -32...48) { heather($0, n) } } + (0..<3).map { n in look("moor.stone\(n)", -40...100, -28...92) { standing($0, n) } }
            + (0..<2).map { n in look("moor.rock\(n)", -50...76, -32...60) { tor($0, n) } } + (0..<4).map { n in look("moor.bank\(n)", -56...74, -32...44) { sods($0, n) } }
            + (0..<2).map { n in look("moor.reed\(n)", -36...70, -24...84) { reeds($0, n) } } + (0..<2).map { n in look("moor.tuft\(n)", -30...40, -20...32) { m in m.luck = Luck(410 + n); blades(m, .zero, 24 - n * 7, 0.27, 0.36 - Float(n) * 0.1, mist.0, mist.1) } }
            + (0..<2).map { n in look("moor.flower\(n)", -26...34, -18...28) { cotton($0, n) } }
            + [look("moor.log0", -66...86, -44...62, fallen), look("moor.dolmen0", -80...150, -56...90, dolmen), look("moor.peat0", -70...110, -50...76, peatStack), look("moor.post0", -40...90, -26...92, post)]
    }
    /// A bare tree, every branch crooked.
    private static func thorn(_ m: Model, _ n: Int) {
        m.luck = Luck([431, 447, 463][n])
        var ends: [V] = []
        func grow(_ p: V, _ d: V, _ r: Float, _ l: Float, _ depth: Int) {
            var p = p, d = d, r = r
            for _ in 0..<2 { let q = p + d * l * 0.5; m.rod(p, q, r, r * 0.84, bare); p = q; r *= 0.84; d = simd_normalize(d + V(m.luck.any(-0.5, 0.5), m.luck.any(-0.5, 0.5), m.luck.any(-0.16, 0.24))) }
            guard depth > 0 else { ends.append(p); return }
            let a = m.luck.any(0, 6.28), count = depth == 3 ? 3 : 2
            for k in 0..<count { let b = a + Float(k) * 2 * .pi / Float(count), e = simd_normalize(d * 0.75 + V(cos(b), sin(b), 0.28) * 0.85); grow(p, e, r * 0.72, l * 0.74, depth - 1) }
        }
        m.melt(0.05, rough: 0.018) {
            grow(.zero, simd_normalize([V(0.25, -0.2, 1), V(-0.25, 0.2, 1), V(0.5, -0.4, 1)][n]), [0.19, 0.17, 0.16][n], [1.0, 0.86, 0.76][n], 3)
            for k in 0..<5 { let a = Float(k) * 1.26 + 0.3; m.rod(V(0, 0, 0.14), V(cos(a) * 0.38, sin(a) * 0.38, -0.03), 0.09, 0.035, bare) }
        }
        // The last leaves of the year
        for (i, e) in ends.enumerated() where (i + n) % 3 != 0 { for _ in 0..<3 { let p = e + V(m.luck.any(-0.1, 0.1), m.luck.any(-0.1, 0.1), m.luck.any(-0.06, 0.08)); m.put(p, z: m.luck.any(0, 180), y: m.luck.any(-40, 40)) { m.ball(.zero, V(0.085, 0.055, 0.022), Mat(color: simd_mix(rust.0, rgb(0xF2A83C), V(repeating: m.luck.next())), stuff: .plain, shine: 0.1)) } } }
        m.ball(V(0.1, 0.09, 0.16), V(0.13, 0.13, 0.1), lichen, rough: 0.03)
        blades(m, V(0.3, 0.24, 0), 12, 0.24, 0.26, mist.0, mist.1)
    }
    private static func rowan(_ m: Model, _ n: Int) {
        m.luck = Luck(470 + n)
        m.melt(0.08, rough: 0.02) { m.rod(.zero, V(0.05, -0.04, 0.6), 0.13, 0.1, bare); m.rod(V(0.05, -0.04, 0.55), V(0.34, -0.26, 1.05), 0.08, 0.05, bare); m.rod(V(0.05, -0.04, 0.5), V(-0.26, 0.28, 1.0), 0.08, 0.05, bare); for k in 0..<4 { let a = Float(k) * 1.57 + 0.4; m.rod(V(0, 0, 0.12), V(cos(a) * 0.27, sin(a) * 0.27, -0.03), 0.07, 0.03, bare) } }
        let lobes: [(V, Float)] = ([[(V(0, 0, 1.5), 0.56), (V(0.46, -0.36, 1.24), 0.4), (V(-0.42, 0.44, 1.18), 0.42), (V(0.36, 0.34, 1.06), 0.36), (V(0.06, 0, 1.98), 0.36)], [(V(0.06, -0.04, 1.34), 0.52), (V(-0.4, 0.34, 1.3), 0.42), (V(0.48, -0.4, 1.34), 0.42), (V(0.26, 0.34, 1.02), 0.34)]] as [[(V, Float)]])[n]
        crown(m, lobes, low: rgb(0x96401C), high: n == 0 ? rgb(0xF0A03A) : rgb(0xE8743A), leaf: 0.115)
        for (c, r) in lobes { for _ in 0..<3 { let a = m.luck.any(-0.3, 1.9), z = m.luck.any(-0.2, 0.6), s = (1 - z * z).squareRoot(), p = c + V(s * cos(a), s * sin(a), z) * r * 1.2; for q in [V(0, 0, 0), V(0.05, -0.05, 0.01), V(0.02, 0.03, -0.06), V(-0.04, 0.05, 0)] { m.ball(p + q, 0.036, tint(0xD92B2B, .plain, 0.6)) } } }
        blades(m, V(0.2, 0.24, 0), 12, 0.24, 0.24, mist.0, mist.1)
    }
    /// A dark fir, its skirts drooping and a few of them gone.
    private static func mooredFir(_ m: Model, _ n: Int) {
        m.luck = Luck(480 + n)
        let lean = n == 0 ? V(0.06, -0.05, 0) : V(-0.05, 0.1, 0), high: Float = n == 0 ? 2.75 : 2.2
        m.rod(.zero, lean * high + V(0, 0, high), 0.12, 0.03, bare)
        for k in 0..<7 {
            let t = Float(k) / 7, z = high * (0.2 + t * 0.78), r = (0.74 - t * 0.6) * (n == 0 ? 1 : 0.92)
            for i in 0..<(13 - k) {
                let a = Float(i) * 2 * .pi / Float(13 - k) + Float(k) * 0.4 + m.luck.any(-0.1, 0.1), out = V(cos(a), sin(a), 0), l = r * m.luck.any(0.78, 1.14), from = lean * z + V(0, 0, z)
                let lit = min(1, max(0, 0.25 + 0.5 * simd_dot(out, Light.sun) + t * 0.35 + m.luck.any(-0.1, 0.1)))
                leaf(m, from + out * 0.02 + V(0, 0, 0.1), from + out * l - V(0, 0, l * 0.5), 0.14 * (1 - t * 0.5), 0.065, Mat(color: simd_mix(rgb(0x1F4A48), rgb(0x6E9A5C), V(repeating: lit)), stuff: .leaf, shine: 0))
            }
        }
        leaf(m, lean * high + V(0, 0, high * 0.94), lean * high + V(0, 0, high * 1.1), 0.05, 0.05, tint(0x6E9A5C, .leaf, 0))
        blades(m, V(0.2, 0.2, 0), 12, 0.24, 0.24, mist.0, mist.1)
    }
    private static func heath(_ m: Model, _ lobes: [(V, Float)], _ k: (V, V)) {
        crown(m, lobes, low: simd_mix(k.0, rgb(0x4A5A34), V(repeating: 0.35)), high: k.1, leaf: 0.085, flat: 0.7)
        // Spikes of bloom stand out of the cushions
        for (c, r) in lobes { for _ in 0..<12 { let a = m.luck.any(0, 6.28), z = m.luck.any(0.35, 1), s = (1 - z * z).squareRoot(), d = V(s * cos(a), s * sin(a), z * 0.7), p = c + d * r * 1.05; m.rod(p, p + d * 0.1 + V(0, 0, 0.1), 0.034, 0.014, Mat(color: simd_mix(k.1, V(1, 0.9, 1), V(repeating: m.luck.any(0, 0.2))), stuff: .plain, shine: 0.04)) } }
    }
    private static func heather(_ m: Model, _ n: Int) {
        m.luck = Luck(490 + n)
        let sets: [[(V, Float)]] = [[(V(0, 0, 0.16), 0.36), (V(0.4, -0.26, 0.1), 0.27), (V(-0.36, 0.34, 0.1), 0.28), (V(0.26, 0.34, 0.06), 0.22)], [(V(0.06, -0.1, 0.14), 0.33), (V(-0.3, 0.26, 0.12), 0.31), (V(0.34, 0.2, 0.05), 0.2)], [(V(0, 0, 0.12), 0.32), (V(0.4, -0.3, 0.08), 0.24), (V(-0.28, 0.34, 0.06), 0.22)]]
        heath(m, sets[n], n == 1 ? rust : n == 0 ? violet : (rgb(0x8A3A6A), rgb(0xD97AA8)))
        blades(m, V(0.3, 0.46, 0), 9, 0.2, 0.24, mist.0, mist.1)
    }
    private static func standing(_ m: Model, _ n: Int) {
        m.luck = Luck(500 + n)
        let (high, wide, tip) = ([(0.95, 0.27, 7), (0.72, 0.3, -9), (0.82, 0.22, 4)] as [(Float, Float, Float)])[n]
        m.put(V(0, 0, high * 0.86), z: 32, y: tip, x: tip * 0.6) {
            m.melt(0.07, rough: 0.022) { m.box(.zero, V(wide * 0.72, wide, high), granite, r: 0.11, taper: -0.34); m.put(V(0, 0, -high * 0.16), z: 34) { m.box(.zero, V(wide * 0.74, wide * 0.8, high * 0.8), granite, r: 0.1, taper: -0.3) } }
            // A ring cut into its face
            if n == 0 { m.put(V(wide * 0.82, 0, high * 0.18), y: 86) { m.ring(.zero, 0.13, 0.024, tint(0xD8D2BE, .stone)); m.ring(.zero, 0.055, 0.02, tint(0xD8D2BE, .stone)) } }
        }
        m.melt(0.05, rough: 0.03) { m.ball(V(0.16, 0.14, 0.1), V(0.24, 0.24, 0.12), lichen); m.ball(V(-0.04, 0.2, 0.06), V(0.22, 0.18, 0.1), lichen) }
        if n == 1 { boulder(m, V(0.5, 0.2, 0.06), V(0.17, 0.15, 0.13), turn: 20, tip: 5, 0.95, moss: false, of: granite) }
        heath(m, [(V(-0.34, 0.3, 0.05), 0.19), (V(0.34, -0.28, 0.04), 0.16)], n == 2 ? rust : violet)
        blades(m, V(0.3, 0.32, 0), 9, 0.18, 0.26, mist.0, mist.1)
    }
    private static func tor(_ m: Model, _ n: Int) {
        m.luck = Luck(510 + n)
        if n == 0 { boulder(m, V(0, 0, 0.22), V(0.44, 0.36, 0.38), turn: 24, tip: 7, 1, moss: true, of: granite, cap: lichen); boulder(m, V(0.36, 0.42, 0.1), V(0.22, 0.19, 0.19), turn: 50, tip: -7, 0.9, moss: false, of: granite) } else { boulder(m, V(0.06, -0.1, 0.18), V(0.4, 0.34, 0.24), turn: 40, tip: 4, 0.94, moss: false, of: granite); boulder(m, V(0.08, -0.08, 0.54), V(0.28, 0.25, 0.18), turn: 75, tip: -6, 1.06, moss: true, of: granite, cap: lichen); boulder(m, V(-0.4, 0.4, 0.08), V(0.18, 0.15, 0.15), turn: 5, tip: 5, 1, moss: false, of: granite) }
        heath(m, [(V(-0.1, 0.56, 0.04), 0.17)], n == 0 ? violet : rust); blades(m, V(0.58, 0.06, 0), 9, 0.16, 0.24, mist.0, mist.1)
    }
    /// What lies along the peat bank: dark sods, grey stones, heather.
    private static func sods(_ m: Model, _ n: Int) {
        m.luck = Luck(520 + n)
        let sets: [[(Float, Float, Float, Int)]] = [[(-0.56, 0.02, 0.2, 0), (-0.1, -0.03, 0.26, 1), (0.36, 0.06, 0.2, 2), (0.66, 0, 0.13, 0)], [(-0.4, 0, 0.24, 1), (0.08, 0.06, 0.2, 2), (0.48, 0, 0.2, 0)], [(-0.6, 0.03, 0.15, 2), (-0.24, 0, 0.2, 0), (0.24, 0, 0.27, 1)], [(-0.26, 0, 0.19, 2), (0.18, 0.05, 0.22, 0)]]
        for (i, (u, v, r, what)) in sets[n].enumerated() {
            let p = V(0.707, -0.707, 0) * u + V(0.707, 0.707, 0) * v
            switch what {
            case 0: boulder(m, p + V(0, 0, r * 0.34), V(r, r * 0.82, r * 0.72), turn: m.luck.any(0, 90), tip: m.luck.any(-8, 8), m.luck.any(0.92, 1.08), moss: i % 2 == 0, of: granite, cap: lichen)
            case 1: m.put(p + V(0, 0, r * 0.3), z: m.luck.any(-60, -30), y: m.luck.any(-5, 5)) { m.melt(0.05, rough: 0.035) { m.box(.zero, V(r * 1.2, r * 0.8, r * 0.5), turf, r: 0.07); m.ball(V(0, 0, r * 0.44), V(r * 1.1, r * 0.74, r * 0.24), tint(0xA3A04E, .leaf, 0.02)) } }
            default: heath(m, [(p + V(0, 0, 0.04), r)], (i + n) % 2 == 0 ? violet : rust)
            }
            if i % 2 == 0 { blades(m, p + V(0.707, 0.707, 0) * r + V(0.1, -0.1, 0), 9, 0.15, 0.23, mist.0, mist.1) }
        }
    }
    private static func cotton(_ m: Model, _ n: Int) {
        m.luck = Luck(530 + n)
        blades(m, .zero, 20, 0.28, 0.19, mist.0, mist.1)
        for (i, p) in [V(-0.22, 0.14, 0.28), V(0.06, -0.16, 0.38), V(0.2, 0.16, 0.27), V(-0.04, 0.3, 0.23), V(-0.2, -0.16, 0.33)].enumerated() {
            m.rod(V(p.x * 0.6, p.y * 0.6, 0), p, 0.013, nil, tint(0x9AA052))
            if n == 0 { m.melt(0.03, rough: 0.02) { for k in 0..<4 { let a = Float(k) * 1.57; m.ball(p + V(cos(a) * 0.035, sin(a) * 0.035, Float(k % 2) * 0.03 - 0.02), 0.045, tint(0xFFFCF2, .cloth, 0.02)) } } } else { for k in 0..<5 { let t = Float(k) * 0.036; for s in [Float(-1), 1] { m.ball(p + V(s * 0.03, -s * 0.03, t - 0.06), 0.03 - t * 0.08, tint(i % 2 == 0 ? 0xC46FC4 : 0xE39AD6)) } } }
        }
    }
    private static func fallen(_ m: Model) {
        m.luck = Luck(540)
        m.melt(0.06, rough: 0.022) {
            m.rod(V(-0.8, 0.46, 0.1), V(0.1, 0.1, 0.18), 0.09, 0.15, bare); m.rod(V(0.1, 0.1, 0.18), V(0.68, -0.22, 0.24), 0.15, 0.19, bare)
            for k in 0..<7 { let a = Float(k) * 0.9; m.rod(V(0.66, -0.2, 0.24), V(0.88, -0.32 + sin(a) * 0.36, 0.26 + cos(a) * 0.34), 0.08, 0.025, bare) }
            m.rod(V(-0.2, 0.22, 0.2), V(-0.36, 0.02, 0.66), 0.07, 0.03, bare); m.rod(V(-0.32, 0.08, 0.5), V(-0.14, -0.1, 0.8), 0.04, 0.018, bare); m.rod(V(-0.5, 0.34, 0.14), V(-0.66, 0.72, 0.3), 0.05, 0.02, bare)
        }
        m.melt(0.08, rough: 0.03) { m.ball(V(0.06, 0.12, 0.3), V(0.22, 0.14, 0.07), lichen); m.ball(V(0.34, 0, 0.35), V(0.16, 0.12, 0.06), lichen) }
        heath(m, [(V(-0.1, 0.5, 0.04), 0.2)], violet); blades(m, V(0.4, 0.36, 0), 10, 0.18, 0.26, mist.0, mist.1)
    }
    /// An old stone table.
    private static func dolmen(_ m: Model) {
        m.luck = Luck(550)
        for (p, turn, tip) in [(V(-0.62, 0.36, 0.42), 20, 5), (V(0.62, -0.42, 0.42), 60, -5), (V(-0.1, -0.5, 0.4), 40, 3), (V(0.3, 0.46, 0.4), 10, -4)] as [(V, Float, Float)] { boulder(m, p, V(0.2, 0.25, 0.5), turn: turn, tip: tip, m.luck.any(0.92, 1.06), moss: false, of: granite) }
        m.put(V(0, 0, 1.02), z: -38, y: 4, x: -3) { m.melt(0.08, rough: 0.024) { m.box(.zero, V(1.08, 0.66, 0.16), Kit.tone(granite, 1.08), r: 0.12); m.put(V(0.1, 0, 0.02), z: 30) { m.box(.zero, V(0.86, 0.66, 0.15), Kit.tone(granite, 1.08), r: 0.12) } }; m.melt(0.08, rough: 0.03) { m.ball(V(-0.5, 0.16, 0.15), V(0.38, 0.28, 0.06), lichen); m.ball(V(0.46, -0.1, 0.15), V(0.24, 0.2, 0.05), lichen) } }
        heath(m, [(V(0.98, 0.1, 0.05), 0.24), (V(-0.5, 0.92, 0.05), 0.22)], violet); heath(m, [(V(0.78, 0.44, 0.03), 0.16)], rust)
        blades(m, V(0.1, 0.9, 0), 14, 0.26, 0.28, mist.0, mist.1); blades(m, V(0.9, -0.6, 0), 9, 0.2, 0.26, mist.0, mist.1)
    }
    /// Cut peat, piled up to dry, and the spade.
    private static func peatStack(_ m: Model) {
        m.luck = Luck(560)
        m.put(.zero, z: -38) { for r in 0..<5 { let n = 5 - r; for i in 0..<n { for j in 0..<2 {
            m.put(V((Float(i) - Float(n - 1) / 2) * 0.33 + m.luck.any(-0.02, 0.02), Float(j) * 0.4 - 0.2 + m.luck.any(-0.02, 0.02), 0.09 + Float(r) * 0.175), z: m.luck.any(-6, 6)) { m.box(.zero, V(0.145, 0.185, 0.078), Kit.tone(tint(0x7A5238, .earth, 0.03), m.luck.any(0.75, 1.2)), r: 0.035, rough: 0.02) }
        } } } }
        m.rod(V(0.44, 0.74, 0.3), V(0.3, 0.3, 1.16), 0.036, nil, Kit.pale); m.rod(V(0.2, 0.36, 1.16), V(0.4, 0.24, 1.16), 0.036, nil, Kit.pale)
        m.put(V(0.47, 0.84, 0.14), z: 60, y: 12) { m.box(.zero, V(0.03, 0.13, 0.2), Kit.iron, r: 0.025) }
        heath(m, [(V(-0.7, 0.86, 0.04), 0.2)], rust); blades(m, V(-0.2, 0.62, 0), 12, 0.24, 0.24, mist.0, mist.1)
    }
    /// A lantern for whoever crosses in the dark.
    private static func post(_ m: Model) {
        m.luck = Luck(570)
        m.melt(0.04, rough: 0.016) { m.rod(.zero, V(0.05, 0.04, 0.9), 0.085, 0.07, bare); m.rod(V(0.05, 0.04, 0.9), V(-0.03, 0.02, 1.75), 0.07, 0.055, bare); m.rod(V(-0.02, 0.02, 1.6), V(0.42, -0.3, 1.7), 0.05, 0.035, bare); m.rod(V(0, 0.02, 1.2), V(0.26, -0.18, 1.64), 0.035, 0.03, bare) }
        Kit.lantern(m, V(0.4, -0.28, 1.28), 1.3)
        boulder(m, V(0.18, 0.2, 0.08), V(0.2, 0.17, 0.16), turn: 20, tip: 5, 1, moss: true, of: granite, cap: lichen); boulder(m, V(-0.2, 0.18, 0.05), V(0.15, 0.13, 0.12), turn: 60, tip: -5, 0.9, moss: false, of: granite)
        blades(m, V(0.02, 0.38, 0), 12, 0.22, 0.26, mist.0, mist.1)
    }
}

// MARK: The cliffs

extension Lands {
    private static let dry = (rgb(0xA98C3E), rgb(0xF0DC94)), layers: [UInt32] = [0xE2A86A, 0xC26F45, 0xF0CB94, 0xB85F3E, 0xD9965A], sward = tint(0xA9A84E, .leaf, 0.02), twine = tint(0xE2C98E, .cloth)
    private static var cliffs: [Look] {
        (0..<3).map { n in look("cliffs.pine\(n)", -70...210, -44...150) { windPine($0, n) } } + (0..<2).map { n in look("cliffs.bush\(n)", -54...84, -36...60) { broom($0, n) } }
            + (0..<2).map { n in look("cliffs.rock\(n)", -70...100, -44...90) { mesa($0, n) } } + (0..<2).map { n in look("cliffs.stone\(n)", -60...110, -40...110) { hoodoo($0, n) } }
            + (0..<4).map { n in look("cliffs.bank\(n)", -80...96, -44...60) { slabs($0, n) } } + (0..<2).map { n in look("cliffs.tuft\(n)", -30...44, -20...40) { m in m.luck = Luck(610 + n); blades(m, .zero, 26 - n * 8, 0.3, 0.42 - Float(n) * 0.12, dry.0, dry.1) } }
            + (0..<2).map { n in look("cliffs.flower\(n)", -26...34, -18...28) { bells($0, n) } }
            + [look("cliffs.nest0", -66...96, -42...84, nest), look("cliffs.arch0", -130...190, -80...150, arch), look("cliffs.arch1", -230...330, -130...270, greatArch), look("cliffs.stack0", -76...130, -56...170, stack), look("cliffs.bridge0", -90...190, -64...270, bridge)]
    }
    /// Striped rock, one layer on the other, each as wide as `widths` says. Gives back how high it is.
    @discardableResult private static func strata(_ m: Model, _ p: V, _ widths: [Float], _ high: Float, turn: Float, first: Int = 0, flat: Float = 0.84, isGreen: Bool = false) -> Float {
        var z = p.z
        for (k, w) in widths.enumerated() {
            let h = high * m.luck.any(0.75, 1.25), stone = tint(layers[(k + first) % 5], .stone, 0.06)
            m.put(V(p.x + m.luck.any(-0.03, 0.03), p.y + m.luck.any(-0.03, 0.03), z + h / 2), z: turn + m.luck.any(-8, 8)) { m.melt(0.04, rough: 0.024) { m.box(.zero, V(w, w * flat, h * 0.56), stone, r: 0.08); m.put(.zero, z: 43) { m.box(.zero, V(w * 0.86, w * flat * 0.96, h * 0.54), stone, r: 0.08) } } }
            z += h
        }
        if isGreen { let w = widths.last!; m.put(V(p.x, p.y, z), z: turn) { m.melt(0.08, rough: 0.03) { m.ball(.zero, V(w * 1.04, w * flat * 1.04, 0.1), sward); m.ball(V(w * 0.4, w * 0.3, -0.03), V(w * 0.6, w * 0.5, 0.11), sward) } } }
        return z
    }
    /// A pine the wind has blown all to one side.
    private static func windPine(_ m: Model, _ n: Int) {
        m.luck = Luck(620 + n)
        let wood = tint(0x96593A, .wood, 0.03), go = V(0.707, -0.707, 0), high: Float = [1.55, 2.0, 1.05][n], far: Float = [1.25, 1.0, 1.35][n]
        func at(_ t: Float) -> V { go * far * t * t + V(0, 0, high * (1.25 * t - 0.25 * t * t)) + V(0.05, 0.05, 0) * sin(t * 9) }
        m.melt(0.08, rough: 0.022) {
            for k in 0..<7 { let t = Float(k) / 7; m.rod(at(t), at(t + 1 / 7), 0.17 - t * 0.11, 0.155 - t * 0.11, wood) }
            for k in 0..<4 { let a = Float(k) * 1.57 + 0.5; m.rod(V(0, 0, 0.14), V(cos(a) * 0.34, sin(a) * 0.34, -0.03), 0.09, 0.04, wood) }
            m.rod(at(0.5), at(0.5) + go * 0.55 + V(0, 0, 0.16), 0.07, 0.035, wood); m.rod(at(0.35), at(0.35) + V(-0.1, 0.3, 0.3), 0.05, 0.02, wood)
        }
        // Each cushion is a row of lobes that ends thin, away from the wind
        var lobes: [(V, Float)] = []
        for (t, up, long) in [(1, 0.1, 0.62), (0.76, 0.2, 0.5), (0.5, 0.1, 0.42)] as [(Float, Float, Float)] { for k in 0..<3 { lobes.append((at(t) + go * (long * Float(k) * 0.72 + (t == 0.5 ? 0.45 : -0.14)) + V(0, 0, up + Float(k) * 0.03), (0.44 - Float(k) * 0.1) * (0.8 + long * 0.35))) } }
        crown(m, lobes, low: rgb(0x24583A), high: rgb(0xA3B34C), leaf: 0.11, flat: 0.5)
        blades(m, V(0.1, 0.3, 0), 14, 0.26, 0.3, dry.0, dry.1)
    }
    private static func broom(_ m: Model, _ n: Int) {
        m.luck = Luck(640 + n)
        let lobes: [(V, Float)] = ([[(V(0, 0, 0.32), 0.4), (V(0.42, -0.32, 0.22), 0.3), (V(-0.34, 0.36, 0.2), 0.31)], [(V(0.08, -0.08, 0.24), 0.34), (V(-0.3, 0.28, 0.18), 0.27)]] as [[(V, Float)]])[n]
        crown(m, lobes, low: rgb(0x5E7434), high: rgb(0xB9BE5C), leaf: 0.095, flat: 0.84)
        for (c, r) in lobes { for _ in 0..<16 { let a = m.luck.any(-0.6, 2.3), z = m.luck.any(0.1, 0.95), s = (1 - z * z).squareRoot(); m.ball(c + V(s * cos(a), s * sin(a), z * 0.84) * r * 1.2, 0.04, tint(0xFFC928, .plain, 0.3)) } }
        blades(m, V(0.3, 0.44, 0), 12, 0.24, 0.3, dry.0, dry.1)
    }
    private static func mesa(_ m: Model, _ n: Int) {
        m.luck = Luck(650 + n)
        if n == 0 { strata(m, V(-0.08, -0.1, -0.04), [0.6, 0.55, 0.57, 0.48], 0.2, turn: 24, isGreen: true); strata(m, V(0.56, 0.42, -0.04), [0.3, 0.26], 0.16, turn: 50, first: 2) } else { strata(m, V(0.06, -0.14, -0.04), [0.46, 0.42, 0.44, 0.36, 0.38, 0.3], 0.19, turn: 40, first: 1); strata(m, V(-0.36, 0.42, -0.04), [0.36, 0.3], 0.17, turn: 12, first: 3, isGreen: true) }
        blades(m, V(0.1, 0.68, 0), 14, 0.24, 0.3, dry.0, dry.1)
    }
    /// A heavy stone on a thin neck, left by the wind.
    private static func hoodoo(_ m: Model, _ n: Int) {
        m.luck = Luck(660 + n)
        strata(m, V(0, 0, -0.04), n == 0 ? [0.42, 0.36, 0.25, 0.2, 0.24, 0.46, 0.4] : [0.36, 0.28, 0.2, 0.36, 0.32], 0.21, turn: 30, first: n, isGreen: n == 0)
        strata(m, V(0.46, 0.34, -0.04), [0.24, 0.18], 0.15, turn: 60, first: 2); blades(m, V(-0.2, 0.5, 0), 14, 0.24, 0.3, dry.0, dry.1)
    }
    /// What lies along the edge of the field: a few broad slabs and dry grass.
    private static func slabs(_ m: Model, _ n: Int) {
        m.luck = Luck(670 + n)
        let sets: [[(Float, Float, [Float])]] = [[(-0.5, 0, [0.42, 0.36]), (0.5, 0.06, [0.3])], [(0, 0, [0.5, 0.42, 0.3])], [(-0.56, 0.05, [0.26]), (0.24, 0, [0.46, 0.38])], [(-0.1, 0, [0.38, 0.3])]]
        for (i, (u, v, w)) in sets[n].enumerated() { let p = V(0.707, -0.707, 0) * u + V(0.707, 0.707, 0) * v; strata(m, p - V(0, 0, 0.04), w, 0.17, turn: m.luck.any(-60, -30), first: n + i * 2, flat: 0.66, isGreen: (n + i) % 2 == 0); blades(m, p + V(0.34, 0.2, 0), 10, 0.2, 0.28, dry.0, dry.1) }
    }
    private static func bells(_ m: Model, _ n: Int) {
        m.luck = Luck(680 + n); blades(m, .zero, 16, 0.26, 0.2, dry.0, dry.1)
        for p in [V(-0.2, 0.14, 0.26), V(0.06, -0.16, 0.34), V(0.2, 0.16, 0.24), V(-0.04, 0.28, 0.2)] { m.rod(V(p.x * 0.6, p.y * 0.6, 0), p, 0.013, nil, tint(0x8E9A4A)); for k in 0..<5 { let a = Float(k) * 1.257; m.ball(p + V(cos(a) * 0.045, sin(a) * 0.045, 0), 0.036, tint(n == 0 ? 0x5B7BE0 : 0xF0718A, .plain, 0.2)) }; m.ball(p + V(0, 0, 0.03), 0.028, tint(0xFFE08A)) }
    }
    private static func gull(_ m: Model, _ p: V, turn: Float, _ s: Float = 1) {
        m.put(p, z: turn, scale: s) {
            let white = tint(0xF4F1EA, .plain, 0.12), gray = tint(0x8FA0B2, .plain, 0.12)
            m.melt(0.05) { m.ball(V(0, 0, 0.14), V(0.2, 0.11, 0.11), white); m.ball(V(0.17, 0, 0.27), 0.08, white) }
            for y in [Float(-0.09), 0.09] { leaf(m, V(0.1, y, 0.18), V(-0.28, y * 0.7, 0.15), 0.035, 0.07, gray); m.ball(V(0.22, y * 0.62, 0.3), 0.014, tint(0x20242C, .plain, 0.6)) }
            m.rod(V(0.23, 0, 0.27), V(0.35, 0, 0.245), 0.028, 0.01, tint(0xF59A22, .plain, 0.4)); m.ball(V(-0.28, 0, 0.15), V(0.07, 0.03, 0.02), tint(0x3A4048))
        }
    }
    private static func nest(_ m: Model) {
        m.luck = Luck(690)
        let z = strata(m, V(0, 0, -0.04), [0.56, 0.5, 0.46], 0.19, turn: 20, first: 1), c = V(-0.1, 0.06, z)
        for k in 0..<26 { let a = Float(k) * 0.9, r = m.luck.any(0.24, 0.31), b = a + m.luck.any(0.5, 0.9), h = m.luck.any(0.02, 0.15); m.rod(c + V(cos(a) * r, sin(a) * r, h), c + V(cos(b) * r, sin(b) * r, h + m.luck.any(-0.02, 0.05)), 0.02, 0.012, tint(k % 2 == 0 ? 0xA87B45 : 0xDDBB78, .straw)) }
        for (x, y) in [(-0.08, 0), (0.08, 0.05), (0, -0.1)] as [(Float, Float)] { m.ball(c + V(x, y, 0.09), V(0.075, 0.075, 0.1), tint(0xBFE0DC, .plain, 0.4)) }
        gull(m, V(0.3, -0.24, z), turn: 70, 1.25); blades(m, V(0.2, 0.62, 0), 14, 0.24, 0.3, dry.0, dry.1)
    }
    /// A gate of rock, wide enough to sail through.
    private static func arch(_ m: Model) {
        m.luck = Luck(700)
        for (p, w, n) in [(V(-0.95, 0.95, -0.04), [0.62, 0.52, 0.48, 0.5, 0.46, 0.5], 0), (V(0.9, -0.9, -0.04), [0.54, 0.44, 0.4, 0.42, 0.44, 0.52], 0)] as [(V, [Float], Int)] { strata(m, p, w, 0.24, turn: -45, first: n) }
        // The layers go on across the gap
        m.put(V(0, 0, 1.38), z: -45) {
            for (k, (z, half)) in ([(0.1, 1.5), (0.33, 1.62), (0.54, 1.3)] as [(Float, Float)]).enumerated() { m.melt(0.07, rough: 0.026) { let stone = tint(layers[(k + 1) % 5], .stone, 0.06); m.box(V(Float(k) * -0.06, 0, z), V(half, 0.44 - Float(k) * 0.04, 0.13), stone, r: 0.1); m.ball(V(-half * 0.7, 0, z), V(0.5, 0.5, 0.14), stone); m.ball(V(half * 0.7, 0, z), V(0.48, 0.48, 0.14), stone) } }
            m.melt(0.08, rough: 0.03) { m.ball(V(-0.4, 0, 0.68), V(0.9, 0.38, 0.09), sward); m.ball(V(0.5, 0.06, 0.67), V(0.6, 0.34, 0.08), sward) }
        }
        broomOn(m, V(-0.45, 0.35, 2.1)); gull(m, V(0.55, -0.55, 2.1), turn: 60, 1.1)
    }
    /// The landmark behind the field: a table mountain and a lower tower, and the layers that still join them.
    private static func greatArch(_ m: Model) {
        m.luck = Luck(730)
        strata(m, V(-1.25, 1.25, -0.04), [1.3, 1.14, 1.04, 1.1, 0.98, 1.04, 0.92, 0.98, 0.84], 0.42, turn: -45, isGreen: true)
        strata(m, V(1.4, -1.4, -0.04), [0.98, 0.82, 0.74, 0.78, 0.7, 0.84], 0.42, turn: -40)
        strata(m, V(0.5, 1.9, -0.04), [0.6, 0.5, 0.4], 0.36, turn: 20, first: 2, isGreen: true)
        m.put(V(0.1, -0.1, 2.42), z: -45) {
            for (k, (z, half)) in ([(0.1, 2.3), (0.44, 2.45), (0.76, 2.1)] as [(Float, Float)]).enumerated() { m.melt(0.09, rough: 0.03) { m.box(V(Float(k) * -0.06, 0, z), V(half, 0.66 - Float(k) * 0.05, 0.19), tint(layers[(k + 1) % 5], .stone, 0.06), r: 0.13) } }
            m.melt(0.1, rough: 0.03) { m.ball(V(0.2, 0, 0.97), V(1.1, 0.54, 0.11), sward); m.ball(V(1.4, 0.06, 0.95), V(0.8, 0.5, 0.1), sward) }
        }
        broomOn(m, V(0.9, -0.7, 3.5)); gull(m, V(1.7, -1.7, 3.45), turn: 60, 1.3)
    }
    private static func broomOn(_ m: Model, _ p: V) { crown(m, [(p, 0.24), (p + V(0.2, -0.18, -0.03), 0.17)], low: rgb(0x5E7434), high: rgb(0xB9BE5C), leaf: 0.09, flat: 0.8) }
    private static func stack(_ m: Model) {
        m.luck = Luck(710)
        let z = strata(m, V(0, 0, -0.04), [0.62, 0.5, 0.46, 0.48, 0.4, 0.38, 0.42, 0.34, 0.4, 0.36], 0.28, turn: 20, isGreen: true)
        strata(m, V(0.55, 0.4, -0.04), [0.34, 0.28, 0.22], 0.24, turn: 50, first: 2); strata(m, V(-0.5, 0.5, -0.04), [0.26, 0.2], 0.2, turn: 10, first: 1)
        broomOn(m, V(-0.14, 0.05, z + 0.12)); gull(m, V(0.16, -0.02, z + 0.06), turn: 50, 1.1)
    }
    /// A pillar in the sea and the rope bridge that leads to it. The bridge ends 3.6 squares back and 4.4 up, at the brink.
    static let bridgeBack = (long: 3.6, high: 4.4)
    private static func bridge(_ m: Model) {
        m.luck = Luck(720)
        let top: Float = 4.4, n = 15
        m.put(.zero, scale: 1) { _ = strata(m, V(0, 0, -0.04), [0.86, 0.72, 0.66, 0.68, 0.6, 0.62, 0.56, 0.6, 0.54, 0.6, 0.66, 0.62], 0.366, turn: 15) }
        m.melt(0.1, rough: 0.03) { m.ball(V(0, 0, top), V(0.66, 0.6, 0.12), sward); m.ball(V(0.3, 0.3, top - 0.04), V(0.4, 0.4, 0.12), sward) }
        strata(m, V(0.74, 0.3, -0.04), [0.4, 0.34, 0.26], 0.26, turn: 50, first: 3)
        func deck(_ t: Float, _ x: Float) -> V { V(x, -0.45 - t * 3.15, top + 0.08 - sin(t * .pi) * 0.34) }
        for k in 0...n { let p = deck(Float(k) / Float(n), 0); m.put(p, z: m.luck.any(-4, 4)) { m.box(.zero, V(0.3, 0.085, 0.03), Kit.tone(Kit.pale, m.luck.any(0.8, 1.15)), r: 0.02) } }
        for x in [Float(-0.3), 0.3] {
            for k in 0..<n { let a = Float(k) / Float(n), b = Float(k + 1) / Float(n); m.rod(deck(a, x) + V(0, 0, 0.42), deck(b, x) + V(0, 0, 0.42), 0.026, nil, twine); m.rod(deck(a, x), deck(b, x), 0.022, nil, twine); if k % 2 == 1 { m.rod(deck(a, x), deck(a, x) + V(0, 0, 0.42), 0.014, nil, twine) } }
            for t in [Float(0), 1] { m.rod(deck(t, x) - V(0, 0, 0.3), deck(t, x) + V(0, 0, 0.62), 0.065, 0.055, Kit.wood); m.ball(deck(t, x) + V(0, 0, 0.42), 0.08, twine) }
        }
        broomOn(m, V(-0.28, 0.3, top + 0.16)); Kit.lantern(m, deck(0, 0.3) + V(0, 0, 0.72), 1.1)
    }
}

// MARK: The fells

extension Lands {
    private static let snow = tint(0xD6E2F0, .plain, 0.1), ice = tint(0x9FD4EE, .gloss, 0.6), slate = tint(0x6F7E96, .stone, 0.08), frosted = tint(0xC9CFD8, .wood, 0.05), sere = (rgb(0xA27F48), rgb(0xE8D09A))
    private static var fells: [Look] {
        (0..<3).map { n in look("fells.fir\(n)", -66...160, -40...156) { snowFir($0, n) } } + (0..<2).map { n in look("fells.birch\(n)", -70...160, -40...140) { frostBirch($0, n) } } + (0..<2).map { n in look("fells.bush\(n)", -54...84, -36...60) { snowBush($0, n) } }
            + (0..<2).map { n in look("fells.rock\(n)", -66...100, -44...84) { iceRock($0, n) } } + (0..<4).map { n in look("fells.bank\(n)", -80...96, -44...60) { snowBank($0, n) } } + (0..<2).map { n in look("fells.drift\(n)", -60...84, -36...40) { m in m.luck = Luck(810 + n); pillow(m, .zero, 0.5 - Float(n) * 0.14, 0.2); blades(m, V(0.3, 0.3, 0), 9, 0.16, 0.28, sere.0, sere.1) } }
            + (0..<2).map { n in look("fells.tuft\(n)", -30...44, -20...40) { m in m.luck = Luck(820 + n); blades(m, .zero, 20 - n * 6, 0.26, 0.38 - Float(n) * 0.1, sere.0, sere.1); pillow(m, V(-0.1, -0.1, 0), 0.2, 0.08) } } + (0..<2).map { n in look("fells.flower\(n)", -26...34, -18...28) { snowdrops($0, n) } }
            + [look("fells.log0", -76...100, -48...66, snowLog), look("fells.cairn0", -66...100, -44...120, cairn), look("fells.sledge0", -90...120, -60...80, sledge)]
    }
    /// Soft snow: one long back that falls away to one side.
    private static func pillow(_ m: Model, _ p: V, _ r: Float, _ high: Float) { m.melt(0.12, rough: 0.008) { m.ball(p, V(r, r * 0.8, high), snow); m.ball(p + V(r * 0.6, -r * 0.5, -high * 0.2), V(r * 0.7, r * 0.55, high * 0.8), snow); m.ball(p + V(-r * 0.5, r * 0.6, -high * 0.3), V(r * 0.66, r * 0.6, high * 0.8), snow) } }
    private static func icicle(_ m: Model, _ p: V, _ l: Float) { m.rod(p, p - V(0, 0, l), 0.045, 0.006, ice) }
    private static func snowFir(_ m: Model, _ n: Int) {
        m.luck = Luck(830 + n)
        let high: Float = [2.85, 2.25, 1.45][n], lean = [V(0.05, -0.04, 0), V(-0.04, 0.07, 0), V(0.02, 0.02, 0)][n], rows = [7, 6, 5][n]
        m.rod(.zero, lean * high + V(0, 0, high), 0.12, 0.03, tint(0x6B5040, .wood, 0.03))
        for k in 0..<rows {
            let t = Float(k) / Float(rows), z = high * (0.2 + t * 0.78), r = (0.8 - t * 0.64) * [1, 0.95, 0.72][n], count = 12 - k
            for i in 0..<count {
                let a = Float(i) * 2 * .pi / Float(count) + Float(k) * 0.4 + m.luck.any(-0.1, 0.1), out = V(cos(a), sin(a), 0), l = r * m.luck.any(0.84, 1.12), from = lean * z + V(0, 0, z), lit = min(1, max(0, 0.3 + 0.5 * simd_dot(out, Light.sun) + m.luck.any(-0.1, 0.1)))
                leaf(m, from + V(0, 0, 0.06), from + out * l - V(0, 0, l * 0.56), 0.15 * (1 - t * 0.45), 0.07, Mat(color: simd_mix(rgb(0x1D4E58), rgb(0x4F8C78), V(repeating: lit)), stuff: .leaf, shine: 0))
                // The weight of the snow lies on the outer half of each bough
                if m.luck.next() < 0.78 { leaf(m, from + out * l * 0.16 + V(0, 0, 0.09), from + out * l * 0.9 - V(0, 0, l * 0.43), 0.135 * (1 - t * 0.45), 0.065, snow) }
            }
        }
        m.ball(lean * high + V(0, 0, high * 1.02), V(0.09, 0.09, 0.15), snow); pillow(m, V(0.12, 0.12, 0), 0.34, 0.1)
    }
    private static func frostBirch(_ m: Model, _ n: Int) {
        m.luck = Luck([851, 867][n])
        let pale = tint(0xE9E6E4, .cloth, 0.08), dark = tint(0x3E4250, .plain, 0.02)
        var ends: [V] = []
        func grow(_ p: V, _ d: V, _ r: Float, _ l: Float, _ depth: Int) {
            let q = p + d * l
            m.rod(p, q, r, r * 0.72, depth > 1 ? pale : frosted)
            guard depth > 0 else { ends.append(q); return }
            let a = m.luck.any(0, 6.28), count = depth == 3 ? 3 : 2
            for k in 0..<count { let b = a + Float(k) * 2 * .pi / Float(count); grow(q, simd_normalize(d + V(cos(b), sin(b), 0.1) * 0.62), r * 0.66, l * 0.66, depth - 1) }
            if depth == 3 { grow(q, d, r * 0.75, l * 0.8, 2) }
        }
        m.melt(0.03) { grow(.zero, simd_normalize(V(n == 0 ? 0.1 : -0.12, -0.08, 1)), 0.11, n == 0 ? 1.0 : 0.82, 3) }
        for k in 0..<5 { let z = 0.16 + Float(k) * 0.16; m.put(V(0.1 * z * (n == 0 ? 1 : -1), -0.08 * z, z), z: m.luck.any(0, 360)) { m.box(V(0.08, 0, 0), V(0.035, 0.06, 0.014), dark, r: 0.01) } }
        // Hoarfrost hangs in tufts from the last twigs
        for e in ends { for _ in 0..<5 { let d = V(m.luck.any(-0.2, 0.2), m.luck.any(-0.2, 0.2), m.luck.any(-0.2, 0.1)); m.rod(e, e + d, 0.026, 0.014, tint(0xBFD6EE, .plain, 0.2)) }; m.ball(e, V(0.08, 0.08, 0.05), snow) }
        pillow(m, V(0.14, 0.14, 0), 0.32, 0.11); blades(m, V(0.4, 0.2, 0), 9, 0.16, 0.28, sere.0, sere.1)
    }
    private static func snowBush(_ m: Model, _ n: Int) {
        m.luck = Luck(870 + n)
        let lobes: [(V, Float)] = ([[(V(0, 0, 0.3), 0.38), (V(0.4, -0.32, 0.2), 0.29), (V(-0.34, 0.36, 0.18), 0.3)], [(V(0.06, -0.08, 0.24), 0.33), (V(-0.3, 0.28, 0.16), 0.27)]] as [[(V, Float)]])[n]
        crown(m, lobes, low: rgb(0x1E4C50), high: rgb(0x5F9478), leaf: 0.1, flat: 0.84)
        for (c, r) in lobes { m.melt(0.08, rough: 0.012) { m.ball(c + V(-0.02, 0, r * 0.72), V(r * 0.95, r * 0.9, r * 0.42), snow); m.ball(c + V(r * 0.5, r * 0.3, r * 0.5), V(r * 0.5, r * 0.5, r * 0.3), snow) }; for _ in 0..<8 { let a = m.luck.any(-0.5, 2.1), z = m.luck.any(0.05, 0.4), s = (1 - z * z).squareRoot(); m.ball(c + V(s * cos(a), s * sin(a), z * 0.84) * r * 1.22, 0.045, tint(0xE0342F, .plain, 0.6)) } }
    }
    private static func iceRock(_ m: Model, _ n: Int) {
        m.luck = Luck(880 + n)
        if n == 0 {
            boulder(m, V(-0.3, 0.28, 0.3), V(0.26, 0.26, 0.4), turn: 20, tip: 4, 0.95, moss: false, of: slate); boulder(m, V(0.34, -0.3, 0.3), V(0.28, 0.28, 0.4), turn: 50, tip: -4, 1, moss: false, of: slate)
            m.put(V(0, 0, 0.78), z: -42, y: 4) { m.melt(0.07, rough: 0.02) { m.box(.zero, V(0.8, 0.5, 0.14), Kit.tone(slate, 1.1), r: 0.1); m.put(.zero, z: 30) { m.box(.zero, V(0.62, 0.5, 0.13), Kit.tone(slate, 1.1), r: 0.1) } }; m.melt(0.1, rough: 0.01) { m.ball(V(-0.16, 0, 0.14), V(0.62, 0.46, 0.13), snow); m.ball(V(0.36, 0.06, 0.12), V(0.4, 0.38, 0.11), snow) }; for k in 0..<9 { icicle(m, V(-0.62 + Float(k) * 0.155, 0.47, -0.06), m.luck.any(0.16, 0.44)) } }
        } else {
            boulder(m, V(0, -0.06, 0.26), V(0.44, 0.38, 0.42), turn: 24, tip: 6, 1, moss: true, of: slate, cap: snow); boulder(m, V(0.42, 0.34, 0.1), V(0.22, 0.2, 0.2), turn: 55, tip: -6, 0.92, moss: true, of: slate, cap: snow)
            for k in 0..<4 { icicle(m, V(0.42 - Float(k) * 0.14, 0.2 + Float(k) * 0.05, 0.5), m.luck.any(0.14, 0.3)) }
        }
        pillow(m, V(-0.2, 0.46, 0), 0.26, 0.1)
    }
    /// What lies along the edge of the field: long drifts with a few stones in them.
    private static func snowBank(_ m: Model, _ n: Int) {
        m.luck = Luck(890 + n)
        let sets: [[(Float, Float, Bool)]] = [[(-0.5, 0.36, false), (0.34, 0.3, true)], [(0, 0.34, true), (0.66, 0.26, false)], [(-0.3, 0.3, true), (0.4, 0.4, false)], [(0, 0.44, false)]]
        for (u, r, isStone) in sets[n] { let p = V(0.707, -0.707, 0) * u; if isStone { boulder(m, p + V(0, 0, r * 0.4), V(r, r * 0.84, r * 0.76), turn: m.luck.any(0, 90), tip: m.luck.any(-7, 7), 1, moss: true, of: slate, cap: snow) } else { pillow(m, p, r, r * 0.5) } }
        if n % 2 == 0 { blades(m, V(0.24, 0.3, 0), 10, 0.18, 0.3, sere.0, sere.1) }
    }
    private static func snowdrops(_ m: Model, _ n: Int) {
        m.luck = Luck(900 + n); blades(m, .zero, 12, 0.2, 0.18, rgb(0x4F8A5C), rgb(0x8FBF82))
        for p in [V(-0.18, 0.12, 0.2), V(0.05, -0.14, 0.26), V(0.18, 0.14, 0.18), V(-0.02, 0.26, 0.17)] { m.rod(V(p.x * 0.6, p.y * 0.6, 0), p, 0.014, nil, tint(0x5C9A62)); for k in 0..<4 { let a = Float(k) * 1.57; m.ball(p + V(cos(a) * 0.045, sin(a) * 0.045, 0), 0.042, tint(n == 0 ? 0xFFC93A : 0x8C6BE0, .plain, 0.2)) } }
    }
    private static func snowLog(_ m: Model) {
        m.luck = Luck(910)
        let wood = tint(0x6E5444, .wood, 0.03)
        m.melt(0.05, rough: 0.02) { m.rod(V(-0.85, 0.6, 0.2), V(0.8, -0.56, 0.24), 0.17, 0.21, wood); m.rod(V(0.1, -0.1, 0.3), V(0.3, 0.16, 0.66), 0.07, 0.04, wood) }
        m.melt(0.1, rough: 0.01) { m.rod(V(-0.74, 0.5, 0.35), V(0, -0.02, 0.38), 0.12, 0.14, snow); m.rod(V(0.1, -0.1, 0.38), V(0.7, -0.5, 0.42), 0.13, 0.13, snow) }
        m.put(V(-0.86, 0.61, 0.2), z: -35, y: -90) { cutEnd(m, 0.16) }
        for k in 0..<5 { icicle(m, V(-0.6 + Float(k) * 0.26, 0.58 - Float(k) * 0.19, 0.16), 0.13) }; pillow(m, V(0.3, 0.36, 0), 0.34, 0.12)
    }
    /// Flat stones piled up by travellers round a pole, so that the way is found in deep snow.
    private static func cairn(_ m: Model) {
        m.luck = Luck(920); var z: Float = 0
        for (k, r) in ([0.52, 0.46, 0.4, 0.33, 0.27, 0.19] as [Float]).enumerated() { for i in 0..<(k < 4 ? 3 : 1) { let a = Float(i) * 2.09 + Float(k), q = k < 4 ? r * 0.5 : 0; m.put(V(cos(a) * q, sin(a) * q, z + 0.1), z: m.luck.any(0, 180), y: m.luck.any(-5, 5)) { m.melt(0.03, rough: 0.018) { m.box(.zero, V(r * 0.66, r * 0.54, 0.1), Kit.tone(slate, m.luck.any(0.86, 1.2)), r: 0.07) } } }; z += 0.185 }
        m.melt(0.07, rough: 0.01) { m.ball(V(0, 0, z + 0.02), V(0.19, 0.17, 0.09), snow); m.ball(V(-0.2, 0.1, z - 0.3), V(0.2, 0.2, 0.08), snow) }
        m.rod(V(-0.1, -0.1, z - 0.4), V(-0.16, -0.06, z + 1.0), 0.05, 0.04, Kit.wood); for k in 0..<3 { m.ring(V(-0.14, -0.08, z + 0.5 + Float(k) * 0.13), 0.045, 0.028, tint(k == 1 ? 0xFFF4DC : 0xE0562F, .cloth)) }; m.ball(V(-0.16, -0.06, z + 1.02), V(0.07, 0.07, 0.06), snow)
        pillow(m, V(0.36, 0.34, 0), 0.36, 0.13); pillow(m, V(-0.44, 0.3, 0), 0.28, 0.1)
    }
    private static func sledge(_ m: Model) {
        m.luck = Luck(930)
        m.put(.zero, z: -32) {
            for y in [Float(-0.34), 0.34] { m.melt(0.03) { m.rod(V(-0.95, y, 0.05), V(0.8, y, 0.05), 0.05, nil, Kit.wood); m.rod(V(0.8, y, 0.05), V(1.12, y, 0.24), 0.05, nil, Kit.wood); m.rod(V(1.12, y, 0.24), V(1.08, y, 0.5), 0.05, 0.04, Kit.wood) }; for x in [Float(-0.7), 0, 0.66] { m.rod(V(x, y, 0.05), V(x, y, 0.32), 0.045, nil, Kit.wood) } }
            for k in 0..<5 { m.box(V(0, -0.34 + Float(k) * 0.17, 0.35), V(0.9, 0.075, 0.035), tint(k % 2 == 0 ? 0xD2452F : 0xE9A32C, .wood, 0.25), r: 0.025) }
            m.rod(V(1.08, -0.34, 0.5), V(1.08, 0.34, 0.5), 0.035, nil, Kit.pale)
            m.ball(V(-0.42, 0.04, 0.58), V(0.33, 0.3, 0.25), tint(0xB98E5A, .cloth)); m.ring(V(-0.42, 0.04, 0.7), 0.2, 0.03, twine); m.box(V(0.28, 0, 0.53), V(0.24, 0.24, 0.16), Kit.pale, r: 0.03)
            m.melt(0.1, rough: 0.01) { m.ball(V(-0.44, 0, 0.8), V(0.28, 0.25, 0.1), snow); m.ball(V(0.28, 0, 0.72), V(0.28, 0.26, 0.09), snow) }; m.ball(V(0.66, 0.05, 0.4), V(0.16, 0.24, 0.07), snow)
        }
        pillow(m, V(-0.5, 0.86, 0), 0.34, 0.12); pillow(m, V(0.86, -0.1, 0), 0.24, 0.1)
    }
}
