// Wild beasts that come out of the woods.
//
// They are `fighters` like raiders, so towers, guards and traps fight them as they fight raiders, and `Troop.isBeast` tells them apart. No army holds them.
// All of them are there from the first step: nobody gives orders to beasts, so a battle follows from its `Setup` alone.

/// What comes out of the woods, and when. Time and season are plain numbers, so nothing here asks a clock.
public struct Beasts: Codable, Equatable, Sendable {
    public struct Pack: Codable, Equatable, Sendable {
        public var troop: Troop, count: Int
        public init(_ troop: Troop, _ count: Int) { self.troop = troop; self.count = count }
    }
    public var packs: [Pack], rank: Int
    /// 0 spring, 1 summer, 2 autumn, 3 winter.
    public var season: Int, isNight: Bool
    /// Where they leave the woods: sixteenths of the way round the land.
    public var side: Int
    /// A friendly fight of a tale: whoever falls rests, and nothing else comes of it. Nil: no.
    var isBout: Bool?
    public init(_ packs: [Pack], rank: Int, season: Int = 0, isNight: Bool = true, side: Int = 0) { self.packs = packs; self.rank = rank; self.season = season; self.isNight = isNight; self.side = side }
    var isSound: Bool {
        !packs.isEmpty && packs.count <= Troop.beasts.count && packs.allSatisfy { $0.troop.isBeast && (1...Rules.mostBeasts).contains($0.count) } && packs.reduce(0) { $0 + $1.count } <= Rules.mostBeasts
            && (1...Rules.top).contains(rank) && (0...3).contains(season) && (0..<16).contains(side)
    }
    /// The Frost Wyrm or the Ember Dragon.
    public var isGreat: Bool { packs.contains { $0.troop == .wyrm || $0.troop == .dragon } }

    static let winter = 3, summer = 1
    /// Which of them may come. Bears sleep and boars stay in the thicket in winter.
    static func kinds(keep: Int, season: Int, isNight: Bool) -> [Troop] {
        let all: [(Troop, Bool)] = [(.wolf, true), (.boar, season != winter), (.bear, keep >= 4 && season != winter), (.bat, keep >= 4 && isNight), (.spider, keep >= 5), (.troll, keep >= 8)]
        return all.filter(\.1).map(\.0)
    }
    static func great(keep: Int, season: Int) -> Troop? { keep < Rules.greatKeep ? nil : season == winter ? .wyrm : season == summer ? .dragon : nil }
    /// So many of one kind, when it has a share of the whole, in hundredths.
    public static func count(_ t: Troop, keep: Int, share: Int = 100) -> Int { max(1, (10 + 3 * keep) * share / 100 / t.room) }
    /// One or two kinds, or seldom a great one.
    public static func come(keep: Int, season: Int, isNight: Bool, _ d: inout Dice) -> Beasts {
        let all = kinds(keep: keep, season: season, isNight: isNight), isGreat = d.below(Rules.seldom) == 0, side = d.below(16)
        let a = all[d.below(all.count)], b = all[d.below(all.count)]
        let packs = if isGreat, let g = great(keep: keep, season: season) { [Pack(g, 1)] } else if a == b { [Pack(a, count(a, keep: keep))] } else { [Pack(a, count(a, keep: keep, share: 50)), Pack(b, count(b, keep: keep, share: 50))] }
        return Beasts(packs, rank: keep, season: season, isNight: isNight, side: side)
    }
}

extension Rules {
    static let mostBeasts = 60
    /// From this Keep on a great one comes, once in so many attacks of its season.
    static let greatKeep = 7, seldom = 8, beastKeep = 3
    /// How much harder a Boar and a Troll strike walls.
    static let tusks = 4, fists = 3
    /// A Troll in daylight is stone: its pace and the harm it takes, in hundredths.
    static let stonePace = 60, stoneHarm = 50
    /// How near a tower or a guard must be to a Frost Wyrm to shoot half as often.
    static let frost = 5000
    /// Strength of beasts at the Keeps 1 to 20 in hundredths, found with `KeepLab beasts scan`: with its army at home a village built to its level drives nearly all off, with towers alone one in three.
    static let wild = [120, 120, 120, 150, 185, 205, 230, 250, 270, 285, 290, 290, 295, 300, 305, 310, 315, 320, 325, 330]
    /// The great ones, which a village with its army holds six or seven times in ten.
    static let wyrm = [105, 105, 105, 105, 105, 105, 105, 140, 150, 165, 200, 230, 265, 300, 315, 335, 350, 365, 385, 400]
    static let dragon = [85, 85, 85, 85, 85, 85, 85, 105, 120, 130, 135, 140, 150, 155, 160, 165, 170, 175, 180, 185]
    static func might(_ b: Beasts) -> Int { (b.packs.contains { $0.troop == .wyrm } ? wyrm : b.isGreat ? dragon : wild)[b.rank - 1] }
    /// Seconds of play that must be left until raiders come.
    static let apart = 120.0
    /// Beats of ten seconds in which animals hide, when beasts were driven off and when they were not.
    static let startled = 6, frightened = 30
}

