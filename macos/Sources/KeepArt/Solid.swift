import Foundation
import simd

typealias V = SIMD3<Float>
@inline(__always) func mix(_ a: Float, _ b: Float, _ t: Float) -> Float { a + (b - a) * t }
@inline(__always) func hash(_ x: Int32, _ y: Int32, _ z: Int32) -> Float {
    var v = UInt32(bitPattern: x &* 374761393 &+ y &* 668265263 &+ z &* 1442695041)
    v = (v ^ (v >> 13)) &* 1274126177
    return Float((v ^ (v >> 16)) & 0xFFFFFF) / Float(0x1000000)
}
func noise(_ p: V) -> Float {
    let f = floor(p), t = p - f, u = t * t * (3 - 2 * t), i = SIMD3<Int32>(f)
    func h(_ a: Int32, _ b: Int32, _ c: Int32) -> Float { hash(i.x &+ a, i.y &+ b, i.z &+ c) }
    let a = mix(mix(h(0, 0, 0), h(1, 0, 0), u.x), mix(h(0, 1, 0), h(1, 1, 0), u.x), u.y)
    let b = mix(mix(h(0, 0, 1), h(1, 0, 1), u.x), mix(h(0, 1, 1), h(1, 1, 1), u.x), u.y)
    return mix(a, b, u.z)
}

/// The same numbers every time.
struct Luck {
    var s: UInt64
    init(_ n: Int) { s = UInt64(n) &* 0x9E3779B97F4A7C15 &+ 77 }
    mutating func next() -> Float { s ^= s << 13; s ^= s >> 7; s ^= s << 17; return Float(s >> 40) / Float(1 << 24) }
    mutating func any(_ a: Float, _ b: Float) -> Float { a + (b - a) * next() }
}

enum Stuff: Int32 { case plain, stone, wood, cloth, straw, leaf, metal, skin, glow, earth, plaid, fur, gloss }
/// `isGreen`: grass, which takes the colour of each land. `isGround`: the plot, which ends softly in other lands.
struct Mat { var color: V, stuff: Stuff = .plain, shine: Float = 0.12, isGreen = false, isGround = false }

enum Shape: Int32 { case box, ball, rod, lathe, slab, ring }
struct Part {
    var shape: Shape, isCut = false, turn: simd_float3x3, at: V, scale: Float, a: V, b: V, r: Float, r2: Float, taper: Float, first: Int32 = 0, count: Int32 = 0, mat: Int32
}
/// Parts that melt into each other, or a single one.
struct Thing { var first: Int32, count: Int32, blend: Float, rough: Float, lo: V, hi: V }
struct Lamp { var at: V, color: V, reach: Float }

/// A model built from rounded solids, measured in squares; z is as long as x and y.
final class Model {
    var parts: [Part] = [], things: [Thing] = [], points: [SIMD2<Float>] = [], mats: [Mat] = [], lamps: [Lamp] = []
    var luck = Luck(1)
    private var turn = matrix_identity_float3x3, at = V.zero, scale: Float = 1, open = false

