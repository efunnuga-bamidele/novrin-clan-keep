import Foundation
import simd

/// Workshops.
extension Industry {
    static var second: [Look] {
        func four(_ kind: String, _ n: Int, up: Int, _ work: @escaping (Int) -> Model) -> [Look] { (0..<4).map { t in Look("\(kind)\(t)", squares: n, up: up) { work(t) } } }
        return four("toolsmith", 2, up: 110, toolsmith)
    }

    // MARK: Parts of the second row

    static func crate(_ m: Model, _ p: V, turn: Float = 0, _ h: V, _ k: Mat = Kit.pale, _ bar: Mat = Kit.wood) {
        m.put(p, z: turn) {
            m.box(V(0, 0, h.z), h * 0.95, Kit.tone(k, m.luck.any(0.9, 1.1)), r: 0.012)
            let w = min(0.03, h.z * 0.24)
            for s in 0..<2 { let a = s == 0 ? h.x : h.y, b = s == 0 ? h.y : h.x; People.side(m, .zero, s) {
                for z in [w, h.z * 2 - w] { m.box(V(0, b - 0.01, z), V(a, 0.022, w), bar, r: 0.008) }; for e: Float in [-1, 1] { m.box(V(e * (a - w), b - 0.01, h.z), V(w, 0.02, h.z), bar, r: 0.008) }
                m.rod(V(-a + w, b - 0.006, w), V(a - w, b - 0.006, h.z * 2 - w), w * 0.62, nil, bar)
            } }
            for e: Float in [-1, 1] { m.box(V(e * (h.x - w), 0, h.z * 2 - 0.008), V(w, h.y, 0.016), bar, r: 0.008) }
        }
    }

    // MARK: Toolmaker

