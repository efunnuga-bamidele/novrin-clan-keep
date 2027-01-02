/// A square of the field. x goes to the lower right on the screen, y to the lower left.
public struct Spot: Codable, Hashable, Sendable, Comparable {
    public var x: Int, y: Int
    public init(_ x: Int, _ y: Int) { self.x = x; self.y = y }
    public static func < (a: Spot, b: Spot) -> Bool { (a.y, a.x) < (b.y, b.x) }
}

/// All squares of a field. Each time the land of a village is enlarged, the field grows by two squares on every side; its middle stays where it was, so places before the old edge are negative.
public struct Grid: Equatable, Sendable {
    public let low: Int, side: Int
    public init(grown: Int = 0) { low = -2 * grown; side = Rules.side + 4 * grown }
    public var squares: Range<Int> { low..<(low + side) }
    public func contains(_ s: Spot) -> Bool { squares.contains(s.x) && squares.contains(s.y) }
    public func index(_ s: Spot) -> Int { (s.y - low) * side + s.x - low }
    public func spot(_ n: Int) -> Spot { Spot(n % side + low, n / side + low) }
    /// The same for places in thousandths of a square.
    public func contains(x: Int, y: Int) -> Bool { let r = low * 1000..<(low + side) * 1000; return r.contains(x) && r.contains(y) }
    func index(x: Int, y: Int) -> Int { (y - low * 1000) / 1000 * side + (x - low * 1000) / 1000 }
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
    /// How often the land was enlarged.
    public internal(set) var grown = 0
    public static let mostGrown = 4, mostBuildings = 600, mostWalls = 800
    /// Water, roads and rails.
    public internal(set) var ground: [Spot: Ground] = [:]
    /// The walls that are electric fences.
    public internal(set) var live: Set<Spot> = []
    public init(buildings: [Building] = [], walls: Set<Spot> = [], wallLevel: Int = 1, grown: Int = 0) { self.buildings = buildings; self.walls = walls; self.wallLevel = wallLevel; self.grown = grown }

    private enum Key: String, CodingKey { case buildings, walls, wallLevel, grown, ground, live }
    public init(from d: any Decoder) throws {
        let c = try d.container(keyedBy: Key.self)
        buildings = try c.decode([Building].self, forKey: .buildings)
        // Missing in villages from before 0.5.0
        let grown = try c.decodeIfPresent(Int.self, forKey: .grown) ?? 0
        guard (0...Self.mostGrown).contains(grown) else { throw DecodingError.dataCorruptedError(forKey: .grown, in: c, debugDescription: "No such land") }
        self.grown = grown
        walls = try Set(c.decode([Int].self, forKey: .walls).map(Grid(grown: grown).spot))
        wallLevel = try c.decode(Int.self, forKey: .wallLevel)
        // Missing in villages from before 1.0.0. Each square as its number times eight, and what lies there
        let g = Grid(grown: grown)
        for n in try c.decodeIfPresent([Int].self, forKey: .ground) ?? [] {
            guard n >= 0, n / 8 < g.side * g.side, let what = Ground(rawValue: n % 8) else { throw DecodingError.dataCorruptedError(forKey: .ground, in: c, debugDescription: "No such ground") }
            ground[g.spot(n / 8)] = what
        }
        live = try Set((c.decodeIfPresent([Int].self, forKey: .live) ?? []).map(g.spot))
    }
    public func encode(to e: any Encoder) throws {
        var c = e.container(keyedBy: Key.self)
        try c.encode(buildings, forKey: .buildings)
        try c.encode(walls.map(grid.index).sorted(), forKey: .walls)
        if grown > 0 { try c.encode(grown, forKey: .grown) }
        try c.encode(wallLevel, forKey: .wallLevel)
        if !ground.isEmpty { try c.encode(ground.map { grid.index($0) * 8 + $1.rawValue }.sorted(), forKey: .ground) }
        if !live.isEmpty { try c.encode(live.map(grid.index).sorted(), forKey: .live) }
    }

    public var grid: Grid { Grid(grown: grown) }
    /// The land of every village that was never enlarged.
    public static let land = land(0)
    public static func land(_ grown: Int) -> Range<Int> { (Rules.rim - 2 * grown)..<(Rules.side - Rules.rim + 2 * grown) }
    /// Where something may stand, along each side.
    public var land: Range<Int> { Base.land(grown) }
    public func isLand(_ s: Spot) -> Bool { land.contains(s.x) && land.contains(s.y) }
    public func building(at s: Spot) -> Building? { buildings.first { $0.covers(s) } }
    public func building(_ id: Int) -> Building? { buildings.first { $0.id == id } }
    public var keepLevel: Int { buildings.first { $0.kind == .keep }?.level ?? 1 }
    public func count(_ k: Kind) -> Int { k == .wall ? walls.count - live.count : k == .fence ? live.count : buildings.count { $0.kind == k } }

