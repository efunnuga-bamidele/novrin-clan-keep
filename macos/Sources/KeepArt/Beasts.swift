import CoreGraphics
import simd

/// Wild beasts out of the woods. They belong to no clan, so each has one colouring: `<name>-<side>-<moment>`, without `-foe`. A new one is a `Beast` in this list, and its name in `ArtIndex.sets`.
enum Beasts {
    static let kinds = [Wolf.beast, Boar.beast, Bear.beast, GreatBat.beast, Spider.beast, FrostWyrm.beast, EmberDragon.beast]
    static let names = kinds.map(\.name) + [Troll.name]
    /// Each kind is a set of its own, by its name, so that it can be rendered alone and its sheets are opened only when it comes.
    static var sets: [String: [Look]] { Dictionary(uniqueKeysWithValues: kinds.map { b in (b.name, Side.allCases.flatMap { side in Moment.all.map { look(b, side, $0) } }) }).merging([Troll.name: Troll.all]) { a, _ in a } }
    static func look(_ b: Beast, _ side: Side, _ moment: Moment) -> Look {
        var l = Look("\(b.name)-\(side.rawValue)-\(moment.name)", size: 0, box: b.box) {
            let m = Model()
            m.put(V(b.aloft, b.aloft, 0), z: side.degrees + (side == .front ? -b.turned : b.turned), scale: b.bones.size) { b.dress(Creature(m, b.stance(moment), b.bones)) }
            return m
        }
        l.isTurned = true
        return l
    }
    static let night = Mat(color: rgb(0x2A1A16), stuff: .gloss, shine: 0.9), tooth = Mat(color: rgb(0xFFF6DF), stuff: .gloss, shine: 0.5), mouth = Mat(color: rgb(0x8E2F35), stuff: .gloss), tongue = Mat(color: rgb(0xF08A8A), stuff: .skin, shine: 0.4), claw = Mat(color: rgb(0xE9D9B4), stuff: .gloss, shine: 0.4)
    static func fur(_ hex: UInt32) -> Mat { Mat(color: rgb(hex), stuff: .fur, shine: 0.1) }
}

/// The steps of the troops, and `fallen`: driven off, a beast lies down and sleeps.
enum Moment: Equatable {
    case stand, walk(Int), strike(Int), fallen
    static let all: [Moment] = [.stand] + (0..<8).map { .walk($0) } + (0..<5).map { .strike($0) } + [.fallen]
    var name: String { switch self { case .stand: "stand"; case .walk(let n): "walk\(n)"; case .strike(let n): "strike\(n)"; case .fallen: "fallen" } }
}

/// The measures of a body on all fours, in squares. It looks along x; places of the body are measured from the middle of the hips.
struct Bones: Sendable {
    /// Half the way between fore and hind legs; the height of the hips; half the way between left and right.
    var long: Float, high: Float, wide: Float
    var upper: Float, lower: Float, thick: Float, paw: V
    var neck: V, skull: Float = 1, size: Float = 1
}
/// One moment of a beast. Degrees and squares, as in `Pose`.
struct Stance {
    /// The hips away from their place; the body bent nose down round them, turned to the left, tilted to the right.
    var body = V.zero, pitch: Float = 0, turn: Float = 0, roll: Float = 0
    var head = V.zero, nod: Float = 0, look: Float = 0
    /// Fore left, fore right, hind left, hind right, each from its own place.
    var feet = [Foot](repeating: Foot(), count: 4)
    /// How far the jaw hangs; the tail from level upwards.
    var jaw: Float = 0, tail: Float = 0, sway: Float = 0
    var isAsleep = false, isAloft = false
    /// A flyer's wings from level upwards, and their ends.
    var wing: Float = 0, tip: Float = 0
    /// How far the wings point backwards; how far fire or frost reaches from the mouth.
    var sweep: Float = 0, breath: Float = 0

    /// Steps of four feet, `n` of 8. `beat`: when in the round each foot begins; every foot stands for half of it.
    mutating func step(_ n: Int, _ stride: Float, _ lift: Float, _ beat: [Float] = Stance.trot) {
        for i in 0..<4 {
            let t = (Float(n) / 8 + beat[i]).truncatingRemainder(dividingBy: 1), u = (t - 0.5) * 2
            feet[i] = t <= 0.5 ? Foot(x: stride * (1 - 4 * t)) : Foot(x: stride * (2 * u - 1), z: lift * sin(.pi * u), tip: mix(38, -18, u))
        }
    }
    /// Across from each other together, or one side almost together, which rolls the body.
    static let trot: [Float] = [0, 0.5, 0.5, 0], amble: [Float] = [0, 0.5, 0.125, 0.625]
}

