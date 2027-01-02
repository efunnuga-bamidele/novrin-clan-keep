import CoreGraphics
import simd

/// Where a foot stands, seen from the ground point: forward, to the left, lifted, and its toes turned down (degrees).
struct Foot { var x: Float = 0, y: Float = 0, z: Float = 0, tip: Float = 0 }

/// One moment of a figure. It looks along x, its left is y. Degrees and squares.
struct Pose {
    /// The hips away from their place; the chest bent forward, turned to the left, tilted to the right.
    var hip = V.zero, lean: Float = 0, turn: Float = 0, roll: Float = 0
    var nod: Float = 0, look: Float = 0
    var feet = [Foot(), Foot()]
    /// The hands, from the hips, turned with the chest.
    var hands = [V.zero, V.zero]
    /// Where the weapon points and where the shield looks; not turned with the chest.
    var aim = V(0, 0, 1), cover = V(0.6, 0.7, 0.1)
    /// How far hair and cloth swing back.
    var sway: Float = 0
    /// 1 right at the blow: the stone is gone, the lantern shines.
    var hit: Float = 0
}

/// The measures of a body. Places of the chest are measured from the hips.
struct Build: Sendable {
    var hip: Float, legs: Float, thigh: Float, shin: Float, thick: Float
    /// Half of the shoe's sides.
    var shoe: V
    var shoulder: V, upper: Float, lower: Float, head: V
    /// How much larger the head is than it is modelled, and the whole figure.
    var skull: Float = 1, size: Float = 1
}

enum Frame: Equatable {
    case stand, walk(Int), strike(Int)
    static let all: [Frame] = [.stand] + (0..<8).map { .walk($0) } + (0..<5).map { .strike($0) }
    var name: String { switch self { case .stand: "stand"; case .walk(let n): "walk\(n)"; case .strike(let n): "strike\(n)" } }
}
/// The other two directions are these, mirrored.
enum Side: String, CaseIterable {
    case front, back
    /// Turned a little further to the viewer, or away, than the field's squares, so that more of the face or the back is seen.
    var degrees: Float { self == .front ? 16 : -100 }
}

/// A body in a pose, for the clothes to be put on.
final class Figure {
    let m: Model, p: Pose, b: Build, side: Side, isFoe: Bool, clan: Mat, plaid: Mat, eye: V
    init(_ m: Model, _ p: Pose, _ b: Build, _ side: Side, isFoe: Bool) {
        self.m = m; self.p = p; self.b = b; self.side = side; self.isFoe = isFoe
        clan = Kit.cloth(isFoe); plaid = Mat(color: clan.color * 1.12, stuff: .plaid, shine: 0.1)
        eye = simd_quatf(angle: -side.degrees * .pi / 180, axis: V(0, 0, 1)).act(Light.toEye)
    }
    func hips(_ work: () -> Void) { m.put(V(0, 0, b.hip) + p.hip, z: p.turn * 0.3, x: p.roll * 0.5, work) }
    func chest(_ work: () -> Void) { m.put(V(0, 0, b.hip) + p.hip, z: p.turn, y: p.lean, x: p.roll, work) }
    /// The head keeps looking ahead while the chest turns.
    func head(_ work: () -> Void) { chest { m.put(b.head, z: p.look - p.turn * 0.75, y: p.nod - p.lean * 0.6, scale: b.skull, work) } }
    /// A direction as the chest sees it.
    func inChest(_ v: V) -> V {
        func q(_ d: Float, _ a: V) -> simd_quatf { simd_quatf(angle: d * .pi / 180, axis: a) }
        return (q(p.turn, V(0, 0, 1)) * q(p.lean, V(0, 1, 0)) * q(p.roll, V(1, 0, 0))).inverse.act(v)
    }
    /// Inside, z goes along `d`, and y looks at the viewer as far as it can.
    func along(_ at: V, _ d: V, _ work: () -> Void) {
        let n = simd_normalize(d), z = atan2(n.y, n.x), y = acos(min(1, max(-1, n.z))), e = (simd_quatf(angle: z, axis: V(0, 0, 1)) * simd_quatf(angle: y, axis: V(0, 1, 0))).inverse.act(inChest(eye))
        m.put(at, z: z * 180 / .pi, y: y * 180 / .pi) { m.put(.zero, z: atan2(-e.x, e.y) * 180 / .pi, work) }
    }
    /// Elbow or knee between two ends.
    static func joint(_ a: V, _ c: V, _ one: Float, _ two: Float, _ to: V) -> V {
        let l = simd_length(c - a), u = (c - a) / l, x = (l * l + one * one - two * two) / (2 * l), q = to - u * simd_dot(to, u)
        return a + u * x + simd_normalize(q) * max(0, one * one - x * x).squareRoot()
    }
    static func reach(_ a: V, _ c: V, _ far: Float) -> V { let l = simd_length(c - a); return l > far ? a + (c - a) * (far / l) : c }

    func hand(_ i: Int) -> V { Self.reach(shoulder(i), p.hands[i], (b.upper + b.lower) * 0.99) }
    func shoulder(_ i: Int) -> V { b.shoulder * V(1, i == 0 ? 1 : -1, 1) }
    func elbow(_ i: Int) -> V { Self.joint(shoulder(i), hand(i), b.upper, b.lower, V(-0.5, i == 0 ? 0.8 : -0.8, -0.5)) }
    /// A lifted shoe is raised so far that neither toes nor heel go into the ground.
    static func sole(_ f: Foot, _ shoe: V) -> V { V(f.x, f.y, f.z + (f.tip > 0 ? shoe.x * 1.35 : shoe.x * 0.7) * abs(sin(f.tip * .pi / 180))) }
    /// Short legs in shoes, `sock` from the knee down.
    func legs(_ skin: Mat, sock: Mat, shoe: Mat) {
        for i in 0..<2 {
            let s: Float = i == 0 ? 1 : -1, f = p.feet[i], at = Self.sole(f, b.shoe), a = V(0, 0, b.hip) + p.hip + V(0, s * b.legs, 0)
            let c = Self.reach(a, at + V(-b.shoe.x * 0.15, 0, b.shoe.z * 1.9), (b.thigh + b.shin) * 0.99), k = Self.joint(a, c, b.thigh, b.shin, V(1, s * 0.25, 0))
            m.melt(0.03) { m.rod(a, k, b.thick, b.thick * 0.9, skin); m.rod(mixed(k, c, 0.3), c, b.thick * 1.06, b.thick * 0.92, sock) }
            m.rod(mixed(k, c, 0.24), mixed(k, c, 0.34), b.thick * 1.14, b.thick * 1.14, Kit.tone(sock, 0.8))
            m.put(at, z: s * 9, y: f.tip) {
                m.melt(0.05) {
                    m.box(V(b.shoe.x * 0.3, 0, b.shoe.z), b.shoe, shoe, r: b.shoe.z * 0.95)
                    m.ball(V(b.shoe.x * 0.75, 0, b.shoe.z * 1.15), V(b.shoe.x * 0.5, b.shoe.y * 0.98, b.shoe.z * 0.95), shoe)
                    m.rod(V(-b.shoe.x * 0.15, 0, b.shoe.z), V(-b.shoe.x * 0.15, 0, b.shoe.z * 2.1), b.thick * 1.12, b.thick * 1.12, shoe)
                }
                m.ring(V(-b.shoe.x * 0.15, 0, b.shoe.z * 2.5), b.thick * 1.02, b.thick * 0.26, Kit.tone(shoe, 1.35))
            }
        }
    }
    /// An arm in a sleeve, with a large hand.
    func arm(_ i: Int, _ thick: Float, sleeve: Mat, cuff: Mat, skin: Mat, palm: Float = 0.078) {
        let a = shoulder(i), e = elbow(i), h = hand(i)
        m.melt(0.03) { m.rod(a, e, thick * 1.1, thick, sleeve); m.rod(e, h, thick * 0.8, thick * 0.85, skin); m.ball(h, palm, skin) }
        m.rod(mixed(e, h, 0.15), mixed(e, h, 0.6), thick * 1.02, thick * 1.1, cuff)
    }
    func mixed(_ a: V, _ c: V, _ t: Float) -> V { a + (c - a) * t }
    /// Two open eyes, brows and a smile on a head of this size.
    func face(_ r: V, _ hair: Mat, skin: Mat, mouth: Bool = true, isCalm: Bool = false) {
        let white = Mat(color: rgb(0xFFFBF2), stuff: .gloss, shine: 0.5), dark = Mat(color: rgb(0x2A1A16), stuff: .gloss, shine: 0.9), blush = Mat(color: skin.color * V(1, 0.78, 0.72), stuff: .skin, shine: 0.3)
        func on(_ y: Float, _ z: Float, _ out: Float) -> V { V(r.x * max(0, 1 - y * y - z * z).squareRoot() + out * r.x, y * r.y, z * r.z) }
        for s in [Float(1), -1] {
            m.ball(on(0.37 * s, 0.08, -0.07), V(0.17, 0.25, 0.32) * r.x, white)
            m.ball(on(0.335 * s, 0.05, 0.045), V(0.09, 0.165, 0.22) * r.x, dark)
            m.ball(on(0.335 * s + 0.06, 0.18, 0.12), 0.05 * r.x, white)
            // Calm: a lid over the eye and a lower brow
            if isCalm { m.ball(on(0.37 * s, 0.34, -0.06), V(0.19, 0.27, 0.17) * r.x, skin) }
            m.rod(on(0.17 * s, isCalm ? 0.4 : 0.5, 0.06), on(0.64 * s, 0.43, 0.06), 0.1 * r.x, 0.06 * r.x, hair)
            m.ball(on(0.62 * s, -0.22, -0.09), V(0.14, 0.18, 0.14) * r.x, blush)
        }
        m.ball(on(0, -0.1, 0.08), V(0.2, 0.19, 0.17) * r.x, blush)
        if mouth {
            m.ball(on(0, -0.45, 0.0), V(0.08, 0.27, 0.13) * r.x, Mat(color: rgb(0x7A2A24), stuff: .gloss))
            m.ball(on(0, -0.39, 0.03), V(0.07, 0.21, 0.055) * r.x, white)
        }
    }
}

