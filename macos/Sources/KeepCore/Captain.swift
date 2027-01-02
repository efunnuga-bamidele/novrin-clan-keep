/// What a Keep of some level can bring to a raid when everything is built and raised as far as it goes.
public struct Force: Sendable {
    public var room: Int, yard: Int, works: Int, rank: Int, helps: Int, helpLevel: Int
    public init(room: Int, yard: Int, works: Int = 0, rank: Int, helps: Int, helpLevel: Int) { self.room = room; self.yard = yard; self.works = works; self.rank = rank; self.helps = helps; self.helpLevel = helpLevel }
    /// Raiders who come to a village have everything; what a Keep alone provides for is less.
    public var isModern = false
    public init(keep level: Int, isModern: Bool = false) {
        self.isModern = isModern
        room = Kind.green.count(keep: level) * Kind.room(level)
        yard = Kind.drill.top(keep: level)
        works = level >= Kind.works.first ? Kind.works.top(keep: level) : 0
        rank = level
        helpLevel = Kind.hut.top(keep: level)
        helps = level >= Kind.hut.first ? Kind.helpRoom(helpLevel) : 0
    }
    /// The Keep has no say in an Air Base, a Hospital and a Toolmaker, so what they bring is not counted on, but raiders may have it.
    public func knows(_ t: Troop) -> Bool { switch t.school { case .drill: t.yard <= yard; case .works: t.yard <= works
        default: isModern && rank >= (t == .engineer ? 4 : t == .medic ? 5 : t == .copter ? 6 : 7) } }
    public var ranks: [Int] { Troop.allCases.map { _ in rank } }

    /// Shares of the room, in hundredths. Troops that are not there yet are replaced by simpler ones.
    public static let mixes: [[(Troop, Int)]] = [
        [(.bull, 35), (.spear, 18), (.slinger, 25), (.ram, 10), (.herb, 12)],
        [(.bull, 45), (.storm, 30), (.ram, 10), (.herb, 15)],
        [(.owl, 100)],
        [(.spear, 45), (.slinger, 35), (.ram, 20)],
        [(.bull, 40), (.slinger, 45), (.herb, 15)],
        [(.owl, 55), (.bull, 30), (.slinger, 15)],
        [(.bull, 30), (.spear, 30), (.magpie, 15), (.ram, 12), (.storm, 13)],
        [(.gunner, 35), (.bull, 35), (.ram, 10), (.storm, 10), (.herb, 10)],
        [(.robot, 50), (.gunner, 28), (.ram, 8), (.herb, 14)],
        [(.drone, 60), (.robot, 40)],
        [(.tank, 30), (.robot, 35), (.storm, 20), (.herb, 15)],
    ]
    /// What raiders bring besides.
    public static let modernMixes: [[(Troop, Int)]] = [
        [(.copter, 55), (.jet, 45)],
        [(.robot, 40), (.gunner, 35), (.medic, 15), (.engineer, 10)],
        [(.tank, 45), (.jet, 30), (.medic, 15), (.engineer, 10)],
        [(.bull, 45), (.storm, 28), (.medic, 15), (.engineer, 12)],
    ]
    public var mixes: [[(Troop, Int)]] { isModern ? Self.mixes + Self.modernMixes : Self.mixes }
    public func army(_ mix: Int, helps wanted: [Help] = [.balm, .roots, .ward]) -> Army {
        var a = Army()
        func known(_ t: Troop) -> Troop {
            if knows(t) { return t }
            return switch t { case .robot: known(.bull); case .drone: known(.owl); case .tank: known(.robot); case .copter, .jet: known(.drone); case .medic: known(.herb); case .engineer: known(.ram); case .bull, .ram, .owl: .spear; default: .slinger }
        }
        for (t, share) in mixes[mix % mixes.count] { let k = known(t); a[k] += room * share / 100 / k.room }
        // What is left over
        for t in [Troop.ram, .slinger] where knows(t) { while a.room + t.room <= room { a[t] += 1; if t == .ram { break } } }
        for n in 0..<helps { a[wanted[n % wanted.count]] += 1 }
        return a
    }
}

/// The automatic player. It sees what a player sees, and gives only orders a player could give.
public struct Captain: Sendable {
    public struct Plan: Codable, Equatable, Sendable {
        /// One of sixteen directions, and how broad the front is, in squares.
        public var side: Int, width: Int
        public init(side: Int, width: Int) { self.side = side; self.width = width }
    }
    /// Sixteen directions, in thousandths.
    static let directions: [(Int, Int)] = [(1000, 0), (924, 383), (707, 707), (383, 924), (0, 1000), (-383, 924), (-707, 707), (-924, 383), (-1000, 0), (-924, -383), (-707, -707), (-383, -924), (0, -1000), (383, -924), (707, -707), (924, -383)]
    private let plan: Plan
    private var waiting: [(step: Int, troop: Troop, place: (Int, Int))] = []
    private var nextLook = 60