extension Troop {
    public static let beasts: [Troop] = [.wolf, .boar, .bear, .bat, .spider, .troll, .wyrm, .dragon]
    public var isBeast: Bool { switch self { case .wolf, .boar, .bear, .bat, .spider, .troll, .wyrm, .dragon: true; default: false } }
    var wildName: String { switch self { case .wolf: "Wolf"; case .boar: "Boar"; case .bear: "Bear"; case .bat: "Great Bat"; case .spider: "Giant Spider"; case .troll: "Troll"; case .wyrm: "Frost Wyrm"; default: "Ember Dragon" } }
    var wildStrong: String {
        switch self {
        case .wolf: "Fast, and never alone."; case .boar: "Runs into walls, and hurts them four times as much."; case .bear: "Takes very much, and hits hard."
        case .bat: "Flies over walls at night."; case .spider: "Climbs over walls and fences."; case .troll: "Breaks walls. In daylight it is stone, and takes half the harm."
        case .wyrm: "Its frost makes towers and guards near it shoot half as often."; default: "Its fire burns everything around its target."
        }
    }
    var wildWeak: String {
        switch self {
        case .wolf: "Falls quickly."; case .boar: "Walls hold it up, even where there is a way round."; case .bear: "Slow."
        case .bat: "Thin skin. The Kite Lance."; case .spider: "Few legs are armoured. The Bramble Ring."; case .troll: "Very slow as stone."
        case .wyrm, .dragon: "What shoots at flyers."
        default: ""
        }
    }
    var wildGoal: String { self == .wolf ? "Pens first" : self == .boar ? "The nearest building, straight through walls" : "The nearest building" }
    /// How much of a pack it makes.
    var wildRoom: Int { switch self { case .wolf, .bat: 2; case .boar, .spider: 4; case .bear: 8; case .troll: 14; default: 40 } }
    var wildArms: Arms {
        switch self {
        case .wolf: Arms(health: 150, harm: 16, every: 16, reach: 1100, pace: 150)
        case .boar: Arms(health: 330, harm: 24, every: 24, reach: 1100, pace: 110)
        case .bear: Arms(health: 800, harm: 60, every: 32, reach: 1200, pace: 58)
        case .bat: Arms(health: 120, harm: 13, every: 16, reach: 900, pace: 135)
        case .spider: Arms(health: 300, harm: 24, every: 20, reach: 1100, pace: 95)
        case .troll: Arms(health: 1400, harm: 100, every: 40, reach: 1300, pace: 60)
        case .wyrm: Arms(health: 9000, harm: 150, every: 40, reach: 3000, pace: 70, flight: 8)
        default: Arms(health: 8000, harm: 130, every: 50, reach: 3400, pace: 80, splash: 2200, flight: 10)
        }
    }
    /// What one leaves behind when it is beaten.
    var hides: Int { switch self { case .wolf, .boar: 1; case .bear: 3; case .troll: 2; case .wyrm, .dragon: 12; default: 0 } }
    var horns: Int { switch self { case .boar: 1; case .troll: 2; case .wyrm, .dragon: 8; default: 0 } }
    /// Goes straight at walls instead of round them.
    var isBreaker: Bool { self == .boar || self == .troll }
}

extension Kind { public var isPen: Bool { switch self { case .henhouse, .sheepfold, .cowshed, .pigsty, .stable: true; default: false } } }