/// Steps and blows that every two-legged figure can use.
enum Moves {
    /// Of both feet, `n` of 8; the left one begins in front. One foot always stands.
    static func feet(_ n: Int, _ stride: Float, _ lift: Float, wide: Float) -> [Foot] {
        (0..<2).map { i in
            let t = (Float(n) / 8 + (i == 0 ? 0 : 0.5)).truncatingRemainder(dividingBy: 1), y = i == 0 ? wide : -wide
            if t <= 0.5 { return Foot(x: stride * (1 - 4 * t), y: y) }
            let u = (t - 0.5) * 2
            return Foot(x: stride * (2 * u - 1), y: y, z: lift * sin(.pi * u), tip: mix(38, -22, u))
        }
    }
    /// -1 to 1: where the left foot is between behind and in front.
    static func swing(_ n: Int) -> Float { cos(Float(n) / 8 * 2 * .pi) }
    /// Up when the legs pass each other.
    static func bob(_ n: Int) -> Float { -cos(Float(n) / 8 * 4 * .pi) }
}

/// One kind of fighter: its measures, its poses, its clothes.
struct Folk: Sendable {
    let name: String, box: CGRect, build: Build, pose: @Sendable (Frame) -> Pose, dress: @Sendable (Figure) -> Void
    /// Where its people stand, round the ground point, if they are two.
    var places: @Sendable (Side) -> [V] = { _ in [.zero] }
    /// How high the field shows a flyer, in squares. Its shadow lies on the ground below.
    var aloft: Float = 0
    /// The ends of a flyer's claws, from the foot.
    var tips: [V] = []
    /// Degrees by which it shows more of its side than people do.
    var turned: Float = 0
    /// What is not a shoe: its place that lies furthest in a direction, from the foot.
    var ground: (@Sendable (V) -> V)?
    var flies: Bool { aloft > 0 }
    /// The same height in the model.
    var height: Float { aloft * 32 / (Light.point * Light.up.z * build.size) }
    func degrees(_ side: Side) -> Float { side.degrees + (side == .front ? -turned : turned) }
}

/// The people of the clans. They stand on a point, so their size is 0. A new one is a `Folk` in this list.
enum Troops {
    static let people = [Spearfolk.folk, Bullhide.folk, Slinger.folk, Magpie.folk, Herbalist.folk, Gunner.folk, Robot.folk]
    /// The machines and the riders are sets of their own, so that they can be rendered alone.
    static let folk = people + Machines.folk + Riders.folk + Crowd2.folk + Guard.folk
    static var all: [Look] { looks(people) }
    static func looks(_ these: [Folk]) -> [Look] {
        these.flatMap { f in [false, true].flatMap { isFoe in Side.allCases.flatMap { side in Frame.all.map { look(f, side, $0, isFoe: isFoe) } } } }
    }
    static func look(_ f: Folk, _ side: Side, _ frame: Frame, isFoe: Bool) -> Look {
        var l = Look("\(f.name)-\(side.rawValue)-\(frame.name)\(isFoe ? "-foe" : "")", size: 0, box: f.box) {
            let m = Model()
            m.put(V(f.aloft, f.aloft, 0), z: f.degrees(side), scale: f.build.size) { f.dress(Figure(m, f.pose(frame), f.build, side, isFoe: isFoe)) }
            return m
        }
        l.isTurned = true
        return l
    }
    /// Both feet in the picture, in points round the ground point: the foot itself, and the lowest place of a shoe that stands.
    static func feet(_ f: Folk, _ side: Side, _ frame: Frame) -> [(at: CGPoint, lowest: CGPoint?)] {
        let k = Light.point * f.build.size, shoe = f.build.shoe, r = shoe.z * 0.95
        func seen(_ v: V) -> CGPoint { CGPoint(x: Double(simd_dot(v, Light.right) * k), y: Double(simd_dot(v, Light.up) * k)) }
        let feet = f.pose(frame).feet, spots = f.places(side)
        // Of two people first the feet that lie across from each other, whose middle is the ground point
        return (spots.count == 1 ? [(0, V.zero), (1, .zero)] : [(0, spots[0]), (1, spots[1]), (1, spots[0]), (0, spots[1])]).map { i, spot in
            let foot = feet[i]
            let all = simd_quatf(angle: f.degrees(side) * .pi / 180, axis: V(0, 0, 1)), own = all * simd_quatf(angle: (i == 0 ? 9 : -9) * .pi / 180, axis: V(0, 0, 1)), d = own.inverse.act(-Light.up)
            let box = V(shoe.x * 0.3, 0, shoe.z) + simd_sign(d) * (shoe - r) + d * r, h = shoe * V(0.5, 0.98, 0.95), toe = V(shoe.x * 0.75, 0, shoe.z * 1.15) + d * h * h / simd_length(d * h)
            let at = all.act(spot + V(foot.x, foot.y, 0))
            if let ground = f.ground { return (seen(at), seen(at + all.act(ground(all.inverse.act(-Light.up))))) }
            if f.aloft > 0 { return (seen(at), f.tips.map { seen(at + V(0, 0, foot.z) + own.act($0)) }.min { $0.y < $1.y }) }
            // The log lies before the shoes of one of the two
            if spots.count == 2, spot != spots[side == .front ? 1 : 0] { return (seen(at), nil) }
            return (seen(at), foot.z > 0 || foot.tip != 0 ? nil : seen(at + own.act(simd_dot(box, d) > simd_dot(toe, d) ? box : toe)))
        }
    }
    static let skin = Mat(color: rgb(0xF3B086), stuff: .skin, shine: 0.3), leather = Mat(color: rgb(0x8A4E2A), stuff: .cloth, shine: 0.3), linen = Mat(color: rgb(0xF3E3C0), stuff: .cloth), steel = Mat(color: rgb(0xC9D6E2), stuff: .metal, shine: 0.6)
}

enum Spearfolk {
    static let folk = Folk(name: "spear", box: CGRect(x: -40, y: -38, width: 104, height: 122), build: build, pose: pose, dress: dress)
    static let build = Build(hip: 0.3, legs: 0.088, thigh: 0.14, shin: 0.14, thick: 0.06, shoe: V(0.115, 0.076, 0.052), shoulder: V(0, 0.17, 0.235), upper: 0.14, lower: 0.14, head: V(0.02, 0, 0.485), skull: 1.1, size: 1.06)

