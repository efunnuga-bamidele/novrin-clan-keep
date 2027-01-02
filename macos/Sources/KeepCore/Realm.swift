/// Everything of the player that counts. All of it lies in one file, so nothing can be half done.
public struct Realm: Codable, Equatable, Sendable {
    public private(set) var stone = 320, honey = 160
    private var stonePart = 0.0, honeyPart = 0.0
    public internal(set) var base: Base
    /// Goods and coins. Nil in villages from before 1.0.0.
    var life: Life?
    private var nextID = 100
    public struct Job: Codable, Equatable, Sendable {
        public enum What: Codable, Equatable, Sendable { case building(Int), troop(Troop) }
        public let what: What
        public var left: Double
        public let whole: Double
        public var part: Double { whole > 0 ? min(1, max(0, 1 - left / whole)) : 1 }
    }
    public private(set) var jobs: [Job] = []
    /// Crews that were hired, and buildings all crews have raised so far. Nil in villages from before there was hiring.
    private var hands: Hands?
    private struct Hands: Codable, Equatable, Sendable { var hired = 0, works = 0 }
    @Ranks public private(set) var ranks = Troop.allCases.map { _ in 1 }
    public private(set) var army = Army(), last = Army()
    /// Written only when the army stays out of it.
    private var armyRests: Bool?
    /// The army fights beside the towers when raiders come. Nobody is lost by it.
    public var doesArmyDefend: Bool { get { armyRests != true } set { armyRests = newValue ? nil : true } }
    /// For each village of the campaign: 1 the Keep, 2 all defences, 4 everything.
    public private(set) var stars: [Int] = []
    public internal(set) var raid: Raid?
    /// Counts battles, so each has its own number.
    public internal(set) var battles = 0
    /// See Beasts.swift.
    public internal(set) var wild: Wild?
    /// See Heroes.swift. Nil until the first one is called.
    public internal(set) var heroes: [Hero]?
    /// See Companions.swift. Nil until the first one is tamed.
    public internal(set) var companions: [Companion]?
    /// Optional so villages saved before festivals remain readable.
    public private(set) var festival: Festival?
    /// See Feasts.swift and Tales.swift. Nil until `syncFeast` and `wander` are called.
    public internal(set) var feast: Feast?
    public internal(set) var tales: Tales?
    /// Seconds since 1970, when time was last added up.
    private var seen: Double?
    /// Nil in villages from before there were seasons, until time goes on.
    public private(set) var sky: Sky?
    /// Seconds of play until raiders come, their strength in hundredths, and how often the village held and fell.
    public private(set) var untilAttack = 600.0, heat = 55, held = 0, fell = 0

    /// Where a battle is fought.
    public enum Target: Codable, Equatable, Sendable {
        case village(Int), endless(number: Int, strength: Int), home
        public var isSound: Bool {
            switch self { case .village(let n): (1...Campaign.villages.count).contains(n); case .endless(let n, let s): Endless.numbers.contains(n) && (1...Rules.top).contains(s); case .home: true }
        }
    }
    /// A battle that is going on.
    public struct Raid: Codable, Equatable, Sendable {
        public let id: Int, target: Target
        public var replay: Replay
    }

    public static let mostCrews = 8
    public static let mostAway = 8 * 3600.0, wallPrice = Kind.wall.price(1).stone, most = 1_000_000_000

    public struct Festival: Codable, Equatable, Sendable {
        public let week: Int, startingStars: Int, startingHolds: Int
        public fileprivate(set) var raids = 0
        public fileprivate(set) var claimed: Set<Int> = []
        public var name: String { ["Harvest Fair", "Lantern Week", "Highland Gathering", "Spring Revel"][week % 4] }
        /// Until about the year 2084. A clock beyond that is wrong, and brings no festival.
        static let weeks = 0...6000
        public static let goals = [3, 2, 1]
        public static let titles = ["Bring buildings down in raids", "Earn new stars", "Hold the Keep"]
        public static let rewards = [Purse(stone: 120, honey: 80), Purse(stone: 180, honey: 100), Purse(stone: 220, honey: 140)]
    }

    /// Weeks start on Monday in UTC. Progress starts when this version first opens the week.
    @discardableResult public mutating func syncFestival(at time: Double) -> Bool {
        guard time.isFinite, time >= 0, time < 4_000_000_000 else { return false }
        let week = (Int(time / 86400) + 3) / 7
        guard Festival.weeks.contains(week) else { return false }
        // A clock set back by up to a week does not take a festival away, and none can be had twice by it. One further back was wrong before
        if let f = festival, (week...week + 1).contains(f.week) { return false }
        festival = Festival(week: week, startingStars: allStars, startingHolds: held)
        return true
    }
    public func festivalProgress(_ index: Int) -> Int {
        guard let f = festival, Festival.goals.indices.contains(index) else { return 0 }
        let values = [f.raids, max(0, allStars - f.startingStars), max(0, held - f.startingHolds)]
        return min(Festival.goals[index], values[index])
    }
    @discardableResult public mutating func claimFestival(_ index: Int) -> Bool {
        guard var f = festival, Festival.goals.indices.contains(index), !f.claimed.contains(index), festivalProgress(index) >= Festival.goals[index] else { return false }
        let gift = Festival.rewards[index]
        giveBack(stone: gift.stone, honey: gift.honey)
        f.claimed.insert(index); festival = f
        return true
    }

    /// A new village.
    public init() {
        base = Base(buildings: [Building(id: 1, .keep, 1, at: Spot(14, 14)), Building(id: 2, .quarry, 1, at: Spot(10, 12)), Building(id: 3, .hive, 1, at: Spot(10, 17)),
                                Building(id: 4, .green, 1, at: Spot(20, 17)), Building(id: 5, .drill, 1, at: Spot(20, 12))])
    }

