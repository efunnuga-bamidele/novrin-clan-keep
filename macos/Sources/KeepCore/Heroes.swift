// Heroes: one of each, with a name, a level and a power.
//
// In a battle a hero is a fighter like the others: in `fighters` when it came on a raid, in `guards` when it defends. `Troop.isHero` tells it apart; no army holds it.
// A power is started by the order `.power`. At home nobody gives orders, so there a hero starts it by itself, see `consider`.
// What lasts is a `Spell`. Without spells no step asks for anything here, so a battle without heroes goes as before.

/// A hero who goes along on a raid.
public struct Called: Codable, Equatable, Sendable {
    public var troop: Troop, rank: Int
    public init(_ troop: Troop, rank: Int) { self.troop = troop; self.rank = rank }
    var isSound: Bool { troop.isHero && (1...Rules.top).contains(rank) }
}

extension Rules {
    public static let mostCalled = 3
    /// Seconds of play that one who fell rests.
    static let heroRest = 300.0
    /// In hundredths: the harm left under a shield, the strength left under a curse, the harm a marked one takes, and that of the Hunter to beasts.
    static let shielded = 40, cursed = 55, marked = 200, hunting = 200
    /// More loot with a Rogue, in hundredths.
    static let sleight = 10
    /// What is left at home of the harm or the healing of a power, in hundredths: raiders come in crowds, and a guard is spread out.
    static func atHome(_ t: Troop) -> Int { switch t { case .mage: 40; case .druid, .paladin: 170; default: 100 } }
    /// The harm of a hero's own arms at home, in hundredths, so that all are worth about as much there.
    static func own(_ t: Troop) -> Int { switch t { case .mage: 45; case .frost: 70; case .hunter: 125; case .druid: 145; case .paladin: 200; case .smith: 190; case .tamer: 115; case .rogue: 115; default: 100 } }
    /// At home a power waits until this many raiders are near, or a great one.
    static let worthIt = 3
}