/// One kind of beast. `box` and the rest mean what they mean in `Folk`.
struct Beast: Sendable {
    let name: String, box: CGRect, bones: Bones, stance: @Sendable (Moment) -> Stance, dress: @Sendable (Creature) -> Void
    /// A long body shows more of its side than people do.
    var aloft: Float = 0, turned: Float = 22
}

/// A beast in a moment, for its fur to be put on.
final class Creature {
    let m: Model, p: Stance, b: Bones
    init(_ m: Model, _ p: Stance, _ b: Bones) { self.m = m; self.p = p; self.b = b }
    private var hips: V { V(-b.long, 0, b.high) + p.body }
    func body(_ work: () -> Void) { m.put(hips, z: p.turn, y: p.pitch, x: p.roll, work) }
    /// The head stays nearly level while the body bends.
    func head(_ work: () -> Void) { body { m.put(b.neck + p.head, z: p.look - p.turn * 0.7, y: p.nod - p.pitch * 0.8, x: -p.roll * 0.6, scale: b.skull, work) } }
    func place(_ v: V) -> V {
        func q(_ d: Float, _ a: V) -> simd_quatf { simd_quatf(angle: d * .pi / 180, axis: a) }
        return hips + (q(p.turn, V(0, 0, 1)) * q(p.pitch, V(0, 1, 0)) * q(p.roll, V(1, 0, 0))).act(v)
    }
    /// Four legs with paws, or with hooves. `thigh`: how much thicker they begin.
    func legs(_ fur: Mat, _ sock: Mat, _ foot: Mat, thigh: Float = 1.6, isHoofed: Bool = false, claws: Float = 0.03) {
        for i in 0..<4 {
            let s: Float = i % 2 == 0 ? 1 : -1, isFore = i < 2, f = p.feet[i], a = place(V(isFore ? 2 * b.long : 0, s * b.wide, 0)), ankle = V(-b.paw.x * 0.3, 0, b.paw.z * 1.5)
            let c = Figure.reach(a, Figure.sole(f, b.paw) + V(isFore ? b.long : -b.long, s * b.wide * 1.1, 0) + ankle, (b.upper + b.lower) * 0.99), k = Figure.joint(a, c, b.upper, b.lower, V(-1, s * 0.35, isFore ? 0 : 0.2))
            m.melt(0.05, rough: 0.006) { m.rod(a, k, b.thick * (isFore ? thigh * 0.85 : thigh), b.thick * 1.05, fur); m.rod(k, c, b.thick * 1.05, b.thick * 0.85, sock) }
            m.put(c - ankle, z: s * 8, y: f.tip) {
                if isHoofed {
                    for t in [Float(1), -1] { m.ball(V(b.paw.x * 0.2, t * b.paw.y * 0.5, b.paw.z), V(b.paw.x, b.paw.y * 0.52, b.paw.z), foot) }
                    return
                }
                m.melt(0.03) {
                    m.ball(V(0, 0, b.paw.z), V(b.paw.x, b.paw.y, b.paw.z), foot)
                    for t in -1...1 { m.ball(V(b.paw.x * 0.75, Float(t) * b.paw.y * 0.62, b.paw.z * 0.8), V(b.paw.x * 0.42, b.paw.y * 0.36, b.paw.z * 0.8), foot) }
                }
                for t in -1...1 { let y = Float(t) * b.paw.y * 0.64; m.rod(V(b.paw.x * 1.05, y, b.paw.z * 0.8), V(b.paw.x * 1.1 + claws, y, b.paw.z * 0.25), claws * 0.42, 0.004, Beasts.claw) }
            }
        }
    }
    /// Locks that stand out of a round body and hang to `to`; `where` leaves some out.
    func locks(_ c: V, _ r: V, rows: [Float], _ n: Int, long: Float, thick: Float = 0.045, to: V = V(-0.7, 0, -0.5), _ mat: Mat, where isSeen: (V) -> Bool = { _ in true }) {
        for (k, e) in rows.enumerated() { for i in 0..<n {
            let a = (Float(i) + (k % 2 == 0 ? 0 : 0.5)) / Float(n) * 2 * .pi, d = V(cos(a) * cos(e), sin(a) * cos(e), sin(e)), far = m.luck.any(0.8, 1.2), tint = m.luck.any(0.82, 1.18)
            if isSeen(d) { m.rod(c + d * r * 0.93, c + d * r + simd_normalize(d * 0.8 + to) * long * far, thick, 0.006, Kit.tone(mat, tint)) }
        } }
    }
    /// Eyes that shine, under a stern brow; in sleep two curved lines. `at`: the left one.
    func eyes(_ at: V, _ r: Float, _ light: UInt32, brow: Mat, out: Float = 28) {
        for s in [Float(1), -1] { m.put(V(at.x, s * at.y, at.z), z: s * out) {
            if p.isAsleep { m.rod(V(r * 0.4, -r, 0), V(r * 0.6, 0, -r * 0.5), r * 0.24, r * 0.24, Beasts.night); m.rod(V(r * 0.6, 0, -r * 0.5), V(r * 0.4, r, 0), r * 0.24, r * 0.24, Beasts.night); return }
            m.ball(.zero, V(r * 0.5, r * 1.18, r * 1.12), Beasts.night)
            m.ball(V(r * 0.28, 0, 0), V(r * 0.46, r * 0.92, r * 0.86), Mat(color: rgb(light), stuff: .glow))
            m.ball(V(r * 0.66, -s * r * 0.12, 0), V(r * 0.18, r * 0.24, r * 0.6), Beasts.night)
            m.rod(V(r * 0.6, -s * r * 1.15, r * 0.62), V(r * 0.2, s * r * 1.2, r * 1.35), r * 0.42, r * 0.28, brow)
        } }
    }
    /// A lower jaw that opens, with its tongue and two teeth.
    func jaw(_ at: V, _ long: Float, _ r: Float, _ mat: Mat) {
        m.put(at, y: 4 + p.jaw * 34) {
            m.melt(0.02) { m.rod(.zero, V(long, 0, 0), r, r * 0.72, mat) }
            guard p.jaw > 0.1 else { return }
            m.ball(V(long * 0.55, 0, r * 0.62), V(long * 0.6, r * 0.72, r * 0.45), Beasts.mouth); m.ball(V(long * 0.72, 0, r * 0.95), V(long * 0.5, r * 0.5, r * 0.28), Beasts.tongue)
            for s in [Float(1), -1] { m.rod(V(long * 0.92, s * r * 0.55, r * 0.4), V(long * 0.96, s * r * 0.6, r * 1.5), r * 0.24, 0.004, Beasts.tooth) }
        }
    }
    /// Who sleeps blows a bubble.
    func snore(_ at: V, _ r: Float) { if p.isAsleep { m.ball(at, r, Mat(color: rgb(0xBFE6F5), stuff: .gloss, shine: 1)); m.ball(at + V(r * 0.55, r * 0.45, r * 0.5), r * 0.24, Mat(color: V(1, 1, 1), stuff: .gloss)) } }
}

