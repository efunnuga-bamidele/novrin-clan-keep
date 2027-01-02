import CoreGraphics
import simd

/// Newer troops, one family with the drone and the tank: a helicopter, a jet, an ambulance and an engineer.
enum Crowd2 {
    static let folk = [Copter.folk, Jet.folk, Medic.folk, Engineer.folk]
    static var all: [Look] { Troops.looks(folk) }

    static let glass = Mat(color: rgb(0x58BDEB), stuff: .gloss, shine: 0.95), shine = Mat(color: rgb(0xF2FDFF), stuff: .gloss, shine: 0.9)
    static let white = Mat(color: rgb(0xFBF8F0), stuff: .gloss, shine: 0.4), heal = Mat(color: rgb(0x43B52C), stuff: .gloss, shine: 0.4)

    /// A heart in x and z, `r` is half of its width.
    static func heart(_ r: Float) -> [SIMD2<Float>] {
        (0..<44).map { let a = Float($0) / 44 * 2 * .pi, s = sin(a); return SIMD2(16 * s * s * s, 13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a) + 2) * r / 16 }
    }
    /// Round puffs of smoke.
    static func puffs(_ m: Model, _ at: V, _ s: Float) {
        m.melt(0.04) { m.ball(at, 0.1 * s, white); m.ball(at + V(-0.11, 0.03, 0.03) * s, 0.085 * s, white); m.ball(at + V(-0.02, -0.03, 0.1) * s, 0.075 * s, white); m.ball(at + V(0.1, 0.02, 0.02) * s, 0.065 * s, white) }
    }
    /// A flame that points back along x.
    static func flame(_ m: Model, _ at: V, _ r: Float, _ long: Float) {
        let hot = Mat(color: rgb(0xFFF4C0), stuff: .glow), fire = Mat(color: rgb(0xFF9A2A), stuff: .glow)
        m.melt(0.03) { m.ball(at, V(r * 0.8, r, r), fire); m.rod(at, at - V(long, 0, 0), r * 0.85, 0.012, fire) }
        m.melt(0.02) { m.ball(at + V(0, r * 0.3, r * 0.4), V(r, r * 0.62, r * 0.62), hot); m.rod(at + V(0, r * 0.3, r * 0.4), at + V(-long * 0.6, r * 0.14, r * 0.2), r * 0.55, 0.01, hot) }
        m.lamps.append(Lamp(at: m.place(at - V(r, 0, 0)), color: V(2.2, 1.1, 0.35), reach: 0.7))
    }
}

enum Copter {
    static let folk = Folk(name: "copter", box: CGRect(x: -72, y: -56, width: 146, height: 150), build: Machines.build(1.1), pose: pose, dress: dress, aloft: 0.7, turned: 14)

    /// `cover.x`: how far the rotor has turned, in eighths; `aim.x`: how far the gun is pushed back.
    static func pose(_ f: Frame) -> Pose {
        var p = Pose()
        p.aim = .zero; p.cover = V(0.4, 0, 0); p.hip.z = 1.08
        switch f {
        case .stand: break
        case .walk(let n):
            let a = Float(n) / 8 * 2 * .pi
            p.cover.x = Float(n); p.hip.z += 0.03 * sin(a); p.lean = 11 + 1.5 * cos(a); p.roll = 4 * cos(a)
        case .strike(let n):
            p.cover.x = Float(n) * 1.5 + 0.4; p.lean = 5
            switch n {
            case 0: p.lean = 7
            case 1: p.hip.z -= 0.02; p.lean = 11
            case 2: p.hip += V(-0.06, 0, 0.03); p.lean = 1; p.hit = 1; p.aim.x = 0.07
            case 3: p.hip += V(-0.04, 0, 0.02); p.lean = 3; p.hit = 0.6; p.aim.x = 0.03
            default: p.lean = 4; p.hit = 0.2
            }
        }
        return p
    }

