/// All numbers of the game. A battle is counted in whole numbers only: 1 square = 1000, 20 steps = 1 second.
public enum Rules {
    /// Raise this whenever a battle could go differently than before. Replays and a raid that is going on are bound to it.
    public static let version = 4
    public static let side = 32, rim = 3, square = 1000, second = 20
    public static let longest = 150 * second
    public static let top = 20
    /// Level n of anything against level 1.
    public static func grown(_ n: Int, _ level: Int) -> Int { n * (100 + 22 * (max(1, level) - 1)) / 100 }
    /// How much a wall or a building in the way counts, in tenths of a square.
    static let wallCost = 80, blockCost = 100
    /// The pace of walkers in water, in hundredths.
    static let wading = 40
    /// What an electric fence gives back for each blow at level 1, and from how near a blow must come.
    static let fenceHarm = 12, fenceReach = 1500
    /// How much harder an Engineer strikes walls and fences.
    static let tools = 8
    /// How far behind its target a Fighter Jet turns.
    static let pass = 14_000
}

public enum Kind: String, Codable, CaseIterable, Sendable, CodingKeyRepresentable {
    case keep, quarry, hive, stoneyard, cellar, green, drill, works, smithy, hut, nest, thrower, bramble, sunglass, kite, gunpost, rockets, shock, wall
    // The world around it. Their names, sizes and prices are in Traits.swift
    case flak, missiles, radar, searchlight, mine, mortar, laser, fence, hangar, house, well, park, school, hospital, firehouse, townhall, monument, farm, orchard, henhouse, sheepfold, cowshed, pigsty, stable, fishery, mill, bakery, woodcutter, claypit, ironmine, coalmine, brickworks, foundry, toolsmith, weaver, warehouse, turbine, solar, powerhouse, market, depot, harbour, station, airfield
    case motorpool
    /// Where heroes live, see Heroes.swift.
    case guildhall
    /// Where tamed beasts live, see Companions.swift.
    case beastyard

