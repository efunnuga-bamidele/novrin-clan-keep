import CoreGraphics
import simd

/// The machines of the Iron Works, a set of their own: a flying drone and a tank.
enum Machines {
    static let folk = [Drone.folk, Tank.folk]
    static var all: [Look] { Troops.looks(folk) }

    /// Neither has legs or arms, so only the size counts.
    static func build(_ size: Float) -> Build { Build(hip: 0, legs: 0, thigh: 0, shin: 0, thick: 0, shoe: .zero, shoulder: .zero, upper: 0, lower: 0, head: .zero, size: size) }
    /// The fire of a gun that looks along x, `s` from 0 to 1.
    static func flash(_ m: Model, _ at: V, _ s: Float, _ size: Float) {
        let white = Mat(color: rgb(0xFFF4C0), stuff: .glow), fire = Mat(color: rgb(0xFFA52E), stuff: .glow)
        m.put(at, scale: size * s) {
            m.melt(0.03) {
                m.ball(V(0.1, 0, 0), V(0.14, 0.1, 0.1), fire); m.rod(.zero, V(0.42, 0, 0), 0.07, 0.008, fire)
                for k in 0..<6 { let a = Float(k) / 6 * 2 * .pi + 0.4; m.rod(.zero, V(0.16, cos(a) * 0.23, sin(a) * 0.23), 0.055, 0.008, fire) }
            }
            m.ball(V(0.13, 0.03, 0.05), V(0.12, 0.08, 0.08), white)
        }
        m.lamps.append(Lamp(at: m.place(at + V(0.2, 0, 0.1) * size), color: V(3.4, 2.0, 0.7) * s, reach: 0.9))
    }
}

enum Drone {
    static let folk = Folk(name: "drone", box: CGRect(x: -58, y: -52, width: 120, height: 132), build: Machines.build(1.16), pose: pose, dress: dress, flies: true)

