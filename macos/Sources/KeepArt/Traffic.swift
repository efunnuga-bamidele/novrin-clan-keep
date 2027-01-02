import CoreGraphics
import simd

/// Carts, lorries, boats, trains and aircraft on their way.
/// Each looks along x with its middle at zero, on wheels from -0.47 to 0.47; what swims lies with its hull below the ground, which cuts it off.
enum Traffic {
    static var all: [Look] {
        // Size, and how far forward, so that each fits on its square with its middle on the middle
        let these: [(String, Float, Float, (Model) -> Void)] = [("cart", 0.92, -0.035, cart), ("wagon", 0.92, -0.035, wagon), ("lorry", 0.95, 0, lorry), ("boat", 0.95, -0.02, boat), ("ship", 1, 0, ship), ("train", 1, 0, train), ("waggon", 1, 0, waggon), ("plane", 1, 0, plane)]
        return these.flatMap { name, size, on, build in [("front", Float(0)), ("back", -90)].map { side, turn in
            var l = Look("\(name)-\(side)", size: 0, box: CGRect(x: -64, y: -46, width: 128, height: 114)) {
                let m = Model()
                // The aircraft is so near to the eye that it throws no shadow: that would fly along below it
                m.put(name == "plane" ? Light.toEye * 8 : .zero, z: turn) { m.put(V(on, 0, 0), scale: size) { build(m) } }
                return m
            }
            l.isTurned = true
            return l
        } }
    }

    static let white = Mat(color: rgb(0xFBF6EA), stuff: .gloss, shine: 0.4), teal = Mat(color: rgb(0x12B5A6), stuff: .gloss, shine: 0.45), red = Mat(color: rgb(0xE04A35), stuff: .gloss, shine: 0.4), green = Mat(color: rgb(0x2FA44F), stuff: .gloss, shine: 0.5)
    static let yellow = Mat(color: rgb(0xFFC22E), stuff: .gloss, shine: 0.4), orange = Mat(color: rgb(0xF58A2C), stuff: .gloss, shine: 0.35), blue = Mat(color: rgb(0x3F8FE0), stuff: .gloss, shine: 0.4), glass = Mat(color: rgb(0x5FC0EE), stuff: .gloss, shine: 0.9)
    static let tyre = Mat(color: rgb(0x3A363A), stuff: .plain, shine: 0.15), coal = Mat(color: rgb(0x33323C), stuff: .gloss, shine: 0.5), foam = Mat(color: rgb(0xF2FDFD), stuff: .gloss, shine: 0.1), tail = Defences.fire(0xFF5A36)
    private static let sides: [Float] = [1, -1]

