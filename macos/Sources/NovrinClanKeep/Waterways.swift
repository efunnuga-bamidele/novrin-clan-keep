import CoreGraphics
import Foundation
import KeepCore
import KeepView
import simd

/// Water, roads and rails, one picture for each square. Its shape follows the eight squares around it, so that rivers wind and roads join.
enum Waterways {
    private typealias F3 = SIMD3<Float>
    private static func rgb(_ h: UInt32) -> F3 { F3(Float(h >> 16 & 255), Float(h >> 8 & 255), Float(h & 255)) / 255 }
    private static func blend(_ a: F3, _ b: F3, _ t: Float) -> F3 { a + (b - a) * min(1, max(0, t)) }
    private static func smooth(_ a: Float, _ b: Float, _ x: Float) -> Float { let t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t) }
    /// The pattern repeats after this many squares, so that few pictures serve a long river.
    static let period = 4
    private static func hash(_ x: Int, _ y: Int, _ n: Int) -> Float {
        let a = UInt32(truncatingIfNeeded: ((x % n) + n) % n), b = UInt32(truncatingIfNeeded: ((y % n) + n) % n)
        var v = a &* 374761393 &+ b &* 668265263 &+ UInt32(truncatingIfNeeded: n) &* 974711
        v = (v ^ (v >> 13)) &* 1274126177
        return Float((v ^ (v >> 16)) & 0xFFFFFF) / 16777216
    }
    /// `fine`: knots in a square.
    private static func noise(_ x: Float, _ y: Float, _ fine: Int) -> Float {
        let n = period * fine, p = x * Float(fine), q = y * Float(fine), a = p.rounded(.down), b = q.rounded(.down), f = p - a, g = q - b, u = f * f * (3 - 2 * f), v = g * g * (3 - 2 * g), i = Int(a), j = Int(b)
        let top = hash(i, j, n) * (1 - u) + hash(i + 1, j, n) * u, low = hash(i, j + 1, n) * (1 - u) + hash(i + 1, j + 1, n) * u
        return top * (1 - v) + low * v
    }

    /// The eight around it: bit n for (dx, dy) in rows, without the middle.
    static let around = Turn.around
    static func mask(_ s: Spot, _ isIt: (Spot) -> Bool) -> Int { around.enumerated().reduce(0) { isIt(Spot(s.x + $1.element.0, s.y + $1.element.1)) ? $0 | 1 << $1.offset : $0 } }

    /// How deep a place lies inside the squares of its kind: 0 at their edge, about half a square in the middle. Corners are round, outside and inside.
    private static func depth(_ x: Float, _ y: Float, _ m: Int) -> Float {
        func has(_ n: Int) -> Bool { m & 1 << n != 0 }
        let left = has(3) ? 9 : x, right = has(4) ? 9 : 1 - x, up = has(1) ? 9 : y, down = has(6) ? 9 : 1 - y, r: Float = 0.5
        func corner(_ a: Float, _ b: Float) -> Float { a < r && b < r ? r - ((r - a) * (r - a) + (r - b) * (r - b)).squareRoot() : min(a, b) }
        var d = min(min(corner(left, up), corner(right, up)), min(corner(left, down), corner(right, down)))
        for (n, a, b, one, two) in [(0, x, y, 1, 3), (2, 1 - x, y, 1, 4), (5, x, 1 - y, 6, 3), (7, 1 - x, 1 - y, 6, 4)] where !has(n) && has(one) && has(two) { d = min(d, (a * a + b * b).squareRoot()) }
        return d
    }

    struct Key: Hashable, Sendable {
        let ground: Ground, mask: Int, x: Int, y: Int, land: Land, tier: Int, isNight: Bool
        init(_ g: Ground, _ s: Spot, mask: Int, land: Land, tier: Int, isNight: Bool) {
            ground = g; self.mask = mask; self.land = land; self.tier = tier; self.isNight = isNight
            x = ((s.x % period) + period) % period; y = ((s.y % period) + period) % period
        }
        var name: String { "ground \(ground.rawValue) \(mask) \(x) \(y) \(tier)" }
    }
    /// Finer than the rendered buildings beside it nobody sees it.
    static let sharpest = 3.0
    /// A bridge is drawn as the water below it; the bridge itself is a model.
    static func picture(_ k: Key, scale: Double) -> Picture {
        // A little more than the square, so that no line shows between two of them
        let box = CGRect(x: -33, y: -33, width: 66, height: 34), w = Int((box.width * scale).rounded()), h = Int((box.height * scale).rounded())
        var px = [UInt8](repeating: 0, count: w * h * 4)
        for j in 0..<h { for i in 0..<w {
            let p = CGPoint(x: box.minX + (Double(i) + 0.5) / scale, y: box.maxY - (Double(j) + 0.5) / scale), g = Iso.ground(p), over = 0.02
            guard g.x > -over, g.y > -over, g.x < 1 + over, g.y < 1 + over else { continue }
            let x = Float(min(0.9999, max(0, g.x))), y = Float(min(0.9999, max(0, g.y)))
            var (c, a) = k.ground.isWater ? water(x, y, k) : k.ground == .rail ? rail(x, y, k) : road(x, y, k)
            if k.isNight { c = blend(c, F3(0.06, 0.09, 0.24), 0.56) }
            a = min(1, max(0, a))
            let n = (j * w + i) * 4
            for q in 0..<3 { px[n + q] = UInt8(min(1, max(0, c[q])) * a * 255 + 0.5) }
            px[n + 3] = UInt8(a * 255 + 0.5)
        } }
        let image = px.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.makeImage()! }
        return Picture(image: image, size: box.size, anchor: CGPoint(x: -box.minX / box.width, y: -box.minY / box.height))
    }

    private static func water(_ x: Float, _ y: Float, _ k: Key) -> (F3, Float) {
        let u = Float(k.x) + x, v = Float(k.y) + y
        let wild = (noise(u, v, 2) - 0.5) * 0.16 + (noise(u, v, 7) - 0.5) * 0.05
        let d = depth(x, y, k.mask) + wild
        // From the grass down: worn grass, wet earth, shallow water with foam, deep water
        let soil = blend(rgb(0x7A5C36), rgb(0x5B4329), noise(u, v, 9)), sand = rgb(k.land == .shore ? 0xE6CF98 : 0xB99B63)
        let shallow = rgb(0x6CC9C4), deep = rgb(k.land == .moor ? 0x3E6E7E : 0x2B87A8)
        // The far bank is seen from the front and is darker; it throws a shadow on the water
        let far = min(k.mask & 2 != 0 ? 9 : y, k.mask & 8 != 0 ? 9 : x) + wild
        var c: F3, a: Float = 1
        if d < 0.15 { c = blend(blend(soil, sand, 0.35), soil, smooth(0.05, 0.15, d) * 0.6); a = smooth(0.0, 0.07, d) } else {
            c = blend(blend(sand, shallow, smooth(0.15, 0.2, d)), deep, smooth(0.2, 0.5, d))
            let wave = noise(u + 0.35 * sin(v * 1.5707964), v, 5) * 0.6 + noise(u, v, 11) * 0.4
            c += F3(repeating: (wave - 0.5) * 0.09)
            if wave > 0.73 { c = blend(c, F3(0.93, 1, 1), (wave - 0.73) * 3.2) }
            // Foam along the bank
            c = blend(c, F3(0.95, 1, 0.98), (1 - smooth(0.0, 0.025, abs(d - 0.185))) * 0.65)
            c *= 1 - 0.34 * (1 - smooth(0.12, 0.34, far))
        }
        if far < 0.16, d < 0.15 { c *= 0.72 }
        return (c, a)
    }

    private static func road(_ x: Float, _ y: Float, _ k: Key) -> (F3, Float) {
        let u = Float(k.x) + x, v = Float(k.y) + y, tier = k.tier
        let wild = ((noise(u, v, 3) - 0.5) * 0.14 + (noise(u, v, 8) - 0.5) * 0.06) * (tier == 0 ? 1 : tier == 1 ? 0.45 : 0)
        let d = depth(x, y, k.mask) + wild, grain = noise(u, v, 12)
        func has(_ n: Int) -> Bool { k.mask & 1 << n != 0 }
        switch tier {
        case 0:
            // Trodden earth with two ruts
            var c = blend(rgb(0xC39B62), rgb(0xA67F4C), grain * 0.7 + noise(u, v, 2) * 0.5)
            let isAlong = (has(3) || has(4)) && !(has(1) || has(6)), isDown = (has(1) || has(6)) && !(has(3) || has(4)), t = isAlong ? y : x
            if isAlong || isDown { let r = min(abs(t - 0.34), abs(t - 0.66)); c *= 1 - 0.16 * (1 - smooth(0.03, 0.09, r + wild * 0.3)) }
            return (c * (0.84 + 0.16 * smooth(0.06, 0.2, d)), smooth(0.04, 0.14, d))
        case 1:
            // Cobbles in rows, each a little different, with a kerb
            let rows: Float = 6, q = (v * rows).rounded(.down), uu = u * rows + (Int(q) % 2 == 0 ? 0.5 : 0), p = uu.rounded(.down), fx = abs(uu - p - 0.5), fy = abs(v * rows - q - 0.5)
            let tone = hash(Int(p), Int(q), period * 6), gap = smooth(0.33, 0.47, max(fx, fy))
            var c = blend(blend(rgb(0xB9B2A3), rgb(0x8F897D), tone), rgb(0x5E574B), gap)
            if d < 0.13 { c = blend(rgb(0xD3CBB8), rgb(0x9A917F), smooth(0.1, 0.13, d)) }
            return (c, smooth(0.03, 0.06, d))
        default:
            // Asphalt, pavement and a white line
            var c = blend(rgb(0x565B63), rgb(0x484D55), grain)
            let joins = [1, 3, 4, 6].count(where: has)
            if joins <= 2 {
                if has(3) || has(4), !has(1), !has(6), abs(y - 0.5) < 0.028, abs(x - 0.5) < 0.24 { c = rgb(0xF3EFE2) }
                if has(1) || has(6), !has(3), !has(4), abs(x - 0.5) < 0.028, abs(y - 0.5) < 0.24 { c = rgb(0xF3EFE2) }
            }
            if d < 0.17 { c = blend(rgb(0xC9C5BA), rgb(0xB3AFA4), grain); if d > 0.145 { c *= 0.72 } }
            return (c, smooth(0.02, 0.04, d))
        }
    }

    private static func rail(_ x: Float, _ y: Float, _ k: Key) -> (F3, Float) {
        let u = Float(k.x) + x, v = Float(k.y) + y, grain = noise(u, v, 12)
        func has(_ n: Int) -> Bool { k.mask & 1 << n != 0 }
        let d = depth(x, y, k.mask) + (noise(u, v, 4) - 0.5) * 0.08
        var c = blend(rgb(0x9C948A), rgb(0x6F685F), grain * 1.3 - 0.15)
        /// Across the way and along it, in squares.
        func track(_ t: Float, _ s: Float) {
            let sleeper = abs((s * 5).truncatingRemainder(dividingBy: 1) - 0.5) < 0.2
            if abs(t) < 0.27, sleeper { c = blend(rgb(0x6B4A2E), rgb(0x553922), grain) }
            let r = abs(abs(t) - 0.17)
            if r < 0.035 { c = r < 0.016 ? rgb(0xE2E6EA) : rgb(0x6C747C) }
        }
        let along = has(3) || has(4), down = has(1) || has(6)
        if along, down, [1, 3, 4, 6].count(where: has) == 2 {
            // A bend round the corner between the two
            let cx: Float = has(4) ? 1 : 0, cy: Float = has(6) ? 1 : 0, r = ((x - cx) * (x - cx) + (y - cy) * (y - cy)).squareRoot()
            track(r - 0.5, atan2(abs(y - cy), abs(x - cx)) * 2 / .pi * 0.8)
        } else {
            if along || !down { track(y - 0.5, x) }
            if down { track(x - 0.5, y) }
        }
        return (c, smooth(0.08, 0.17, d))
    }
}

extension Turn {
    /// The square that is the furthest away of a footprint, as it is seen.
    func spot(_ s: Spot, size: Int = 1) -> Spot { let c = corner(s.x, s.y, size: size); return Spot(c.0, c.1) }
}