    // MARK: Looking

    public var level: Int { base.keepLevel }
    public func level(_ k: Kind) -> Int { base.buildings.filter { $0.kind == k }.map(\.level).max() ?? 0 }
    public var stoneRoom: Int { room(.stoneyard) }
    public var honeyRoom: Int { room(.cellar) }
    private func room(_ store: Kind) -> Int { base.buildings.reduce(0) { $0 + ($1.kind == .keep || $1.kind == store ? Kind.holds($1.kind, $1.level) : 0) } }
    /// A minute.
    public var stoneFlow: Int { base.buildings.reduce(0) { $0 + ($1.kind == .quarry ? Kind.brings($1.level) : 0) } }
    public var honeyFlow: Int { base.buildings.reduce(0) { $0 + ($1.kind == .hive ? Kind.brings($1.level) : 0) } }
    /// The most an army can be, however many greens and huts there are. `Setup.isSound` and the orders of a battle rely on it.
    static let mostTroops = 400, mostHelps = 40
    public var troopRoom: Int { min(Self.mostTroops, allRoom(.green)) }
    public var helpRoom: Int { min(Self.mostHelps, allRoom(.hut)) }
    private func allRoom(_ k: Kind, without id: Int? = nil) -> Int {
        base.buildings.reduce(0) { $0 + ($1.kind == k && $1.id != id ? k == .green ? Kind.room($1.level) : Kind.helpRoom($1.level) : 0) }
    }
    public func knows(_ t: Troop) -> Bool { level(t.school) >= t.yard }
    /// What is missing for a troop nobody can train yet.
    public static func missing(_ t: Troop) -> Refusal { switch t.school { case .drill: .yard(t.yard); case .works: .works(t.yard); default: .build(t.school, t.yard) } }
    public var topRank: Int { level(.smithy) + 1 }
    public func job(_ id: Int) -> Job? { jobs.first { $0.what == .building(id) } }
    public var troopJob: (troop: Troop, job: Job)? { for j in jobs { if case .troop(let t) = j.what { return (t, j) } }; return nil }
    public var crews: Int { 2 + (hands?.hired ?? 0) }
    /// In a village from before there was hiring, what stands there tells it.
    public var worksDone: Int { hands?.works ?? base.buildings.reduce(0) { $0 + $1.level - 1 } }
    /// Works it takes for each degree of skill, and what each degree takes off the time, in hundredths.
    public static let skills = [0, 10, 30, 70, 150, 300], skillNames = ["Learners", "Helpers", "Craftsmen", "Experts", "Masters", "Grand masters"]
    public var skill: Int { Self.skills.lastIndex { worksDone >= $0 } ?? 0 }
    public func time(_ seconds: Int) -> Int { seconds * (100 - 8 * skill) * (100 - lawful(\.haste)) / 10_000 }
    /// What the next crew costs: 400 honey and 200 stone, and twice as much each time.
    public var crewPrice: Kind.Price? { crews < Self.mostCrews ? Kind.Price(stone: 200 << (crews - 2), honey: 400 << (crews - 2)) : nil }
    public var whyNotHire: Refusal? {
        guard let p = crewPrice else { return .crewsAll }
        do throws(Refusal) { try check(p); return nil } catch { return error }
    }
    public mutating func hire() throws(Refusal) {
        if let r = whyNotHire { throw r }
        try pay(crewPrice!)
        hands = Hands(hired: (hands?.hired ?? 0) + 1, works: worksDone)
    }
    public var crewsFree: Int { crews - jobs.count { if case .building = $0.what { true } else { false } } }
    public func starCount(_ village: Int) -> Int { stars.indices.contains(village - 1) ? stars[village - 1].nonzeroBitCount : 0 }
    public var allStars: Int { stars.reduce(0) { $0 + $1.nonzeroBitCount } }
    /// The first is always open, each other one when the one before has a star.
    public func isOpen(_ village: Int) -> Bool { village == 1 || (Campaign.villages.indices.contains(village - 1) && starCount(village - 1) > 0) }
    public var nextVillage: Int? { Campaign.villages.first { starCount($0.id) == 0 }?.id }

    // MARK: Building

