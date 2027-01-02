/// What the village is made of beyond the fortress: one row for each kind. Everything else about a `Kind` is in Rules.swift.
public enum Group: String, CaseIterable, Sendable {
    case defence, army, people, food, works, power, trade
    public var name: String { switch self { case .defence: "Defences"; case .army: "Army"; case .people: "People"; case .food: "Food and animals"; case .works: "Materials"; case .power: "Power"; case .trade: "Trade" } }
}

struct Trait: Sendable {
    let name: String, group: Group, size: Int, health: Int
    /// Stone, honey, wood, bricks, steel and tools for the first level, in tenths of `Kind.steps`.
    let price: [Int]
    /// How many there may be at the plain price.
    let plenty: Int, isSingle: Bool, about: String
    init(_ name: String, _ group: Group, _ size: Int, _ health: Int, _ price: [Int], _ plenty: Int, _ isSingle: Bool, _ about: String) {
        self.name = name; self.group = group; self.size = size; self.health = health; self.price = price; self.plenty = plenty; self.isSingle = isSingle; self.about = about
    }
}

extension Kind {
    /// What came with the world, in the order of the lists.
    public static let world: [Kind] = [.flak, .missiles, .radar, .searchlight, .mine, .mortar, .laser, .fence, .hangar, .motorpool, .guildhall, .beastyard, .house, .well, .park, .school, .hospital, .firehouse, .townhall, .monument, .farm, .orchard, .henhouse, .sheepfold, .cowshed, .pigsty, .stable, .fishery, .mill, .bakery, .woodcutter, .claypit, .ironmine, .coalmine, .brickworks, .foundry, .toolsmith, .weaver, .warehouse, .turbine, .solar, .powerhouse, .market, .depot, .harbour, .station, .airfield]
    /// Nil for the kinds of the fortress.
    var trait: Trait? { Self.traits[self] }
    public var isWorld: Bool { Self.traits[self] != nil }
    /// Stands only beside water.
    public var needsWater: Bool { self == .fishery || self == .harbour }
    /// Set like a wall, one square at a time.
    public var isWall: Bool { self == .wall || self == .fence }
    public var group: Group {
        if let t = trait { return t.group }
        return isDefence || self == .wall ? .defence : [.quarry, .hive, .stoneyard, .cellar].contains(self) ? .works : .army
    }
    private static let traits: [Kind: Trait] = [
        .flak: Trait("Flak Gun", .defence, 2, 390, [10, 0, 0, 0, 0, 0], 3, false, "Shells that burst among flyers, far up and again and again. Cannot aim at walkers."),
        .missiles: Trait("Missile Battery", .defence, 2, 360, [14, 0, 0, 0, 0, 0], 2, false, "One missile after another that follows a flyer wherever it goes. Very hard, very far, and slow. Cannot aim at walkers."),
        .radar: Trait("Radar", .defence, 2, 300, [8, 3, 0, 0, 0, 0], 1, false, "Does not shoot. Every defence close to it reaches farther."),
        .searchlight: Trait("Searchlight", .defence, 2, 300, [6, 2, 0, 0, 0, 0], 1, false, "Lights up what comes near: whoever stands in its light takes more harm from everything."),
        .mine: Trait("Mine", .defence, 1, 60, [2, 0, 0, 0, 0, 0], 8, false, "Lies in the ground, and nobody sees it. Goes off once under walkers, and lies there again after the fight."),
        .mortar: Trait("Mortar", .defence, 2, 360, [12, 0, 0, 0, 0, 0], 2, false, "Throws a shell very far and high, over walls and houses, on to whole groups on the ground. Blind close by."),
        .laser: Trait("Laser Tower", .defence, 2, 430, [13, 4, 0, 0, 0, 0], 2, false, "A ray that goes through everybody in its line, on the ground and in the air."),
        .fence: Trait("Electric Fence", .defence, 1, 0, [0, 0, 0, 0, 0, 0], 0, false, "A wall under power. Whoever strikes it gets a stroke back. Set it on a free square, or on a wall that stands."),
        .hangar: Trait("Air Base", .army, 3, 380, [9, 7, 0, 0, 0, 0], 1, true, "Each level brings something new for the air: Helicopter, then Fighter Jet. When raiders come it sends its own against them."),
        .motorpool: Trait("Motor Pool", .army, 3, 380, [9, 5, 0, 0, 3, 0], 1, false, "Sends Armed Cars against raiders, more as it is raised, and Tanks from level 5. Cars drive faster on roads."),
        .guildhall: Trait("Guild Hall", .army, 3, 420, [10, 8, 4, 0, 0, 0], 1, true, "Heroes live here. Each level brings another one, and lets all of them rise further."),
        .beastyard: Trait("Beast Yard", .army, 3, 480, [12, 6, 4, 0, 0, 0], 1, true, "Beasts that the Tamer has made friends with live here, and help to defend the village. Each level has room for another one."),
        .house: Trait("House", .people, 2, 240, [6, 0, 0, 0, 0, 0], 12, false, "People live here. From a cottage of clay to a tower of glass, as it is raised."),
        .well: Trait("Well", .people, 1, 200, [4, 0, 0, 0, 0, 0], 3, false, "Water for everybody near. Healthy people work better."),
        .park: Trait("Park", .people, 2, 160, [4, 2, 0, 0, 0, 0], 4, false, "Trees, benches and a pond. People like to live near it."),
        .school: Trait("School", .people, 3, 330, [7, 4, 3, 0, 0, 0], 2, false, "People who learned something make more of everything."),
        .hospital: Trait("Hospital", .people, 3, 360, [8, 6, 0, 3, 0, 0], 1, false, "Keeps people healthy, and sends out Ambulances in a fight."),
        .firehouse: Trait("Fire Station", .people, 3, 360, [8, 3, 2, 0, 0, 0], 1, false, "After a raid what was broken stands again sooner, and the village loses less."),
        .townhall: Trait("Town Hall", .people, 3, 600, [10, 6, 4, 0, 0, 0], 1, true, "Here the country is run: laws for everybody, one more with each second level."),
        .monument: Trait("Monument", .people, 2, 500, [20, 10, 0, 4, 2, 0], 1, false, "Good for nothing but pride, and that is a lot."),
        .farm: Trait("Field", .food, 3, 120, [3, 2, 0, 0, 0, 0], 5, false, "Grain, green in spring and golden before the harvest."),
        .orchard: Trait("Orchard", .food, 3, 160, [4, 2, 0, 0, 0, 0], 3, false, "Apples, pears and plums."),
        .henhouse: Trait("Hen House", .food, 2, 160, [3, 2, 0, 0, 0, 0], 2, false, "Hens, and eggs every day."),
        .sheepfold: Trait("Sheepfold", .food, 3, 180, [4, 3, 0, 0, 0, 0], 2, false, "Sheep. Their wool becomes cloth."),
        .cowshed: Trait("Cow Shed", .food, 3, 220, [5, 4, 0, 0, 0, 0], 2, false, "Cows on a meadow, and milk."),
        .pigsty: Trait("Pigsty", .food, 2, 180, [4, 3, 0, 0, 0, 0], 2, false, "Pigs in the mud, as pigs like it."),
        .stable: Trait("Stable", .food, 3, 240, [6, 4, 0, 0, 0, 0], 1, false, "Horses. Carts and wagons go faster with them."),
        .fishery: Trait("Fishing Hut", .food, 2, 200, [5, 0, 0, 0, 0, 0], 2, false, "Fish out of the river. Stands beside water."),
        .mill: Trait("Mill", .food, 2, 260, [7, 0, 2, 0, 0, 0], 2, false, "Makes flour out of grain. Beside water it works half as fast again."),
        .bakery: Trait("Bakery", .food, 2, 260, [6, 2, 2, 0, 0, 0], 2, false, "Bread out of flour. Everybody likes bread."),
        .woodcutter: Trait("Woodcutter", .works, 2, 200, [4, 0, 0, 0, 0, 0], 3, false, "Fells trees at the edge of the land, and plants new ones."),
        .claypit: Trait("Clay Pit", .works, 2, 180, [4, 0, 0, 0, 0, 0], 2, false, "Clay for bricks."),
        .ironmine: Trait("Iron Mine", .works, 2, 280, [7, 0, 2, 0, 0, 0], 2, false, "Ore out of the hill."),
        .coalmine: Trait("Coal Mine", .works, 2, 280, [7, 0, 2, 0, 0, 0], 2, false, "Coal for the Foundry and the Power Station."),
        .brickworks: Trait("Brickworks", .works, 3, 320, [7, 2, 3, 0, 0, 0], 2, false, "Burns clay to bricks."),
        .foundry: Trait("Foundry", .works, 3, 380, [9, 3, 3, 3, 0, 0], 2, false, "Steel out of iron and coal."),
        .toolsmith: Trait("Toolmaker", .works, 2, 280, [6, 3, 2, 0, 0, 0], 1, false, "Tools out of wood and steel. Whoever has tools works faster. Its Engineers go along on a raid."),
        .weaver: Trait("Weaver", .works, 2, 240, [5, 3, 2, 0, 0, 0], 1, false, "Cloth out of wool."),
        .warehouse: Trait("Warehouse", .works, 3, 360, [7, 0, 2, 0, 0, 0], 2, false, "Room for more of all goods."),
        .turbine: Trait("Wind Turbine", .power, 2, 260, [5, 0, 0, 0, 2, 0], 3, false, "Power out of wind."),
        .solar: Trait("Solar Field", .power, 3, 180, [4, 0, 0, 0, 2, 2], 3, false, "Power out of the sun. Quiet and clean."),
        .powerhouse: Trait("Power Station", .power, 3, 460, [9, 0, 0, 4, 3, 0], 1, false, "Much power out of coal."),
        .market: Trait("Market", .trade, 3, 260, [6, 3, 2, 0, 0, 0], 1, false, "People buy here what is left over, and pay with coins. Raises trade with others."),
        .depot: Trait("Depot", .trade, 3, 300, [6, 3, 3, 0, 0, 0], 1, false, "Carts, then wagons, then lorries, as it is raised. They carry goods on roads to other places."),
        .harbour: Trait("Harbour", .trade, 3, 340, [8, 3, 4, 0, 0, 0], 1, false, "Boats, then ships. Much room, not fast. Stands beside water."),
        .station: Trait("Railway Station", .trade, 4, 420, [10, 4, 0, 4, 4, 0], 1, false, "Trains: much, and fast."),
        .airfield: Trait("Airport", .trade, 4, 380, [12, 6, 0, 4, 6, 2], 1, false, "Aircraft: the fastest of all, to every place."),
    ]
}