    enum Tool { case hammer, wrench, saw, shovel }
    /// A tool that stands upright round p and is one unit long.
    static func tool(_ m: Model, _ w: Tool, _ p: V, _ s: Float, tilt: Float = 0, _ metal: Mat, _ grip: Mat) {
        m.put(p, y: tilt, scale: s) {
            switch w {
            case .hammer:
                m.rod(V(0, 0, -0.5), V(0, 0, 0.36), 0.055, 0.045, grip); m.box(V(0, 0, 0.36), V(0.15, 0.095, 0.1), metal, r: 0.03); m.box(V(-0.2, 0, 0.36), V(0.07, 0.12, 0.125), metal, r: 0.03); m.put(V(0.2, 0, 0.36), y: 90) { m.box(.zero, V(0.085, 0.085, 0.11), metal, r: 0.03, taper: -3.5) }
            case .wrench:
                m.melt(0.03) {
                    m.box(.zero, V(0.07, 0.045, 0.4), metal, r: 0.03); for (z, r) in [(0.36, 0.21), (-0.4, 0.14)] as [(Float, Float)] { m.put(V(0, 0, z), x: -90) { m.lathe(.zero, [SIMD2(0, -0.055), SIMD2(r, -0.055), SIMD2(r, 0.055), SIMD2(0, 0.055)], metal, r: 0.02) } }
                    // The open jaw and the eye
                    m.put(V(0, 0, 0.36), y: 14) { m.box(V(0, 0, 0.16), V(0.085, 0.2, 0.17), metal, r: 0.02, cut: true) }; m.put(V(0, 0, -0.4), x: -90) { m.lathe(.zero, [SIMD2(0, -0.2), SIMD2(0.055, -0.2), SIMD2(0.055, 0.2), SIMD2(0, 0.2)], metal, r: 0.01, cut: true) }
                }
            case .saw:
                var o = [SIMD2<Float>(0.1, 0.5), SIMD2(0.16, -0.2)]; for i in 0..<9 { let f = Float(i) / 9; o.append(SIMD2(-0.12 - 0.04 * (1 - f), -0.2 + f * 0.7)); o.append(SIMD2(-0.06 - 0.04 * (1 - f), -0.2 + (f + 0.08) * 0.7)) }
                m.slab(.zero, o, 0.018, metal, r: 0.004); m.melt(0.03) { m.box(V(0, 0, -0.27), V(0.17, 0.045, 0.06), grip, r: 0.03); m.box(V(0, 0, -0.46), V(0.14, 0.045, 0.04), grip, r: 0.03); for e: Float in [-0.13, 0.13] { m.rod(V(e, 0, -0.27), V(e, 0, -0.46), 0.045, nil, grip) } }
            case .shovel:
                m.rod(V(0, 0, -0.1), V(0, 0, 0.5), 0.04, nil, grip); m.rod(V(-0.1, 0, 0.5), V(0.1, 0, 0.5), 0.04, nil, grip); m.slab(.zero, [SIMD2(-0.15, -0.08), SIMD2(0.15, -0.08), SIMD2(0.14, -0.34), SIMD2(0, -0.5), SIMD2(-0.14, -0.34)], 0.025, metal)
            }
        }
    }
    static func anvil(_ m: Model, _ p: V, turn: Float, _ s: Float, _ t: Int) {
        let k = [Kit.iron, Kit.iron, People.black, People.chrome][t]
        m.put(p, z: turn, scale: s) {
            if t < 2 { m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.2, 0), SIMD2(0.18, 0.22), SIMD2(0, 0.22)], Defences.bark, r: 0.02, rough: 0.01); m.ring(V(0, 0, 0.13), 0.19, 0.022, Kit.iron) } else { m.box(V(0, 0, 0.11), V(0.2, 0.17, 0.11), t == 2 ? People.red : People.teal, taper: -0.6); m.box(V(0, 0, 0.2), V(0.2, 0.17, 0.025), t == 2 ? People.black : Kit.gold) }
            m.melt(0.05) { m.box(V(0, 0, 0.26), V(0.17, 0.12, 0.04), k); m.box(V(0, 0, 0.34), V(0.08, 0.075, 0.09), k); m.box(V(0.03, 0, 0.45), V(0.2, 0.1, 0.055), k, r: 0.02); m.rod(V(-0.14, 0, 0.455), V(-0.38, 0, 0.49), 0.07, 0.012, k) }
            m.box(V(0.06, 0.01, 0.515), V(0.15, 0.028, 0.018), hot, r: 0.01); glow(m, V(0, 0.1, 0.75), 0.9)
            m.rod(V(-0.05, 0.05, 0.53), V(0.1, 0.34, 0.6), 0.022, nil, Kit.pale); m.box(V(-0.06, 0.035, 0.56), V(0.05, 0.085, 0.045), steel, r: 0.015)
        }
    }
    static func grinder(_ m: Model, _ p: V, turn: Float, _ s: Float, _ t: Int) {
        let k = [Kit.wood, Kit.oak, People.red, People.white][t], g = t == 3 ? Kit.gold : Kit.iron
        m.put(p, z: turn, scale: s) {
            for y: Float in [-0.11, 0.11] { for e: Float in [-1, 1] { m.rod(V(e * 0.24, y, 0), V(e * 0.05, y, 0.36), 0.032, nil, k) } }
            m.box(V(0, 0, 0.12), V(0.27, 0.09, 0.05), t == 3 ? People.teal : Kit.tone(k, 0.8)); m.box(V(0, 0, 0.165), V(0.24, 0.07, 0.012), People.water, r: 0.008)
            disc(m, V(0, 0, 0.38), 0.25, 0.06, Kit.tone(Defences.white, 0.95)); m.put(V(0, 0.05, 0.38), x: -90) { m.ring(.zero, 0.2, 0.014, Kit.dark) }; disc(m, V(0, 0, 0.38), 0.075, 0.085, g); m.rod(V(0, -0.15, 0.38), V(0, 0.15, 0.38), 0.026, nil, g); m.rod(V(0, 0.15, 0.38), V(0.11, 0.15, 0.3), 0.022, nil, g); m.rod(V(0.11, 0.14, 0.3), V(0.11, 0.24, 0.3), 0.028, nil, Kit.pale)
        }
    }
    static func toolsmith(_ t: Int) -> Model {
        let m = Model(); m.luck = Luck(500 + t); ground(m, 2, [Kit.tone(Kit.earth, 0.95), Kit.tone(gravel, 1.35), Kit.tone(People.road, 1.05), Kit.tone(People.road, 1.3)][t])
        let c = V(0.72, 0.62, 0), hx: Float = 0.54, hy: Float = 0.44, h: Float = [0.86, 0.84, 1.0, 1.12][t], metal = [Kit.iron, steel, steel, People.chrome][t], grips = [[Kit.pale, Kit.pale, Kit.pale], [Kit.pale, People.red, Kit.wood], [People.red, People.yellow, People.sky], [People.teal, People.red, People.sky]][t]
        if t == 0 {
            // Posts, a low back wall and the hearth in its middle
            for e: Float in [-1, 1] { for f: Float in [-1, 1] { Defences.log(m, c + V(e * 0.5, f * 0.4, 0), c + V(e * 0.5, f * 0.4, h), 0.055, Kit.wood) } }
            for i in 0..<8 { m.box(c + V(-0.42 + Float(i) * 0.12, -0.42, 0.36), V(0.055, 0.025, 0.36), Kit.tone(Kit.wood, m.luck.any(0.75, 1)), r: 0.012) }; m.rod(c + V(-0.5, 0.4, h), c + V(0.5, 0.4, h), 0.05, nil, Kit.oak); m.rod(c + V(0.5, -0.4, h), c + V(0.5, 0.4, h), 0.05, nil, Kit.oak)
            Kit.block(m, c + V(-0.06, 0.02, 0.03), 0.24, 0.3, rows: 2, across: 3, Defences.field); heap(m, c + V(-0.06, 0.02, 0.32), 0.2, 0.12, coal, lump: 0.05); m.ball(c + V(-0.04, 0.1, 0.38), V(0.15, 0.1, 0.07), hot); m.ball(c + V(-0.04, 0.12, 0.42), V(0.08, 0.06, 0.05), melt); glow(m, c + V(0, 0.15, 0.62), 1.4)
            People.roof(m, c + V(0, 0, h), hx, hy, 0.42, 0, People.thatch, Kit.wood)
        } else {
            People.block(m, c, hx, hy, h, t)
            People.side(m, c, 0) {
                // A wide gate, light within, tools hang before it
                let w: Float = 0.36, g: Float = [0, 0.62, 0.7, 0.8][t], rim = [Kit.oak, Kit.pale, People.stone(2), Kit.gold][t]
                m.box(V(0, hy, g / 2 + 0.03), V(w + 0.055, 0.06, g / 2 + 0.045), rim, r: 0.02); m.box(V(0, hy + 0.02, g / 2 + 0.02), V(w, 0.06, g / 2), Kit.lamp, r: 0.01); m.box(V(0, hy + 0.05, 0.16), V(w, 0.05, 0.14), Kit.tone([Kit.oak, Kit.oak, People.red, People.teal][t], 0.9), r: 0.015); m.box(V(0, hy + 0.06, 0.31), V(w + 0.02, 0.075, 0.022), t == 3 ? People.white : Kit.pale)
                for (i, q) in [Tool.saw, .hammer, .wrench].enumerated() { tool(m, q, V((Float(i) - 1) * 0.23, hy + 0.1, g * 0.76), 0.27, t == 3 ? People.night : Kit.iron, Kit.tone(Kit.oak, 0.8)) }; m.rod(V(-w, hy + 0.09, g - 0.01), V(w, hy + 0.09, g - 0.01), 0.018, nil, Kit.iron)
                if t > 1 { for i in 0..<7 { m.box(V((Float(i) - 3) * 0.122, hy + 0.15, g + 0.12), V(0.061, 0.14, 0.02), i % 2 == 0 ? (t == 2 ? People.red : People.teal) : People.white, r: 0.01) } }
                glow(m, V(0, hy + 0.4, 0.5), 1.5)
            }
            if t < 3 { People.row(m, c, hx, hy, 1, 0.3, 0.34, t); People.roof(m, c + V(0, 0, h), hx, hy, t == 1 ? 0.42 : 0.48, t, [soot, Defences.tile, People.blue][t], t == 1 ? Kit.stone : People.brick); People.chimney(m, c + V(-0.36, -0.25, h + 0.1), 0.72, t == 1 ? Kit.dark : People.brick, puffs: 3) } else { m.box(c + V(0, 0, h + 0.05), V(hx + 0.1, hy + 0.1, 0.06), People.white); m.box(c + V(0, 0, h + 0.05), V(hx + 0.113, hy + 0.113, 0.016), Kit.gold, r: 0.012); for i in 0..<3 { m.put(c + V(-0.34 + Float(i) * 0.34, -0.2, h + 0.15), x: -22) { m.box(.zero, V(0.145, 0.17, 0.02), People.glass, r: 0.01) } } }
        }
        // The sign over the roof
        let top = c + V(0.02, 0.12, h + [0.62, 0.66, 0.74, 0.58][t])
        m.put(top, z: -38) {
            switch t {
            case 0: tool(m, .hammer, V(0, 0, 0), 0.86, tilt: 28, Kit.tone(Defences.field, 0.95), Kit.wood)
            case 1: tool(m, .hammer, V(0, 0, 0.03), 0.95, tilt: 28, steel, Kit.wood)
            case 2: tool(m, .hammer, V(0, 0, 0.05), 1, tilt: 36, steel, Kit.pale); tool(m, .wrench, V(0, 0.1, 0.05), 1, tilt: -36, People.red, Kit.oak)
            default: tool(m, .wrench, V(0, 0, 0.1), 1.22, tilt: 30, Kit.gold, Kit.gold); m.rod(V(-0.2, 0, -0.5), V(-0.1, 0, -0.1), 0.035, nil, People.white); m.rod(V(0.2, 0, -0.5), V(0.02, 0, -0.1), 0.035, nil, People.white)
            }
        }
        // The rack
        let k = [Kit.wood, Kit.oak, People.black, People.white][t]
        m.put(V(1.6, 0.66, 0), z: -14) {
            for e: Float in [-0.36, 0.36] { m.rod(V(e, 0, 0), V(e, 0, 0.92), 0.034, nil, k); m.rod(V(e, -0.18, 0), V(e, 0, 0.6), 0.026, nil, k) }
            m.box(V(0, 0, 0.55), V(0.35, 0.02, 0.33), [Kit.tone(Kit.oak, 0.85), Kit.tone(Kit.pale, 0.95), Kit.tone(People.sky, 0.8), People.night][t], r: 0.01); m.rod(V(-0.4, 0, 0.92), V(0.4, 0, 0.92), 0.036, nil, t == 3 ? Kit.gold : k)
            for (i, q) in [Tool.hammer, .saw, .wrench].enumerated() { tool(m, q, V((Float(i) - 1) * 0.22, 0.05, 0.56), 0.54, metal, grips[i]) }
        }
        anvil(m, V(1.14, 1.42, 0.04), turn: -20, 1.05, t); grinder(m, V(0.5, 1.5, 0.04), turn: -12, 1.05, t)
        // A box of finished tools
        m.put(V(1.66, 1.66, 0.04), z: 8) { for (i, q) in [Tool.shovel, .hammer, .shovel].enumerated() { tool(m, q, V(-0.06 + Float(i) * 0.07, Float(i % 2) * 0.09 - 0.04, 0.33), 0.5, tilt: Float(i - 1) * 9, metal, grips[i]) }; crate(m, .zero, V(0.14, 0.14, 0.12), t == 3 ? People.teal : Kit.pale, t == 3 ? Kit.gold : t == 2 ? People.red : Kit.wood) }
        if t > 0 { People.street(m, V(0.2, 1.84, 0.03), t) }
        return m
    }
}