    public enum Refusal: Error, Equatable, Sendable {
        case stone(Int), honey(Int), stores, crews, smithy, keep(Int), yard(Int), works(Int), build(Kind, Int), forge(Int), top, place, room, unknown, count, busy, full, hut, last, work, home, ranks, land, army, school, forging, crewsAll, goods(Goods, Int), goodsRoom, water, shore, coins(Int), market, laws, routes, way(Lane), town, heroes, tamer, wild, yardFull, companions, hero(Troop)
        public var text: String {
            switch self {
            case .stone(let n): "You need \(n) more stone. Quarries and raids bring it."
            case .honey(let n): "You need \(n) more honey. Hives and raids bring it."
            case .goods(let g, let n): "You need \(n) more \(g.name.lowercased()). \(g.from)"
            case .goodsRoom: "Your stores cannot hold that much of these goods. Raise the Keep, or build a Warehouse."
            case .water: "A Fishing Hut or a Harbour needs this water."
            case .coins(let n): "You need \(n) more coins. The Market and trade bring them."
            case .market: "This needs a Market."
            case .laws: "The Town Hall cannot keep more laws than this. Raise it, or take one back."
            case .routes: "All of its vehicles are on the way. Raise it, and it has more."
            case .way(let w): w.missing
            case .town: "Found this place first."
            case .shore: "This stands beside water. Lay some water first."
            case .stores: "Your stores cannot hold that much. Raise the Keep, or build more Stoneyards and Honey Cellars."
            case .crews: "All crews are at work. You can hire another one."
            case .crewsAll: "You have all the crews there are."
            case .smithy: "The Smithy is at work on another troop."
            case .keep(let n): "This needs a Keep of level \(n)."
            case .yard(let n): "This needs a Drill Yard of level \(n)."
            case .works(let n): "This needs Iron Works of level \(n)."
            case .build(let k, let n): "This needs \("AEIOU".contains(k.name.first!) ? "an" : "a") \(k.name) of level \(n)."
            case .forge(let n): "This needs a Smithy of level \(n)."
            case .top: "This is as good as it gets. More land, more buildings and the towns of the country can still grow."
            case .place: "There is no room here."
            case .room: "There is no more room. Muster Greens hold troops, the Herb Hut holds helps."
            case .unknown: "This cannot be done."
            case .count: "One of these is enough."
            case .busy: "Your troops are out on a raid."
            case .full: "A village cannot hold more than this."
            case .hut: "This needs a Herb Hut."
            case .last: "The village cannot do without this one."
            case .work: "It is being raised. Wait until that is done."
            case .home: "Send some of your army home first. Without this there is no room for all of it."
            case .ranks: "Your troops owe their ranks to the Smithy."
            case .land: "All the land is yours already."
            case .army: "An army cannot be larger than this."
            case .school: "Some of your army comes from here. Send those troops home first."
            case .heroes: "Heroes live here. The Guild Hall stays."
            case .tamer: "Only the Tamer can do that. Call the Tamer in the Guild Hall."
            case .wild: "None of these was beaten when beasts were last driven off."
            case .yardFull: "The Beast Yard is full. Let a companion go first."
            case .companions: "Companions live here. Let them go first."
            case .hero(let t): "This needs the \(t.hero.title). Heroes are called in the Guild Hall."
            case .forging: "The Smithy is at work. Wait until that is done."
            }
        }
    }
    func check(_ p: Kind.Price) throws(Refusal) {
        if (stone < p.stone && p.stone > stoneRoom) || (honey < p.honey && p.honey > honeyRoom) { throw .stores }
        if p.goods.contains(where: { have($0) < $1 && $1 > goodsRoom }) { throw .goodsRoom }
        if stone < p.stone { throw .stone(p.stone - stone) }
        if honey < p.honey { throw .honey(p.honey - honey) }
        // Always the same one first: a dictionary has no order
        for g in Goods.allCases { if let n = p.goods[g], have(g) < n { throw .goods(g, n - have(g)) } }
    }
    mutating func pay(_ p: Kind.Price) throws(Refusal) {
        try check(p)
        stone -= p.stone; honey -= p.honey
        if !p.goods.isEmpty { change { for (g, n) in p.goods { $0[g] -= n } } }
    }
    /// What was paid comes back whole, also when the stores are full.
    private mutating func giveBack(stone s: Int = 0, honey h: Int = 0) { stone = min(Self.most, stone + s); honey = min(Self.most, honey + h) }
    mutating func giveBack(_ p: Kind.Price) {
        giveBack(stone: p.stone, honey: p.honey)
        if !p.goods.isEmpty { change { for (g, n) in p.goods { $0[g] = min(Self.most, $0[g] + n) } } }
    }
    /// What is won fills the stores and no more. Gives back what found room.
    private mutating func store(_ p: Purse) -> Purse {
        let s = min(p.stone, max(0, stoneRoom - stone)), h = min(p.honey, max(0, honeyRoom - honey))
        stone += s; honey += h
        return Purse(stone: s, honey: h)
    }

    public func whyNotBuild(_ k: Kind) -> Refusal? {
        if k.isSingle, base.count(k) > 0 { return .count }
        if k == .guildhall, level < 5 { return .keep(5) }
        if k == .beastyard, level < Rules.yardKeep { return .keep(Rules.yardKeep) }
        if k.isWall ? base.walls.count >= Base.mostWalls : base.buildings.count >= Base.mostBuildings { return .full }
        if (k == .green && troopRoom == Self.mostTroops) || (k == .hut && helpRoom == Self.mostHelps) { return .army }
        if k.needsWater, !base.ground.values.contains(where: \.isWater) { return .shore }
        do throws(Refusal) { try check(price(k)); return nil } catch { return error }
    }
    /// How many more there would be than the Keep provides for, with a new one. Walls cost the same always.
    public func extra(_ k: Kind) -> Int { k.isWall ? 0 : max(0, base.count(k) + 1 - (k.trait?.plenty ?? k.count(keep: level))) }
    /// What a new one costs now: for each one beyond what the Keep provides for, half the plain price more.
    public func price(_ k: Kind) -> Kind.Price {
        var p = k.price(1)
        let part = 100 + 50 * extra(k)
        p.stone = p.stone * part / 100; p.honey = p.honey * part / 100; p.goods = p.goods.mapValues { $0 * part / 100 }
        return p
    }
    /// A new building stands at once.
    @discardableResult public mutating func build(_ k: Kind, at: Spot) throws(Refusal) -> Int {
        if let r = whyNotBuild(k) { throw r }
        // A wall that stands becomes a fence, and its stone comes back
        if k == .fence, base.walls.contains(at), !base.live.contains(at) { try pay(price(k)); base.live.insert(at); giveBack(Kind.wall.price(1)); return 0 }
        guard base.fits(k, at: at) else { throw k.needsWater && !base.isByWater(k, at) ? .shore : .place }
        try pay(price(k))
        if k.isWall { base.walls.insert(at); if k == .fence { base.live.insert(at) }; return 0 }
        nextID += 1
        base.buildings.append(Building(id: nextID, k, 1, at: at))
        return nextID
    }

