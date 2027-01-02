import CoreGraphics
import Foundation
@_exported import KeepView

typealias RGB = SIMD3<Double>
func rgb(_ hex: UInt32) -> RGB { RGB(Double(hex >> 16 & 255), Double(hex >> 8 & 255), Double(hex & 255)) / 255 }

/// Draws simple shapes in the field's view, lit from the upper left. In the evening everything is darker and bluer.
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
    // MARK: Solids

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
    func post(_ x: Double, _ y: Double, _ z: Double, _ h: Double, _ width: Double, _ k: RGB) {
        line([p(x, y, z), p(x, y, z + h)], k * 0.8, width)
        line([CGPoint(x: p(x, y, z).x - width * 0.22, y: p(x, y, z).y), CGPoint(x: p(x, y, z + h).x - width * 0.22, y: p(x, y, z + h).y)], k * 1.15, width * 0.4)
    }
    func beam(_ a: (Double, Double, Double), _ b: (Double, Double, Double), _ width: Double, _ k: RGB) { line([p(a.0, a.1, a.2), p(b.0, b.1, b.2)], k * 0.85, width) }
}

/// A finished drawing and the place in it, from the lower left in shares, that belongs on the field.
struct Picture { let image: CGImage, size: CGSize, anchor: CGPoint }

extension Picture {
    /// Nothing to see: stands where a rendered picture is missing. ArtTests proves that none is.
    static var missing: Picture { draw(CGRect(x: -1, y: -1, width: 2, height: 2), scale: 0.5, isNight: false) { _ in } }
    static func pixels(_ box: CGRect, scale: Double) -> (width: Int, height: Int) { (max(1, Int((box.width * scale).rounded(.up))), max(1, Int((box.height * scale).rounded(.up)))) }
    /// `box` in points around the zero point, `scale` pixels to a point.
    static func draw(_ box: CGRect, scale: Double, isNight: Bool, _ work: (Pen) -> Void) -> Picture {
        let (w, h) = pixels(box, scale: scale)
        let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.scaleBy(x: scale, y: scale)
        c.translateBy(x: -box.minX, y: -box.minY)
        work(Pen(c, isNight: isNight))
        let size = CGSize(width: Double(w) / scale, height: Double(h) / scale)
        return Picture(image: c.makeImage()!, size: size, anchor: CGPoint(x: -box.minX / size.width, y: -box.minY / size.height))
    }
}
