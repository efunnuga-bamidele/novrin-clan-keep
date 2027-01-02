// People live in houses, eat, work and are glad or not. Nobody starves and nobody leaves: whatever is missing only means less of a gain.

/// What a village has become. Never lost again.
public enum Age: Int, Codable, CaseIterable, Comparable, Sendable {
    case fortress, village, town, city, country
    public static func < (a: Age, b: Age) -> Bool { a.rawValue < b.rawValue }
    public var name: String { switch self { case .fortress: "Fortress"; case .village: "Village"; case .town: "Town"; case .city: "City"; case .country: "Country" } }
    public var next: Age? { Age(rawValue: rawValue + 1) }
    /// Coins that come with it.
    public var gift: Int { [0, 100, 400, 1500, 6000][rawValue] }
}

/// The Town Hall keeps some of these at a time.
public enum Law: Int, Codable, CaseIterable, Sendable {
    case longDays, freeBread, openGates, marketDays, buildersPay, feasts, craft, peace
    public var name: String {
        switch self { case .longDays: "Long Days"; case .freeBread: "Free Bread"; case .openGates: "Open Gates"; case .marketDays: "Market Days"; case .buildersPay: "Builders’ Pay"; case .feasts: "Feasts"; case .craft: "Guilds"; case .peace: "Quiet Evenings" }
    }
    public var about: String {
        switch self {
        case .longDays: "Everybody works 20% more. Joy falls by 10."
        case .freeBread: "Joy rises by 10. People eat half as much again."
        case .openGates: "New people come twice as fast."
        case .marketDays: "The Market earns 30% more coins."
        case .buildersPay: "Raising takes 15% less time. The Market earns 15% less."
        case .feasts: "Joy rises by 15. The Market earns 25% less."
        case .craft: "Everybody works 10% more."
        case .peace: "Joy rises by 5."
        }
    }
    struct Effect { var work = 0, joy = 0, hunger = 0, coins = 0, haste = 0, guests = 0 }
    var effect: Effect {
        switch self {
        case .longDays: Effect(work: 20, joy: -10); case .freeBread: Effect(joy: 10, hunger: 50); case .openGates: Effect(guests: 100); case .marketDays: Effect(coins: 30)
        case .buildersPay: Effect(coins: -15, haste: 15); case .feasts: Effect(joy: 15, coins: -25); case .craft: Effect(work: 10); case .peace: Effect(joy: 5)
        }
    }
}

extension Kind {
    private static func at(_ a: [Int], _ level: Int) -> Int { a[min(max(level, 1), a.count) - 1] }
    /// Of each kind of goods in a minute, with everybody at work and nothing else to help.
    public static func makes(_ level: Int) -> Int { at([4, 6, 8, 11, 14, 18, 23, 30, 36, 43, 50, 58, 66, 75, 84, 94, 104, 115, 126, 138], level) }
    /// How many people live here.
    public static func homes(_ k: Kind, _ level: Int) -> Int { k == .house ? at([5, 9, 14, 22, 32, 45, 60, 80, 96, 114, 134, 156, 180, 206, 234, 264, 296, 330, 366, 404], level) : k == .keep ? 6 : 0 }
    /// How many people have work here.
    public func places(_ level: Int) -> Int {
        if recipe != nil { return 2 + level / 2 }
        return switch self { case .market, .depot, .harbour, .station, .airfield, .school, .hospital, .powerhouse, .motorpool: 2 + level; case .firehouse, .townhall, .warehouse: 1 + level / 2; default: 0 }
    }
    /// How many people it is enough for.
    public func serves(_ level: Int) -> Int { switch self { case .well: 30 * level; case .park: 30 * level; case .school: 60 * level; case .hospital: 90 * level; default: 0 } }
    public func power(_ level: Int) -> Int { switch self { case .turbine: 6 * level; case .solar: 9 * level; case .powerhouse: 30 * level; default: 0 } }
    /// Power that would be used well here.
    public func draws(_ level: Int) -> Int { recipe != nil ? 2 + level : [.hospital, .school, .market, .station, .airfield, .motorpool].contains(self) ? 3 + level : 0 }
}