extension Battle {
    /// Puts all beasts on the free squares of the rim nearest to where they leave the woods, two on each.
    mutating func release(_ b: Beasts) {
        let side = grid.side * 1000, low = grid.low * 1000, way = side * 4 * b.side / 16, rest = way % side
        let (x, y) = switch way / side { case 0: (low + rest, low); case 1: (low + side, low + rest); case 2: (low + side - rest, low + side); default: (low, low + side - rest) }
        func far(_ n: Int) -> Int { let s = grid.spot(n); return Self.square(s.x * 1000 + 500 - x, s.y * 1000 + 500 - y) }
        let places = landing.indices.filter { landing[$0] }.map { (far($0), $0) }.sorted { $0 < $1 }.map { grid.spot($0.1) }
        guard !places.isEmpty else { return }
        for p in b.packs {
            for _ in 0..<p.count {
                let n = fighters.count, s = places[n / 2 % places.count], offX = n % 2 == 0 ? -230 : 230, offY = (n * 347) % 400 - 200, health = max(1, p.troop.health(b.rank) * setup.might / 100)
                fighters.append(Fighter(troop: p.troop, rank: b.rank, most: health, x: s.x * 1000 + 500 + offX, y: s.y * 1000 + 500 + offY, health: health, lookX: 16_000, lookY: 16_000, offX: offX, offY: offY))
            }
        }
    }
    /// In the breath of a Frost Wyrm shots come half as often.
    func isFrozen(_ x: Int, _ y: Int) -> Bool {
        step % 2 == 0 && !wyrms.isEmpty && wyrms.contains { fighters[$0].isUp && Self.square(fighters[$0].x - x, fighters[$0].y - y) <= Rules.frost * Rules.frost }
    }
    func isStone(_ t: Troop) -> Bool { t == .troll && setup.beasts?.isNight == false }
    /// The whole battle. Nobody gives an order in it.
    static func wild(_ s: Setup) -> Battle { var b = Battle(s); while !b.isOver { b.advance() }; return b }
}

// MARK: At home

extension Realm {
    /// What the village keeps in mind about beasts. Nil until somebody plays with them, so an older file stays as it is.
    public struct Wild: Codable, Equatable, Sendable {
        /// Seconds of play by a calm day until they come. At night and in winter it goes faster.
        var until = 480.0
        var isOff = false
        /// Beats in which animals still hide, and beats of their work that they will make up for.
        var fright = 0, owed = 0
        /// How often they were driven off, and how often not.
        public internal(set) var driven = 0, suffered = 0
        /// Which kinds the Tamer may choose from, see Companions.swift.
        var beaten: [Troop]?
        var isSound: Bool { until.isFinite && (0...1e6).contains(until) && (0...Rules.frightened).contains(fright) && (0...100_000).contains(owed) && (0...Realm.most).contains(driven) && (0...Realm.most).contains(suffered) }
    }
    /// What beasts that were driven off left behind. The coins are what the hides and horns brought, and something for the courage.
    public struct Spoils: Equatable, Sendable { public var hides = 0, horns = 0, coins = 0 }

    public var doBeastsCome: Bool { get { wild?.isOff != true } set { var w = wild ?? Wild(); w.isOff = !newValue; wild = w == Wild() ? nil : w } }
    /// Animals hide from beasts that were here.
    public var areAnimalsHiding: Bool { (wild?.fright ?? 0) > 0 }

    /// Time in which the player really plays. True when beasts are at the edge of the woods: then `beginBeasts` or `sendBeastsAway`. Never while raiders are here or near.
    public mutating func roam(_ seconds: Double, season: Int, isNight: Bool) -> Bool {
        guard seconds.isFinite, seconds > 0, level >= Rules.beastKeep, doBeastsCome, raid == nil else { return false }
        var w = wild ?? Wild()
        w.until = max(0, w.until - min(seconds, 60) * (1 + (isNight ? 0.5 : 0) + (season == Beasts.winter ? 0.5 : 0)))
        wild = w
        return w.until == 0 && untilAttack >= Rules.apart
    }
    private mutating func planBeasts(_ start: UInt64) { var d = Dice(start &+ 2), w = wild ?? Wild(); w.until = Double(480 + d.below(420)); wild = w }
    /// Costs nothing.
    public mutating func sendBeastsAway(_ start: UInt64) { planBeasts(start) }