extension Troop {
    public static let heroes: [Troop] = [.knight, .mage, .hunter, .druid, .tamer, .witch, .rogue, .paladin, .frost, .smith, .bard, .necromancer]
    public var isHero: Bool { Self.heroes.contains(self) }
    /// What a hero or a Shade is, in one row. `uses`: powers in a battle. `reach`, `lasts` and `harm` are those of the power.
    struct Hero: Sendable {
        let title: String, own: String, power: String, about: String, goal: String, arms: Arms
        let uses: Int, reach: Int, lasts: Int, harm: Int
    }
    var hero: Hero {
        switch self {
        case .knight: Hero(title: "Knight", own: "Aldric Thornwall", power: "Shield Wall", about: "For six seconds all friends near take less than half the harm.", goal: "The nearest building",
                           arms: Arms(health: 450, harm: 24, every: 20, reach: 1200, pace: 85), uses: 2, reach: 4000, lasts: 120, harm: 0)
        case .mage: Hero(title: "Mage", own: "Ysolde Emberlane", power: "Rain of Fire", about: "Fire falls on everything around the target, from afar.", goal: "The nearest building",
                         arms: Arms(health: 400, harm: 32, every: 26, reach: 4600, pace: 75, splash: 300, flight: 8), uses: 2, reach: 2600, lasts: 0, harm: 110)
        case .frost: Hero(title: "Frost Mage", own: "Neve Hollowmere", power: "Deep Cold", about: "For five seconds enemies near walk and strike half as fast. Towers, too.", goal: "The nearest building",
                          arms: Arms(health: 380, harm: 34, every: 24, reach: 4400, pace: 75, flight: 8), uses: 2, reach: 6000, lasts: 100, harm: 0)
        case .witch: Hero(title: "Witch", own: "Morwen Sedge", power: "Curse", about: "For eight seconds enemies near strike with little more than half their strength.", goal: "The nearest building",
                          arms: Arms(health: 360, harm: 28, every: 24, reach: 4200, pace: 80, flight: 8), uses: 2, reach: 6500, lasts: 160, harm: 0)
        case .hunter: Hero(title: "Hunter", own: "Corin Ashbow", power: "Hunter's Mark", about: "For ten seconds the strongest enemy near takes twice the harm. Beasts always take twice the harm from the Hunter.", goal: "The nearest building",
                           arms: Arms(health: 330, harm: 25, every: 16, reach: 5000, pace: 95, flight: 5), uses: 2, reach: 8000, lasts: 200, harm: 0)
        case .tamer: Hero(title: "Tamer", own: "Brannoch Wilder", power: "Call of the Pack", about: "Five wolves fight beside the Tamer for fifteen seconds.", goal: "The nearest building",
                          arms: Arms(health: 340, harm: 18, every: 20, reach: 1300, pace: 95), uses: 2, reach: 6000, lasts: 300, harm: 5)
        case .druid: Hero(title: "Druid", own: "Fenna Oakmantle", power: "Living Roots", about: "Roots hold all walkers near for four seconds, and friends are healed.", goal: "The nearest building",
                          arms: Arms(health: 390, harm: 30, every: 22, reach: 3600, pace: 78, flight: 7), uses: 2, reach: 5000, lasts: 80, harm: 150)
        case .paladin: Hero(title: "Paladin", own: "Oswin Brightmere", power: "Healing Light", about: "Heals all friends near at once, and the Paladin.", goal: "The nearest building",
                            arms: Arms(health: 500, harm: 20, every: 20, reach: 1200, pace: 80), uses: 2, reach: 5000, lasts: 0, harm: 330)
        case .rogue: Hero(title: "Rogue", own: "Vesper Quill", power: "Open Gates", about: "Three walls near fall at once. At home it is a hard blow from behind. With the Rogue a raid brings a tenth more.", goal: "Stores first",
                          arms: Arms(health: 400, harm: 29, every: 14, reach: 1200, pace: 130), uses: 2, reach: 6000, lasts: 0, harm: 520)
        case .necromancer: Hero(title: "Necromancer", own: "Sabine Gravelow", power: "Shades", about: "Six shades fight for twelve seconds, and are gone.", goal: "The nearest building",
                                arms: Arms(health: 380, harm: 30, every: 24, reach: 4200, pace: 72, flight: 9), uses: 2, reach: 6000, lasts: 240, harm: 6)
        case .bard: Hero(title: "Bard", own: "Lorcan Merriwether", power: "Marching Song", about: "For seven seconds all friends near walk and strike half as fast again.", goal: "The nearest building",
                         arms: Arms(health: 400, harm: 23, every: 20, reach: 3000, pace: 90, flight: 5), uses: 2, reach: 5000, lasts: 140, harm: 0)
        case .smith: Hero(title: "Dwarf Smith", own: "Durgan Coalbeard", power: "Hammer and Tongs", about: "At home buildings near are mended for ten seconds. On a raid the hammer strikes all that is built near.", goal: "Defences first",
                          arms: Arms(health: 650, harm: 34, every: 24, reach: 1200, pace: 72), uses: 2, reach: 4500, lasts: 200, harm: 90)
        default: Hero(title: "Shade", own: "", power: "", about: "Called by the Necromancer, and soon gone.", goal: "The nearest building", arms: Arms(health: 85, harm: 13, every: 18, reach: 1100, pace: 105), uses: 0, reach: 0, lasts: 0, harm: 0)
        }
    }
    /// The name of its own, and what its power is called and does.
    public var ownName: String { hero.own }
    /// How far its power reaches, in thousandths of a square.
    public var powerReach: Int { hero.reach }
    public var power: (name: String, about: String, uses: Int) { (hero.power, hero.about, hero.uses) }
    var isMagic: Bool { isHero || self == .shade }
    /// Who may stand in a `Post`.
    func mayGuard(_ count: Int) -> Bool { isTrained || self == .car || ((isHero || isTame) && count == 1) }
}