    /// Blades with the light streaks that they draw behind them, and the rim of the blurred disc. They lie across z.
    static func rotor(_ m: Model, _ r: Float, _ n: Int, _ turn: Float, wide: Float, _ tip: Mat) {
        let pale = Kit.tone(Modern.cream, 1.05), thin: Float = 0.011
        m.lathe(.zero, [SIMD2(r * 0.98, -0.006), SIMD2(r * 1.02, -0.006), SIMD2(r * 1.02, 0.006), SIMD2(r * 0.98, 0.006)], pale, r: 0.004)
        m.put(.zero, z: turn) {
            for b in 0..<n { m.put(.zero, z: Float(b) * 360 / Float(n)) {
                m.melt(0.015) { m.box(V(r * 0.52, 0, 0.012), V(r * 0.44, wide, 0.018), Modern.steel, r: 0.016); m.rod(.zero, V(r * 0.3, 0, 0.012), 0.03, 0.03, Modern.steel) }
                m.box(V(r * 0.86, 0, 0.012), V(r * 0.11, wide * 1.06, 0.022), tip, r: 0.018)
                for (q, long) in [(Float(0.84), 7), (0.62, 5)] { m.melt(0.01) { for k in 1...long {
                    let t = Float(k) / Float(long), a = -t * 0.85 - 0.08
                    m.put(V(cos(a), sin(a), 0) * r * q, z: a * 180 / .pi) { m.ball(.zero, V(0.045 * (1.15 - t), 0.075, thin), pale) }
                } } }
            } }
        }
        m.ball(V(0, 0, 0.02), V(0.085, 0.085, 0.06), Modern.brass)
    }

    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, cream = Modern.cream, brass = Modern.brass, steel = Modern.steel, soot = Modern.soot, own = Modern.clan(f.isFoe)
        m.put(p.hip, y: p.lean, x: p.roll) {
            // The tail, with its fin and rotor
            m.melt(0.05) { m.rod(V(-0.25, 0, 0.08), V(-0.98, 0, 0.2), 0.19, 0.075, own) }
            m.put(V(-0.66, 0, 0.147), y: -81) { m.ring(.zero, 0.118, 0.022, brass) }
            m.slab(.zero, [SIMD2(-0.84, 0.2), SIMD2(-1.02, 0.16), SIMD2(-1.22, 0.56), SIMD2(-1.04, 0.6)], 0.04, own, r: 0.025)
            m.box(V(-0.86, 0, 0.18), V(0.085, 0.27, 0.024), own, r: 0.02)
            m.put(V(-1.04, 0.095, 0.3), x: -90) { rotor(m, 0.24, 3, 45 * p.cover.x + 15, wide: 0.032, own) }
            // The body: an egg, cream below and in the clan's colour above
            let r = V(0.43, 0.335, 0.33)
            m.ball(.zero, r, cream)
            m.melt(0.008) { m.ball(.zero, r + 0.016, own); m.box(V(0, 0, -0.46), V(0.7, 0.6, 0.45), own, r: 0.01, cut: true) }
            for s in [Float(1), -1] { for k in 0..<4 { let a = (Float(k) * 20 + 68) * .pi / 180; m.ball(V(cos(a) * 0.435, s * sin(a) * 0.342, 0.028), 0.021, brass) } }
            // The large glass nose in a brass frame
            let g = V(0.2, 0, 0.015), q = V(0.335, 0.3, 0.295)
            m.ball(g, q, Crowd2.glass)
            m.put(V(0.235, 0, 0.015), y: 90) { m.ring(.zero, 0.312, 0.03, brass) }
            m.put(g, x: 90) { m.melt(0.006) { m.ball(.zero, V(q.x, q.z, q.y) + 0.012, brass); for s in [Float(1), -1] { m.box(V(0, 0, s * 0.52), V(0.6, 0.6, 0.502), brass, r: 0.002, cut: true) }; m.box(V(-0.52, 0, 0), V(0.56, 0.6, 0.6), brass, r: 0.002, cut: true) } }
            for (a, c, w) in [(Float(0.62), Float(0.66), Float(0.085)), (0.95, 0.3, 0.042)] { let d = V(cos(c) * cos(a), cos(c) * sin(a), sin(c)); m.ball(g + d * (q - w * 0.8), w, Crowd2.shine) }
            // A round window and the bee on the side
            for s in [Float(1), -1] { m.put(V(-0.14, s * 0.315, 0.06), x: -s * 84) { m.ring(.zero, 0.088, 0.022, brass); m.ball(.zero, V(0.08, 0.08, 0.03), Crowd2.glass); m.ball(V(0.025, -0.03, 0.025), V(0.022, 0.022, 0.012), Crowd2.shine) } }
            // Engine, exhausts and mast
            m.melt(0.04) { m.box(V(-0.1, 0, 0.33), V(0.23, 0.14, 0.085), cream, r: 0.07); m.ball(V(-0.02, 0, 0.38), V(0.13, 0.12, 0.08), cream) }
            for s in [Float(1), -1] { m.rod(V(-0.2, s * 0.13, 0.33), V(-0.38, s * 0.17, 0.37), 0.05, nil, steel); m.ball(V(-0.405, s * 0.176, 0.375), V(0.03, 0.036, 0.036), soot) }
            m.rod(V(-0.02, 0, 0.4), V(-0.02, 0, 0.64), 0.045, 0.035, steel); m.ring(V(-0.02, 0, 0.5), 0.05, 0.02, brass)
            m.put(V(-0.02, 0, 0.64)) { rotor(m, 0.76, 3, 45 * p.cover.x, wide: 0.066, own) }
            // Wooden skids
            for s in [Float(1), -1] {
                for x in [Float(-0.17), 0.17] { m.rod(V(x, s * 0.17, -0.24), V(x, s * 0.29, -0.45), 0.028, nil, steel) }
                m.melt(0.02) { m.rod(V(-0.38, s * 0.29, -0.46), V(0.33, s * 0.29, -0.46), 0.038, nil, Kit.wood); m.rod(V(0.33, s * 0.29, -0.46), V(0.45, s * 0.29, -0.38), 0.038, 0.032, Kit.wood) }
                m.ball(V(0.46, s * 0.29, -0.373), 0.042, brass)
            }
            // The chin gun
            m.ball(V(0.24, 0, -0.29), 0.095, brass)
            m.put(V(0.27, 0, -0.34), y: 6 - p.lean * 0.6) {
                m.box(.zero, V(0.13, 0.075, 0.065), Kit.iron, r: 0.03)
                for s in [Float(0.042), -0.042] { Modern.pipe(m, V(0.08 - p.aim.x, s, 0), V(0.42 - p.aim.x, s, 0), 0.036, steel, hoops: 1, mouth: 1.35) }
                if p.hit > 0.4 { Machines.flash(m, V(0.42 - p.aim.x, 0, 0), p.hit, 0.85) } else if p.hit > 0 { Crowd2.puffs(m, V(0.5, 0, 0.05), 0.55) }
            }
        }
    }
}

enum Jet {
    static let folk = Folk(name: "jet", box: CGRect(x: -74, y: -60, width: 158, height: 146), build: Machines.build(1.06), pose: pose, dress: dress, aloft: 0.7, turned: 10)