    /// The whole attack is worked out here; the player watches it.
    static func beasts(on base: Base, loot: Purse = Purse(), guards: [Post] = [], season: Int, isNight: Bool, _ start: UInt64) -> Battle {
        var d = Dice(start)
        return beasts(on: base, loot: loot, guards: guards, .come(keep: base.keepLevel, season: season, isNight: isNight, &d))
    }
    public static func beasts(on base: Base, loot: Purse = Purse(), guards: [Post] = [], might: Int? = nil, _ b: Beasts) -> Battle {
        var s = Setup(base: base, army: Army(), ranks: Troop.allCases.map { _ in 1 }, helpLevel: 1, loot: loot, might: might ?? Rules.might(b), guards: guards)
        s.beasts = b; s.time = b.isNight ? .night : .noon; s.season = Season.allCases[b.season]
        return Battle.wild(s)
    }
    /// At most a twentieth, where raiders take a tenth.
    private var food: Purse { Purse(stone: min(stone / 20, 1_000_000), honey: min(honey / 20, 1_000_000)) }
    /// An attack worked out before it begins, as `Coming` for raiders, so that it can be made beside the main thread.
    public struct Prowl: Sendable {
        public let start: UInt64, season: Int, isNight: Bool, battle: Battle
        public init(_ r: Realm, _ start: UInt64, season: Int, isNight: Bool) {
            self.start = start; self.season = season; self.isNight = isNight
            battle = Realm.beasts(on: r.base, loot: r.food, guards: r.guards, season: season, isNight: isNight, start)
        }
        /// Nil when the village is no longer the one it was made for.
        public func battle(for r: Realm) -> Battle? { battle.setup.base == r.base && battle.setup.guards ?? [] == r.guards ? battle.offering(r.food) : nil }
    }
    /// Begins like an attack of raiders: `attack`, `note(step:)` and `settleAttack` go on from here, and `setup.beasts` tells them apart.
    public mutating func beginBeasts(_ p: Prowl) -> Replay? {
        guard raid == nil, doBeastsCome, level >= Rules.beastKeep else { return nil }
        let b = p.battle(for: self) ?? Self.beasts(on: base, loot: food, guards: guards, season: p.season, isNight: p.isNight, p.start)
        planBeasts(p.start)
        guard b.setup.isSound else { return nil }
        battles = min(Self.most, battles + 1)
        var whole = Replay(b)
        whole.step = 0
        raid = Raid(id: battles, target: .home, replay: whole)
        whole.step = b.step
        return whole
    }
    /// What it cost or brought. Raiders do not grow with it, and the village has no more or less glory by it.
    mutating func settle(_ beasts: Beasts, _ end: Battle, _ report: inout Report, saved: Int) {
        var w = wild ?? Wild(), s = Spoils()
        let isLost = end.outcome.keep, loot = end.outcome.loot
        w.fright = isLost ? Rules.frightened : max(w.fright, Rules.startled)
        if isLost {
            w.suffered = min(Self.most, w.suffered + 1)
            report.lost = Purse(stone: min(stone, loot.stone * saved / 100), honey: min(honey, loot.honey * saved / 100))
            try? pay(Kind.Price(stone: report.lost.stone, honey: report.lost.honey))
        } else {
            w.driven = min(Self.most, w.driven + 1)
            for f in end.fighters where !f.isUp { s.hides += f.troop.hides; s.horns += f.troop.horns }
            s.coins = (s.hides * 2 + s.horns * 3) * (4 + beasts.rank) / 5 + 5 * beasts.rank
            grant(coins: s.coins)
            let down = Troop.tamed.filter { t in end.fighters.contains { $0.troop == t && !$0.isUp } }
            w.beaten = down.isEmpty ? nil : down
        }
        wild = w
        report.spoils = s
    }
    /// How much of a beat's work the animals do: nothing while they hide, and twice as much afterwards until nothing is missing.
    mutating func calm() -> Int {
        guard var w = wild, w.fright > 0 || w.owed > 0 else { return 1 }
        defer { wild = w }
        if w.fright > 0 { w.fright -= 1; w.owed += 1; return 0 }
        w.owed -= 1
        return 2
    }
}
extension Goods { var isFromPens: Bool { self == .eggs || self == .milk || self == .meat || self == .wool } }