    /// `cover.x` here: how far the rotors have turned, in eighths; `aim.x`: how far the gun is pushed back.
    static func pose(_ f: Frame) -> Pose {
        var p = Pose()
        p.aim = .zero; p.cover = V(0.5, 0, 0); p.hip.z = 1.02
        switch f {
        case .stand: break
        case .walk(let n):
            // It leans into its way and rocks from side to side
            let a = Float(n) / 8 * 2 * .pi
            p.cover.x = Float(n); p.hip.z += 0.035 * sin(a); p.lean = 17 + 2 * cos(a); p.roll = 6 * cos(a); p.sway = 0.05 + 0.03 * sin(a)
        case .strike(let n):
            p.cover.x = Float(n) * 1.5 + 0.5; p.lean = 6
            switch n {
            case 0: p.hip.z += 0.01; p.lean = 5
            case 1: p.hip.z -= 0.02; p.lean = 10
            case 2: p.hip += V(-0.06, 0, 0.03); p.lean = -5; p.hit = 1; p.aim.x = 0.07; p.sway = -0.03
            case 3: p.hip += V(-0.04, 0, 0.03); p.lean = -1; p.hit = 0.55; p.aim.x = 0.04
            default: p.hip += V(-0.01, 0, 0.01); p.lean = 3; p.hit = 0.2
            }
        }
        return p
    }

    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, cream = Modern.cream, brass = Modern.brass, steel = Modern.steel, soot = Modern.soot
        var own = f.clan; own.stuff = .metal; own.shine = 0.35
        m.put(p.hip, y: p.lean, x: p.roll) {
            // Wooden arms with a ring round each rotor
            for (k, (x, y)) in [(Float(0.37), Float(0.39)), (0.37, -0.39), (-0.37, 0.39), (-0.37, -0.39)].enumerated() {
                let at = V(x, y, 0.36)
                m.rod(V(x * 0.35, y * 0.35, 0.05), at - V(0, 0, 0.03), 0.045, 0.036, Kit.wood); m.ring(at + V(0, 0, 0.03), 0.215, 0.03, own)
                m.rod(at - V(0, 0, 0.07), at + V(0, 0, 0.05), 0.052, 0.04, steel)
                // Opposite rotors turn opposite ways
                m.put(at + V(0, 0, 0.055), z: (k == 0 || k == 3 ? 45 : -45) * p.cover.x + Float(k) * 20) {
                    for b in 0..<3 { m.put(.zero, z: Float(b) * 120) { m.put(V(0.1, 0, 0), x: k == 0 || k == 3 ? 14 : -14) { m.ball(.zero, V(0.1, 0.042, 0.011), Kit.tone(cream, 1.05)) } } }
                    m.ball(V(0, 0, 0.012), 0.036, brass)
                }
            }
            // The body: a cream egg with a cap in the clan's colour, below the rotors so that none hides it
            m.put(.zero, scale: 1.2) {
                let r = V(0.27, 0.215, 0.19)
                m.ball(.zero, r, cream)
                m.melt(0.006) { m.ball(.zero, r + 0.014, own); m.box(V(0, 0, -0.43), V(0.5, 0.5, 0.49), own, r: 0.01, cut: true) }
                m.put(V(-0.04, 0, 0.196)) { Robot.bee(m, 0.13) }
                for s in [Float(1), -1] { for k in 0..<4 { let a = (Float(k) * 30 + 40) * .pi / 180; m.ball(V(cos(a) * 0.262, s * sin(a) * 0.21, -0.01), 0.018, brass) } }
                // One round eye, which is its lamp
                m.put(V(0.235, 0, 0.0), y: 90) {
                    m.lathe(V(0, 0, -0.06), [SIMD2(0, 0), SIMD2(0.135, 0), SIMD2(0.135, 0.08), SIMD2(0, 0.08)], steel, r: 0.015); m.ring(V(0, 0, 0.03), 0.122, 0.028, brass)
                    m.ball(V(0, 0, 0.03), V(0.105, 0.105, 0.04), soot); m.ball(V(0, 0, 0.05), V(0.075, 0.075, 0.035), Modern.spark)
                    m.ball(V(-0.03, 0.025, 0.08), 0.018, Mat(color: V(1, 1, 1), stuff: .glow))
                }
                // A vent and a little flag behind
                m.put(V(-0.25, 0, -0.01), y: -90) { m.lathe(V(0, 0, -0.03), [SIMD2(0, 0), SIMD2(0.085, 0), SIMD2(0.07, 0.07), SIMD2(0, 0.07)], brass, r: 0.01); m.ball(V(0, 0, 0.045), V(0.05, 0.05, 0.02), soot) }
                m.rod(V(-0.2, 0, 0.1), V(-0.27, 0, 0.36), 0.014, nil, brass)
                m.melt(0.01) { for k in 0..<4 { let t = Float(k) / 4, a = V(-0.265 - t * 0.2, sin(t * 5 + p.cover.x) * 0.03, 0.31 - p.sway * t); m.box(a, V(0.034, 0.012, 0.05 * (1 - t * 0.7)), f.clan, r: 0.01) } }
                // The gun hangs below on a ball, with its drum of rounds
                m.ball(V(0.05, 0, -0.2), 0.082, brass)
                m.put(V(0.05, 0, -0.27), y: 12 - p.lean * 0.6) {
                    m.box(V(0.0, 0, 0), V(0.12, 0.055, 0.055), Kit.iron, r: 0.025)
                    m.put(V(-0.04, 0, -0.01), x: 90) { m.lathe(V(0, 0, -0.085), [SIMD2(0, 0), SIMD2(0.082, 0), SIMD2(0.082, 0.17), SIMD2(0, 0.17)], own, r: 0.015); for s in [Float(0.09), -0.09] { m.ring(V(0, 0, s), 0.066, 0.015, brass) } }
                    Modern.pipe(m, V(0.1 - p.aim.x, 0, 0.005), V(0.38 - p.aim.x, 0, 0.005), 0.042, steel, hoops: 1, mouth: 1.4)
                    if p.hit > 0.5 { Machines.flash(m, V(0.38 - p.aim.x, 0, 0.005), p.hit, 0.62) } else if p.hit > 0 { m.melt(0.03) { m.ball(V(0.43, 0, 0.03), 0.035, cream); m.ball(V(0.46, 0.01, 0.075), 0.042, cream) } }
                }
            }
        }
    }
}

enum Tank {
    static let folk = Folk(name: "tank", box: CGRect(x: -66, y: -42, width: 150, height: 130), build: Machines.build(1.02), pose: pose, dress: dress, turned: 18, ground: ground)

