import Foundation
import simd

/// The signs of all goods, seen at 14 to 48 points: one bold thing each, in the air and so without a shadow.
enum Goods {
    static let side = 64
    static var all: [Look] {
        signs.map { s in Look("goods-\(s.name)", size: 0, box: CGRect(x: -side / 2, y: -side / 2, width: side, height: side)) {
            let m = Model()
            m.put(Light.toEye * 8 + (Light.right * s.x + Light.up * s.y) * s.scale, z: -45, scale: s.scale) { s.work(m) }
            return m
        } }
    }
    /// `x`, `y`: moved to the right and up in the picture, until the thing is in the middle.
    private struct Sign { let name: String, scale: Float, x: Float, y: Float, work: (Model) -> Void }
    private static func sign(_ name: String, _ scale: Float = 1, _ x: Float = 0, _ y: Float = 0, _ work: @escaping (Model) -> Void) -> Sign { Sign(name: name, scale: scale, x: x, y: y, work: work) }

    // In every sign x goes to the right, y to the viewer, z up
    private static func mat(_ c: UInt32, _ s: Stuff = .plain, _ shine: Float = 0.2) -> Mat { Mat(color: rgb(c), stuff: s, shine: shine) }
    /// Upright before the viewer, as on paper. Not quite 30 degrees: a face that looks straight at the eye gets speckles.
    private static func flat(_ m: Model, turn: Float = 0, _ work: () -> Void) { m.put(.zero, x: 26) { m.put(.zero, y: turn, work) } }
    private static func drum(_ m: Model, _ p: V, _ r: Float, _ half: Float, _ k: Mat, edge: Float = 0.03) { m.lathe(p, [SIMD2(0, -half + edge), SIMD2(r - edge, -half + edge), SIMD2(r - edge, half - edge), SIMD2(0, half - edge)], k, r: edge) }
    /// An ear of wheat that stands on p.
    private static func ear(_ m: Model, _ p: V, _ turn: Float, _ s: Float, _ k: Mat, rows: Int = 4) {
        m.put(p, y: turn, scale: s) {
            for i in 0..<rows { for side in [-1, 1] as [Float] { m.put(V(side * 0.07, 0, 0.08 + Float(i) * 0.115), y: side * 26) { m.ball(.zero, V(0.062, 0.07, 0.1), k) } } }
            m.ball(V(0, 0, 0.1 + Float(rows) * 0.115), V(0.06, 0.06, 0.11), k)
        }
    }