    /// It stands a little forward, so that its shadow lies under its middle.
    /// `cover.x`: how far the left missile has flown; below 0 it is gone. `aim.x`: how long the flame is, `aim.y`: the smoke of the missile.
    static func pose(_ f: Frame) -> Pose {
        var p = Pose()
        p.aim = V(0.28, 0, 0); p.cover = .zero; p.hip = V(0.07, 0, 1.13); p.lean = -3
        switch f {
        case .stand: break
        case .walk(let n):
            let a = Float(n) / 8 * 2 * .pi
            p.hip.z += 0.03 * sin(a); p.lean = 2 * cos(a); p.roll = 8 * sin(a); p.aim.x = n % 2 == 0 ? 0.52 : 0.42
        case .strike(let n):
            switch n {
            case 0: p.roll = 4; p.lean = 1; p.aim.x = 0.32
            case 1: p.roll = 9; p.lean = 4; p.aim.x = 0.34; p.cover.x = 0.05; p.hip.z -= 0.02
            case 2: p.roll = -4; p.lean = 1; p.aim.x = 0.3; p.cover.x = 0.5; p.hit = 1; p.hip += V(-0.04, 0, 0.02); p.aim.y = 1
            case 3: p.roll = -5; p.lean = -3; p.aim.x = 0.28; p.cover.x = 0.92; p.hit = 1; p.hip += V(-0.03, 0, 0.11); p.aim.y = 0.75
            default: p.roll = -3; p.lean = -3; p.cover.x = -1; p.aim.y = 0.5
            }
        }
        return p
    }

    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, cream = Modern.cream, brass = Modern.brass, steel = Modern.steel, own = Modern.clan(f.isFoe)
        m.put(p.hip, y: p.lean, x: p.roll) {
            // The body: a short barrel with a nose in the clan's colour
            m.put(.zero, y: 90) {
                m.lathe(.zero, [SIMD2(0, -0.66), SIMD2(0.17, -0.66), SIMD2(0.235, -0.35), SIMD2(0.255, 0.05), SIMD2(0.225, 0.42), SIMD2(0, 0.42)], cream, r: 0.03)
                m.ball(V(0, 0, 0.42), V(0.235, 0.235, 0.36), own); m.ring(V(0, 0, 0.43), 0.232, 0.026, brass); m.ball(V(0, 0, 0.78), V(0.04, 0.04, 0.06), brass)
                // The engine
                m.lathe(V(0, 0, -0.84), [SIMD2(0.14, 0), SIMD2(0.19, 0), SIMD2(0.215, 0.1), SIMD2(0.19, 0.22), SIMD2(0, 0.22), SIMD2(0, 0.1), SIMD2(0.13, 0.1)], steel, r: 0.014)
                m.ring(V(0, 0, -0.72), 0.213, 0.022, brass); m.ring(V(0, 0, -0.84), 0.165, 0.026, Kit.iron)
            }
            Crowd2.flame(m, V(-0.8, 0, 0), 0.13, p.aim.x + 0.05)
            // Air intakes beside the seat
            for s in [Float(1), -1] { m.melt(0.03) { m.box(V(0.02, s * 0.235, 0.0), V(0.27, 0.075, 0.115), cream, r: 0.055) }; m.box(V(0.285, s * 0.24, 0), V(0.02, 0.055, 0.088), Modern.soot, r: 0.018); m.put(V(0.27, s * 0.24, 0)) { m.box(.zero, V(0.02, 0.085, 0.122), brass, r: 0.018) } }
            // The bubble of glass
            m.ball(V(0.16, 0, 0.2), V(0.29, 0.168, 0.185), Crowd2.glass)
            m.melt(0.006) { m.ball(V(0.16, 0, 0.2), V(0.302, 0.18, 0.197), brass); for s in [Float(1), -1] { m.box(V(0.17 + s * 0.42, 0, 0.2), V(0.4, 0.5, 0.5), brass, r: 0.002, cut: true) } }
            m.put(V(0.15, 0, 0.19), y: 3) { m.slab(.zero, (0..<20).map { let a = Float($0) / 20 * 2 * .pi; return SIMD2(cos(a) * 0.325, sin(a) * 0.04 - 0.0) }, 0.172, own, r: 0.02) }
            m.ball(V(0.29, 0.07, 0.335), V(0.055, 0.035, 0.03), Crowd2.shine); m.ball(V(0.05, 0.085, 0.343), V(0.032, 0.026, 0.022), Crowd2.shine)
            // The back, and two fins that lean outward
            m.melt(0.04) { m.rod(V(-0.1, 0, 0.2), V(-0.58, 0, 0.15), 0.11, 0.06, own) }
            for s in [Float(1), -1] {
                m.put(V(-0.48, s * 0.13, 0.14), x: -s * 20) {
                    m.slab(.zero, [SIMD2(0.16, 0), SIMD2(-0.2, 0), SIMD2(-0.34, 0.4), SIMD2(-0.17, 0.42)], 0.034, own, r: 0.025)
                    m.slab(V(0, 0, 0.3), [SIMD2(0.0, 0), SIMD2(-0.315, 0), SIMD2(-0.35, 0.125), SIMD2(-0.165, 0.145)], 0.04, cream, r: 0.025)
                }
                // Small wings behind, large swept ones in front: x and the way out
                m.put(V(0, s * 0.14, -0.03), x: -s * 90) {
                    m.slab(.zero, [SIMD2(-0.46, 0), SIMD2(-0.72, 0), SIMD2(-0.84, 0.3), SIMD2(-0.7, 0.32)], 0.03, cream, r: 0.022)
                    m.slab(.zero, [SIMD2(0.2, 0), SIMD2(-0.36, 0), SIMD2(-0.52, 0.66), SIMD2(-0.24, 0.68)], 0.045, own, r: 0.035)
                    m.slab(.zero, [SIMD2(-0.155, 0.53), SIMD2(-0.5, 0.53), SIMD2(-0.535, 0.68), SIMD2(-0.235, 0.7)], 0.052, cream, r: 0.035)
                    m.rod(V(0.2, 0, 0.02), V(-0.19, 0, 0.6), 0.036, 0.03, brass)
                }
                m.put(V(-0.24, s * 0.44, 0.028), z: 90 - s * 90) { Robot.bee(m, 0.12) }
                // A missile below each wing
                let y = s * 0.56
                m.box(V(-0.22, y, -0.1), V(0.1, 0.022, 0.05), steel, r: 0.015)
                let go = s > 0 ? p.cover.x : 0
                if go >= 0 {
                    Modern.rocket(m, V(-0.42 + go, y, -0.2 - go * 0.05), 0.5, 0.078, Modern.red)
                    if go > 0 { Crowd2.flame(m, V(-0.47 + go, y, -0.2 - go * 0.05), 0.066, 0.06 + min(go, 0.5) * 0.4) }
                }
                if s > 0, p.aim.y > 0 { Crowd2.puffs(m, V(-0.35 + max(0, go - 0.5) * 0.7, y, -0.18), p.aim.y * 0.9) }
            }
        }
    }
}

