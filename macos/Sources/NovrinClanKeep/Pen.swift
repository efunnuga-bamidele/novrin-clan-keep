import CoreGraphics
import Foundation

typealias RGB = SIMD3<Double>
func rgb(_ hex: UInt32) -> RGB { RGB(Double(hex >> 16 & 255), Double(hex >> 8 & 255), Double(hex & 255)) / 255 }

/// The field seen at an angle: x goes to the lower right, y to the lower left, z up. One square is 64 wide and 32 high; y of the result goes up.
enum Iso {
    static let half = 32.0, quarter = 16.0
    static func point(_ x: Double, _ y: Double, _ z: Double = 0) -> CGPoint { CGPoint(x: (x - y) * half, y: -(x + y) * quarter + z * half) }
    /// The place on the ground, in squares.
    static func ground(_ p: CGPoint) -> (x: Double, y: Double) { let a = p.x / half, b = -p.y / quarter; return ((a + b) / 2, (b - a) / 2) }
    /// Half the width of a circle on the ground; it is half as high.
    static func round(_ r: Double) -> Double { r * half * 2.0.squareRoot() }
}

/// Draws simple solid shapes in the field's view, lit from the upper left. In the evening everything is darker and bluer, and lamps glow.
final class Pen {
    let c: CGContext, isNight: Bool
    init(_ c: CGContext, isNight: Bool) { self.c = c; self.isNight = isNight; c.setLineJoin(.round); c.setLineCap(.round) }

    func color(_ k: RGB, _ alpha: Double = 1, lit: Bool = false) -> CGColor {
        var k = k
        if isNight, !lit { k = k * RGB(0.44, 0.48, 0.66) + RGB(0.015, 0.02, 0.05) }
        k.clamp(lowerBound: .zero, upperBound: .one)
        return CGColor(srgbRed: k.x, green: k.y, blue: k.z, alpha: alpha)
    }
    func p(_ x: Double, _ y: Double, _ z: Double = 0) -> CGPoint { Iso.point(x, y, z) }