    /// A lamp that shines along `way`.
    private static func light(_ m: Model, _ p: V, _ r: Float, way: V = V(1, 0, 0), _ mat: Mat = Kit.lamp, reach: Float = 0.6) {
        m.ball(p, r, mat)
        m.lamps.append(Lamp(at: m.place(p + way * (r + 0.05)), color: mat.color.y < 0.5 ? V(1.6, 0.4, 0.2) : V(3, 1.8, 0.6), reach: reach))
    }
    /// A wheel whose outer side looks to `s`.
    private static func wheel(_ m: Model, _ p: V, _ r: Float, _ s: Float, _ work: () -> Void) { m.put(p, x: -s * 90, work) }
    private static func wooden(_ m: Model, _ x: Float, _ y: Float, _ r: Float) {
        for s in sides { wheel(m, V(x, y * s, r + 0.022), r, s) {
            m.ring(.zero, r, 0.024, Kit.oak); m.ring(V(0, 0, 0.004), r - 0.026, 0.02, Kit.honey)
            for k in 0..<6 { let a = (Float(k) + 0.5) * .pi / 3; m.rod(.zero, V(cos(a), sin(a), 0) * (r - 0.02), 0.014, nil, Kit.pale) }
            m.ball(V(0, 0, 0.012), V(0.042, 0.042, 0.032), Kit.gold)
        } }
    }
    private static func rubber(_ m: Model, _ x: Float, _ y: Float, _ r: Float) {
        for s in sides { wheel(m, V(x, y * s, r), r, s) {
            m.lathe(.zero, [SIMD2(0, -0.03), SIMD2(r - 0.025, -0.03), SIMD2(r - 0.025, 0.02), SIMD2(0, 0.02)], tyre, r: 0.025)
            m.lathe(.zero, [SIMD2(0, 0.03), SIMD2(r * 0.5, 0.03), SIMD2(r * 0.42, 0.05), SIMD2(0, 0.05)], white, r: 0.008); m.ball(V(0, 0, 0.055), V(0.026, 0.026, 0.016), yellow)
        } }
    }
    /// An outline of y and z, drawn along x for `half` to both sides.
    private static func along(_ m: Model, _ p: V, _ o: [SIMD2<Float>], _ half: Float, _ mat: Mat, r: Float = 0.015) { m.put(p, z: 90) { m.slab(.zero, o, half, mat, r: r) } }
    /// An outline of x and y, drawn upward from `a` to `b`.
    private static func plan(_ m: Model, _ o: [SIMD2<Float>], _ a: Float, _ b: Float, _ mat: Mat, r: Float = 0.015) { m.put(V(0, 0, (a + b) / 2), x: 90) { m.slab(.zero, o, (b - a) / 2, mat, r: r) } }
    private static func arch(_ w: Float, _ foot: Float, _ high: Float) -> [SIMD2<Float>] { [SIMD2(-w, 0)] + (0...10).map { let a = .pi * (1 - Float($0) / 10); return SIMD2(cos(a) * w, foot + sin(a) * (high - foot)) } + [SIMD2(w, 0)] }
    private static func crate(_ m: Model, _ p: V, _ h: Float, _ turn: Float = 0) {
        m.put(p, z: turn) {
            m.box(V(0, 0, h), V(h, h, h), Kit.wood, r: 0.01)
            for s in sides { for t in sides { m.box(V(s * h, t * h, h), V(0.016, 0.016, h + 0.008), Kit.pale, r: 0.007) }; for z in [Float(0), h * 2] { m.box(V(0, s * h, z), V(h, 0.016, 0.014), Kit.pale, r: 0.007); m.box(V(s * h, 0, z), V(0.016, h, 0.014), Kit.pale, r: 0.007) } }
        }
    }
    /// A full sack that stands, tied below its open end and leaning by `lean` to where it is turned.
    private static func sack(_ m: Model, _ p: V, _ turn: Float, _ lean: Float, _ tone: Float = 1) {
        let k = Kit.tone(Mat(color: rgb(0xE3BC7C), stuff: .cloth), tone)
        m.put(p, z: turn, y: lean) {
            m.melt(0.045) { m.ball(.zero, V(0.095, 0.088, 0.092), k); m.ball(V(0, 0, -0.045), V(0.09, 0.084, 0.055), k); m.rod(V(0, 0, 0.06), V(0, 0, 0.1), 0.03, 0.022, k); m.rod(V(0, 0, 0.1), V(0, 0, 0.122), 0.022, 0.036, k) }
            m.ring(V(0, 0, 0.096), 0.028, 0.016, red)
        }
    }

    // MARK: Drawn by animals

