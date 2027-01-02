import Foundation
import simd

/// Pixels with their share of cover, colour already multiplied by it, upper left first.
struct Shot { var w: Int, h: Int, ax: Int, ay: Int, color: [UInt8], glow: [UInt8] }

/// Renders a model in the view of `Iso`: warm sun from the upper left, cool sky, light from the ground, a bright rim.
enum Light {
    static let point: Float = 45.254834
    static let right = V(0.70710678, -0.70710678, 0), up = V(-0.35355339, -0.35355339, 0.8660254), toEye = V(0.61237244, 0.61237244, 0.5)
    static let sun = simd_normalize(V(-0.3, 0.52, 0.86)), sunColor = V(2.5, 2.1, 1.5), rim = simd_normalize(V(0.5, -0.75, 0.55))
    static let scale = 3
    /// Every row, on half of the processor's cores: the Mac has other work too.
    static func rows(_ h: Int, _ work: (Int) -> Void) {
        let n = max(1, ProcessInfo.processInfo.activeProcessorCount / 2)
        DispatchQueue.concurrentPerform(iterations: n) { k in for y in stride(from: k, to: h, by: n) { work(y) } }
    }

    static func lit(_ c: V) -> V { V(pow(c.x, 2.2), pow(c.y, 2.2), pow(c.z, 2.2)) }
    static func sky(_ d: V) -> V { let u = max(0, d.z); return simd_mix(V(0.72, 0.66, 0.62), V(0.42, 0.58, 1.0), V(repeating: u.squareRoot())) * 0.72 }

    /// The colour of a place before light falls on it.
    static func paint(_ s: Solid, _ h: Solid.Hit, _ w: V, _ n: inout V) -> (V, Mat) {
        let part = s.parts[h.part], m = s.mats[Int(part.mat)], q = s.local(part, w) + V(Float(h.part % 97) * 3.1, 0, 0)
        var c = lit(m.color), bump: Float = 0
        func rough(_ f: Float, _ a: Float) { let e: Float = 0.01, b = noise(w * f); n = simd_normalize(n - V(noise((w + V(e, 0, 0)) * f) - b, noise((w + V(0, e, 0)) * f) - b, noise((w + V(0, 0, e)) * f) - b) / e * a) }
        switch m.stuff {
        case .stone: bump = (noise(w * 7) - 0.5) * 0.3 + (noise(w * 26) - 0.5) * 0.2; rough(22, 0.006)
        case .wood:
            let l = part.shape == .rod ? part.b - part.a : part.a, along = abs(l.x) > abs(l.y) ? (abs(l.x) > abs(l.z) ? 0 : 2) : (abs(l.y) > abs(l.z) ? 1 : 2)
            var g = q * 24; g[along] = q[along] * 2.2
            bump = (noise(g) - 0.5) * 0.55 + (noise(q * 5) - 0.5) * 0.2
        case .cloth: bump = (noise(w * 5) - 0.5) * 0.16 + (noise(w * 60) - 0.5) * 0.1
        case .straw: bump = (noise(V(q.x * 40, q.y * 40, q.z * 7)) - 0.5) * 0.6; rough(30, 0.006)
        case .leaf: bump = (noise(w * 9) - 0.5) * 0.45 + (noise(w * 30) - 0.5) * 0.25; rough(18, 0.012)
        case .earth: bump = (noise(w * 4) - 0.5) * 0.35 + (noise(w * 22) - 0.5) * 0.25; rough(20, 0.006)
        case .plaid:
            // Broad dark bands both ways, with a thin light thread between them
            let a = (q.x * 0.7 + q.y + q.z) * 6.5, b = (q.x * 0.7 + q.y - q.z) * 6.5
            for t in [a - floor(a), b - floor(b)] { if t < 0.45 { c *= 0.55 } else if t > 0.66, t < 0.8 { c = simd_mix(c, V(0.95, 0.72, 0.2), V(repeating: 0.45)) } }
        case .fur: bump = (noise(V(q.x * 34, q.y * 34, q.z * 9)) - 0.5) * 0.7; rough(26, 0.008)
        default: bump = (noise(w * 8) - 0.5) * 0.08
        }
        c *= 1 + bump
        // Edges that stick out are worn lighter, hollows darker
        var k = 0
        let r: Float = 0.022, bend = min(1, max(-1, (s.distance(s.things[h.thing], w - n * r, &k) + r) / r * 2.4))
        if m.stuff != .glow, m.stuff != .gloss { c = bend > 0 ? simd_mix(c, m.stuff == .skin || m.stuff == .plaid ? c * 1.15 : c * 1.35 + 0.1, V(repeating: bend * 0.6)) : c * (1 + bend * 0.3) }
        return (c, m)
    }
    static func turned(_ n: V, _ u: Float, _ v: Float) -> V {
        let r = u.squareRoot(), a = v * 2 * .pi, t = simd_normalize(abs(n.z) < 0.9 ? simd_cross(n, V(0, 0, 1)) : simd_cross(n, V(1, 0, 0))), b = simd_cross(n, t)
        return simd_normalize(t * (r * cos(a)) + b * (r * sin(a)) + n * max(0, 1 - u).squareRoot())
    }
    /// The light at a place, by day and from lamps alone.
    static func shade(_ s: Solid, _ h: Solid.Hit, _ w: V, _ u: SIMD4<Float>) -> (V, V) {
        var n = s.normal(h, w)
        let flat = n, (c, m) = paint(s, h, w, &n)
        if m.stuff == .glow { return (c * 1.5, c * 2.2) }
        let o = w + flat * 0.006
        var day = V.zero, night = V.zero
        let l = simd_normalize(sun + (V(u.x, u.y, u.z) - 0.5) * 0.16), facing = (simd_dot(n, l) + 0.12) / 1.12
        if facing > 0, s.hit(o, l, from: 0.004, to: 9, any: true) == nil {
            day += c * sunColor * facing
            let half = simd_normalize(l + toEye), gloss = max(0, simd_dot(n, half))
            day += (m.stuff == .metal ? c * 3 + 0.3 : V(1, 0.95, 0.85)) * (pow(gloss, m.stuff == .metal ? 26 : 34) * m.shine * 2.2)
        }
        let d = turned(n, u.y, u.w)
        var open: Float = 1
        if let b = s.hit(o, d, from: 0.004, to: 3) {
            let k = lit(s.mats[Int(s.parts[b.part].mat)].color)
            let q = s.normal(b, o + d * b.t)
            day += c * k * (0.28 + 0.8 * max(0, simd_dot(q, sun))) * min(1, b.t * 3); open = min(1, b.t / 3)
        } else { day += c * (d.z > 0 ? sky(d) : V(0.42, 0.44, 0.2)) }
        let edge = pow(1 - min(1, max(0, simd_dot(n, toEye))), 2.6) * max(0, simd_dot(n, rim))
        day += (c * 0.6 + 0.25) * V(0.85, 1.0, 1.15) * edge * 1.5 * (0.3 + 0.7 * open)
        for lamp in s.lamps {
            let to = lamp.at + (V(u.z, u.w, u.x) - 0.5) * 0.08 - o, far = simd_length(to), t = to / far, f = simd_dot(n, t)
            if f > 0, far < lamp.reach, s.hit(o, t, from: 0.01, to: max(0.01, far - 0.16), any: true) == nil { let x = 1 - far / lamp.reach; night += c * lamp.color * f * x * x }
        }
        return (day, night)
    }
    static func byte(_ x: Float) -> UInt8 { let y = x < 0.7 ? x : 0.7 + 0.3 * (1 - exp(-(x - 0.7) / 0.3)); return UInt8(min(255, max(0, pow(max(0, y), 1 / 2.2) * 255 + 0.5))) }

