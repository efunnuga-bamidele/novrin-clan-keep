import CoreGraphics
import KeepCore

/// The village's buildings. Their pictures are rendered, every second level with better walls and roofs.
enum BuildingArt {
    static let clan = rgb(0x1FA59A)
    static func tier(_ level: Int) -> Int { min(3, max(0, (level - 1) / 2)) }

    static func picture(_ kind: Kind, level: Int, isFoe: Bool = false, land: Land = .vale, scale: Double, isNight: Bool) -> Picture {
        Art.building(kind, level: level, isFoe: isFoe).flatMap { Art.picture($0, land: land, scale: scale, isNight: isNight) } ?? .missing
    }
    static func wall(_ level: Int, _ mask: Int, isLive: Bool = false, scale: Double, isNight: Bool) -> Picture { Art.wall(level, mask, isLive: isLive).flatMap { Art.picture($0, scale: scale, isNight: isNight) } ?? .missing }
    /// What is left until everybody rebuilds it.
    static func rubble(_ size: Int, scale: Double, isNight: Bool) -> Picture { Art.picture("rubble\(size)", scale: scale, isNight: isNight) ?? .missing }
    /// Boards and poles round a building that is being raised.
    static func scaffold(_ size: Int, scale: Double, isNight: Bool) -> Picture { Art.picture("scaffold\(size)", scale: scale, isNight: isNight) ?? .missing }
}