extension Battle {
    /// A power that lasts. It goes where its hero goes, and ends with it.
    public struct Spell: Sendable {
        public let troop: Troop, isGuard: Bool, who: Int, start: Int, end: Int
        /// For the Hunter: who is marked, in `fighters` or `guards`, or a piece.
        public internal(set) var target = -1, isPiece = false
    }
    func hero(of s: Spell) -> Fighter { s.isGuard ? guards[s.who] : fighters[s.who] }
    /// Is this power of that side at work here?
    private func rules(_ t: Troop, _ isGuard: Bool, _ x: Int, _ y: Int) -> Bool {
        spells.contains { $0.troop == t && $0.isGuard == isGuard && { Self.square($0.x - x, $0.y - y) <= t.hero.reach * t.hero.reach }(hero(of: $0)) }
    }
    mutating func fade() {
        let now = spells.filter { $0.end > step && hero(of: $0).isUp }
        if now.count < spells.count { spells = now }
        for n in fighters.indices where fighters[n].until <= step && fighters[n].isUp { fighters[n].health = 0; events.append(.beaten(n)) }
        for n in guards.indices where guards[n].until <= step && guards[n].isUp { guards[n].health = 0; events.append(.guardBeaten(n)) }
        for s in spells where s.troop == .smith && (step - s.start) % 20 == 0 {
            let me = hero(of: s), r = Troop.smith.hero.reach
            for i in pieces.indices where pieces[i].isUp && pieces[i].kind != .mine && Self.square(pieces[i].midX - me.x, pieces[i].midY - me.y) <= r * r { pieces[i].health = min(pieces[i].most, pieces[i].health + pieces[i].most * 13 / 100) }
        }
    }

    // MARK: What spells change. `isGuard` is always the side of the one it is about

    /// What is left of harm that one of a side takes.
    func eased(_ harm: Int, _ n: Int, isGuard: Bool) -> Int {
        guard !spells.isEmpty else { return harm }
        let f = isGuard ? guards[n] : fighters[n]
        var h = spells.contains { $0.troop == .hunter && $0.isGuard != isGuard && !$0.isPiece && $0.target == n } ? harm * Rules.marked / 100 : harm
        if rules(.knight, isGuard, f.x, f.y) { h = max(1, h * Rules.shielded / 100) }
        return h
    }
    func eased(_ harm: Int, piece n: Int) -> Int { !spells.isEmpty && spells.contains { $0.isPiece && $0.target == n } ? harm * Rules.marked / 100 : harm }
    /// The strength of a blow from here.
    func weakened(_ harm: Int, _ x: Int, _ y: Int, isGuard: Bool) -> Int { !spells.isEmpty && rules(.witch, !isGuard, x, y) ? max(1, harm * Rules.cursed / 100) : harm }
    /// How far somebody's wait goes down in this step: 0 in the cold every second step, 2 with a song every second step.
    func tempo(_ x: Int, _ y: Int, isGuard: Bool) -> Int {
        guard !spells.isEmpty, step % 2 == 0 else { return 1 }
        return 1 + (rules(.bard, isGuard, x, y) ? 1 : 0) - (rules(.frost, !isGuard, x, y) ? 1 : 0)
    }
    func paced(_ pace: Int, _ f: Fighter, isGuard: Bool) -> Int {
        guard !spells.isEmpty else { return pace }
        if !f.troop.flies, rules(.druid, !isGuard, f.x, f.y) { return 0 }
        return pace * (rules(.bard, isGuard, f.x, f.y) ? 150 : 100) / (rules(.frost, !isGuard, f.x, f.y) ? 200 : 100)
    }

    // MARK: Powers

    /// Who can start that power now: in `fighters`.
    public func ready(_ t: Troop) -> Int? { t.isHero ? fighters.indices.first { fighters[$0].troop == t && fighters[$0].isUp && fighters[$0].used < t.hero.uses } : nil }

    /// At home: when enough raiders are near, or a friend or a building needs it.
    mutating func consider(_ n: Int) {
        let me = guards[n], p = me.troop.hero
        guard me.used < p.uses, (step + n) % 10 == 0, !spells.contains(where: { $0.isGuard && $0.who == n }) else { return }
        func isNear(_ x: Int, _ y: Int, _ r: Int) -> Bool { Self.square(x - me.x, y - me.y) <= r * r }
        func isWeak(_ health: Int, _ most: Int) -> Bool { health * 10 < most * 6 }
        var r = min(p.reach, 5000)
        let isNeeded: Bool
        switch me.troop {
        case .paladin: isNeeded = isWeak(me.health, me.most) || guards.count { $0.isUp && isWeak($0.health, $0.most) && isNear($0.x, $0.y, p.reach) } >= Rules.worthIt
        case .smith: isNeeded = pieces.contains { $0.isUp && $0.kind != .mine && isWeak($0.health, $0.most) && isNear($0.midX, $0.midY, p.reach) }
        // Falls where the Mage aims
        case .mage: r = p.reach; isNeeded = me.target >= 0 && fighters[me.target].isUp && isNear(fighters[me.target].x, fighters[me.target].y, me.troop.arms.reach)
        default: isNeeded = true
        }
        let x = me.troop == .mage && me.target >= 0 ? fighters[me.target].x : me.x, y = me.troop == .mage && me.target >= 0 ? fighters[me.target].y : me.y
        let near = fighters.indices.filter { fighters[$0].isUp && Self.square(fighters[$0].x - x, fighters[$0].y - y) <= r * r }
        guard isNeeded, me.troop == .smith || near.count >= Rules.worthIt || near.contains(where: { fighters[$0].troop.room >= 8 }) || (!near.isEmpty && isWeak(me.health, me.most)) else { return }
        start(n, isGuard: true)
    }