    /// What other lands change in a picture: red is grass, green the plot, blue the shadow that only the plot throws. Nil if there is none of it.
    static func turf(_ m: Model, _ box: CGRect, grid: Int = 4) -> Shot? {
        guard m.mats.contains(where: { $0.isGreen || $0.isGround }) else { return nil }
        let bare = Model()
        bare.parts = m.parts; bare.points = m.points; bare.mats = m.mats; bare.things = m.things.filter { !m.mats[Int(m.parts[Int($0.first)].mat)].isGround }
        let s = Solid(m), b = Solid(bare); defer { s.free(); b.free() }
        let w = Int(box.width) * scale, h = Int(box.height) * scale, px = Float(scale), n = grid * grid
        var color = [UInt8](repeating: 0, count: w * h * 4)
        color.withUnsafeMutableBufferPointer { cb in
            nonisolated(unsafe) let cp = cb.baseAddress!
            rows(h) { y in
                for x in 0..<w {
                    let turn = SIMD4<Float>(hash(Int32(x), Int32(y), 1), hash(Int32(x), Int32(y), 2), hash(Int32(x), Int32(y), 3), hash(Int32(x), Int32(y), 4))
                    var c = V.zero
                    for i in 0..<n {
                        let f = Float(i)
                        var u = SIMD4<Float>(f * 0.8566749, f * 0.7338919, f * 0.6287067, f * 0.5385973) + turn; u -= floor(u)
                        let sx = (Float(x) + (Float(i % grid) + 0.5) / Float(grid)) / px + Float(box.minX), sy = Float(box.maxY) - (Float(y) + (Float(i / grid) + 0.5) / Float(grid)) / px
                        let o = (right * sx + up * sy) / point + toEye * 20
                        if let hit = s.hit(o, -toEye, from: 0, to: 40), (o - toEye * hit.t).z > -0.002 {
                            let mat = s.mats[Int(s.parts[hit.part].mat)]
                            c += V(mat.isGreen ? 1 : 0, mat.isGround ? 1 : 0, 0)
                            continue
                        }
                        let g = o - toEye * (o.z / toEye.z) + V(0, 0, 0.003), l = simd_normalize(sun + (V(u.x, u.y, u.z) - 0.5) * 0.3), d = turned(V(0, 0, 1), u.y, u.w)
                        func dark(_ s: Solid) -> Float { (s.hit(g, l, from: 0.002, to: 2.6, any: true).map { 0.44 * (1 - $0.t / 2.9) } ?? 0) + (s.hit(g, d, from: 0.002, to: 0.7, any: true).map { 0.4 * (1 - $0.t / 0.75) } ?? 0) }
                        let all = dark(s)
                        if all > 0 { c.z += max(0, all - dark(b)) }
                    }
                    for j in 0..<3 { cp[(y * w + x) * 4 + j] = UInt8(min(1, c[j] / Float(n)) * 255 + 0.5) }
                    cp[(y * w + x) * 4 + 3] = 255
                }
            }
        }
        return Shot(w: w, h: h, ax: Int(-box.minX) * scale, ay: Int(-box.minY) * scale, color: color, glow: [])
    }