enum Medic {
    static let folk = Folk(name: "medic", box: CGRect(x: -60, y: -44, width: 122, height: 152), build: Machines.build(1.04), pose: pose, dress: dress, turned: 18, ground: ground)
    static let axle: Float = 0.33, wheel: Float = 0.165, out: Float = 0.09
    /// The lowest place of the wheels on one side.
    static func ground(_ d: V) -> V { V(d.x < 0 ? -axle : axle, d.y < 0 ? -out : out, 0) }

    /// `cover.x`: how far the wheels have turned, in eighths; `aim.x`: how high the glow has risen, from 0 to 1.
    static func pose(_ f: Frame) -> Pose {
        var p = Pose()
        p.feet = [Foot(y: 0.26), Foot(y: -0.26)]; p.aim = .zero; p.cover = .zero
        switch f {
        case .stand: break
        case .walk(let n): let a = Float(n) / 8 * 2 * .pi; p.cover.x = Float(n); p.hip.z = 0.014 * sin(2 * a); p.lean = 1.8 * sin(a); p.roll = 2 * cos(a); p.hit = n % 4 < 2 ? 0.45 : 0
        case .strike(let n):
            p.hit = [0.4, 0.75, 1, 1, 0.5][n]; p.aim.x = [0, 0.25, 0.55, 0.8, 1][n]; p.hip.z = [-0.01, -0.02, 0.025, 0.01, 0][n]
        }
        return p
    }

    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, white = Crowd2.white, brass = Modern.brass, steel = Modern.steel, glass = Crowd2.glass, heal = Crowd2.heal, own = Modern.clan(f.isFoe), tyre = Mat(color: rgb(0x3E3A40), stuff: .cloth, shine: 0.25)
        for s in [Float(1), -1] { for x in [axle, -axle] {
            m.put(V(x, s * 0.26, wheel), x: -s * 90) { m.put(.zero, z: s * 22.5 * p.cover.x) {
                m.lathe(.zero, [SIMD2(0, -out + 0.04), SIMD2(wheel - 0.04, -out + 0.04), SIMD2(wheel - 0.04, out - 0.04), SIMD2(0, out - 0.04)], tyre, r: 0.04)
                m.lathe(V(0, 0, out - 0.01), [SIMD2(0, 0), SIMD2(0.1, 0), SIMD2(0.09, 0.022), SIMD2(0, 0.03)], Modern.cream, r: 0.008); m.ring(V(0, 0, out), 0.1, 0.018, brass)
                for k in 0..<4 { let a = Float(k) * .pi / 2; m.ball(V(cos(a) * 0.06, sin(a) * 0.06, out + 0.02), 0.016, steel) }
                m.ball(V(0, 0, out + 0.02), V(0.03, 0.03, 0.02), brass)
            } }
        } }
        m.put(p.hip + V(0, 0, 0.2), y: p.lean, x: p.roll) { m.put(V(0, 0, -0.2)) {
            let w: Float = 0.3
            m.box(V(-0.03, 0, 0.19), V(0.52, 0.26, 0.05), Kit.iron, r: 0.02)
            // The high box behind and the lower cab with its snub nose
            m.melt(0.03) {
                m.box(V(-0.2, 0, 0.75), V(0.4, w, 0.53), white, r: 0.1)
                m.slab(.zero, [SIMD2(0.05, 0.27), SIMD2(0.53, 0.27), SIMD2(0.55, 0.46), SIMD2(0.47, 0.5), SIMD2(0.34, 0.8), SIMD2(0.05, 0.84)], w - 0.01, white, r: 0.07)
                // Room for the wheels
                for s in [Float(1), -1] { for x in [axle, -axle] { m.put(V(x, s * 0.32, wheel), x: 90) { m.lathe(.zero, [SIMD2(0, -0.16), SIMD2(0.2, -0.16), SIMD2(0.2, 0.16), SIMD2(0, 0.16)], white, r: 0.01, cut: true) } } }
            }
            // The clan's stripe runs all round
            for s in [Float(1), -1] {
                m.box(V(-0.02, s * w, 0.445), V(0.57, 0.016, 0.055), own, r: 0.014)
                for x in [axle, -axle] { m.put(V(x, s * (w - 0.005), wheel), x: -s * 90) { m.melt(0.004) { m.ring(.zero, 0.205, 0.03, own); m.box(V(0, 0.2, 0), V(0.3, 0.19, 0.2), own, r: 0.002, cut: true) } } }
                // Window of the cab, door handle, mirror
                m.slab(V(0, s * (w - 0.008), 0), [SIMD2(0.24, 0.56), SIMD2(0.46, 0.56), SIMD2(0.37, 0.8), SIMD2(0.24, 0.8)], 0.022, glass, r: 0.018)
                m.slab(V(0, s * (w + 0.006), 0), [SIMD2(0.275, 0.64), SIMD2(0.305, 0.64), SIMD2(0.35, 0.75), SIMD2(0.32, 0.75)], 0.014, Crowd2.shine, r: 0.01)
                m.rod(V(0.46, s * 0.3, 0.58), V(0.48, s * 0.38, 0.6), 0.016, nil, steel); m.ball(V(0.48, s * 0.39, 0.63), V(0.025, 0.045, 0.06), own)
                // The green heart
                m.slab(V(-0.2, s * (w + 0.008), 0.86), Crowd2.heart(0.21), 0.024, heal, r: 0.016)
                // Lamps
                m.put(V(0.6, s * 0.19, 0.36), y: 88) { m.ring(.zero, 0.066, 0.02, brass); m.ball(.zero, V(0.062, 0.062, 0.035), Kit.lamp) }
                m.ball(V(-0.6, s * 0.23, 0.33), V(0.025, 0.04, 0.05), Modern.red)
            }
            m.box(V(0.612, 0, 0.455), V(0.016, 0.26, 0.04), own, r: 0.014)
            m.put(V(0.466, 0, 0.7), y: -24) { m.box(V(0.0, 0, 0), V(0.022, 0.235, 0.135), glass, r: 0.02); for (y, h) in [(Float(0.09), Float(0.09)), (0.15, 0.05)] { m.put(V(0.02, y, 0.01), x: 24) { m.box(.zero, V(0.008, 0.014, h), Crowd2.shine, r: 0.007) } } }
            // Bumpers, grille
            m.rod(V(0.63, -0.26, 0.22), V(0.63, 0.26, 0.22), 0.045, nil, steel); m.rod(V(-0.62, -0.26, 0.22), V(-0.62, 0.26, 0.22), 0.045, nil, steel)
            for z in [Float(0.33), 0.385] { m.rod(V(0.62, -0.1, z), V(0.62, 0.1, z), 0.013, nil, steel) }
            // The doors behind, with a heart across them
            m.box(V(-0.602, 0, 0.445), V(0.014, 0.29, 0.055), own, r: 0.012); m.box(V(-0.6, 0, 0.74), V(0.008, 0.008, 0.45), steel, r: 0.006)
            m.put(V(-0.608, 0, 0.86), z: 90) { m.slab(.zero, Crowd2.heart(0.2), 0.024, heal, r: 0.016) }
            for s in [Float(1), -1] { m.rod(V(-0.625, s * 0.045, 0.43), V(-0.625, s * 0.045, 0.52), 0.014, nil, brass) }
            // The roof lamp in the clan's colour, which shines while it heals
            let lit = Mat(color: own.color * (1 + 0.5 * p.hit) + V(repeating: 0.22 * p.hit), stuff: p.hit > 0.3 ? .glow : .gloss, shine: 0.8)
            m.put(V(0.04, 0, 0.29)) {
                m.box(V(0.0, 0, 0.995), V(0.1, 0.22, 0.028), steel, r: 0.02)
                for s in [Float(1), -1] { m.melt(0.01) { m.rod(V(0, s * 0.115, 1.01), V(0, s * 0.115, 1.075), 0.085, 0.08, lit) }; m.ball(V(0.03, s * 0.115 + 0.03, 1.135), V(0.025, 0.025, 0.018), Crowd2.shine) }
                m.ball(V(0, 0, 1.05), 0.045, brass)
            }
            if p.hit > 0.3 { m.lamps.append(Lamp(at: m.place(V(0.04, 0, 1.55)), color: own.color * 2.4 * p.hit, reach: 0.8)) }
            // A great heart stands on the roof, turned a little to the viewer; it swells and shines while it heals
            let beats = p.aim.x > 0, sign = beats ? Mat(color: rgb(0x6FE04C), stuff: .glow) : heal
            m.box(V(-0.3, 0, 1.29), V(0.13, 0.13, 0.03), brass, r: 0.025); m.rod(V(-0.3, 0, 1.29), V(-0.3, 0, 1.5), 0.05, 0.045, steel)
            m.put(V(-0.3, 0, 1.66), z: (-f.degrees - 45) * 0.6, scale: 1 + 0.12 * sin(p.aim.x * .pi)) {
                m.slab(.zero, Crowd2.heart(0.29), 0.05, white, r: 0.04); m.slab(.zero, Crowd2.heart(0.215), 0.075, sign, r: 0.03)
            }
        } }
        // Small green lights and hearts rise round the van
        guard p.aim.x > 0 else { return }
        let t = p.aim.x, glow = Mat(color: rgb(0x8DF06A), stuff: .glow), pale = Mat(color: rgb(0xD8FFC0), stuff: .glow), fade = 1 - max(0, t - 0.6) * 1.5
        for (k, (x, y, z)) in [(Float(0.5), Float(0.5), Float(0.1)), (-0.15, 0.58, 0.25), (-0.6, 0.48, 0.05), (0.74, -0.1, 0.3), (-0.76, -0.12, 0.3), (0.35, -0.52, 0.5), (-0.4, -0.5, 0.45)].enumerated() {
            let r = (0.05 + 0.014 * Float(k % 3)) * fade, q = V(x, y, z + t * 0.95)
            m.ball(q, r, glow); m.ball(q + V(0.3, 0.3, 0.3) * r, r * 0.72, pale); m.ball(q - V(0, 0, 0.13), r * 0.55, glow)
        }
        m.lamps.append(Lamp(at: m.place(V(0.35, 0.65, 0.5 + t * 0.4)), color: V(0.5, 2.2, 0.35) * fade, reach: 1.1)); m.lamps.append(Lamp(at: m.place(V(-0.65, 0.6, 0.5 + t * 0.4)), color: V(0.5, 2.2, 0.35) * fade, reach: 1.1))
    }
}
private extension Figure {
    /// How far an ambulance is turned on the field.
    var degrees: Float { side.degrees + (side == .front ? -18 : 18) }
}

