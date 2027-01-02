import CoreGraphics
import KeepCore
import KeepView

/// Where the keepsakes of the tales stand: in a row before the village, outside the playing squares, so that nobody can build there or click on them.
enum KeepsakeArt {
    static func name(_ k: Keepsake) -> String { "keepsake-\(k.rawValue)" }
    /// So far from the squares that even the highest covers none of them, and its place never changes when others come.
    static func place(_ k: Keepsake, _ field: Range<Int>) -> (x: Double, y: Double) {
        let n = Keepsake.allCases.firstIndex(of: k)!, middle = Double(field.lowerBound + field.upperBound) / 2
        return (middle + Double(n - 4) * 2.3, Double(field.upperBound) + (n % 2 == 0 ? 2.7 : 3.5))
    }
}