    /// The same for a hero on a raid whom the automatic player leads. It only looks: the power itself is an order, so a replay has it.
    func isTime(_ n: Int) -> Bool {
        let me = fighters[n], t = me.troop, p = t.hero
        guard t.isHero, me.isUp, me.used < p.uses, !spells.contains(where: { !$0.isGuard && $0.who == n }) else { return false }
        func isNear(_ x: Int, _ y: Int, _ r: Int) -> Bool { Self.square(x - me.x, y - me.y) <= r * r }
        func isWeak(_ f: Fighter) -> Bool { f.health * 10 < f.most * 6 }
        let r = min(p.reach, 5000), goal = me.target >= 0 && pieces[me.target].isUp ? me.target : -1
        func built(_ r: Int, _ isWanted: (Kind) -> Bool) -> Int { pieces.indices.count { pieces[$0].isUp && isWanted(pieces[$0].kind) && far(me.x, me.y, $0) <= r * r } }
        switch t {
        case .rogue: return built(1500) { $0 == .wall } > 0
        case .smith: return built(r) { $0 != .wall && $0 != .mine } >= Rules.worthIt
        case .mage where me.foe < 0: return goal >= 0 && far(me.x, me.y, goal) <= t.arms.reach * t.arms.reach
        case .paladin, .druid: if !isWeak(me), fighters.count(where: { $0.isUp && isWeak($0) && isNear($0.x, $0.y, p.reach) }) < Rules.worthIt { return false }
        default: break
        }
        return built(r, \.isDefence) > 0 || guards.count { $0.isUp && isNear($0.x, $0.y, r) } >= Rules.worthIt || isWeak(me)
    }

