/// What there is to win.
public struct Purse: Codable, Equatable, Sendable {
    public var stone: Int, honey: Int
    public init(stone: Int = 0, honey: Int = 0) { self.stone = stone; self.honey = honey }
    public static func + (a: Purse, b: Purse) -> Purse { Purse(stone: a.stone + b.stone, honey: a.honey + b.honey) }
    public var isEmpty: Bool { stone == 0 && honey == 0 }
}

/// All that decides a battle, apart from the orders.
public struct Setup: Codable, Equatable, Sendable {
    public var base: Base, army: Army
    /// Of each kind of troop, and of the Herb Hut.
    @Ranks public var ranks: [Int]
    public var helpLevel: Int
    public var loot: Purse
    /// Strength of the attackers, in hundredths.
    public var might: Int
    /// Who defends the village beside its towers. Nil, as in every older file: nobody.
    public var guards: [Post]?
    /// Who comes out of the woods, instead of an army. Nil, as in every older file: nobody.
    public var beasts: Beasts?
    /// When it is fought, for as long as it lasts. Nil, as in every older file: by day, in no season.
    public var time: DayTime?, season: Season?
    /// Heroes who go along. Nil, as in every older file: nobody.
    public var heroes: [Called]?
    public init(base: Base, army: Army, ranks: [Int], helpLevel: Int, loot: Purse = Purse(), might: Int = 100, guards: [Post] = [], sky: Sky? = nil) {
        time = sky?.time; season = sky?.season
        self.guards = guards.isEmpty ? nil : guards
        self.base = base; self.army = army; self.ranks = ranks; self.helpLevel = helpLevel; self.loot = loot; self.might = might
    }
    public var isSound: Bool {
        base.isSound && army.isSound && army.count <= 400 && ranks.count == Troop.allCases.count && ranks.allSatisfy { (1...Rules.top).contains($0) } && (1...Rules.top).contains(helpLevel)
            && (0...1_000_000).contains(loot.stone) && (0...1_000_000).contains(loot.honey) && (10...1000).contains(might)
            && (guards ?? []).allSatisfy(\.isSound) && (guards ?? []).reduce(0) { $0 + $1.count } <= Rules.mostGuards
            && (beasts.map { $0.isSound && army.isEmpty && heroes == nil } ?? true)
            && (heroes.map { !$0.isEmpty && $0.count <= Rules.mostCalled && $0.allSatisfy(\.isSound) && Set($0.map(\.troop)).count == $0.count } ?? true)
    }
}

/// Something the attacker does. Places are in thousandths of a square.
public struct Order: Codable, Equatable, Sendable {
    public enum What: Codable, Equatable, Sendable { case land(Troop), help(Help), home, power(Troop) }
    /// Done before the step after this one.
    public var step: Int, what: What, x: Int, y: Int
    /// The Armed Car only defends: nobody trains it or sends it out.
    var isSound: Bool { switch what { case .land(let t): t.isTrained || t.isHero; case .power(let t): t.isHero; default: true } }
    public init(step: Int, _ what: What, x: Int = 0, y: Int = 0) { self.step = step; self.what = what; self.x = x; self.y = y }
}

public struct Outcome: Codable, Equatable, Sendable {
    /// Each star for itself.
    public var keep = false, defences = false, all = false
    /// Buildings that fell, in hundredths.
    public var share = 0
    public var loot = Purse(), steps = 0
    public init() {}
    public var stars: Int { (keep ? 1 : 0) + (defences ? 1 : 0) + (all ? 1 : 0) }
    public var isWin: Bool { stars > 0 }
}

/// A battle in fixed steps. The same setup and orders always give the same battle.
public struct Battle: Sendable {
    public struct Piece: Sendable {
        /// The number of the building; walls have none.
        public let id: Int?, kind: Kind, level: Int, at: Spot, most: Int
        /// A wall that is an electric fence.
        public var isLive = false
        public internal(set) var health: Int
        var wait = 0, target = -1, heat = 0
        public var isUp: Bool { health > 0 }
        /// For the Sunglass: 0 cold, 1 as hot as it gets.
        public var glow: Double { Double(heat) / 80 }
        public internal(set) var aims: Int?
        var midX: Int { (at.x * 2 + kind.size) * 500 }
        var midY: Int { (at.y * 2 + kind.size) * 500 }
    }
    public struct Fighter: Sendable {
        public let troop: Troop, rank: Int, most: Int
        public internal(set) var x: Int, y: Int, health: Int
        /// Where it goes or strikes, for drawing.
        public internal(set) var lookX: Int, lookY: Int
        public internal(set) var isMoving = false
        /// The step of its last blow.
        public internal(set) var struck = -100
        var target = -1, friend = -1, wait = 6
        /// The square it walks to, and the exact place in it.
        var isBound = false, goalX = 0, goalY = 0, offX: Int, offY: Int
        var slowed = 0
        /// Powers a hero has used, and the step at which one who was called is gone.
        public internal(set) var used = 0
        var until = Int.max
        /// The guard a raider is busy with.
        var foe = -1
        /// Where a guard waits, and whether it has left that place.
        public internal(set) var homeX = 0, homeY = 0, isOut = false, hasBeenOut = false
        public var isUp: Bool { health > 0 }
        /// Straight to a place. True on arrival.
        mutating func go(_ x: Int, _ y: Int, _ v: Int) -> Bool {
            let dx = x - self.x, dy = y - self.y, d = Int(Double(dx * dx + dy * dy).squareRoot())
            lookX = x
            lookY = y
            isMoving = true
            if d <= v { self.x = x; self.y = y; return true }
            self.x += dx * v / d
            self.y += dy * v / d
            return false
        }
    }
    public struct Shot: Sendable {
        public enum Kind: Sendable { case arrow, boulder, lance, stone, storm, bullet, rocket, spark, shell, flak, missile, bomb, ray, mine }
        public let kind: Kind, fromX: Int, fromY: Int, start: Int, end: Int
        public internal(set) var toX: Int, toY: Int
        /// A fighter when a building shot, a piece when a troop did. -1: only a place.
        public internal(set) var target: Int
        var harm: Int, splash: Int
        public let isAttack: Bool
        /// Between a raider and a guard: then the target is a guard when `isAttack`, and a fighter when not.
        public var isFight = false
    }
    public struct Circle: Sendable {
        public let help: Help, x: Int, y: Int, start: Int, end: Int, level: Int
    }
    /// For sounds and flying pieces. Forgotten at the next step, and never asked by the battle itself. A burst without a kind is the Ram Crew.
    public enum Event: Sendable { case landed(Int), fell(Int), beaten(Int), shot(Kind, Int), blow(Int), burst(Shot.Kind?, x: Int, y: Int), hit(Shot.Kind, x: Int, y: Int, flies: Bool), help(Help, x: Int, y: Int), heal(Int)
        /// Of guards, by their place in `guards`: leaves its post, strikes, is beaten, is healed, is back at its post.
        case guardOut(Int), guardBlow(Int), guardBeaten(Int), guardHeal(Int), guardHome(Int)
        /// A hero uses its power: its place in `guards` or in `fighters`.
        case power(Int, isGuard: Bool)
    }