    /// For pictures and tests: changes the land without paying.
    public mutating func paint(_ change: (inout Base) -> Void) { change(&base) }

    // MARK: Selling

    /// Half of the plain price of all its levels. Less than what was paid, so that buying and selling brings nothing.
    public static func worth(_ b: Building) -> Purse {
        let all = (1...max(1, b.level)).map(b.kind.price)
        return Purse(stone: all.reduce(0) { $0 + $1.stone } / 2, honey: all.reduce(0) { $0 + $1.honey } / 2)
    }
    /// The goods that come back with it, half of all that went into it.
    public static func worthGoods(_ b: Building) -> [Goods: Int] {
        (1...max(1, b.level)).map { b.kind.price($0).goods }.reduce(into: [:]) { $0.merge($1, uniquingKeysWith: +) }.mapValues { $0 / 2 }.filter { $0.value > 0 }
    }
    public func whyNotSell(_ id: Int) -> Refusal? {
        guard let b = base.building(id) else { return .unknown }
        if b.kind == .keep || ([.quarry, .hive, .green, .drill].contains(b.kind) && base.count(b.kind) == 1) { return .last }
        guard raid == nil else { return .busy }
        guard job(id) == nil else { return .work }
        switch b.kind {
        case .green where army.room > allRoom(.green, without: id), .hut where army.helpRoom > allRoom(.hut, without: id): return .home
        case .guildhall where heroes != nil: return .heroes
        case .beastyard where companions != nil: return .companions
        case .smithy:
            if troopJob != nil { return .forging }
            if ranks.contains(where: { $0 > 1 }) { return .ranks }
        default:
            // Another one of the same kind may be as good a school
            let other = base.buildings.reduce(0) { $1.kind == b.kind && $1.id != id ? max($0, $1.level) : $0 }
            func isLost(_ t: Troop) -> Bool { t.school == b.kind && t.yard > other }
            if let t = troopJob?.troop, isLost(t) { return .forging }
            if Troop.allCases.contains(where: { isLost($0) && army[$0] > 0 }) { return .school }
        }
        return nil
    }
    @discardableResult public mutating func sell(_ id: Int) throws(Refusal) -> Purse {
        if let r = whyNotSell(id) { throw r }
        let b = base.building(id)!, worth = Self.worth(b)
        base.buildings.removeAll { $0.id == id }
        giveBack(Kind.Price(stone: worth.stone, honey: worth.honey, goods: Self.worthGoods(b)))
        tidy()
        return worth
    }

    // MARK: More land

    static let landPrices = [Kind.Price(stone: 1200, honey: 600), Kind.Price(stone: 3000, honey: 1500), Kind.Price(stone: 6000, honey: 3000)]
        + [10_000, 14_000, 20_000, 28_000, 38_000, 50_000, 64_000, 80_000, 98_000].map { Kind.Price(stone: $0, honey: $0 / 2) }
    /// What the next strip of land costs. Nil when there is no more.
    public var landPrice: Kind.Price? { Self.landPrices.indices.contains(base.grown) ? Self.landPrices[base.grown] : nil }
    public var whyNotEnlarge: Refusal? {
        guard let p = landPrice else { return .land }
        do throws(Refusal) { try check(p); return nil } catch { return error }
    }
    /// Two more squares on every side. Everything stays where it is.
    public mutating func enlarge() throws(Refusal) {
        if let r = whyNotEnlarge { throw r }
        try pay(landPrice!)
        base.grown += 1
    }

    // MARK: Raising

    public func whyNotRaise(_ id: Int) -> Refusal? {
        guard let b = base.building(id), job(id) == nil else { return .unknown }
        guard b.level < b.kind.top(keep: Rules.top) else { return .top }
        if b.kind != .keep, b.level >= b.kind.top(keep: level) { return .keep((level...Rules.top).first { b.kind.top(keep: $0) > b.level } ?? Rules.top) }
        do throws(Refusal) { try check(b.kind.price(b.level + 1)) } catch { return error }
        return crewsFree > 0 ? nil : .crews
    }
    /// The building goes on working while it is raised.
    public mutating func raise(_ id: Int) throws(Refusal) {
        if let r = whyNotRaise(id) { throw r }
        let b = base.building(id)!, p = b.kind.price(b.level + 1)
        try pay(p)
        jobs.append(Job(what: .building(id), left: Double(time(p.time)), whole: Double(time(p.time))))
    }
    public var wallPrice: Kind.Price { Kind.wallSteps[min(base.wallLevel, Rules.top - 1)] }
    public var whyNotRaiseWalls: Refusal? {
        guard base.wallLevel < Rules.top else { return .top }
        guard base.wallLevel < level else { return .keep(base.wallLevel + 1) }
        do throws(Refusal) { try check(wallPrice); return nil } catch { return error }
    }
    /// All of them at once.
    public mutating func raiseWalls() throws(Refusal) {
        if let r = whyNotRaiseWalls { throw r }
        try pay(wallPrice)
        base.wallLevel += 1
    }
    public mutating func move(_ id: Int, to: Spot) throws(Refusal) {
        guard let n = base.buildings.firstIndex(where: { $0.id == id }) else { throw .unknown }
        guard base.fits(base.buildings[n].kind, at: to, without: id) else { throw .place }
        base.buildings[n].at = to
    }
    /// A piece of wall or fence is taken away for its full price.
    public mutating func removeWall(_ s: Spot) { if base.walls.remove(s) != nil { giveBack((base.live.remove(s) == nil ? Kind.wall : .fence).price(1)) } }
    /// Takes over a planned village: the same buildings at other places, and no more walls than there are.
    public mutating func take(plan: Base) throws(Refusal) {
        // Only places are taken over. A building may have been raised since the plan was begun
        func bare(_ b: Base) -> [Int: Kind] { Dictionary(b.buildings.map { ($0.id, $0.kind) }) { a, _ in a } }
        guard plan.isSound, plan.grown == base.grown, bare(plan) == bare(base), plan.buildings.count == base.buildings.count, plan.walls.count <= base.walls.count, plan.live.count <= base.live.count else { throw .unknown }
        // Water and roads may have been laid since, and stay as they are
        var new = base
        for n in new.buildings.indices { new.buildings[n].at = plan.building(new.buildings[n].id)!.at }
        new.walls = plan.walls; new.live = plan.live
        guard new.isSound, new.isWatered else { throw .place }
        giveBack(stone: (base.walls.count - new.walls.count) * Self.wallPrice, honey: (base.live.count - new.live.count) * Kind.fence.price(1).honey)
        base = new
    }