    static func pose(_ f: Frame) -> Pose {
        var p = Pose()
        p.feet = [Foot(x: 0.02, y: 0.1), Foot(x: -0.02, y: -0.1)]
        p.hands = [V(0.12, 0.28, 0.07), V(0.14, -0.27, 0.12)]
        p.aim = V(0.06, -0.06, 1); p.cover = V(0.72, 0.66, 0.16)
        switch f {
        case .stand: break
        case .walk(let n):
            let s = Moves.swing(n), up = Moves.bob(n)
            p.feet = Moves.feet(n, 0.17, 0.125, wide: 0.085)
            p.hip = V(0.01, 0, 0.03 * up); p.lean = 10; p.turn = -11 * s; p.roll = 3 * s; p.nod = -2 * up
            p.hands = [V(0.13 - 0.06 * s, 0.28, 0.11 + 0.015 * up), V(0.13 + 0.07 * s, -0.25, 0.15)]
            p.aim = V(0.36 + 0.05 * s, -0.02, 1); p.sway = 0.05 - 0.02 * up
        case .strike(let n):
            p.feet = [Foot(x: 0.13, y: 0.1), Foot(x: -0.13, y: -0.1)]
            switch n {
            case 0: p.turn = -18; p.lean = -2; p.hands = [V(0.14, 0.27, 0.09), V(0.0, -0.3, 0.22)]; p.aim = V(1, 0.05, 0.55)
            case 1: p.hip = V(-0.06, 0, -0.01); p.turn = -34; p.lean = -9; p.hands = [V(0.14, 0.28, 0.1), V(-0.12, -0.25, 0.27)]; p.aim = V(1, 0.04, 0.12); p.sway = -0.03
            case 2: p.hip = V(0.08, 0, -0.035); p.turn = 30; p.lean = 17; p.hands = [V(0.02, 0.3, 0.12), V(0.27, -0.14, 0.24)]; p.aim = V(1, 0.02, 0.03); p.cover = V(0.4, 0.9, 0.15); p.sway = 0.1
            case 3: p.hip = V(0.09, 0, -0.045); p.turn = 34; p.lean = 21; p.hands = [V(0.0, 0.3, 0.11), V(0.27, -0.12, 0.2)]; p.aim = V(1, 0.02, -0.06); p.cover = V(0.4, 0.9, 0.15); p.sway = 0.02
            default: p.hip = V(0.02, 0, -0.01); p.turn = 6; p.lean = 7; p.hands = [V(0.12, 0.27, 0.1), V(0.14, -0.25, 0.18)]; p.aim = V(1, 0, 0.75)
            }
        }
        return p
    }

    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, hair = Mat(color: rgb(0xD9601F), stuff: .straw, shine: 0.3), skin = Troops.skin, leather = Troops.leather, linen = Troops.linen, gold = Kit.gold
        f.legs(skin, sock: linen, shoe: leather)
        f.hips {
            // The kilt, in folds
            m.melt(0.025) {
                m.lathe(.zero, [SIMD2(0, 0.08), SIMD2(0.13, 0.07), SIMD2(0.165, -0.06), SIMD2(0, -0.06)], f.plaid)
                for i in 0..<14 { let a = Float(i) / 14 * 2 * .pi, d = V(cos(a), sin(a), 0); m.rod(d * 0.125 + V(0, 0, 0.06), d * 0.178 + V(-p.sway * 0.5, 0, -0.06), 0.02, 0.034, f.plaid) }
            }
        }
        f.chest {
            let c = V(0, 0, 0.155), r = V(0.15, 0.175, 0.17)
            m.melt(0.05) { m.ball(c, r, linen); m.ball(V(0, 0, 0.06), V(0.145, 0.155, 0.1), linen) }
            // The sash over the right shoulder
            m.melt(0.004) {
                m.ball(c, r * 1.1, f.plaid)
                m.put(c, x: 42) { m.box(V(0, 0, 0.36), V(0.5, 0.5, 0.28), f.plaid, r: 0.01, cut: true); m.box(V(0, 0, -0.36), V(0.5, 0.5, 0.28), f.plaid, r: 0.01, cut: true) }
            }
            m.ball(V(0.155, -0.075, 0.24), V(0.03, 0.04, 0.04), gold)
            m.lathe(V(0, 0, 0.055), [SIMD2(0.135, -0.022), SIMD2(0.165, -0.022), SIMD2(0.165, 0.022), SIMD2(0.135, 0.022)], Kit.tone(leather, 0.7), r: 0.01)
            m.box(V(0.17, 0, 0.055), V(0.016, 0.04, 0.034), gold, r: 0.012)
            for i in 0..<2 {
                let a = f.shoulder(i), e = f.elbow(i), h = f.hand(i)
                m.melt(0.03) { m.rod(a, e, 0.068, 0.062, linen); m.rod(e, h, 0.046, 0.05, skin); m.ball(h, V(0.082, 0.078, 0.08), skin) }
                m.rod(f.mixed(e, h, 0.3), f.mixed(e, h, 0.66), 0.06, 0.063, leather)
            }
            // Long spear
            f.along(f.hand(1), f.inChest(p.aim)) {
                m.rod(V(0, 0, -0.4), V(0, 0, 0.78), 0.024, 0.024, Kit.pale)
                m.rod(V(0, 0, 0.7), V(0, 0, 0.78), 0.036, 0.032, gold)
                m.slab(V(0, 0, 0.78), [SIMD2(0, 0), SIMD2(0.07, 0.09), SIMD2(0.045, 0.17), SIMD2(0, 0.27), SIMD2(-0.045, 0.17), SIMD2(-0.07, 0.09)], 0.018, Troops.steel)
                m.rod(V(0, 0, 0.79), V(0, 0, 1.0), 0.024, 0.008, Kit.tone(Troops.steel, 1.15))
                m.melt(0.02) { m.ball(V(0, 0, 0.67), 0.045, f.clan); m.rod(V(0, 0, 0.67), V(0.05, 0, 0.56), 0.03, 0.02, f.clan); m.rod(V(0, 0, 0.67), V(-0.04, 0.02, 0.54), 0.03, 0.02, f.clan) }
                // Fingers round it
                for i in 0..<3 { m.ball(V(0, 0.064, Float(i - 1) * 0.044), V(0.05, 0.028, 0.026), skin) }
            }
            // Round shield
            let n = f.inChest(simd_normalize(p.cover))
            f.along(f.hand(0) + n * 0.055, n) {
                m.lathe(.zero, [SIMD2(0, -0.012), SIMD2(0.2, -0.012), SIMD2(0.2, 0.0), SIMD2(0, 0.0)], Kit.oak, r: 0.008)
                m.lathe(.zero, [SIMD2(0, 0.004), SIMD2(0.19, 0.004), SIMD2(0.15, 0.03), SIMD2(0, 0.048)], f.clan, r: 0.012)
                m.ring(.zero, 0.2, 0.026, Kit.pale)
                for i in 0..<4 { let a = (Float(i) + 0.5) / 2 * .pi; m.ring(V(cos(a) * 0.125, sin(a) * 0.125, 0.042), 0.034, 0.014, linen) }
                m.ball(V(0, 0, 0.05), V(0.066, 0.066, 0.055), gold); m.ring(V(0, 0, 0.05), 0.068, 0.014, Kit.tone(gold, 0.8))
                for i in 0..<8 { let a = Float(i) / 8 * 2 * .pi; m.ball(V(cos(a) * 0.2, sin(a) * 0.2, 0.022), 0.019, gold) }
            }
        }
        f.head {
            let r = V(0.195, 0.2, 0.19)
            m.melt(0.05) { m.ball(.zero, r, skin); m.ball(V(0.03, 0, -0.09), V(0.14, 0.15, 0.11), skin); for s in [Float(1), -1] { m.ball(V(0, s * 0.2, -0.02), V(0.035, 0.03, 0.045), skin) } }
            f.face(r, hair, skin: skin, isCalm: true)
            m.melt(0.03, rough: 0.008) { m.ball(V(-0.055, 0, -0.025), V(0.175, 0.212, 0.195), hair) }
            for s in [Float(1), -1] {
                // A braid at each side
                m.melt(0.014) { for i in 0..<4 { let t = Float(i); m.ball(V(0.045 - p.sway * t * 0.6, s * (0.195 + 0.012 * t), -0.07 - 0.052 * t), V(0.045, 0.045, 0.038) * (1 - t * 0.07), hair) } }
                m.ball(V(0.045 - p.sway * 2.2, s * 0.24, -0.27), V(0.03, 0.03, 0.022), gold)
                m.ball(V(0.045 - p.sway * 2.5, s * 0.242, -0.305), V(0.03, 0.03, 0.035), hair)
            }
            // Leather cap with a rolled brim and an eagle's feather
            m.put(V(-0.01, 0, 0.06), y: -6) {
                m.melt(0.006) { m.ball(.zero, V(0.212, 0.218, 0.17), leather); m.box(V(0, 0, -0.2), V(0.4, 0.4, 0.235), leather, r: 0.01, cut: true) }
                m.ring(V(0, 0, 0.045), 0.2, 0.034, Kit.tone(leather, 1.45))
                for a in [Float(0), 90] { m.put(.zero, z: a) { m.slab(.zero, [SIMD2(0.216, 0.04), SIMD2(0.17, 0.125), SIMD2(0, 0.182), SIMD2(-0.17, 0.125), SIMD2(-0.216, 0.04), SIMD2(0, 0.06)], 0.017, Kit.tone(leather, 0.72)) } }
                m.ball(V(0, 0, 0.175), V(0.035, 0.035, 0.022), gold)
                m.put(V(0.03, -0.2, 0.06), y: -24 - p.sway * 90, x: 16) {
                    m.slab(.zero, [SIMD2(0, 0), SIMD2(0.035, 0.07), SIMD2(0.038, 0.16), SIMD2(0, 0.2), SIMD2(-0.032, 0.14), SIMD2(-0.028, 0.06)], 0.012, linen)
                    m.slab(V(0, 0, 0.16), [SIMD2(0.038, 0), SIMD2(0.03, 0.06), SIMD2(0, 0.11), SIMD2(-0.03, 0.05), SIMD2(-0.034, -0.01)], 0.013, Mat(color: rgb(0x4A3428), stuff: .cloth))
                }
                m.ball(V(0.04, -0.215, 0.05), 0.034, gold)
            }
        }
    }
}