    public private(set) var setup: Setup
    public internal(set) var pieces: [Piece], fighters: [Fighter] = [], shots: [Shot] = [], circles: [Circle] = []
    /// Who defends the village. They are drawn like `fighters`, on the other side. See Guard.swift.
    public internal(set) var guards: [Fighter] = []
    /// Powers at work, and heroes who have not landed yet.
    public internal(set) var spells: [Spell] = [], waiting: [Called] = []
    /// The step at which the last one who was called for a while is gone.
    var calledUntil = 0
    public private(set) var step = 0, left: Army
    public private(set) var orders: [Order] = []
    public private(set) var isOver = false, outcome = Outcome()
    public internal(set) var events: [Event] = []
    public let landing: [Bool], grid: Grid
    /// Which piece stands on a square, or -1.
    private(set) var solid: [Int]
    /// The same for guards, whose own walls open for them, and the ways they go. All of it is empty without guards.
    var doors: [Int] = [], noWalls: [Bool] = [], guardWays: [Int: Way] = [:], roads: [Bool] = [], hunted: [Int] = []
    private var ways: [Int: Way] = [:]
    /// Mines come last among the pieces, and count for nothing. `buildingCount` is without them.
    private let defenders: [Int], buildingCount: Int, defenceCount: Int
    private let radars: [Int], lights: [Int], mines: [Int]
    /// How far everything reaches now, by its place in `pieces`. Empty when a Radar or a Searchlight fell: then `lookRound` works it out again.
    private var reaches: [Int] = []
    /// Squares with water to wade through. Empty when there is none.
    let wet: [Bool]
    private let lootShare: [Kind: Int]
    /// The Frost Wyrms among the fighters.
    private(set) var wyrms: [Int] = []

    public init(_ setup: Setup) {
        self.setup = setup
        left = setup.army
        waiting = setup.heroes ?? []
        // Always in the same order, whatever order the walls come in
        func piece(_ b: Building) -> Piece { Piece(id: b.id, kind: b.kind, level: b.level, at: b.at, most: b.kind.health(b.level), health: b.kind.health(b.level)) }
        let sorted = setup.base.buildings.sorted { $0.id < $1.id }
        pieces = sorted.filter { $0.kind != .mine }.map(piece)
        buildingCount = pieces.count
        let wall = Kind.wall.health(setup.base.wallLevel)
        pieces += setup.base.walls.sorted().map { Piece(id: nil, kind: .wall, level: setup.base.wallLevel, at: $0, most: wall, isLive: setup.base.live.contains($0), health: wall) }
        pieces += sorted.filter { $0.kind == .mine }.map(piece)
        grid = setup.base.grid
        solid = Array(repeating: -1, count: grid.side * grid.side)
        for (n, p) in pieces.enumerated() where p.kind != .mine { for s in Building.spots(p.kind, p.at) where grid.contains(s) { solid[grid.index(s)] = n } }
        landing = setup.base.landing
        let armed = pieces.enumerated().filter { $1.kind.isDefence }.map(\.offset)
        defenders = armed
        defenceCount = armed.count
        let all = pieces
        func every(_ k: Kind) -> [Int] { all.indices.filter { all[$0].kind == k } }
        radars = every(.radar); lights = every(.searchlight); mines = every(.mine)
        var water: [Bool] = []
        for (s, what) in setup.base.ground where what.isWet {
            if water.isEmpty { water = Array(repeating: false, count: grid.side * grid.side) }
            water[grid.index(s)] = true
        }
        wet = water
        var share: [Kind: Int] = [:]
        for k in [Kind.keep, .quarry, .hive, .stoneyard, .cellar] { share[k] = setup.base.count(k) }
        lootShare = share
        if let b = setup.beasts { release(b); wyrms = fighters.indices.filter { fighters[$0].troop == .wyrm } }
        guard let posts = setup.guards, !posts.isEmpty else { return }
        post(posts)
        for (s, what) in setup.base.ground where what.isRoad {
            if roads.isEmpty { roads = Array(repeating: false, count: grid.side * grid.side) }
            roads[grid.index(s)] = true
        }
    }

