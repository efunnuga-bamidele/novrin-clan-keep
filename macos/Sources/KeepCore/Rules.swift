/// All numbers of the game. A battle is counted in whole numbers only: 1 square = 1000, 20 steps = 1 second.
public enum Rules {
    /// Raise this whenever a battle could go differently than before. Replays and a raid that is going on are bound to it.
    public static let version = 2
    public static let side = 32, rim = 3, square = 1000, second = 20
    public static let longest = 150 * second
    public static let top = 8
    /// Level n of anything against level 1.
    public static func grown(_ n: Int, _ level: Int) -> Int { n * (100 + 22 * (max(1, level) - 1)) / 100 }
    /// How much a wall or a building in the way counts, in tenths of a square.
    static let wallCost = 80, blockCost = 100
}

public enum Kind: String, Codable, CaseIterable, Sendable, CodingKeyRepresentable {
    case keep, quarry, hive, stoneyard, cellar, green, drill, smithy, hut, nest, thrower, bramble, sunglass, kite, wall

    public static let buildings = allCases.filter { $0 != .wall }
    public var name: String {
        switch self {
        case .keep: "Keep"; case .quarry: "Quarry"; case .hive: "Hive"; case .stoneyard: "Stoneyard"; case .cellar: "Honey Cellar"
        case .green: "Muster Green"; case .drill: "Drill Yard"; case .smithy: "Smithy"; case .hut: "Herb Hut"
        case .nest: "Arrow Nest"; case .thrower: "Stone Thrower"; case .bramble: "Bramble Ring"; case .sunglass: "Sunglass"; case .kite: "Kite Lance"
        case .wall: "Wall"
        }
    }
    public var about: String {
        switch self {
        case .keep: "The heart of the village. Its level decides how much may be built and how high."
        case .quarry: "Brings stone, all the time."
        case .hive: "Brings honey, all the time."
        case .stoneyard: "Holds more stone."
        case .cellar: "Holds more honey."
        case .green: "Room for troops."
        case .drill: "Each level brings a new kind of troop."
        case .smithy: "Makes troops better, one kind at a time."
        case .hut: "Room for helps: Balm, Ward and Roots."
        case .nest: "Quick arrows at one target, on the ground or in the air. Weak against many at once."
        case .thrower: "Hits a whole group on the ground from far away. Slow, and blind close by."
        case .bramble: "Hits and slows all walkers around it. Cannot reach far."
        case .sunglass: "A ray that grows hotter on the same target. Starts again with each new one, so many small troops beat it."
        case .kite: "Shoots at flyers first, and very hard. Walkers it hits only when no flyer is in reach, one at a time and with less than half the harm."
        case .wall: "Holds up walkers. All walls have the same level."
        }
    }
    public var size: Int {
        switch self {
        case .keep: 4
        case .quarry, .hive, .nest, .thrower, .bramble, .sunglass, .kite: 2
        case .stoneyard, .cellar, .green, .drill, .smithy, .hut: 3
        case .wall: 1
        }
    }
    public var isDefence: Bool { switch self { case .nest, .thrower, .bramble, .sunglass, .kite: true; default: false } }
    public var isStore: Bool { switch self { case .quarry, .hive, .stoneyard, .cellar: true; default: false } }
    /// Strength at level 1.
    var health: Int {
        switch self {
        case .keep: 1700; case .quarry, .hive: 260; case .stoneyard, .cellar: 420; case .green: 260; case .drill, .smithy, .hut: 330
        case .nest: 360; case .thrower: 340; case .bramble: 460; case .sunglass: 430; case .kite: 400; case .wall: 300
        }
    }
    public func health(_ level: Int) -> Int { Rules.grown(health, level) }
    /// How many a Keep of each level allows.
    private var counts: [Int] {
        switch self {
        case .keep, .drill: [1, 1, 1, 1, 1, 1, 1, 1]
        case .quarry, .hive: [1, 2, 2, 3, 3, 4, 4, 5]
        case .stoneyard, .cellar: [1, 1, 1, 2, 2, 2, 3, 3]
        case .green: [1, 2, 2, 3, 3, 4, 4, 4]
        case .smithy: [0, 1, 1, 1, 1, 1, 1, 1]
        case .hut: [0, 0, 1, 1, 1, 1, 1, 1]
        case .nest: [1, 2, 2, 3, 4, 4, 5, 6]
        case .thrower: [0, 1, 1, 2, 2, 3, 3, 4]
        case .bramble: [0, 0, 1, 1, 2, 2, 3, 3]
        case .sunglass: [0, 0, 0, 1, 1, 1, 2, 2]
        case .kite: [0, 0, 0, 0, 1, 2, 2, 3]
        case .wall: [24, 44, 64, 84, 104, 124, 144, 164]
        }
    }
    public func count(keep level: Int) -> Int { counts[min(max(level, 1), Rules.top) - 1] }
    /// The Keep level that allows the first one.
    public var first: Int { (counts.firstIndex { $0 > 0 } ?? 0) + 1 }
    /// How high it may go. Buildings that come later have fewer levels.
    public func top(keep level: Int) -> Int {
        switch self {
        case .drill: min(level, 7)
        case .smithy, .hut: max(1, level - first + 1)
        default: level
        }
    }