enum Bullhide {
    static let folk = Folk(name: "bull", box: CGRect(x: -54, y: -36, width: 114, height: 124), build: build, pose: pose, dress: dress)
    static let build = Build(hip: 0.3, legs: 0.13, thigh: 0.14, shin: 0.13, thick: 0.088, shoe: V(0.14, 0.1, 0.06), shoulder: V(0.0, 0.3, 0.37), upper: 0.22, lower: 0.22, head: V(0.13, 0, 0.545), skull: 1.06, size: 1.14)

    static func pose(_ f: Frame) -> Pose {
        var p = Pose()
        p.feet = [Foot(x: 0.02, y: 0.16), Foot(x: -0.02, y: -0.16)]
        p.hands = [V(0.16, 0.43, 0.06), V(0.16, -0.43, 0.06)]; p.lean = 6
        switch f {
        case .stand: break
        case .walk(let n):
            let s = Moves.swing(n), up = Moves.bob(n)
            p.feet = Moves.feet(n, 0.17, 0.12, wide: 0.15)
            p.hip = V(0.01, 0, 0.028 * up); p.lean = 13; p.turn = -13 * s; p.roll = 6 * s; p.nod = -3 * up
            p.hands = [V(0.16 - 0.18 * s, 0.42, 0.08 + 0.04 * abs(s)), V(0.16 + 0.18 * s, -0.42, 0.08 + 0.04 * abs(s))]; p.sway = 0.04 - 0.02 * up
        case .strike(let n):
            p.feet = [Foot(x: 0.1, y: 0.17), Foot(x: -0.1, y: -0.17)]
            switch n {
            case 0: p.lean = -4; p.hip.z = -0.02; p.hands = [V(0.28, 0.36, 0.42), V(0.28, -0.36, 0.42)]
            case 1: p.lean = -14; p.hip = V(-0.03, 0, 0.0); p.nod = -6; p.hands = [V(0.04, 0.34, 0.76), V(0.04, -0.34, 0.76)]; p.sway = -0.03
            case 2: p.lean = 24; p.hip = V(0.04, 0, -0.03); p.hands = [V(0.42, 0.14, 0.27), V(0.42, -0.14, 0.27)]; p.sway = 0.08
            case 3: p.lean = 32; p.hip = V(0.05, 0, -0.06); p.nod = 4; p.hands = [V(0.38, 0.15, 0.14), V(0.38, -0.15, 0.14)]; p.sway = 0.02
            default: p.lean = 15; p.hip.z = -0.02; p.hands = [V(0.28, 0.34, 0.1), V(0.28, -0.34, 0.1)]
            }
        }
        return p
    }

    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, hide = Mat(color: rgb(0x6B3C22), stuff: .fur, shine: 0.1), mane = Mat(color: rgb(0xC58A4C), stuff: .fur, shine: 0.1), pale = Mat(color: rgb(0xD9A566), stuff: .fur, shine: 0.1), beard = Mat(color: rgb(0xD9C7AC), stuff: .straw, shine: 0.25), skin = Mat(color: rgb(0xE79B72), stuff: .skin, shine: 0.3), horn = Mat(color: rgb(0xEFD6A2), stuff: .skin, shine: 0.5), gold = Kit.gold, steel = Mat(color: rgb(0x8C9AA8), stuff: .metal, shine: 0.5)
        f.legs(skin, sock: pale, shoe: Kit.tone(Troops.leather, 0.75))
        f.hips {
            m.melt(0.03) {
                m.lathe(.zero, [SIMD2(0, 0.1), SIMD2(0.21, 0.09), SIMD2(0.235, -0.065), SIMD2(0, -0.065)], f.plaid)
                for i in 0..<16 { let a = Float(i) / 16 * 2 * .pi, d = V(cos(a), sin(a), 0); m.rod(d * 0.2 + V(0, 0, 0.06), d * 0.25 + V(-p.sway * 0.5, 0, -0.06), 0.025, 0.042, f.plaid) }
            }
        }
        /// Locks of hair hanging from a round body, row by row.
        func shag(_ c: V, _ r: V, _ rows: [Float], _ n: Int, _ long: Float, _ mat: Mat, isOpen: Bool = false) {
            for (k, e) in rows.enumerated() { for i in 0..<n {
                let a = (Float(i) + (k % 2 == 0 ? 0 : 0.5)) / Float(n) * 2 * .pi, d = V(cos(a) * cos(e), sin(a) * cos(e), sin(e)), far = m.luck.any(0.85, 1.2), tint = m.luck.any(0.8, 1.2)
                if isOpen, d.x > 0.72 { continue }
                let at = c + d * r
                m.rod(at - d * 0.03, at + V(d.x * 0.055 - p.sway * 0.5, d.y * 0.055, -long * far), 0.055, 0.012, Kit.tone(mat, tint))
            } }
        }
        f.chest {
            m.melt(0.08) { m.ball(V(0.02, 0, 0.13), V(0.215, 0.235, 0.17), f.clan); m.ball(V(0.01, 0, 0.3), V(0.22, 0.28, 0.19), f.clan) }
            m.melt(0.1, rough: 0.012) { m.ball(V(-0.03, 0, 0.3), V(0.23, 0.31, 0.21), hide); for s in [Float(1), -1] { m.ball(V(0, s * 0.27, 0.38), V(0.17, 0.16, 0.15), hide) } }
            shag(V(-0.035, 0, 0.3), V(0.235, 0.315, 0.215), [-0.8, -0.4, 0, 0.4, 0.8], 15, 0.12, hide, isOpen: true)
            for s in [Float(1), -1] { shag(V(0, s * 0.28, 0.38), V(0.17, 0.16, 0.15), [-0.1, 0.45, 0.95], 9, 0.1, mane) }
            // The clan's plaid over the left shoulder, down to the right hip
            m.melt(0.004) {
                m.ball(V(-0.02, 0, 0.3), V(0.3, 0.37, 0.275), f.plaid)
                m.put(V(-0.02, 0.07, 0.32), x: 48) { for s in [Float(1), -1] { m.box(V(0, 0, s * 0.59), V(0.7, 0.9, 0.5), f.plaid, r: 0.01, cut: true) } }
            }
            m.ball(V(0.235, 0.1, 0.41), V(0.04, 0.055, 0.055), gold)
            m.lathe(V(0.01, 0, 0.06), [SIMD2(0.2, -0.03), SIMD2(0.24, -0.03), SIMD2(0.24, 0.03), SIMD2(0.2, 0.03)], Kit.tone(Troops.leather, 0.6), r: 0.012)
            m.put(V(0.255, 0, 0.06), y: 90) { m.lathe(.zero, [SIMD2(0, -0.01), SIMD2(0.062, -0.01), SIMD2(0.05, 0.02), SIMD2(0, 0.03)], gold, r: 0.01) }
            for i in 0..<2 {
                let a = f.shoulder(i), e = f.elbow(i), h = f.hand(i), d = simd_normalize(h - e)
                m.melt(0.05) { m.rod(a, e, 0.1, 0.09, skin); m.rod(e, h, 0.085, 0.092, skin) }
                m.rod(f.mixed(e, h, 0.28), f.mixed(e, h, 0.62), 0.107, 0.115, f.clan)
                for t in [Float(0.24), 0.66] { f.along(f.mixed(e, h, t), d) { m.ring(.zero, 0.1, 0.02, gold) } }
                // Fists as large as the head
                f.along(h + d * 0.04, d) {
                    m.melt(0.035) {
                        m.ball(.zero, V(0.135, 0.13, 0.125), skin)
                        for k in 0..<4 { m.ball(V((Float(k) - 1.5) * 0.062, 0.075, 0.075), V(0.042, 0.06, 0.055), skin) }
                        m.rod(V(i == 0 ? 0.12 : -0.12, 0.07, -0.02), V(i == 0 ? 0.04 : -0.04, 0.125, 0.02), 0.042, 0.038, skin)
                    }
                }
            }
        }
        f.head {
            let r = V(0.175, 0.185, 0.175)
            m.ball(.zero, r, skin)
            f.face(r, Kit.tone(beard, 0.62), skin: skin, mouth: false)
            // Beard in two braids, with a moustache
            m.melt(0.05, rough: 0.008) {
                m.ball(V(0.05, 0, -0.13), V(0.15, 0.185, 0.11), beard)
                for s in [Float(1), -1] { m.ball(V(0.02, s * 0.15, -0.05), V(0.08, 0.05, 0.1), beard); m.rod(V(0.13, s * 0.06, -0.17), V(0.15 - p.sway, s * 0.075, -0.3), 0.055, 0.035, beard) }
            }
            m.melt(0.02) { for s in [Float(1), -1] { m.rod(V(0.185, s * 0.025, -0.065), V(0.15, s * 0.14, -0.11), 0.04, 0.018, Kit.tone(beard, 1.08)) } }
            for s in [Float(1), -1] { m.ball(V(0.15 - p.sway, s * 0.075, -0.3), V(0.05, 0.05, 0.028), gold) }
            // Horned helmet
            m.put(V(-0.015, 0, 0.075), y: -7) {
                m.melt(0.006) { m.ball(.zero, V(0.2, 0.208, 0.175), steel); m.box(V(0, 0, -0.2), V(0.4, 0.4, 0.235), steel, r: 0.01, cut: true) }
                m.ring(V(0, 0, 0.045), 0.193, 0.028, gold)
                m.slab(.zero, [SIMD2(0.205, 0.04), SIMD2(0.165, 0.13), SIMD2(0, 0.19), SIMD2(-0.165, 0.13), SIMD2(-0.205, 0.04), SIMD2(0, 0.06)], 0.022, gold)
                for s in [Float(1), -1] {
                    m.ball(V(0, s * 0.19, 0.085), V(0.058, 0.04, 0.058), gold)
                    m.melt(0.02) {
                        let q = [V(0, 0.19, 0.09), V(0, 0.29, 0.1), V(0.01, 0.36, 0.16), V(0.03, 0.385, 0.25), V(0.05, 0.365, 0.33)], t: [Float] = [0.056, 0.052, 0.042, 0.028, 0.01]
                        for k in 0..<4 { m.rod(q[k] * V(1, s, 1), q[k + 1] * V(1, s, 1), t[k], t[k + 1], k == 3 ? Kit.tone(Kit.oak, 0.8) : horn) }
                    }
                }
            }
        }
    }
}