    /// The side of a track, and half of its width.
    static let side: [SIMD2<Float>] = [SIMD2(-0.58, 0.04), SIMD2(0.56, 0.04), SIMD2(0.72, 0.12), SIMD2(0.8, 0.24), SIMD2(0.74, 0.35), SIMD2(0.6, 0.39), SIMD2(-0.66, 0.39), SIMD2(-0.78, 0.33), SIMD2(-0.8, 0.22), SIMD2(-0.74, 0.12)]
    static let wide: Float = 0.14, edge: Float = 0.03
    /// The lowest place of a track that is seen: where the corner of its flat part stands on the ground. `d` points down in the picture.
    static func ground(_ d: V) -> V { V(d.x < 0 ? side[0].x : side[1].x, d.y < 0 ? -wide : wide, 0) }
    /// Half of the sides of one plate.
    static let plate = V(0.055, wide + 0.012, 0.0135)

    /// `cover.x` here: how far the tracks have run, in eighths of a round of the steps; `aim.x`: how far the barrel is pushed back.
    static func pose(_ f: Frame) -> Pose {
        var p = Pose()
        p.feet = [Foot(y: 0.4), Foot(y: -0.4)]; p.aim = .zero; p.cover = .zero
        switch f {
        case .stand: break
        case .walk(let n): let a = Float(n) / 8 * 2 * .pi; p.cover.x = Float(n); p.hip.z = 0.012 * sin(2 * a); p.lean = 1.6 * sin(a); p.roll = 1.2 * cos(a); p.nod = 3 * sin(a + 1); p.sway = a
        case .strike(let n):
            switch n {
            case 0: p.aim.x = -0.02; p.sway = 0.5
            case 1: p.aim.x = -0.03; p.lean = 1.5; p.nod = 8; p.sway = 1
            case 2: p.aim.x = 0.2; p.lean = -6; p.hip = V(-0.05, 0, 0.01); p.nod = -6; p.hit = 1; p.sway = 2.5
            case 3: p.aim.x = 0.13; p.lean = -3; p.hip = V(-0.03, 0, 0); p.hit = 0.5; p.sway = 3.5
            default: p.aim.x = 0.05; p.lean = 1.5; p.hit = 0.2; p.sway = 4.5
            }
        }
        return p
    }