/// Everything of a village that only changes when something is built, added up once.
struct Census: Equatable, Sendable {
    var homes = 0, places = 0, wells = 0, parks = 0, schools = 0, hospitals = 0, monument = 0, clean = 0, steam = 0, draws = 0, market = 0, room = 0
    /// By the number of each `Goods`: how much all buildings that make it bring in a minute.
    var makes = [Int](repeating: 0, count: Goods.allCases.count)
    private static let recipes = Dictionary(uniqueKeysWithValues: Recipe.all.map { ($0.kind, $0) })
    init(_ base: Base) {
        for b in base.buildings {
            let k = b.kind, l = b.level
            homes += Kind.homes(k, l); room += Kind.holdsGoods(k, l)
            guard k.isWorld else { continue }
            places += k.places(l); draws += k.draws(l)
            if let r = Self.recipes[k] { makes[r.makes.rawValue] += Kind.makes(l) * (k == .mill && base.isByWater(k, b.at) ? 3 : 2) / 2 }
            switch k {
            case .well: wells += k.serves(l); case .park: parks += k.serves(l); case .school: schools += k.serves(l); case .hospital: hospitals += k.serves(l)
            case .monument: monument = max(monument, l); case .market: market = max(market, l); case .turbine, .solar: clean += k.power(l); case .powerhouse: steam += k.power(l)
            default: break
            }
        }
    }
}

extension Realm {
    /// Seconds of one step of the village's life.
    static let beat = 10.0

    // MARK: Looking

    public var homes: Int { base.buildings.reduce(0) { $0 + Kind.homes($1.kind, $1.level) } }
    public var people: Int { min(homes, Kind.homes(.keep, 1) + (life?.people ?? 0)) }
    public var age: Age { life?.age ?? .fortress }
    public var laws: Set<Law> { life?.laws ?? [] }
    public var isFed: Bool { life?.isFed ?? false }
    func lawful(_ what: KeyPath<Law.Effect, Int>) -> Int { laws.reduce(0) { $0 + $1.effect[keyPath: what] } }