/// A lanky youth with a long sling.
enum Slinger {
    static let folk = Folk(name: "slinger", box: CGRect(x: -58, y: -43, width: 138, height: 170), build: build, pose: pose, dress: dress)
    static let build = Build(hip: 0.45, legs: 0.066, thigh: 0.22, shin: 0.22, thick: 0.045, shoe: V(0.115, 0.068, 0.05), shoulder: V(0, 0.135, 0.26), upper: 0.19, lower: 0.19, head: V(0.03, 0, 0.46), skull: 0.94, size: 1.21)

    static func pose(_ f: Frame) -> Pose {
        var p = Pose()
        /// Where the stone is in its circle overhead, in degrees.
        func whirl(_ d: Float) { p.aim = V(cos(d * .pi / 180), sin(d * .pi / 180), 0.4) }
        p.feet = [Foot(x: 0.03, y: 0.09), Foot(x: -0.03, y: -0.09)]
        p.hands = [V(0.04, 0.34, 0.06), V(0.05, -0.27, 0.56)]; whirl(-60)
        switch f {
        case .stand: break
        case .walk(let n):
            let s = Moves.swing(n), up = Moves.bob(n)
            p.feet = Moves.feet(n, 0.22, 0.17, wide: 0.07)
            p.hip = V(0, 0, 0.03 * up - 0.01); p.lean = 9; p.turn = -10 * s; p.roll = 3 * s; p.nod = -2 * up
            p.hands = [V(0.06 - 0.13 * s, 0.33, 0.08), V(0.06, -0.27, 0.56)]; whirl(Float(n) * 45 - 60); p.sway = 0.06 - 0.02 * up
        case .strike(let n):
            p.feet = [Foot(x: 0.15, y: 0.09), Foot(x: -0.15, y: -0.09)]; p.hip.z = -0.03
            switch n {
            case 0: p.turn = -20; p.lean = -5; p.hands = [V(0.26, 0.3, 0.3), V(0.03, -0.27, 0.57)]; whirl(70)
            case 1: p.hip.x = -0.05; p.turn = -38; p.lean = -12; p.hands = [V(0.27, 0.3, 0.34), V(-0.08, -0.28, 0.54)]; whirl(195); p.sway = -0.03
            case 2: p.hip.x = 0.07; p.turn = 32; p.lean = 17; p.hands = [V(-0.12, 0.3, 0.12), V(0.36, -0.14, 0.36)]; p.aim = V(1, -0.2, 0.22); p.sway = 0.1; p.hit = 1
            case 3: p.hip.x = 0.08; p.turn = 38; p.lean = 24; p.hands = [V(-0.14, 0.28, 0.14), V(0.33, -0.08, 0.2)]; p.aim = V(0.75, 0.1, -0.5); p.sway = 0.04; p.hit = 1
            default: p.turn = 6; p.lean = 8; p.hands = [V(0.04, 0.33, 0.07), V(0.14, -0.38, 0.32)]; p.aim = V(0.1, -1, -0.15)
            }
        }
        return p
    }

    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, hood = Mat(color: rgb(0xC96A2B), stuff: .cloth, shine: 0.2), ochre = Mat(color: rgb(0xEBA63A), stuff: .cloth, shine: 0.2), hair = Mat(color: rgb(0xF0C458), stuff: .straw, shine: 0.3), skin = Troops.skin, leather = Troops.leather, gold = Kit.gold, pebble = Mat(color: rgb(0xB9C0C8), stuff: .gloss, shine: 0.4)
        f.legs(Mat(color: rgb(0x6A4A38), stuff: .cloth), sock: Troops.linen, shoe: leather)
        f.hips {
            m.melt(0.025) {
                m.lathe(.zero, [SIMD2(0, 0.09), SIMD2(0.105, 0.08), SIMD2(0.15, -0.075), SIMD2(0, -0.075)], f.plaid)
                for i in 0..<12 { let a = Float(i) / 12 * 2 * .pi, d = V(cos(a), sin(a), 0); m.rod(d * 0.1 + V(0, 0, 0.06), d * 0.158 + V(-p.sway * 0.5, 0, -0.075), 0.02, 0.032, f.plaid) }
            }
            // The satchel, full of pebbles
            m.put(V(-0.01, 0.2, -0.03), z: 8, x: 8) {
                m.box(.zero, V(0.1, 0.058, 0.085), leather, r: 0.035)
                m.box(V(0, 0.045, 0.02), V(0.088, 0.026, 0.055), Kit.tone(leather, 1.4), r: 0.02); m.ball(V(0, 0.075, -0.01), V(0.022, 0.014, 0.022), gold)
                for (x, y, s) in [(Float(-0.06), Float(0.01), Float(0.038)), (0.005, -0.01, 0.046), (0.065, 0.01, 0.038), (0.03, 0.03, 0.034), (-0.03, 0.03, 0.034)] { m.ball(V(x, y, 0.095), V(s, s, s * 0.85), pebble) }
            }
        }
        f.chest {
            let c = V(0, 0, 0.15), r = V(0.12, 0.14, 0.165)
            m.melt(0.05) { m.ball(c, r, ochre); m.ball(V(0, 0, 0.06), V(0.11, 0.12, 0.09), ochre) }
            m.melt(0.004) { m.ball(c, r * 1.1, leather); m.put(c, x: -40) { for s in [Float(1), -1] { m.box(V(0, 0, s * 0.327), V(0.5, 0.5, 0.3), leather, r: 0.01, cut: true) } } }
            m.lathe(V(0, 0, 0.045), [SIMD2(0.1, -0.018), SIMD2(0.13, -0.018), SIMD2(0.13, 0.018), SIMD2(0.1, 0.018)], Kit.tone(leather, 0.7), r: 0.01)
            // A scarf that flies behind
            m.ring(V(0.005, 0, 0.285), 0.098, 0.052, f.clan)
            m.melt(0.03) { let q = V(-0.1, 0.06, 0.28); m.rod(q, q + V(-0.11 - p.sway, 0.03, -0.05 + p.sway * 0.6), 0.045, 0.045, f.clan); m.rod(q + V(-0.11 - p.sway, 0.03, -0.05 + p.sway * 0.6), q + V(-0.17 - p.sway * 2.4, 0.01, -0.15 + p.sway), 0.045, 0.055, f.clan) }
            for i in 0..<2 { f.arm(i, 0.052, sleeve: ochre, cuff: f.clan, skin: skin) }
            // The sling: two cords and a pouch
            f.along(f.hand(1), f.inChest(p.aim)) {
                let far: Float = 0.54
                for s in [Float(1), -1] { m.melt(0.01) { m.rod(V(0, 0, 0.03), V(s * 0.03, 0, far * 0.55), 0.017, 0.017, Kit.rope); m.rod(V(s * 0.03, 0, far * 0.55), V(s * 0.02, 0, far), 0.017, 0.02, Kit.rope) } }
                m.ball(V(0, 0, far), V(0.05, 0.05, 0.035), f.clan)
                if p.hit == 0 { m.ball(V(0, 0, far + 0.035), 0.062, pebble) }
                for i in 0..<3 { m.ball(V(0, 0.06, Float(i - 1) * 0.042), V(0.046, 0.028, 0.025), skin) }
            }
        }
        f.head {
            let r = V(0.18, 0.185, 0.185)
            m.melt(0.05) { m.ball(.zero, r, skin); m.ball(V(0.03, 0, -0.09), V(0.125, 0.13, 0.105), skin) }
            f.face(r, Kit.tone(hair, 0.75), skin: skin)
            m.melt(0.02) { for (y, z) in [(Float(-0.09), Float(0.115)), (-0.03, 0.125), (0.035, 0.12), (0.095, 0.11)] { m.rod(V(0.1, y * 0.7, 0.17), V(0.178, y, z), 0.04, 0.014, hair) } }
            // Hood with a long tip
            m.melt(0.05) {
                m.ball(V(-0.05, 0, 0.01), V(0.19, 0.212, 0.215), hood)
                let a = V(-0.1, 0, 0.17), b = V(-0.24 - p.sway * 0.4, 0, 0.19 + p.sway * 0.4), c = V(-0.35 - p.sway, 0, 0.07 + p.sway * 1.2)
                m.rod(a, b, 0.11, 0.07, hood); m.rod(b, c, 0.07, 0.022, hood)
            }
            m.put(V(0.055, 0, 0.01), y: 84) { m.ring(.zero, 0.186, 0.034, Kit.tone(hood, 1.35)) }
            // Goggles pushed up
            m.put(V(-0.02, 0, 0.1), y: -24) { m.ring(.zero, 0.196, 0.022, Kit.tone(leather, 0.6)) }
            for s in [Float(1), -1] {
                m.put(V(0.135, s * 0.078, 0.185), z: s * 16, y: 52) {
                    m.lathe(.zero, [SIMD2(0, -0.03), SIMD2(0.066, -0.03), SIMD2(0.066, 0.015), SIMD2(0, 0.015)], Kit.tone(leather, 0.6), r: 0.01)
                    m.ring(V(0, 0, 0.018), 0.061, 0.02, gold); m.ball(V(0, 0, 0.018), V(0.052, 0.052, 0.022), Mat(color: rgb(0x7FDCFF), stuff: .gloss, shine: 0.9))
                }
            }
        }
    }
}

