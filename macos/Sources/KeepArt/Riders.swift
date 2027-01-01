import CoreGraphics
import simd

/// Those who are more than one body with a weapon: two with a log, one on an owl, one with a cloud. A set of their own.
enum Riders {
    static let folk = [RamCrew.folk, OwlRider.folk, Stormcaller.folk]
    static var all: [Look] { Troops.looks(folk) }
}

/// Two stout folk with a log between them in rope slings.
enum RamCrew {
    static let folk = Folk(name: "ram", box: CGRect(x: -70, y: -52, width: 150, height: 124), build: build, pose: pose, dress: dress, places: places)
    static let build = Build(hip: 0.26, legs: 0.1, thigh: 0.13, shin: 0.12, thick: 0.07, shoe: V(0.125, 0.085, 0.055), shoulder: V(0.01, 0.2, 0.25), upper: 0.17, lower: 0.17, head: V(0.05, 0, 0.43), skull: 1, size: 1)
    /// The one in front and the one behind, on different sides of the log, so that neither hides the other.
    static let places: @Sendable (Side) -> [V] = { let s: Float = $0 == .front ? 1 : -1; return [V(0.27, -0.33 * s, 0), V(-0.27, 0.33 * s, 0)] }

    /// `aim`: how far the log is swung forward and up. `hands[1]`: the free hand.
    static func pose(_ f: Frame) -> Pose {
        var p = Pose()
        p.feet = [Foot(x: 0.03, y: 0.12), Foot(x: -0.03, y: -0.12)]
        p.hands[1] = V(0.1, -0.33, 0.06); p.aim = .zero; p.lean = 4
        switch f {
        case .stand: break
        case .walk(let n):
            let s = Moves.swing(n), up = Moves.bob(n)
            p.feet = Moves.feet(n, 0.16, 0.12, wide: 0.11)
            p.hip = V(0, 0, 0.026 * up); p.lean = 13; p.roll = 4 * s; p.nod = -4 - 2 * up; p.sway = 0.05
            p.hands[1] = V(0.08 + 0.17 * s, -0.32, 0.09 + 0.03 * abs(s)); p.aim = V(0.05 * s, 0, 0.018 * up)
        case .strike(let n):
            p.feet = [Foot(x: 0.11, y: 0.13), Foot(x: -0.11, y: -0.13)]
            switch n {
            case 0: p.hip = V(-0.04, 0, -0.015); p.lean = -4; p.hands[1] = V(0.16, -0.33, 0.12); p.aim = V(-0.16, 0, 0.02)
            case 1: p.hip = V(-0.09, 0, -0.02); p.lean = -15; p.nod = -4; p.hands[1] = V(0.2, -0.33, 0.24); p.aim = V(-0.32, 0, 0.07); p.sway = -0.03
            case 2: p.hip = V(0.08, 0, -0.03); p.lean = 27; p.nod = -8; p.hands[1] = V(-0.14, -0.34, 0.14); p.aim = V(0.34, 0, 0.05); p.sway = 0.1; p.hit = 1
            case 3: p.hip = V(0.07, 0, -0.04); p.lean = 24; p.nod = -4; p.hands[1] = V(-0.1, -0.35, 0.1); p.aim = V(0.26, 0, 0.02); p.sway = 0.04; p.hit = 0.6
            default: p.hip = V(0.02, 0, -0.01); p.lean = 10; p.hands[1] = V(0.04, -0.34, 0.06); p.aim = V(0.1, 0, 0)
            }
        }
        return p
    }

