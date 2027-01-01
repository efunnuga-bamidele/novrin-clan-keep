import CoreGraphics
import simd

func rgb(_ hex: UInt32) -> V { V(Float(hex >> 16 & 255), Float(hex >> 8 & 255), Float(hex & 255)) / 255 }

/// What the clans build with.
enum Kit {
    static let stone = Mat(color: rgb(0xC9B184), stuff: .stone), dark = Mat(color: rgb(0x94826A), stuff: .stone), mortar = Mat(color: rgb(0x6E6252), stuff: .stone, shine: 0)
    static let wood = Mat(color: rgb(0xA8683A), stuff: .wood), oak = Mat(color: rgb(0x74452A), stuff: .wood), pale = Mat(color: rgb(0xD29A5C), stuff: .wood)
    static let gold = Mat(color: rgb(0xF5B32E), stuff: .metal, shine: 0.5), iron = Mat(color: rgb(0x5D6672), stuff: .metal, shine: 0.35), honey = Mat(color: rgb(0xF2A51E), stuff: .straw, shine: 0.25)
    static let straw = Mat(color: rgb(0xE8B64C), stuff: .straw), rope = Mat(color: rgb(0xD9BC84), stuff: .cloth), grass = Mat(color: rgb(0x7FB53C), stuff: .leaf), blade = Mat(color: rgb(0x7FB53C), stuff: .leaf, isGreen: true), earth = Mat(color: rgb(0xB08A58), stuff: .earth, shine: 0)
    static let lamp = Mat(color: rgb(0xFFC14D), stuff: .glow), slate = Mat(color: rgb(0x2E78B8), stuff: .stone, shine: 0.3)
    static func cloth(_ isFoe: Bool) -> Mat { Mat(color: isFoe ? rgb(0xD8392F) : rgb(0x12AFA2), stuff: .cloth, shine: 0.1) }
    static func tone(_ m: Mat, _ f: Float) -> Mat { var m = m; m.color *= f; return m }

    /// Trodden earth with stones and grass at its edge, so that a building stands in the ground and not on it.
    static func yard(_ m: Model, _ n: Float, _ mat: Mat = earth) {
        var mat = mat; mat.isGround = true
        m.box(V(n / 2, n / 2, 0), V(n / 2 - 0.1, n / 2 - 0.1, 0.05), mat, r: 0.045, rough: 0.03)
        for i in 0..<Int(n * 13) {
            let side = i % 4, t = m.luck.any(0.12, n - 0.12), e = m.luck.any(0.1, 0.17), p = side == 0 ? V(t, e, 0.03) : side == 1 ? V(e, t, 0.03) : side == 2 ? V(t, n - e, 0.03) : V(n - e, t, 0.03)
            if i % 3 == 0 { let s = m.luck.any(0.05, 0.1); m.ball(p, V(s, s * 0.9, s * 0.75), tone(stone, m.luck.any(0.75, 1)), rough: 0.015) } else { tuft(m, p) }
        }
    }
    static func tuft(_ m: Model, _ p: V) { m.melt(0.02) { for _ in 0..<4 { let d = V(m.luck.any(-0.07, 0.07), m.luck.any(-0.07, 0.07), m.luck.any(0.08, 0.16)); m.rod(p + d * V(0.4, 0.4, 0), p + d, 0.026, 0.008, tone(blade, m.luck.any(0.8, 1.15))) } } }
    /// Cut stones in rows round a four-sided block that grows by `wide` up to its top.
    static func block(_ m: Model, _ c: V, _ half: Float, _ high: Float, rows: Int, across: Int, _ mat: Mat = stone, wide: Float = 0, out: Float = 0.03) {
        m.box(c + V(0, 0, high / 2), V(half * 0.96, half * 0.96, high / 2), mortar, r: 0.02, taper: wide)
        let h = high / Float(rows)
        for r in 0..<rows {
            let z = h * (Float(r) + 0.5), s = half * (1 + wide * (z - high / 2))
            for side in 0..<4 {
                m.put(c + V(0, 0, z), z: Float(side) * 90) {
                    var x = -s
                    let w = 2 * s / Float(across)
                    var left = r % 2 == 0 ? w : w * 0.5
                    while x < s - 0.01 {
                        left = min(left * m.luck.any(0.9, 1.12), s - x); if s - x - left < w * 0.3 { left = s - x }
                        m.box(V(x + left / 2, s - 0.03, 0), V(left / 2 - 0.007, 0.05 + m.luck.any(out * 0.3, out), h / 2 - 0.006), tone(mat, m.luck.any(0.84, 1.1)), r: 0.035, rough: 0.008)
                        x += left; left = w
                    }
                }
            }
        }
    }
    /// A pointed roof with rows of shingles, its lower edge turned up a little.
    static func spire(_ m: Model, _ c: V, _ r: Float, _ high: Float, rows: Int, _ mat: Mat) {
        m.lathe(c, [SIMD2(0, 0), SIMD2(r * 0.95, 0), SIMD2(0, high * 0.97)], tone(mat, 0.5))
        for i in 0..<rows {
            let f = (Float(i) + 0.2) / Float(rows), q = r * (1 - f), n = max(5, Int(q * 2 * .pi / 0.17)), lean = atan2(high, r) * 180 / .pi, long = high / Float(rows) * 0.78
            for k in 0..<n {
                m.put(c + V(0, 0, f * high), z: (Float(k) + (i % 2 == 0 ? 0 : 0.5)) * 360 / Float(n)) {
                    m.put(V(q * 1.0, 0, 0), y: lean - 90 - 5) { m.box(V(0.02, 0, long * 0.45), V(0.03, .pi * q / Float(n) * 1.04, long), tone(mat, m.luck.any(0.82, 1.16)), r: 0.025) }
                }
            }
        }
        m.ball(c + V(0, 0, high + 0.03), 0.075, gold); m.rod(c + V(0, 0, high), c + V(0, 0, high + 0.22), 0.03, 0.01, gold)
    }
    static func lantern(_ m: Model, _ p: V, _ s: Float = 1) {
        m.ball(p, V(0.06, 0.06, 0.075) * s, lamp); m.ring(p + V(0, 0, 0.07) * s, 0.045 * s, 0.018 * s, iron); m.ring(p - V(0, 0, 0.07) * s, 0.045 * s, 0.018 * s, iron)
        m.lamps.append(Lamp(at: p, color: V(3.4, 1.9, 0.6) * s, reach: 1.1 * s))
    }
}

/// One picture, by the name the app asks for: kind and tier, then `.foe` for the other clan's cloth.
struct Look {
    let name: String, size: Int, box: CGRect, model: () -> Model
    /// People: the app shows them mirrored too.
    var isTurned = false
    init(_ name: String, size: Int, box: CGRect, model: @escaping () -> Model) { self.name = name; self.size = size; self.box = box; self.model = model }
    /// A building on n squares along each side; `up`: points of room above its far corner.
    init(_ name: String, squares n: Int, up: Int, model: @escaping () -> Model) { self.init(name, size: n, box: CGRect(x: -n * 32 - 16, y: -n * 32 - 16, width: n * 64 + 72, height: n * 32 + 16 + up), model: model) }
}