    /// Everything inside the land, nothing on top of something else.
    public func fits(_ kind: Kind, at: Spot, without id: Int? = nil) -> Bool {
        let s = Building.spots(kind, at)
        return s.allSatisfy { isLand($0) && !walls.contains($0) && ground[$0] == nil } && (!kind.needsWater || isByWater(kind, at)) && !buildings.contains { b in b.id != id && s.contains(where: b.covers) }
    }
    /// Water touches one of its sides.
    public func isByWater(_ kind: Kind, _ at: Spot) -> Bool {
        let n = kind.size
        return (0..<n).contains { i in [Spot(at.x + i, at.y - 1), Spot(at.x + i, at.y + n), Spot(at.x - 1, at.y + i), Spot(at.x + n, at.y + i)].contains { ground[$0]?.isWater == true } }
    }
    /// All places where something of this kind fits, row by row.
    public func places(_ kind: Kind, without id: Int? = nil) -> [Spot] {
        let g = grid, n = kind.size
        var taken = Array(repeating: false, count: g.side * g.side)
        for s in walls { taken[g.index(s)] = true }
        for s in ground.keys { taken[g.index(s)] = true }
        for b in buildings where b.id != id { for s in b.spots { taken[g.index(s)] = true } }
        let range = land.lowerBound..<max(land.lowerBound, land.upperBound - n + 1)
        return range.flatMap { y in range.compactMap { x in
            for dy in 0..<n { for dx in 0..<n where taken[g.index(Spot(x + dx, y + dy))] { return nil } }
            return kind.needsWater && !isByWater(kind, Spot(x, y)) ? nil : Spot(x, y)
        } }
    }
    public var isSound: Bool {
        var taken = walls.union(ground.keys)
        guard (0...Self.mostGrown).contains(grown), walls.allSatisfy(isLand), ground.keys.allSatisfy(isLand), live.isSubset(of: walls), walls.isDisjoint(with: ground.keys), (1...Rules.top).contains(wallLevel), walls.count <= Self.mostWalls, buildings.count <= Self.mostBuildings,
              Set(buildings.map(\.id)).count == buildings.count, count(.keep) == 1 else { return false }
        for b in buildings {
            guard !b.kind.isWall, (1...Rules.top).contains(b.level), isLand(b.at) else { return false }
            for s in b.spots { guard isLand(s), taken.insert(s).inserted else { return false } }
        }
        return true
    }
    /// Nothing is raised higher than a Keep of this level lets it.
    public func isLevel(keep level: Int) -> Bool { buildings.allSatisfy { $0.level <= $0.kind.top(keep: level) } && wallLevel <= level }
    /// What a Keep of this level provides for, and no more. Other clans keep to it; the player may pay for more.
    public func isAllowed(keep level: Int) -> Bool { Kind.allCases.allSatisfy { count($0) <= $0.count(keep: level) } && isLevel(keep: level) }

    /// Squares where attackers may land: free, not next to a building or wall, and not in water. Nobody sees a mine, so it gives nothing away.
    public var landing: [Bool] {
        let g = grid, all = g.squares
        var free = Array(repeating: true, count: g.side * g.side)
        for s in buildings.filter({ $0.kind != .mine }).flatMap(\.spots) + walls { for y in max(all.lowerBound, s.y - 1)...min(all.upperBound - 1, s.y + 1) { for x in max(all.lowerBound, s.x - 1)...min(all.upperBound - 1, s.x + 1) { free[g.index(Spot(x, y))] = false } } }
        for (s, what) in ground where what.isWet { free[g.index(s)] = false }
        return free
    }
    /// For looking at a village in text.
    public var text: String {
        let letters: [Kind: Character] = [.keep: "K", .quarry: "q", .hive: "h", .stoneyard: "S", .cellar: "C", .green: "G", .drill: "D", .smithy: "Y", .hut: "U", .nest: "N", .thrower: "T", .bramble: "B", .sunglass: "L", .kite: "A", .works: "I", .gunpost: "M", .rockets: "R", .shock: "Z"]
        return land.map { y in String(land.map { x in walls.contains(Spot(x, y)) ? "#" : building(at: Spot(x, y)).map { letters[$0.kind] ?? "x" } ?? (ground[Spot(x, y)]?.isWater == true ? "~" : ground[Spot(x, y)] != nil ? "=" : ".") }) }.joined(separator: "\n")
    }
}