    /// The fortress, as it was from the start.
    public static let fortress: [Kind] = [.keep, .quarry, .hive, .stoneyard, .cellar, .green, .drill, .works, .smithy, .hut, .nest, .thrower, .bramble, .sunglass, .kite, .gunpost, .rockets, .shock]
    /// Everything but walls and fences.
    public static let buildings = fortress + world.filter { !$0.isWall }
    public var name: String {
        switch self {
        case .keep: "Keep"; case .quarry: "Quarry"; case .hive: "Hive"; case .stoneyard: "Stoneyard"; case .cellar: "Honey Cellar"
        case .green: "Muster Green"; case .drill: "Drill Yard"; case .smithy: "Smithy"; case .hut: "Herb Hut"
        case .nest: "Arrow Nest"; case .thrower: "Stone Thrower"; case .bramble: "Bramble Ring"; case .sunglass: "Sunglass"; case .kite: "Kite Lance"
        case .works: "Iron Works"; case .gunpost: "Machine Gun"; case .rockets: "Rocket Battery"; case .shock: "Shock Tower"
        case .wall: "Wall"
        default: trait!.name
        }
    }
    public var about: String {
        switch self {
        case .keep: "The heart of the village. Its level decides how high everything may be raised, and it holds stone and honey."
        case .quarry: "Brings stone, all the time."
        case .hive: "Brings honey, all the time."
        case .stoneyard: "Holds more stone."
        case .cellar: "Holds more honey."
        case .green: "Room for troops."
        case .drill: "Each level brings a new kind of troop."
        case .works: "Each level brings a new modern troop: Gunner, Robot, Drone and Tank."
        case .smithy: "Makes troops better, one kind at a time."
        case .hut: "Room for helps: Balm, Ward and Roots."
        case .nest: "Quick arrows at one target, on the ground or in the air. Weak against many at once."
        case .thrower: "Hits a whole group on the ground from far away. Slow, and blind close by."
        case .bramble: "Hits and slows all walkers around it. Cannot reach far."
        case .sunglass: "A ray that grows hotter on the same target. Starts again with each new one, so many small troops beat it."
        case .kite: "Shoots at flyers first, and very hard. Walkers it hits only when no flyer is in reach, one at a time and with a tenth of the harm."
        case .gunpost: "Fires without a pause, on the ground and in the air. Each shot does little, so it is slow against what is very tough."
        case .rockets: "Three rockets at a time on a whole group, on the ground and in the air, from very far. Slow, and blind close by."
        case .shock: "A hard stroke that jumps on to troops close by, each time weaker. Keep them apart."
        case .wall: "Holds up walkers. All walls have the same level."
        default: trait!.about
        }
    }
    public var size: Int {
        switch self {
        case .keep: 4
        case .quarry, .hive, .nest, .thrower, .bramble, .sunglass, .kite, .gunpost, .rockets, .shock: 2
        case .stoneyard, .cellar, .green, .drill, .works, .smithy, .hut: 3
        case .wall, .mine, .fence, .well: 1
        case .flak, .missiles, .radar, .searchlight, .mortar, .laser, .house, .park, .monument, .henhouse, .pigsty, .fishery, .mill, .bakery, .woodcutter, .claypit, .ironmine, .coalmine, .toolsmith, .weaver, .turbine: 2
        case .hangar, .school, .hospital, .firehouse, .townhall, .farm, .orchard, .sheepfold, .cowshed, .stable, .brickworks, .foundry, .warehouse, .solar, .powerhouse, .market, .depot, .harbour, .motorpool, .guildhall, .beastyard: 3
        case .station, .airfield: 4
        }
    }
    public var isDefence: Bool { switch self { case .nest, .thrower, .bramble, .sunglass, .kite, .gunpost, .rockets, .shock, .flak, .missiles, .radar, .searchlight, .mortar, .laser: true; default: false } }
    public var isStore: Bool { switch self { case .quarry, .hive, .stoneyard, .cellar: true; default: false } }
    /// Strength at level 1.
    var health: Int {
        switch self {
        case .keep: 1700; case .quarry, .hive: 260; case .stoneyard, .cellar: 420; case .green: 260; case .drill, .works, .smithy, .hut: 330
        case .nest: 360; case .thrower: 340; case .bramble: 460; case .sunglass: 430; case .kite: 400; case .gunpost: 380; case .rockets: 350; case .shock: 420; case .wall: 300
        default: trait!.health
        }
    }
    public func health(_ level: Int) -> Int { Rules.grown(health, level) }
    /// How many a Keep of each level provides for at the plain price. The player may pay for more.
    private var counts: [Int] {
        switch self {
        case .keep, .drill: [1, 1, 1, 1, 1, 1, 1, 1]
        case .quarry, .hive: [1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 6, 7, 7, 7, 8, 8, 8, 9, 9]
        case .stoneyard, .cellar: [1, 1, 1, 2, 2, 2, 3, 3, 5, 5, 6, 6, 7, 7, 7, 7, 8, 8, 8, 8]
        case .green: [1, 2, 2, 3, 3, 4, 4, 4, 4, 4, 4, 5, 5, 5, 5, 5, 6, 6, 6, 6]
        case .smithy: [0, 1, 1, 1, 1, 1, 1, 1]
        case .hut: [0, 0, 1, 1, 1, 1, 1, 1]
        case .nest: [1, 2, 2, 3, 4, 4, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12]
        case .thrower: [0, 1, 1, 2, 2, 3, 3, 4, 4, 4, 5, 5, 5, 6, 6, 6, 7, 7, 7, 8]
        case .bramble: [0, 0, 1, 1, 2, 2, 3, 3, 3, 4, 4, 4, 5, 5, 5, 6, 6, 6, 7, 7]
        case .sunglass: [0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 5, 5, 5, 6]
        case .kite: [0, 0, 0, 0, 1, 2, 2, 3, 3, 3, 4, 4, 4, 5, 5, 5, 6, 6, 6, 7]
        case .works: [0, 0, 0, 1, 1, 1, 1, 1]
        case .gunpost: [0, 0, 1, 1, 2, 2, 3, 3, 3, 4, 4, 4, 5, 5, 6, 6, 6, 7, 7, 8]
        case .rockets: [0, 0, 0, 0, 1, 1, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 5, 5, 5, 6]
        case .shock: [0, 0, 0, 0, 0, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 5, 5, 5, 6]
        case .wall: [24, 44, 64, 84, 104, 124, 144, 164, 184, 204, 224, 244, 264, 284, 304, 324, 344, 364, 384, 404]
        // The Keep has no say in these
        default: [0, 0, 0, 0, 0, 0, 0, 0]
        }
    }
    public func count(keep level: Int) -> Int { counts[min(max(level, 1), counts.count) - 1] }
    /// A second one would be of no use.
    public var isSingle: Bool { switch self { case .keep, .drill, .works, .smithy: true; default: trait?.isSingle ?? false } }
    /// The Keep level that provides for the first one.
    public var first: Int { (counts.firstIndex { $0 > 0 } ?? 0) + 1 }
    /// How high it may go. Buildings that come later have fewer levels.
    public func top(keep level: Int) -> Int {
        switch self {
        case .drill: min(level, 7)
        case .works: min(max(1, level - first + 1), 4)
        case .smithy, .hut: max(1, level - first + 1)
        // Up to a Keep of 8 as it always was, so that old villages without end stay as they are
        case .mine, .well: level <= 8 ? min(level, 4) : level - 4
        case .hangar: min(max(1, level - 2), 4)
        case .guildhall: max(1, level - 4)
        case .beastyard: min(max(1, level - 6), Rules.mostCompanions)
        default: level
        }
    }

