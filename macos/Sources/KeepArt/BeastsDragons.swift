import CoreGraphics
import simd

/// What both dragons have: a body of one curve from neck to tail, wings with an elbow, and a breath.
enum Drake {
    static func curve(_ q: [V], _ t: Float) -> V { let u = 1 - t, a = q[0] * (u * u * u), b = q[1] * (3 * u * u * t), c = q[2] * (3 * u * t * t); return a + b + c + q[3] * (t * t * t) }
    static func along(_ m: Model, _ q: [V], _ r0: Float, _ r1: Float, _ n: Int, _ mat: Mat) {
        for i in 0..<n { let t = Float(i) / Float(n), u = Float(i + 1) / Float(n); m.rod(curve(q, t), curve(q, u), mix(r0, r1, t), mix(r0, r1, u), mat) }
    }
    /// From behind the hips down to the ground and along it, or through the air; `sway` turns its end to the left.
    static func tail(_ c: Creature, _ from: V, _ long: Float, rise: Float = 0) -> [V] {
        let a = c.place(from), e = c.p.sway * .pi / 180, d = V(-cos(e), sin(e), 0), side = V(-d.y, d.x, 0)
        // In the air it trails behind in a wave
        if c.p.isAloft { let u = sin(c.p.tail * .pi / 180) * long; return [a, a + V(-long * 0.35, 0, -0.06 - u * 0.25), a + d * long * 0.7 - side * long * 0.16 + V(0, 0, -0.1 + u * 0.2), a + d * long + V(0, 0, u)] }
        return [a, V(a.x - long * 0.3, a.y, max(0.1, a.z - 0.12)), V(a.x, a.y, 0.03) + d * long * 0.6 - side * long * 0.24, V(a.x, a.y, 0.07 + rise) + d * long + side * long * 0.06]
    }
    /// The bat's wing, larger and swept back: skin between an arm and four fingers. `edge` is laid along its hem.
    static func wing(_ m: Model, _ p: Stance, _ s: Float, _ at: V, _ size: Float, _ skin: Mat, _ bone: Mat, _ hem: (V, V) -> Void) {
        func flat(_ o: [SIMD2<Float>]) { m.put(.zero, x: -90 * s) { m.slab(.zero, o.map { SIMD2($0.x, $0.y) }, 0.013, skin, r: 0.01) } }
        func v(_ q: SIMD2<Float>) -> V { V(q.x, s * q.y, 0) }
        m.put(V(at.x, s * at.y, at.z), z: s * p.sweep) { m.put(.zero, x: s * p.wing, scale: size) {
            let a = [SIMD2<Float>(0.08, 0), SIMD2(0.15, 0.3), SIMD2(-0.36, 0.3), SIMD2(-0.24, 0.16), SIMD2(-0.28, 0.0)]
            flat(a); m.rod(V(0.06, 0, 0.005), V(0.15, s * 0.3, 0.005), 0.05, 0.036, bone); hem(v(a[2]), v(a[3])); hem(v(a[3]), v(a[4]))
            m.put(V(0, s * 0.3, 0), x: s * p.tip) {
                let o = [SIMD2<Float>(0.15, 0), SIMD2(0.12, 0.3), SIMD2(-0.08, 0.62), SIMD2(-0.11, 0.4), SIMD2(-0.32, 0.42), SIMD2(-0.25, 0.22), SIMD2(-0.42, 0.18), SIMD2(-0.36, 0)]
                flat(o)
                for (x, y) in [(o[0], o[1]), (o[1], o[2]), (o[0], o[4]), (o[0], o[6])] { m.rod(v(x), v(y), 0.03, 0.013, bone) }
                for (x, y) in [(2, 3), (3, 4), (4, 5), (5, 6), (6, 7)] { hem(v(o[x]), v(o[y])) }
                m.rod(V(0.14, 0, 0.01), V(0.25, s * 0.01, 0.06), 0.032, 0.005, Beasts.claw)
            }
        } }
    }
    /// Out of the mouth along x, wider and darker with the way.
    static func breath(_ m: Model, _ long: Float, _ hues: [UInt32], _ extra: (Float, V) -> Void) {
        guard long > 0 else { return }
        let glow = hues.map { Mat(color: rgb($0), stuff: .glow) }, n = 9
        m.melt(0.05, rough: 0.012) { for i in 0..<n {
            let t = (Float(i) + 0.3) / Float(n), r = 0.035 + 0.15 * t * min(1, long), x = t * long, k = min(hues.count - 1, Int(t * Float(hues.count)))
            m.ball(V(x, 0, 0), V(r * 1.1, r, r), glow[k])
            for j in 0..<5 { let a = Float(j) * 1.257 + Float(i) * 0.7, d = V(0, cos(a), sin(a)) * r; m.rod(V(x, 0, 0) + d * 0.72, V(x + 0.07 + 0.1 * t, 0, 0) + d * 1.5, r * 0.42, 0.008, glow[min(hues.count - 1, k + (j % 2))]) }
        } }
        for i in 0..<12 { let a = Float(i) * 2.4, t = 0.35 + 0.065 * Float(i); extra(t, V(t * long, cos(a) * 0.24 * t, sin(a) * 0.24 * t)) }
    }
    /// As high over its shadow as the owl; `dress` works in the beast's own measure, hence `size`.
    static let aloft: Float = 0.7
    static func high(_ size: Float) -> Float { aloft * 32 / (Light.point * Light.up.z * size) }
    /// Lifts a stance into the air, its legs drawn in under the body, wherever that leans.
    static func fly(_ p: inout Stance, _ b: Bones) {
        p.isAloft = true; p.body.z += high(b.size)
        let c = Creature(Model(), p, b), long = b.upper + b.lower
        for i in 0..<4 {
            let s: Float = i % 2 == 0 ? 1 : -1, isFore = i < 2, to = c.place(V(isFore ? 2 * b.long : 0, s * b.wide, 0) + (isFore ? V(-0.34, s * 0.06, -0.52) : V(-0.72, s * 0.08, -0.42)) * long)
            p.feet[i] = Foot(x: to.x - (isFore ? b.long : -b.long), y: to.y - s * b.wide * 1.1, z: to.z, tip: isFore ? 42 : 62)
        }
    }
    /// A beat of the wings, `n` of 8: the ends follow the arms, and the body rises as they come down.
    static func beat(_ p: inout Stance, _ n: Int) {
        let a = Float(n) / 8 * 2 * .pi
        p.wing = 20 + 33 * cos(a); p.tip = -8 + 30 * sin(a); p.body.z -= 0.05 * cos(a + 0.5); p.sway = 15 * sin(a); p.tail = 4 - 12 * cos(a)
    }
}

