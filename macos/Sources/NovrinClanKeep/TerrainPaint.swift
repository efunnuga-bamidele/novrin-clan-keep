import CoreGraphics
import Foundation

/// Multiscale pigment and relief for the ground, generated once per rendered landscape.
enum TerrainPaint {
    private static func hash(_ x: Int, _ y: Int, _ seed: Int) -> Double {
        var v = UInt32(truncatingIfNeeded: x &* 374761393 &+ y &* 668265263 &+ seed &* 1442695041)
        v = (v ^ (v >> 13)) &* 1274126177
        return Double(v ^ (v >> 16)) / Double(UInt32.max)
    }
    private static func noise(_ x: Double, _ y: Double, _ seed: Int) -> Double {
        let ix = Int(x), iy = Int(y)
        let fx = x - Double(ix), fy = y - Double(iy)
        let u = fx * fx * (3 - 2 * fx), v = fy * fy * (3 - 2 * fy)
        let a = hash(ix, iy, seed), b = hash(ix + 1, iy, seed)
        let c = hash(ix, iy + 1, seed), d = hash(ix + 1, iy + 1, seed)
        return (a + (b - a) * u) * (1 - v) + (c + (d - c) * u) * v
    }
    static func image(_ color: RGB, seed: Int, night: Bool) -> CGImage? {
        let width = 768, height = 464
        var pixels = [UInt8](repeating: 255, count: width * height * 4)
        func byte(_ x: Double) -> UInt8 { UInt8(min(255, max(0, x * 255))) }
        for y in 0..<height {
            for x in 0..<width {
                let u = Double(x), v = Double(y)
                let broad = noise(u / 85, v / 50, seed)
                let medium = noise(u / 23, v / 14, seed + 1)
                let fine = noise(u / 5, v / 3.5, seed + 2)
                let grain = hash(x, y, seed + 3)
                let relief = noise((u + 2) / 23, (v + 1) / 14, seed + 1) - medium
                let shade = 0.76 + broad * 0.30 + medium * 0.12 + fine * 0.08 + (grain - 0.5) * 0.09 + relief * 1.7
                let warm = (broad - 0.5) * 0.09
                var k = color * shade + RGB(warm, warm * 0.25, -warm * 0.6)
                if night { k = k * RGB(0.44, 0.48, 0.66) + RGB(0.015, 0.02, 0.05) }
                let i = (y * width + x) * 4
                pixels[i] = byte(k.x); pixels[i + 1] = byte(k.y); pixels[i + 2] = byte(k.z)
            }
        }
        guard let provider = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
        return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
            bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }
}