    public var secondsLeft: Double { Double(Rules.longest - step) / Double(Rules.second) }

    // MARK: Orders

    public func canLand(x: Int, y: Int) -> Bool {
        grid.contains(x: x, y: y) && landing[grid.index(x: x, y: y)]
    }
    /// Nil when it was done, otherwise why not.
    public enum Refusal: Sendable { case over, none, place }
    @discardableResult public mutating func give(_ what: Order.What, x: Int = 0, y: Int = 0) -> Refusal? {
        guard !isOver else { return .over }
        switch what {
        case .land(let t):
            let called = waiting.firstIndex { $0.troop == t }
            guard t.isHero ? called != nil : t.isTrained && left[t] > 0 else { return Refusal.none }
            guard canLand(x: x, y: y) else { return .place }
            if called == nil { left[t] -= 1 }
            let rank = called.map { waiting.remove(at: $0).rank } ?? setup.ranks[t.number], health = max(1, t.health(rank) * setup.might / 100), n = fighters.count
            // Everybody walks a little beside the others
            fighters.append(Fighter(troop: t, rank: rank, most: health, x: x, y: y, health: health, lookX: 16_000, lookY: 16_000, offX: (n * 211) % 520 - 260, offY: (n * 347) % 520 - 260))
            // So fast that it may be there at once
            if t == .jet { fighters[n].wait = 0 }
            events.append(.landed(n))
        case .help(let h):
            guard left[h] > 0 else { return Refusal.none }
            guard grid.contains(x: x, y: y) else { return .place }
            left[h] -= 1
            circles.append(Circle(help: h, x: x, y: y, start: step, end: step + h.lasts, level: setup.helpLevel))
            events.append(.help(h, x: x, y: y))
            if h == .roots {
                for n in pieces.indices where pieces[n].kind == .wall && pieces[n].isUp && Self.square(pieces[n].midX - x, pieces[n].midY - y) <= h.reach * h.reach { hurt(piece: n, Rules.grown(Help.rootsHarm, setup.helpLevel)) }
            }
        case .power(let t):
            guard let n = ready(t) else { return Refusal.none }
            start(n, isGuard: false)
        case .home:
            finish()
        }
        orders.append(Order(step: step, what, x: x, y: y))
        return nil
    }

    // MARK: One step

    public mutating func advance() {
        guard !isOver else { return }
        events.removeAll(keepingCapacity: true)
        step += 1
        land()
        if !spells.isEmpty || step <= calledUntil { fade() }
        circles.removeAll { $0.end <= step }
        for c in circles where c.help == .balm && (step - c.start) % 10 == 0 {
            for n in fighters.indices where fighters[n].isUp && Self.square(fighters[n].x - c.x, fighters[n].y - c.y) <= c.help.reach * c.help.reach { heal(n, Rules.grown(Help.balmHeals, c.level)) }
        }
        for n in fighters.indices where fighters[n].isUp { act(n) }
        for n in mines where pieces[n].isUp { lurk(n) }
        for n in defenders where pieces[n].isUp { defend(n) }
        if !guards.isEmpty { count() }
        for n in guards.indices where guards[n].isUp { watch(n) }
        look()
    }
    private mutating func look() {
        var canFight = false, isWaiting = false
        for f in fighters where f.isUp && !f.troop.heals { canFight = true; break }
        if !canFight { isWaiting = left.canFight || !waiting.isEmpty || shots.contains { $0.isAttack } }
        if outcome.all || step >= Rules.longest || (!canFight && !isWaiting) { finish() }
    }
    private mutating func finish() {
        isOver = true
        outcome.steps = step
    }
    static func square(_ x: Int, _ y: Int) -> Int { x * x + y * y }

    // MARK: Harm