/// Lean and grey on long legs, with tall ears, a ruff and a great brush of a tail.
enum Wolf {
    static let beast = Beast(name: "wolf", box: CGRect(x: -58, y: -42, width: 122, height: 110), bones: bones, stance: stance, dress: dress)
    static let bones = Bones(long: 0.27, high: 0.43, wide: 0.105, upper: 0.23, lower: 0.235, thick: 0.048, paw: V(0.075, 0.06, 0.036), neck: V(0.76, 0, 0.24), skull: 1.22, size: 1.05)

    static func stance(_ f: Moment) -> Stance {
        var p = Stance(); p.tail = 22
        switch f {
        case .stand: p.feet[0].x = 0.03; p.feet[2].x = -0.05; p.look = 8
        case .walk(let n):
            let s = Moves.swing(n), up = Moves.bob(n)
            p.step(n, 0.19, 0.12); p.body.z = 0.03 * up; p.pitch = 3 * s; p.head = V(0.03, 0, -0.07); p.nod = 4 - 3 * up; p.tail = 8 + 10 * up; p.sway = 10 * s; p.jaw = 0.35
        case .strike(let n):
            switch n {
            case 0: p.body = V(-0.06, 0, -0.06); p.pitch = 6; p.head = V(-0.02, 0, -0.08); p.tail = 34
            case 1: p.body = V(-0.12, 0, -0.14); p.pitch = 4; p.head = V(-0.06, 0, -0.06); p.nod = 4; p.tail = 48; p.jaw = 0.3
            case 2: p.body = V(0.12, 0, 0.08); p.pitch = -20; p.nod = 2; p.jaw = 1; p.tail = -6; p.feet[0] = Foot(x: 0.22, z: 0.24, tip: -14); p.feet[1] = Foot(x: 0.16, z: 0.16, tip: -14); p.feet[2].x = -0.06; p.feet[3].x = -0.1
            case 3: p.body = V(0.12, 0, -0.04); p.pitch = 7; p.nod = 12; p.jaw = 0.25; p.tail = 20; p.feet[0].x = 0.13; p.feet[1].x = 0.08
            default: p.body = V(0.03, 0, -0.03); p.pitch = 3; p.tail = 26; p.jaw = 0.15
            }
        case .fallen:
            p.isAsleep = true; p.body.z = -0.285; p.roll = 8; p.head = V(0.01, 0, -0.27); p.nod = 4; p.look = 18; p.tail = -4; p.sway = 46
            p.feet = [Foot(x: 0.2, y: 0.04), Foot(x: 0.16, y: -0.05), Foot(x: 0.16, y: 0.12), Foot(x: 0.12, y: -0.12)]
        }
        return p
    }
    static func dress(_ c: Creature) {
        let m = c.m, p = c.p, grey = Beasts.fur(0x7C8799), dark = Beasts.fur(0x475064), pale = Beasts.fur(0xDDE1E4)
        c.legs(grey, pale, pale, thigh: 1.9)
        c.body {
            m.melt(0.1, rough: 0.01) { m.ball(V(0, 0, 0.01), V(0.16, 0.14, 0.155), grey); m.ball(V(0.25, 0, 0.0), V(0.24, 0.115, 0.13), grey); m.ball(V(0.5, 0, 0.02), V(0.2, 0.165, 0.195), grey); m.ball(V(0.52, 0, -0.06), V(0.18, 0.13, 0.15), pale) }
            // A dark saddle that stands up when it strikes
            for i in 0..<9 { let t = Float(i) / 8; m.rod(V(0.58 - t * 0.6, 0, 0.16 - 0.04 * sin(t * .pi)), V(0.5 - t * 0.6, 0, 0.26 - 0.07 * t), 0.065, 0.01, dark) }
            m.melt(0.08, rough: 0.01) { m.rod(V(0.54, 0, 0.08), V(0.74, 0, 0.2), 0.16, 0.12, grey) }
            c.locks(V(0.62, 0, 0.1), V(0.15, 0.17, 0.19), rows: [-0.5, 0.1, 0.7], 11, long: 0.12, thick: 0.05, pale) { $0.z < 0.5 }
            c.locks(V(0.6, 0, 0.14), V(0.15, 0.16, 0.18), rows: [0.5, 0.95], 9, long: 0.12, thick: 0.05, dark)
            m.put(V(-0.12, 0, 0.06), z: p.sway, y: p.tail) {
                m.melt(0.05, rough: 0.012) { m.rod(.zero, V(-0.16, 0, 0), 0.05, 0.095, grey); m.rod(V(-0.16, 0, 0), V(-0.3, 0, 0.02), 0.095, 0.075, dark); m.rod(V(-0.3, 0, 0.02), V(-0.42, 0, 0.05), 0.07, 0.012, pale) }
            }
        }
        c.head {
            m.melt(0.05, rough: 0.005) { m.ball(.zero, V(0.135, 0.14, 0.125), grey); m.rod(V(0.08, 0, -0.02), V(0.24, 0, -0.04), 0.072, 0.048, grey); m.ball(V(0.05, 0, -0.05), V(0.11, 0.13, 0.08), pale) }
            m.ball(V(0.285, 0, -0.025), V(0.036, 0.042, 0.034), Beasts.night)
            c.jaw(V(0.06, 0, -0.085), 0.155, 0.045, pale)
            if p.jaw > 0.2 { for s in [Float(1), -1] { m.rod(V(0.23, s * 0.034, -0.07), V(0.235, s * 0.036, -0.125), 0.014, 0.003, Beasts.tooth) } }
            for s in [Float(1), -1] {
                m.put(V(-0.03, s * 0.085, 0.08), y: p.isAsleep ? -34 : -10 - p.jaw * 14, x: -s * 14) { m.melt(0.01) { m.rod(.zero, V(0, 0, 0.19), 0.062, 0.008, dark) }; m.rod(V(0.032, 0, 0.02), V(0.022, 0, 0.13), 0.036, 0.006, Beasts.tongue) }
                for k in 0..<3 { m.rod(V(0.01, s * 0.11, -0.01 - Float(k) * 0.035), V(-0.07, s * 0.2, -0.03 - Float(k) * 0.055), 0.042, 0.006, pale) }
            }
            c.eyes(V(0.105, 0.07, 0.035), 0.036, 0xFFD23C, brow: dark)
            c.snore(V(0.36, 0.03, 0.02), 0.055)
        }
    }
}