    /// Points along the track's outline at even distances, each with the way it runs.
    private static func round(_ from: Float, _ each: (V, Float) -> Void) {
        let n = side.count, long = (0..<n).map { simd_length(side[($0 + 1) % n] - side[$0]) }, all = long.reduce(0, +), count = 15
        // Three plates pass by in the eight frames
        for k in 0..<count {
            var t = (all * (Float(k) - from * 3 / 8) / Float(count)).truncatingRemainder(dividingBy: all); if t < 0 { t += all }
            var i = 0
            while i < n - 1, t > long[i] { t -= long[i]; i += 1 }
            let d = (side[(i + 1) % n] - side[i]) / long[i], q = side[i] + d * t + SIMD2(d.y, -d.x) * edge
            each(V(q.x, 0, q.y), atan2(-d.y, d.x) * 180 / .pi)
        }
    }

    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, cream = Modern.cream, brass = Modern.brass, steel = Modern.steel, soot = Modern.soot, iron = Kit.iron, belt = Mat(color: rgb(0x4A4648), stuff: .metal, shine: 0.2)
        var own = f.clan; own.stuff = .metal; own.shine = 0.35
        for (i, s) in [Float(1), -1].enumerated() {
            m.put(V(p.feet[i].x, p.feet[i].y, 0)) {
                m.slab(.zero, side, wide, belt, r: edge)
                round(p.cover.x) { q, a in m.put(q, y: a) { m.box(.zero, plate, Kit.tone(steel, 1.05), r: 0.012) } }
                // Inside the track, wooden wheels with iron rims
                m.slab(V(0, s * 0.01, 0), side.map { SIMD2($0.x * 0.88, 0.215 + ($0.y - 0.215) * 0.66) }, wide, soot, r: 0.02)
                for (x, z, r) in [(Float(-0.6), Float(0.23), Float(0.125)), (-0.31, 0.175, 0.125), (0, 0.175, 0.125), (0.31, 0.175, 0.125), (0.61, 0.24, 0.125)] {
                    m.put(V(x, s * 0.135, z), x: -s * 90) { m.put(.zero, z: s * 45 * p.cover.x) {
                        m.lathe(.zero, [SIMD2(0, 0), SIMD2(r, 0), SIMD2(r, 0.035), SIMD2(0, 0.035)], Kit.pale, r: 0.01); m.ring(V(0, 0, 0.035), r - 0.012, 0.02, iron); m.ball(V(0, 0, 0.045), V(0.045, 0.045, 0.03), brass)
                        for k in 0..<4 { let a = Float(k) * .pi / 2; m.rod(V(cos(a), sin(a), 0) * 0.05 + V(0, 0, 0.04), V(cos(a), sin(a), 0) * 0.1 + V(0, 0, 0.04), 0.013, nil, iron) }
                    } }
                }
            }
        }
        m.put(p.hip + V(0, 0, 0.3), y: p.lean, x: p.roll) { m.put(V(0, 0, -0.3)) {
            // The wagon: planks between iron bands, a sloping plate in front
            m.slab(.zero, [SIMD2(-0.72, 0.2), SIMD2(0.68, 0.2), SIMD2(0.83, 0.36), SIMD2(0.58, 0.58), SIMD2(-0.72, 0.58)], 0.29, Kit.wood, r: 0.03)
            for (i, s) in [Float(1), -1].enumerated() {
                let y = p.feet[i].y
                m.box(V(-0.02, y, 0.475), V(0.84, 0.165, 0.028), Kit.wood, r: 0.02); m.box(V(-0.02, y + s * 0.158, 0.475), V(0.85, 0.018, 0.038), iron, r: 0.012)
                m.put(V(0.85, y, 0.44), y: 52) { m.box(V(0.05, 0, 0), V(0.075, 0.165, 0.022), own, r: 0.018) }
                // The apron in the clan's colour over the upper run
                for x in [Float(-0.53), -0.02, 0.49] { m.box(V(x, y + s * 0.175, 0.415), V(0.245, 0.018, 0.075), own, r: 0.014); for e in [Float(-0.19), 0.19] { m.ball(V(x + e, y + s * 0.195, 0.43), 0.021, brass) } }
            }
            m.put(V(0.715, 0, 0.5), y: 41) {
                m.box(V(0, 0, 0.015), V(0.165, 0.275, 0.025), cream, r: 0.02)
                for s in [Float(1), -1] { Modern.rivets(m, V(-0.125, s * 0.235, 0.043), V(0.125, s * 0.235, 0.043), 3, 0.021) }
                m.put(V(0, 0, 0.045), z: 180) { Robot.bee(m, 0.14) }
            }
            for s in [Float(1), -1] { m.put(V(0.7, s * 0.4, 0.56), y: 90) { m.lathe(V(0, 0, -0.09), [SIMD2(0, 0), SIMD2(0.045, 0), SIMD2(0.07, 0.07), SIMD2(0.07, 0.11), SIMD2(0, 0.11)], brass, r: 0.01); m.ball(V(0, 0, 0.03), V(0.055, 0.055, 0.025), Kit.lamp) } }
            // Behind: a log, a rolled blanket, two exhausts
            m.box(V(-0.77, 0, 0.42), V(0.025, 0.26, 0.15), iron, r: 0.015); for s in [Float(1), -1] { Modern.rivets(m, V(-0.8, s * 0.22, 0.31), V(-0.8, s * 0.22, 0.53), 3, 0.02) }
            m.put(V(-0.8, 0, 0.42), y: -90) { Robot.bee(m, 0.17) }
            m.rod(V(-0.66, -0.25, 0.67), V(-0.66, 0.25, 0.67), 0.085, nil, f.plaid); for s in [Float(0.14), -0.14] { m.put(V(-0.66, s, 0.67), x: 90) { m.ring(.zero, 0.083, 0.017, Troops.leather) } }
            for s in [Float(1), -1] { m.rod(V(-0.62, s * 0.4, 0.5), V(-0.7, s * 0.4, 0.74), 0.05, nil, iron); m.ring(V(-0.66, s * 0.4, 0.62), 0.05, 0.016, brass); m.ball(V(-0.702, s * 0.4, 0.782), V(0.036, 0.036, 0.014), soot) }

            // The turret
            m.put(V(-0.06, 0, 0.6)) {
                m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.37, 0), SIMD2(0.37, 0.035), SIMD2(0, 0.035)], iron, r: 0.012)
                m.lathe(V(0, 0, 0.05), [SIMD2(0, 0), SIMD2(0.35, 0), SIMD2(0.36, 0.1), SIMD2(0.3, 0.23), SIMD2(0, 0.26)], own, r: 0.025)
                m.ring(V(0, 0, 0.07), 0.365, 0.024, brass)
                for k in 0..<12 { let a = (Float(k) + 0.5) * .pi / 6; m.ball(V(cos(a) * 0.382, sin(a) * 0.382, 0.145), 0.022, brass) }
                // The barrel, short and thick, slides back in its cream shield
                let b = p.aim.x
                m.melt(0.02) { m.box(V(0.33, 0, 0.165), V(0.08, 0.19, 0.135), cream, r: 0.05); m.rod(V(0.36, 0, 0.165), V(0.46, 0, 0.165), 0.135, 0.125, cream) }
                for y in [Float(0.14), -0.14] { for z in [Float(0.08), 0.25] { m.ball(V(0.405, y, z), 0.02, brass) } }
                Modern.pipe(m, V(0.3 - b, 0, 0.165), V(0.98 - b, 0, 0.165), 0.108, steel, hoops: 0, mouth: 1.32)
                for x in [Float(0.63), 0.96] { m.put(V(x - b, 0, 0.165), y: 90) { m.ring(.zero, x > 0.9 ? 0.14 : 0.108, 0.025, brass) } }
                if p.hit > 0.5 { Machines.flash(m, V(0.98 - b, 0, 0.165), 1, 1.25) } else if p.hit > 0 {
                    let t = 0.6 - p.hit, q = V(1.0 + t * 0.15, 0, 0.18 + t * 0.2), w = 0.07 + p.hit * 0.09
                    m.melt(0.04) { m.ball(q, w, cream); m.ball(q + V(0.1, 0.03, 0.06), w * 0.85, cream); m.ball(q + V(0.04, -0.02, 0.14), w * 0.7, cream) }
                    if p.hit > 0.3 { m.ball(q + V(-0.03, 0.02, 0), w * 0.8, Modern.ember) }
                }
                // The open hatch with the driver
                let c = V(-0.06, 0.02, 0.31)
                m.lathe(c - V(0, 0, 0.03), [SIMD2(0, 0), SIMD2(0.185, 0), SIMD2(0.185, 0.035), SIMD2(0, 0.035)], iron, r: 0.012); m.ring(c + V(0, 0, 0.015), 0.175, 0.024, brass)
                m.put(c + V(-0.2, 0, 0.1), y: -68) { m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.16, 0), SIMD2(0.16, 0.02), SIMD2(0, 0.035)], own, r: 0.012); m.ball(V(0, 0, 0.045), 0.025, brass) }
                m.ring(c + V(0, 0, 0.05), 0.09, 0.045, f.clan)
                m.put(c + V(0.01, 0, 0.18), z: 8, y: p.nod, scale: 0.92) {
                    let r = V(0.155, 0.165, 0.155), hide = Troops.leather
                    m.ball(.zero, r, Troops.skin); f.face(r, Mat(color: rgb(0x5A3626), stuff: .straw, shine: 0.3), skin: Troops.skin)
                    m.melt(0.01) { m.ball(V(-0.015, 0, 0.012), r + 0.018, hide); m.put(V(0.16, 0, -0.06), y: 12) { m.box(.zero, V(0.16, 0.3, 0.125), hide, r: 0.02, cut: true) } }
                    for s in [Float(1), -1] { m.put(V(0.125, s * 0.065, 0.115), z: s * 24, y: 55) { m.ring(.zero, 0.05, 0.016, brass); m.ball(.zero, V(0.045, 0.045, 0.014), Mat(color: rgb(0x8ED8F0), stuff: .gloss, shine: 0.9)) }; m.ball(V(-0.01, s * 0.175, -0.02), V(0.045, 0.02, 0.05), brass) }
                }
                // The pennant
                let o = V(-0.28, 0.2, 0.2)
                m.rod(o, o + V(0, 0, 0.68), 0.018, nil, Kit.pale); m.ball(o + V(0, 0, 0.7), 0.032, Kit.gold)
                m.melt(0.012) { for k in 0..<9 { let t = Float(k) / 9; m.box(o + V(-0.03 - t * 0.38, sin(t * 6 - p.sway) * 0.045 * t, 0.56 - t * 0.02), V(0.03, 0.013, 0.1 * (1 - t) + 0.008), f.clan, r: 0.01) } }
            }
        } }
    }
}