/// A small quick thief in a cloak of feathers.
enum Magpie {
    static let folk = Folk(name: "magpie", box: CGRect(x: -56, y: -36, width: 114, height: 106), build: build, pose: pose, dress: dress)
    static let build = Build(hip: 0.25, legs: 0.07, thigh: 0.13, shin: 0.13, thick: 0.046, shoe: V(0.11, 0.066, 0.046), shoulder: V(0, 0.14, 0.18), upper: 0.14, lower: 0.14, head: V(0.05, 0, 0.375), skull: 1.02, size: 0.96)

    static func pose(_ f: Frame) -> Pose {
        var p = Pose()
        p.feet = [Foot(x: 0.05, y: 0.09), Foot(x: -0.05, y: -0.09)]
        p.hip = V(-0.06, 0, -0.015); p.lean = 20; p.nod = -4
        p.hands = [V(0.04, 0.16, 0.3), V(0.2, -0.2, 0.12)]; p.aim = V(0.3, -0.25, 1)
        switch f {
        case .stand: break
        case .walk(let n):
            let s = Moves.swing(n), up = Moves.bob(n)
            p.feet = Moves.feet(n, 0.24, 0.16, wide: 0.06)
            p.hip = V(-0.12, 0, 0.035 * up - 0.01); p.lean = 46; p.turn = -9 * s; p.roll = 4 * s; p.nod = -14 - 3 * up
            p.hands = [V(0.04, 0.16, 0.3), V(0.12 + 0.1 * s, -0.24, 0.12)]; p.aim = V(-0.55 + 0.2 * s, -0.35, 0.75); p.sway = 0.1 - 0.03 * up
        case .strike(let n):
            p.feet = [Foot(x: 0.12, y: 0.1), Foot(x: -0.12, y: -0.1)]
            switch n {
            case 0: p.lean = 6; p.turn = -18; p.hands[1] = V(0.08, -0.26, 0.34); p.aim = V(-0.1, -0.2, 1)
            case 1: p.hip.x = -0.1; p.lean = -6; p.turn = -34; p.hands[1] = V(-0.02, -0.25, 0.4); p.aim = V(-0.7, -0.15, 0.7); p.sway = -0.03
            case 2: p.hip = V(0.0, 0, -0.04); p.lean = 34; p.turn = 30; p.nod = -8; p.hands[1] = V(0.26, -0.1, 0.18); p.aim = V(1, -0.1, 0.05); p.sway = 0.12
            case 3: p.hip = V(0.0, 0, -0.05); p.lean = 38; p.turn = 36; p.nod = -8; p.hands[1] = V(0.24, -0.08, 0.13); p.aim = V(1, -0.6, -0.08); p.sway = 0.05
            default: p.lean = 24; p.turn = 6; p.hands[1] = V(0.18, -0.2, 0.14); p.aim = V(0.8, -0.25, 0.6)
            }
        }
        return p
    }

    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, black = Mat(color: rgb(0x27304F), stuff: .gloss, shine: 0.45), white = Mat(color: rgb(0xFBF7EC), stuff: .gloss, shine: 0.3), sack = Mat(color: rgb(0xD8A860), stuff: .cloth, shine: 0.1), beak = Mat(color: rgb(0xFF9F1C), stuff: .gloss, shine: 0.6), skin = Troops.skin, gold = Kit.gold
        f.legs(Kit.tone(black, 1.3), sock: white, shoe: Mat(color: rgb(0xD9762B), stuff: .cloth, shine: 0.3))
        /// One flat feather, its root at `at`, hanging outwards.
        func feather(_ at: V, _ turn: Float, _ out: Float, _ long: Float, _ mat: Mat, tip: Mat? = nil) {
            m.put(at, z: turn, y: -out) {
                m.ball(V(0, 0, -long * 0.5), V(0.022, 0.05, long * 0.58), mat)
                if let tip { m.ball(V(0.004, 0, -long * 0.9), V(0.025, 0.046, long * 0.24), tip) }
            }
        }
        f.hips {
            m.ball(V(0, 0, 0.0), V(0.12, 0.13, 0.1), black)
            // The long tail
            for (i, y) in [Float(-0.07), 0.07, -0.035, 0.035, 0].enumerated() { feather(V(-0.08, y * 0.6, 0.05), 180 - y * 190, 100 + p.sway * 60, 0.24 + Float(i) * 0.03, black, tip: f.clan) }
        }
        f.chest {
            m.melt(0.05) { m.ball(V(0, 0, 0.13), V(0.125, 0.14, 0.15), white); m.ball(V(0, 0, 0.05), V(0.125, 0.135, 0.09), black) }
            for (k, z) in [Float(0.1), 0.18, 0.26].enumerated() {
                let n = 11 - k
                for i in 0..<n {
                    let d = 62 + Float(i) / Float(n - 1) * 236, a = d * .pi / 180, q = Float([0.125, 0.13, 0.105][k])
                    feather(V(cos(a) * q, sin(a) * q * 1.12, z), d, 30 + p.sway * 90, 0.17, k == 1 ? white : black)
                }
            }
            m.ring(V(0.01, 0, 0.255), 0.095, 0.045, f.clan)
            m.ball(V(0.125, 0, 0.235), V(0.03, 0.042, 0.042), gold)
            for i in 0..<2 { f.arm(i, 0.05, sleeve: black, cuff: f.clan, skin: skin, palm: 0.072) }
            // The sack with its loot, held over the shoulder
            m.melt(0.07, rough: 0.01) { m.ball(V(-0.27, -0.02, 0.17), V(0.18, 0.2, 0.19), sack); m.ball(V(-0.2, 0.03, 0.29), V(0.11, 0.12, 0.09), sack); m.rod(V(-0.14, 0.08, 0.32), V(-0.02, 0.15, 0.34), 0.05, 0.035, sack) }
            m.rod(V(-0.1, 0.105, 0.33), V(-0.075, 0.12, 0.333), 0.056, 0.056, f.clan)
            m.put(V(-0.4, -0.09, 0.26), z: 195, y: 62) { m.box(.zero, V(0.055, 0.055, 0.022), f.plaid, r: 0.015) }
            // Short hooked stick
            f.along(f.hand(1), f.inChest(p.aim)) {
                m.rod(V(0, 0, -0.14), V(0, 0, 0.32), 0.026, 0.026, Kit.pale)
                m.melt(0.02) { let q = [V(0, 0, 0.32), V(0.04, 0, 0.4), V(0.11, 0, 0.41), V(0.15, 0, 0.35), V(0.14, 0, 0.29)]; for k in 0..<4 { m.rod(q[k], q[k + 1], 0.03, k == 3 ? 0.014 : 0.03, gold) } }
                m.rod(V(0, 0, 0.27), V(0, 0, 0.32), 0.036, 0.036, f.clan)
                for i in 0..<3 { m.ball(V(0, 0.056, Float(i - 1) * 0.04), V(0.044, 0.026, 0.024), skin) }
            }
        }
        f.head {
            let r = V(0.18, 0.19, 0.18)
            m.melt(0.05) { m.ball(.zero, r, skin); m.ball(V(0.03, 0, -0.085), V(0.13, 0.135, 0.1), skin) }
            // The mask, and the hood behind it
            m.melt(0.006) { m.ball(.zero, r * 1.045, black); m.box(V(0, 0, -0.25), V(0.4, 0.4, 0.215), black, r: 0.01, cut: true) }
            f.face(r * 1.03, white, skin: skin)
            m.melt(0.02) { m.ball(V(0.16, 0, -0.005), V(0.07, 0.062, 0.055), beak); m.rod(V(0.19, 0, -0.005), V(0.29, 0, -0.025), 0.052, 0.034, beak); m.rod(V(0.29, 0, -0.025), V(0.37, 0, -0.07), 0.034, 0.008, beak) }
            m.ball(V(-0.05, 0, 0.005), V(0.188, 0.21, 0.205), black)
            for (i, y) in [Float(-0.06), 0.06, 0].enumerated() { m.put(V(-0.06, y, 0.17), y: -50 - p.sway * 130) { m.ball(V(0, 0, 0.08), V(0.022, 0.036, 0.09 + Float(i) * 0.012), i == 2 ? f.clan : white) } }
        }
    }
}