/// Long and slender, flying with its short legs drawn in: ice all along its back, a crown of it on its head, and rime on the hems of its wings.
enum FrostWyrm {
    static let beast = Beast(name: "wyrm", box: CGRect(x: -165, y: -135, width: 330, height: 290), bones: bones, stance: stance, dress: dress, aloft: Drake.aloft + 0.08, turned: 24)
    static let bones = Bones(long: 0.36, high: 0.36, wide: 0.13, upper: 0.2, lower: 0.19, thick: 0.05, paw: V(0.085, 0.07, 0.036), neck: V(1.08, 0, 0.5), skull: 1.05, size: 1.42)
    static func stance(_ f: Moment) -> Stance {
        var p = Stance(); p.wing = 26; p.tip = -18; p.sweep = 12; p.sway = 10; p.nod = 8; p.pitch = -4
        switch f {
        case .stand: p.look = 6
        case .walk(let n): Drake.beat(&p, n); p.pitch = 4; p.head = V(0.05, -0.04 * sin(Float(n) / 4 * .pi), -0.08)
        case .strike(let n):
            switch n {
            case 0: p.body = V(-0.05, 0, 0.04); p.pitch = -10; p.head = V(-0.14, 0, 0.06); p.nod = -2; p.wing = 44; p.tip = 4
            case 1: p.body = V(-0.1, 0, 0.08); p.pitch = -18; p.head = V(-0.34, 0, 0.08); p.nod = -12; p.jaw = 0.5; p.wing = 60; p.tip = 14; p.sway = 24; p.tail = -14
            case 2: p.body = V(0.1, 0, -0.02); p.pitch = 6; p.head = V(0.02, 0, -0.12); p.nod = 26; p.jaw = 1; p.wing = 30; p.tip = 22; p.sway = -10; p.tail = 14; p.breath = 0.95
            case 3: p.body = V(0.08, 0, -0.02); p.pitch = 5; p.head = V(0, 0, -0.14); p.nod = 27; p.jaw = 0.8; p.wing = 2; p.tip = -14; p.sway = -4; p.tail = 8; p.breath = 0.55
            default: p.head.z = -0.04; p.pitch = 0; p.nod = 10; p.jaw = 0.2; p.wing = -12; p.tip = -22
            }
        case .fallen: p.isAsleep = true; p.body.z = -0.235; p.head = V(-0.12, 0.2, -0.5); p.nod = 4; p.look = 22; p.sweep = 66; p.wing = -12; p.tip = -12; p.sway = 62; p.pitch = 0; p.feet = [Foot(x: 0.1, y: 0.06), Foot(x: 0.08, y: -0.06), Foot(x: 0.06, y: 0.1), Foot(x: 0.02, y: -0.1)]
        }
        if f != .fallen { Drake.fly(&p, bones) }
        return p
    }
    static func dress(_ c: Creature) {
        let m = c.m, p = c.p, b = c.b
        let ice = Mat(color: rgb(0x4FA3DC), stuff: .skin, shine: 0.7), deep = Mat(color: rgb(0x2A62AE), stuff: .skin, shine: 0.6), pale = Mat(color: rgb(0xD9F3FC), stuff: .skin, shine: 0.6), glass = Mat(color: rgb(0xA8EBFF), stuff: .gloss, shine: 1), rime = Mat(color: rgb(0xF6FDFF), stuff: .gloss, shine: 0.7), skin = Mat(color: rgb(0x86C6EC), stuff: .skin, shine: 0.4)
        func shard(_ a: V, _ d: V, _ l: Float, _ r: Float, _ mat: Mat) { m.melt(0.004) { m.rod(a - d * 0.03, a + d * l * 0.35, r * 0.8, r, mat); m.rod(a + d * l * 0.35, a + d * l, r, 0.004, mat) } }
        c.legs(ice, deep, pale, thigh: 1.8, claws: 0.06)
        let tail = Drake.tail(c, V(-0.08, 0, 0.02), 1.15, rise: p.isAsleep ? 0 : 0.14)
        m.melt(0.05) { Drake.along(m, tail, 0.125, 0.022, 12, ice) }
        for i in 1..<9 { let t = Float(i) / 9; shard(Drake.curve(tail, t) + V(0, 0, 0.1 * (1 - t)), simd_normalize(V(-0.55, 0, 1)), 0.2 - 0.1 * t, 0.042 - 0.02 * t, i % 2 == 0 ? glass : rime) }
        for k in -1...1 { shard(tail[3], simd_normalize(simd_normalize(tail[3] - tail[2]) + V(0, 0, 0.3 + Float(k) * 0.75)), 0.24, 0.045, glass) }
        c.body {
            let h = b.neck + p.head, neck = [V(0.72, 0, 0.03), V(1.05, 0, 0.1), V(h.x - 0.34, h.y * 0.7, h.z + (p.isAsleep ? 0.16 : 0.1)), h + V(-0.03, 0, -0.01)]
            m.melt(0.09) { m.ball(V(0, 0, 0), V(0.19, 0.15, 0.15), ice); m.rod(V(0, 0, 0.0), V(0.38, 0, 0.05), 0.135, 0.14, ice); m.ball(V(0.68, 0, 0.02), V(0.21, 0.165, 0.18), ice); m.rod(V(0.38, 0, 0.05), V(0.68, 0, 0.04), 0.14, 0.15, ice); Drake.along(m, neck, 0.14, 0.085, 10, ice) }
            // Pale plates from the throat to the belly
            for i in 0..<13 { let t = Float(i) / 13, a = Drake.curve(neck, t), d = simd_normalize(Drake.curve(neck, t + 0.05) - a), low = V(d.z, 0, -d.x), r = mix(0.14, 0.085, t); m.rod(a + low * r * 0.55 + V(0, r * 0.5, 0), a + low * r * 0.55 - V(0, r * 0.5, 0), r * 0.56, r * 0.56, pale) }
            for i in 0..<7 { let x = 0.02 + Float(i) * 0.1; m.rod(V(x, 0.06, -0.085), V(x, -0.06, -0.085), 0.075, 0.075, pale) }
            // The ridge of crystals, highest over the shoulders
            for i in 0..<8 { let x = -0.06 + Float(i) * 0.105, l = 0.2 + 0.12 * sin(Float(i) / 7 * .pi); shard(V(x, 0, 0.16), simd_normalize(V(-0.45, 0, 1)), l, 0.052, i % 2 == 0 ? glass : rime); for s in [Float(1), -1] where i % 2 == 1 { shard(V(x, s * 0.08, 0.13), simd_normalize(V(-0.4, s * 0.8, 1)), l * 0.55, 0.036, glass) } }
            for i in 1..<9 { let t = Float(i) / 9, a = Drake.curve(neck, t), d = simd_normalize(Drake.curve(neck, t + 0.05) - a), up = V(-d.z, 0, d.x); shard(a + up * mix(0.12, 0.07, t), simd_normalize(up - d * 0.6), 0.2 - 0.07 * t, 0.042, i % 2 == 0 ? rime : glass) }
            for s in [Float(1), -1] { Drake.wing(m, p, s, V(0.66, 0.1, 0.13), p.isAloft ? 1.4 : 1.02, skin, deep) { a, z in
                m.melt(0.015, rough: 0.01) { m.rod(a, z, 0.026, 0.026, rime) }
                for k in 0..<3 { let q = a + (z - a) * (Float(k) + 0.5) / 3; m.rod(q, q + V(-0.07 - 0.03 * Float(k % 2), 0.012 * s, 0), 0.02, 0.003, glass) }
            } }
        }
        c.head {
            m.melt(0.04) { m.ball(.zero, V(0.135, 0.12, 0.11), ice); m.rod(V(0.07, 0, -0.005), V(0.3, 0, -0.045), 0.085, 0.05, ice); m.rod(V(0.05, 0, 0.075), V(0.2, 0, 0.035), 0.04, 0.02, deep) }
            for s in [Float(1), -1] { m.ball(V(0.335, s * 0.03, -0.02), V(0.014, 0.013, 0.012), Beasts.night); m.rod(V(0.27, s * 0.035, -0.07), V(0.275, s * 0.037, -0.13), 0.014, 0.003, Beasts.tooth) }
            c.jaw(V(0.05, 0, -0.075), 0.23, 0.046, pale)
            for s in [Float(1), -1] { for (k, l) in [Float(0.34), 0.27, 0.19].enumerated() { shard(V(-0.05 - Float(k) * 0.01, s * (0.055 + 0.03 * Float(k)), 0.07 - Float(k) * 0.05), simd_normalize(V(-1, s * (0.25 + 0.4 * Float(k)), 0.75 - 0.5 * Float(k))), l, 0.04, k == 1 ? rime : glass) } }
            shard(V(0.0, 0, 0.1), simd_normalize(V(-0.5, 0, 1)), 0.2, 0.036, glass)
            c.eyes(V(0.105, 0.078, 0.035), 0.036, 0xBDFBFF, brow: deep, out: 34)
            m.put(V(0.3, 0, -0.1), y: p.jaw * 8) { Drake.breath(m, p.breath, [0xF4FDFF, 0xC8F2FF, 0x8FDCFA, 0x66BFF0]) { t, at in shard(at, simd_normalize(V(1, at.y, at.z)), 0.08 + 0.08 * t, 0.024, rime) } }
            if p.breath > 0 { m.lamps.append(Lamp(at: m.place(V(0.45, 0, -0.1)), color: V(0.5, 1.2, 2.0), reach: 1.1)) }
            c.snore(V(0.42, 0.05, 0.0), 0.055)
        }
    }
}