    // MARK: What it costs

    public struct Price: Equatable, Sendable {
        public var stone = 0, honey = 0
        /// Seconds.
        public var time = 0
        public var goods: [Goods: Int] = [:]
    }
    static let steps = [10, 22, 45, 80, 125, 180, 250, 330, 420, 520, 630, 750, 880, 1020, 1170, 1330, 1500, 1680, 1870, 2070],
        times = [4, 8, 15, 25, 40, 60, 80, 100, 105, 110, 114, 118, 122, 126, 130, 134, 138, 142, 146, 150]
    /// The price of reaching this level.
    public func price(_ level: Int) -> Price {
        let n = min(max(level, 1), Rules.top) - 1, k = Self.steps[n], t = Self.times[n]
        return switch self {
        case .keep: Price(stone: k * 14, honey: k * 9, time: min(150, t * 3 / 2))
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
        case .works: Price(stone: k * 5, honey: k * 7, time: t)
        case .gunpost: Price(stone: k * 10, time: t)
        case .rockets: Price(stone: k * 12, time: t)
        case .shock: Price(stone: k * 9, honey: k * 4, time: t)
        // One piece. Raising all of them is `Realm.wallPrice`
        case .wall: Price(stone: 5)
        case .fence: Price(stone: 5, honey: 10)
        default:
            // Goods in tenths of a step, and more of what is newer the higher it goes
            { (p: [Int]) in
                let all = zip([Goods.wood, .bricks, .steel, .tools], p.dropFirst(2)).filter { $1 > 0 }.map { ($0, max(1, k * $1 / 10)) }
                return Price(stone: k * p[0], honey: k * p[1], time: t, goods: Dictionary(uniqueKeysWithValues: all))
            }(trait!.price)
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
        /// Shots at a time, and how often a stroke jumps on.
        var salvo = 1, jumps = 0
    }
    var arms: Arms? {
        switch self {
        case .nest: Arms(harm: 17, every: 16, reach: 7000, air: true, flight: 5)
        case .thrower: Arms(harm: 42, every: 64, reach: 9500, blind: 2500, splash: 2000, flight: 18)
        case .bramble: Arms(harm: 15, every: 12, reach: 3400)
        case .sunglass: Arms(harm: 6, every: 5, reach: 6200, air: true)
        case .kite: Arms(harm: 76, every: 24, reach: 8500, splash: 1300, air: true, flight: 8, walkers: 10)
        case .gunpost: Arms(harm: 6, every: 5, reach: 6000, air: true, flight: 3)
        case .rockets: Arms(harm: 20, every: 110, reach: 11_000, blind: 3000, splash: 1700, air: true, flight: 12, salvo: 3)
        case .shock: Arms(harm: 90, every: 50, reach: 6500, air: true, flight: 2, jumps: 3)
        case .flak: Arms(harm: 20, every: 12, reach: 9500, splash: 1700, ground: false, air: true, flight: 6)
        case .missiles: Arms(harm: 180, every: 80, reach: 13_000, ground: false, air: true, flight: 16)
        case .mortar: Arms(harm: 32, every: 100, reach: 14_000, blind: 4000, splash: 2200, flight: 34)
        // The splash is how far beside the line the ray still burns
        case .laser: Arms(harm: 22, every: 30, reach: 8000, splash: 450, air: true)
        // The reach is how near somebody must step. It goes off once
        case .mine: Arms(harm: 60, every: 20, reach: 700, splash: 1500)
        default: nil
        }
    }
    /// How far a Radar and a Searchlight help, in thousandths of a square. They do not shoot.
    var aura: Int? { switch self { case .radar: 6000; case .searchlight: 7000; default: nil } }
    /// In squares, measured from its middle. Nil for everything that does not defend.
    public var reach: Double? { (arms?.reach ?? aura).map { Double($0) / 1000 } }
    public var blind: Double { Double(arms?.blind ?? 0) / 1000 }
    /// Harm a second on one target. The Sunglass begins with this and ends with eight times as much.
    public func harm(_ level: Int) -> Int { arms.map { Rules.grown($0.harm * $0.salvo * 10, level) * Rules.second / $0.every / 10 } ?? 0 }
}

public enum Troop: String, Codable, CaseIterable, Sendable, CodingKeyRepresentable {
    case spear, slinger, magpie, ram, bull, herb, owl, storm
    // New ones only at the end: files hold troops by their number
    case gunner, robot, drone, tank
    case copter, jet, medic, engineer
    /// Only the Motor Pool sends it, so no army has one and `allCases` leaves it out.
    case car
    /// Only out of the woods, see Beasts.swift. `allCases` leaves them out, too.
    case wolf, boar, bear, bat, spider, troll, wyrm, dragon
    /// Heroes, and what the Necromancer calls, see Heroes.swift. `allCases` leaves them out, too.
    case knight, mage, frost, witch, hunter, tamer, druid, paladin, rogue, necromancer, bard, smith, shade
    /// What an army is made of.
    public static let allCases: [Troop] = [.spear, .slinger, .magpie, .ram, .bull, .herb, .owl, .storm, .gunner, .robot, .drone, .tank, .copter, .jet, .medic, .engineer]