    mutating func hurt(piece n: Int, _ harm: Int) {
        // Nobody sees a mine, so nobody breaks one
        guard pieces[n].isUp, pieces[n].kind != .mine else { return }
        pieces[n].health = max(0, pieces[n].health - eased(harm, piece: n))
        guard !pieces[n].isUp else { return }
        if pieces[n].kind == .radar || pieces[n].kind == .searchlight { reaches = [] }
        pieces[n].aims = nil
        let p = pieces[n]
        for s in Building.spots(p.kind, p.at) { solid[grid.index(s)] = -1 }
        ways.removeAll(keepingCapacity: true)
        if !guards.isEmpty, p.kind != .wall { for s in Building.spots(p.kind, p.at) { doors[grid.index(s)] = -1 }; guardWays.removeAll(keepingCapacity: true) }
        events.append(.fell(n))
        guard p.kind != .wall else { return }
        let fallen = pieces.prefix(buildingCount).count { !$0.isUp }
        outcome.share = fallen * 100 / buildingCount
        if p.kind == .keep { outcome.keep = true }
        if fallen == buildingCount { outcome.all = true }
        // Without any defence this star comes with the last building
        if defenceCount > 0 ? !defenders.contains(where: { pieces[$0].isUp }) : outcome.all { outcome.defences = true }
        outcome.loot = loot
    }
    /// Three tenths in the Keep, half in the stores, two tenths in the mines; what has no place lies in the Keep.
    /// The same battle for other loot: what there is to take changes nothing in the fight.
    func offering(_ loot: Purse) -> Battle { var b = self; b.setup.loot = loot; b.outcome.loot = b.loot; return b }
    private var loot: Purse {
        func part(_ total: Int, _ store: Kind, _ mine: Kind) -> Int {
            let s = lootShare[store] ?? 0, m = lootShare[mine] ?? 0
            let inStore = s > 0 ? total / 2 / s : 0, inMine = m > 0 ? total / 5 / m : 0
            let inKeep = total - inStore * s - inMine * m
            return pieces.prefix(buildingCount).reduce(0) { $1.isUp ? $0 : $0 + ($1.kind == .keep ? inKeep : $1.kind == store ? inStore : $1.kind == mine ? inMine : 0) }
        }
        let more = setup.heroes?.contains { $0.troop == .rogue } == true ? 100 + Rules.sleight : 100
        return Purse(stone: part(setup.loot.stone * more / 100, .stoneyard, .quarry), honey: part(setup.loot.honey * more / 100, .cellar, .hive))
    }
    mutating func hurt(fighter n: Int, _ harm: Int) {
        guard fighters[n].isUp else { return }
        let harm = eased(harm, n, isGuard: false)
        var h = isStone(fighters[n].troop) ? max(1, harm * Rules.stoneHarm / 100) : harm
        // One light or many: a quarter more
        lookRound()
        if lights.contains(where: { pieces[$0].isUp && Self.square(fighters[n].x - pieces[$0].midX, fighters[n].y - pieces[$0].midY) <= Self.square(reaches[$0], 0) }) { h = h * 5 / 4 }
        if circles.contains(where: { $0.help == .ward && Self.square(fighters[n].x - $0.x, fighters[n].y - $0.y) <= $0.help.reach * $0.help.reach }) { h = max(1, h / 3) }
        fighters[n].health = max(0, fighters[n].health - h)
        if !fighters[n].isUp { events.append(.beaten(n)) }
    }
    mutating func heal(_ n: Int, _ by: Int) {
        guard fighters[n].isUp, fighters[n].health < fighters[n].most else { return }
        fighters[n].health = min(fighters[n].most, fighters[n].health + by)
        events.append(.heal(n))
    }
    /// The square of the distance from a place to the edge of a piece.
    func far(_ x: Int, _ y: Int, _ n: Int) -> Int {
        let p = pieces[n], w = p.kind.size * 1000, left = p.at.x * 1000, up = p.at.y * 1000
        let dx = x < left ? left - x : x > left + w ? x - left - w : 0, dy = y < up ? up - y : y > up + w ? y - up - w : 0
        return dx * dx + dy * dy
    }

    // MARK: Shots

    private mutating func land() {
        var n = 0
        while n < shots.count {
            let s = shots[n]
            guard s.end <= step else { n += 1; continue }
            shots.remove(at: n)
            if s.isFight { arrive(s) } else if s.isAttack {
                events.append(s.splash > 0 ? .burst(s.kind, x: s.toX, y: s.toY) : .hit(s.kind, x: s.toX, y: s.toY, flies: false))
                if s.splash > 0 { strike(x: s.toX, y: s.toY, s.splash, s.harm, but: s.target) }
                if s.target >= 0 { hurt(piece: s.target, s.harm) }
            } else if s.splash > 0 {
                // A boulder falls where the group was; a lance bursts at its target
                let x = s.target >= 0 ? fighters[s.target].x : s.toX, y = s.target >= 0 ? fighters[s.target].y : s.toY, isAir = s.target >= 0
                events.append(.burst(s.kind, x: x, y: y))
                for f in fighters.indices where fighters[f].isUp && (s.kind == .rocket || fighters[f].troop.flies == isAir) && Self.square(fighters[f].x - x, fighters[f].y - y) <= s.splash * s.splash { hurt(fighter: f, s.harm) }
            } else if s.target >= 0 { let f = fighters[s.target]; events.append(.hit(s.kind, x: f.x, y: f.y, flies: f.troop.flies)); hurt(fighter: s.target, s.harm) }
        }
        // Drawn towards where their target is now
        for i in shots.indices where shots[i].isFight && shots[i].isAttack { shots[i].toX = guards[shots[i].target].x; shots[i].toY = guards[shots[i].target].y }
        for i in shots.indices where !shots[i].isAttack && shots[i].target >= 0 { shots[i].toX = fighters[shots[i].target].x; shots[i].toY = fighters[shots[i].target].y }
    }
    /// Half the harm for everything near, apart from the target itself, and for guards on the ground.
    private mutating func strike(x: Int, y: Int, _ reach: Int, _ harm: Int, but: Int) {
        for n in pieces.indices where n != but && pieces[n].isUp && far(x, y, n) <= reach * reach { hurt(piece: n, harm / 2) }
        sweep(guards: x, y, reach, harm / 2, flies: false, but: -1)
    }

    // MARK: Defences

