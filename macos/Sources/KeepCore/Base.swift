/// A square of the field. x goes to the lower right on the screen, y to the lower left.
public struct Spot: Codable, Hashable, Sendable, Comparable {
    public var x: Int, y: Int
    public init(_ x: Int, _ y: Int) { self.x = x; self.y = y }
    var index: Int { y * Rules.side + x }
    public var isOnField: Bool { (0..<Rules.side).contains(x) && (0..<Rules.side).contains(y) }
    public static func < (a: Spot, b: Spot) -> Bool { (a.y, a.x) < (b.y, b.x) }
}

public struct Building: Codable, Hashable, Sendable, Identifiable {
    public var id: Int, kind: Kind, level: Int, at: Spot
    public init(id: Int, _ kind: Kind, _ level: Int, at: Spot) { self.id = id; self.kind = kind; self.level = level; self.at = at }
    public var spots: [Spot] { Building.spots(kind, at) }
    public static func spots(_ kind: Kind, _ at: Spot) -> [Spot] { (0..<kind.size).flatMap { y in (0..<kind.size).map { Spot(at.x + $0, at.y + y) } } }
    public func covers(_ s: Spot) -> Bool { s.x >= at.x && s.y >= at.y && s.x < at.x + kind.size && s.y < at.y + kind.size }
}

/// Where everything stands: the player's village, or one to raid.
public struct Base: Codable, Equatable, Sendable {
    public var buildings: [Building], walls: Set<Spot>, wallLevel: Int
    public init(buildings: [Building] = [], walls: Set<Spot> = [], wallLevel: Int = 1) { self.buildings = buildings; self.walls = walls; self.wallLevel = wallLevel }

    private enum Key: String, CodingKey { case buildings, walls, wallLevel }
    public init(from d: any Decoder) throws {
        let c = try d.container(keyedBy: Key.self)
        buildings = try c.decode([Building].self, forKey: .buildings)
        walls = try Set(c.decode([Int].self, forKey: .walls).map { Spot($0 % Rules.side, $0 / Rules.side) })
        wallLevel = try c.decode(Int.self, forKey: .wallLevel)
    }
    public func encode(to e: any Encoder) throws {
        var c = e.container(keyedBy: Key.self)
        try c.encode(buildings, forKey: .buildings)
        try c.encode(walls.map(\.index).sorted(), forKey: .walls)
        try c.encode(wallLevel, forKey: .wallLevel)
    }

    public static let land = Rules.rim..<(Rules.side - Rules.rim)
    public static func isLand(_ s: Spot) -> Bool { land.contains(s.x) && land.contains(s.y) }
    public func building(at s: Spot) -> Building? { buildings.first { $0.covers(s) } }
    public func building(_ id: Int) -> Building? { buildings.first { $0.id == id } }
    public var keepLevel: Int { buildings.first { $0.kind == .keep }?.level ?? 1 }
    public func count(_ k: Kind) -> Int { k == .wall ? walls.count : buildings.count { $0.kind == k } }

    /// Everything inside the land, nothing on top of something else.
    public func fits(_ kind: Kind, at: Spot, without id: Int? = nil) -> Bool {
        let s = Building.spots(kind, at)
        return s.allSatisfy { Base.isLand($0) && !walls.contains($0) } && !buildings.contains { b in b.id != id && s.contains(where: b.covers) }
    }
    public var isSound: Bool {
        var taken = walls
        guard walls.allSatisfy(Base.isLand), (1...Rules.top).contains(wallLevel), walls.count <= 400, buildings.count <= 100,
              Set(buildings.map(\.id)).count == buildings.count, count(.keep) == 1 else { return false }
        for b in buildings {
            guard b.kind != .wall, (1...Rules.top).contains(b.level), Base.isLand(b.at) else { return false }
            for s in b.spots { guard Base.isLand(s), taken.insert(s).inserted else { return false } }
        }
        return true
    }
    /// Stays within what a Keep of this level may have.
    public func isAllowed(keep level: Int) -> Bool {
        Kind.allCases.allSatisfy { count($0) <= $0.count(keep: level) } && buildings.allSatisfy { $0.level <= $0.kind.top(keep: level) } && wallLevel <= level
    }

    /// Squares where attackers may land: free, and not next to a building or wall.
    public var landing: [Bool] { Base.landing(solid: buildings.flatMap(\.spots) + walls) }
    static func landing(solid: [Spot]) -> [Bool] {
        var free = Array(repeating: true, count: Rules.side * Rules.side)
        for s in solid { for y in max(0, s.y - 1)...min(Rules.side - 1, s.y + 1) { for x in max(0, s.x - 1)...min(Rules.side - 1, s.x + 1) { free[Spot(x, y).index] = false } } }
        return free
    }
    /// For looking at a village in text.
    public var text: String {
        let letters: [Kind: Character] = [.keep: "K", .quarry: "q", .hive: "h", .stoneyard: "S", .cellar: "C", .green: "G", .drill: "D", .smithy: "Y", .hut: "U", .nest: "N", .thrower: "T", .bramble: "B", .sunglass: "L", .kite: "A", .works: "I", .gunpost: "M", .rockets: "R", .shock: "Z"]
        return Base.land.map { y in String(Base.land.map { x in walls.contains(Spot(x, y)) ? "#" : building(at: Spot(x, y)).flatMap { letters[$0.kind] } ?? "." }) }.joined(separator: "\n")
    }
}