/// A barrel that is mostly shoulder and head: two great tusks, a flat snout and a comb of bristles, on hooves that are too small for it.
enum Boar {
    static let beast = Beast(name: "boar", box: CGRect(x: -58, y: -42, width: 122, height: 104), bones: bones, stance: stance, dress: dress)
    static let bones = Bones(long: 0.21, high: 0.31, wide: 0.125, upper: 0.15, lower: 0.15, thick: 0.05, paw: V(0.06, 0.055, 0.045), neck: V(0.69, 0, 0.05), skull: 1.16, size: 1.1)

    static func stance(_ f: Moment) -> Stance {
        var p = Stance(); p.tail = 30; p.nod = 8
        switch f {
        case .stand: p.feet[0].x = 0.03; p.feet[3].x = -0.03; p.look = 6
        case .walk(let n):
            let s = Moves.swing(n), up = Moves.bob(n)
            p.step(n, 0.14, 0.09); p.body.z = 0.03 * up; p.pitch = 4 * s; p.roll = 3 * s; p.nod = 14; p.tail = 50 + 20 * up; p.sway = 14 * s
        case .strike(let n):
            switch n {
            case 0: p.body = V(-0.06, 0, 0); p.pitch = 6; p.nod = 18; p.tail = 60
            case 1: p.body = V(-0.13, 0, -0.03); p.pitch = 13; p.head.z = -0.03; p.nod = 30; p.tail = 80; p.feet[0] = Foot(x: -0.06, z: 0.07, tip: 30)
            case 2: p.body = V(0.15, 0, 0.03); p.pitch = -17; p.head.z = 0.05; p.nod = -26; p.jaw = 0.9; p.tail = 10; p.feet[0] = Foot(x: 0.16, z: 0.13, tip: -14); p.feet[1] = Foot(x: 0.13, z: 0.09, tip: -14); p.feet[2].x = -0.04; p.feet[3].x = -0.07
            case 3: p.body = V(0.11, 0, 0); p.pitch = -5; p.nod = -12; p.jaw = 0.4; p.tail = 40; p.feet[0].x = 0.09; p.feet[1].x = 0.05
            default: p.body = V(0.03, 0, 0); p.pitch = 2; p.nod = 4; p.tail = 40
            }
        case .fallen:
            p.isAsleep = true; p.body.z = -0.135; p.head.z = -0.05; p.nod = 10; p.look = 12; p.tail = -10; p.roll = 7
            p.feet = [Foot(x: 0.15, y: 0.05), Foot(x: 0.12, y: -0.05), Foot(x: -0.14, y: 0.1), Foot(x: -0.1, y: -0.1)]
        }
        return p
    }
    static func dress(_ c: Creature) {
        let m = c.m, p = c.p, brown = Beasts.fur(0x6E3D28), dark = Beasts.fur(0x2F1B18), pale = Beasts.fur(0xC08A58), snout = Mat(color: rgb(0xE8978A), stuff: .skin, shine: 0.4)
        c.legs(brown, dark, Beasts.night, thigh: 1.7, isHoofed: true)
        c.body {
            m.melt(0.12, rough: 0.012) { m.ball(V(0.02, 0, 0.02), V(0.21, 0.19, 0.19), brown); m.ball(V(0.36, 0, 0.07), V(0.3, 0.235, 0.255), brown); m.ball(V(0.3, 0, -0.06), V(0.24, 0.17, 0.15), pale) }
            c.locks(V(0.36, 0, 0.07), V(0.29, 0.235, 0.25), rows: [-0.35, 0.15, 0.6], 12, long: 0.08, brown)
            // The comb, from the brow to the tail
            for i in 0..<11 { let t = Float(i) / 10, x = 0.64 - t * 0.72, z = 0.2 + 0.13 * sin((0.12 + t * 0.7) * .pi) - t * 0.08; m.rod(V(x, 0, z - 0.05), V(x - 0.07, 0, z + 0.17 - 0.07 * t + p.jaw * 0.05), 0.055, 0.008, dark) }
            m.put(V(-0.18, 0, 0.08), z: p.sway, y: p.tail) { m.melt(0.01) { m.rod(.zero, V(-0.09, 0, 0.02), 0.02, 0.016, brown); m.rod(V(-0.09, 0, 0.02), V(-0.16, 0, -0.01), 0.016, 0.014, brown) }; m.rod(V(-0.15, 0, -0.01), V(-0.24, 0, -0.03), 0.04, 0.006, dark) }
        }
        c.head {
            m.melt(0.07, rough: 0.006) { m.ball(.zero, V(0.19, 0.17, 0.18), brown); m.rod(V(0.08, 0, -0.03), V(0.28, 0, -0.07), 0.125, 0.082, brown) }
            m.put(V(0.315, 0, -0.07), y: 90) { m.lathe(.zero, [SIMD2(0, -0.03), SIMD2(0.082, -0.03), SIMD2(0.088, 0.015), SIMD2(0, 0.015)], snout, r: 0.014) }
            for s in [Float(1), -1] { m.ball(V(0.343, s * 0.035, -0.066), V(0.012, 0.02, 0.028), Beasts.mouth) }
            c.jaw(V(0.09, 0, -0.14), 0.16, 0.055, pale)
            for s in [Float(1), -1] {
                m.melt(0.012) { m.rod(V(0.2, s * 0.085, -0.115), V(0.25, s * 0.17, -0.09), 0.034, 0.032, Beasts.tooth); m.rod(V(0.25, s * 0.17, -0.09), V(0.265, s * 0.195, -0.01), 0.032, 0.024, Beasts.tooth); m.rod(V(0.265, s * 0.195, -0.01), V(0.235, s * 0.185, 0.085), 0.024, 0.005, Beasts.tooth) }
                m.put(V(-0.04, s * 0.12, 0.1), y: p.isAsleep ? 20 : -20, x: -s * 46) { m.ball(V(0, 0, 0.07), V(0.028, 0.055, 0.1), dark); m.ball(V(0.018, 0, 0.065), V(0.018, 0.034, 0.07), snout) }
                for k in 0..<3 { m.rod(V(0.02, s * 0.13, -0.06 - Float(k) * 0.03), V(-0.07, s * 0.2, -0.1 - Float(k) * 0.05), 0.045, 0.006, pale) }
            }
            c.eyes(V(0.135, 0.095, 0.05), 0.04, 0xFF9A2E, brow: dark, out: 34)
            c.snore(V(0.38, 0.09, 0.03), 0.05)
        }
    }
}