    /// How far it reaches now: a fifth farther while a Radar stands near. A second one adds nothing. At night a tower sees a tenth less far, unless it stands in the light of a Searchlight.
    private mutating func lookRound() {
        guard reaches.isEmpty else { return }
        let near = Kind.radar.aura!, masts = radars.filter { pieces[$0].isUp }, lit = lights.filter { pieces[$0].isUp }
        var all = pieces.map { $0.kind.arms?.reach ?? $0.kind.aura ?? 0 }
        func isNear(_ n: Int, _ m: Int, _ far: Int) -> Bool { Self.square(pieces[m].midX - pieces[n].midX, pieces[m].midY - pieces[n].midY) <= far * far }
        for n in all.indices where all[n] > 0 && masts.contains(where: { $0 != n && isNear(n, $0, near) }) { all[n] = all[n] * 6 / 5 }
        let sight = all
        if setup.time == .night { for n in all.indices where all[n] > 0 && pieces[n].kind.arms != nil && !lit.contains(where: { isNear(n, $0, sight[$0]) }) { all[n] = sight[n] * 9 / 10 } }
        reaches = all
    }
    /// A mine goes off under the first walker, once, and hits all walkers near.
    private mutating func lurk(_ n: Int) {
        let p = pieces[n], a = p.kind.arms!
        func walkers(_ r: Int) -> [Int] { fighters.indices.filter { fighters[$0].isUp && !fighters[$0].troop.flies && Self.square(fighters[$0].x - p.midX, fighters[$0].y - p.midY) <= r * r } }
        guard !walkers(a.reach).isEmpty else { return }
        pieces[n].health = 0
        events.append(.burst(.mine, x: p.midX, y: p.midY))
        for f in walkers(a.splash) where fighters[f].troop != .engineer { hurt(fighter: f, Rules.grown(a.harm, p.level)) }
    }
    /// The ray of the Laser Tower: from the tower through its target as far as it reaches. Everybody near the line is hit.
    private mutating func burn(_ n: Int, _ t: Int, _ a: Kind.Arms, _ harm: Int) {
        lookRound()
        let x = pieces[n].midX, y = pieces[n].midY, far = reaches[n], dx = fighters[t].x - x, dy = fighters[t].y - y, long = Self.square(dx, dy), d = max(1, Int(Double(long).squareRoot()))
        events.append(.shot(.laser, n))
        // Only to be seen: it has done its harm already
        shots.append(Shot(kind: .ray, fromX: x, fromY: y, start: step, end: step + 4, toX: x + dx * far / d, toY: y + dy * far / d, target: -1, harm: 0, splash: 0, isAttack: false))
        for f in fighters.indices where fighters[f].isUp {
            let fx = fighters[f].x - x, fy = fighters[f].y - y, away = Self.square(fx, fy), beside = fx * dy - fy * dx
            guard f == t || (away <= far * far && (long == 0 ? away <= a.splash * a.splash : fx * dx + fy * dy >= 0 && beside * beside <= a.splash * a.splash * long)) else { continue }
            hurt(fighter: f, harm)
        }
    }

    private mutating func defend(_ n: Int) {
        let p = pieces[n]
        // Radar and Searchlight do not shoot
        guard let a = p.kind.arms else { return }
        lookRound()
        let x = p.midX, y = p.midY, far = reaches[n]
        if pieces[n].wait > 0, !isFrozen(x, y) { pieces[n].wait = max(0, pieces[n].wait - tempo(x, y, isGuard: true)) }
        func isInReach(_ f: Fighter) -> Bool {
            guard f.isUp, f.troop.flies ? a.air : a.ground else { return false }
            let d = Self.square(f.x - x, f.y - y)
            return d <= far * far && d >= a.blind * a.blind
        }
        if p.kind == .bramble {
            guard pieces[n].wait == 0 else { return }
            let near = fighters.indices.filter { isInReach(fighters[$0]) }
            guard !near.isEmpty else { return }
            pieces[n].wait = a.every
            events.append(.shot(.bramble, n))
            for f in near { hurt(fighter: f, Rules.grown(a.harm, p.level)); fighters[f].slowed = step + a.every + 2 }
            return
        }
        // What is made against flyers lets go of a walker as soon as one of them comes
        let isFlyer = a.walkers < 100 && fighters.contains { $0.troop.flies && isInReach($0) }
        if p.target < 0 || !isInReach(fighters[p.target]) || (isFlyer && !fighters[p.target].troop.flies) {
            var best = Int.max, found = -1
            for f in fighters.indices where isInReach(fighters[f]) && (!isFlyer || fighters[f].troop.flies) {
                let d = Self.square(fighters[f].x - x, fighters[f].y - y)
                if d < best { best = d; found = f }
            }
            pieces[n].target = found
            pieces[n].heat = 0
        }
        let t = pieces[n].target
        pieces[n].aims = t < 0 ? nil : t
        guard t >= 0 else { return }
        if p.kind == .sunglass, pieces[n].heat < 80 { pieces[n].heat += 1 }
        guard pieces[n].wait == 0 else { return }
        pieces[n].wait = a.every
        let harm = weakened(Rules.grown(a.harm, p.level), x, y, isGuard: true)
        if p.kind == .laser {
            burn(n, t, a, harm)
        } else if p.kind == .sunglass {
            hurt(fighter: t, harm * (10 + pieces[n].heat * 7 / 8) / 10)
        } else {
            let f = fighters[t], isLess = a.walkers < 100 && !f.troop.flies
            events.append(.shot(p.kind, n))
            let kind: Shot.Kind = switch p.kind { case .nest: .arrow; case .kite: .lance; case .gunpost: .bullet; case .rockets: .rocket; case .shock: .spark; case .flak: .flak; case .missiles: .missile; case .mortar: .bomb; default: .boulder }
            // The rockets of a salvo come down one after another
            for k in 0..<a.salvo {
                shots.append(Shot(kind: kind, fromX: x, fromY: y, start: step, end: step + a.flight + k * 4, toX: f.x, toY: f.y,
                                  target: kind == .boulder || kind == .rocket || kind == .bomb ? -1 : t, harm: isLess ? harm * a.walkers / 100 : harm, splash: isLess ? 0 : a.splash, isAttack: false))
            }
            jump(from: t, harm, a)
        }
    }