    /// One thing that makes people glad, or work better.
    public struct Cause: Equatable, Sendable, Identifiable {
        public let name: String, has: Int, most: Int, help: String
        public var id: String { name }
    }
    /// What joy is made of. All of it together is 100 without laws.
    public var joyCauses: [Cause] { joys(Census(base)) }
    private func joys(_ c: Census) -> [Cause] {
        let n = max(1, people), kinds = Goods.allCases.count { $0.isFood && have($0) > 0 }
        func part(_ have: Int, _ most: Int) -> Int { min(most, have * most / n) }
        return [Cause(name: "Food for all", has: isFed ? 20 : 0, most: 20, help: "Build Fields, a Mill and a Bakery, or an Orchard."), Cause(name: "Different kinds of food", has: min(24, kinds * 4), most: 24, help: "Six kinds of food are best: bread, fruit, eggs, milk, meat and fish."),
                Cause(name: "Fresh water", has: part(c.wells, 12), most: 12, help: "Build more Wells, or raise them."), Cause(name: "Green places", has: part(c.parks, 12), most: 12, help: "Build more Parks, or raise them."),
                Cause(name: "Health", has: part(c.hospitals, 12), most: 12, help: "Build a Hospital, or raise it."), Cause(name: "Learning", has: part(c.schools, 10), most: 10, help: "Build a School, or raise it."),
                Cause(name: "New clothes", has: have(.cloth) > 0 ? 5 : 0, most: 5, help: "Keep some cloth in store. The Weaver makes it."), Cause(name: "Pride", has: min(5, c.monument), most: 5, help: "Build a Monument, and raise it.")]
    }
    /// From 0 to 100.
    public var joy: Int { joy(Census(base)) }
    private func joy(_ c: Census) -> Int { min(100, max(0, joys(c).reduce(lawful(\.joy)) { $0 + $1.has })) }
    public var workPlaces: Int { Census(base).places }
    /// Made and used well, and the share of it that is there, in hundredths.
    public var power: (made: Int, used: Int) { let c = Census(base); return (c.clean + (have(.coal) > 0 ? c.steam : 0), c.draws) }
    private func powered(_ c: Census) -> Int { c.draws == 0 ? 0 : min(100, (c.clean + (have(.coal) > 0 ? c.steam : 0)) * 100 / c.draws) }
    /// How fast everybody works, in hundredths: half of it even without anybody, up to more than twice as fast.
    public var pace: Int { pace(Census(base)) }
    private func pace(_ c: Census) -> Int {
        let staff = c.places == 0 ? 100 : 50 + 50 * min(people, c.places) / c.places
        return staff * (100 + joy(c) / 2 + min(10, c.schools * 10 / max(1, people)) + powered(c) / 4 + (have(.tools) > 0 ? 10 : 0) + lawful(\.work)) / 100
    }
    /// What the pace is made of, for the window.
    public var paceCauses: [Cause] {
        let c = Census(base)
        return [Cause(name: "Hands at work", has: c.places == 0 ? 50 : 50 * min(people, c.places) / c.places, most: 50, help: "There is more work than people. Build Houses, or raise them."), Cause(name: "Joy", has: joy(c) / 2, most: 50, help: "Glad people work better."),
                Cause(name: "Power", has: powered(c) / 4, most: 25, help: "Build Wind Turbines, Solar Fields or a Power Station."), Cause(name: "Schooling", has: min(10, c.schools * 10 / max(1, people)), most: 10, help: "Build a School, or raise it."),
                Cause(name: "Tools", has: have(.tools) > 0 ? 10 : 0, most: 10, help: "Keep some tools in store. The Toolmaker makes them.")]
    }
    /// What all buildings together could make of it in a minute now.
    public func flow(_ g: Goods) -> Int { let c = Census(base); return c.makes[g.rawValue] * pace(c) * bounty(g) / 10_000 }
    /// Meals all people eat in a minute, in tenths.
    public var hungerTenths: Int { people * 6 * (100 + lawful(\.hunger)) / 1000 }

    public enum Work: Equatable, Sendable {
        case makes(Goods, Int), lacks(Goods), full(Goods), serves(Int), power(Int), noCoal, homes(Int), cut(Lane), ready, none
    }
    /// What a building does just now.
    public func work(_ b: Building) -> Work {
        if let r = b.kind.recipe {
            if let g = r.uses.first(where: { have($0) == 0 }) { return .lacks(g) }
            if have(r.makes) >= goodsRoom { return .full(r.makes) }
            return .makes(r.makes, max(1, Kind.makes(b.level) * (b.kind == .mill && base.isByWater(.mill, b.at) ? 3 : 2) / 2 * pace * bounty(r.makes) / 10_000))
        }
        if b.kind == .powerhouse, have(.coal) == 0 { return .noCoal }
        if b.kind.power(1) > 0 { return .power(b.kind.power(b.level)) }
        if b.kind.serves(1) > 0 { return .serves(b.kind.serves(b.level)) }
        if b.kind == .house { return .homes(Kind.homes(.house, b.level)) }
        if let w = b.kind.way { return base.leads(b, w) ? .ready : .cut(w) }
        return .none
    }

    // MARK: Ages