/// A heavy round mass with a hump, round ears and a pale muzzle; it rears up and lets both paws fall.
enum Bear {
    static let beast = Beast(name: "bear", box: CGRect(x: -68, y: -48, width: 142, height: 132), bones: bones, stance: stance, dress: dress)
    static let bones = Bones(long: 0.25, high: 0.4, wide: 0.17, upper: 0.21, lower: 0.2, thick: 0.095, paw: V(0.115, 0.095, 0.055), neck: V(0.78, 0, 0.12), skull: 1.2, size: 1.16)

    static func stance(_ f: Moment) -> Stance {
        var p = Stance()
        switch f {
        case .stand: p.feet[0].x = 0.02; p.feet[2].x = -0.03; p.look = 8
        case .walk(let n):
            let s = Moves.swing(n), up = Moves.bob(n)
            p.step(n, 0.17, 0.11, Stance.amble); p.body.z = 0.015 * up; p.roll = -6 * s; p.turn = 5 * s; p.head.z = -0.06; p.nod = 8 + 4 * up; p.look = -5 * s
        case .strike(let n):
            switch n {
            case 0: p.body = V(-0.02, 0, -0.04); p.pitch = -14; p.feet[0] = Foot(x: 0.04, z: 0.1, tip: 10); p.feet[1] = Foot(z: 0.02)
            case 1: p.body = V(0.06, 0, -0.03); p.pitch = -50; p.head = V(-0.06, 0, 0.06); p.nod = -6; p.jaw = 1; p.feet[0] = Foot(x: 0.12, y: 0.16, z: 0.98, tip: -50); p.feet[1] = Foot(x: 0.12, y: -0.16, z: 0.98, tip: -50)
            case 2: p.body = V(0.12, 0, -0.03); p.pitch = -22; p.nod = 6; p.jaw = 1; p.feet[0] = Foot(x: 0.34, y: -0.03, z: 0.34, tip: 24); p.feet[1] = Foot(x: 0.34, y: 0.03, z: 0.3, tip: 24)
            case 3: p.body = V(0.1, 0, -0.06); p.pitch = 7; p.nod = 8; p.jaw = 0.4; p.feet[0].x = 0.16; p.feet[1].x = 0.13
            default: p.body = V(0.04, 0, -0.03); p.pitch = 3; p.jaw = 0.2; p.feet[0].x = 0.06
            }
        case .fallen:
            p.isAsleep = true; p.body.z = -0.165; p.head.z = -0.17; p.nod = 6; p.look = 14; p.roll = 6
            p.feet = [Foot(x: 0.2, y: 0.06), Foot(x: 0.17, y: -0.06), Foot(x: -0.16, y: 0.12), Foot(x: -0.12, y: -0.12)]
        }
        return p
    }
    static func dress(_ c: Creature) {
        let m = c.m, p = c.p, brown = Beasts.fur(0x5A3A2C), dark = Beasts.fur(0x38241F), pale = Beasts.fur(0xC79A6A), tip = Beasts.fur(0x8C6144)
        c.legs(brown, dark, dark, thigh: 1.4, claws: 0.055)
        c.body {
            m.melt(0.14, rough: 0.014) { m.ball(V(-0.01, 0, 0.03), V(0.25, 0.255, 0.25), brown); m.ball(V(0.27, 0, 0.03), V(0.34, 0.26, 0.255), brown); m.ball(V(0.48, 0, 0.19), V(0.2, 0.2, 0.17), tip); m.rod(V(0.5, 0, 0.06), V(0.72, 0, 0.1), 0.2, 0.16, brown) }
            c.locks(V(0.48, 0, 0.17), V(0.2, 0.22, 0.19), rows: [0.1, 0.55, 1.0], 11, long: 0.1, thick: 0.055, tip)
            c.locks(V(0.0, 0, 0.03), V(0.25, 0.255, 0.25), rows: [-0.3, 0.2, 0.65], 12, long: 0.08, thick: 0.055, brown) { $0.x < 0.4 }
            m.ball(V(-0.25, 0, 0.09), V(0.07, 0.065, 0.06), dark, rough: 0.012)
        }
        c.head {
            m.melt(0.06, rough: 0.006) { m.ball(.zero, V(0.175, 0.19, 0.17), brown); m.ball(V(0.03, 0, -0.06), V(0.15, 0.17, 0.11), brown); m.ball(V(0.17, 0, -0.045), V(0.115, 0.095, 0.075), pale) }
            m.ball(V(0.275, 0, -0.01), V(0.04, 0.056, 0.04), Beasts.night)
            c.jaw(V(0.07, 0, -0.115), 0.16, 0.06, pale)
            if p.jaw > 0.2 { for s in [Float(1), -1] { m.rod(V(0.235, s * 0.05, -0.08), V(0.24, s * 0.052, -0.14), 0.017, 0.003, Beasts.tooth) } }
            for s in [Float(1), -1] { m.ball(V(-0.03, s * 0.155, 0.135), V(0.05, 0.08, 0.08), dark); m.ball(V(0.012, s * 0.155, 0.135), V(0.026, 0.05, 0.05), pale) }
            c.eyes(V(0.15, 0.085, 0.045), 0.034, 0xFFC93C, brow: dark)
            c.snore(V(0.33, 0.08, 0.06), 0.055)
        }
    }
}