    // MARK: Troops

    public func whyNotTrain(_ t: Troop) -> Refusal? {
        guard raid == nil else { return .busy }
        guard knows(t) else { return Self.missing(t) }
        guard army.room + t.room <= troopRoom else { return troopRoom == Self.mostTroops ? .army : .room }
        return honey < t.price ? .honey(t.price - honey) : nil
    }
    public func whyNotTrain(_ h: Help) -> Refusal? {
        guard raid == nil else { return .busy }
        guard helpRoom > 0 else { return .hut }
        guard army.helpRoom < helpRoom else { return helpRoom == Self.mostHelps ? .army : .room }
        return honey < h.price ? .honey(h.price - honey) : nil
    }
    public mutating func train(_ t: Troop) throws(Refusal) { if let r = whyNotTrain(t) { throw r }; honey -= t.price; army[t] += 1; celebrate(trained: 1) }
    public mutating func train(_ h: Help) throws(Refusal) { if let r = whyNotTrain(h) { throw r }; honey -= h.price; army[h] += 1 }
    public mutating func dismiss(_ t: Troop) { if raid == nil, army[t] > 0 { army[t] -= 1; giveBack(honey: t.price); celebrate(trained: -1) } }
    public mutating func dismiss(_ h: Help) { if raid == nil, army[h] > 0 { army[h] -= 1; giveBack(honey: h.price) } }
    /// Trains what is missing of the army of the last raid, as far as room and honey allow. Gives back how many came.
    @discardableResult public mutating func trainAgain() -> Int {
        var came = 0
        for t in Troop.allCases { while army[t] < last[t], (try? train(t)) != nil { came += 1 } }
        for h in Help.allCases { while army[h] < last[h], (try? train(h)) != nil { came += 1 } }
        return came
    }
    public func whyNotRaise(_ t: Troop) -> Refusal? {
        guard knows(t) else { return Self.missing(t) }
        let r = ranks[t.number]
        guard r < Rules.top else { return .top }
        guard level(.smithy) > 0, r < topRank else { return .forge(r) }
        guard troopJob == nil else { return .smithy }
        do throws(Refusal) { try check(Troop.rankPrice(r + 1)); return nil } catch { return error }
    }
    public mutating func raise(_ t: Troop) throws(Refusal) {
        if let r = whyNotRaise(t) { throw r }
        let p = Troop.rankPrice(ranks[t.number] + 1)
        try pay(p)
        jobs.append(Job(what: .troop(t), left: Double(p.time), whole: Double(p.time)))
    }

    // MARK: Time

    public struct Passed: Equatable, Sendable {
        public var done: [Job.What] = [], stone = 0, honey = 0, seconds = 0.0
        /// What was made and came in, and an age that began.
        public var goods: [Goods: Int] = [:], coins = 0, age: Age?
        public init() {}
    }
    /// Adds up what happened since the last time. A clock that was set back changes nothing, one that was set forward brings at most eight hours.
    /// After more than a minute without a look at the clock nobody was here: then day, season, weather, feast and tales stand still, and goods come as on an average day. `isAway` says it outright.
    @discardableResult public mutating func pass(to now: Double, isAway: Bool? = nil) -> Passed {
        var out = Passed()
        guard now.isFinite else { return out }
        defer { seen = now }
        guard let seen, now > seen else { return out }
        let t = min(now - seen, Self.mostAway)
        out.seconds = t
        var clock = sky ?? Sky(number: UInt64(abs(seen).rounded(.down).truncatingRemainder(dividingBy: 1e15)))
        let isAway = isAway ?? (now - seen > 60)
        defer { sky = clock }
        func bring(_ flow: Int, _ part: inout Double, _ have: inout Int, _ room: Int, _ t: Double) -> Int {
            guard have < room else { part = 0; return 0 }
            let all = part + Double(flow) * t / 60, whole = min(Int(all), room - have)
            part = have + whole >= room ? 0 : all - Double(Int(all))
            have += whole
            return whole
        }
        // From one finished job to the next: what is raised on the way brings and holds more from then on
        var rest = t
        while rest > 0 {
            sky = clock
            let step = min(rest, jobs.map(\.left).filter { $0 > 0 }.min() ?? rest, isAway ? rest : max(1e-3, clock.untilSeason))
            out.stone += bring(stoneFlow, &stonePart, &stone, stoneRoom, step)
            out.honey += bring(honeyFlow, &honeyPart, &honey, honeyRoom, step)
            live(step, &out, isAway: isAway)
            for n in jobs.indices { jobs[n].left -= step }
            out.done += finish { $0.left <= 0 }
            if !isAway { clock.go(step) }
            rest -= step
        }
        return out
    }
    /// Without waiting.
    @discardableResult public mutating func finishJobs() -> [Job.What] { finish { _ in true } }
    private mutating func finish(_ isDone: (Job) -> Bool) -> [Job.What] {
        let done = jobs.filter(isDone).map(\.what)
        jobs.removeAll(where: isDone)
        for d in done {
            switch d {
            case .building(let id): if let n = base.buildings.firstIndex(where: { $0.id == id }) { hands = Hands(hired: hands?.hired ?? 0, works: min(Self.most, worksDone + 1)); base.buildings[n].level += 1 }
            case .troop(let t): ranks[t.number] += 1
            }
        }
        return done
    }