    /// One thing an age needs.
    public struct Need: Equatable, Sendable, Identifiable { public let text: String, has: Int, of: Int; public var id: String { text }; public var isMet: Bool { has >= of } }
    public func needs(_ a: Age) -> [Need] {
        func one(_ text: String, _ k: Kind...) -> Need { Need(text: text, has: k.contains { base.count($0) > 0 } ? 1 : 0, of: 1) }
        return switch a {
        case .fortress: []
        case .village: [Need(text: "People", has: people, of: 20), Need(text: "Food for all", has: isFed ? 1 : 0, of: 1)]
        case .town: [Need(text: "People", has: people, of: 80), one("A Market", .market), Need(text: "Squares of road", has: base.ground.values.count(where: \.isRoad), of: 20)]
        case .city: [Need(text: "People", has: people, of: 250), one("A Hospital", .hospital), one("Power", .turbine, .solar, .powerhouse), one("A Town Hall", .townhall)]
        case .country: [Need(text: "Settlements that are joined", has: towns.count(where: { $0.way != nil }), of: 3)]
        }
    }
    private mutating func grow(_ out: inout Passed) {
        while let a = age.next, needs(a).allSatisfy(\.isMet) { change { $0.age = a; $0.coins = min(Self.most, $0.coins + a.gift) }; out.age = a; out.coins += a.gift }
    }

    /// What the village beyond the fortress needs next. Nil when nothing of it can be paid for just now.
    var worldAdvice: (what: Advice, text: String)? {
        func can(_ k: Kind) -> Bool { extra(k) == 0 && whyNotBuild(k) == nil && !base.places(k).isEmpty }
        func first(_ k: Kind, _ text: String) -> (what: Advice, text: String)? { base.count(k) == 0 && can(k) ? (.build(k), text) : nil }
        if let a = first(.woodcutter, "Build a Woodcutter. Wood is the beginning of everything beyond the fortress.") ?? first(.house, "Build a House. Where people live, work is done.") ?? first(.farm, "Lay out a Field. People come where there is food.")
            ?? first(.orchard, "Plant an Orchard. Fruit can be eaten at once.") ?? first(.claypit, "Dig a Clay Pit, for the bricks of a town.") { return a }
        if workPlaces > people, can(.house) { return (.build(.house), "There is more work than people. Build another House.") }
        if let a = first(.mill, "Build a Mill, and then a Bakery: grain alone cannot be eaten.") ?? first(.bakery, "Build a Bakery, so that there is bread.") ?? first(.well, "Build a Well. Fresh water makes people glad.") ?? first(.brickworks, "Build a Brickworks. A town is made of bricks.")
            ?? first(.market, "Build a Market. People buy there what is left over, and pay with coins.") { return a }
        for g in Goods.allCases where have(g) == 0 && base.count(g.recipe.kind) == 0 {
            if let a = first(g.recipe.kind, "You have no \(g.name.lowercased()) yet. \(g.from)") { return a }
        }
        return first(.depot, "Build a Depot, and lay a road from it to the edge of the land. Then carts can trade.") ?? first(.park, "Lay out a Park. Everybody likes one.") ?? first(.school, "Build a School. Who learned something works better.")
            ?? first(.hospital, "Build a Hospital. A city needs one.") ?? first(.turbine, "Build a Wind Turbine. With power, everything goes faster.") ?? first(.townhall, "Build a Town Hall, and give your country its laws.")
    }

    // MARK: Laws

    public var lawRoom: Int { level(.townhall) == 0 ? 0 : 1 + level(.townhall) / 2 }
    public mutating func toggle(_ l: Law) throws(Refusal) {
        if laws.contains(l) { change { $0.laws.remove(l) }; return }
        guard laws.count < lawRoom else { throw .laws }
        change { $0.laws.insert(l) }
    }

    /// For pictures and tests.
    public mutating func grant(coins n: Int = 0, stone: Int = 0, honey: Int = 0) { change { $0.coins += n }; giveBack(Kind.Price(stone: stone, honey: honey)) }

    /// How modern the roads are: earth, cobbles, asphalt.
    public var roads: Int { min(2, max(0, age.rawValue - 1)) }

    // MARK: Time