/// A ball of plum-coloured fur that is all ears, between two wide scalloped wings. Its shadow lies as far below as the owl's.
enum GreatBat {
    static let beast = Beast(name: "bat", box: CGRect(x: -92, y: -56, width: 184, height: 156), bones: bones, stance: stance, dress: dress, aloft: 0.7, turned: 0)
    static let size: Float = 1.2, high: Float = 0.7 * 32 / (Light.point * Light.up.z * size)
    static let bones = Bones(long: 0, high: high + 0.24, wide: 0.07, upper: 0.07, lower: 0.07, thick: 0.03, paw: V(0.05, 0.035, 0.02), neck: V(0.1, 0, 0.19), skull: 1.16, size: size)

    static func stance(_ f: Moment) -> Stance {
        var p = Stance(); p.wing = 22; p.tip = -26; p.pitch = 6
        switch f {
        case .stand: break
        case .walk(let n):
            let a = Float(n) / 8 * 2 * .pi
            p.wing = 10 + 42 * cos(a); p.tip = -8 + 36 * sin(a); p.body.z = -0.055 * cos(a + 0.5); p.pitch = 16; p.nod = -4; p.sway = 0.03 * sin(a)
        case .strike(let n):
            switch n {
            case 0: p.body.z = 0.06; p.pitch = -6; p.wing = 46; p.tip = 10
            case 1: p.body = V(-0.06, 0, 0.11); p.pitch = -18; p.wing = 64; p.tip = 16; p.jaw = 0.5; p.sway = 0.04
            case 2: p.body = V(0.1, 0, -0.1); p.pitch = 34; p.nod = 6; p.wing = 36; p.tip = 24; p.jaw = 1; p.sway = 0.1
            case 3: p.body = V(0.08, 0, -0.08); p.pitch = 20; p.wing = -4; p.tip = -22; p.jaw = 0.8; p.sway = 0.05
            default: p.body.z = -0.03; p.pitch = 8; p.wing = -18; p.tip = -26; p.jaw = 0.2
            }
        // It sits on the ground below, wrapped in its wings
        case .fallen: p.isAsleep = true; p.body.z = -high - 0.02; p.pitch = 4; p.nod = 12; p.head = V(-0.03, 0, 0.03)
        }
        return p
    }
    static func dress(_ c: Creature) {
        let m = c.m, p = c.p, plum = Beasts.fur(0x6A4A86), dark = Mat(color: rgb(0x3E2A56), stuff: .skin, shine: 0.3), skin = Mat(color: rgb(0x9A4A6C), stuff: .skin, shine: 0.25), pale = Beasts.fur(0xD8B9D6)
        c.body {
            m.melt(0.06, rough: 0.012) { m.ball(.zero, V(0.16, 0.165, 0.19), plum); m.ball(V(0.05, 0, -0.01), V(0.13, 0.13, 0.15), pale) }
            c.locks(V(0.03, 0, 0.11), V(0.13, 0.15, 0.08), rows: [-0.5, 0], 10, long: 0.09, thick: 0.045, to: V(0, 0, -0.9), pale)
            // Asleep, its furry back shows between the folded wings
            if p.isAsleep { m.ball(V(-0.085, 0, 0.0), V(0.15, 0.15, 0.2), plum, rough: 0.014); c.locks(V(-0.085, 0, 0.0), V(0.15, 0.15, 0.2), rows: [-0.4, 0.1, 0.6], 10, long: 0.08, plum) { $0.x < -0.2 } }
            for s in [Float(1), -1] {
                m.melt(0.015) { m.rod(V(-0.02, s * 0.07, -0.15), V(-0.04 - p.sway, s * 0.08, -0.23), 0.032, 0.022, plum); for k in -1...1 { m.rod(V(-0.04 - p.sway, s * 0.08, -0.22), V(0.03 - p.sway, s * 0.08 + Float(k) * 0.03, -0.24), 0.017, 0.007, dark) } }
                if p.isAsleep { wrapped(m, s, skin, dark) } else { wing(m, p, s, skin, dark) }
            }
        }
        c.head {
            m.melt(0.04, rough: 0.006) { m.ball(.zero, V(0.145, 0.16, 0.14), plum); m.ball(V(0.08, 0, -0.045), V(0.085, 0.1, 0.07), pale) }
            m.melt(0.01) { m.ball(V(0.165, 0, -0.01), V(0.022, 0.04, 0.026), skin); m.rod(V(0.155, 0, 0.0), V(0.15, 0, 0.05), 0.02, 0.006, skin) }
            c.jaw(V(0.04, 0, -0.095), 0.1, 0.045, pale)
            for s in [Float(1), -1] {
                m.rod(V(0.15, s * 0.032, -0.06), V(0.155, s * 0.034, -0.125), 0.015, 0.003, Beasts.tooth)
                // Ears taller than the head
                m.put(V(-0.02, s * 0.09, 0.08), y: p.isAsleep ? -30 : -8 - p.sway * 100, x: -s * (p.isAsleep ? 40 : 22)) { m.ball(V(0, 0, 0.13), V(0.035, 0.085, 0.16), plum); m.rod(V(0, 0, 0.2), V(0, s * 0.01, 0.33), 0.05, 0.008, plum); m.ball(V(0.026, 0, 0.13), V(0.02, 0.055, 0.125), skin) }
            }
            c.eyes(V(0.105, 0.075, 0.03), 0.04, 0xFF6A3A, brow: dark)
            c.snore(V(0.24, 0.03, 0.0), 0.05)
        }
    }
    /// Skin between an arm and long fingers, in two parts that bend where the thumb sits.
    static func wing(_ m: Model, _ p: Stance, _ s: Float, _ skin: Mat, _ bone: Mat) {
        func flat(_ o: [SIMD2<Float>]) { m.put(.zero, x: -90 * s) { m.slab(.zero, o, 0.014, skin, r: 0.01) } }
        m.put(V(-0.01, s * 0.11, 0.07), x: s * p.wing) {
            flat([SIMD2(0.06, 0), SIMD2(0.13, 0.28), SIMD2(-0.25, 0.28), SIMD2(-0.17, 0.15), SIMD2(-0.22, 0.02)])
            m.rod(V(0.05, 0, 0.005), V(0.13, s * 0.28, 0.005), 0.042, 0.032, bone)
            m.put(V(0, s * 0.28, 0), x: s * p.tip) {
                flat([SIMD2(0.13, 0), SIMD2(0.1, 0.24), SIMD2(-0.06, 0.44), SIMD2(-0.09, 0.27), SIMD2(-0.24, 0.25), SIMD2(-0.18, 0.12), SIMD2(-0.25, 0)])
                for (a, b) in [(V(0.13, 0, 0), V(0.1, s * 0.24, 0)), (V(0.1, s * 0.24, 0), V(-0.07, s * 0.45, 0)), (V(0.13, 0, 0), V(-0.245, s * 0.255, 0)), (V(0.13, 0, 0), V(-0.255, 0, 0))] { m.rod(a, b, 0.026, 0.014, bone) }
                m.rod(V(0.13, 0, 0.01), V(0.21, s * 0.01, 0.04), 0.024, 0.005, Beasts.claw)
            }
        }
    }
    static func wrapped(_ m: Model, _ s: Float, _ skin: Mat, _ bone: Mat) {
        m.melt(0.01) { m.ball(V(0.0, s * 0.06, -0.01), V(0.2, 0.17, 0.215), skin); m.box(V(0.0, -s * 0.2, 0), V(0.4, 0.2, 0.4), skin, cut: true) }
        for k in 0..<3 { let a = s * (0.35 + Float(k) * 0.62); m.rod(V(cos(a) * 0.12, s * 0.06 + sin(a) * 0.1, 0.17), V(cos(a) * 0.2, s * 0.06 + sin(a) * 0.17, -0.02), 0.018, 0.018, bone); m.rod(V(cos(a) * 0.2, s * 0.06 + sin(a) * 0.17, -0.02), V(cos(a) * 0.13, s * 0.05 + sin(a) * 0.11, -0.19), 0.018, 0.012, bone) }
    }
}
