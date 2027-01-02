import CoreGraphics
import Foundation
import KeepCore
import KeepView

/// The grass, the bank round the field and the forest floor of the vale, and its paths: soft patches on a coarse net, blades of grass pixel by pixel.
enum ValeGround {
    private typealias F3 = SIMD3<Float>
    private static func hash(_ x: Int32, _ y: Int32) -> Float {
        var v = UInt32(bitPattern: x &* 374761393 &+ y &* 668265263)
        v = (v ^ (v >> 13)) &* 1274126177
        return Float((v ^ (v >> 16)) & 0xFFFFFF) / 16777216
    }
    private static func noise(_ x: Float, _ y: Float) -> Float {
        let a = x.rounded(.down), b = y.rounded(.down), i = Int32(a), j = Int32(b), f = x - a, g = y - b, u = f * f * (3 - 2 * f), v = g * g * (3 - 2 * g)
        let p = hash(i, j), q = hash(i &+ 1, j), r = hash(i, j &+ 1), s = hash(i &+ 1, j &+ 1)
        return (p + (q - p) * u) * (1 - v) + (r + (s - r) * u) * v
    }
    private static func smooth(_ a: Float, _ b: Float, _ x: Float) -> Float { let t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t) }
    private static func bump(_ a: Float, _ b: Float, _ x: Float) -> Float { let t = (x - a) / (b - a); return t <= 0 || t >= 1 ? 0 : sin(t * .pi) }
    private static func rgb3(_ h: UInt32) -> F3 { F3(Float(h >> 16 & 255), Float(h >> 8 & 255), Float(h & 255)) / 255 }
    private static func blend(_ a: F3, _ b: F3, _ t: Float) -> F3 { a + (b - a) * t }

    /// Squares beyond the crest of the bank, less than 0 on the field, and the way out from it. `more`: squares by which the field is larger on every side.
    private static func edge(_ gx: Float, _ gy: Float, _ more: Float) -> (Float, F3) {
        let r: Float = 5, half: Float = 17.5 + more, x = abs(gx - 16) - half + r, y = abs(gy - 16) - half + r, a = max(x, 0), b = max(y, 0), l = (a * a + b * b).squareRoot()
        let wild = (noise(gx * 0.33 + 50, gy * 0.33 + 50) - 0.5) * 1.5 + (noise(gx * 1.1 + 90, gy * 1.1 + 90) - 0.5) * 0.35
        let out = l > 0.001 ? F3(a / l * (gx < 16 ? -1 : 1), b / l * (gy < 16 ? -1 : 1), 0) : (x > y ? F3(gx < 16 ? -1 : 1, 0, 0) : F3(0, gy < 16 ? -1 : 1, 0))
        return (l + min(0, max(x, y)) - r + wild, out)
    }

    static let side = 512
    /// Blades of grass that repeat without a seam, from about -1 to 1.
    private static func blades(_ scale: Double) -> [Float] {
        let n = Double(side), c = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
        c.setFillColor(gray: 0.5, alpha: 1); c.fill(CGRect(x: 0, y: 0, width: n, height: n)); c.setLineCap(.round)
        var d = Dice(4711)
        func f(_ a: Double, _ b: Double) -> Double { a + (b - a) * Double(d.below(1000)) / 1000 }
        for tone in [0.2, 0.84, 0.34, 0.72, 0.26, 0.92] {
            let path = CGMutablePath()
            for _ in 0..<1700 {
                let x = f(0, n), y = f(0, n), h = f(2.5, 6) * scale, lean = f(-2.2, 2.2) * scale
                for a in [0, -n] where a == 0 || x > n - 12 { for b in [0, -n] where b == 0 || y > n - 12 { path.move(to: CGPoint(x: x + a, y: y + b)); path.addLine(to: CGPoint(x: x + a + lean, y: y + b + h)) } }
            }
            c.addPath(path); c.setStrokeColor(gray: tone, alpha: 0.55); c.setLineWidth(1.15 * scale); c.strokePath()
        }
        let p = c.data!.assumingMemoryBound(to: UInt8.self)
        return (0..<side * side).map { (Float(p[$0]) - 128) / 100 }
    }
    private static func evening(_ c: F3) -> F3 { c * 0.44 + F3(0.034, 0.05, 0.134) }
    private static func image(_ w: Int, _ h: Int, _ row: @escaping @Sendable (Int, UnsafeMutablePointer<UInt8>) -> Void) -> CGImage {
        let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        nonisolated(unsafe) let p = c.data!.assumingMemoryBound(to: UInt8.self)
        DispatchQueue.concurrentPerform(iterations: h) { row($0, p + $0 * w * 4) }
        return c.makeImage()!
    }

    static func picture(_ box: CGRect, scale: Double, isNight: Bool, around: RGB, grown: Int = 0, turn: Turn = Turn()) -> CGImage {
        let more = Float(2 * grown), halfWide = Float(box.width) / 2, halfHigh = Float(box.height) / 2
        let w = Int((box.width * scale).rounded(.up)), h = Int((box.height * scale).rounded(.up)), cell: Float = 8, left = Float(box.minX), top = Float(box.maxY)
        let cols = Int(Float(box.width) / cell) + 2, rows = Int(Float(box.height) / cell) + 2
        // The coarse net: colour, distance to the crest, light on the outer slope, share of mown grass
        var net = [SIMD8<Float>](repeating: .zero, count: cols * rows)
        let far = F3(Float(around.x), Float(around.y), Float(around.z))
        net.withUnsafeMutableBufferPointer { b in
            nonisolated(unsafe) let n = b.baseAddress!
            DispatchQueue.concurrentPerform(iterations: rows) { j in
                for i in 0..<cols {
                    let x = left + Float(i) * cell, y = top - Float(j) * cell, a = x / 32, b = -y / 16, (gx, gy) = turn.back.point((a + b) / 2, (b - a) / 2), (d, way) = edge(gx, gy, more), out = turn.direction(way.x, way.y)
                    let big = noise(gx * 0.13 + 20, gy * 0.13 + 20) * 0.65 + noise(gx * 0.31 + 70, gy * 0.31 + 70) * 0.35, t = smooth(0.28, 0.74, big)
                    var c = blend(rgb3(0x74A635), rgb3(0x9DC84A), t)
                    c = c * (1 + (noise(gx * 0.8 + 30, gy * 0.8 + 30) - 0.5) * 0.1)
                    let inside = max(abs(gx - 16), abs(gy - 16)) + (noise(gx * 0.9 + 11, gy * 0.9 + 11) - 0.5) * 0.5, mown = 1 - smooth(12.9 + more, 13.5 + more, inside)
                    c = blend(c * 0.94, c * F3(1.05, 1.045, 1.0), mown)
                    // Warm light from the upper left over the whole field
                    c = c * (1.05 - 0.1 * smooth(-700, 800, x - (y + 512) * 0.6))
                    let leaves = smooth(0.5, 0.78, noise(gx * 0.45 + 130, gy * 0.45 + 130)), deep = noise(gx * 0.24 + 170, gy * 0.24 + 170)
                    var wood = blend(rgb3(0x4B7A2E), rgb3(0x648F38), deep); wood = blend(wood, rgb3(0x77703A), leaves * 0.5) * (1 - 0.2 * smooth(3, 10, d))
                    c = blend(c, wood, smooth(0.35, 1.3, d))
                    c = blend(c, far, smooth(0.78, 1, max(abs(x) / halfWide, abs(y + 510) / halfHigh)))
                    n[j * cols + i] = SIMD8(c.x, c.y, c.z, d, out.0 * -0.5 + out.1 * 0.866, mown, 0, 0)
                }
            }
        }
        let grass = blades(scale), steps = 1024
        // The bank across: how dark, how much bare earth, its two slopes
        let cross = (0..<steps).map { k -> SIMD4<Float> in let d = Float(k) / Float(steps) * 5 - 2; return SIMD4(1 - 0.4 * bump(0.55, 1.5, d) + 0.1 * bump(-0.55, 0.35, d), 0.8 * bump(0.18, 0.95, d), bump(-1.1, 0.05, d) * 0.15, bump(0.1, 1.1, d) * 0.27) }
        let square = (0..<256).map { k -> Float in max(-1, min(1, sin(Float(k) / 128 * .pi) * 3.2)) }
        let points = net, soil = rgb3(0x9A7442), px = 1 / Float(scale)
        return image(w, h) { j, to in
            points.withUnsafeBufferPointer { net in grass.withUnsafeBufferPointer { grass in cross.withUnsafeBufferPointer { cross in square.withUnsafeBufferPointer { square in
                let y = top - (Float(j) + 0.5) * px, v = (top - y) / cell, r = Int(v), fv = v - Float(r), b = -y / 16, line = (j & 511) * 512
                var last = -1, p = SIMD8<Float>.zero, q = p
                for i in 0..<w {
                    let u = (Float(i) + 0.5) * px / cell, k = Int(u)
                    if k != last { last = k; let o = r * cols + k; p = net[o] + (net[o + cols] - net[o]) * fv; q = net[o + 1] + (net[o + cols + 1] - net[o + 1]) * fv }
                    let m = p + (q - p) * (u - Float(k)), blade = grass[line + (i & 511)], d = m[3] + blade * 0.13, mown = m[5]
                    let s = cross[max(0, min(1023, Int((d + 2) * 204.8)))]
                    var light = 1 + blade * (0.125 - 0.045 * mown)
                    if mown > 0 { let a = (left + (Float(i) + 0.5) * px) / 32; light += 0.027 * mown * square[Int((a + b) * 64) & 255] * square[Int((b - a) * 64) & 255] }
                    light = light * s.x + (s.w - s.z) * m[4]
                    var c = F3(m[0], m[1], m[2])
                    c = (c + (soil - c) * s.y) * light
                    if isNight { c = evening(c) }
                    c = (c * 255).clamped(lowerBound: .zero, upperBound: F3(repeating: 255))
                    to[i * 4] = UInt8(c.x); to[i * 4 + 1] = UInt8(c.y); to[i * 4 + 2] = UInt8(c.z); to[i * 4 + 3] = 255
                }
            } } } }
        }
    }
    /// Where stones lie along the bank, the furthest first.
    static func stones(grown: Int = 0, turn view: Turn = Turn()) -> [(at: CGPoint, kind: Int, size: Double)] {
        var d = Dice(99), out: [(CGPoint, Int, Double)] = [], turn = 0.0
        while turn < 2 * .pi {
            var near = 8.0, away = 30.0 + 4 * Double(grown)
            for _ in 0..<14 { let m = (near + away) / 2; if edge(Float(16 + cos(turn) * m), Float(16 + sin(turn) * m), Float(2 * grown)).0 < 0.3 { near = m } else { away = m } }
            out.append((view.screen(16 + cos(turn) * near, 16 + sin(turn) * near), d.below(4), d.below(4) == 0 ? 1.2 : 0.55 + Double(d.below(35)) / 100))
            // Two or three close together, then a gap
            turn += d.below(5) < 3 ? 0.06 : 0.2 + Double(d.below(14)) / 100
        }
        return out.sorted { $0.0.y > $1.0.y }.map { (at: $0.0, kind: $0.1, size: $0.2) }
    }

    static func pathBox(_ grown: Int) -> CGRect { CGRect(x: -1030, y: -1030, width: 2060, height: 1036).insetBy(dx: -128 * Double(grown), dy: -64 * Double(grown)) }
    /// The rim, the earth and its lighter patches on the paths of each land.
    private static let trodden: [Land: (UInt32, UInt32, UInt32)] = [.vale: (0x80653A, 0xBF9660, 0xD2AC74), .shore: (0x9C8348, 0xD8BA7C, 0xEAD29C), .moor: (0x54402E, 0x84654A, 0x9E7C5C), .cliffs: (0x96683E, 0xC78C58, 0xDCA974), .fells: (0x7488A6, 0x8C8A94, 0xA5A0A4)]
    /// Points of the picture of the paths to one of the drawing. On more than four strips it has as many as on four: a larger field is seen from further away.
    static func pathScale(_ grown: Int) -> Double { min(1, pathBox(4).width / pathBox(grown).width) }
    /// Trodden earth along `path`, its edges eaten by the grass.
    static func paths(_ path: CGPath, _ land: Land, grown: Int = 0, isNight: Bool) -> CGImage {
        let pathBox = pathBox(grown), scale = pathScale(grown), px = 1 / Float(scale), w = Int(pathBox.width * scale), h = Int(pathBox.height * scale), mw = w / 2, mh = h / 2
        let c = CGContext(data: nil, width: mw, height: mh, bitsPerComponent: 8, bytesPerRow: mw, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
        c.scaleBy(x: 0.5 * scale, y: 0.5 * scale); c.translateBy(x: -pathBox.minX, y: -pathBox.minY); c.setLineCap(.round); c.setLineJoin(.round)
        // From wide and dark to narrow and light: how near the middle is
        for k in 1...9 { c.addPath(path); c.setStrokeColor(gray: Double(k) / 9, alpha: 1); c.setLineWidth(36 - Double(k) * 3.2); c.strokePath() }
        nonisolated(unsafe) let mask = c.data!.assumingMemoryBound(to: UInt8.self)
        let grass = blades(1), tone = trodden[land]!, rim = rgb3(tone.0), earth = rgb3(tone.1), warm = rgb3(tone.2)
        let made = image(w, h) { j, to in
            grass.withUnsafeBufferPointer { grass in
                let r = min(mh - 2, j / 2), fv = Float(j & 1) * 0.5
                for i in 0..<w {
                    let k = min(mw - 2, i / 2), o = r * mw + k
                    let a = Float(mask[o]), b = Float(mask[o + 1]), e = Float(mask[o + mw]), f = Float(mask[o + mw + 1])
                    if a + b + e + f == 0 { continue }
                    let fu = Float(i & 1) * 0.5, m = ((a + (b - a) * fu) * (1 - fv) + (e + (f - e) * fu) * fv) / 255, blade = grass[(j & 511) * 512 + (i & 511)]
                    let x = Float(i) * px, y = Float(j) * px, wild = noise(x / 21, y / 12) - 0.5, near = m + blade * 0.13 + wild * 0.34, alpha = smooth(0.24, 0.5, near) * 0.96
                    if alpha <= 0 { continue }
                    // A little sunk: the side towards the sun lies in shadow, the other catches light
                    let slope = ((b - a) * 0.8 + (e - a) * 1.2) / 255
                    var c = blend(rim, blend(earth, warm, smooth(0.35, 0.8, noise(x / 46 + 9, y / 24 + 9))), smooth(0.34, 0.72, near)) * (1 + blade * 0.05 + (noise(x / 4, y / 2.6) - 0.5) * 0.13 - slope * 0.55)
                    if isNight { c = evening(c) }
                    c = (c * alpha * 255).clamped(lowerBound: .zero, upperBound: F3(repeating: alpha * 255))
                    to[i * 4] = UInt8(c.x); to[i * 4 + 1] = UInt8(c.y); to[i * 4 + 2] = UInt8(c.z); to[i * 4 + 3] = UInt8(alpha * 255)
                }
            }
        }
        return made
    }
}