    /// It trots; the feet stand at height 0.
    private static func beast(_ m: Model, _ x: Float, _ k: Mat, hair: Mat, muzzle: Mat, isDonkey: Bool) {
        let hoof = Mat(color: rgb(0x4A3A34), stuff: .plain)
        m.put(V(x, 0, 0)) {
            m.melt(0.05) {
                m.box(V(-0.015, 0, 0.225), V(0.15, 0.078, 0.078), k, r: 0.075); m.ball(V(-0.1, 0, 0.235), V(0.085, 0.088, 0.088), k); m.ball(V(0.07, 0, 0.23), V(0.08, 0.083, 0.088), k)
                m.rod(V(0.09, 0, 0.27), V(0.145, 0, isDonkey ? 0.37 : 0.42), 0.07, 0.05, k)
            }
            for (i, (lx, ly)) in [(Float(0.09), Float(0.045)), (0.09, -0.045), (-0.11, 0.045), (-0.11, -0.045)].enumerated() {
                let d: Float = (i == 0 || i == 3) ? 0.035 : -0.035, lift: Float = d > 0 ? 0.02 : 0
                m.rod(V(lx, ly, 0.19), V(lx + d * 0.7, ly, 0.1 + lift), 0.04, 0.03, k); m.rod(V(lx + d * 0.7, ly, 0.1 + lift), V(lx + d * 0.6, ly, 0.05 + lift), 0.03, 0.032, muzzle); m.rod(V(lx + d * 0.6, ly, 0.034 + lift), V(lx + d * 0.6, ly, 0.022 + lift), 0.034, nil, hoof)
            }
            // A big head
            m.put(V(0.155, 0, isDonkey ? 0.41 : 0.46), y: 32) {
                m.melt(0.03) { m.ball(.zero, V(0.08, 0.072, 0.07), k); m.rod(V(0.02, 0, 0), V(0.115, 0, -0.006), 0.06, 0.05, k) }
                m.ball(V(0.13, 0, -0.008), V(0.052, 0.058, 0.05), muzzle)
                if !isDonkey { m.rod(V(0.05, 0, 0.052), V(0.11, 0, 0.042), 0.02, 0.016, muzzle) }
                for s in sides {
                    m.ball(V(0.045, s * 0.06, 0.022), 0.019, hoof); m.ball(V(0.172, s * 0.022, 0.004), 0.009, hoof)
                    if isDonkey { m.rod(V(-0.03, s * 0.04, 0.05), V(-0.07, s * 0.075, 0.2), 0.026, 0.018, k); m.rod(V(-0.018, s * 0.046, 0.07), V(-0.052, s * 0.076, 0.18), 0.018, 0.01, Mat(color: rgb(0xF2B8A4), stuff: .skin)) } else { m.rod(V(-0.03, s * 0.04, 0.05), V(-0.045, s * 0.05, 0.115), 0.026, 0.009, k) }
                }
                m.put(V(0.085, 0, 0), y: 90) { m.ring(.zero, 0.055, 0.011, red) }
            }
            let crest: Float = isDonkey ? 0.38 : 0.45
            m.melt(0.025) { for i in 0..<5 { let f = Float(i) / 4; m.ball(V(0.03 + 0.1 * f, 0, 0.31 + (crest + 0.06 - 0.31) * f), isDonkey ? V(0.026, 0.018, 0.032) : V(0.036, 0.04, 0.045), hair) } }
            if isDonkey { m.rod(V(-0.18, 0, 0.26), V(-0.215, 0, 0.14), 0.013, 0.013, k); m.ball(V(-0.218, 0, 0.13), V(0.024, 0.024, 0.036), hair) } else { m.melt(0.03) { m.rod(V(-0.175, 0, 0.28), V(-0.225, 0, 0.22), 0.028, 0.038, hair); m.rod(V(-0.225, 0, 0.22), V(-0.23, 0, 0.1), 0.038, 0.014, hair) } }
            // Collar and harness
            m.put(V(0.1, 0, 0.27), y: 62) { m.ring(.zero, 0.083, 0.022, isDonkey ? red : teal) }
            m.put(V(-0.03, 0, 0.225), y: 90) { m.ring(.zero, 0.083, 0.013, Kit.oak) }
        }
    }
    private static func shafts(_ m: Model, _ a: Float, _ b: Float, _ z: Float) { for s in sides { m.rod(V(a, s * 0.1, z), V(b, s * 0.1, 0.235), 0.017, nil, Kit.pale) } }

    static func cart(_ m: Model) {
        beast(m, 0.24, Mat(color: rgb(0x9C9AA6), stuff: .fur), hair: Mat(color: rgb(0x55505C), stuff: .fur), muzzle: Mat(color: rgb(0xFBF1E2), stuff: .plain), isDonkey: true)
        shafts(m, -0.05, 0.31, 0.2)
        wooden(m, -0.235, 0.205, 0.145); m.rod(V(-0.235, -0.2, 0.167), V(-0.235, 0.2, 0.167), 0.02, nil, Kit.oak)
        m.box(V(-0.235, 0, 0.2), V(0.225, 0.165, 0.022), Kit.oak, r: 0.012)
        for z in [Float(0.25), 0.325] { for s in sides { m.box(V(-0.235, s * 0.162, z), V(0.235, 0.018, 0.034), Kit.tone(Kit.wood, z > 0.3 ? 1.2 : 1.05), r: 0.012) }; for x in [Float(-0.455), -0.015] { m.box(V(x, 0, z), V(0.018, 0.165, 0.034), Kit.tone(Kit.wood, z > 0.3 ? 1.2 : 1.05), r: 0.012) } }
        for x in [Float(-0.45), -0.02] { for s in sides { m.rod(V(x, s * 0.166, 0.19), V(x, s * 0.166, 0.385), 0.022, nil, Kit.pale) } }
        sack(m, V(-0.345, 0.075, 0.315), 120, 14); sack(m, V(-0.13, 0.07, 0.315), 50, 16, 0.94); sack(m, V(-0.345, -0.078, 0.315), -120, 14, 0.92); sack(m, V(-0.13, -0.075, 0.315), -50, 14, 1.04); sack(m, V(-0.24, 0, 0.41), 70, 10, 1.06)
    }