    mutating func start(_ n: Int, isGuard: Bool) {
        let me = isGuard ? guards[n] : fighters[n], t = me.troop, p = t.hero, reach = p.reach * p.reach, harm = Rules.grown(p.harm, me.rank) * (isGuard ? Rules.atHome(t) : 100) / 100
        if isGuard { guards[n].used += 1 } else { fighters[n].used += 1 }
        events.append(.power(n, isGuard: isGuard))
        var spell = Spell(troop: t, isGuard: isGuard, who: n, start: step, end: step + p.lasts)
        func isNear(_ f: Fighter) -> Bool { f.isUp && Self.square(f.x - me.x, f.y - me.y) <= reach }
        func near(_ i: Int) -> Int { far(me.x, me.y, i) }
        let foes = isGuard ? fighters : guards
        let strongest = foes.indices.filter { isNear(foes[$0]) }.max { (foes[$0].health, $1) < (foes[$1].health, $0) }
        switch t {
        case .mage:
            // On its target, or around itself when it has none yet
            let aim = isGuard ? me.target : me.foe >= 0 && guards[me.foe].isUp ? me.foe : -1
            var x = me.x, y = me.y
            if aim >= 0 { x = foes[aim].x; y = foes[aim].y } else if !isGuard, me.target >= 0 { x = pieces[me.target].midX; y = pieces[me.target].midY }
            events.append(.burst(.bomb, x: x, y: y))
            if isGuard { for i in fighters.indices where Self.square(fighters[i].x - x, fighters[i].y - y) <= reach { hurt(fighter: i, harm) } } else {
                for i in guards.indices where Self.square(guards[i].x - x, guards[i].y - y) <= reach { hurt(guard: i, harm) }
                for i in pieces.indices where far(x, y, i) <= reach { hurt(piece: i, harm) }
            }
        case .hunter:
            if let s = strongest { spell.target = s } else if !isGuard, let s = pieces.indices.filter({ pieces[$0].isUp && pieces[$0].kind.isDefence && near($0) <= reach }).min(by: { (near($0), $0) < (near($1), $1) }) { spell.target = s; spell.isPiece = true }
        case .tamer, .necromancer: summon(t == .tamer ? .wolf : .shade, p.harm, by: n, isGuard: isGuard, until: step + p.lasts)
        case .druid, .paladin:
            if isGuard { for i in guards.indices where isNear(guards[i]) { guards[i].health = min(guards[i].most, guards[i].health + harm); events.append(.guardHeal(i)) } }
            else { for i in fighters.indices where isNear(fighters[i]) { heal(i, harm) } }
        case .rogue:
            if isGuard { if let s = strongest { hurt(fighter: s, harm) } } else {
                for i in pieces.indices.filter({ pieces[$0].isUp && pieces[$0].kind == .wall && near($0) <= reach }).sorted(by: { (near($0), $0) < (near($1), $1) }).prefix(3) { hurt(piece: i, pieces[i].health) }
            }
        case .smith where !isGuard: for i in pieces.indices where near(i) <= reach { hurt(piece: i, harm) }
        default: break
        }
        if p.lasts > 0, t != .smith || isGuard { spells.append(spell) }
    }
    private mutating func summon(_ t: Troop, _ count: Int, by n: Int, isGuard: Bool, until: Int) {
        let me = isGuard ? guards[n] : fighters[n], health = t.health(me.rank)
        for k in 0..<count {
            // In the square of their master, which is free
            var f = Fighter(troop: t, rank: me.rank, most: health, x: me.x, y: me.y, health: health, lookX: me.lookX, lookY: me.lookY, offX: k * 110 - 260, offY: (k * 347) % 520 - 260)
            calledUntil = max(calledUntil, until)
            f.until = until; f.homeX = me.x; f.homeY = me.y
            if isGuard { guards.append(f) } else { fighters.append(f); hunted.append(0); events.append(.landed(fighters.count - 1)) }
        }
    }
}

// MARK: Raiders' heroes

extension Rules {
    /// The Keep from which raiders bring one now and then, and the one from which there may be two.
    static let raiderHeroes = 6, twoRaiderHeroes = 14
    /// One attack in so many has heroes.
    static let heroEvery = 3
    /// What a hero of the raiders counts, in housing room of their troops. It grows with the Keep: a larger crowd has more of a power. Measured with `KeepLab raiders`.
    static func heroWorth(_ rank: Int) -> Int { 6 + rank }
}

extension Called {
    static let raiders: [Troop] = [.witch, .knight, .mage]
    /// Who comes along with an attack on a village. `start` has numbers of its own here, so that an attack without heroes is the one it always was.
    public static func raiders(keep: Int, _ start: UInt64) -> [Called]? {
        var d = Dice(start &+ 3), who = raiders
        guard keep >= Rules.raiderHeroes, d.below(Rules.heroEvery) == 0 else { return nil }
        d.shuffle(&who)
        return who.prefix(keep >= Rules.twoRaiderHeroes ? 1 + d.below(2) : 1).map { Called($0, rank: min(keep, Rules.top)) }
    }
    /// Could raiders have brought these to that village?
    static func areRaiders(_ c: [Called], keep: Int) -> Bool {
        keep >= Rules.raiderHeroes && c.count <= (keep >= Rules.twoRaiderHeroes ? 2 : 1) && c.allSatisfy { raiders.contains($0.troop) && $0.rank == min(keep, Rules.top) }
    }
}

extension Setup {
    /// Raiders pay for their heroes: all of them together are as strong as the troops alone would have been.
    mutating func bring(_ called: [Called]?) {
        guard let called, !called.isEmpty else { return }
        let troops = Troop.allCases.reduce(0) { $0 + army[$1] * $1.room * Rules.grown(100, ranks[$1.number]) }
        let more = called.reduce(0) { $0 + Rules.heroWorth($1.rank) * Rules.grown(100, $1.rank) }
        heroes = called
        might = max(10, might * troops / max(1, troops + more))
    }
}

// MARK: The Guild Hall