    static func dress(_ f: Figure) {
        let m = f.m, log = V(f.p.aim.x, 0, 0.35 + f.p.aim.z)
        for (n, at) in places(f.side).enumerated() {
            m.put(at) {
                // The hand beside the log holds its sling
                var p = f.p
                let inner = at.y < 0 ? 0 : 1, s: Float = inner == 0 ? 1 : -1, hips = V(0, 0, build.hip) + p.hip, free = p.hands[1]
                let knot = Figure(m, p, build, f.side, isFoe: f.isFoe).inChest(log * V(0.75, 0, 1) + V(0.03, s * 0.27, 0.15) - hips)
                p.hands[inner] = knot; p.hands[1 - inner] = V(free.x, -s * abs(free.y), free.z); p.roll *= s
                person(Figure(m, p, build, f.side, isFoe: f.isFoe), n == 0)
            }
            sling(f, at, log)
        }
        beam(f, log)
    }
    static func sling(_ f: Figure, _ at: V, _ log: V) {
        let m = f.m, c = V(at.x + log.x, 0, log.z), s: Float = at.y < 0 ? -1 : 1, hand = V(at.x + log.x * 0.75 + 0.03, s * 0.06, log.z + 0.165)
        for d in [Float(-0.028), 0.028] { m.put(c + V(d, 0, 0), y: 90) { m.ring(.zero, 0.142, 0.022, Kit.rope) } }
        for d in [Float(-0.03), 0.03] { m.rod(c + V(d, s * 0.03, 0.14), hand + V(d * 0.3, s * 0.03, 0.02), 0.021, 0.021, Kit.rope) }
        m.ball(c + V(0, s * 0.03, 0.15), V(0.05, 0.04, 0.035), Kit.rope)
    }
    static func beam(_ f: Figure, _ log: V) {
        let m = f.m, bark = Mat(color: rgb(0x8C5430), stuff: .wood), cut = Mat(color: rgb(0xEBC07E), stuff: .wood), iron = Mat(color: rgb(0x77828F), stuff: .metal, shine: 0.6), gold = Kit.gold
        m.put(log) {
            m.melt(0.03, rough: 0.01) {
                m.rod(V(-0.66, 0, 0), V(0.56, 0, 0), 0.128, 0.122, bark)
                m.box(V(-0.86, 0, 0), V(0.18, 0.3, 0.3), bark, r: 0.01, cut: true)
                m.rod(V(-0.5, 0.05, 0.1), V(-0.53, 0.08, 0.19), 0.04, 0.03, bark)
            }
            m.put(V(-0.675, 0, 0), y: 90) { m.lathe(.zero, [SIMD2(0, -0.012), SIMD2(0.105, -0.012), SIMD2(0.105, 0.02), SIMD2(0, 0.02)], cut); m.ring(V(0, 0, -0.012), 0.065, 0.008, Kit.wood); m.ring(V(0, 0, -0.012), 0.03, 0.007, Kit.wood) }
            // The clan's cloth between the slings
            m.put(.zero, y: 90) { m.lathe(.zero, [SIMD2(0.1, -0.1), SIMD2(0.136, -0.1), SIMD2(0.136, 0.1), SIMD2(0.1, 0.1)], f.clan, r: 0.012); for z in [Float(-0.1), 0.1] { m.ring(V(0, 0, z), 0.134, 0.016, gold) } }
            // The iron cap: a blunt snout with studs
            m.put(V(0.5, 0, 0), y: 90) {
                m.lathe(.zero, [SIMD2(0, -0.03), SIMD2(0.155, -0.03), SIMD2(0.165, 0.1), SIMD2(0.15, 0.2), SIMD2(0.09, 0.27), SIMD2(0, 0.285)], iron, r: 0.025)
                m.ring(V(0, 0, -0.02), 0.157, 0.027, gold); m.ring(V(0, 0, 0.125), 0.166, 0.02, Kit.iron)
                for i in 0..<8 { let a = (Float(i) + 0.5) / 8 * 2 * .pi; m.ball(V(cos(a) * 0.172, sin(a) * 0.172, 0.05), 0.026, gold) }
                m.ball(V(0, 0, 0.285), V(0.06, 0.06, 0.035), gold)
            }
            if f.p.hit > 0 {
                // Splinters fly where it hits
                let spark = Mat(color: rgb(0xFFD35A), stuff: .glow)
                for i in 0..<9 { let a = Float(i) / 9 * 2 * .pi, d = V(0.25, cos(a), sin(a)), far = 0.13 + 0.07 * Float(i % 3); m.rod(V(0.8, 0, 0) + d * (far + (1 - f.p.hit) * 0.1), V(0.8, 0, 0) + d * (far + 0.11), 0.022 * f.p.hit, 0.006, i % 2 == 0 ? spark : cut) }
            }
        }
    }
    static func person(_ f: Figure, _ isFirst: Bool) {
        let m = f.m, p = f.p, skin = isFirst ? Troops.skin : Mat(color: rgb(0xB9774C), stuff: .skin, shine: 0.3), hair = isFirst ? Mat(color: rgb(0xD9692A), stuff: .straw, shine: 0.3) : Mat(color: rgb(0x3A2A26), stuff: .straw, shine: 0.3), leather = Troops.leather, gold = Kit.gold, shirt = isFirst ? f.clan : Troops.linen, trousers = Mat(color: rgb(0x6A5238), stuff: .cloth)
        f.legs(trousers, sock: Troops.linen, shoe: Kit.tone(leather, 0.75))
        f.hips { m.melt(0.05) { m.ball(V(0, 0, 0.03), V(0.19, 0.205, 0.11), trousers) } }
        f.chest {
            m.melt(0.07) { m.ball(V(0.03, 0, 0.11), V(0.215, 0.22, 0.17), shirt); m.ball(V(0, 0, 0.22), V(0.17, 0.215, 0.12), shirt) }
            // Apron of leather, or braces
            if isFirst { m.melt(0.01) { m.ball(V(0.045, 0, 0.09), V(0.22, 0.2, 0.18), leather); m.box(V(-0.3, 0, 0.09), V(0.43, 0.5, 0.5), leather, r: 0.01, cut: true) } }
            else { for s in [Float(1), -1] { m.melt(0.004) { m.ball(V(0.01, 0, 0.15), V(0.215, 0.236, 0.2), f.clan); for e in [Float(-1), 1] { m.box(V(0, s * 0.105 + e * 0.53, 0.15), V(0.6, 0.5, 0.6), f.clan, r: 0.01, cut: true) } } } }
            m.ring(V(0.02, 0, 0.055), 0.208, 0.034, Kit.tone(leather, 0.65)); m.ball(V(0.235, 0, 0.055), V(0.025, 0.05, 0.042), gold)
            for i in 0..<2 { f.arm(i, 0.07, sleeve: shirt, cuff: Kit.tone(leather, 1.15), skin: skin, palm: 0.085) }
        }
        f.head {
            let r = V(0.18, 0.192, 0.175)
            m.melt(0.05) { m.ball(.zero, r, skin); m.ball(V(0.03, 0, -0.085), V(0.145, 0.16, 0.105), skin) }
            f.face(r, hair, skin: skin, mouth: !isFirst)
            if isFirst {
                // A great moustache and an iron pot for a helmet
                m.melt(0.03) { for s in [Float(1), -1] { m.rod(V(0.18, s * 0.025, -0.065), V(0.15, s * 0.14, -0.095), 0.045, 0.03, hair); m.rod(V(0.15, s * 0.14, -0.095), V(0.12, s * 0.2, -0.03), 0.03, 0.01, hair) } }
                m.ball(V(-0.05, 0, -0.01), V(0.16, 0.2, 0.17), hair)
                m.put(V(-0.015, 0, 0.085), y: -8) {
                    m.lathe(.zero, [SIMD2(0, -0.02), SIMD2(0.205, -0.02), SIMD2(0.2, 0.09), SIMD2(0.13, 0.15), SIMD2(0, 0.165)], Mat(color: rgb(0x74808E), stuff: .metal, shine: 0.6), r: 0.02)
                    for i in 0..<8 { let a = Float(i) / 8 * 2 * .pi; m.ball(V(cos(a) * 0.212, sin(a) * 0.212, 0.06), 0.02, gold) }
                    m.ring(.zero, 0.212, 0.027, f.clan); m.ring(V(0, 0, 0.17), 0.035, 0.014, gold)
                }
            } else {
                // A kerchief, tied behind, and a short beard
                m.melt(0.03, rough: 0.008) { m.ball(V(0.045, 0, -0.125), V(0.14, 0.165, 0.085), hair); for s in [Float(1), -1] { m.ball(V(0.02, s * 0.165, -0.05), V(0.06, 0.04, 0.09), hair) } }
                m.melt(0.006) { m.ball(V(-0.012, 0, 0.02), V(0.198, 0.208, 0.19), f.clan); m.put(.zero, y: -14) { m.box(V(0, 0, -0.2), V(0.5, 0.5, 0.275), f.clan, r: 0.01, cut: true) } }
                m.ball(V(-0.2, 0, 0.03), V(0.05, 0.05, 0.04), f.clan)
                for s in [Float(1), -1] { m.rod(V(-0.21, 0, 0.03), V(-0.3 - p.sway, s * 0.07, -0.05 + p.sway), 0.025, 0.045, f.clan) }
                for (x, y) in [(Float(0.13), Float(0.1)), (0.15, -0.06), (0.02, 0.19), (0.02, -0.19), (0.05, 0.03)] { let d = simd_normalize(V(x, y, 0.14)); m.ball(V(-0.012, 0, 0.02) + d * V(0.198, 0.208, 0.19), V(0.022, 0.022, 0.022), Troops.linen) }
            }
        }
    }
}