/// A round healer with a lantern of glowing herbs.
enum Herbalist {
    static let folk = Folk(name: "herb", box: CGRect(x: -64, y: -38, width: 118, height: 140), build: build, pose: pose, dress: dress)
    static let build = Build(hip: 0.3, legs: 0.095, thigh: 0.14, shin: 0.14, thick: 0.06, shoe: V(0.12, 0.084, 0.055), shoulder: V(0.01, 0.185, 0.24), upper: 0.17, lower: 0.17, head: V(0.05, 0, 0.41), skull: 1.08, size: 0.94)

    static func pose(_ f: Frame) -> Pose {
        var p = Pose()
        p.feet = [Foot(x: 0.03, y: 0.115), Foot(x: -0.03, y: -0.115)]
        p.hands = [V(0.05, 0.37, 0.2), V(0.06, -0.35, 0.1)]; p.aim = V(0.04, 0.16, 1)
        switch f {
        case .stand: break
        case .walk(let n):
            let s = Moves.swing(n), up = Moves.bob(n)
            p.feet = Moves.feet(n, 0.11, 0.1, wide: 0.1)
            p.hip = V(0, 0, 0.024 * up); p.lean = 7; p.turn = -8 * s; p.roll = 7 * s; p.nod = -2 * up
            p.hands = [V(0.07 + 0.05 * s, 0.37, 0.2 + 0.02 * up), V(0.06 - 0.06 * s, -0.35, 0.1)]; p.aim = V(0.16 + 0.1 * s, 0.2, 1); p.sway = 0.04 - 0.02 * up
        case .strike(let n):
            p.feet = [Foot(x: 0.06, y: 0.12), Foot(x: -0.06, y: -0.12)]
            switch n {
            case 0: p.hip.z = -0.02; p.lean = 10; p.hands = [V(0.1, 0.36, 0.14), V(0.08, -0.35, 0.1)]; p.aim = V(0.2, 0.2, 1)
            case 1: p.hip.z = -0.015; p.lean = -20; p.hip.x = -0.02; p.nod = 4; p.hands = [V(0.05, 0.38, 0.12), V(0.02, -0.37, 0.14)]; p.aim = V(0.1, 0.7, 1); p.sway = 0.03
            case 2: p.hip.z = 0.015; p.lean = -9; p.nod = -8; p.hands = [V(0.08, 0.34, 0.48), V(0.0, -0.35, 0.16)]; p.aim = V(0.06, 0.2, 1); p.sway = -0.03; p.hit = 1
            case 3: p.lean = -6; p.nod = -6; p.hands = [V(0.08, 0.35, 0.44), V(0.0, -0.35, 0.15)]; p.aim = V(0.08, 0.2, 1); p.hit = 0.7
            default: p.lean = 3; p.hands = [V(0.07, 0.37, 0.3), V(0.04, -0.35, 0.1)]; p.aim = V(0.08, 0.2, 1); p.hit = 0.25
            }
        }
        return p
    }