    public init(_ plan: Plan, army: Army, on battle: Battle) {
        self.plan = plan
        let w = max(1, plan.width)
        func row(_ t: Troop, _ count: Int, from start: Int, every gap: Int, side: Int = plan.side, width: Int) {
            for n in 0..<max(0, count) {
                // From the middle outwards and back
                let across = count < 2 ? 0 : (n * 2 * width * 1000 / (count - 1)) - width * 1000
                if let p = Self.edge(battle, side, across) { waiting.append((start + n * gap, t, p)) }
            }
        }
        // Where a guard waits the front lands twice as fast, so that it is not beaten one by one
        let hurry = battle.guards.isEmpty ? 1 : 2
        row(.robot, army[.robot], from: 0, every: 5 / hurry, width: w)
        row(.tank, army[.tank], from: 0, every: 8 / hurry, width: w)
        row(.bull, army[.bull], from: 0, every: 4 / hurry, width: w)
        let scouts = min(army[.spear], max(2, army[.spear] / 4))
        row(.spear, scouts, from: 6, every: 3, width: w)
        row(.ram, (army[.ram] + 1) / 2, from: 36, every: 10, width: max(1, w / 2))
        row(.herb, army[.herb], from: 44, every: 6, width: max(1, w / 2))
        row(.spear, army[.spear] - scouts, from: 64, every: 2, width: w)
        row(.slinger, army[.slinger], from: 80, every: 2, width: w)
        row(.gunner, army[.gunner], from: 80, every: 3, width: w)
        row(.storm, army[.storm], from: 90, every: 6, width: w)
        row(.owl, army[.owl], from: army[.bull] > 0 ? 160 : 0, every: 3, width: w)
        row(.drone, army[.drone], from: army[.robot] + army[.bull] > 0 ? 160 : 0, every: 2, width: w)
        let isBehind = army[.robot] + army[.bull] + army[.tank] > 0
        row(.jet, army[.jet], from: isBehind ? 140 : 0, every: 4, width: w)
        row(.copter, army[.copter], from: isBehind ? 160 : 0, every: 3, width: w)
        row(.engineer, army[.engineer], from: 30, every: 5, width: max(1, w / 2))
        row(.medic, army[.medic], from: 50, every: 6, width: max(1, w / 2))
        row(.ram, army[.ram] / 2, from: 150, every: 14, width: max(1, w / 2))
        row(.magpie, army[.magpie], from: 260, every: 2, side: (plan.side + 8) % 16, width: w)
        // Heroes go behind the first row
        for (n, c) in battle.waiting.enumerated() { row(c.troop, 1, from: 70 + n * 4, every: 1, width: 1) }
        waiting.sort { ($0.step, $0.troop.number) < ($1.step, $1.troop.number) }
    }
    /// The landing place nearest to the village in a direction, some way to the side.
    static func edge(_ b: Battle, _ side: Int, _ across: Int) -> (Int, Int)? {
        let (dx, dy) = directions[((side % 16) + 16) % 16]
        var found: (Int, Int)?
        for shift in [0, 1, 2, 3, 4, 6, 8, 10] {
            let a = across > 0 ? max(0, across - shift * 1000) : min(0, across + shift * 1000)
            var t = 23_000 + b.setup.base.grown * 3000
            while t > 0 {
                let x = 16_000 + (dx * t - dy * a) / 1000, y = 16_000 + (dy * t + dx * a) / 1000
                if b.grid.contains(x: x, y: y) { if b.canLand(x: x, y: y) { found = (x, y) } else { break } }
                t -= 250
            }
            if found != nil { return found }
        }
        return nil
    }