    // MARK: What it costs

    public struct Price: Equatable, Sendable {
        public var stone = 0, honey = 0
        /// Seconds.
        public var time = 0
    }
    static let steps = [10, 22, 45, 80, 125, 180, 250, 330], times = [4, 8, 15, 25, 40, 60, 80, 100]
    /// The price of reaching this level.
    public func price(_ level: Int) -> Price {
        let n = min(max(level, 1), Rules.top) - 1, k = Self.steps[n], t = Self.times[n]
        return switch self {
        case .keep: Price(stone: k * 14, honey: k * 9, time: t * 3 / 2)
        case .quarry: Price(honey: k * 5, time: t)
        case .hive: Price(stone: k * 5, time: t)
        case .stoneyard, .cellar: Price(stone: k * 7, time: t)
        case .green: Price(stone: k * 8, time: t)
        case .drill: Price(stone: k * 4, honey: k * 8, time: t)
        case .smithy, .hut: Price(stone: k * 6, honey: k * 4, time: t)
        case .nest: Price(stone: k * 9, time: t)
        case .thrower: Price(stone: k * 11, time: t)
        case .bramble: Price(stone: k * 10, time: t)
        case .sunglass: Price(stone: k * 9, honey: k * 3, time: t)
        case .kite: Price(stone: k * 11, time: t)
        // One piece. Raising all of them is `Realm.wallPrice`
        case .wall: Price(stone: 5)
        }
    }
    public static let wallSteps = steps.map { Price(stone: $0 * 12, time: 0) }
    /// Stone or honey a minute.
    public static func brings(_ level: Int) -> Int { 25 + 15 * level }
    /// What it holds: a Keep of both, a store of its own.
    public static func holds(_ kind: Kind, _ level: Int) -> Int {
        let n = steps[min(max(level, 1), Rules.top) - 1]
        return switch kind { case .keep: n * 25 + 300; case .stoneyard, .cellar: n * 18 + 150; default: 0 }
    }
    public static func room(_ level: Int) -> Int { 10 + 2 * level }
    public static func helpRoom(_ level: Int) -> Int { (level + 1) / 2 }

    // MARK: How it defends

