import CoreGraphics
import Foundation

/// The field seen at an angle: x goes to the lower right, y to the lower left, z up. One square is 64 wide and 32 high; y of the result goes up.
public enum Iso {
    public static let half = 32.0, quarter = 16.0
    public static func point(_ x: Double, _ y: Double, _ z: Double = 0) -> CGPoint { CGPoint(x: (x - y) * half, y: -(x + y) * quarter + z * half) }
    /// The place on the ground, in squares.
    public static func ground(_ p: CGPoint) -> (x: Double, y: Double) { let a = p.x / half, b = -p.y / quarter; return ((a + b) / 2, (b - a) / 2) }
    /// Half the width of a circle on the ground; it is half as high.
    public static func round(_ r: Double) -> Double { r * half * 2.0.squareRoot() }
}

/// Where each rendered picture of one set lies in the sheets that `KeepArt` writes.
public struct ArtIndex: Codable, Equatable, Sendable {
    /// Each has its own list `<set>.json` and its own sheets, so that one can be rendered without touching another.
    public static let sets = ["defences", "economy", "modern", "troops", "machines", "riders", "lands", "things", "effects", "weapons", "people", "food", "industry", "trade", "crowd", "ways", "traffic", "folk", "goods", "guard", "halls", "wolf", "boar", "bear", "bat", "spider", "troll", "wyrm", "dragon", "heroes1", "heroes2", "keepsakes"]
    public struct Sprite: Codable, Equatable, Sendable {
        /// Pixels in the sheet, from the upper left.
        public var sheet: Int, x: Int, y: Int, w: Int, h: Int
        /// The zero point of the field's drawing, in pixels from the lower left of the picture.
        public var ax: Int, ay: Int
        /// Squares along one side; 0 for what stands on a point.
        public var size: Int
        public init(sheet: Int, x: Int, y: Int, w: Int, h: Int, ax: Int, ay: Int, size: Int) { self.sheet = sheet; self.x = x; self.y = y; self.w = w; self.h = h; self.ax = ax; self.ay = ay; self.size = size }
    }
    /// Pixels to a point of the drawings.
    public var scale: Int
    public var sheets: [String]
    public var sprites: [String: Sprite]
    /// The light of lamps and windows in the evening, by the same names.
    public var glows: [String: Sprite]
    /// What other lands change in a picture: red is grass, green the plot, blue the shadow that only the plot throws.
    public var turfs: [String: Sprite]?
    public init(scale: Int, sheets: [String], sprites: [String: Sprite], glows: [String: Sprite]) { self.scale = scale; self.sheets = sheets; self.sprites = sprites; self.glows = glows }
}