enum Engineer {
    static let folk = Folk(name: "engineer", box: CGRect(x: -56, y: -38, width: 122, height: 126), build: build, pose: pose, dress: dress)
    static let build = Build(hip: 0.3, legs: 0.092, thigh: 0.14, shin: 0.14, thick: 0.068, shoe: V(0.122, 0.082, 0.056), shoulder: V(0, 0.18, 0.235), upper: 0.15, lower: 0.15, head: V(0.02, 0, 0.475), skull: 1.1, size: 1.0)

    /// `cover.x` 1: both hands work the cutters, and their distance opens the jaws; 0: the right hand carries them.
    static func pose(_ f: Frame) -> Pose {
        var p = Pose()
        p.feet = [Foot(x: 0.02, y: 0.135), Foot(x: -0.02, y: -0.135)]; p.hip.z = -0.015
        p.hands = [V(0.1, 0.27, 0.05), V(0.15, -0.27, 0.12)]
        p.aim = V(0.16, -0.3, 1); p.cover = .zero
        switch f {
        case .stand: break
        case .walk(let n):
            let s = Moves.swing(n), up = Moves.bob(n)
            p.feet = Moves.feet(n, 0.17, 0.125, wide: 0.115)
            p.hip = V(0.01, 0, 0.03 * up); p.lean = 9; p.turn = -11 * s; p.roll = 3 * s; p.nod = -2 * up
            p.hands = [V(0.06 - 0.16 * s, 0.26, 0.06 + 0.03 * abs(s)), V(0.14 + 0.06 * s, -0.27, 0.14)]
            p.aim = V(0.34 + 0.05 * s, -0.26, 1); p.sway = 0.05 - 0.02 * up
        case .strike(let n):
            p.feet = [Foot(x: 0.12, y: 0.135), Foot(x: -0.12, y: -0.135)]; p.cover.x = 1
            // The right hand is the higher one, so that the viewer looks into the open jaws
            switch n {
            case 0: p.lean = -3; p.hands = [V(0.16, 0.13, 0.13), V(0.16, -0.13, 0.28)]; p.aim = V(1, 0, 0.75)
            case 1: p.hip = V(-0.05, 0, -0.035); p.lean = -5; p.hands = [V(0.14, 0.18, 0.07), V(0.14, -0.18, 0.31)]; p.aim = V(1, 0, 0.35); p.sway = -0.03
            case 2: p.hip = V(0.07, 0, -0.035); p.lean = 15; p.hands = [V(0.24, 0.045, 0.14), V(0.24, -0.045, 0.21)]; p.aim = V(1, 0, 0.1); p.hit = 1; p.sway = 0.08
            case 3: p.hip = V(0.06, 0, -0.035); p.lean = 16; p.hands = [V(0.23, 0.05, 0.12), V(0.23, -0.05, 0.2)]; p.aim = V(1, 0, 0.05); p.hit = 0.5; p.sway = 0.02
            default: p.hip = V(0.02, 0, -0.01); p.lean = 6; p.hands = [V(0.19, 0.09, 0.13), V(0.19, -0.09, 0.24)]; p.aim = V(1, 0, 0.55)
            }
        }
        return p
    }