/// What is made, carried and sold. New ones only at the end: files hold them by their number.
public enum Goods: Int, Codable, CaseIterable, Sendable {
    case wood, clay, iron, coal, bricks, steel, tools, wool, cloth, grain, flour, bread, fruit, eggs, milk, meat, fish
    public var name: String { switch self { case .wood: "Wood"; case .clay: "Clay"; case .iron: "Iron"; case .coal: "Coal"; case .bricks: "Bricks"; case .steel: "Steel"; case .tools: "Tools"; case .wool: "Wool"; case .cloth: "Cloth"; case .grain: "Grain"; case .flour: "Flour"; case .bread: "Bread"; case .fruit: "Fruit"; case .eggs: "Eggs"; case .milk: "Milk"; case .meat: "Meat"; case .fish: "Fish" } }
    /// Can be eaten as it is.
    public var isFood: Bool { switch self { case .bread, .fruit, .eggs, .milk, .meat, .fish: true; default: false } }
}

/// What lies on the ground of a square instead of grass. New ones only at the end.
public enum Ground: Int, Codable, CaseIterable, Sendable {
    case water, road, rail, bridge, railBridge
    /// Walkers wade through it slowly.
    public var isWet: Bool { self == .water }
    public var isRoad: Bool { self == .road || self == .bridge }
    public var isRail: Bool { self == .rail || self == .railBridge }
    public var isWater: Bool { self == .water || self == .bridge || self == .railBridge }
}