    func fill(_ pts: [CGPoint], _ k: RGB, _ alpha: Double = 1, lit: Bool = false) {
        c.beginPath(); c.addLines(between: pts); c.closePath()
        let q = color(k, alpha, lit: lit)
        c.setFillColor(q)
        // A hair of the same colour closes the seams between faces
        if alpha == 1 { c.setStrokeColor(q); c.setLineWidth(0.6); c.drawPath(using: .fillStroke) } else { c.fillPath() }
    }
    func line(_ pts: [CGPoint], _ k: RGB, _ width: Double, _ alpha: Double = 1, lit: Bool = false) {
        c.beginPath(); c.addLines(between: pts)
        c.setStrokeColor(color(k, alpha, lit: lit)); c.setLineWidth(width); c.strokePath()
    }
    func oval(_ m: CGPoint, _ rx: Double, _ ry: Double, _ k: RGB, _ alpha: Double = 1, lit: Bool = false) {
        c.setFillColor(color(k, alpha, lit: lit)); c.fillEllipse(in: CGRect(x: m.x - rx, y: m.y - ry, width: rx * 2, height: ry * 2))
    }
    func ring(_ m: CGPoint, _ rx: Double, _ ry: Double, _ k: RGB, _ width: Double, _ alpha: Double = 1, lit: Bool = false) {
        c.setStrokeColor(color(k, alpha, lit: lit)); c.setLineWidth(width); c.strokeEllipse(in: CGRect(x: m.x - rx, y: m.y - ry, width: rx * 2, height: ry * 2))
    }
    /// Light around a lamp, only in the evening.
    func halo(_ m: CGPoint, _ r: Double, _ k: RGB = rgb(0xFFB347), _ alpha: Double = 0.5) {
        guard isNight, let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [color(k, alpha, lit: true), color(k, 0, lit: true)] as CFArray, locations: [0, 1]) else { return }
        c.drawRadialGradient(g, startCenter: m, startRadius: 0, endCenter: m, endRadius: r, options: [])
    }
    private func shaded(_ path: CGPath, _ k: RGB, from: Double, to: Double) {
        guard let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [color(k * 0.98), color(k * 1.1), color(k * 0.62)] as CFArray, locations: [0, 0.3, 1]) else { return }
        c.saveGState(); c.addPath(path); c.clip()
        c.drawLinearGradient(g, start: CGPoint(x: from, y: 0), end: CGPoint(x: to, y: 0), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        c.restoreGState()
    }

    // MARK: Solids

    func plate(_ x: Double, _ y: Double, _ w: Double, _ d: Double, _ k: RGB, _ alpha: Double = 1, z: Double = 0) { fill([p(x, y, z), p(x + w, y, z), p(x + w, y + d, z), p(x, y + d, z)], k, alpha) }
    /// A soft shadow to the lower right.
    func shadow(_ x: Double, _ y: Double, _ w: Double, _ d: Double, _ long: Double = 0.35) {
        let k = rgb(0x0A1420)
        for (n, a) in [(0.0, 0.1), (0.12, 0.09), (0.24, 0.07)] { plateRaw([p(x - n / 2, y - n / 2), p(x + w + long - n, y - n / 2), p(x + w + long + n / 3, y + d + n / 3), p(x - n / 2, y + d + n / 2)], k, a) }
    }
    private func plateRaw(_ pts: [CGPoint], _ k: RGB, _ a: Double) { c.beginPath(); c.addLines(between: pts); c.closePath(); c.setFillColor(color(k, a, lit: true)); c.fillPath() }

    func box(_ x: Double, _ y: Double, _ z: Double, _ w: Double, _ d: Double, _ h: Double, _ k: RGB, top: RGB? = nil) {
        let x1 = x + w, y1 = y + d, z1 = z + h
        fill([p(x, y1, z), p(x1, y1, z), p(x1, y1, z1), p(x, y1, z1)], k * 0.84)
        fill([p(x1, y, z), p(x1, y1, z), p(x1, y1, z1), p(x1, y, z1)], k * 0.62)
        fill([p(x, y, z1), p(x1, y, z1), p(x1, y1, z1), p(x, y1, z1)], (top ?? k) * 1.06)
        line([p(x, y1, z1), p(x1, y1, z1), p(x1, y, z1)], RGB(1, 1, 1), 0.8, 0.22)
    }
    /// Rows of stones on the two sides that are seen.
    func courses(_ x: Double, _ y: Double, _ z: Double, _ w: Double, _ d: Double, _ h: Double, _ rows: Int, _ k: RGB = rgb(0x2A2622)) {
        let x1 = x + w, y1 = y + d
        for r in 1..<max(2, rows) { let t = z + h * Double(r) / Double(rows); line([p(x, y1, t), p(x1, y1, t), p(x1, y, t)], k, 0.7, 0.28) }
        for r in 0..<rows {
            let a = z + h * Double(r) / Double(rows), b = z + h * Double(r + 1) / Double(rows)
            var u = r % 2 == 0 ? 0.35 : 0.65
            while u < w { line([p(x + u, y1, a), p(x + u, y1, b)], k, 0.7, 0.22); u += 0.62 }
            u = r % 2 == 0 ? 0.5 : 0.25
            while u < d { line([p(x1, y + u, a), p(x1, y + u, b)], k, 0.7, 0.22); u += 0.62 }
        }
    }
    /// A roof with four slopes and a ridge or a point.
    private func tiles(_ a: CGPoint, _ b: CGPoint, _ c1: CGPoint, _ d: CGPoint, _ k: RGB, rows: Int, columns: Int) {
        func mix(_ a: CGPoint, _ b: CGPoint, _ t: Double) -> CGPoint {
            CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
        }
        func point(_ u: Double, _ v: Double) -> CGPoint { mix(mix(a, b, u), mix(d, c1, u), v) }
        for row in 0..<rows {
            let v = Double(row) / Double(rows), next = Double(row + 1) / Double(rows)
            line([point(0, v), point(1, v)], k * 0.48, 1.25, 0.55)
            line([point(0, min(1, v + 0.035)), point(1, min(1, v + 0.035))], k * 1.4, 0.8, 0.55)
            for col in 0..<columns {
                let u = (Double(col) + (row % 2 == 0 ? 0.5 : 0)) / Double(columns)
                if u > 0 && u < 1 { line([point(u, v), point(u, next)], k * 0.48, 0.9, 0.48) }
            }
        }
    }
    func hip(_ x: Double, _ y: Double, _ z: Double, _ w: Double, _ d: Double, _ h: Double, _ k: RGB, ridge: Double = 0) {
        let x1 = x + w, y1 = y + d, my = y + d / 2, mx = x + w / 2, a = p(mx - ridge, my, z + h), b = p(mx + ridge, my, z + h)
        fill([p(x, y, z), p(x1, y, z), b, a], k * 0.98)
        fill([p(x, y, z), p(x, y1, z), a], k * 1.08)
        fill([p(x, y1, z), p(x1, y1, z), b, a], k * 0.9)
        fill([p(x1, y, z), p(x1, y1, z), b], k * 0.66)
        if w >= 1 {
            tiles(p(x, y1, z), p(x1, y1, z), b, a, k, rows: 5, columns: max(3, Int(w * 3)))
            tiles(p(x1, y1, z), p(x1, y, z), b, b, k * 0.74, rows: 4, columns: 4)
        }
        line([p(x, y1, z), a, b, p(x1, y1, z)], RGB(1, 1, 1), 0.8, 0.2)
    }
    /// A roof with two slopes, its ridge along x.
    func gable(_ x: Double, _ y: Double, _ z: Double, _ w: Double, _ d: Double, _ h: Double, _ k: RGB, end: RGB, over: Double = 0.12, isCloth: Bool = false) {
        let x0 = x - over, x1 = x + w + over, my = y + d / 2, y0 = y - over, y1 = y + d + over, drop = h * over / (d / 2)
        fill([p(x + w, y, z), p(x + w, y + d, z), p(x + w, my, z + h)], end * 0.62)
        fill([p(x0, y0, z - drop), p(x1, y0, z - drop), p(x1, my, z + h), p(x0, my, z + h)], k * 0.75)
        fill([p(x0, y1, z - drop), p(x1, y1, z - drop), p(x1, my, z + h), p(x0, my, z + h)], k * 0.98)
        if isCloth {
            // Soft folds from the ridge to the pegs
            for f in [0.3, 0.68] { line([p(x0 + (x1 - x0) * f, my, z + h), p(x0 + (x1 - x0) * (f + 0.05), y1, z - drop)], k * 0.84, 1.4, 0.7) }
        } else {
            tiles(p(x0, y1, z - drop), p(x1, y1, z - drop), p(x1, my, z + h),
                  p(x0, my, z + h), k, rows: 4, columns: max(3, Int(w * 3)))
        }
        line([p(x0, my, z + h), p(x1, my, z + h), p(x1, y1, z - drop)], RGB(1, 1, 1), 1, 0.25)
        line([p(x1, my, z + h), p(x1, y0, z - drop)], k * 0.5, 1.4, 0.8)
    }
    func drum(_ x: Double, _ y: Double, _ z: Double, _ r: Double, _ h: Double, _ k: RGB, top: RGB? = nil) {
        let m = p(x, y, z), rx = Iso.round(r), ry = rx / 2, up = h * Iso.half
        let path = CGMutablePath()
        path.addArc(center: .zero, radius: 1, startAngle: .pi, endAngle: 2 * .pi, clockwise: false, transform: CGAffineTransform(translationX: m.x, y: m.y).scaledBy(x: rx, y: ry))
        path.addLine(to: CGPoint(x: m.x + rx, y: m.y + up)); path.addLine(to: CGPoint(x: m.x - rx, y: m.y + up)); path.closeSubpath()
        shaded(path, k * 0.9, from: m.x - rx, to: m.x + rx)
        oval(CGPoint(x: m.x, y: m.y + up), rx, ry, (top ?? k) * 1.06)
        ring(CGPoint(x: m.x, y: m.y + up), rx, ry, RGB(1, 1, 1), 0.8, 0.18)
    }
    func cone(_ x: Double, _ y: Double, _ z: Double, _ r: Double, _ h: Double, _ k: RGB) {
        let m = p(x, y, z), rx = Iso.round(r), ry = rx / 2, path = CGMutablePath()
        path.addArc(center: .zero, radius: 1, startAngle: .pi, endAngle: 2 * .pi, clockwise: false, transform: CGAffineTransform(translationX: m.x, y: m.y).scaledBy(x: rx, y: ry))
        path.addLine(to: CGPoint(x: m.x, y: m.y + h * Iso.half)); path.closeSubpath()
        shaded(path, k, from: m.x - rx, to: m.x + rx)
    }
    func dome(_ x: Double, _ y: Double, _ z: Double, _ r: Double, _ h: Double, _ k: RGB) {
        let m = p(x, y, z), rx = Iso.round(r), ry = rx / 2, up = h * Iso.half, path = CGMutablePath()
        path.addArc(center: .zero, radius: 1, startAngle: .pi, endAngle: 2 * .pi, clockwise: false, transform: CGAffineTransform(translationX: m.x, y: m.y).scaledBy(x: rx, y: ry))
        path.addCurve(to: CGPoint(x: m.x, y: m.y + up), control1: CGPoint(x: m.x + rx, y: m.y + up * 0.62), control2: CGPoint(x: m.x + rx * 0.55, y: m.y + up))
        path.addCurve(to: CGPoint(x: m.x - rx, y: m.y), control1: CGPoint(x: m.x - rx * 0.55, y: m.y + up), control2: CGPoint(x: m.x - rx, y: m.y + up * 0.62))
        path.closeSubpath()
        shaded(path, k, from: m.x - rx, to: m.x + rx)
    }
    func post(_ x: Double, _ y: Double, _ z: Double, _ h: Double, _ width: Double, _ k: RGB) {
        line([p(x, y, z), p(x, y, z + h)], k * 0.8, width)
        line([CGPoint(x: p(x, y, z).x - width * 0.22, y: p(x, y, z).y), CGPoint(x: p(x, y, z + h).x - width * 0.22, y: p(x, y, z + h).y)], k * 1.15, width * 0.4)
    }
    func beam(_ a: (Double, Double, Double), _ b: (Double, Double, Double), _ width: Double, _ k: RGB) { line([p(a.0, a.1, a.2), p(b.0, b.1, b.2)], k * 0.85, width) }

    /// A window or door in the left (y) or right (x) side. Lit in the evening.
    func pane(leftX x: Double, y: Double, z: Double, w: Double, h: Double, isDoor: Bool = false) { pane([p(x, y, z), p(x + w, y, z), p(x + w, y, z + h), p(x, y, z + h)], isDoor, 1) }
    func pane(rightX x: Double, y: Double, z: Double, w: Double, h: Double, isDoor: Bool = false) { pane([p(x, y, z), p(x, y + w, z), p(x, y + w, z + h), p(x, y, z + h)], isDoor, 0.8) }
    private func pane(_ q: [CGPoint], _ isDoor: Bool, _ shade: Double) {
        if isDoor { fill(q, rgb(0x4A3020) * shade); line(q + [q[0]], rgb(0x2A1A10), 1, 0.8); return }
        let m = CGPoint(x: (q[0].x + q[2].x) / 2, y: (q[0].y + q[2].y) / 2)
        halo(m, 20)
        fill(q, isNight ? rgb(0xFFC65C) * (0.75 + shade / 4) : rgb(0x31404C) * shade, lit: true)
        line(q + [q[0]], rgb(0x3A2A1C), 1, 0.7)
    }
    /// A cloth on a pole.
    func flag(_ x: Double, _ y: Double, _ z: Double, _ h: Double, _ k: RGB, size: Double = 1) {
        post(x, y, z, h, 2, rgb(0x6A4A2C))
        let t = p(x, y, z + h), s = size * 13
        fill([t, CGPoint(x: t.x + s, y: t.y - s * 0.18), CGPoint(x: t.x + s * 0.72, y: t.y - s * 0.42), CGPoint(x: t.x + s, y: t.y - s * 0.7), CGPoint(x: t.x, y: t.y - s * 0.62)], k)
    }
}

/// A finished drawing and the place in it, from the lower left in shares, that belongs on the field.
struct Picture { let image: CGImage, size: CGSize, anchor: CGPoint }

extension Picture {
    /// `box` in points around the zero point, `scale` pixels to a point.
    static func draw(_ box: CGRect, scale: Double, isNight: Bool, _ work: (Pen) -> Void) -> Picture {
        let w = max(1, Int((box.width * scale).rounded(.up))), h = max(1, Int((box.height * scale).rounded(.up)))
        let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.scaleBy(x: scale, y: scale)
        c.translateBy(x: -box.minX, y: -box.minY)
        work(Pen(c, isNight: isNight))
        let size = CGSize(width: Double(w) / scale, height: Double(h) / scale)
        return Picture(image: c.makeImage()!, size: size, anchor: CGPoint(x: -box.minX / size.width, y: -box.minY / size.height))
    }
}
