import Foundation
import simd

/// Workshops.
extension Industry {
    static var second: [Look] {
        func four(_ kind: String, _ n: Int, up: Int, _ work: @escaping (Int) -> Model) -> [Look] { (0..<4).map { t in Look("\(kind)\(t)", squares: n, up: up) { work(t) } } }
        return four("toolsmith", 2, up: 110, toolsmith) + four("weaver", 2, up: 110, weaver) + four("warehouse", 3, up: 110, warehouse) + four("solar", 3, up: 80, solar)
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

    // MARK: Weaver

    static let rose = Mat(color: rgb(0xD9486E), stuff: .cloth, shine: 0.1), sun = Mat(color: rgb(0xFFC22E), stuff: .cloth, shine: 0.1), azure = Mat(color: rgb(0x2F7FD0), stuff: .cloth, shine: 0.1), cream = Mat(color: rgb(0xFFF3DC), stuff: .cloth, shine: 0.1), violet = Mat(color: rgb(0x8B55C4), stuff: .cloth, shine: 0.1), mint = Mat(color: rgb(0x35B58C), stuff: .cloth, shine: 0.1)
    static let wools = [rose, sun, azure, violet, mint, cream]
    static func glossy(_ k: Mat) -> Mat { var k = k; k.stuff = .gloss; k.shine = 0.4; return k }
    /// A ball of yarn, wound in three directions.
    static func yarn(_ m: Model, _ p: V, _ r: Float, _ k: Mat, turns: Int = 5) {
        m.ball(p, r, Kit.tone(k, 0.72)); let w = r * 1.75 / Float(turns)
        for (j, a) in [V(20, 0, 70), V(75, 40, 20), V(-50, 65, 0)].enumerated() {
            m.put(p, z: a.z, y: a.y, x: a.x) { let n = j == 0 ? turns : max(2, turns * (4 - j) / 9); for i in 0..<n { let d = (Float(i) - Float(n - 1) / 2) * w * 0.98, q = r * (1 + Float(j) * 0.045); m.ring(V(0, 0, d), (q * q - d * d).squareRoot() - w * 0.3, w * 0.5, Kit.tone(k, (i + j) % 2 == 0 ? 1.08 : 0.94)) } }
        }
    }
    static func basket(_ m: Model, _ p: V, _ r: Float, _ h: Float, _ k: Mat, _ rim: Mat, _ load: [Mat]) {
        m.lathe(p, [SIMD2(0, 0), SIMD2(r * 0.78, 0), SIMD2(r * 0.94, h), SIMD2(0, h)], Kit.tone(k, 0.7))
        for i in 0..<4 { let f = (Float(i) + 0.5) / 4; m.ring(p + V(0, 0, h * f), r * (0.78 + 0.16 * f), h * 0.14, Kit.tone(k, i % 2 == 0 ? 1.05 : 0.88)) }; m.ring(p + V(0, 0, h), r * 0.96, h * 0.13, rim)
        for i in 0..<load.count { let a = Float(i) * 2 * .pi / Float(max(1, load.count - 1)) + 0.5, d: Float = i == load.count - 1 ? 0 : r * 0.52; yarn(m, p + V(cos(a) * d, sin(a) * d, h + (d == 0 ? r * 0.62 : r * 0.2)), r * 0.47, load[i], turns: 5) }
    }
    /// A strip of cloth with stripes along a line of y and z.
    static func runner(_ m: Model, _ line: [SIMD2<Float>], _ w: Float, _ stripe: Float, _ ks: [Mat]) {
        var n = 0
        for i in 1..<line.count {
            let a = line[i - 1], d = line[i] - a, l = simd_length(d), c = max(1, Int((l / stripe).rounded()))
            for j in 0..<c { let q = a + d * (Float(j) + 0.5) / Float(c); m.put(V(0, q.x, q.y), x: atan2(d.y, d.x) * 180 / .pi) { m.box(.zero, V(w, l / Float(c) / 2 + 0.004, 0.016), ks[n % ks.count], r: 0.01) }; n += 1 }
        }
    }
    static func loom(_ m: Model, _ p: V, turn: Float, _ s: Float, _ t: Int, _ ks: [Mat]) {
        let k = [Kit.wood, Kit.oak, People.red, People.white][t], g = [Kit.pale, Kit.pale, Kit.pale, Kit.gold][t]
        m.put(p, z: turn, scale: s) {
            for e: Float in [-1, 1] { m.box(V(e * 0.4, 0, 0.46), V(0.04, 0.05, 0.46), k, r: 0.02); m.box(V(e * 0.4, 0.02, 0.045), V(0.05, 0.26, 0.045), k, r: 0.02); m.rod(V(e * 0.4, -0.22, 0.06), V(e * 0.4, 0, 0.55), 0.03, nil, k); m.ball(V(e * 0.4, 0, 0.95), 0.055, g) }
            m.rod(V(-0.47, 0.03, 0.84), V(0.47, 0.03, 0.84), 0.05, nil, g); m.rod(V(-0.31, 0.03, 0.84), V(0.31, 0.03, 0.84), 0.075, nil, cream); m.rod(V(-0.46, 0.06, 0.24), V(0.46, 0.06, 0.24), 0.055, nil, g)
            for i in 0..<11 { m.rod(V(-0.3 + Float(i) * 0.06, 0.09, 0.84), V(-0.3 + Float(i) * 0.06, 0.1, 0.5), 0.011, nil, cream) }
            m.box(V(0, 0.1, 0.68), V(0.38, 0.03, 0.028), k, r: 0.01); m.box(V(0, 0.1, 0.555), V(0.36, 0.035, 0.022), g, r: 0.01)
            runner(m, [SIMD2(0.1, 0.53), SIMD2(0.125, 0.25), SIMD2(0.24, 0.1), SIMD2(0.36, 0.045), SIMD2(0.6, 0.035)], 0.31, 0.085, ks)
            // The shuttle with its thread
            m.ball(V(0.14, 0.13, 0.53), V(0.12, 0.035, 0.035), Kit.tone(Kit.oak, 0.8)); m.ball(V(0.14, 0.15, 0.545), V(0.06, 0.03, 0.03), rose)
        }
    }
    static func weaver(_ t: Int) -> Model {
        let m = Model(); m.luck = Luck(520 + t); ground(m, 2, [Kit.tone(Kit.earth, 0.95), Kit.tone(Kit.stone, 0.85), Kit.tone(People.road, 1.2), Kit.tone(People.road, 1.35)][t])
        let c = V(0.72, 0.6, 0), hx: Float = 0.54, hy: Float = 0.42, h: Float = [0.74, 0.82, 1.0, 1.1][t], roof = [People.thatch, Mat(color: rgb(0x7C5BB0), stuff: .stone, shine: 0.25), Mat(color: rgb(0x2F8F9E), stuff: .stone, shine: 0.3)], rise: Float = [0.42, 0.44, 0.48, 0][t]
        People.block(m, c, hx, hy, h, t)
        People.side(m, c, 0) {
            if t < 3 { People.door(m, V(-0.3, hy + 0.03, 0.04), 0.12, 0.48, [Kit.wood, rose, People.teal][t], People.trim(t)); People.window(m, V(0.2, hy + 0.02, 0.38), 0.15, 0.26, [Kit.oak, People.white, People.stone(2)][t], isRound: t == 2, shutters: t == 1 ? violet : nil) }
            else { m.box(V(0, hy + 0.01, 0.46), V(0.44, 0.05, 0.4), Kit.gold, r: 0.02); m.box(V(0, hy + 0.03, 0.46), V(0.41, 0.05, 0.37), Kit.lamp, r: 0.01); for i in 0..<4 { let r = wools[i]; m.rod(V(-0.3 + Float(i) * 0.2, hy + 0.1, 0.62), V(-0.3 + Float(i) * 0.2, hy + 0.1, 0.82), 0.07, nil, r) } }
            if t > 1 { for i in 0..<7 { m.put(V((Float(i) - 3) * 0.14, hy + 0.15, h - 0.1), x: -24) { m.box(.zero, V(0.07, 0.16, 0.022), i % 2 == 0 ? glossy(rose) : People.white, r: 0.01) } } }
            glow(m, V(0, hy + 0.4, 0.5), 1.2)
        }
        if t < 3 { People.row(m, c, hx, hy, 1, 0.32, 0.3, t); People.roof(m, c + V(0, 0, h), hx, hy, rise, t, roof[t], [People.clay, Kit.stone, People.brick][t]) } else { m.box(c + V(0, 0, h + 0.05), V(hx + 0.1, hy + 0.1, 0.06), People.white); m.box(c + V(0, 0, h + 0.05), V(hx + 0.113, hy + 0.113, 0.016), Kit.gold, r: 0.012) }
        // The giant ball of wool, its loose end runs down the roof
        let r: Float = [0.27, 0.32, 0.36, 0.42][t], top = c + V(0, 0.02, h + rise + (t == 3 ? 0.1 : -0.02) + r * 0.86), ball = t == 3 ? glossy(rose) : rose
        if t == 3 { m.lathe(c + V(0, 0, h + 0.1), [SIMD2(0, 0), SIMD2(0.32, 0), SIMD2(0.26, 0.09), SIMD2(0, 0.09)], Kit.gold) }
        yarn(m, top, r, ball, turns: 10)
        m.put(top, z: -45) { for e: Float in t == 0 ? [1] : [-1, 1] { let d = V(e * 0.62, 0, 0.78), f = t == 3 ? Kit.gold : Kit.pale; m.rod(d * -r * 1.35 + V(0, -r * 0.3, 0), d * r * 1.75 + V(0, -r * 0.3, 0), 0.03, nil, f); m.ball(d * r * 1.8 + V(0, -r * 0.3, 0), 0.065, t == 3 ? People.teal : t == 2 ? sun : Kit.oak) } }
        if t < 3 { let a = top + V(0.2, r * 0.7, -r * 0.6), s = rise / hy; var q = a; for i in 1...8 { let f = Float(i) / 8, y = c.y + 0.16 + f * 0.42, p = V(a.x + sin(f * 7) * 0.07, y, h + rise + 0.2 - (y - c.y) * s); m.rod(q, p, 0.028, nil, rose); q = p }; m.rod(q, q + V(0.02, 0.02, -0.22), 0.028, nil, rose) }
        loom(m, V(0.58, 1.4, 0.05), turn: -8, [0.95, 1, 1.05, 1.08][t], t, t == 0 ? [cream, rose, cream, azure] : [rose, sun, azure, cream, violet, mint])
        // Dyed cloth on the line
        m.put(V(1.6, 0.74, 0.04), z: -45) {
            let k = People.post(t), w: Float = 0.42, z: Float = 0.92
            for e: Float in [-1, 1] { m.rod(V(e * w, 0, 0), V(e * w, 0, z + 0.04), 0.034, nil, k); m.ball(V(e * w, 0, z + 0.06), 0.045, t == 3 ? Kit.gold : k) }; m.rod(V(-w, 0, z), V(w, 0, z), 0.014, nil, Kit.rope)
            let ks = [[azure, sun], [rose, sun, azure], [violet, sun, mint], [azure, sun, rose]][t], n = Float(ks.count), a = w * 0.9 / n
            for (i, q) in ks.enumerated() { let x = -w * 0.9 + a * (Float(i) * 2 + 1), l = 0.26 + Float((i * 2 + 1) % 3) * 0.05
                for j in 0..<5 { m.box(V(x + (Float(j) - 2) * a * 0.37, 0.02 + (j % 2 == 0 ? 0.014 : 0), z - l), V(a * 0.23, 0.018, l), Kit.tone(q, j % 2 == 0 ? 1.04 : 0.9), r: 0.012) }
                if t > 0 { m.box(V(x, 0.045, z - l * 1.75), V(a * 0.86, 0.012, 0.025), cream, r: 0.008) }
                for e: Float in [-0.6, 0.6] { m.box(V(x + e * a, 0.03, z), V(0.014, 0.03, 0.035), Kit.pale, r: 0.006) }
            }
        }
        let bk = t == 3 ? People.white : Kit.tone(Kit.straw, 0.85), br = t == 3 ? Kit.gold : Kit.wood
        basket(m, V(1.28, 1.56, 0.05), 0.21, 0.17, bk, br, [sun, azure, rose, mint]); if t > 0 { basket(m, V(1.69, 1.36, 0.05), 0.18, 0.15, bk, br, [violet, cream, sun, azure]) }
        yarn(m, V(1.6, 1.74, 0.13), 0.09, t == 0 ? cream : rose, turns: 5); m.rod(V(1.6, 1.8, 0.07), V(1.4, 1.84, 0.065), 0.014, nil, t == 0 ? cream : rose)
        if t > 1 { People.street(m, V(0.18, 1.84, 0.03), t) }
        return m
    }

    // MARK: Warehouse

    /// A barrel that stands on p.
    static func barrel(_ m: Model, _ p: V, _ r: Float, _ h: Float, _ k: Mat = Kit.wood, _ band: Mat = Kit.iron) {
        m.lathe(p, [SIMD2(0, 0), SIMD2(r * 0.8, 0), SIMD2(r * 0.94, h * 0.25), SIMD2(r, h * 0.5), SIMD2(r * 0.94, h * 0.75), SIMD2(r * 0.8, h), SIMD2(0, h)], k, r: 0.01)
        for i in 0..<12 { let a = Float(i) * .pi / 6, d = V(cos(a), sin(a), 0) * (r + 0.006); m.rod(p + d * 0.84 + V(0, 0, h * 0.04), p + d + V(0, 0, h * 0.5), 0.007, nil, Kit.oak); m.rod(p + d + V(0, 0, h * 0.5), p + d * 0.84 + V(0, 0, h * 0.96), 0.007, nil, Kit.oak) }
        for (f, w) in [(0.16, 0.9), (0.84, 0.9), (0.4, 1), (0.6, 1)] as [(Float, Float)] { m.ring(p + V(0, 0, h * f), r * w, 0.017, band) }
        m.ring(p + V(0, 0, h), r * 0.77, 0.022, k); m.lathe(p + V(0, 0, h), [SIMD2(0, 0), SIMD2(r * 0.7, 0), SIMD2(r * 0.7, 0.014), SIMD2(0, 0.014)], Kit.pale, r: 0.004)
    }
    static let jute = Mat(color: rgb(0xD2A766), stuff: .cloth)
    /// A full sack, upright or on its side.
    static func sack(_ m: Model, _ p: V, turn: Float, _ s: Float = 1, lies: Bool = false) {
        m.put(p, z: turn, scale: s) {
            if lies { m.box(V(0, 0, 0.085), V(0.2, 0.125, 0.085), Kit.tone(jute, m.luck.any(0.9, 1.08)), r: 0.07, rough: 0.006); for e: Float in [-1, 1] { m.box(V(e * 0.19, 0, 0.085), V(0.02, 0.07, 0.03), Kit.tone(jute, 0.8), r: 0.012) } }
            else { m.melt(0.03, rough: 0.005) { m.box(V(0, 0, 0.14), V(0.15, 0.12, 0.14), jute, r: 0.08, taper: -0.9); m.rod(V(0, 0, 0.25), V(0.01, 0, 0.35), 0.035, 0.075, jute) }; m.ring(V(0, 0, 0.29), 0.045, 0.014, People.red) }
        }
    }
    /// A barn gate, its leaves pushed aside, light within.
    static func barn(_ m: Model, _ p: V, _ w: Float, _ h: Float, _ leaf: Mat, _ bar: Mat) {
        m.box(p + V(0, 0, h / 2), V(w, 0.04, h / 2), hole, r: 0.01); m.box(p + V(0, 0.012, h * 0.78), V(w * 0.9, 0.04, h * 0.17), Kit.lamp, r: 0.01); glow(m, p + V(0, 0.35, h * 0.7), 1.2)
        for e: Float in [-1, 1] {
            let q = p + V(e * (w + w * 0.46), 0.05, h / 2); m.box(q, V(w * 0.45, 0.025, h / 2), leaf, r: 0.012)
            for z in [-h / 2 + 0.05, 0, h / 2 - 0.05] { m.box(q + V(0, 0.03, z), V(w * 0.45, 0.016, 0.032), bar, r: 0.008) }; for f: Float in [-1, 1] { m.rod(q + V(-w * 0.38 * e, 0.03, f > 0 ? 0.03 : -h / 2 + 0.06), q + V(w * 0.38 * e, 0.03, f > 0 ? h / 2 - 0.06 : -0.03), 0.022, nil, bar) }
        }
        m.box(p + V(0, 0.07, h + 0.045), V(w * 2.05, 0.05, 0.05), bar, r: 0.015)
    }
    /// A fork lift that looks along y.
    static func forklift(_ m: Model, _ p: V, turn: Float, _ s: Float) {
        m.put(p, z: turn, scale: s) {
            People.wheels(m, 0.17, [-0.2, 0.17], 0.09, People.chrome); m.box(V(0, -0.02, 0.2), V(0.16, 0.3, 0.09), People.yellow, r: 0.04); m.box(V(0, -0.24, 0.32), V(0.155, 0.1, 0.11), People.yellow, r: 0.04); m.box(V(0, -0.345, 0.24), V(0.14, 0.02, 0.05), People.black)
            m.box(V(0, -0.06, 0.32), V(0.09, 0.08, 0.035), People.black); m.box(V(0, -0.13, 0.42), V(0.09, 0.025, 0.1), People.black); m.rod(V(0, 0.16, 0.28), V(0, 0.07, 0.42), 0.015, nil, People.black); m.put(V(0, 0.07, 0.42), x: 30) { m.ring(.zero, 0.055, 0.014, People.black) }
            for e: Float in [-1, 1] { m.rod(V(e * 0.14, 0.18, 0.27), V(e * 0.14, 0.1, 0.72), 0.018, nil, People.black); m.rod(V(e * 0.14, -0.27, 0.4), V(e * 0.14, -0.22, 0.72), 0.018, nil, People.black) }; m.box(V(0, -0.06, 0.73), V(0.17, 0.19, 0.022), People.teal); m.ball(V(0, -0.2, 0.78), 0.035, Kit.lamp)
            for e: Float in [-0.1, 0.1] { m.box(V(e, 0.31, 0.46), V(0.022, 0.028, 0.4), People.black, r: 0.01); m.box(V(e, 0.48, 0.17), V(0.03, 0.17, 0.014), People.chrome, r: 0.008) }; for z: Float in [0.2, 0.5, 0.85] { m.box(V(0, 0.32, z), V(0.13, 0.024, 0.024), People.black, r: 0.008) }
            crate(m, V(0, 0.52, 0.185), V(0.17, 0.15, 0.13), Kit.pale, Kit.wood)
        }
    }
    /// Shelves full of bright boxes, seen from +y.
    static func shelves(_ m: Model, _ w: Float, _ h: Float, rows: Int, _ k: Mat, _ bar: Mat) {
        let ks = [People.red, People.yellow, People.sky, Kit.pale, People.teal, People.white], n = max(2, Int(w / 0.19))
        for i in 0...2 { let x = -w + w * Float(i); for y: Float in [-0.13, 0.13] { m.box(V(x, y, h / 2), V(0.022, 0.022, h / 2), k, r: 0.008) } }
        for r in 0..<rows { let z = 0.06 + Float(r) * h / Float(rows); m.box(V(0, 0, z), V(w, 0.15, 0.02), bar, r: 0.008)
            for i in 0..<n where (i * 5 + r * 3) % 11 != 4 { let a = w / Float(n), g = m.luck.any(0.2, 0.34) * h / Float(rows), q = V(-w + a * Float(2 * i + 1), 0, z + 0.02); m.box(q + V(0, 0, g), V(a * 0.88, 0.13, g), ks[(i * 2 + r * 3) % 6], r: 0.015); m.box(q + V(0, 0.005, g), V(a * 0.16, 0.133, g + 0.003), Kit.tone(cream, 0.95), r: 0.006) }
        }
    }
    static func warehouse(_ t: Int) -> Model {
        let m = Model(); m.luck = Luck(540 + t); ground(m, 3, [Kit.tone(Kit.earth, 0.95), Kit.tone(Kit.stone, 0.82), Kit.tone(People.road, 1.1), Kit.tone(People.road, 1.3)][t])
        let c = V(1.16, 1.14, 0), hx: Float = 0.86, hy: Float = 0.9, h: Float = [0.86, 0.95, 1.1, 1.3][t], rise: Float = [0.66, 0.68, 0.74, 0.54][t], bar = [Kit.oak, People.white, Defences.white, Kit.gold][t], leaf = [Kit.wood, Mat(color: rgb(0xB8442F), stuff: .wood), Kit.tone(pine, 1.1), People.teal][t]
        if t == 0 {
            m.box(c + V(0, 0, h / 2), V(hx, hy, h / 2), Kit.oak)
            for s in 0..<2 { People.side(m, c, s) { let a = s == 0 ? hx : hy, b = s == 0 ? hy : hx; for i in 0..<12 { m.box(V(-a + a / 12 * Float(2 * i + 1), b, h / 2), V(a / 12 - 0.006, 0.03, h / 2), Kit.tone(Kit.pale, m.luck.any(0.8, 1.02)), r: 0.012) }; for e: Float in [-1, 1] { Defences.log(m, V(e * a, b, 0), V(e * a, b, h), 0.07, Kit.wood) }; m.rod(V(-a, b + 0.03, h), V(a, b + 0.03, h), 0.055, nil, Kit.oak) } }
        } else { People.block(m, c, hx, hy, h, t) }
        let wall = [Kit.pale, Kit.stone, People.brick, People.white][t], cover = [People.thatch, Defences.shingle, pine, Mat(color: rgb(0xE9F1F4), stuff: .gloss, shine: 0.5)][t]
        People.roof(m, c + V(0, 0, h), hx, hy, rise, t, cover, wall, alongY: true)
        if t == 3 { for y: Float in [-0.52, 0, 0.52] { m.put(c + V(0, y, h + rise + 0.06), y: atan2(rise, hx) * 180 / .pi) { m.box(V(0.52, 0, 0.06), V(0.3, 0.17, 0.04), Kit.gold, r: 0.02); m.box(V(0.52, 0, 0.075), V(0.27, 0.14, 0.04), People.glass, r: 0.01) } } }
        People.side(m, c, 0) {
            if t == 0 { for i in 0..<9 { let x = (Float(i) - 4) * 0.18, z = rise * (1 - abs(x) / hx); m.box(V(x, hy + 0.01, h + z / 2), V(0.08, 0.02, max(0.02, z / 2 - 0.03)), Kit.tone(Kit.pale, m.luck.any(0.8, 1)), r: 0.01) } }
            if t < 3 {
                barn(m, V(0, hy + 0.03, 0.04), 0.38, 0.72, leaf, bar)
                // The loft and the hoist before it
                let z = h + 0.1; m.box(V(0, hy + 0.02, z + 0.17), V(0.19, 0.04, 0.2), bar, r: 0.015); m.box(V(0, hy + 0.035, z + 0.17), V(0.15, 0.04, 0.16), t == 0 ? hole : Kit.lamp, r: 0.01)
                let y = hy + 0.44; m.box(V(0, hy + 0.2, z + 0.44), V(0.045, 0.34, 0.045), t == 2 ? People.black : Kit.oak, r: 0.015); m.rod(V(0, hy + 0.04, z + 0.2), V(0, hy + 0.34, z + 0.41), 0.03, nil, t == 2 ? People.black : Kit.oak)
                disc(m, V(0, y, z + 0.34), 0.075, 0.03, t == 2 ? People.yellow : Kit.iron); m.rod(V(0, y, z + 0.3), V(0, y, z), 0.016, nil, Kit.rope)
                let q = V(0, y, z - 0.33); for e: Float in [-1, 1] { m.rod(V(0, y, z), q + V(e * 0.14, 0, 0.24), 0.013, nil, Kit.rope) }; crate(m, q, V(0.15, 0.13, 0.115), Kit.pale, t == 2 ? People.red : Kit.wood)
            } else {
                m.box(V(0, hy + 0.02, 0.48), V(0.7, 0.05, 0.48), Kit.gold, r: 0.02); m.box(V(0, hy + 0.035, 0.47), V(0.66, 0.05, 0.44), hole, r: 0.01); m.box(V(0, hy + 0.045, 0.82), V(0.64, 0.05, 0.07), Kit.lamp, r: 0.01); glow(m, V(0, hy + 0.4, 0.7), 1.6)
                m.put(V(0, hy + 0.1, 0.02)) { shelves(m, 0.62, 0.74, rows: 3, People.sky, People.yellow) }
                m.put(V(0, hy + 0.2, 1.05), x: -14) { m.box(.zero, V(0.76, 0.2, 0.025), People.teal); m.box(V(0, 0.2, 0), V(0.77, 0.02, 0.035), Kit.gold) }
                People.disc(m, V(0, hy + 0.04, h + 0.16), 0.2, People.teal, Kit.gold); m.box(V(0, hy + 0.1, h + 0.16), V(0.1, 0.03, 0.09), Kit.pale); m.box(V(0, hy + 0.11, h + 0.16), V(0.025, 0.03, 0.093), cream, r: 0.008)
            }
        }
        People.side(m, c, 1) {
            if t < 3 { for x: Float in t == 0 ? [0.45] : [-0.45, 0.45] { People.window(m, V(x, hx + 0.02, 0.5), 0.14, 0.24, bar, isRound: t == 2, pane: Kit.lamp) } }
            else { m.put(V(0, hx + 0.22, 0.05)) { shelves(m, 0.8, 0.9, rows: 3, People.sky, People.yellow) }; m.put(V(0, hx + 0.24, 1.04), x: -12) { m.box(.zero, V(0.88, 0.25, 0.02), People.glass); m.box(V(0, 0.24, 0), V(0.89, 0.02, 0.03), Kit.gold) } }
        }
        // Goods in the yard
        let box = [Kit.pale, Kit.pale, Kit.pale, People.sky][t], edge = [Kit.wood, Kit.oak, People.red, People.white][t], hoop = t == 3 ? Kit.gold : Kit.iron, cask = t == 3 ? Kit.pale : Kit.wood
        let z: Float = 0.055
        crate(m, V(2.5, 2.36, z), turn: 6, V(0.21, 0.21, 0.19), box, edge); crate(m, V(2.5, 1.9, z), turn: -5, V(0.19, 0.2, 0.17), Kit.pale, Kit.wood); crate(m, V(2.51, 2.2, z + 0.37), turn: -14, V(0.17, 0.17, 0.15), t > 1 ? Kit.tone(People.yellow, 1) : Kit.pale, edge)
        if t > 0 { crate(m, V(2.5, 2.1, z + 0.67), turn: 22, V(0.11, 0.11, 0.1), t > 1 ? People.teal : Kit.pale, t == 1 ? Kit.wood : People.white) }
        if t < 3 { barrel(m, V(2.48, 1.42, z), 0.16, 0.38, cask, hoop); barrel(m, V(2.5, 1.06, z), 0.16, 0.38, cask, hoop); if t > 0 { barrel(m, V(2.49, 1.24, z + 0.39), 0.15, 0.35, cask, hoop) }; if t > 1 { barrel(m, V(2.5, 0.7, z), 0.16, 0.38, cask, hoop) } }
        barrel(m, V(2.02, 2.66, z), 0.16, 0.38, cask, hoop); barrel(m, V(2.36, 2.72, z), 0.15, 0.35, cask, hoop)
        if t < 3 { for (q, a) in [(V(0.36, 2.34, z), 84), (V(0.38, 2.74, z), 96), (V(0.72, 2.72, z), 88), (V(0.37, 2.54, z + 0.17), 90), (V(0.56, 2.73, z + 0.17), 8)].prefix(t == 0 ? 3 : 5) as ArraySlice<(V, Float)> { sack(m, q, turn: a, lies: true) }; sack(m, V(1.06, 2.72, z), turn: 20) }
        if t == 3 { forklift(m, V(1.5, 2.42, z), turn: 62, 1.08); crate(m, V(0.42, 2.62, z), turn: 8, V(0.17, 0.17, 0.15), People.yellow, People.white) }
        if t > 0 { People.street(m, V(0.2, 2.16, 0.03), t) }
        return m
    }

    // MARK: Solar field

    static let cell = Mat(color: rgb(0x003578), stuff: .plain, shine: 0.1), gap = Mat(color: rgb(0x4F86CC), stuff: .plain, shine: 0.05), glint = Mat(color: rgb(0x3F86DC), stuff: .plain, shine: 0.1)
    /// A panel that leans toward +y; p lies under its middle on the ground, w and l are half its width and length.
    static func panel(_ m: Model, _ p: V, _ w: Float, _ l: Float, _ t: Int, lean: Float = 38) {
        let frame = [Kit.pale, Kit.wood, People.chrome, Kit.gold][t], leg = [Kit.wood, Kit.oak, People.black, People.white][t], a = lean * .pi / 180, low: Float = [0.16, 0.2, 0.2, 0.22][t], mid = low + l * sin(a), nx = max(2, Int((w / 0.085).rounded())), ny = max(3, Int((l / 0.085).rounded()))
        for e: Float in [-1, 1] { let x = e * w * 0.72, yb = -l * cos(a) * 0.72, yf = l * cos(a) * 0.72
            m.rod(p + V(x, yb, 0), p + V(x, yb, mid + l * sin(a) * 0.72), 0.03, nil, leg); m.rod(p + V(x, yf, 0), p + V(x, yf, mid - l * sin(a) * 0.72), 0.03, nil, leg); m.rod(p + V(x, yf, 0.06), p + V(x, yb, mid), 0.018, nil, leg)
            if t == 1 { for y in [yb, yf] { m.box(p + V(x, y, 0.05), V(0.08, 0.08, 0.07), Kit.tone(Kit.stone, m.luck.any(0.9, 1.05)), r: 0.025, rough: 0.008) } } else if t > 1 { m.box(p + V(x, 0, 0.02), V(0.05, l * cos(a) * 0.9, 0.03), Kit.tone(Defences.white, 0.95), r: 0.015) }
        }
        m.put(p + V(0, 0, mid), x: -lean) {
            m.box(.zero, V(w, l, 0.03), frame, r: 0.015); m.box(V(0, 0, 0.022), V(w - 0.03, l - 0.03, 0.02), gap, r: 0.004)
            let cw = (w - 0.035) / Float(nx), cl = (l - 0.035) / Float(ny)
            for i in 0..<nx { for j in 0..<ny {
                let x = cw * Float(2 * i + 1 - nx), y = cl * Float(2 * j + 1 - ny)
                m.box(V(x, y, 0.036), V(cw - 0.008, cl - 0.008, 0.012), Kit.tone(cell, m.luck.any(0.92, 1.08)), r: 0.006)
            } }
            m.put(V(0, 0, 0.05), x: -90) { let b = l - 0.04; for (x, d) in t == 3 ? [(-0.1, 0.06), (0.06, 0.02)] : [(-0.05, 0.05)] as [(Float, Float)] { m.slab(.zero, [SIMD2(x * w * 4 - d + b * 0.35, -b), SIMD2(x * w * 4 + d + b * 0.35, -b), SIMD2(x * w * 4 + d - b * 0.35, b), SIMD2(x * w * 4 - d - b * 0.35, b)], 0.003, glint, r: 0.001) } }
            for e: Float in [-1, 1] { m.box(V(e * (w - 0.015), 0, 0.02), V(0.022, l, 0.04), frame, r: 0.012); m.box(V(0, e * (l - 0.015), 0.02), V(w, 0.022, 0.04), frame, r: 0.012) }
        }
    }
    /// A sun with rays that looks toward +y.
    static func sunny(_ m: Model, _ p: V, _ r: Float, _ k: Mat, _ rays: Mat) {
        for i in 0..<10 { let a = Float(i) * .pi / 5, d = V(cos(a), 0, sin(a)); m.rod(p + d * r * 1.25, p + d * r * (i % 2 == 0 ? 1.85 : 1.65), r * 0.17, r * 0.06, rays) }
        m.ball(p, V(r, r * 0.45, r), k)
    }
    static func sunflower(_ m: Model, _ p: V, _ h: Float) {
        m.rod(p, p + V(0, 0, h), 0.02, nil, People.leaf); for (e, z) in [(-1, 0.4), (1, 0.55)] as [(Float, Float)] { m.ball(p + V(e * 0.07, 0.01, h * z), V(0.07, 0.03, 0.025), People.leaf) }
        m.put(p + V(0, 0.02, h), z: -38, x: -20) { for i in 0..<10 { let a = Float(i) * .pi / 5; m.ball(V(cos(a) * 0.075, 0, sin(a) * 0.075), V(0.042, 0.018, 0.042), Mat(color: rgb(0xFFC21F), stuff: .leaf)) }; m.ball(V(0, 0.012, 0), V(0.06, 0.032, 0.06), Kit.tone(Kit.oak, 0.8)) }
    }
    static func battery(_ m: Model, _ p: V, _ h: Float, _ k: Mat, _ rim: Mat, _ full: Mat) {
        m.lathe(p, [SIMD2(0, 0), SIMD2(0.11, 0), SIMD2(0.11, h), SIMD2(0, h)], k); m.lathe(p + V(0, 0, h * 0.16), [SIMD2(0, 0), SIMD2(0.128, 0), SIMD2(0.128, h * 0.55), SIMD2(0, h * 0.55)], full, r: 0.01); for z: Float in [0.03, 1] { m.ring(p + V(0, 0, h * z), 0.1, 0.022, rim) }; m.lathe(p + V(0, 0, h), [SIMD2(0, 0), SIMD2(0.045, 0), SIMD2(0.045, 0.06), SIMD2(0, 0.06)], rim)
    }
    static func solar(_ t: Int) -> Model {
        let m = Model(); m.luck = Luck(560 + t); Kit.yard(m, 3); m.box(V(1.5, 1.5, 0.03), V(1.36, 1.36, 0.035), People.lawn, r: 0.03, rough: 0.015)
        let z: Float = 0.055, green = Mat(color: rgb(0x58E07A), stuff: .glow)
        // Mown stripes between the rows
        for i in 0..<5 where t > 0 { m.box(V(1.5, 0.42 + Float(i) * 0.54, 0.045), V(1.3, 0.13, 0.026), Kit.tone(People.lawn, 1.1), r: 0.02, rough: 0.01) }
        switch t {
        case 0:
            for (x, y) in [(0.7, 0.72), (1.72, 0.72), (0.8, 1.9)] as [(Float, Float)] { panel(m, V(x, y, z), 0.46, 0.42, 0) }
            // A chest with the battery and a lamp on a post
            crate(m, V(2.5, 1.0, z), turn: 0, V(0.2, 0.24, 0.17), Kit.pale, Kit.oak); m.box(V(2.5, 1.0, z + 0.37), V(0.23, 0.27, 0.035), Kit.wood); m.rod(V(2.46, 1.5, 0), V(2.46, 1.5, 0.95), 0.04, nil, Kit.wood); m.rod(V(2.46, 1.46, 0.9), V(2.46, 1.8, 0.9), 0.03, nil, Kit.wood); Kit.lantern(m, V(2.46, 1.76, 0.76), 1.2)
            sunny(m, V(2.46, 1.5, 1.18), 0.13, Kit.pale, Kit.wood)
            for (x, y, h) in [(1.8, 1.7, 0.5), (1.98, 1.86, 0.62), (1.76, 2.0, 0.44), (2.1, 2.1, 0.5)] as [(Float, Float, Float)] { sunflower(m, V(x, y, z), h) }; for (x, y, h) in [(2.3, 2.3, 0.56), (2.06, 2.36, 0.46), (1.72, 2.26, 0.56)] as [(Float, Float, Float)] { sunflower(m, V(x, y, z), h) }; People.bush(m, V(2.58, 2.5, z), 0.9, bloom: People.petals[0]); People.bush(m, V(0.5, 2.66, z), 0.7, bloom: People.petals[1]); People.bench(m, V(1.5, 2.66, z), turn: 0, 0)
        case 1:
            for y: Float in [0.68, 1.72] { for x: Float in [0.66, 1.56] { panel(m, V(x, y, z), 0.42, 0.4, 1) } }
            Kit.block(m, V(2.5, 0.75, 0.03), 0.27, 0.5, rows: 3, across: 2); People.roof(m, V(2.5, 0.75, 0.53), 0.29, 0.29, 0.26, 1, Defences.tile, Kit.stone, alongY: true); People.door(m, V(2.5, 1.02, z), 0.11, 0.38, Kit.wood, Kit.pale); sunny(m, V(2.5, 1.0, 1.02), 0.12, People.yellow, People.yellow)
            People.path(m, V(2.5, 1.2, z), V(2.5, 2.8, z), 1); People.street(m, V(2.76, 2.1, 0.03), 1)
            for (x, h) in [(0.4, 0.42), (0.62, 0.5), (0.84, 0.4), (1.06, 0.48), (1.28, 0.42), (1.5, 0.5), (1.72, 0.4)] as [(Float, Float)] { sunflower(m, V(x, 2.55, z), h) }
        case 2:
            for y: Float in [0.6, 1.5, 2.4] { for x: Float in [0.6, 1.4] { panel(m, V(x, y, z), 0.37, 0.37, 2) } }
            m.box(V(2.45, 0.85, 0.05), V(0.36, 0.5, 0.05), Kit.tone(Defences.white, 0.9)); m.box(V(2.42, 0.85, 0.45), V(0.27, 0.4, 0.36), People.white, r: 0.04); m.box(V(2.42, 0.85, 0.83), V(0.3, 0.43, 0.035), People.red)
            People.side(m, V(2.42, 0.85, 0), 1) { for x: Float in [-0.2, 0.2] { m.box(V(x, 0.275, 0.45), V(0.17, 0.015, 0.29), Kit.tone(People.white, 0.9), r: 0.01); for i in 0..<4 { m.box(V(x, 0.29, 0.24 + Float(i) * 0.055), V(0.11, 0.01, 0.012), People.black, r: 0.004) }; for i in 0..<3 { m.box(V(x - 0.07 + Float(i) * 0.07, 0.29, 0.62), V(0.024, 0.014, 0.05), green, r: 0.006) } } }
            People.side(m, V(2.42, 0.85, 0), 0) { sunny(m, V(0, 0.42, 0.5), 0.11, People.yellow, People.yellow) }
            m.rod(V(1.82, 0.6, 0.12), V(2.2, 0.6, 0.12), 0.03, nil, People.rubber); for y: Float in [1.5, 2.4] { m.rod(V(1.8, y, 0.09), V(2.1, y, 0.09), 0.025, nil, People.rubber) }; m.rod(V(2.1, 0.7, 0.09), V(2.1, 2.4, 0.09), 0.025, nil, People.rubber)
            People.path(m, V(2.5, 1.5, z), V(2.5, 2.8, z), 2); People.street(m, V(2.76, 2.2, 0.03), 2); People.bush(m, V(2.2, 2.68, z), 0.6, bloom: People.petals[0])
        default:
            for y: Float in [0.54, 1.42, 2.3] { for x: Float in [0.5, 1.14, 1.78] { panel(m, V(x, y, z), 0.305, 0.37, 3, lean: 36) } }
            // The glass house with its batteries
            let c = V(2.48, 0.72, 0), a: Float = 0.3, b: Float = 0.48, h: Float = 0.85
            m.box(c + V(0, 0, 0.06), V(a + 0.07, b + 0.07, 0.06), People.white); m.box(c + V(-0.05, -0.05, h / 2 + 0.06), V(a - 0.06, b - 0.06, h / 2 - 0.06), People.glass, r: 0.01)
            for y: Float in [-0.31, 0, 0.31] { battery(m, c + V(0.17, y, 0.12), 0.52, People.night, Kit.gold, green) }; battery(m, c + V(-0.13, 0.36, 0.12), 0.52, People.night, Kit.gold, green)
            for (x, y) in [(-1, -1), (1, -1), (-1, 1), (1, 1), (1, 0.33), (1, -0.33)] as [(Float, Float)] { m.rod(c + V(x * a, y * b, 0.1), c + V(x * a, y * b, h), 0.024, nil, Kit.gold) }
            m.box(c + V(0, 0, h + 0.03), V(a + 0.09, b + 0.09, 0.045), People.white); m.box(c + V(0, 0, h + 0.03), V(a + 0.102, b + 0.102, 0.014), Kit.gold, r: 0.01); m.put(c + V(0, 0, h + 0.1), z: -45) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.15, 0), SIMD2(0.06, 0.1), SIMD2(0, 0.1)], Kit.gold); sunny(m, V(0, 0, 0.42), 0.19, Kit.gold, Kit.gold) }
            m.lamps.append(Lamp(at: c + V(0.2, 0.2, 0.6), color: V(0.8, 2.4, 1.2), reach: 1))
            People.path(m, V(2.5, 1.4, z), V(2.5, 2.8, z), 3); People.street(m, V(2.78, 1.9, 0.03), 3); People.street(m, V(2.2, 2.8, 0.03), 3); for (i, q) in [V(2.2, 1.9, z), V(2.24, 2.5, z), V(2.76, 2.4, z)].enumerated() { People.bush(m, q, 0.45, bloom: People.petals[i]) }
        }
        return m
    }
}