    static func dress(_ f: Figure) {
        let m = f.m, p = f.p, moss = Mat(color: rgb(0x4C6A2C), stuff: .cloth, shine: 0.12), hair = Mat(color: rgb(0xF2ECE2), stuff: .straw, shine: 0.3), skin = Troops.skin, gold = Kit.gold, linen = Troops.linen, leather = Troops.leather, leaf = Mat(color: rgb(0x3E8F2F), stuff: .leaf, shine: 0.3)
        f.legs(skin, sock: linen, shoe: leather)
        f.hips {
            // The robe, wide at its hem
            m.melt(0.03) {
                m.lathe(.zero, [SIMD2(0, 0.14), SIMD2(0.2, 0.12), SIMD2(0.250, 0.02), SIMD2(0.245, -0.08), SIMD2(0, -0.08)], moss)
                for i in 0..<14 { let a = Float(i) / 14 * 2 * .pi, d = V(cos(a), sin(a), 0); m.rod(d * 0.2 + V(0, 0, 0.06), d * 0.240 + V(-p.sway * 0.5, 0, -0.07), 0.025, 0.038, moss) }
            }
            m.put(V(-p.sway * 0.4, 0, -0.075)) { m.ring(.zero, 0.252, 0.032, f.clan) }
        }
        f.chest {
            m.melt(0.07) { m.ball(V(0.02, 0, 0.09), V(0.245, 0.27, 0.17), moss); m.ball(V(0, 0, 0.2), V(0.17, 0.2, 0.13), moss) }
            // A linen apron with a pocket of herbs
            m.melt(0.01) { m.ball(V(0.035, 0, 0.07), V(0.25, 0.245, 0.19), linen); m.box(V(-0.33, 0, 0.07), V(0.44, 0.5, 0.5), linen, r: 0.01, cut: true) }
            m.box(V(0.275, 0, 0.03), V(0.022, 0.075, 0.05), Kit.tone(leather, 1.3), r: 0.018)
            for (i, y) in [Float(-0.045), 0, 0.045].enumerated() { m.ball(V(0.27, y, 0.095), V(0.022, 0.03, 0.045), i == 1 ? Mat(color: rgb(0xF77FA8), stuff: .gloss) : leaf) }
            // The clan's shawl
            m.melt(0.02) { m.lathe(V(0, 0, 0.19), [SIMD2(0.07, 0.11), SIMD2(0.13, 0.095), SIMD2(0.235, -0.01), SIMD2(0.215, -0.03), SIMD2(0.07, 0.05)], f.plaid, r: 0.02) }
            m.ball(V(0.175, 0, 0.24), V(0.035, 0.045, 0.045), gold)
            for i in 0..<2 { f.arm(i, 0.072, sleeve: moss, cuff: Kit.tone(moss, 1.25), skin: skin, palm: 0.08) }
            // A basket of herbs in the other hand
            m.put(f.hand(1) + V(0, -0.03, -0.1)) {
                m.lathe(.zero, [SIMD2(0, -0.075), SIMD2(0.085, -0.075), SIMD2(0.125, 0.03), SIMD2(0, 0.03)], Kit.pale, r: 0.015)
                m.ring(V(0, 0, 0.03), 0.122, 0.022, Kit.oak); m.ring(V(0, 0, -0.025), 0.112, 0.016, f.clan)
                for k in 0..<6 { let a = Float(k) / 6 * 2 * .pi; m.ball(V(cos(a) * 0.07, sin(a) * 0.07, 0.06), V(0.05, 0.05, 0.045), Kit.tone(leaf, k % 2 == 0 ? 1.3 : 0.95)) }
                m.ball(V(0.03, 0, 0.1), 0.035, Mat(color: rgb(0xFF6F9F), stuff: .gloss))
            }
            f.along(f.hand(0), f.inChest(p.aim)) {
                let top = V(0, 0, 0.74), lit = 1 + p.hit * 0.45, glow = Mat(color: rgb(0x7CF03C) * (0.85 + p.hit * 0.2), stuff: .glow)
                m.rod(V(0, 0, -0.4), V(0, 0, 0.6), 0.027, 0.025, Kit.oak)
                m.melt(0.02) { for s in [Float(1), -1] { m.rod(V(0, 0, 0.58), V(s * 0.1, 0, 0.66), 0.03, 0.024, Kit.oak); m.rod(V(s * 0.1, 0, 0.66), V(s * 0.095, 0, 0.8), 0.024, 0.014, Kit.oak) } }
                // The lantern: glowing herbs in a cage
                m.ball(top, V(0.078, 0.078, 0.088) * lit, glow)
                m.ring(top - V(0, 0, 0.075), 0.05, 0.02, gold); m.lathe(top + V(0, 0, 0.08 * lit), [SIMD2(0, 0), SIMD2(0.055, 0), SIMD2(0, 0.05)], gold, r: 0.012)
                for s in [Float(1), -1] { m.put(V(s * 0.05, 0.02, 0.6), y: s * 65) { m.ball(V(0, 0, 0.06), V(0.032, 0.016, 0.07), leaf) } }
                if p.hit > 0 { for i in 0..<6 { let a = Float(i) / 6 * 2 * .pi; m.ball(top + V(cos(a), 0, sin(a)) * (0.13 + 0.06 * p.hit), 0.016 + 0.012 * p.hit, glow) } }
                m.lamps.append(Lamp(at: m.place(top + V(0, 0.1, 0)), color: V(1.3, 2.6, 0.5) * (0.5 + p.hit * 1.6), reach: 0.5 + p.hit * 0.5))
                for i in 0..<3 { m.ball(V(0, 0.064, Float(i - 1) * 0.044), V(0.05, 0.028, 0.026), skin) }
            }
        }
        f.head {
            let r = V(0.185, 0.2, 0.18)
            m.melt(0.05) { m.ball(.zero, r, skin); m.ball(V(0.03, 0, -0.085), V(0.145, 0.165, 0.105), skin) }
            f.face(r, hair, skin: skin, isCalm: true)
            m.melt(0.04, rough: 0.006) { m.ball(V(-0.05, 0, 0.0), V(0.175, 0.212, 0.19), hair); m.ball(V(-0.2, 0, -0.06), V(0.09, 0.1, 0.09), hair); for s in [Float(1), -1] { m.ball(V(0.05, s * 0.18, -0.03), V(0.06, 0.045, 0.085), hair) } }
            // Straw hat, pushed back, with flowers
            m.put(V(-0.045, 0, 0.11), y: -17) {
                m.lathe(.zero, [SIMD2(0, 0.0), SIMD2(0.2, 0.0), SIMD2(0.350, -0.035), SIMD2(0.365, -0.012), SIMD2(0.2, 0.035), SIMD2(0, 0.035)], Kit.straw, r: 0.014)
                m.ring(V(0, 0, -0.022), 0.356, 0.02, Kit.tone(Kit.straw, 0.8))
                m.melt(0.03) { m.ball(V(0, 0, 0.03), V(0.19, 0.195, 0.14), Kit.straw) }
                m.ring(V(0, 0, 0.05), 0.186, 0.03, f.clan)
                for (d, c, s) in [(Float(25), rgb(0xFF6F9F), Float(1)), (62, rgb(0xFFFFFF), 0.85), (-12, rgb(0xFFFFFF), 0.8), (200, rgb(0xFF6F9F), 1), (165, rgb(0xFFFFFF), 0.8)] {
                    let a = d * .pi / 180
                    m.put(V(cos(a) * 0.215, sin(a) * 0.215, 0.07), z: d, y: 52, scale: s) {
                        for k in 0..<5 { let b = Float(k) / 5 * 2 * .pi; m.ball(V(cos(b) * 0.042, sin(b) * 0.042, 0), V(0.034, 0.034, 0.02), Mat(color: c, stuff: .gloss)) }
                        m.ball(V(0, 0, 0.014), 0.026, gold); m.ball(V(0.075, 0.03, -0.01), V(0.045, 0.024, 0.014), leaf)
                    }
                }
            }
        }
    }
}