    /// A stroke goes on to the nearest one it has not hit, each time with six tenths of the harm.
    private mutating func jump(from first: Int, _ harm: Int, _ a: Kind.Arms) {
        var hit = [first], harm = harm
        for _ in 0..<a.jumps {
            let last = fighters[hit.last!]
            var best = 2000 * 2000 + 1, found = -1
            for f in fighters.indices where fighters[f].isUp && !hit.contains(f) {
                let d = Self.square(fighters[f].x - last.x, fighters[f].y - last.y)
                if d < best { best = d; found = f }
            }
            guard found >= 0 else { return }
            harm = harm * 6 / 10
            hit.append(found)
            shots.append(Shot(kind: .spark, fromX: last.x, fromY: last.y, start: step, end: step + a.flight, toX: fighters[found].x, toY: fighters[found].y, target: found, harm: harm, splash: 0, isAttack: false))
        }
    }

    // MARK: Troops

    private func choose(_ n: Int) -> Int {
        let f = fighters[n]
        func nearest(_ isWanted: (Kind) -> Bool) -> Int {
            var best = Int.max, found = -1
            for i in 0..<buildingCount where pieces[i].isUp && isWanted(pieces[i].kind) { let d = far(f.x, f.y, i); if d < best { best = d; found = i } }
            return found
        }
        switch f.troop {
        case .magpie, .rogue: let t = nearest(\.isStore); return t >= 0 ? t : nearest { _ in true }
        case .wolf: let t = nearest(\.isPen); return t >= 0 ? t : nearest { _ in true }
        case .engineer:
            var best = Int.max, found = -1
            for i in buildingCount..<pieces.count - mines.count where pieces[i].isUp { let d = far(f.x, f.y, i); if d < best { best = d; found = i } }
            return found >= 0 ? found : nearest { _ in true }
        case .jet:
            let t = nearest { $0.arms?.air == true }
            if t >= 0 { return t }
            fallthrough
        case .bull, .robot, .copter, .smith: let t = nearest(\.isDefence); return t >= 0 ? t : nearest { _ in true }
        default: return nearest { _ in true }
        }
    }
    private mutating func act(_ n: Int) {
        if fighters[n].wait > 0 { fighters[n].wait = max(0, fighters[n].wait - tempo(fighters[n].x, fighters[n].y, isGuard: false)) }
        fighters[n].isMoving = false
        if fighters[n].troop.heals { tend(n); return }
        if !guards.isEmpty, clash(n) { return }
        if fighters[n].target < 0 || !pieces[fighters[n].target].isUp {
            fighters[n].target = choose(n)
            guard fighters[n].target >= 0 else { return }
        }
        let t = fighters[n].target, a = fighters[n].troop.arms
        if fighters[n].troop == .jet { pass(n, t, a); return }
        if far(fighters[n].x, fighters[n].y, t) <= a.reach * a.reach { attack(n, t); return }
        if a.reach > 0, fighters[n].troop.flies { fly(n, t); return }
        if let block = walk(n, to: t) { attack(n, block) }
    }
    /// The Fighter Jet never stands: over its target, straight on, and back from there.
    private mutating func pass(_ n: Int, _ t: Int, _ a: Troop.Arms) {
        if !fighters[n].isBound, far(fighters[n].x, fighters[n].y, t) <= a.reach * a.reach {
            let p = pieces[t], least = grid.low * 1000, most = (grid.low + grid.side) * 1000 - 1
            var dx = p.midX - fighters[n].x, dy = p.midY - fighters[n].y
            if dx == 0, dy == 0 { dx = 1; dy = 0 }
            let d = max(1, Int(Double(Self.square(dx, dy)).squareRoot()))
            attack(n, t)
            fighters[n].goalX = min(max(least, p.midX + dx * Rules.pass / d), most)
            fighters[n].goalY = min(max(least, p.midY + dy * Rules.pass / d), most)
            fighters[n].isBound = true
        }
        if !fighters[n].isBound { fly(n, t) } else if go(n, fighters[n].goalX, fighters[n].goalY) { fighters[n].isBound = false }
    }
    private mutating func attack(_ n: Int, _ t: Int) {
        let f = fighters[n], a = f.troop.arms, p = pieces[t]
        // To the middle of its nearest side, so a fighter looks at what it strikes
        fighters[n].lookX = p.midX
        fighters[n].lookY = p.midY
        guard f.wait == 0 else { return }
        fighters[n].wait = a.every
        fighters[n].struck = step
        var harm = weakened(Rules.grown(a.harm, f.rank) * setup.might / 100, f.x, f.y, isGuard: false)
        events.append(.blow(n))
        // Whoever strikes an electric fence from close by gets a stroke back. The Ram Crew is gone with its blow, and an Engineer knows how
        if p.isLive, !f.troop.flies, a.flight == 0, a.reach <= Rules.fenceReach, f.troop != .ram, f.troop != .engineer {
            events.append(.hit(.spark, x: f.x, y: f.y, flies: false))
            hurt(fighter: n, Rules.grown(Rules.fenceHarm, p.level))
        }
        switch f.troop {
        case .ram:
            // Everything for walls, a tenth for buildings
            fighters[n].health = 0
            events.append(.burst(nil, x: f.x, y: f.y))
            events.append(.beaten(n))
            let x = min(max(f.x, p.at.x * 1000), (p.at.x + p.kind.size) * 1000), y = min(max(f.y, p.at.y * 1000), (p.at.y + p.kind.size) * 1000)
            for i in pieces.indices where pieces[i].isUp && far(x, y, i) <= a.splash * a.splash { hurt(piece: i, pieces[i].kind == .wall ? harm : harm / 10) }
            sweep(guards: f.x, f.y, a.splash, harm / 10, flies: false, but: -1)
        case .magpie:
            if p.kind.isStore { harm *= 3 }
            hurt(piece: t, harm)
        case .engineer: hurt(piece: t, p.kind == .wall ? harm * Rules.tools : harm)
        case .boar: hurt(piece: t, p.kind == .wall ? harm * Rules.tusks : harm)
        case .troll: hurt(piece: t, p.kind == .wall ? harm * Rules.fists : harm)
        case .owl:
            strike(x: f.x, y: f.y, a.splash, harm, but: t)
            hurt(piece: t, harm)
        default:
            if a.flight > 0 {
                // The shots of a burst come one after another
                for k in 0..<a.salvo { shots.append(Shot(kind: f.troop.shot, fromX: f.x, fromY: f.y, start: step, end: step + a.flight + k * 3, toX: p.midX, toY: p.midY, target: t, harm: harm, splash: a.splash, isAttack: true)) }
            } else { hurt(piece: t, harm) }
        }
    }
    private func pace(_ n: Int) -> Int {
        var p = fighters[n].troop.arms.pace
        if isStone(fighters[n].troop) { p = p * Rules.stonePace / 100 }
        if !wet.isEmpty, !fighters[n].troop.flies, wet[grid.index(x: fighters[n].x, y: fighters[n].y)] { p = p * Rules.wading / 100 }
        p = paced(p, fighters[n], isGuard: false)
        return fighters[n].slowed > step ? p * 3 / 5 : p
    }
    /// Moves straight to a place. True on arrival.
    private mutating func go(_ n: Int, _ x: Int, _ y: Int) -> Bool {
        let v = pace(n)
        if v == 0 { return false }
        return fighters[n].go(x, y, v)
    }
    private mutating func fly(_ n: Int, _ t: Int) { _ = go(n, pieces[t].midX, pieces[t].midY) }