extension Realm {
    public struct Hero: Codable, Equatable, Sendable {
        public internal(set) var troop: Troop, level = 1
        /// Seconds of play until it is back. Nil when it is there.
        public internal(set) var rests: Double?
        var isSound: Bool { troop.isHero && (1...Rules.top).contains(level) && (rests.map { $0 > 0 && $0 <= Rules.heroRest } ?? true) }
    }
    /// Who may be called at this level of the Guild Hall, and how far they may rise.
    public var knownHeroes: [Troop] { let l = level(.guildhall); return l == 0 ? [] : Array(Troop.heroes.prefix(2 + l)) }
    public var topHero: Int { min(Rules.top, 4 + level(.guildhall)) }
    public func hero(_ t: Troop) -> Hero? { heroes?.first { $0.troop == t } }
    /// Those who are not resting.
    public var freshHeroes: [Hero] { (heroes ?? []).filter { $0.rests == nil } }

    /// Coins and honey to call one (level 0), or for the next level.
    public static func heroPrice(_ level: Int) -> (coins: Int, honey: Int) { level == 0 ? (80, 600) : (20 + 15 * level, Kind.steps[min(level, Rules.top) - 1] * 5) }
    /// Calls a hero who is not here yet, or teaches one who is.
    public func whyNotTeach(_ t: Troop) -> Refusal? {
        guard t.isHero else { return .unknown }
        guard knownHeroes.contains(t) else { return .build(.guildhall, max(1, Troop.heroes.firstIndex(of: t)! - 1)) }
        let now = hero(t)?.level ?? 0, p = Self.heroPrice(now)
        if now >= Rules.top { return .top }
        if now >= topHero { return .build(.guildhall, now - 3) }
        if raid != nil { return .busy }
        if coins < p.coins { return .coins(p.coins - coins) }
        do throws(Refusal) { try check(Kind.Price(honey: p.honey)); return nil } catch { return error }
    }
    public mutating func teach(_ t: Troop) throws(Refusal) {
        if let r = whyNotTeach(t) { throw r }
        let p = Self.heroPrice(hero(t)?.level ?? 0)
        try payCoins(p.coins)
        try pay(Kind.Price(honey: p.honey))
        if let n = heroes?.firstIndex(where: { $0.troop == t }) { heroes![n].level += 1 } else { heroes = (heroes ?? []) + [Hero(troop: t)] }
    }
    /// For a raid: a setup with those who were chosen, as far as they are there.
    public func setup(_ target: Target, heroes chosen: [Troop]) -> Setup? {
        guard var s = setup(target) else { return nil }
        let there = freshHeroes.filter { chosen.contains($0.troop) }.prefix(Rules.mostCalled).map { Called($0.troop, rank: $0.level) }
        s.heroes = there.isEmpty ? nil : there
        return s
    }
    func areHere(_ c: [Called]?) -> Bool { (c ?? []).allSatisfy { c in freshHeroes.contains { $0.troop == c.troop && $0.level == c.rank } } }
    var heroPosts: [Post] {
        guard heroes != nil, let hall = base.buildings.first(where: { $0.kind == .guildhall }) else { return [] }
        return freshHeroes.map { Post($0.troop, rank: $0.level, count: 1, from: hall.id) }
    }
    /// Whoever fell in a battle rests now.
    mutating func rest(_ fighters: [Battle.Fighter]) {
        for f in fighters where f.troop.isHero && !f.isUp { if let n = heroes?.firstIndex(where: { $0.troop == f.troop }) { heroes![n].rests = Rules.heroRest } }
    }
    /// Time in which the player really plays. `play` does it too; call this one when no raiders come.
    public mutating func recover(_ seconds: Double) {
        guard heroes != nil, seconds.isFinite, seconds > 0 else { return }
        for n in heroes!.indices { if let r = heroes![n].rests { heroes![n].rests = r > min(seconds, 60) ? r - min(seconds, 60) : nil } }
        for n in (companions ?? []).indices { if let r = companions![n].rests { companions![n].rests = r > min(seconds, 60) ? r - min(seconds, 60) : nil } }
    }
    var areHeroesSound: Bool {
        guard let all = heroes else { return true }
        return !all.isEmpty && all.allSatisfy { $0.isSound && knownHeroes.contains($0.troop) && $0.level <= topHero } && Set(all.map(\.troop)).count == all.count
    }
}