    /// It can be trained and sent out.
    public var isTrained: Bool { Self.allCases.contains(self) }

    public var name: String {
        switch self {
        case .spear: "Spearfolk"; case .slinger: "Slinger"; case .magpie: "Magpie"; case .ram: "Ram Crew"
        case .bull: "Bullhide"; case .herb: "Herbalist"; case .owl: "Owl Rider"; case .storm: "Stormcaller"
        case .gunner: "Gunner"; case .robot: "Robot"; case .drone: "Drone"; case .tank: "Tank"
        case .copter: "Helicopter"; case .jet: "Fighter Jet"; case .medic: "Ambulance"; case .engineer: "Engineer"; case .car: "Armed Car"
        default: isMagic ? hero.title : wildName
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
        case .gunner: "Fires fast, over walls too. Sturdier than a Slinger."
        case .robot: "Very tough, and hits defences hard."
        case .drone: "Flies over walls and shoots from a distance."
        case .tank: "Shoots farther than all others, and its shells hit several things."
        case .copter: "Flies to the defences and shoots at them from a distance, in short bursts."
        case .jet: "Faster than all others. One hard strike in each pass, first at what shoots at flyers."
        case .medic: "Heals people and machines around it, more than a Herbalist."
        case .engineer: "Opens walls and fences quickly and stays. Fences and mines do nothing to it."
        case .car: "Quick, and quicker on roads. Fires at walkers and flyers."
        default: isMagic ? hero.about : wildStrong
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
        case .gunner: "Must come closer than a Slinger. Groups suffer from splash."
        case .robot: "Takes much room. The Sunglass melts it."
        case .drone: "Falls quickly. The Kite Lance and the Machine Gun."
        case .tank: "Very slow, and takes the most room and honey. Less tough than a Robot."
        case .copter: "The Flak Gun, the Missile Battery and the Kite Lance."
        case .jet: "Thin skin, and a long time from one strike to the next."
        case .medic: "Cannot fight, and is easily beaten for its size."
        case .engineer: "Does little to buildings, and falls quickly."
        case .car: "Thin iron. Heavy raiders stop it."
        default: isMagic ? "" : wildWeak
        }
    }
    public var goesFor: String {
        switch self {
        case .spear, .slinger, .owl, .storm, .gunner, .drone, .tank: "The nearest building"
        case .magpie: "Stores, quarries and hives first"
        case .ram: "The first wall on the way to the nearest building"
        case .bull, .robot, .copter: "Defences first"
        case .jet: "What shoots at flyers first, then other defences"
        case .engineer: "Walls and fences first"
        case .herb, .medic: "Follows the nearest friend who fights"
        case .car: "The nearest raiders on your land"
        default: isMagic ? hero.goal : wildGoal
        }
    }
    public var room: Int { switch self { case .spear, .slinger, .magpie, .gunner: 1; case .ram: 2; case .bull: 5; case .herb, .owl, .storm: 4; case .drone: 4; case .robot: 9; case .tank: 19; case .copter: 8; case .jet: 12; case .medic: 6; case .engineer: 2; case .car: 7; default: isHero ? 12 : self == .shade ? 1 : wildRoom } }
    /// Honey. The same at each rank.
    public var price: Int { switch self { case .spear: 4; case .slinger, .magpie: 5; case .ram: 10; case .bull: 24; case .herb: 22; case .owl: 26; case .storm: 28; case .gunner: 6; case .drone: 20; case .robot: 46; case .tank: 110; case .copter: 42; case .jet: 66; case .medic: 34; case .engineer: 11; default: 0 } }
    public var number: Int { Self.allCases.firstIndex(of: self) ?? Self.allCases.count }
    /// What brings it, and the level it needs.
    public var school: Kind { switch self { case .gunner, .robot, .drone, .tank: .works; case .copter, .jet: .hangar; case .medic: .hospital; case .engineer: .toolsmith; case .car: .motorpool; default: .drill } }
    public var yard: Int {
        switch self {
        case .gunner, .robot, .drone, .tank: number - Self.gunner.number + 1
        case .copter, .medic, .engineer, .car: 1
        case .jet: 3
        default: max(1, number)
        }
    }
    /// How many troops there were in files up to 0.3.0, and in those up to 0.5.0. The missing ones are filled in.
    private static let olds = [8, 12]
    static func filled(_ list: [Int], with n: Int) -> [Int] { olds.contains(list.count) ? list + allCases.dropFirst(list.count).map { _ in n } : list }
    /// Written as before while there is nothing to say of the later troops. So a village without them stays readable for 0.5.0.
    static func written(_ list: [Int], without n: Int) -> [Int] { list.count == allCases.count && list.dropFirst(olds.last!).allSatisfy { $0 == n } ? Array(list.prefix(olds.last!)) : list }
    /// Honey for the next rank, and the seconds it takes.
    public static func rankPrice(_ rank: Int) -> Kind.Price {
        let n = min(max(rank, 1), Rules.top) - 1
        return .init(honey: Kind.steps[n] * 6, time: Kind.times[n])
    }
    public var flies: Bool { self == .owl || self == .drone || self == .copter || self == .jet || self == .bat || self == .wyrm || self == .dragon }
    /// Has no weapon and stays near a friend.
    public var heals: Bool { self == .herb || self == .medic }