    /// One step on the way to a piece. Gives back what stands in the way.
    private mutating func walk(_ n: Int, to t: Int) -> Int? {
        if !fighters[n].isBound {
            let climbs = fighters[n].troop == .spider, isRam = fighters[n].troop == .ram || fighters[n].troop.isBreaker || climbs, isToWalls = pieces[t].kind == .wall, key = isToWalls ? -1 : isRam ? t + 100_000 : t
            // One way for all Engineers: to whatever wall is nearest on foot
            if isToWalls, ways[key] == nil { ways[key] = Way(to: pieces.filter { $0.kind == .wall && $0.isUp }.map(\.at), grid, solid: solid, wet: wet, target: -1, wall: Rules.wallCost, isWall: pieces.map { $0.kind == .wall }) }
            if ways[key] == nil { ways[key] = Way(to: Building.spots(pieces[t].kind, pieces[t].at), grid, solid: solid, wet: wet, target: t, wall: isRam ? 0 : Rules.wallCost, isWall: pieces.map { $0.kind == .wall }) }
            let next = ways[key]!.next[grid.index(x: fighters[n].x, y: fighters[n].y)]
            guard next >= 0 else { return nil }
            let s = solid[Int(next)]
            if s >= 0, s != t, !climbs || pieces[s].kind != .wall { return s }
            let to = grid.spot(Int(next))
            fighters[n].goalX = to.x * 1000 + 500 + fighters[n].offX
            fighters[n].goalY = to.y * 1000 + 500 + fighters[n].offY
            fighters[n].isBound = true
        }
        if go(n, fighters[n].goalX, fighters[n].goalY) { fighters[n].isBound = false }
        return nil
    }

    /// The Herbalist and the Ambulance: each stays near a friend and heals everybody around.
    private mutating func tend(_ n: Int) {
        let me = fighters[n], a = me.troop.arms
        if me.friend < 0 || !fighters[me.friend].isUp {
            var best = Int.max, found = -1
            for i in fighters.indices where fighters[i].isUp && !fighters[i].troop.heals && fighters[i].troop != .ram {
                let d = Self.square(fighters[i].x - me.x, fighters[i].y - me.y)
                if d < best { best = d; found = i }
            }
            fighters[n].friend = found
            guard found >= 0 else { return }
        }
        let friend = fighters[fighters[n].friend], d = Self.square(friend.x - me.x, friend.y - me.y)
        if fighters[n].wait == 0 {
            let hurtOnes = fighters.indices.filter { $0 != n && fighters[$0].isUp && fighters[$0].health < fighters[$0].most && Self.square(fighters[$0].x - me.x, fighters[$0].y - me.y) <= a.reach * a.reach }
            if !hurtOnes.isEmpty {
                fighters[n].wait = a.every
                fighters[n].struck = step
                for i in hurtOnes { heal(i, Rules.grown(a.harm, me.rank) * setup.might / 100) }
            }
        }
        // On the friend's own way; where something blocks it, it waits until the others have opened it
        if d > 1600 * 1600, friend.target >= 0, pieces[friend.target].isUp, far(me.x, me.y, friend.target) > 1500 * 1500 { _ = walk(n, to: friend.target) }
    }