    /// `box` in points round the zero point, as in `Picture`. `isTurned`: the app shows it mirrored too, so its shadow lies straight below it.
    static func render(_ m: Model, _ box: CGRect, grid: Int = 8, shadow: Float = 1, isTurned: Bool = false, scale: Int = Light.scale) -> Shot {
        let s = Solid(m); defer { s.free() }
        let w = Int(box.width) * scale, h = Int(box.height) * scale, px = Float(scale)
        var color = [UInt8](repeating: 0, count: w * h * 4), glow = color
        color.withUnsafeMutableBufferPointer { cb in glow.withUnsafeMutableBufferPointer { gb in
            nonisolated(unsafe) let cp = cb.baseAddress!, gp = gb.baseAddress!
            rows(h) { y in
                for x in 0..<w {
                    var day = V.zero, night = V.zero, solid: Float = 0, dark: Float = 0, lamp = V.zero
                    let n = grid * grid, turn = SIMD4<Float>(hash(Int32(x), Int32(y), 1), hash(Int32(x), Int32(y), 2), hash(Int32(x), Int32(y), 3), hash(Int32(x), Int32(y), 4))
                    for i in 0..<n {
                        // Evenly spread numbers, moved along for every pixel
                        let f = Float(i), sub = SIMD2((Float(i % grid) + 0.5) / Float(grid), (Float(i / grid) + 0.5) / Float(grid))
                        var u = SIMD4<Float>(f * 0.8566749, f * 0.7338919, f * 0.6287067, f * 0.5385973) + turn; u -= floor(u)
                        let sx = (Float(x) + sub.x) / px + Float(box.minX), sy = Float(box.maxY) - (Float(y) + sub.y) / px
                        let o = (right * sx + up * sy) / point + toEye * 20
                        if let hit = s.hit(o, -toEye, from: 0, to: 40) {
                            let p = o - toEye * hit.t
                            if p.z > -0.002 { let (a, b) = shade(s, hit, p, u); day += simd_min(a, V(repeating: 3)); night += b; solid += 1; continue }
                        }
                        // The ground takes only shadow, darkest where things touch it
                        let g = o - toEye * (o.z / toEye.z) + V(0, 0, 0.003), l = simd_normalize((isTurned ? V(0, 0, 1) : sun) + (V(u.x, u.y, u.z) - 0.5) * 0.3)
                        if let a = s.hit(g, l, from: 0.002, to: 2.6, any: true) { dark += 0.44 * (1 - a.t / 2.9) }
                        if let a = s.hit(g, turned(V(0, 0, 1), u.y, u.w), from: 0.002, to: 0.7, any: true) { dark += 0.4 * (1 - a.t / 0.75) }
                        for q in s.lamps { let to = q.at - g, far = simd_length(to); if far < q.reach, s.hit(g, to / far, from: 0.01, to: max(0.01, far - 0.16), any: true) == nil { let k = 1 - far / q.reach; lamp += q.color * V(0.2, 0.26, 0.09) * (k * k * to.z / far) } }
                    }
                    let c = Float(n), i = (y * w + x) * 4, a = solid / c, sh = min(0.8, dark / c * shadow), all = min(1, a + sh)
                    let k = solid > 0 ? day / solid : .zero, tint = V(0.05, 0.085, 0.16)
                    for j in 0..<3 { cp[i + j] = UInt8(min(all * 255, Float(byte(k[j])) * a + tint[j] * 255 * sh) + 0.5); gp[i + j] = byte((night[j] + lamp[j]) / c) }
                    cp[i + 3] = UInt8(all * 255 + 0.5); gp[i + 3] = 255
                }
            }
        } }
        return Shot(w: w, h: h, ax: Int(-box.minX) * scale, ay: Int(-box.minY) * scale, color: color, glow: glow)
    }
}