    static func wagon(_ m: Model) {
        beast(m, 0.245, Mat(color: rgb(0xB8642E), stuff: .plain, shine: 0.25), hair: Mat(color: rgb(0xFFE3AE), stuff: .straw), muzzle: Mat(color: rgb(0xFFF6E6), stuff: .plain), isDonkey: false)
        shafts(m, 0.02, 0.32, 0.17)
        wooden(m, -0.345, 0.2, 0.125); wooden(m, -0.055, 0.2, 0.1)
        m.box(V(-0.2, 0, 0.235), V(0.265, 0.175, 0.055), Kit.wood, r: 0.02); m.box(V(-0.2, 0, 0.292), V(0.275, 0.19, 0.018), Kit.gold, r: 0.012)
        let cloth = Mat(color: rgb(0x14BBAC), stuff: .cloth, shine: 0.15)
        along(m, V(-0.21, 0, 0.3), arch(0.19, 0.12, 0.34), 0.225, cloth, r: 0.02)
        for x in [Float(-0.435), -0.21, 0.015] { along(m, V(x, 0, 0.3), arch(0.2, 0.12, 0.352), 0.022, white, r: 0.014) }
        // Both ends are open
        for (x, d) in [(Float(0.03), Float(1)), (-0.45, -1)] { along(m, V(x, 0, 0.31), arch(0.135, 0.1, 0.265), 0.012, Mat(color: rgb(0x0B5A58), stuff: .cloth), r: 0.01); sack(m, V(x + d * 0.02, 0.03, 0.39), 90, 0) }
        m.rod(V(0.05, 0.17, 0.3), V(0.07, 0.17, 0.43), 0.012, nil, Kit.oak); light(m, V(0.085, 0.17, 0.42), 0.036)
        light(m, V(-0.475, 0.15, 0.3), 0.026, way: V(-1, 0, 0), tail, reach: 0.4)
    }

    // MARK: On the road

    static func lorry(_ m: Model) {
        rubber(m, 0.27, 0.19, 0.115); rubber(m, -0.29, 0.19, 0.115)
        m.box(V(0, 0, 0.135), V(0.44, 0.15, 0.04), tyre, r: 0.02)
        // The cab, round like a loaf
        m.melt(0.05) { m.box(V(0.285, 0, 0.27), V(0.17, 0.215, 0.13), white, r: 0.07); m.box(V(0.255, 0, 0.42), V(0.14, 0.2, 0.15), white, r: 0.085) }
        m.put(V(0.392, 0, 0.44), y: -7) { m.box(.zero, V(0.018, 0.155, 0.078), glass, r: 0.016) }
        for s in sides {
            m.box(V(0.27, s * 0.197, 0.44), V(0.085, 0.016, 0.07), glass, r: 0.014); m.box(V(0.2, s * 0.217, 0.305), V(0.032, 0.01, 0.012), Kit.iron, r: 0.007)
            m.put(V(0.27, s * 0.2, 0.135), x: 90) { m.ring(.zero, 0.125, 0.026, teal) }
            m.rod(V(0.36, s * 0.2, 0.4), V(0.38, s * 0.245, 0.42), 0.01, nil, tyre); m.ball(V(0.38, s * 0.25, 0.43), V(0.014, 0.022, 0.042), tyre)
            light(m, V(0.447, s * 0.132, 0.25), 0.056); m.put(V(0.447, s * 0.132, 0.25), y: 90) { m.ring(.zero, 0.058, 0.015, Kit.iron) }
            light(m, V(-0.468, s * 0.165, 0.2), 0.03, way: V(-1, 0, 0), tail, reach: 0.4)
        }
        m.box(V(0.45, 0, 0.165), V(0.024, 0.2, 0.028), Kit.iron, r: 0.02); m.box(V(0.458, 0, 0.25), V(0.01, 0.06, 0.03), tyre, r: 0.008)
        for y in [Float(-0.1), 0, 0.1] { m.ball(V(0.33, y, 0.567), V(0.024, 0.026, 0.02), Kit.lamp) }
        // The box
        m.box(V(-0.185, 0, 0.395), V(0.275, 0.225, 0.225), teal, r: 0.045); m.box(V(-0.185, 0, 0.33), V(0.28, 0.23, 0.035), white, r: 0.015); m.box(V(-0.185, 0, 0.185), V(0.275, 0.215, 0.02), yellow, r: 0.012)
        for s in sides { m.box(V(-0.458, s * 0.1, 0.395), V(0.012, 0.088, 0.185), Kit.tone(teal, 1.12), r: 0.01); m.rod(V(-0.474, s * 0.025, 0.3), V(-0.474, s * 0.025, 0.48), 0.011, nil, yellow) }
    }

    // MARK: On the water