    // MARK: Raids

    public func base(of target: Target) -> Base? {
        switch target {
        case .village(let n): target.isSound ? Campaign.villages[n - 1].base : nil
        case .endless(let n, let s): Endless.numbers.contains(n) && (1...Rules.top).contains(s) ? Endless.base(n, strength: s) : nil
        case .home: base
        }
    }
    public static func loot(_ target: Target) -> Purse {
        switch target {
        case .village(let n): target.isSound ? Campaign.villages[n - 1].loot : Purse()
        case .endless(_, let s): Village.loot(s)
        case .home: Purse()
        }
    }
    /// A battle with the army as it stands. Against the own village it is practice, and only its machines guard it.
    public func setup(_ target: Target) -> Setup? {
        guard let b = base(of: target) else { return nil }
        return Setup(base: b, army: army, ranks: ranks, helpLevel: max(1, level(.hut)), loot: Self.loot(target), guards: target == .home ? b.machines : [], sky: sky)
    }
    /// The first troop has landed: now the army is away. From here on the raid is saved.
    @discardableResult public mutating func begin(_ target: Target, _ battle: Battle) -> Bool {
        // A rank may have risen while the player was looking round, but the army must be the one that is here
        guard raid == nil, target != .home, !army.isEmpty, battle.setup.army == army, battle.setup.might == 100, battle.setup.base == base(of: target), battle.setup.isSound, areHere(battle.setup.heroes) else { return false }
        battles = min(Self.most, battles + 1)
        last = army
        army = Army()
        raid = Raid(id: battles, target: target, replay: Replay(battle))
        return true
    }
    public mutating func note(_ battle: Battle) { if raid?.replay.setup == battle.setup, raid?.target != .home { raid?.replay = Replay(battle) } }
    /// How far the player has watched raiders at home.
    public mutating func note(step: Int) { if raid?.target == .home { raid?.replay.step = min(max(0, step), Rules.longest) } }

    public struct Report: Equatable, Sendable {
        public var id: Int, target: Target, outcome: Outcome
        /// What found room, what did not, and gifts for new stars or for holding out. For raiders at home: what they took.
        public var won = Purse(), left = Purse(), gift = Purse(), lost = Purse()
        public var newStars = 0
        public var home = Army()
        /// Only after beasts.
        public var spoils: Spoils?
        public var isDefence: Bool { target == .home }
    }
    /// Ends the raid that is going on: loot, stars and troops come home in one step. Nothing happens a second time.
    public mutating func settle(_ battle: Battle) -> Report? {
        guard let r = raid, r.target != .home, battle.isOver, battle.setup == r.replay.setup else { return nil }
        raid = nil
        // Landing one troop and calling it home at once is no raid
        if battle.outcome.share > 0, var f = festival { f.raids = min(Festival.goals[0], f.raids + 1); festival = f }
        celebrate(battle.outcome)
        let o = battle.outcome
        var report = Report(id: r.id, target: r.target, outcome: o)
        report.home = battle.home
        army = army + battle.home
        rest(battle.fighters)
        report.won = store(o.loot)
        report.left = Purse(stone: o.loot.stone - report.won.stone, honey: o.loot.honey - report.won.honey)
        if case .village(let n) = r.target, Campaign.villages.indices.contains(n - 1) {
            while stars.count < n { stars.append(0) }
            let now = (o.keep ? 1 : 0) | (o.defences ? 2 : 0) | (o.all ? 4 : 0), new = now & ~stars[n - 1]
            stars[n - 1] |= now
            report.newStars = new.nonzeroBitCount
            let g = Campaign.villages[n - 1].gift
            report.gift = Purse(stone: g.stone * report.newStars, honey: g.honey * report.newStars)
            giveBack(stone: report.gift.stone, honey: report.gift.honey)
        }
        return report
    }
    /// A raid that was fought by other rules cannot go on. All its troops come home.
    public mutating func callBackOldRaid() -> Bool {
        guard let r = raid, !r.replay.isCurrent else { return false }
        if r.target != .home { army = army + r.replay.setup.army }
        raid = nil
        return true
    }

    // MARK: Raiders at home

