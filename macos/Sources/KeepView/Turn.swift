import CoreGraphics

/// How far the view is turned: 0 to 3 quarters clockwise round the middle of the land. Rules and saved villages never know of it; only the way from the squares to the picture turns.
public struct Turn: Hashable, Sendable {
    public let n: Int
    public init(_ n: Int = 0) { self.n = ((n % 4) + 4) % 4 }
    /// Undoes this one.
    public var back: Turn { Turn(-n) }
    public func adding(_ quarters: Int) -> Turn { Turn(n + quarters) }
    /// What ran along x runs along y.
    public var swaps: Bool { n % 2 == 1 }
    /// The land grows by the same on all sides, so this stays its middle.
    public static let middle = 16

    public func direction<T: SignedNumeric>(_ x: T, _ y: T) -> (T, T) { switch n { case 1: (-y, x); case 2: (-x, -y); case 3: (y, -x); default: (x, y) } }
    public func point(_ x: Double, _ y: Double) -> (Double, Double) { let all = Double(2 * Self.middle); return switch n { case 1: (all - y, x); case 2: (all - x, all - y); case 3: (y, all - x); default: (x, y) } }
    public func point(_ x: Float, _ y: Float) -> (Float, Float) { let all = Float(2 * Self.middle); return switch n { case 1: (all - y, x); case 2: (all - x, all - y); case 3: (y, all - x); default: (x, y) } }
    /// The corner of a footprint that is the furthest away, from its first square.
    public func corner(_ x: Int, _ y: Int, size: Int = 1) -> (Int, Int) { let all = 2 * Self.middle - size; return switch n { case 1: (all - y, x); case 2: (all - x, all - y); case 3: (y, all - x); default: (x, y) } }
    /// Where a place of the land is seen.
    public func screen(_ x: Double, _ y: Double, _ z: Double = 0) -> CGPoint { let p = point(x, y); return Iso.point(p.0, p.1, z) }

    /// Which neighbours there are: bit n for the n-th of these.
    public static let beside = [(-1, 0), (1, 0), (0, -1), (0, 1)], around = [(-1, -1), (0, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (0, 1), (1, 1)]
    private func mask(_ m: Int, _ all: [(Int, Int)]) -> Int {
        n == 0 ? m : all.indices.reduce(0) { out, i in
            guard m & 1 << i != 0 else { return out }
            let d = direction(all[i].0, all[i].1)
            return out | 1 << all.firstIndex { $0 == d }!
        }
    }
    public func four(_ m: Int) -> Int { mask(m, Self.beside) }
    public func eight(_ m: Int) -> Int { mask(m, Self.around) }
}