    struct Arms: Sendable {
        var harm: Int, every: Int, reach: Int, blind = 0, splash = 0, ground = true, air = false
        /// Steps until it arrives.
        var flight = 0
        /// Hundredths of the harm for walkers. Below 100, flyers come first and walkers feel no splash.
        var walkers = 100
    }
    var arms: Arms? {
        switch self {
        case .nest: Arms(harm: 17, every: 16, reach: 7000, air: true, flight: 5)
        case .thrower: Arms(harm: 42, every: 64, reach: 9500, blind: 2500, splash: 2000, flight: 18)
        case .bramble: Arms(harm: 15, every: 12, reach: 3400)
        case .sunglass: Arms(harm: 6, every: 5, reach: 6200, air: true)
        case .kite: Arms(harm: 76, every: 24, reach: 8500, splash: 1300, air: true, flight: 8, walkers: 40)
        default: nil
        }
    }
    /// In squares, measured from its middle. Nil for everything that does not defend.
    public var reach: Double? { arms.map { Double($0.reach) / 1000 } }
    public var blind: Double { Double(arms?.blind ?? 0) / 1000 }
    /// Harm a second on one target. The Sunglass begins with this and ends with eight times as much.
    public func harm(_ level: Int) -> Int { arms.map { Rules.grown($0.harm * 10, level) * Rules.second / $0.every / 10 } ?? 0 }
}

public enum Troop: String, Codable, CaseIterable, Sendable, CodingKeyRepresentable {
    case spear, slinger, magpie, ram, bull, herb, owl, storm

    public var name: String {
        switch self {
        case .spear: "Spearfolk"; case .slinger: "Slinger"; case .magpie: "Magpie"; case .ram: "Ram Crew"
        case .bull: "Bullhide"; case .herb: "Herbalist"; case .owl: "Owl Rider"; case .storm: "Stormcaller"
        }
    }
    public var strong: String {
        switch self {
        case .spear: "Cheap, and sturdy for its size."
        case .slinger: "Shoots over walls."
        case .magpie: "Very fast. Three times the harm to stores, quarries and hives."
        case .ram: "Opens walls of its own rank at one blow."
        case .bull: "Takes very much, and draws the fire on itself."
        case .herb: "Heals all friends around the one it follows."
        case .owl: "Flies over walls, and hits hard."
        case .storm: "Hits several things at once from far away."
        }
    }
    public var weak: String {
        switch self {
        case .spear: "Must come close. Many together suffer from the Stone Thrower."
        case .slinger: "Falls quickly."
        case .magpie: "Nearly useless against defences."
        case .ram: "Works once, then it is gone. Needs somebody to follow through the hole."
        case .bull: "Slow, and hits softly. The Sunglass melts it."
        case .herb: "Cannot fight."
        case .owl: "The Kite Lance, which shoots at flyers before all others."
        case .storm: "Falls at the first hit. Needs others in front."
        }
    }
    public var goesFor: String {
        switch self {
        case .spear, .slinger, .owl, .storm: "The nearest building"
        case .magpie: "Stores, quarries and hives first"
        case .ram: "The first wall on the way to the nearest building"
        case .bull: "Defences first"
        case .herb: "Follows the nearest friend who fights"
        }
    }
    public var room: Int { switch self { case .spear, .slinger, .magpie: 1; case .ram: 2; case .bull: 5; case .herb, .owl, .storm: 4 } }
    /// Honey. The same at each rank.
    public var price: Int { switch self { case .spear: 4; case .slinger, .magpie: 5; case .ram: 10; case .bull: 24; case .herb: 22; case .owl: 26; case .storm: 28 } }
    public var number: Int { Self.allCases.firstIndex(of: self)! }
    /// The level of the Drill Yard that brings it.
    public var yard: Int { max(1, number) }
    /// Honey for the next rank, and the seconds it takes.
    public static func rankPrice(_ rank: Int) -> Kind.Price {
        let n = min(max(rank, 1), Rules.top) - 1
        return .init(honey: Kind.steps[n] * 6, time: Kind.times[n])
    }
    public var flies: Bool { self == .owl }