    /// Time in which the player really plays. True when raiders should come now.
    public mutating func play(_ seconds: Double) -> Bool {
        recover(seconds)
        guard seconds.isFinite, seconds > 0, level >= 2 else { return false }
        untilAttack = max(0, untilAttack - min(seconds, 60))
        return untilAttack == 0
    }
    private mutating func planAttack(_ dice: inout Dice) { untilAttack = Double(480 + dice.below(300)) }
    public mutating func sendRaidersAway(_ start: UInt64) { var d = Dice(start); planAttack(&d) }
    /// The whole attack is worked out here; the player watches it. `heroes`: may raiders bring some? Only measuring says no.
    public static func attack(on base: Base, stone: Int, honey: Int, heat: Int, guards: [Post] = [], share: Int = Rules.answer, sky: Sky? = nil, heroes: Bool = true, _ start: UInt64) -> Battle {
        var d = Dice(start)
        var s = attackers(on: base, loot: loot(stone, honey), heat: heat, guards: guards, share: share, sky: sky, &d)
        if heroes { s.bring(Called.raiders(keep: base.keepLevel, start)) }
        return Captain.fight(s, .init(side: d.below(16), width: 3 + d.below(4)))
    }
    private static func loot(_ stone: Int, _ honey: Int) -> Purse { Purse(stone: min(stone / 10, 1_000_000), honey: min(honey / 10, 1_000_000)) }
    private static func attackers(on base: Base, loot: Purse, heat: Int, guards: [Post], share: Int, sky: Sky?, _ d: inout Dice) -> Setup {
        let f = Force(keep: base.keepLevel, isModern: true), army = f.army(d.below(f.mixes.count))
        return Setup(base: base, army: army, ranks: f.ranks, helpLevel: f.helpLevel, loot: loot, might: might(heat, army, ranks: f.ranks, against: guards, share: share), guards: guards, sky: sky)
    }
    /// An attack worked out before it begins. That takes long in a large village, so it can be made beside the main thread.
    public struct Coming: Sendable {
        public let start: UInt64, battle: Battle
        private let heat: Int
        public init(_ r: Realm, _ start: UInt64) { self.start = start; heat = r.heat; battle = Realm.attack(on: r.base, stone: r.stone, honey: r.honey, heat: r.heat, guards: r.guards, sky: r.sky, start) }
        /// The attack as it would be worked out now, or nil when the village is no longer the one it was made for.
        public func battle(for r: Realm) -> Battle? {
            guard battle.setup.base == r.base, heat == r.heat, battle.setup.guards ?? [] == r.guards else { return nil }
            return battle.offering(Realm.loot(r.stone, r.honey))
        }
    }
    public mutating func beginAttack(_ start: UInt64) -> Replay? { raid == nil ? beginAttack(Coming(self, start)) : nil }
    public mutating func beginAttack(_ coming: Coming) -> Replay? {
        guard raid == nil else { return nil }
        let start = coming.start, b = coming.battle(for: self) ?? Self.attack(on: base, stone: stone, honey: honey, heat: heat, guards: guards, sky: sky, start)
        var d = Dice(start &+ 1)
        planAttack(&d)
        // A file with it would be refused
        guard b.setup.isSound else { return nil }
        battles = min(Self.most, battles + 1)
        var whole = Replay(b)
        whole.step = 0
        // Orders of the whole attack; the step only says how far it was watched
        raid = Raid(id: battles, target: .home, replay: whole)
        whole.step = b.step
        return whole
    }
    /// The whole attack that is going on, from its start.
    public var attack: Replay? { guard let r = raid, r.target == .home else { return nil }; var w = r.replay; w.step = Rules.longest; return w }
    /// Raiders grow with every time a village holds, whoever held it. With a guard they grow half as fast, so that a guard pays for good.
    /// How strong raiders may become, in hundredths, when a village holds again and again.
    static let mostHeat = 220
    /// `seen`: the battle at its end, when it is known. Otherwise it is worked out from its start, which takes long in a large village.
    public mutating func settleAttack(_ seen: Battle? = nil) -> Report? {
        guard let r = raid, let whole = attack, r.replay.isCurrent else { return nil }
        raid = nil
        let known = seen.flatMap { $0.isOver && $0.setup == whole.setup && $0.orders == whole.orders ? $0 : nil }
        let end = known ?? whole.battle(at: Rules.longest), o = end.outcome
        let saved = 100 - 8 * min(8, level(.firehouse)) - 2 * max(0, level(.firehouse) - 8)
        var report = Report(id: r.id, target: .home, outcome: o)
        rest(end.guards)
        restCompanions(end.guards)
        if let b = whole.setup.beasts { if b.isBout == true { report.spoils = Spoils() } else { settle(b, end, &report, saved: saved) }; return report }
        if o.keep {
            fell = min(Self.most, fell + 1)
            heat = max(25, heat - 12)
            report.lost = Purse(stone: min(stone, o.loot.stone * saved / 100), honey: min(honey, o.loot.honey * saved / 100))
            stone -= report.lost.stone
            honey -= report.lost.honey
        } else {
            held = min(Self.most, held + 1)
            heat = min(Self.mostHeat, heat + (r.replay.setup.guards == nil ? Rules.bolder : Rules.warier))
            let l = Village.loot(level)
            report.gift = Purse(stone: l.stone / 4, honey: l.honey / 4)
            giveBack(stone: report.gift.stone, honey: report.gift.honey)
        }
        return report
    }

    // MARK: Is it possible?