/// A small rider on a great round owl. The body of the figure is the owl's.
enum OwlRider {
    static let folk = Folk(name: "owl", box: CGRect(x: -82, y: -52, width: 164, height: 146), build: build, pose: pose, dress: dress, aloft: 0.7, tips: [V(-0.07, 0, 0.02)] + (-1...1).map { V(cos(Float($0) * 0.6) * 0.135 + 0.01, sin(Float($0) * 0.6) * 0.135, 0.014) })
    static let size: Float = 1.14, high: Float = 0.7 * 32 / (Light.point * Light.up.z * size)
    static let build = Build(hip: high + 0.29, legs: 0.1, thigh: 0.1, shin: 0.1, thick: 0.05, shoe: V(0.11, 0.075, 0.035), shoulder: .zero, upper: 0.1, lower: 0.1, head: V(0.15, 0, 0.22), size: size)

    /// `aim.x`: how far the wings are up, in degrees, `aim.y` their tips. The feet are the claws, lifted or lowered from their height.
    static func pose(_ f: Frame) -> Pose {
        var p = Pose()
        p.feet = [Foot(y: 0.1), Foot(y: -0.1)]; p.aim = V(24, -14, 0); p.lean = -6
        func fly(_ up: Float) { p.hip.z = up; for i in 0..<2 { p.feet[i].z = up } }
        switch f {
        case .stand: break
        case .walk(let n):
            let a = Float(n) / 8 * 2 * .pi
            p.aim = V(8 + 34 * cos(a), 30 * sin(a), 0); p.lean = 10; p.nod = -8; p.sway = 0.08
            fly(-0.045 * cos(a + 0.5))
        case .strike(let n):
            switch n {
            case 0: fly(0.07); p.lean = -4; p.aim = V(46, 12, 0)
            case 1: fly(0.13); p.lean = 14; p.nod = 6; p.aim = V(64, 18, 0); p.sway = -0.04
            case 2: fly(-0.24); p.hip.x = -0.15; p.hip.z = -0.17; p.lean = -34; p.nod = 20; p.aim = V(40, 26, 0); p.sway = 0.16; p.hit = 1
            case 3: fly(-0.22); p.hip.x = -0.13; p.hip.z = -0.16; p.lean = -28; p.nod = 16; p.aim = V(6, -18, 0); p.sway = 0.08; p.hit = 0.7
            default: fly(-0.07); p.hip.x = -0.04; p.lean = -14; p.nod = 6; p.aim = V(-18, -24, 0)
            }
        }
        return p
    }

    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, brown = Mat(color: rgb(0x9A6236), stuff: .fur, shine: 0.1), dark = Mat(color: rgb(0x62391F), stuff: .fur, shine: 0.1), cream = Mat(color: rgb(0xF6E2B8), stuff: .fur, shine: 0.1), claw = Mat(color: rgb(0xF2A32A), stuff: .gloss, shine: 0.4), black = Mat(color: rgb(0x2A1A16), stuff: .gloss, shine: 0.9), white = Mat(color: rgb(0xFFFBF2), stuff: .gloss, shine: 0.5), amber = Mat(color: rgb(0xFFB81F), stuff: .gloss, shine: 0.7), gold = Kit.gold
        for i in 0..<2 {
            let s: Float = i == 0 ? 1 : -1, foot = p.feet[i], at = V(foot.x, foot.y, high + foot.z), top = V(0.02, s * 0.1, build.hip - 0.17) + p.hip
            m.rod(top, at + V(0, 0, 0.05), 0.085, 0.034, cream)
            m.put(at, z: s * 9) {
                m.melt(0.02) {
                    m.ball(V(0.02, 0, 0.05), V(0.05, 0.045, 0.04), claw)
                    for k in -1...1 { let d = V(cos(Float(k) * 0.6), sin(Float(k) * 0.6), 0); m.rod(V(0.02, 0, 0.05), d * 0.1 + V(0.01, 0, 0.04), 0.026, 0.024, claw) }
                    m.rod(V(0.02, 0, 0.05), V(-0.06, 0, 0.035), 0.025, 0.02, claw)
                }
                for k in -1...1 { let d = V(cos(Float(k) * 0.6), sin(Float(k) * 0.6), 0); m.rod(d * 0.11 + V(0.01, 0, 0.04), d * 0.145 + V(0.01, 0, 0.015), 0.018, 0.005, black) }
            }
        }
        f.chest {
            m.melt(0.08, rough: 0.008) { m.ball(.zero, V(0.25, 0.25, 0.26), brown); m.ball(V(0.07, 0, -0.03), V(0.21, 0.205, 0.215), cream) }
            // Rows of dark marks on the breast
            for (k, z) in [Float(-0.13), -0.06, 0.01].enumerated() { for j in 0..<(3 + k % 2) {
                let y = (Float(j) - Float(2 + k % 2) / 2) * 0.095, q = V(0.07, 0, -0.03), x = 0.21 * max(0, 1 - (y / 0.205) * (y / 0.205) - ((z + 0.03) / 0.215) * ((z + 0.03) / 0.215)).squareRoot()
                m.ball(q + V(x, y, z + 0.03), V(0.014, 0.026, 0.018), brown)
            } }
            // The tail, spread
            for k in -2...2 { m.put(V(-0.2, Float(k) * 0.035, -0.06), z: Float(k) * 13, y: 8 - p.sway * 60) { m.ball(V(-0.14, 0, 0), V(0.16, 0.045, 0.018), k % 2 == 0 ? dark : brown); m.ball(V(-0.26, 0, 0), V(0.045, 0.036, 0.021), cream) } }
            for s in [Float(1), -1] { wing(f, s, brown, dark, cream) }
            // The clan's blanket and its collar
            m.ball(V(-0.09, 0, 0.1), V(0.2, 0.215, 0.18), f.plaid); m.ball(V(-0.1, 0, 0.19), V(0.13, 0.12, 0.1), Kit.tone(Troops.leather, 0.9))
            m.put(V(0.1, 0, 0.1), y: 24) { m.ring(.zero, 0.195, 0.046, f.clan) }
            m.ball(V(0.315, 0, 0.0), 0.04, gold)
            rider(f)
        }
        f.head {
            m.melt(0.05, rough: 0.006) {
                m.ball(.zero, V(0.2, 0.245, 0.195), brown)
                // Tufts like ears
                for s in [Float(1), -1] { m.rod(V(0.05, s * 0.13, 0.13), V(0.0, s * 0.25, 0.3), 0.07, 0.012, dark) }
            }
            for s in [Float(1), -1] {
                m.put(V(0.145, s * 0.102, 0.01), z: s * 24, y: -6) {
                    m.ball(.zero, V(0.06, 0.122, 0.13), cream); m.ball(V(0.035, 0, 0), V(0.045, 0.094, 0.098), amber); m.ball(V(0.064, -s * 0.008, 0), V(0.03, 0.054, 0.06), black); m.ball(V(0.087, 0.018, 0.028), 0.018, white)
                    // A brow that looks stern
                    m.rod(V(0.05, -s * 0.09, 0.085), V(0.02, s * 0.1, 0.14), 0.03, 0.02, dark)
                }
            }
            m.melt(0.02) { m.ball(V(0.215, 0, -0.03), V(0.04, 0.04, 0.045), claw); m.rod(V(0.235, 0, -0.04), V(0.235, 0, -0.11), 0.034, 0.008, claw) }
        }
    }
    static func wing(_ f: Figure, _ s: Float, _ brown: Mat, _ dark: Mat, _ cream: Mat) {
        let m = f.m, up = f.p.aim.x, tip = f.p.aim.y
        /// A feather from its root outwards, `back` degrees to the tail.
        func feather(_ at: V, _ back: Float, _ long: Float, _ wide: Float, _ mat: Mat, end: Mat?) {
            m.put(at, z: s * back) { m.ball(V(0, s * long / 2, 0), V(wide, long / 2, 0.017), mat); if let end { m.ball(V(0, s * long * 0.87, 0), V(wide * 0.78, long * 0.15, 0.021), end) } }
        }
        m.put(V(-0.02, s * 0.19, 0.08), x: s * up) {
            for k in 0..<4 { feather(V(-0.03, s * (0.03 + Float(k) * 0.085), -0.01), 74 - Float(k) * 9, 0.28, 0.055, k % 2 == 0 ? dark : brown, end: cream) }
            m.melt(0.04) { m.rod(V(0.02, 0, 0.005), V(0.055, s * 0.32, 0.005), 0.062, 0.05, brown); m.ball(V(-0.03, s * 0.17, 0), V(0.1, 0.19, 0.034), brown) }
            // A band in the clan's colour, seen from above and below
            for k in 0..<4 { for z in [Float(-0.022), 0.022] { feather(V(-0.015, s * (0.05 + Float(k) * 0.085), z), 76 - Float(k) * 9, 0.17, 0.05, f.clan, end: nil) } }
            m.put(V(0.045, s * 0.32, 0), x: s * tip) {
                for k in 0..<5 { feather(V(-0.015 * Float(k), s * 0.005, -0.002 * Float(k)), 2 + Float(k) * 15, 0.36 - Float(k) * 0.022, 0.05, k % 2 == 0 ? dark : brown, end: cream) }
                m.ball(V(-0.01, s * 0.05, 0), V(0.065, 0.09, 0.036), brown)
            }
        }
    }
    static func rider(_ owl: Figure) {
        let m = owl.m, leather = Troops.leather, skin = Troops.skin, gold = Kit.gold, hit = owl.p.hit
        var p = Pose()
        p.lean = -owl.p.lean * 0.7 + 8 + hit * 12; p.nod = hit * 6; p.hands = [V(0.16, 0.09, 0.09), hit > 0 ? V(0.2, -0.13, 0.22) : V(0.16, -0.09, 0.09)]
        m.put(V(-0.1, 0, 0.29)) {
            let f = Figure(m, p, Build(hip: 0, legs: 0.05, thigh: 0.1, shin: 0.1, thick: 0.05, shoe: V(0.07, 0.05, 0.03), shoulder: V(0, 0.105, 0.16), upper: 0.105, lower: 0.105, head: V(0.03, 0, 0.31), skull: 0.86), owl.side, isFoe: owl.isFoe)
            for s in [Float(1), -1] { m.rod(V(0, s * 0.06, 0.02), V(0.1, s * 0.2, -0.05), 0.055, 0.05, Troops.linen); m.melt(0.03) { m.rod(V(0.1, s * 0.2, -0.05), V(0.08, s * 0.235, -0.15), 0.052, 0.045, leather); m.ball(V(0.11, s * 0.24, -0.165), V(0.07, 0.04, 0.035), leather) } }
            f.chest {
                m.melt(0.05) { m.ball(V(0, 0, 0.08), V(0.105, 0.115, 0.12), f.clan); m.ball(V(0, 0, 0.15), V(0.09, 0.12, 0.07), f.clan) }
                m.ring(V(0, 0, 0.045), 0.1, 0.022, leather)
                for i in 0..<2 { f.arm(i, 0.045, sleeve: f.clan, cuff: leather, skin: skin, palm: 0.052) }
                // The scarf flies behind
                m.ring(V(0.01, 0, 0.205), 0.07, 0.037, gold)
                for s in [Float(1), -1] { m.melt(0.02) { m.rod(V(-0.07, s * 0.02, 0.2), V(-0.18, s * 0.05, 0.17 + owl.p.sway), 0.03, 0.035, gold); m.rod(V(-0.18, s * 0.05, 0.17 + owl.p.sway), V(-0.28, s * 0.07, 0.19 + owl.p.sway * 0.5), 0.035, 0.03, gold) } }
            }
            f.head {
                let r = V(0.17, 0.18, 0.17), cap = f.clan
                m.melt(0.05) { m.ball(.zero, r, skin); m.ball(V(0.03, 0, -0.08), V(0.125, 0.135, 0.1), skin) }
                f.face(r, cap, skin: skin)
                m.melt(0.006) { m.ball(V(-0.012, 0, 0.012), r * 1.1, cap); m.box(V(0.3, 0, -0.15), V(0.26, 0.5, 0.24), cap, r: 0.03, cut: true) }
                for s in [Float(1), -1] { m.ball(V(0.0, s * 0.18, -0.05), V(0.06, 0.035, 0.085), cap) }
                // Large goggles over the eyes
                m.ring(V(-0.005, 0, 0.035), 0.187, 0.02, Kit.tone(leather, 0.5))
                for s in [Float(1), -1] { m.put(V(0.155, s * 0.075, 0.03), z: s * 20, y: 90) { m.ring(.zero, 0.064, 0.022, gold); m.ball(.zero, V(0.062, 0.062, 0.035), Mat(color: rgb(0x58D8EE), stuff: .gloss, shine: 1)); m.ball(V(-0.025, 0.015, 0.03), V(0.018, 0.018, 0.01), Mat(color: V(1, 1, 1), stuff: .gloss)) } }
            }
        }
    }
}

