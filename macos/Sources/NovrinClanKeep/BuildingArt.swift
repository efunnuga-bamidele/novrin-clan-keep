import CoreGraphics
import KeepCore

/// The village's buildings. Their pictures are rendered, every second level with better walls and roofs; only the scaffold is drawn here.
enum BuildingArt {
    static let clan = rgb(0x1FA59A)
    static func tier(_ level: Int) -> Int { min(3, max(0, (level - 1) / 2)) }

    static func picture(_ kind: Kind, level: Int, isFoe: Bool = false, land: Land = .vale, scale: Double, isNight: Bool) -> Picture {
        Art.building(kind, level: level, isFoe: isFoe).flatMap { Art.picture($0, land: land, scale: scale, isNight: isNight) } ?? .missing
    }
    static func wall(_ level: Int, _ mask: Int, scale: Double, isNight: Bool) -> Picture { Art.wall(level, mask).flatMap { Art.picture($0, scale: scale, isNight: isNight) } ?? .missing }
    /// What is left until everybody rebuilds it.
    static func rubble(_ size: Int, scale: Double, isNight: Bool) -> Picture { Art.picture("rubble\(size)", scale: scale, isNight: isNight) ?? .missing }
    /// Boards and poles round a building that is being raised.
    static func scaffold(_ size: Int, scale: Double, isNight: Bool) -> Picture {
        let n = Double(size), h = 1.3
        return Picture.draw(CGRect(x: -n * 32 - 6, y: -n * 32 - 6, width: n * 64 + 12, height: n * 32 + 62), scale: scale, isNight: isNight) { g in
            let k = rgb(0xD0A060)
            for i in 0...size { let f = Double(i); g.post(f * 0.96 + 0.02 * n, n * 0.97, 0, h, 3, k); g.post(n * 0.97, f * 0.96 + 0.02 * n, 0, h, 3, k) }
            for z in [0.55, 1.15] { g.beam((0, n, z), (n, n, z), 4, k * 1.05); g.beam((n, 0, z), (n, n, z), 4, k * 0.8) }
            g.beam((0, n, 0), (1, n, 0.55), 2, k); g.beam((n, n - 1, 0.55), (n, n, 1.15), 2, k * 0.8)
        }
    }
}