    /// A fingerprint of everything that matters. Two battles that agree here are the same.
    public var print: UInt64 {
        var h: UInt64 = 0xCBF2_9CE4_8422_2325
        func add(_ n: Int) { h = (h ^ UInt64(bitPattern: Int64(n))) &* 0x100_0000_01B3; h ^= h >> 29 }
        add(step); add(isOver ? 1 : 0); add(outcome.share); add(outcome.stars); add(outcome.loot.stone); add(outcome.loot.honey)
        for p in pieces { add(p.health); add(p.target); add(p.wait); add(p.heat) }
        for f in fighters { add(f.x); add(f.y); add(f.health); add(f.target); add(f.wait) }
        for g in guards { add(g.x); add(g.y); add(g.health); add(g.target); add(g.wait) }
        for s in shots { add(s.end); add(s.target); add(s.toX) }
        for c in circles { add(c.x); add(c.end) }
        for s in spells { add(s.who); add(s.end); add(s.target) }
        // Only where there are some of the later troops, so that battles without them keep their fingerprint
        let old = Troop.copter.number
        for n in left.troops.prefix(old) + left.helps { add(n) }
        if setup.army.troops.dropFirst(old).contains(where: { $0 > 0 }) { for n in left.troops.dropFirst(old) { add(n) } }
        return h
    }
    /// What goes home: all that did not land or still stand. Helps that were not used, too.
    public var home: Army {
        var a = left
        for f in fighters where f.isUp && f.troop.isTrained { a[f.troop] += 1 }
        return a
    }
}

/// The shortest way to a target from every square, worked out from the target outwards.
struct Way: Sendable {
    /// The next square, or -1 at the target.
    private(set) var next: [Int16]
    init(to target: [Spot], _ grid: Grid = Grid(), solid: [Int], wet: [Bool] = [], quick: [Bool] = [], target t: Int, wall: Int, isWall: [Bool], isClosed: Bool = false) {
        let side = grid.side, all = side * side
        var next = [Int16](repeating: -1, count: all), cost = [Int32](repeating: .max, count: all)
        // Buckets by cost: no step costs more than 10 + 100 + 8, since nothing solid stands in water
        // Quick: roads, for cars. There a square takes ten, and sixteen everywhere else, as in `Rules.driving`
        // Closed: nobody goes through anything solid
        let ring = 128
        var buckets = [[Int16]](repeating: [], count: ring)
        for s in target { cost[grid.index(s)] = 0; buckets[0].append(Int16(grid.index(s))) }
        func extra(_ c: Int) -> Int { let s = solid[c]; return s < 0 || s == t ? 0 : isWall[s] ? wall : Rules.blockCost }
        var now = 0, waiting = target.count
        while waiting > 0 {
            while let c16 = buckets[now % ring].popLast() {
                waiting -= 1
                let c = Int(c16)
                guard Int(cost[c]) == now else { continue }
                let x = c % side, y = c / side, isSolid = solid[c] >= 0 && solid[c] != t
                for dy in -1...1 {
                    for dx in -1...1 where dx != 0 || dy != 0 {
                        let nx = x + dx, ny = y + dy
                        guard nx >= 0, ny >= 0, nx < side, ny < side else { continue }
                        let m = ny * side + nx, isSlanted = dx != 0 && dy != 0
                        if isClosed, solid[m] >= 0 { continue }
                        if isSlanted {
                            // Not into or out of something solid, and not between two corners
                            let a = solid[y * side + nx], b = solid[ny * side + x]
                            if isSolid || solid[m] >= 0 || (a >= 0 && a != t) || (b >= 0 && b != t) { continue }
                        }
                        // Entering `c` from `m` costs what stands on `c`
                        var k = now + (isSlanted ? 14 : 10) + extra(c)
                        // Half of the step is on each square, and in water it takes two and a half times as long
                        if !quick.isEmpty {
                            if !quick[c] { k += isSlanted ? 4 : 3 }
                            if !quick[m] { k += isSlanted ? 4 : 3 }
                        }
                        if !wet.isEmpty { if wet[c] { k += isSlanted ? 11 : 8 }; if wet[m] { k += isSlanted ? 10 : 7 } }
                        if k < Int(cost[m]) { cost[m] = Int32(k); next[m] = Int16(c); buckets[k % ring].append(Int16(m)); waiting += 1 }
                    }
                }
            }
            now += 1
        }
        self.next = next
    }
}

/// A battle that can be seen again.
public struct Replay: Codable, Equatable, Sendable {
    public var rules: Int, setup: Setup, orders: [Order]
    /// Where it stands, for a raid that is going on; where it ended, for one that is over.
    public var step: Int
    public init(_ b: Battle) { rules = Rules.version; setup = b.setup; orders = b.orders; step = b.step }
    public var isCurrent: Bool { rules == Rules.version }
    public var isSound: Bool { setup.isSound && (0...Rules.longest).contains(step) && orders.count <= 2000 && orders.allSatisfy { (0...step).contains($0.step) && $0.isSound } && zip(orders, orders.dropFirst()).allSatisfy { $0.step <= $1.step } }
    /// The battle at a step, worked out from the start.
    public func battle(at step: Int) -> Battle { var p = Player(self); p.go(to: step); return p.battle }

    /// Plays the orders at their steps.
    public struct Player: Sendable {
        public private(set) var battle: Battle
        private let orders: [Order], end: Int
        private var given = 0
        public init(_ r: Replay) { battle = Battle(r.setup); orders = r.orders; end = r.step; give() }
        public var isAtEnd: Bool { battle.isOver || battle.step >= end }
        private mutating func give() { while given < orders.count, orders[given].step <= battle.step { battle.give(orders[given].what, x: orders[given].x, y: orders[given].y); given += 1 } }
        public mutating func advance() { guard !isAtEnd else { return }; battle.advance(); give() }
        /// At once to an end that is known already.
        public mutating func jump(to end: Battle) { battle = end; given = orders.count }
        public mutating func go(to step: Int) { while !isAtEnd, battle.step < step { advance() } }
    }
}