    /// Foam behind a stern at `x`.
    private static func wake(_ m: Model, _ x: Float, _ wide: Float) { m.melt(0.03) { for i in 0..<5 { let f = Float(i) / 2 - 1; m.ball(V(x - 0.02 + abs(f) * 0.05, f * wide, 0), V(0.06 - abs(f) * 0.015, 0.035, 0.022), foam) } } }
    /// Foam to both sides of a bow at `x`.
    private static func wave(_ m: Model, _ x: Float, _ wide: Float, _ s: Float) {
        for d in sides { m.melt(0.04) { for i in 0..<5 { let f = Float(i) / 4; m.ball(V(x + 0.01 - f * 0.34 * s, d * (0.02 + wide * f.squareRoot()), 0), V(0.07 * s, 0.034 * s * (1 - f * 0.5), 0.032 * s * (1 - f * 0.5)), foam) } } }
    }

    static func boat(_ m: Model) {
        func hull(_ grow: Float, _ lo: Float, _ hi: Float, _ k: Mat, hollow: Bool) {
            m.melt(0.004) {
                m.ball(V(0, 0, 0.16), V(0.45, 0.205, 0.24) + grow, k)
                m.box(V(0, 0, hi + 0.5), V(1, 1, 0.5), k, cut: true); if lo > -0.2 { m.box(V(0, 0, lo - 0.5), V(1, 1, 0.5), k, cut: true) }
                if hollow { m.ball(V(0, 0, 0.2), V(0.4, 0.16, 0.13), k, cut: true) }
            }
        }
        hull(0, -1, 0.16, Kit.wood, hollow: true); hull(0.018, 0.145, 0.19, yellow, hollow: true); hull(0.012, 0.05, 0.085, white, hollow: true)
        m.rod(V(0.42, 0, 0.17), V(0.475, 0, 0.29), 0.032, 0.026, Kit.oak); m.ball(V(0.478, 0, 0.3), 0.038, Kit.gold)
        m.rod(V(-0.43, 0, 0.17), V(-0.46, 0, 0.26), 0.03, 0.022, Kit.oak)
        m.rod(V(0, 0, 0.08), V(0, 0, 1.04), 0.025, 0.018, Kit.oak); m.ball(V(0, 0, 1.05), 0.03, Kit.gold)
        // The wind fills the sail from behind
        for i in 0..<5 {
            let y = (Float(i) - 2) * 0.104, belly = 0.13 - y * y * 0.8
            let o = (0...8).map { k -> SIMD2<Float> in let f = Float(k) / 8; return SIMD2(0.03 + belly * sin(f * .pi), 0.36 + f * 0.57) }
            m.slab(V(0, y, 0), o.map { $0 + SIMD2(0.012, 0) } + o.reversed().map { $0 - SIMD2(0.012, 0) }, 0.0535, i % 2 == 0 ? red : white, r: 0.006)
        }
        for z in [Float(0.35), 0.94] { m.rod(V(0.03, -0.275, z), V(0.03, 0.275, z), 0.02, nil, Kit.pale); for s in sides { m.ball(V(0.03, s * 0.28, z), 0.026, Kit.gold) } }
        m.melt(0.01) { for k in 0..<6 { let t = Float(k) / 6; m.box(V(0.03 + t * 0.17, sin(t * 5) * 0.02, 1.0), V(0.02, 0.01, 0.045 * (1 - t) + 0.006), teal, r: 0.008) } }
        crate(m, V(0.24, 0.02, 0.11), 0.075, 12); crate(m, V(-0.2, 0.04, 0.11), 0.085, -8); crate(m, V(-0.2, 0.03, 0.285), 0.055, 20)
        light(m, V(-0.46, 0, 0.29), 0.034, way: V(-1, 0, 0.2))
        wave(m, 0.45, 0.18, 0.85); wake(m, -0.45, 0.07)
    }