    /// Everything inside is moved, turned (degrees: round z, then y, then x) and made larger.
    func put(_ p: V, z: Float = 0, y: Float = 0, x: Float = 0, scale s: Float = 1, _ work: () -> Void) {
        let old = (turn, at, scale)
        at += turn * (p * scale)
        func q(_ d: Float, _ a: V) -> simd_float3x3 { simd_float3x3(simd_quatf(angle: d * .pi / 180, axis: a)) }
        turn = turn * q(z, V(0, 0, 1)) * q(y, V(0, 1, 0)) * q(x, V(1, 0, 0)); scale *= s
        work()
        (turn, at, scale) = old
    }
    /// Where a place lies in the whole model, for lamps.
    func place(_ p: V) -> V { at + turn * (p * scale) }
    func melt(_ blend: Float, rough: Float = 0, _ work: () -> Void) {
        let n = parts.count
        open = true; work(); open = false
        close(n, blend, rough)
    }
    private func close(_ n: Int, _ blend: Float, _ rough: Float) {
        var lo = V(repeating: 1e9), hi = V(repeating: -1e9)
        for p in parts[n...] where !p.isCut {
            var a = V.zero, b = V.zero
            switch p.shape {
            case .box, .ball: a = -p.a; b = p.a
            case .rod: a = simd_min(p.a - p.r, p.b - p.r2); b = simd_max(p.a + p.r, p.b + p.r2)
            case .ring: a = -V(p.r + p.r2, p.r + p.r2, p.r2); b = -a
            case .lathe, .slab:
                let q = points[Int(p.first)..<Int(p.first + p.count)], w = q.map { abs($0.x) }.max()! + p.r, l = q.map(\.y).min()! - p.r, h = q.map(\.y).max()! + p.r
                let d = p.shape == .lathe ? w : p.a.x
                a = V(-w, -d, l); b = V(w, d, h)
            }
            if p.taper != 0 { let s = max(1, 1 + p.taper * b.z, 1 + p.taper * a.z); a.x *= s; a.y *= s; b.x *= s; b.y *= s }
            for i in 0..<8 { let c = V(i & 1 == 0 ? a.x : b.x, i & 2 == 0 ? a.y : b.y, i & 4 == 0 ? a.z : b.z), w = p.turn * (c * p.scale) + p.at; lo = simd_min(lo, w); hi = simd_max(hi, w) }
        }
        let more = blend * 0.3 + rough + 0.004
        things.append(Thing(first: Int32(n), count: Int32(parts.count - n), blend: blend, rough: rough, lo: lo - more, hi: hi + more))
    }
    private func add(_ shape: Shape, _ p: V, _ m: Mat, a: V = .zero, b: V = .zero, r: Float = 0, r2: Float = 0, taper: Float = 0, cut: Bool = false, outline: [SIMD2<Float>] = [], rough: Float = 0) {
        let f = points.count
        points += outline; mats.append(m)
        parts.append(Part(shape: shape, isCut: cut, turn: turn, at: at + turn * (p * scale), scale: scale, a: a, b: b, r: r, r2: r2, taper: taper, first: Int32(f), count: Int32(outline.count), mat: Int32(mats.count - 1)))
        if !open { close(parts.count - 1, 0, rough) }
    }
    /// `half`: half of each side, with the rounding in it. `taper`: wider with the height.
    func box(_ p: V, _ half: V, _ m: Mat, r: Float = 0.03, taper: Float = 0, rough: Float = 0, cut: Bool = false) { add(.box, p, m, a: half, r: min(r, half.min() * 0.98), taper: taper, cut: cut, rough: rough) }
    func ball(_ p: V, _ half: V, _ m: Mat, rough: Float = 0, cut: Bool = false) { add(.ball, p, m, a: half, cut: cut, rough: rough) }
    func ball(_ p: V, _ r: Float, _ m: Mat, rough: Float = 0) { ball(p, V(repeating: r), m, rough: rough) }
    /// From a to b, with its own thickness at each end.
    func rod(_ a: V, _ b: V, _ r: Float, _ r2: Float? = nil, _ m: Mat) { add(.rod, .zero, m, a: a, b: b, r: r, r2: r2 ?? r) }
    /// An outline of radius and height, turned round z.
    func lathe(_ p: V, _ o: [SIMD2<Float>], _ m: Mat, r: Float = 0.02, rough: Float = 0, cut: Bool = false) { add(.lathe, p, m, r: r, cut: cut, outline: o, rough: rough) }
    /// An outline of x and z, as thick as `half` to both sides along y.
    func slab(_ p: V, _ o: [SIMD2<Float>], _ half: Float, _ m: Mat, r: Float = 0.015, cut: Bool = false) { add(.slab, p, m, a: V(half, 0, 0), r: min(r, half * 0.95), cut: cut, outline: o) }
    func ring(_ p: V, _ r: Float, _ thick: Float, _ m: Mat) { add(.ring, p, m, r: r, r2: thick) }
}

/// A model ready for rays.
struct Solid: @unchecked Sendable {
    struct Node { var lo: V, hi: V, left: Int32, right: Int32 }
    let parts: UnsafeMutablePointer<Part>, things: UnsafeMutablePointer<Thing>, points: UnsafeMutablePointer<SIMD2<Float>>, mats: [Mat], lamps: [Lamp]
    let nodes: UnsafeMutablePointer<Node>, isEmpty: Bool
    init(_ m: Model) {
        func copy<T>(_ a: [T]) -> UnsafeMutablePointer<T> { let p = UnsafeMutablePointer<T>.allocate(capacity: max(1, a.count)); p.initialize(from: a, count: a.count); return p }
        parts = copy(m.parts); things = copy(m.things); points = copy(m.points); mats = m.mats; lamps = m.lamps; isEmpty = m.things.isEmpty
        var n: [Node] = []
        let t = m.things
        func build(_ ids: [Int]) -> Int32 {
            var lo = V(repeating: 1e9), hi = -lo
            for i in ids { lo = simd_min(lo, t[i].lo); hi = simd_max(hi, t[i].hi) }
            let me = n.count
            n.append(Node(lo: lo, hi: hi, left: -1, right: Int32(ids.first ?? 0)))
            if ids.count > 1 {
                let e = hi - lo, k = e.x > e.y ? (e.x > e.z ? 0 : 2) : (e.y > e.z ? 1 : 2)
                let s = ids.sorted { let a = t[$0].lo[k] + t[$0].hi[k], b = t[$1].lo[k] + t[$1].hi[k]; return a == b ? $0 < $1 : a < b }
                let l = build(Array(s[..<(s.count / 2)])), r = build(Array(s[(s.count / 2)...]))
                n[me].left = l; n[me].right = r
            }
            return Int32(me)
        }
        _ = build(Array(t.indices))
        nodes = copy(n)
    }
    func free() { parts.deallocate(); things.deallocate(); points.deallocate(); nodes.deallocate() }