    /// Gives the orders for this moment.
    public mutating func lead(_ b: inout Battle) {
        while let w = waiting.first, w.step <= b.step { b.give(.land(w.troop), x: w.place.0, y: w.place.1); waiting.removeFirst() }
        if b.setup.heroes != nil, b.step % 10 == 0 { for n in b.fighters.indices where b.isTime(n) { b.give(.power(b.fighters[n].troop)) } }
        guard b.step >= nextLook, b.left.helpRoom > 0 else { return }
        nextLook = b.step + 10
        let walkers = b.fighters.filter { $0.isUp && !$0.troop.flies }, all = b.fighters.filter(\.isUp)
        func near(_ f: Battle.Fighter, _ list: [Battle.Fighter], _ r: Int) -> [Battle.Fighter] { list.filter { ($0.x - f.x) * ($0.x - f.x) + ($0.y - f.y) * ($0.y - f.y) <= r * r } }
        if b.left[.roots] > 0, let f = walkers.first(where: { f in !f.isMoving && f.foe < 0 && near(f, walkers, 2500).count >= min(4, max(1, walkers.count / 2)) }) {
            // A wall right beside them, on the way to the middle
            let wall = b.pieces.filter { $0.kind == .wall && $0.isUp && abs($0.midX - f.x) + abs($0.midY - f.y) < 3000 }.min { abs($0.midX - 16_000) + abs($0.midY - 16_000) < abs($1.midX - 16_000) + abs($1.midY - 16_000) }
            if let wall { b.give(.help(.roots), x: wall.midX, y: wall.midY); return }
        }
        guard b.left[.balm] + b.left[.ward] > 0, let f = all.max(by: { near($0, all, 2600).count < near($1, all, 2600).count }) else { return }
        let group = near(f, all, 2600), now = group.reduce(0) { $0 + $1.health }, most = group.reduce(0) { $0 + $1.most }
        guard group.count * 4 >= all.count, !b.circles.contains(where: { $0.help != .roots && abs($0.x - f.x) + abs($0.y - f.y) < 3000 }) else { return }
        if b.left[.ward] > 0, now * 100 < most * 85 { b.give(.help(.ward), x: f.x, y: f.y) } else if b.left[.balm] > 0, now * 100 < most * 65 { b.give(.help(.balm), x: f.x, y: f.y) }
    }

    /// A whole battle by the automatic player.
    public static func fight(_ setup: Setup, _ plan: Plan) -> Battle {
        var b = Battle(setup), c = Captain(plan, army: setup.army, on: b)
        while !b.isOver { c.lead(&b); if !b.isOver { b.advance() } }
        return b
    }
    /// Everything at once in one place, and then only looking on.
    public static func drop(_ setup: Setup, x: Int, y: Int) -> Battle {
        var b = Battle(setup)
        for t in Troop.allCases { for _ in 0..<setup.army[t] { b.give(.land(t), x: x, y: y) } }
        while !b.isOver { b.advance() }
        return b
    }
}

public extension Captain {
    /// A landing place in one of sixteen directions, right before the village.
    static func spot(_ base: Base, _ side: Int) -> (Int, Int)? { edge(Battle(Setup(base: base, army: Army(), ranks: Troop.allCases.map { _ in 1 }, helpLevel: 1)), side, 0) }

    /// The attacks that measure a village: every mix from eight sides.
    static let plans: [(mix: Int, plan: Plan)] = (0..<Force.mixes.count).flatMap { m in stride(from: 0, to: 16, by: 2).map { (m, Plan(side: $0 + m % 2, width: [3, 6][($0 / 2 + m) % 2])) } }

    /// Everything at once in one place, right before the village on sixteen sides: with every mix, and with each kind of troop alone.
    static func drops(_ v: Village, _ f: Force) -> (tried: Int, wins: [String]) {
        var tried = 0, wins: [String] = []
        for m in 0..<(Force.mixes.count + Troop.allCases.count) {
            var s = Campaign.setup(v, f, mix: m)
            if m >= Force.mixes.count {
                let t = Troop.allCases[m - Force.mixes.count]
                if !f.knows(t) || t.heals || t == .ram { continue }
                s.army = Army([t: f.room / t.room])
            }
            for d in 0..<16 {
                guard let e = spot(v.base, d) else { continue }
                tried += 1
                if drop(s, x: e.0, y: e.1).outcome.isWin { wins.append("\(m).\(d)") }
            }
        }
        return (tried, wins)
    }
    /// How strong an army must be to win a quarter of the measuring attacks: the same large army for every village, its strength in hundredths.
    static func need(_ base: Base) -> Int {
        let f = Force(keep: 4)
        var low = 1, high = 500
        while low < high {
            let middle = (low + high) / 2
            let wins = plans.count { m, p in fight(Setup(base: base, army: f.army(m), ranks: f.ranks, helpLevel: f.helpLevel, might: middle), p).outcome.isWin }
            if wins * 4 >= plans.count { high = middle } else { low = middle + 1 }
        }
        return low
    }
}