    struct Arms: Sendable {
        var health: Int, harm: Int, every: Int, reach: Int
        /// Thousandths of a square in a step.
        var pace: Int
        var splash = 0, flight = 0
        /// Shots in a burst.
        var salvo = 1
    }
    /// Steps from one blow to the next.
    public var beat: Int { arms.every }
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
        case .gunner: Arms(health: 36, harm: 8, every: 8, reach: 3700, pace: 85, flight: 3)
        case .robot: Arms(health: 840, harm: 40, every: 30, reach: 1100, pace: 70)
        case .drone: Arms(health: 88, harm: 6, every: 10, reach: 2700, pace: 130, flight: 3)
        case .tank: Arms(health: 675, harm: 110, every: 80, reach: 4600, pace: 46, splash: 1300, flight: 10)
        case .copter: Arms(health: 220, harm: 15, every: 50, reach: 3000, pace: 110, flight: 3, salvo: 4)
        case .jet: Arms(health: 210, harm: 230, every: 120, reach: 1200, pace: 260, flight: 4)
        case .medic: Arms(health: 150, harm: 14, every: 14, reach: 2900, pace: 85)
        case .engineer: Arms(health: 110, harm: 10, every: 20, reach: 1100, pace: 90)
        case .car: Arms(health: 260, harm: 9, every: 8, reach: 3600, pace: 120, flight: 3)
        default: isMagic ? hero.arms : wildArms
        }
    }
    /// What flies from it to its target.
    var shot: Battle.Shot.Kind { switch self { case .storm: .storm; case .tank: .shell; case .slinger: .stone; case .jet: .missile; case .wyrm: .storm; case .dragon, .mage: .bomb; case .frost, .witch, .necromancer: .storm; case .hunter: .arrow; case .druid: .stone; default: .bullet } }
    public func health(_ rank: Int) -> Int { Rules.grown(arms.health, rank) }
    /// Harm a second (Herbalist and Ambulance: healing a second; the Ram Crew: its one blow at a wall).
    public func harm(_ rank: Int) -> Int { self == .ram ? Rules.grown(arms.harm, rank) : Rules.grown(arms.harm * arms.salvo * 10, rank) * Rules.second / arms.every / 10 }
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