    private func outline(_ q: SIMD2<Float>, _ f: Int, _ n: Int) -> Float {
        var d = simd_length_squared(q - points[f]), s: Float = 1, j = n - 1
        for i in 0..<n {
            let a = points[f + i], b = points[f + j], e = b - a, w = q - a, c = w - e * min(1, max(0, simd_dot(w, e) / simd_length_squared(e)))
            d = min(d, simd_length_squared(c))
            let x = q.y >= a.y, y = q.y < b.y, z = e.x * w.y > e.y * w.x
            if (x && y && z) || (!x && !y && !z) { s = -s }
            j = i
        }
        return s * d.squareRoot()
    }
    @inline(__always) func local(_ p: Part, _ w: V) -> V { (p.turn.transpose * (w - p.at)) / p.scale }
    private func far(_ i: Int, _ w: V) -> Float {
        let p = parts[i]
        var q = local(p, w), ease: Float = 1
        if p.taper != 0 { let s = max(0.05, 1 + p.taper * q.z); q.x /= s; q.y /= s; ease = min(1, s) * 0.85 }
        var d: Float
        switch p.shape {
        case .box: let e = abs(q) - p.a + p.r; d = simd_length(simd_max(e, .zero)) + min(0, e.max()) - p.r
        case .ball: let k = simd_length(q / p.a), g = simd_length(q / (p.a * p.a)); d = g < 1e-5 ? -p.a.min() : k * (k - 1) / g
        case .rod:
            let ba = p.b - p.a, t = min(1, max(0, simd_dot(q - p.a, ba) / max(1e-9, simd_length_squared(ba))))
            d = simd_length(q - p.a - ba * t) - mix(p.r, p.r2, t); ease = 0.9
        case .lathe: d = outline(SIMD2(simd_length(SIMD2(q.x, q.y)), q.z), Int(p.first), Int(p.count)) - p.r
        case .slab: let a = outline(SIMD2(q.x, q.z), Int(p.first), Int(p.count)), b = abs(q.y) - p.a.x + p.r; d = min(max(a, b), 0) + simd_length(SIMD2(max(a, 0), max(b, 0))) - p.r
        case .ring: d = simd_length(SIMD2(simd_length(SIMD2(q.x, q.y)) - p.r, q.z)) - p.r2
        }
        return d * p.scale * ease
    }
    func distance(_ t: Thing, _ w: V, _ part: inout Int) -> Float {
        var d: Float = 1e9, best: Float = 1e9
        for i in Int(t.first)..<Int(t.first + t.count) {
            let e = far(i, w), k = max(1e-5, t.blend)
            if parts[i].isCut { let h = max(0, k - abs(d + e)) / k; d = max(d, -e) + h * h * k * 0.25; continue }
            if e < best { best = e; part = i }
            let h = max(0, k - abs(d - e)) / k
            d = min(d, e) - h * h * k * 0.25
        }
        if t.rough > 0, d < t.rough * 3 { d = (d + (noise(w * 9) - 0.5 + (noise(w * 23) - 0.5) * 0.4) * t.rough * 1.6) * 0.8 }
        return d
    }
    struct Hit { var t: Float, thing: Int, part: Int }
    func hit(_ o: V, _ dir: V, from: Float, to: Float, any: Bool = false) -> Hit? {
        if isEmpty { return nil }
        let inv = 1 / dir
        var best = to, found: Hit?
        func span(_ lo: V, _ hi: V) -> (Float, Float) { let a = (lo - o) * inv, b = (hi - o) * inv; return (max(from, simd_min(a, b).max()), min(best, simd_max(a, b).min())) }
        withUnsafeTemporaryAllocation(of: Int32.self, capacity: 64) { stack in
            var n = 1; stack[0] = 0
            while n > 0 {
                n -= 1
                let node = nodes[Int(stack[n])]
                let (a, b) = span(node.lo, node.hi)
                if a > b { continue }
                if node.left >= 0 {
                    let l = nodes[Int(node.left)], r = nodes[Int(node.right)], first = simd_dot(l.lo + l.hi, dir) < simd_dot(r.lo + r.hi, dir)
                    stack[n] = first ? node.right : node.left; stack[n + 1] = first ? node.left : node.right; n += 2
                    continue
                }
                let thing = things[Int(node.right)]
                var t = a, part = 0
                for _ in 0..<72 {
                    let d = distance(thing, o + dir * t, &part)
                    if d < 0.0015 { best = t; found = Hit(t: t, thing: Int(node.right), part: part); break }
                    t += d
                    if t > b { break }
                }
                if any, found != nil { return }
            }
        }
        return found
    }
    func normal(_ h: Hit, _ p: V, _ e: Float = 0.003) -> V {
        let t = things[h.thing]
        var k = 0, n = V.zero
        for d in [V(1, -1, -1), V(-1, -1, 1), V(-1, 1, -1), V(1, 1, 1)] { n += d * distance(t, p + d * e, &k) }
        let l = simd_length(n)
        return l > 1e-9 ? n / l : V(0, 0, 1)
    }
}