    private static var signs: [Sign] { [
        sign("wood") { m in
            let bark = mat(0x8A4F2A, .wood), cut = mat(0xF0C47E, .plain), ring = mat(0xC98A48, .plain)
            m.put(.zero, z: 28) {
                for (x, z, y) in [(-0.27, -0.24, 0), (0.27, -0.24, 0.04), (0, 0.22, -0.02)] as [(Float, Float, Float)] {
                    m.put(V(x, y, z), x: -90) {
                        drum(m, .zero, 0.265, 0.42, bark, edge: 0.04)
                        drum(m, V(0, 0, 0.42), 0.215, 0.03, cut, edge: 0.015); m.ring(V(0, 0, 0.445), 0.125, 0.018, ring); m.ball(V(0, 0, 0.44), V(0.045, 0.045, 0.025), ring)
                    }
                }
            }
        },
        sign("clay") { m in
            let clay = mat(0xC4562C, .plain, 0.25), dark = mat(0x5A2416, .plain, 0)
            m.melt(0.05) {
                m.lathe(V(0, 0, -0.5), [SIMD2(0, 0), SIMD2(0.26, 0), SIMD2(0.46, 0.3), SIMD2(0.48, 0.5), SIMD2(0.36, 0.74), SIMD2(0.27, 0.82), SIMD2(0, 0.82)], clay, r: 0.04)
                m.lathe(V(0, 0, 0.32), [SIMD2(0, 0), SIMD2(0.28, 0), SIMD2(0.36, 0.1), SIMD2(0.36, 0.15), SIMD2(0, 0.15)], clay, r: 0.035)
                for s in [-1, 1] as [Float] { m.put(V(s * 0.42, 0, 0.18), x: 90) { m.ring(.zero, 0.14, 0.05, clay) } }
                m.lathe(V(0, 0, 0.38), [SIMD2(0, 0), SIMD2(0.24, 0), SIMD2(0.26, 0.3), SIMD2(0, 0.3)], dark, r: 0.01, cut: true)
            }
            drum(m, V(0, 0, 0.36), 0.28, 0.03, dark, edge: 0.01)
            for z in [-0.12, 0.02] as [Float] { m.ring(V(0, 0, z), z < 0 ? 0.47 : 0.5, 0.032, mat(0xF3B27A)) }
        },
        sign("iron", 1, 0, 0.02) { m in
            func ingot(_ p: V, _ turn: Float, _ c: UInt32) {
                m.put(p, z: turn) {
                    let o: [SIMD2<Float>] = [SIMD2(-0.28, -0.16), SIMD2(0.28, -0.16), SIMD2(0.17, 0.16), SIMD2(-0.17, 0.16)]
                    m.slab(.zero, o, 0.5, mat(c, .metal, 0.35), r: 0.035); m.slab(V(0, 0.5, 0), o.map { $0 * 0.72 }, 0.05, Kit.tone(mat(c, .metal, 0.2), 0.62), r: 0.02)
                    m.box(V(0, 0, 0.195), V(0.075, 0.3, 0.015), Kit.tone(mat(c, .metal, 0.2), 0.62), r: 0.01)
                }
            }
            ingot(V(0, -0.04, -0.22), -50, 0x3C526E); ingot(V(0, 0, 0.17), 38, 0x4A6484)
        },
        sign("coal") { m in
            let coal = mat(0x20222B, .gloss, 0.8)
            var l = Luck(5)
            for (p, s) in [(V(-0.33, 0, -0.2), 0.25), (V(0.3, 0.1, -0.22), 0.27), (V(-0.02, 0.32, -0.25), 0.24), (V(0, -0.15, 0.17), 0.3), (V(-0.05, -0.3, -0.15), 0.25)] as [(V, Float)] {
                m.put(p, z: l.any(0, 90), y: l.any(-35, 35), x: l.any(-35, 35)) { m.box(.zero, V(s, s * 0.85, s * 0.8), coal, r: 0.055); m.put(.zero, z: 45, y: 40) { m.box(.zero, V(s, s * 0.86, s * 0.88), coal, r: 0.055) } }
            }
        },
        sign("bricks", 1.04, 0, 0.05) { m in
            func brick(_ p: V, _ turn: Float, _ c: UInt32) { m.put(p, z: turn) { m.box(.zero, V(0.45, 0.205, 0.14), mat(c, .plain, 0.06), r: 0.03, rough: 0.006) } }
            m.put(.zero, z: 30) {
                brick(V(0, 0.22, -0.31), 0, 0xA82A1A); brick(V(0, -0.22, -0.31), 0, 0x982416)
                brick(V(-0.23, 0, 0), 90, 0xB83220); brick(V(0.23, 0, 0), 90, 0x9E2818)
                brick(V(0, 0.02, 0.31), 0, 0xB02E1C)
                // Pale mortar in the gaps
                let lime = mat(0xE6D2B0, .plain, 0); for z in [-0.155, 0.155] as [Float] { m.box(V(0, 0, z), V(0.415, z < 0 ? 0.4 : 0.19, 0.03), lime, r: 0.01) }; m.box(V(0, 0, 0), V(0.05, 0.41, 0.13), lime, r: 0.01)
            }
        },
        sign("steel") { m in
            let o: [SIMD2<Float>] = [(-0.34, -0.38), (0.34, -0.38), (0.34, -0.22), (0.09, -0.16), (0.09, 0.16), (0.34, 0.22), (0.34, 0.38), (-0.34, 0.38), (-0.34, 0.22), (-0.09, 0.16), (-0.09, -0.16), (-0.34, -0.22)].map { SIMD2($0.0, $0.1) }
            m.put(.zero, z: 36) { m.slab(.zero, o, 0.5, mat(0x93A3B3, .metal, 0.5), r: 0.025); m.slab(V(0, 0.5, 0), o.map { $0 * 0.96 }, 0.02, mat(0xBCCAD6, .metal, 0.3), r: 0.01) }
        },
        sign("tools", 1, -0.04, -0.07) { m in
            let steel = mat(0x8FA3B8, .metal, 0.5), head = mat(0x3E5068, .metal, 0.45)
            flat(m, turn: -42) {
                // The wrench, open above, with a ring below
                m.melt(0.04) {
                    m.box(V(0, -0.06, 0), V(0.085, 0.05, 0.42), steel, r: 0.03)
                    m.put(V(0, -0.06, 0.48), x: 90) { drum(m, .zero, 0.24, 0.07, steel) }
                    m.put(V(0, -0.06, -0.5), x: 90) { drum(m, .zero, 0.17, 0.07, steel); drum(m, .zero, 0.075, 0.2, steel, edge: 0.01) }
                    m.box(V(0, -0.06, 0.64), V(0.095, 0.2, 0.2), steel, r: 0.02, cut: true)
                }
            }
            flat(m, turn: 42) {
                m.rod(V(0, 0.1, -0.62), V(0, 0.1, 0.5), 0.085, 0.07, mat(0xC47A35, .wood))
                m.rod(V(0, 0.1, -0.62), V(0, 0.1, -0.42), 0.1, 0.095, mat(0xD8392F))
                m.box(V(0, 0.1, 0.48), V(0.2, 0.13, 0.13), head, r: 0.035); m.box(V(-0.27, 0.1, 0.48), V(0.09, 0.16, 0.16), head, r: 0.04)
                m.slab(V(0.18, 0.1, 0.48), [SIMD2(0, 0.11), SIMD2(0.24, -0.04), SIMD2(0.24, -0.1), SIMD2(0, -0.11)], 0.1, head, r: 0.03)
            }
        },
        sign("wool", 1.1, 0, -0.04) { m in
            let yarn = mat(0xEBD3A0, .cloth, 0.05), low = mat(0xC9A468, .cloth, 0), r: Float = 0.47
            func wind(_ a: [Float], _ grow: Float, z: Float, y: Float, x: Float) { m.put(.zero, z: z, y: y, x: x) { for d in a { m.ring(V(0, 0, d), ((r * r - d * d).squareRoot()) + grow, 0.045, yarn) } } }
            flat(m) {
                for s in [-1, 1] as [Float] { m.put(V(0, -0.1, 0), y: s * 40) { m.rod(V(0, 0, -0.55), V(0, 0, 0.68), 0.045, nil, mat(0xD8482F)); m.ball(V(0, 0, 0.7), 0.1, mat(0xD8482F, .gloss, 0.5)) } }
                m.ball(.zero, r - 0.01, low)
                wind([-0.36, -0.27, -0.18, -0.09, 0, 0.09, 0.18, 0.27, 0.36], 0, z: 0, y: 35, x: 20)
                wind([-0.135, -0.045, 0.045, 0.135], 0.045, z: 10, y: -50, x: 15)
            }
        },
        sign("cloth", 1, 0, 0.07) { m in
            let c = mat(0x8B3FD0, .cloth, 0.12), light = mat(0xB77BEA, .cloth, 0.1), gold = mat(0xF5B32E, .cloth, 0.2)
            m.put(.zero, z: -32) {
                // The roll, and its loose end that falls to the front
                m.put(V(0, -0.1, 0.1), y: 90) {
                    drum(m, .zero, 0.3, 0.52, c, edge: 0.04)
                    for s in [-1, 1] as [Float] { for q in [0.21, 0.12] as [Float] { m.ring(V(0, 0, s * 0.515), q, 0.022, light) }; m.ball(V(0, 0, s * 0.52), V(0.05, 0.05, 0.03), Kit.wood) }
                }
                m.melt(0.06) { m.box(V(0, 0.19, -0.1), V(0.5, 0.03, 0.22), c, r: 0.025); m.put(V(0, 0.3, -0.33), x: -25) { m.box(.zero, V(0.5, 0.17, 0.03), c, r: 0.025) } }
                m.put(V(0, 0.42, -0.385), x: -25) { m.box(.zero, V(0.505, 0.045, 0.036), gold, r: 0.025) }
            }
        },
        sign("grain", 0.95, 0, -0.03) { m in
            let straw = mat(0xE2A02A, .straw, 0.15), gold = mat(0xF9BE2C, .plain, 0.35)
            flat(m) {
                for (i, a) in ([-45, 45, -30, 30, -15, 15, 0] as [Float]).enumerated() {
                    let y = Float(i) * 0.025 - 0.08, t = a * .pi / 180, up: Float = 0.3 - abs(a) * 0.001
                    m.rod(V(-sin(t) * 0.4, y, -0.55), V(sin(t) * 0.04, y, -0.16), 0.06, 0.05, straw); m.rod(V(sin(t) * 0.04, y, -0.16), V(sin(t) * up * 1.35, y, -0.16 + up), 0.05, 0.03, straw)
                    ear(m, V(sin(t) * up * 1.3, y, -0.18 + up), a, 0.9, Kit.tone(gold, 0.88 + Float(i) * 0.03))
                }
                m.put(V(0, 0, -0.18)) { m.ball(.zero, V(0.19, 0.17, 0.075), mat(0xB8402A, .cloth)) }
            }
        },
        sign("flour", 1.04, 0, 0) { m in
            let sack = mat(0xDDD0B6, .cloth, 0.03), cord = mat(0x9E5526, .cloth)
            m.melt(0.12, rough: 0.01) {
                m.ball(V(0, 0, -0.2), V(0.5, 0.36, 0.36), sack); m.box(V(0, 0, -0.34), V(0.46, 0.32, 0.2), sack, r: 0.14)
                m.lathe(V(0, 0, 0.02), [SIMD2(0, 0), SIMD2(0.36, 0), SIMD2(0.11, 0.3), SIMD2(0, 0.3)], sack, r: 0.03)
            }
            m.melt(0.05) { m.ball(V(0, 0, 0.38), 0.12, sack); for k in 0..<7 { let a = Float(k) * 0.898; m.rod(V(cos(a) * 0.06, sin(a) * 0.06, 0.36), V(cos(a) * 0.2, sin(a) * 0.2, 0.55 + Float(k % 2) * 0.05), 0.06, 0.075, sack) } }
            m.ring(V(0, 0, 0.37), 0.13, 0.05, cord)
            m.put(V(0, 0.36, -0.47), x: 7) { m.rod(V(0, 0, -0.03), V(0, 0, 0.2), 0.04, nil, mat(0xC87A10)); ear(m, V(0, 0, 0.02), 0, 1.15, mat(0xE08C08, .plain, 0.25)) }
        },
        sign("bread") { m in
            let crust = mat(0xB0581A, .plain, 0.25), crumb = mat(0xF3CD86, .plain, 0.05)
            // Seen from its end: straight below, a broad round top
            let o = [SIMD2<Float>(-0.3, -0.36), SIMD2(0.3, -0.36), SIMD2(0.32, 0)] + (0...12).map { k in let a = Float(k) / 12 * .pi; return SIMD2(cos(a) * 0.4, 0.1 + sin(a) * 0.26) } + [SIMD2(-0.32, 0)]
            m.put(.zero, z: 36) {
                m.slab(V(0, -0.12, 0), o, 0.44, crust, r: 0.05)
                for y in [-0.36, -0.1, 0.16] as [Float] { m.put(V(0, y, 0.395), z: 24) { m.ball(.zero, V(0.24, 0.055, 0.035), crumb) } }
                // The first slice
                m.put(V(0, 0.46, -0.02), x: -9) { m.slab(.zero, o, 0.07, crust, r: 0.035); m.slab(V(0, 0.065, 0), o.map { $0 * 0.89 }, 0.025, crumb, r: 0.015) }
            }
        },
        sign("fruit", 1.05, 0, -0.08) { m in
            let red = mat(0xD9201E, .gloss, 0.7)
            // A soft outline: shoulders above, a hollow for the stalk
            let o = (0...64).map { k -> SIMD2<Float> in let a = Float(k) / 64 * .pi, r = sin(a); return SIMD2(0.47 * pow(r, 0.85) * (1 - 0.1 * cos(a)), -0.43 * cos(a) + 0.03 - 0.2 * exp(-r * r * 9) * (a > 1.6 ? 1 : -0.35)) }
            m.lathe(V(0, 0, -0.06), o, red, r: 0.03)
            m.rod(V(0, 0, 0.15), V(-0.07, 0, 0.6), 0.04, 0.055, mat(0x6B3E20, .wood))
            m.put(V(0, 0.08, 0.42), x: 26) { m.put(.zero, y: 62) { m.slab(.zero, [SIMD2(0, 0), SIMD2(-0.14, 0.12), SIMD2(-0.18, 0.27), SIMD2(-0.12, 0.43), SIMD2(0.02, 0.56), SIMD2(0.1, 0.42), SIMD2(0.13, 0.24), SIMD2(0.09, 0.09)], 0.045, mat(0x4CAA28, .gloss, 0.3), r: 0.03); m.rod(V(0, 0.04, 0), V(0, 0.04, 0.44), 0.022, 0.01, mat(0x8FDC55)) } }
        },
        sign("eggs", 0.92, 0, 0) { m in
            let twig = mat(0x9A6228, .straw, 0.05)
            m.lathe(V(0, 0, -0.42), [SIMD2(0, 0), SIMD2(0.34, 0), SIMD2(0.56, 0.24), SIMD2(0.4, 0.26), SIMD2(0, 0.12)], mat(0x6E431D, .straw, 0), r: 0.03)
            var l = Luck(9)
            for k in 0..<5 { let z = -0.38 + Float(k) * 0.06; m.put(V(0, 0, z), y: l.any(-5, 5), x: l.any(-5, 5)) { m.ring(.zero, 0.4 + Float(k) * 0.045, 0.05, Kit.tone(twig, l.any(0.7, 1.3))) } }
            for k in 0..<26 { let a = Float(k) * 0.483, r = l.any(0.55, 0.63); m.put(V(cos(a) * r, sin(a) * r, l.any(-0.27, -0.1)), z: a * 180 / .pi + 90 + l.any(-12, 12), y: l.any(-38, 38)) { m.rod(V(-0.17, 0, 0), V(0.17, 0, 0), 0.034, 0.02, Kit.tone(twig, l.any(0.8, 1.6))) } }
            for (p, t, c) in [(V(-0.25, -0.08, 0.17), -16, 0xE9D3B2), (V(0.26, -0.06, 0.17), 16, 0xD08A58), (V(0, 0.2, 0.13), 3, 0xEFE2CC)] as [(V, Float, UInt32)] {
                m.put(p, y: t, scale: 1.14) { m.melt(0.16) { m.ball(V(0, 0, -0.05), V(0.225, 0.225, 0.23), mat(c, .gloss, 0.35)); m.ball(V(0, 0, 0.1), V(0.16, 0.16, 0.22), mat(c, .gloss, 0.35)) } }
            }
        },
        sign("milk", 0.94, 0, 0.09) { m in
            let can = mat(0xCBD9E4, .gloss, 0.6), blue = mat(0x2C86DC, .gloss, 0.5)
            m.lathe(V(0, 0, -0.62), [SIMD2(0, 0), SIMD2(0.36, 0), SIMD2(0.38, 0.05), SIMD2(0.38, 0.64), SIMD2(0.22, 0.84), SIMD2(0.22, 0.98), SIMD2(0, 0.98)], can, r: 0.035)
            m.lathe(V(0, 0, 0.36), [SIMD2(0, 0), SIMD2(0.3, 0), SIMD2(0.3, 0.07), SIMD2(0.14, 0.14), SIMD2(0, 0.14)], blue, r: 0.03); m.ball(V(0, 0, 0.55), V(0.08, 0.08, 0.06), blue)
            drum(m, V(0, 0, -0.3), 0.43, 0.12, blue); m.ring(V(0, 0, -0.6), 0.37, 0.05, blue)
            for s in [-1, 1] as [Float] { m.put(V(s * 0.37, 0, 0.13), x: 90) { m.ring(.zero, 0.14, 0.042, blue) } }
        },
        sign("meat", 1, -0.05, -0.03) { m in
            let skin = mat(0xB5482A, .gloss, 0.5), bone = mat(0xF6EAD0, .gloss, 0.3)
            flat(m, turn: 48) {
                m.melt(0.06) { m.ball(V(0, 0, -0.2), V(0.43, 0.34, 0.42), skin); m.rod(V(0, 0, 0), V(0, 0, 0.3), 0.26, 0.13, skin); m.box(V(0, 0.42, -0.24), V(0.6, 0.22, 0.42), skin, r: 0.02, cut: true) }
                m.melt(0.05) { m.rod(V(0, 0, 0.3), V(0, 0, 0.62), 0.075, nil, bone); for s in [-1, 1] as [Float] { m.ball(V(s * 0.085, 0, 0.67), 0.11, bone) } }
                // The cut: fat, meat and the bone in it
                m.put(V(0, 0.2, -0.22), x: -90) { drum(m, .zero, 0.34, 0.035, mat(0xF3D2A8)); drum(m, V(0, 0, 0.03), 0.265, 0.03, mat(0xE04A5C, .gloss, 0.3)); drum(m, V(0.04, 0, 0.06), 0.1, 0.04, bone, edge: 0.03); m.ball(V(0.04, 0, 0.1), V(0.045, 0.045, 0.02), mat(0xC98A6A)) }
            }
        },
        sign("fish", 0.96, -0.1, -0.1) { m in
            let blue = mat(0x1976CC, .gloss, 0.5), fin = mat(0x1460AE, .gloss, 0.3), pale = mat(0xD6EEF8, .gloss, 0.4)
            flat(m, turn: -24) {
                m.melt(0.08) { m.ball(V(-0.12, 0, 0), V(0.46, 0.19, 0.34), blue); m.rod(V(0.1, 0, 0), V(0.42, 0, 0.02), 0.15, 0.07, blue) }
                m.ball(V(-0.13, 0.03, -0.11), V(0.4, 0.18, 0.22), pale)
                m.slab(V(0.4, 0, 0.02), [SIMD2(-0.03, -0.05), SIMD2(0.24, -0.32), SIMD2(0.3, -0.24), SIMD2(0.19, 0), SIMD2(0.3, 0.24), SIMD2(0.24, 0.32), SIMD2(-0.03, 0.05)], 0.05, fin, r: 0.03)
                m.slab(V(-0.1, 0, 0.24), [SIMD2(-0.18, 0), SIMD2(-0.04, 0.2), SIMD2(0.12, 0.17), SIMD2(0.24, -0.04)], 0.045, fin, r: 0.03)
                m.slab(V(-0.05, 0.17, -0.02), [SIMD2(0, 0.06), SIMD2(0.22, 0.02), SIMD2(0.18, -0.15), SIMD2(0.02, -0.07)], 0.03, fin, r: 0.025)
                m.ball(V(-0.39, 0.11, 0.07), V(0.09, 0.06, 0.09), mat(0xFFFFFF, .gloss, 0.2)); m.ball(V(-0.41, 0.16, 0.07), V(0.055, 0.035, 0.055), mat(0x14202E, .gloss, 0.8))
            }
        },
    ] }
}