    public var isSound: Bool {
        func isTime(_ t: Double) -> Bool { t.isFinite && (0...1e6).contains(t) }
        if let f = festival {
            guard Festival.weeks.contains(f.week), (0...Self.most).contains(f.startingStars),
                  (0...Self.most).contains(f.startingHolds), (0...Festival.goals[0]).contains(f.raids),
                  f.claimed.allSatisfy({ Festival.goals.indices.contains($0) }) else { return false }
        }
        let ids = Set(base.buildings.map(\.id))
        guard base.isSound, base.isLevel(keep: level), Kind.allCases.allSatisfy({ !$0.isSingle || base.count($0) <= 1 }), [Kind.quarry, .hive, .green, .drill].allSatisfy({ base.count($0) > 0 }), (0...Self.most).contains(stone), (0...Self.most).contains(honey),
              stonePart.isFinite, honeyPart.isFinite, (0...1).contains(stonePart), (0...1).contains(honeyPart), nextID >= (ids.max() ?? 0), nextID < Self.most,
              ranks.count == Troop.allCases.count, ranks.allSatisfy({ (1...max(1, topRank)).contains($0) }), army.isSound, last.isSound, army.room <= troopRoom, army.helpRoom <= helpRoom,
              stars.count <= Campaign.villages.count, stars.allSatisfy({ (0...7).contains($0) }), (0...Self.most).contains(battles), isTime(untilAttack), (25...Self.mostHeat).contains(heat), (0...Self.most).contains(held), (0...Self.most).contains(fell), seen?.isFinite ?? true, life?.isSound ?? true, wild?.isSound ?? true, sky?.isSound ?? true
        else { return false }
        // Troops that nobody can train yet
        guard Troop.allCases.allSatisfy({ army[$0] == 0 || knows($0) }) else { return false }
        var busy = Set<Int>(), troops = 0
        for j in jobs {
            guard isTime(j.whole), j.left.isFinite, j.left <= j.whole else { return false }
            switch j.what {
            case .building(let id): guard let b = base.building(id), busy.insert(id).inserted, b.level < (b.kind == .keep ? Rules.top : b.kind.top(keep: level)) else { return false }
            case .troop(let t): troops += 1; guard t.isTrained, knows(t), ranks[t.number] < topRank else { return false }
            }
        }
        guard (0...Self.mostCrews - 2).contains(hands?.hired ?? 0), (0...Self.most).contains(worksDone), busy.count <= crews, troops <= 1 else { return false }
        guard isLifeSound, areHeroesSound, areCompanionsSound, feast?.isSound(level: level, sky: sky) ?? true, tales?.isSound(level: level, sky: sky) ?? true else { return false }
        if let r = raid {
            var whole = r.replay
            if r.target == .home { whole.step = Rules.longest }
            guard r.target.isSound, whole.isSound, r.target == .home ? whole.setup.heroes.map({ Called.areRaiders($0, keep: whole.setup.base.keepLevel) }) ?? true : whole.setup.beasts == nil, (0...Rules.longest).contains(r.replay.step) else { return false }
            guard r.target == .home || (r.replay.setup.army.room + army.room <= troopRoom && r.replay.setup.army.helpRoom + army.helpRoom <= helpRoom && base(of: r.target) != nil) else { return false }
        }
        return true
    }

    // MARK: The Elder

    public enum Advice: Equatable, Sendable {
        case build(Kind), land, raise(Int), walls, train, raid(Int), smith, wait
    }
    /// One sensible next step.
    public var advice: (what: Advice, text: String) {
        // Only what the Keep provides for: whoever wants more knows why
        func can(_ k: Kind) -> Bool { extra(k) == 0 && whyNotBuild(k) == nil }
        if base.count(.nest) == 0, base.places(.nest).isEmpty {
            return whyNotEnlarge == nil ? (.land, "There is no room for an Arrow Nest. Buy more land.") : (.wait, "There is no room for an Arrow Nest. Sell something, or save for more land.")
        }
        if base.count(.nest) == 0 { return can(.nest) ? (.build(.nest), "Build an Arrow Nest, so that the village can defend itself.") : (.wait, "Save \(Kind.nest.price(1).stone) stone for an Arrow Nest.") }
        if army.canFight == false, honey >= Troop.spear.price { return (.train, "Train some troops at the Muster Green. A raid brings more than any quarry.") }
        for k in [Kind.stoneyard, .cellar, .smithy, .hut, .green, .works, .thrower, .quarry, .hive, .nest, .gunpost, .bramble, .sunglass, .kite, .rockets, .shock] where can(k) {
            if !base.places(k).isEmpty { return (.build(k), "Time for a new \(k.name). \(k.about)") }
            if whyNotEnlarge == nil { return (.land, "There is no room for a new \(k.name). Buy more land.") }
        }
        if base.walls.count + 8 <= Kind.wall.count(keep: level), stone >= 40, !base.places(.wall).isEmpty { return (.build(.wall), "Set some walls. They keep walkers under your nests for longer.") }
        if base.count(.hangar) + base.count(.motorpool) == 0, let k = [Kind.motorpool, .hangar].first(where: { can($0) && !base.places($0).isEmpty }) { return (.build(k), "Build \(k == .hangar ? "an" : "a") \(k.name). \(k.about)") }
        if level >= 2, let a = worldAdvice { return a }
        // The Drill Yard and greens first, then what is lowest; the Keep when most is done
        let raisable = base.buildings.filter { $0.kind != .keep && whyNotRaise($0.id) == nil }
        let waiting = base.buildings.filter { b in b.kind != .keep && b.level < b.kind.top(keep: level) && job(b.id) == nil }
        if let b = raisable.first(where: { $0.kind == .drill || $0.kind == .works }) ?? raisable.first(where: { $0.kind == .green }) { return (.raise(b.id), "Raise the \(b.kind.name) to level \(b.level + 1).") }
        if whyNotRaiseWalls == nil, base.walls.count > 10 { return (.walls, "Raise your walls to level \(base.wallLevel + 1).") }
        if let t = Troop.allCases.first(where: { whyNotRaise($0) == nil && army[$0] > 0 }) { return (.smith, "The Smithy can make your \(t.name) better.") }
        if waiting.count * 2 <= base.buildings.count, let k = base.buildings.first(where: { $0.kind == .keep }), whyNotRaise(k.id) == nil { return (.raise(k.id), "Raise the Keep to level \(k.level + 1). Everything else may then be raised higher, too.") }
        if let b = raisable.min(by: { ($0.level, $0.kind.isDefence ? 0 : 1, $0.id) < ($1.level, $1.kind.isDefence ? 0 : 1, $1.id) }) { return (.raise(b.id), "Raise the \(b.kind.name) to level \(b.level + 1).") }
        if let n = nextVillage, army.canFight { return (.raid(n), "Raid \(Campaign.villages[n - 1].name). \(Campaign.villages[n - 1].word)") }
        if army.canFight { return (.raid(0), "Raid a village without end. The loot builds the rest.") }
        return (.wait, "Quarries and hives are at work. Have a look round.")
    }
}