    /// After something was sold: nobody lives, drives or rules where nothing stands.
    mutating func tidy() {
        guard life != nil else { return }
        let most = max(0, homes - Kind.homes(.keep, 1)), ids = Set(base.buildings.map(\.id)), room = lawRoom
        change { l in
            l.people = min(l.people, most)
            // What is on the way comes back unsold
            for r in l.routes where !ids.contains(r.from) { l[r.gives] = min(Self.most, l[r.gives] + r.load) }
            l.routes.removeAll { !ids.contains($0.from) }
            while l.laws.count > room { l.laws.remove(l.laws.max { $0.rawValue < $1.rawValue }!) }
        }
    }
    var isLifeSound: Bool { life.map { l in l.people <= max(0, homes - Kind.homes(.keep, 1)) && l.laws.count <= lawRoom && l.routes.allSatisfy { r in base.building(r.from)?.kind.way != nil } } ?? true }
    /// Life goes on in steps of ten seconds, so that it comes out the same however often it is looked at.
    mutating func live(_ seconds: Double, _ out: inout Passed, isAway: Bool) {
        guard life != nil || base.buildings.contains(where: { $0.kind.isWorld }) else { return }
        let all = (life?.rest ?? 0) + seconds, beats = Int(all / Self.beat)
        change { $0.rest = max(0, min(Self.beat.nextDown, all - Double(beats) * Self.beat)) }
        guard beats > 0 else { return }
        let c = Census(base)
        // Roads do not change on the way, so they are followed once
        let open = routes.isEmpty && towns.allSatisfy({ $0.way == nil }) ? [] : Set(base.buildings.filter { b in b.kind.way.map { base.leads(b, $0) } ?? false }.map(\.id))
        for _ in 0..<beats { beat(c, open, &out, isAway: isAway) }
        grow(&out)
    }
    private mutating func beat(_ c: Census, _ open: Set<Int>, _ out: inout Passed, isAway: Bool) {
        let pace = pace(c), n = people, joy = joy(c)
        var l = life ?? Life()
        // Meals, from what there is most of
        let eaten = l.hunger + n * (100 + lawful(\.hunger)) / 10
        var meals = eaten / 1000
        l.hunger = eaten % 1000
        let hadAny = Goods.allCases.contains { $0.isFood && l[$0] > 0 }
        while meals > 0, let g = Goods.allCases.filter({ $0.isFood && l[$0] > 0 }).max(by: { l[$0] < l[$1] }) { l[g] -= 1; meals -= 1 }
        l.isFed = hadAny && meals == 0
        if c.steam > 0, l[.coal] > 0 { let rest = max(0, l[.coal] * 1000 + l[part: .coal] - c.steam * 6); l[.coal] = rest / 1000; l[part: .coal] = rest % 1000 }
        let calm = calm()
        for r in Recipe.all where c.makes[r.makes.rawValue] > 0 {
            let g = r.makes, all = l[part: g] + c.makes[g.rawValue] * pace * 10 / 6 * (isAway ? 100 : bounty(g)) / 100 * (g.isFromPens ? calm : 1), most = max(0, c.room - l[g]), made = min(all / 1000, r.uses.map { l[$0] }.min() ?? Self.most, most)
            l[part: g] = made < all / 1000 ? 0 : all % 1000
            for u in r.uses { l[u] -= made }
            if made > 0 { l[g] += made; out.goods[g, default: 0] += made }
        }
        // Halfway they come by themselves, and beyond it where there is food
        let most = l.isFed ? c.homes : (c.homes + 1) / 2
        if n < most { l.people += min(most - n, max(1, (most - n) * (100 + joy) / 6000) * (100 + lawful(\.guests)) / 100) }
        if c.market > 0 {
            let all = l.pennies + n * (50 + joy) * (4 + c.market) * (100 + lawful(\.coins)) / 1000, came = all / 1000
            l.pennies = all % 1000; l.coins = min(Self.most, l.coins + came); out.coins += came
        }
        for g in Goods.allCases where l[mood: g] != 0 { l[mood: g] -= l[mood: g].signum() }
        drive(&l, c, open, &out)
        life = l.isEmpty ? nil : l
    }
    /// Coins the Market earns in a minute by itself.
    public var coinFlow: Int { let c = Census(base); return c.market == 0 ? 0 : people * (50 + joy(c)) * (4 + c.market) * (100 + lawful(\.coins)) / 1000 * 6 / 1000 }
}