    struct Arms: Sendable {
        var health: Int, harm: Int, every: Int, reach: Int
        /// Thousandths of a square in a step.
        var pace: Int
        var splash = 0, flight = 0
    }
    var arms: Arms {
        switch self {
        case .spear: Arms(health: 72, harm: 13, every: 20, reach: 1100, pace: 85)
        case .slinger: Arms(health: 32, harm: 12, every: 18, reach: 4000, pace: 90, flight: 6)
        case .magpie: Arms(health: 40, harm: 9, every: 14, reach: 1100, pace: 160)
        case .ram: Arms(health: 95, harm: 420, every: 6, reach: 1100, pace: 125, splash: 1600)
        case .bull: Arms(health: 570, harm: 24, every: 30, reach: 1100, pace: 62)
        case .herb: Arms(health: 130, harm: 10, every: 14, reach: 2600, pace: 85)
        case .owl: Arms(health: 160, harm: 38, every: 26, reach: 900, pace: 115, splash: 900)
        case .storm: Arms(health: 64, harm: 38, every: 34, reach: 4000, pace: 75, splash: 1300, flight: 10)
        }
    }
    public func health(_ rank: Int) -> Int { Rules.grown(arms.health, rank) }
    /// Harm a second (the Herbalist: healing a second; the Ram Crew: its one blow at a wall).
    public func harm(_ rank: Int) -> Int { self == .ram ? Rules.grown(arms.harm, rank) : Rules.grown(arms.harm * 10, rank) * Rules.second / arms.every / 10 }
    /// Squares.
    public var reach: Double { Double(arms.reach) / 1000 }
    /// Squares a second.
    public var pace: Double { Double(arms.pace * Rules.second) / 1000 }
}

public enum Help: String, Codable, CaseIterable, Sendable, CodingKeyRepresentable {
    case balm, ward, roots
    public var name: String { switch self { case .balm: "Balm"; case .ward: "Ward"; case .roots: "Roots" } }
    public var about: String {
        switch self {
        case .balm: "Heals everybody in the circle for eight seconds. Too slow against one great blow."
        case .ward: "Takes away two thirds of all harm in the circle for six seconds. Heals nothing."
        case .roots: "Breaks the walls in the circle at once. Does nothing to buildings."
        }
    }
    public var price: Int { switch self { case .balm: 30; case .ward: 35; case .roots: 30 } }
    public var number: Int { Self.allCases.firstIndex(of: self)! }
    /// Thousandths of a square.
    var reach: Int { switch self { case .balm: 2800; case .ward: 3000; case .roots: 1900 } }
    public var radius: Double { Double(reach) / 1000 }
    var lasts: Int { switch self { case .balm: 160; case .ward: 120; case .roots: 1 } }
    static let balmHeals = 9, rootsHarm = 900
}

/// So many of each troop and help. Never less than none.
public struct Army: Codable, Equatable, Sendable {
    public private(set) var troops: [Int], helps: [Int]
    public init(_ t: [Troop: Int] = [:], _ h: [Help: Int] = [:]) {
        troops = Troop.allCases.map { max(0, t[$0] ?? 0) }
        helps = Help.allCases.map { max(0, h[$0] ?? 0) }
    }
    public subscript(_ t: Troop) -> Int { get { troops[t.number] } set { troops[t.number] = max(0, newValue) } }
    public subscript(_ h: Help) -> Int { get { helps[h.number] } set { helps[h.number] = max(0, newValue) } }
    public var room: Int { Troop.allCases.reduce(0) { $0 + $1.room * self[$1] } }
    public var helpRoom: Int { helps.reduce(0, +) }
    public var count: Int { troops.reduce(0, +) }
    public var price: Int { Troop.allCases.reduce(0) { $0 + $1.price * self[$1] } + Help.allCases.reduce(0) { $0 + $1.price * self[$1] } }
    public var isEmpty: Bool { count == 0 && helpRoom == 0 }
    public var canFight: Bool { Troop.allCases.contains { $0 != .herb && self[$0] > 0 } }
    public var isSound: Bool { troops.count == Troop.allCases.count && helps.count == Help.allCases.count && (troops + helps).allSatisfy { (0...1000).contains($0) } }
    public static func + (a: Army, b: Army) -> Army { var c = a; for t in Troop.allCases { c[t] += b[t] }; for h in Help.allCases { c[h] += b[h] }; return c }
}