    /// The cutters: `bolt` is where the arms cross, `d` points to the jaws, `s` to the side, `a` is half of the angle between the grips, `jaw` half of that between the jaws.
    private static func cutters(_ m: Model, _ bolt: V, _ d: V, _ s: V, _ a: Float, jaw j: Float, _ big: Float, _ grip: Mat) {
        let steel = Troops.steel, flat = simd_cross(d, s)
        for k in [Float(1), -1] {
            let back = -d * cos(a) + s * k * sin(a), e = bolt + back * 0.42
            m.rod(bolt, e, 0.03, 0.03, Modern.steel); m.rod(bolt + back * 0.2, e + back * 0.07, 0.044, 0.05, grip); m.ball(e + back * 0.07, 0.054, grip); m.rod(bolt + back * 0.185, bolt + back * 0.215, 0.052, nil, Modern.brass)
            // Each jaw lies across from its grip, bent like a beak
            let c = (d * cos(j) - s * k * sin(j)) * big, o = (-s * k * cos(j) - d * sin(j)) * big
            m.melt(0.025) { m.rod(bolt, bolt + c * 0.11 + o * 0.075, 0.052 * big, 0.058 * big, steel); m.rod(bolt + c * 0.11 + o * 0.075, bolt + c * 0.21 + o * 0.06, 0.058 * big, 0.044 * big, steel); m.rod(bolt + c * 0.21 + o * 0.06, bolt + c * 0.3 + o * 0.016, 0.044 * big, 0.014, steel) }
        }
        m.rod(bolt - flat * 0.055, bolt + flat * 0.055, 0.05, nil, Modern.brass); m.rod(bolt - flat * 0.07, bolt + flat * 0.07, 0.025, nil, Modern.steel)
    }

    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, skin = Troops.skin, leather = Troops.leather, shirt = Troops.linen, gold = Kit.gold, clan = f.clan, hair = Mat(color: rgb(0x6A3D24), stuff: .straw, shine: 0.3)
        let hat = Mat(color: rgb(0xFFC21F), stuff: .gloss, shine: 0.6), dark = Kit.tone(leather, 0.72)
        f.legs(clan, sock: clan, shoe: leather)
        f.hips {
            m.melt(0.04) { m.ball(V(0, 0, 0.02), V(0.16, 0.175, 0.11), clan); for s in [Float(1), -1] { m.ball(V(0, s * 0.085, -0.05), V(0.085, 0.085, 0.08), clan) } }
            // The belt with pouches, a hammer, a spanner and a coil of wire
            m.put(V(0, 0, 0.06), x: 3) {
                m.lathe(.zero, [SIMD2(0.145, -0.032), SIMD2(0.19, -0.032), SIMD2(0.19, 0.032), SIMD2(0.145, 0.032)], dark, r: 0.012); m.box(V(0.19, 0, 0), V(0.016, 0.045, 0.04), gold, r: 0.012)
                for a in [Float(48), -48, 128] { m.put(.zero, z: a) { m.put(V(0.2, 0, -0.065), y: -4) { m.box(.zero, V(0.04, 0.062, 0.062), leather, r: 0.025); m.box(V(0.012, 0, 0.038), V(0.036, 0.068, 0.028), Kit.tone(leather, 1.35), r: 0.02); m.ball(V(0.048, 0, 0.022), 0.014, gold) } } }
                m.put(.zero, z: 88) { m.put(V(0.215, 0, -0.03), x: 8) { m.rod(V(0, 0, -0.17), V(0, 0, 0.05), 0.02, 0.018, Kit.pale); m.box(V(0, 0, 0.065), V(0.032, 0.07, 0.032), Modern.steel, r: 0.016); m.ring(V(0, 0, -0.005), 0.026, 0.012, gold) } }
                m.put(V(-0.215, 0, -0.045), y: 84) { for z in [Float(-0.02), 0.014] { m.ring(V(0, 0, z), 0.07, 0.022, Mat(color: rgb(0xD9793A), stuff: .metal, shine: 0.5)) } }
            }
        }
        f.chest {
            let c = V(0, 0, 0.16), r = V(0.155, 0.18, 0.165)
            m.melt(0.05) { m.ball(c, r, shirt); m.ball(V(0, 0, 0.07), V(0.15, 0.165, 0.1), shirt) }
            // Bib and braces
            m.melt(0.006) { m.ball(c, r * 1.1, clan); m.box(V(0, 0, 0.52), V(0.5, 0.5, 0.3), clan, r: 0.01, cut: true); m.box(V(-0.35, 0, 0.44), V(0.3, 0.5, 0.3), clan, r: 0.01, cut: true); for s in [Float(1), -1] { m.box(V(0.1, s * 0.33, 0.42), V(0.3, 0.215, 0.3), clan, r: 0.01, cut: true) } }
            for s in [Float(1), -1] {
                let a = [V(0.155, s * 0.095, 0.21), V(0.1, s * 0.11, 0.3), V(0.0, s * 0.1, 0.335), V(-0.1, s * 0.07, 0.3), V(-0.165, s * 0.02, 0.19), V(-0.165, -s * 0.05, 0.1)]
                m.melt(0.012) { for k in 0..<(a.count - 1) { m.rod(a[k], a[k + 1], 0.027, nil, clan) } }
                m.ball(V(0.172, s * 0.09, 0.2), V(0.018, 0.028, 0.028), gold)
            }
            m.box(V(0.178, 0, 0.125), V(0.012, 0.05, 0.035), Kit.tone(clan, 0.82), r: 0.01)
            m.ring(V(0, 0, 0.31), 0.085, 0.032, shirt)
            // The ladder lies across the back, its left end up, held by a strap over the shoulder
            m.put(V(-0.295, 0, 0.26), x: 24) {
                for s in [Float(1), -1] { m.rod(V(0, -0.9, s * 0.175), V(0, 0.9, s * 0.175), 0.047, 0.047, Kit.pale); for e in [Float(-0.9), 0.9] { m.rod(V(0, e - 0.035, s * 0.175), V(0, e + 0.035, s * 0.175), 0.06, nil, clan) } }
                for k in 0..<6 { let y = (Float(k) - 2.5) * 0.285; m.rod(V(0, y, -0.18), V(0, y, 0.18), 0.035, nil, Kit.wood) }
                for s in [Float(1), -1] { m.rod(V(0, -0.05, s * 0.175), V(0, 0.05, s * 0.175), 0.06, nil, leather) }
            }
            m.box(V(-0.205, 0, 0.19), V(0.07, 0.08, 0.1), leather, r: 0.03)
            let strap = [V(-0.2, 0.13, 0.27), V(-0.06, 0.17, 0.335), V(0.07, 0.135, 0.31), V(0.168, 0.05, 0.215), V(0.19, -0.05, 0.13), V(0.14, -0.15, 0.06), V(0, -0.2, 0.03), V(-0.19, -0.13, 0.08)]
            m.melt(0.01) { for k in 0..<(strap.count - 1) { m.rod(strap[k], strap[k + 1], 0.028, nil, dark) } }
            for i in 0..<2 {
                let a = f.shoulder(i), e = f.elbow(i), h = f.hand(i)
                m.melt(0.03) { m.rod(a, e, 0.072, 0.064, shirt) }
                m.melt(0.03) { m.rod(e, h, 0.047, 0.05, skin); m.ball(h, V(0.07, 0.07, 0.07), skin) }
                m.rod(f.mixed(a, e, 0.82), f.mixed(a, e, 1.0), 0.073, 0.073, Kit.tone(shirt, 0.92))
                // Leather gloves
                m.melt(0.02) { m.ball(h, V(0.084, 0.08, 0.082), leather); m.rod(f.mixed(e, h, 0.58), f.mixed(e, h, 0.9), 0.066, 0.06, leather) }
            }
            let l = f.hand(0), q = f.hand(1), aim = simd_normalize(f.inChest(p.aim))
            if p.cover.x > 0 {
                let s = simd_normalize(l - q), d = simd_normalize(aim - s * simd_dot(aim, s)), a = asin(min(0.95, simd_length(l - q) / 2 / 0.38)), bolt = (l + q) / 2 + d * 0.38 * cos(a)
                cutters(m, bolt, d, s, a, jaw: a - 0.2, 1.5, clan)
                if p.hit > 0 {
                    let spark = Mat(color: rgb(0xFFD75A), stuff: .glow), at = bolt + d * 0.47
                    for k in 0..<7 { let b = Float(k) / 7 * 2 * .pi, u = simd_normalize(d * 0.55 + s * cos(b) + simd_cross(d, s) * sin(b)), far: Float = p.hit > 0.6 ? 0.07 : 0.14; m.rod(at + u * far, at + u * (far + 0.11 * p.hit), 0.02 * p.hit + 0.004, 0.005, spark) }
                    if p.hit > 0.6 { m.ball(at, 0.05, Mat(color: rgb(0xFFF4C0), stuff: .glow)); m.lamps.append(Lamp(at: m.place(at + V(0, 0, 0.1)), color: V(2.4, 1.5, 0.5), reach: 0.6)) }
                }
            } else {
                // Carried upright, its flat side to the viewer
                cutters(m, q + aim * 0.3, aim, simd_normalize(simd_cross(aim, f.inChest(f.eye))), 0.2, jaw: 0.2, 1.5, clan)
                for i in 0..<3 { m.ball(q + aim * Float(i - 1) * 0.044 + simd_normalize(f.inChest(f.eye)) * 0.07, V(0.045, 0.045, 0.026), leather) }
            }
        }
        f.head {
            let r = V(0.195, 0.2, 0.19)
            m.melt(0.05) { m.ball(.zero, r, skin); m.ball(V(0.03, 0, -0.09), V(0.145, 0.155, 0.11), skin); for s in [Float(1), -1] { m.ball(V(0, s * 0.2, -0.02), V(0.035, 0.03, 0.045), skin) } }
            f.face(r, hair, skin: skin, mouth: false, isCalm: true)
            m.melt(0.03, rough: 0.008) { m.ball(V(-0.06, 0, -0.025), V(0.17, 0.21, 0.185), hair) }
            // A broad moustache
            for s in [Float(1), -1] { m.melt(0.02, rough: 0.004) { m.rod(V(0.195, s * 0.01, -0.06), V(0.18, s * 0.08, -0.085), 0.036, 0.034, hair); m.rod(V(0.18, s * 0.08, -0.085), V(0.145, s * 0.14, -0.055), 0.034, 0.012, hair) } }
            // The hard hat: a dome, three ribs, a peak in front and the clan's band
            m.put(V(-0.02, 0, 0.085), y: -13) {
                m.melt(0.006) { m.ball(.zero, V(0.25, 0.25, 0.205), hat); m.box(V(0, 0, -0.2), V(0.4, 0.4, 0.215), hat, r: 0.01, cut: true) }
                m.melt(0.02) { m.lathe(.zero, [SIMD2(0.2, 0.0), SIMD2(0.295, -0.01), SIMD2(0.295, 0.018), SIMD2(0.2, 0.03)], hat, r: 0.013); m.ball(V(0.14, 0, 0.0), V(0.2, 0.2, 0.022), hat) }
                m.lathe(V(0, 0, 0.03), [SIMD2(0.2, 0), SIMD2(0.258, 0), SIMD2(0.253, 0.045), SIMD2(0.2, 0.045)], clan, r: 0.008)
                for (y, h) in [(Float(0), Float(0.222)), (0.085, 0.205), (-0.085, 0.205)] { m.slab(V(0, y, 0), (0...12).map { let a = Float($0) / 12 * .pi; return SIMD2(cos(a) * 0.237, 0.05 + sin(a) * (h - 0.05)) }, y == 0 ? 0.03 : 0.016, Kit.tone(hat, 1.04), r: 0.014) }
                m.ball(V(0.25, 0, 0.075), V(0.025, 0.045, 0.04), gold)
            }
        }
    }
}