/// Heavy and broad, red with gold on it; the fire inside shines through the plates of its throat and belly.
enum EmberDragon {
    static let beast = Beast(name: "dragon", box: CGRect(x: -165, y: -135, width: 330, height: 300), bones: bones, stance: stance, dress: dress, aloft: Drake.aloft + 0.04, turned: 24)
    static let bones = Bones(long: 0.3, high: 0.45, wide: 0.21, upper: 0.24, lower: 0.23, thick: 0.095, paw: V(0.13, 0.11, 0.055), neck: V(0.96, 0, 0.5), skull: 1.3, size: 1.5)
    static func stance(_ f: Moment) -> Stance {
        var p = Stance(); p.wing = 28; p.tip = -20; p.sweep = 6; p.sway = 12; p.nod = 12; p.pitch = -8
        switch f {
        case .stand: p.look = 6
        case .walk(let n): Drake.beat(&p, n); p.pitch = 2; p.head = V(0.02, 0, -0.06); p.nod = 14
        case .strike(let n):
            switch n {
            case 0: p.body = V(-0.04, 0, 0.04); p.pitch = -16; p.head = V(-0.08, 0, 0.06); p.nod = 2; p.wing = 46; p.tip = 2
            case 1: p.body = V(-0.06, 0, 0.08); p.pitch = -28; p.head = V(-0.16, 0, 0.06); p.nod = -10; p.jaw = 0.5; p.wing = 62; p.tip = 12; p.sway = 24; p.tail = -12
            case 2: p.body = V(0.1, 0, -0.02); p.pitch = 4; p.head = V(0.04, 0, -0.12); p.nod = 28; p.jaw = 1; p.wing = 32; p.tip = 20; p.sway = -8; p.tail = 14; p.breath = 0.95
            case 3: p.body = V(0.08, 0, -0.01); p.pitch = 3; p.head = V(0.02, 0, -0.14); p.nod = 29; p.jaw = 0.8; p.wing = 2; p.tip = -14; p.sway = -2; p.tail = 8; p.breath = 0.55
            default: p.body.x = 0.03; p.pitch = -4; p.nod = 14; p.jaw = 0.25; p.wing = -12; p.tip = -24
            }
        case .fallen: p.isAsleep = true; p.body.z = -0.24; p.head = V(-0.04, 0.12, -0.55); p.nod = 4; p.look = 18; p.sweep = 62; p.wing = -4; p.tip = -22; p.sway = 64; p.pitch = 0; p.feet = [Foot(x: 0.16, y: 0.06), Foot(x: 0.13, y: -0.06), Foot(x: 0.04, y: 0.14), Foot(x: 0, y: -0.14)]
        }
        if f != .fallen { Drake.fly(&p, bones) }
        return p
    }
    static func dress(_ c: Creature) {
        let m = c.m, p = c.p, b = c.b
        let red = Mat(color: rgb(0xC2302A), stuff: .skin, shine: 0.45), deep = Mat(color: rgb(0x7C1A24), stuff: .skin, shine: 0.35), gold = Mat(color: rgb(0xF2A930), stuff: .metal, shine: 0.45), skin = Mat(color: rgb(0xE8743A), stuff: .skin, shine: 0.3), horn = Mat(color: rgb(0xF4DDA8), stuff: .gloss, shine: 0.4)
        // Asleep, the fire burns low
        func ember(_ t: Float) -> Mat { let a = p.isAsleep ? rgb(0xC8502A) : rgb(0xFF7A1E), b = p.isAsleep ? rgb(0xE87F3A) : rgb(0xFFD257); return Mat(color: simd_mix(a, b, V(repeating: min(1, t + p.breath * 0.3 + p.jaw * 0.2))), stuff: .glow) }
        c.legs(red, red, deep, thigh: 1.7, claws: 0.085)
        let tail = Drake.tail(c, V(-0.14, 0, 0.02), 1.0)
        m.melt(0.07) { Drake.along(m, tail, 0.19, 0.04, 11, red) }
        for i in 0..<9 { let t = Float(i) / 9, a = Drake.curve(tail, t) + V(0, 0, mix(0.17, 0.05, t)); m.rod(a, a + V(-0.11, 0, 0.15 - 0.06 * t), 0.06 - 0.03 * t, 0.006, gold) }
        m.melt(0.02) { let d = simd_normalize(tail[3] - tail[2]), s = V(-d.y, d.x, 0); m.rod(tail[3], tail[3] + d * 0.22 + V(0, 0, 0.05), 0.06, 0.006, gold); for k in [Float(1), -1] { m.rod(tail[3], tail[3] + d * 0.06 + s * k * 0.17 + V(0, 0, 0.04), 0.05, 0.006, gold) } }
        c.body {
            let h = b.neck + p.head, neck = [V(0.58, 0, 0.08), V(0.86, 0, 0.14), V(h.x - 0.24, h.y * 0.7, h.z + (p.isAsleep ? 0.12 : -0.02)), h + V(-0.04, 0, -0.02)]
            m.melt(0.12) { m.ball(V(-0.02, 0, 0.0), V(0.26, 0.25, 0.23), red); m.ball(V(0.26, 0, 0.0), V(0.34, 0.29, 0.27), red); m.ball(V(0.54, 0, 0.04), V(0.25, 0.25, 0.26), red); Drake.along(m, neck, 0.21, 0.125, 8, red) }
            for i in 0..<9 { let t = Float(i) / 9, a = Drake.curve(neck, t), d = simd_normalize(Drake.curve(neck, t + 0.05) - a), low = V(d.z, 0, -d.x), r = mix(0.21, 0.125, t); m.rod(a + low * r * 0.56 + V(0, r * 0.6, 0), a + low * r * 0.56 - V(0, r * 0.6, 0), r * 0.52, r * 0.52, ember(0.2 + 0.6 * t)) }
            for i in 0..<7 { let x = 0.0 + Float(i) * 0.105, w = 0.1 + 0.05 * sin(Float(i) / 6 * .pi); m.rod(V(x, w + 0.05, -0.13), V(x, -w - 0.05, -0.13), 0.115, 0.115, ember(0.55 - abs(Float(i) - 3) * 0.16)) }
            // Gold plates stand along its back, and scales of gold lie on shoulders and flanks
            for i in 0..<8 { let x = -0.14 + Float(i) * 0.11, z = 0.2 + 0.07 * sin(Float(i) / 7 * .pi); m.rod(V(x, 0, z), V(x - 0.11, 0, z + 0.19), 0.066, 0.006, gold) }
            for i in 1..<7 { let t = Float(i) / 7, a = Drake.curve(neck, t), d = simd_normalize(Drake.curve(neck, t + 0.05) - a), up = V(-d.z, 0, d.x), at = a + up * mix(0.19, 0.11, t); m.rod(at, at + (up - d * 0.7) * 0.14, 0.055, 0.006, gold) }
            for s in [Float(1), -1] { for i in 0..<11 { let x = -0.12 + Float(i % 6) * 0.13 + (i > 5 ? 0.065 : 0), z: Float = i > 5 ? 0.13 : 0.04, k = (x - 0.26) / 0.44, y = 0.285 * max(0.2, 1 - k * k - z * z / 0.09).squareRoot(); m.ball(V(x, s * y, z), V(0.045, 0.016, 0.034), i > 5 ? gold : Kit.tone(red, 0.72)) } }
            for s in [Float(1), -1] { Drake.wing(m, p, s, V(0.5, 0.15, 0.2), p.isAloft ? 1.5 : 1.14, skin, deep) { a, z in m.rod(a, z, 0.017, 0.017, deep) } }
        }
        c.head {
            m.melt(0.05) { m.ball(.zero, V(0.15, 0.14, 0.125), red); m.rod(V(0.08, 0, -0.01), V(0.25, 0, -0.045), 0.1, 0.075, red); for s in [Float(1), -1] { m.ball(V(0.29, s * 0.04, 0.01), V(0.035, 0.03, 0.028), red) } }
            m.rod(V(0.27, 0, 0.03), V(0.25, 0, 0.13), 0.034, 0.005, horn)
            for s in [Float(1), -1] {
                m.ball(V(0.322, s * 0.042, 0.016), V(0.012, 0.012, 0.01), ember(0.5)); m.rod(V(0.25, s * 0.055, -0.09), V(0.255, s * 0.058, -0.16), 0.019, 0.004, Beasts.tooth)
                m.melt(0.02) { m.rod(V(-0.05, s * 0.075, 0.08), V(-0.2, s * 0.14, 0.17), 0.05, 0.036, horn); m.rod(V(-0.2, s * 0.14, 0.17), V(-0.34, s * 0.13, 0.31), 0.036, 0.006, horn) }
                for k in 0..<3 { m.rod(V(-0.05, s * 0.115, 0.02 - Float(k) * 0.05), V(-0.17, s * (0.2 - 0.02 * Float(k)), 0.03 - Float(k) * 0.07), 0.038, 0.005, gold) }
            }
            c.jaw(V(0.06, 0, -0.1), 0.2, 0.062, red)
            c.eyes(V(0.12, 0.088, 0.04), 0.04, 0xFFE14A, brow: deep, out: 34)
            m.put(V(0.28, 0, -0.13), y: p.jaw * 8) { Drake.breath(m, p.breath, [0xFFF6C8, 0xFFD24A, 0xFF962A, 0xF2542A]) { t, at in m.ball(at, 0.02 + 0.012 * t, Mat(color: rgb(0xFFC23A), stuff: .glow)) } }
            if p.breath > 0 { m.lamps.append(Lamp(at: m.place(V(0.45, 0, -0.1)), color: V(3.2, 1.5, 0.4), reach: 1.3)) }
            c.snore(V(0.4, 0.06, 0.02), 0.055)
        }
    }
}