/// A tall hooded figure with a storm cloud on a crooked staff.
enum Stormcaller {
    static let folk = Folk(name: "storm", box: CGRect(x: -84, y: -42, width: 172, height: 184), build: build, pose: pose, dress: dress)
    static let build = Build(hip: 0.42, legs: 0.07, thigh: 0.2, shin: 0.2, thick: 0.05, shoe: V(0.12, 0.07, 0.05), shoulder: V(0, 0.145, 0.3), upper: 0.19, lower: 0.19, head: V(0.05, 0, 0.475), skull: 1, size: 1.24)

    static func pose(_ f: Frame) -> Pose {
        var p = Pose()
        p.feet = [Foot(x: 0.05, y: 0.1), Foot(x: -0.05, y: -0.1)]
        p.hands = [V(0.16, 0.17, 0.13), V(0.16, -0.3, 0.2)]; p.aim = V(0.08, -0.16, 1); p.lean = 5
        switch f {
        case .stand: break
        case .walk(let n):
            let s = Moves.swing(n), up = Moves.bob(n)
            p.feet = Moves.feet(n, 0.15, 0.09, wide: 0.085)
            p.hip = V(0, 0, 0.02 * up); p.lean = 12; p.turn = -6 * s; p.nod = 3; p.sway = 0.07 - 0.03 * up
            p.hands = [V(0.14 - 0.1 * s, 0.2, 0.1), V(0.17 + 0.04 * s, -0.3, 0.2 + 0.015 * up)]; p.aim = V(0.16 + 0.09 * s, -0.16, 1)
        case .strike(let n):
            p.feet = [Foot(x: 0.1, y: 0.11), Foot(x: -0.1, y: -0.11)]
            switch n {
            case 0: p.hip.z = -0.03; p.lean = 12; p.hands = [V(0.2, 0.14, 0.2), V(0.12, -0.25, 0.2)]; p.aim = V(-0.15, -0.15, 1); p.hit = 0.15
            case 1: p.hip.z = 0.0; p.lean = -10; p.nod = -8; p.hands = [V(0.1, 0.32, 0.36), V(0.06, -0.24, 0.5)]; p.aim = V(-0.25, -0.1, 1); p.sway = -0.04; p.hit = 0.4
            case 2: p.hip = V(0.03, 0, -0.02); p.lean = 14; p.turn = 14; p.nod = -4; p.hands = [V(0.0, 0.34, 0.34), V(0.24, -0.25, 0.46)]; p.aim = V(0.42, -0.22, 1); p.sway = 0.14; p.hit = 1
            case 3: p.hip = V(0.03, 0, -0.03); p.lean = 15; p.turn = 12; p.hands = [V(0.02, 0.33, 0.24), V(0.24, -0.25, 0.38)]; p.aim = V(0.38, -0.2, 1); p.sway = 0.08; p.hit = 0.6
            default: p.lean = 8; p.hands = [V(0.12, 0.24, 0.16), V(0.22, -0.23, 0.25)]; p.aim = V(0.2, -0.06, 1); p.hit = 0.2
            }
        }
        return p
    }
    /// A zigzag from (0, 0) along z.
    static func bolt(_ m: Model, _ long: Float, _ wide: Float, _ mat: Mat) {
        let q = [SIMD2<Float>(-0.35, 0), SIMD2(0.45, 0), SIMD2(0.1, 0.36), SIMD2(0.62, 0.34), SIMD2(-0.3, 1), SIMD2(-0.05, 0.5), SIMD2(-0.6, 0.52)]
        m.slab(.zero, q.map { SIMD2($0.x * wide, $0.y * long) }, 0.022, mat, r: 0.008)
    }

    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, robe = Mat(color: rgb(0x4A3F9E), stuff: .cloth, shine: 0.12), deep = Mat(color: rgb(0x2C2566), stuff: .cloth, shine: 0.1), gold = Kit.gold, night = Mat(color: rgb(0x17132E), stuff: .cloth, shine: 0), glove = Mat(color: rgb(0xC9B8EA), stuff: .skin, shine: 0.3), eyes = Mat(color: rgb(0x9DF4FF), stuff: .glow), flash = Mat(color: rgb(0xFFE14A), stuff: .glow)
        f.legs(deep, sock: deep, shoe: Kit.tone(Troops.leather, 0.7))
        f.hips {
            // A long robe with a torn hem; it blows back
            let back = V(-p.sway, 0, 0)
            m.melt(0.05) {
                m.rod(V(0, 0, 0.1), back * 0.5 + V(0, 0, -0.14), 0.135, 0.165, robe)
                for i in 0..<13 { let a = Float(i) / 13 * 2 * .pi, d = V(cos(a), sin(a), 0), low: Float = i % 2 == 0 ? -0.255 : -0.215; m.rod(d * 0.1 + V(0, 0, 0.02), d * 0.185 + back * (0.55 - d.x * 0.35) + V(0, 0, low), 0.05, 0.034, i % 3 == 0 ? Kit.tone(robe, 0.85) : robe) }
            }
            m.ring(back * 0.4 + V(0, 0, -0.16), 0.19, 0.026, f.clan)
            m.ring(V(0, 0, 0.055), 0.142, 0.028, gold)
            m.box(V(0.165 - p.sway * 0.3, 0, -0.08), V(0.018, 0.045, 0.14), f.clan, r: 0.015)
        }
        f.chest {
            m.melt(0.06) { m.ball(V(0, 0, 0.13), V(0.135, 0.15, 0.17), robe); m.ball(V(0, 0, 0.27), V(0.13, 0.17, 0.1), robe) }
            // The clan's short cape with points
            m.melt(0.02) {
                m.lathe(V(0, 0, 0.27), [SIMD2(0.05, 0.11), SIMD2(0.12, 0.09), SIMD2(0.215, -0.03), SIMD2(0.19, -0.05), SIMD2(0.06, 0.04)], f.clan, r: 0.02)
                for i in 0..<10 { let a = (Float(i) + 0.5) / 10 * 2 * .pi, d = V(cos(a), sin(a), 0); m.rod(d * 0.19 + V(0, 0, 0.25), d * 0.225 + V(-p.sway * 0.4, 0, 0.14), 0.05, 0.012, f.clan) }
            }
            m.ball(V(0.165, 0, 0.32), V(0.035, 0.045, 0.045), gold)
            for i in 0..<2 {
                let a = f.shoulder(i), e = f.elbow(i), h = f.hand(i)
                // Wide sleeves that hang from the wrist
                m.melt(0.04) { m.rod(a, e, 0.07, 0.07, robe); m.rod(e, f.mixed(e, h, 0.72), 0.07, 0.092, robe); m.rod(f.mixed(e, h, 0.6), f.mixed(e, h, 0.55) + f.inChest(V(-0.03, 0, -0.13)), 0.07, 0.02, robe) }
                m.ball(f.mixed(e, h, 0.78), V(0.08, 0.08, 0.08), deep)
                m.ball(h, 0.07, glove)
            }
            let d = simd_normalize(f.inChest(p.aim)), cloud = f.hand(1) + d * 0.66
            f.along(f.hand(1), d) {
                let q = [V(0.02, 0, -0.5), V(-0.02, 0, -0.25), V(0.015, 0, 0), V(-0.035, 0, 0.18), V(0.03, 0, 0.34), V(-0.03, 0, 0.5)]
                m.melt(0.02) { for k in 0..<5 { m.rod(q[k], q[k + 1], 0.03, 0.03, Kit.oak) }; for s in [Float(1), -1] { m.rod(V(-0.03, 0, 0.48), V(s * 0.09 - 0.02, 0, 0.56), 0.028, 0.02, Kit.oak) }; m.ball(V(0.03, 0, 0.34), 0.042, Kit.oak) }
                for z in [Float(-0.1), 0.1] { m.ring(V(z * 0.1, 0, z), 0.032, 0.014, gold) }
                for i in 0..<3 { m.ball(V(0, 0.056, Float(i - 1) * 0.04), V(0.045, 0.026, 0.024), glove) }
            }
            // The cloud, darker below, with a spark under it
            let big = 1.14 + p.hit * 0.2, up = f.inChest(V(0, 0, 1)), look = f.inChest(f.eye), across = simd_normalize(simd_cross(look, up)), pale = Mat(color: rgb(0x8B98CC), stuff: .plain, shine: 0.1), grey = Mat(color: rgb(0x434C86), stuff: .plain, shine: 0.1)
            m.melt(0.05) {
                for (x, z, r) in [(Float(-0.13), Float(0.0), Float(0.085)), (0.0, 0.05, 0.125), (0.13, 0.01, 0.095), (0.06, 0.11, 0.09), (-0.07, 0.09, 0.085)] { m.ball(cloud + (across * x + up * z) * big, V(repeating: r * big), pale) }
                for x in [Float(-0.08), 0.03, 0.11] { m.ball(cloud + (across * x - up * 0.035) * big, V(repeating: 0.075 * big), grey) }
            }
            if p.hit < 0.5 { f.along(cloud - up * 0.05 + across * 0.12 + look * 0.03, -up) { bolt(m, 0.25 + p.hit * 0.2, 0.1, flash) } }
            else {
                // The stroke goes out ahead
                f.along(cloud + f.inChest(V(0.08, 0, -0.03)), f.inChest(V(1, 0, -0.42))) { bolt(m, 0.8 * p.hit, 0.24, flash) }
                for s in [Float(1), -1] { f.along(cloud + across * s * 0.1, across * s + up * 0.5) { m.put(V(0, 0, 0.09)) { bolt(m, 0.28 * p.hit, 0.12, flash) } } }
            }
            m.ball(f.hand(0) + f.inChest(V(0.02, 0.03, 0.09)), 0.028 + 0.03 * p.hit, eyes)
            m.lamps.append(Lamp(at: m.place(cloud - up * 0.2 + look * 0.1), color: V(2.6, 2.4, 1.0) * (0.5 + p.hit * 1.3), reach: 0.6 + p.hit * 0.5))
        }
        f.head {
            // A deep hood: a dark face with two lights
            m.ball(V(0.02, 0, -0.01), V(0.155, 0.15, 0.16), night)
            for s in [Float(1), -1] { m.put(V(0.172, s * 0.062, 0.0), z: s * 20, x: s * 14) { m.ball(.zero, V(0.022, 0.043, 0.032 + p.hit * 0.01), eyes) } }
            m.melt(0.05) {
                m.ball(V(-0.03, 0, 0.01), V(0.2, 0.205, 0.215), robe)
                m.rod(V(-0.04, 0, 0.14), V(-0.13, 0, 0.3), 0.12, 0.065, robe); m.rod(V(-0.13, 0, 0.3), V(-0.27 - p.sway, 0, 0.33 + p.sway * 0.5), 0.065, 0.02, robe)
                m.ball(V(0.16, 0, -0.03), V(0.1, 0.13, 0.155), robe, cut: true)
            }
            m.put(V(0.125, 0, -0.025), y: 84) { m.melt(0.03) { for i in 0..<16 { let a = Float(i) / 16 * 2 * .pi, b = Float(i + 1) / 16 * 2 * .pi; m.rod(V(cos(a) * 0.165, sin(a) * 0.145, 0), V(cos(b) * 0.165, sin(b) * 0.145, 0), 0.024, 0.024, f.clan) } } }
            m.ball(V(-0.28 - p.sway, 0, 0.32 + p.sway * 0.5), 0.034, gold)
        }
    }
}