    static func ship(_ m: Model) {
        func shape(_ g: Float) -> [SIMD2<Float>] { let a: [SIMD2<Float>] = [SIMD2(-0.77, 0.1), SIMD2(-0.7, 0.18), SIMD2(-0.55, 0.215), SIMD2(0.3, 0.215), SIMD2(0.52, 0.17), SIMD2(0.68, 0.09), SIMD2(0.78, 0)]; return (a + a.dropLast().reversed().map { SIMD2($0.x, -$0.y) }).map { $0 * g } }
        plan(m, shape(0.95), -0.1, 0.1, red, r: 0.02); plan(m, shape(0.98), 0.09, 0.115, yellow); plan(m, shape(0.975), 0.1, 0.25, white, r: 0.02); plan(m, shape(1), 0.235, 0.265, teal); plan(m, shape(0.95), 0.24, 0.272, Kit.pale, r: 0.005)
        // The raised bow
        plan(m, [SIMD2(0.5, 0.17), SIMD2(0.68, 0.09), SIMD2(0.785, 0), SIMD2(0.68, -0.09), SIMD2(0.5, -0.17)], 0.24, 0.33, white, r: 0.02)
        for s in sides { for k in 0..<5 { m.ball(V(-0.52 + Float(k) * 0.17, s * 0.212, 0.178), V(0.028, 0.012, 0.028), k % 2 == 0 ? Kit.lamp : glass) }; m.ball(V(0.63, s * 0.118, 0.2), V(0.03, 0.02, 0.035), Kit.iron) }
        // House, bridge and a big funnel
        m.box(V(-0.5, 0, 0.35), V(0.19, 0.165, 0.09), white, r: 0.035); m.box(V(-0.42, 0, 0.5), V(0.1, 0.18, 0.085), white, r: 0.035); m.box(V(-0.42, 0, 0.592), V(0.12, 0.2, 0.018), teal, r: 0.014)
        m.box(V(-0.324, 0, 0.512), V(0.012, 0.145, 0.04), glass, r: 0.01)
        for s in sides { m.box(V(-0.42, s * 0.178, 0.512), V(0.065, 0.012, 0.038), glass, r: 0.01); for x in [Float(-0.6), -0.48, -0.36] { m.ball(V(x, s * 0.162, 0.36), V(0.028, 0.012, 0.028), Kit.lamp) } }
        for y in [Float(-0.08), 0.08] { m.ball(V(-0.69, y, 0.36), V(0.012, 0.03, 0.03), Kit.lamp) }
        m.put(V(-0.6, 0, 0.42), y: -6) {
            m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.085, 0), SIMD2(0.085, 0.4), SIMD2(0, 0.4)], red, r: 0.015); m.lathe(V(0, 0, 0.2), [SIMD2(0, 0), SIMD2(0.098, 0), SIMD2(0.098, 0.09), SIMD2(0, 0.09)], white, r: 0.01)
            m.lathe(V(0, 0, 0.36), [SIMD2(0, 0), SIMD2(0.094, 0), SIMD2(0.094, 0.055), SIMD2(0.07, 0.055), SIMD2(0.07, 0.03), SIMD2(0, 0.03)], tyre, r: 0.01)
        }
        // Containers
        let paint = [orange, teal, yellow, blue, red, yellow, teal, orange, blue]
        var n = 0
        for (i, x) in [Float(-0.17), 0.055, 0.28].enumerated() { for y in [Float(-0.092), 0.092] { for z in 0..<(i == 1 || (i == 0 && y < 0) ? 2 : 1) {
            let k = paint[n % paint.count], c = V(x, y, 0.345 + Float(z) * 0.148); n += 1
            m.box(c, V(0.105, 0.086, 0.07), k, r: 0.012)
            for q in [Float(-0.07), 0, 0.07] { m.box(c + V(q, 0, 0), V(0.012, 0.093, 0.06), Kit.tone(k, 0.82), r: 0.006) }
        } } }
        m.rod(V(0.58, 0, 0.3), V(0.56, 0, 0.66), 0.02, 0.014, yellow); light(m, V(0.57, 0, 0.67), 0.038, way: V(1, 0, 0.3), reach: 0.8)
        light(m, V(-0.4, 0, 0.64), 0.032, way: V(0, 0, 1), reach: 0.5)
        wave(m, 0.77, 0.21, 1.15); wake(m, -0.77, 0.13)
    }

    // MARK: On rails

    /// Frame, buffers and hooks: the same for the engine and its waggons, whose hooks meet half way.
    private static func frame(_ m: Model, _ k: Mat) {
        m.box(V(0, 0, 0.185), V(0.42, 0.13, 0.03), tyre, r: 0.015)
        for d in sides {
            m.box(V(d * 0.415, 0, 0.19), V(0.022, 0.205, 0.045), k, r: 0.014); m.rod(V(d * 0.42, 0, 0.165), V(d * 0.49, 0, 0.165), 0.018, nil, Kit.iron)
            for s in sides { m.rod(V(d * 0.43, s * 0.135, 0.19), V(d * 0.455, s * 0.135, 0.19), 0.022, nil, Kit.iron); m.ball(V(d * 0.456, s * 0.135, 0.19), V(0.014, 0.044, 0.044), Kit.gold) }
        }
    }
    private static func iron(_ m: Model, _ x: Float, _ r: Float, _ k: Mat) {
        for s in sides { wheel(m, V(x, s * 0.185, r), r, s) {
            m.lathe(.zero, [SIMD2(0, -0.02), SIMD2(r - 0.01, -0.02), SIMD2(r - 0.01, 0.01), SIMD2(0, 0.01)], tyre, r: 0.01); m.ring(V(0, 0, 0.014), r - 0.018, 0.015, k)
            for q in 0..<6 { let a = Float(q) * .pi / 3; m.rod(V(0, 0, 0.016), V(cos(a) * (r - 0.02), sin(a) * (r - 0.02), 0.016), 0.011, nil, k) }
            m.ball(V(0, 0, 0.022), V(0.032, 0.032, 0.02), Kit.gold)
        } }
    }

    static func train(_ m: Model) {
        frame(m, red); iron(m, -0.27, 0.135, red); iron(m, 0.015, 0.135, red); iron(m, 0.28, 0.095, red)
        for s in sides { m.rod(V(-0.27, s * 0.222, 0.1), V(0.015, s * 0.222, 0.1), 0.017, nil, Modern.steel); m.box(V(0.13, s * 0.17, 0.262), V(0.27, 0.04, 0.014), Kit.gold, r: 0.01); m.rod(V(0.2, s * 0.19, 0.17), V(0.32, s * 0.19, 0.17), 0.038, nil, green) }
        // Boiler, with a dark round door in front
        m.put(V(-0.15, 0, 0.395), y: 90) {
            m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.15, 0), SIMD2(0.15, 0.48), SIMD2(0, 0.48)], green, r: 0.012)
            for z in [Float(0.08), 0.25, 0.42] { m.ring(V(0, 0, z), 0.156, 0.014, Kit.gold) }
            m.lathe(V(0, 0, 0.47), [SIMD2(0, 0), SIMD2(0.145, 0), SIMD2(0.145, 0.06), SIMD2(0.1, 0.09), SIMD2(0, 0.1)], tyre, r: 0.012); m.ring(V(0, 0, 0.55), 0.125, 0.016, Kit.gold)
        }
        light(m, V(0.425, 0, 0.41), 0.056); m.put(V(0.42, 0, 0.41), y: 90) { m.ring(.zero, 0.06, 0.016, Kit.gold) }
        // Funnel and dome
        m.lathe(V(0.27, 0, 0.52), [SIMD2(0, 0), SIMD2(0.055, 0), SIMD2(0.055, 0.12), SIMD2(0.11, 0.24), SIMD2(0.11, 0.27), SIMD2(0.08, 0.27), SIMD2(0.05, 0.2), SIMD2(0, 0.2)], tyre, r: 0.012); m.ring(V(0.27, 0, 0.785), 0.1, 0.022, Kit.gold); m.ring(V(0.27, 0, 0.55), 0.06, 0.018, Kit.gold)
        m.ball(V(0.07, 0, 0.55), V(0.075, 0.075, 0.095), Kit.gold)
        // Cab
        m.box(V(-0.285, 0, 0.41), V(0.145, 0.205, 0.19), green, r: 0.025); m.box(V(-0.285, 0, 0.3), V(0.15, 0.21, 0.016), Kit.gold, r: 0.01)
        for s in sides { m.box(V(-0.285, s * 0.2, 0.47), V(0.085, 0.014, 0.075), Kit.gold, r: 0.012); m.box(V(-0.285, s * 0.208, 0.47), V(0.067, 0.014, 0.057), Kit.lamp, r: 0.012) }
        m.box(V(-0.43, 0, 0.46), V(0.008, 0.125, 0.09), Kit.gold, r: 0.007); m.box(V(-0.437, 0, 0.46), V(0.008, 0.105, 0.07), Kit.lamp, r: 0.007)
        m.lamps.append(Lamp(at: m.place(V(-0.285, 0.3, 0.45)), color: V(1.6, 1, 0.35), reach: 0.5))
        along(m, V(-0.285, 0, 0.59), arch(0.235, 0.025, 0.09), 0.185, white, r: 0.018)
    }

    static func waggon(_ m: Model) {
        frame(m, red); iron(m, -0.235, 0.105, red); iron(m, 0.235, 0.105, red)
        m.box(V(0, 0, 0.3), V(0.4, 0.185, 0.085), tyre, r: 0.01)
        for (k, z) in [Float(0.25), 0.325, 0.4].enumerated() { let q = Kit.tone(green, k == 1 ? 1.08 : 0.95); for s in sides { m.box(V(0, s * 0.192, z), V(0.41, 0.018, 0.035), q, r: 0.012); m.box(V(s * 0.398, 0, z), V(0.018, 0.2, 0.035), q, r: 0.012) } }
        for s in sides { m.box(V(0, s * 0.194, 0.442), V(0.42, 0.024, 0.015), Kit.gold, r: 0.01); m.box(V(s * 0.4, 0, 0.442), V(0.024, 0.21, 0.015), Kit.gold, r: 0.01); for x in [Float(-0.4), -0.135, 0.135, 0.4] { m.box(V(x, s * 0.205, 0.33), V(0.02, 0.014, 0.11), Kit.gold, r: 0.01) } }
        // Coal in front, crates behind
        m.ball(V(0.17, 0, 0.39), V(0.2, 0.165, 0.12), tyre)
        for _ in 0..<44 { let a = m.luck.any(0, 2 * .pi), q = m.luck.next().squareRoot(), h = 0.41 + 0.125 * (1 - q * q); m.put(V(0.17 + cos(a) * q * 0.175, sin(a) * q * 0.14, h), z: m.luck.any(0, 90), y: m.luck.any(0, 50)) { let w = m.luck.any(0.028, 0.045); m.box(.zero, V(w, w * 0.85, w * 0.8), Kit.tone(coal, m.luck.any(0.7, 1.35)), r: 0.012) } }
        crate(m, V(-0.205, 0.088, 0.385), 0.082, 4); crate(m, V(-0.25, -0.085, 0.385), 0.08, -5); crate(m, V(-0.215, 0.01, 0.56), 0.062, 16)
    }

    // MARK: In the air

    static func plane(_ m: Model) {
        m.put(V(-0.06, 0, 0.3)) {
            m.melt(0.05) { m.ball(V(0.2, 0, 0), V(0.34, 0.155, 0.155), white); m.rod(V(0.2, 0, 0), V(-0.55, 0, 0.06), 0.15, 0.05, white) }
            // A wing below, its tips turned up a little
            for s in sides {
                m.put(V(0.17, s * 0.08, -0.075), x: s * 5) {
                    m.box(V(0, s * 0.38, 0), V(0.155, 0.42, 0.026), teal, r: 0.025); m.box(V(-0.01, s * 0.56, 0.003), V(0.158, 0.045, 0.027), white, r: 0.02); m.ball(V(0, s * 0.79, 0), V(0.15, 0.045, 0.03), teal)
                    light(m, V(0.05, s * 0.825, 0.005), 0.032, way: V(0, s, 0), reach: 0.5)
                }
                m.box(V(-0.5, s * 0.17, 0.07), V(0.085, 0.16, 0.02), teal, r: 0.019)
                for x in [Float(-0.02), -0.14, -0.26] { m.ball(V(x, s * (0.118 + x * 0.1), 0.045 - x * 0.03), V(0.036, 0.02, 0.036), Kit.lamp) }
            }
            m.slab(.zero, [SIMD2(-0.38, 0.09), SIMD2(-0.6, 0.08), SIMD2(-0.66, 0.36), SIMD2(-0.55, 0.38)], 0.024, teal, r: 0.02); m.slab(.zero, [SIMD2(-0.545, 0.25), SIMD2(-0.645, 0.24), SIMD2(-0.655, 0.3), SIMD2(-0.56, 0.3)], 0.03, white, r: 0.008)
            m.ball(V(0.17, 0, 0.12), V(0.15, 0.105, 0.1), glass); m.put(V(0.17, 0, 0.12), y: 90) { m.ring(.zero, 0.1, 0.014, white) }
            // Nose and propeller
            m.put(V(0.47, 0, 0), y: 90) {
                m.lathe(.zero, [SIMD2(0, 0), SIMD2(0.13, 0), SIMD2(0.115, 0.07), SIMD2(0, 0.08)], yellow, r: 0.015); m.lathe(V(0, 0, 0.08), [SIMD2(0, 0), SIMD2(0.055, 0), SIMD2(0.04, 0.05), SIMD2(0, 0.085)], teal, r: 0.012)
                for k in 0..<3 { m.put(V(0, 0, 0.115), z: Float(k) * 120 + 25) { m.put(V(0.14, 0, 0), x: 22) { m.box(.zero, V(0.13, 0.036, 0.011), tyre, r: 0.01) }; m.put(V(0.255, 0, 0), x: 22) { m.box(.zero, V(0.035, 0.037, 0.013), yellow, r: 0.01) } } }
            }
        }
    }
}