/// The rank of each troop, saved as a plain list.
@propertyWrapper public struct Ranks: Codable, Equatable, Sendable {
    public var wrappedValue: [Int]
    public init(wrappedValue: [Int]) { self.wrappedValue = wrappedValue }
    public init(from d: any Decoder) throws { wrappedValue = Troop.filled(try d.singleValueContainer().decode([Int].self), with: 1) }
    public func encode(to e: any Encoder) throws { var c = e.singleValueContainer(); try c.encode(Troop.written(wrappedValue, without: 1)) }
}

/// So many of each troop and help. Never less than none.
public struct Army: Codable, Equatable, Sendable {
    public private(set) var troops: [Int], helps: [Int]
    public init(_ t: [Troop: Int] = [:], _ h: [Help: Int] = [:]) {
        troops = Troop.allCases.map { max(0, t[$0] ?? 0) }
        helps = Help.allCases.map { max(0, h[$0] ?? 0) }
    }
    public init(from d: any Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        troops = Troop.filled(try c.decode([Int].self, forKey: .troops), with: 0)
        helps = try c.decode([Int].self, forKey: .helps)
    }
    public func encode(to e: any Encoder) throws {
        var c = e.container(keyedBy: CodingKeys.self)
        try c.encode(Troop.written(troops, without: 0), forKey: .troops)
        try c.encode(helps, forKey: .helps)
    }
    private enum CodingKeys: CodingKey { case troops, helps }
    /// Beasts and heroes are never in an army: there are none of them.
    public subscript(_ t: Troop) -> Int { get { troops.indices.contains(t.number) ? troops[t.number] : 0 } set { troops[t.number] = max(0, newValue) } }
    public subscript(_ h: Help) -> Int { get { helps[h.number] } set { helps[h.number] = max(0, newValue) } }
    public var room: Int { Troop.allCases.reduce(0) { $0 + $1.room * self[$1] } }
    public var helpRoom: Int { helps.reduce(0, +) }
    public var count: Int { troops.reduce(0, +) }
    public var price: Int { Troop.allCases.reduce(0) { $0 + $1.price * self[$1] } + Help.allCases.reduce(0) { $0 + $1.price * self[$1] } }
    public var isEmpty: Bool { count == 0 && helpRoom == 0 }
    public var canFight: Bool { Troop.allCases.contains { !$0.heals && self[$0] > 0 } }
    public var isSound: Bool { troops.count == Troop.allCases.count && helps.count == Help.allCases.count && (troops + helps).allSatisfy { (0...1000).contains($0) } }
    public static func + (a: Army, b: Army) -> Army { var c = a; for t in Troop.allCases { c[t] += b[t] }; for h in Help.allCases { c[h] += b[h] }; return c }
}
