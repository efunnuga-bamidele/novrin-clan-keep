// The guard of a village: fighters of its own who defend it beside the towers.
//
// For drawing, `Battle.guards` is a list like `Battle.fighters`: place (`x`, `y`), facing (`lookX`, `lookY`), `health` of `most`, `troop`, `isMoving`, `struck`.
// Whoever is in `fighters` is a raider, whoever is in `guards` is a guard. The numbers in the events `guardOut` and so on are places in `guards`.

/// So many guards of one kind, and the building they come out of.
public struct Post: Codable, Equatable, Sendable {
    public var troop: Troop, rank: Int, count: Int
    /// The number of a building. One that is not there stands for the Keep.
    public var from: Int
    public init(_ troop: Troop, rank: Int, count: Int, from: Int) { self.troop = troop; self.rank = rank; self.count = count; self.from = from }
    var isSound: Bool { troop.mayGuard(count) && (1...Rules.top).contains(rank) && (1...Rules.mostGuards).contains(count) }
}

extension Rules {
    static let mostMachines = 120
    /// The whole army, what the buildings send, every hero and a full yard. See `Realm.guards`.
    static let mostGuards = Realm.mostTroops + mostMachines + Troop.heroes.count + mostCompanions
    /// From farther away than this, in thousandths of a square, a guard walks to the part of the land where its raider is, and only then to the raider itself.
    static let sight = 6000
    /// The pace of an Armed Car on a road, in hundredths.
    static let driving = 160
    /// By how much raiders at home become stronger when a village holds, without a guard and with one.
    static let bolder = 6, warier = 3
    /// Raiders who know of a guard come stronger: by this much, in hundredths, for a guard that is worth as much as they are. A small one they hardly notice, twice as much makes them four times as careful, and more than that they do not count.
    public static let answer = 28
    static let mostWorth = 200
}

extension Troop {
    /// Whoever strikes by hand reaches only walkers, and the shells of a Tank fly too low.
    func reaches(_ other: Troop) -> Bool { !other.flies || flies || (arms.flight > 0 && self != .tank) }
}

extension Battle {
    /// Puts everybody on the free squares nearest to where they come from, four on each.
    mutating func post(_ posts: [Post]) {
        doors = solid.map { $0 >= 0 && pieces[$0].kind == .wall ? -1 : $0 }
        noWalls = Array(repeating: false, count: pieces.count)
        // Only where one gets out between the buildings. The rim is always free
        var open = Array(repeating: false, count: doors.count), list = [0]
        open[0] = true
        while let c = list.popLast() {
            let x = c % grid.side, y = c / grid.side
            for (nx, ny) in [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)] where nx >= 0 && ny >= 0 && nx < grid.side && ny < grid.side {
                let m = ny * grid.side + nx
                if !open[m], doors[m] < 0 { open[m] = true; list.append(m) }
            }
        }
        let free = open.indices.filter { open[$0] && solid[$0] < 0 && (wet.isEmpty || !wet[$0]) }.map(grid.spot)
        var near: [Int: [Spot]] = [:], used: [Int: Int] = [:]
        for p in posts {
            guard let home = pieces.firstIndex(where: { $0.id == p.from }) ?? pieces.firstIndex(where: { $0.kind == .keep }) else { continue }
            if near[home] == nil {
                func d(_ s: Spot) -> Int { Self.square(s.x * 1000 + 500 - pieces[home].midX, s.y * 1000 + 500 - pieces[home].midY) }
                near[home] = Array(free.map { (d($0), $0) }.sorted { ($0.0, $0.1) < ($1.0, $1.1) }.prefix(130).map(\.1))
            }
            let places = near[home]!
            guard !places.isEmpty else { continue }
            for _ in 0..<p.count {
                let k = used[home, default: 0], s = places[k / 4 % places.count], health = p.troop.health(p.rank)
                used[home] = k + 1
                let offX = k % 2 == 0 ? -230 : 230, offY = k / 2 % 2 == 0 ? -230 : 230, x = s.x * 1000 + 500 + offX, y = s.y * 1000 + 500 + offY
                var g = Fighter(troop: p.troop, rank: p.rank, most: health, x: x, y: y, health: health, lookX: x + (x - pieces[home].midX), lookY: y + (y - pieces[home].midY), offX: offX, offY: offY)
                g.homeX = x; g.homeY = y
                guards.append(g)
            }
        }
    }

    // MARK: What a guard does

    /// How many guards are after each raider, so that not all run for the same one.
    mutating func count() {
        hunted = Array(repeating: 0, count: fighters.count)
        for g in guards where g.isUp && g.target >= 0 { hunted[g.target] += 1 }
    }
    /// Everybody goes out to meet the raiders, wherever they are on the land. Nobody leaves the land, as no raider does.
    mutating func watch(_ n: Int) {
        if guards[n].wait > 0, !isFrozen(guards[n].x, guards[n].y) { guards[n].wait = max(0, guards[n].wait - tempo(guards[n].x, guards[n].y, isGuard: true)) }
        guards[n].isMoving = false
        let g = guards[n], a = g.troop.arms
        if g.troop.heals { nurse(n); return }
        // A jet flies on past what it struck, and back from there
        if g.troop == .jet, g.isBound { if guards[n].go(g.goalX, g.goalY, a.pace) { guards[n].isBound = false }; return }
        if g.troop.isHero { consider(n) }
        func away(_ t: Int) -> Int { Self.square(fighters[t].x - g.x, fighters[t].y - g.y) }
        func isPrey(_ t: Int) -> Bool { fighters[t].isUp && g.troop.reaches(fighters[t].troop) }
        var t = g.target
        // Keeps to the one it fights, and while it is on its way looks twice a second for a nearer one
        if t < 0 || !isPrey(t) || (away(t) > a.reach * a.reach && (step + n) % 10 == 0) {
            var best = Int.max
            if t >= 0 { hunted[t] -= 1 }
            t = -1
            // Flyers take the nearest. On the ground one that others are after already counts as farther away
            for i in fighters.indices where isPrey(i) { let d = g.troop.flies ? away(i) : (away(i) + 1_000_000) * (2 + hunted[i]); if d < best { best = d; t = i } }
            if t >= 0 { hunted[t] += 1 }
            guards[n].target = t
        }
        guard t >= 0 else { rest(n); return }
        if !g.isOut { guards[n].isOut = true; guards[n].hasBeenOut = true; events.append(.guardOut(n)) }
        if away(t) <= a.reach * a.reach { strike(guard: n, t) } else { approach(n, fighters[t].x, fighters[t].y) }
    }
    private mutating func rest(_ n: Int) {
        let g = guards[n]
        guard g.isOut else { return }
        approach(n, g.homeX, g.homeY)
        if guards[n].x == g.homeX, guards[n].y == g.homeY { guards[n].isOut = false; guards[n].isBound = false; events.append(.guardHome(n)) }
    }
    /// Flyers go straight. Walkers pass their own walls, which open for them, and go round every building.
    private mutating func approach(_ n: Int, _ x: Int, _ y: Int) {
        let g = guards[n], here = grid.index(x: g.x, y: g.y), there = grid.index(x: x, y: y)
        var pace = g.troop.arms.pace
        if !g.troop.flies {
            if !wet.isEmpty, wet[here] { pace = pace * Rules.wading / 100 }
            if g.troop == .car, !roads.isEmpty, roads[here] { pace = pace * Rules.driving / 100 }
        }
        pace = paced(pace, g, isGuard: true)
        guard pace > 0 else { return }
        if g.troop.flies { _ = guards[n].go(x, y, pace); return }
        if !g.isBound {
            if here == there { _ = guards[n].go(x, y, pace); return }
            let next = Int(way(to: there, isFar: Self.square(x - g.x, y - g.y) > Rules.sight * Rules.sight, isCar: g.troop == .car && !roads.isEmpty).next[here])
            // Nothing but a building between: it waits
            guard next >= 0, doors[next] < 0 else { return }
            let s = grid.spot(next)
            guards[n].goalX = s.x * 1000 + 500 + g.offX
            guards[n].goalY = s.y * 1000 + 500 + g.offY
            guards[n].isBound = true
        }
        if guards[n].go(guards[n].goalX, guards[n].goalY, pace) { guards[n].isBound = false }
    }
    /// From far away to any free square of the same sixteen, so that a few hundred ways are enough for everybody. To a flyer over a building: to that building.
    private mutating func way(to there: Int, isFar: Bool, isCar: Bool) -> Way {
        let side = grid.side, all = doors.count, x = there % side / 4 * 4, y = there / side / 4 * 4
        var key = there, to: [Int] = []
        if isFar { key = all + y * side + x }
        if isCar { key += all * 2 }
        if let w = guardWays[key] { return w }
        if isFar { for b in y..<min(y + 4, side) { for a in x..<min(x + 4, side) where doors[b * side + a] < 0 { to.append(b * side + a) } } }
        if to.isEmpty { to = doors[there] < 0 ? [there] : Building.spots(pieces[doors[there]].kind, pieces[doors[there]].at).map(grid.index) }
        let w = Way(to: to.map(grid.spot), grid, solid: doors, wet: wet, quick: isCar ? roads : [], target: -1, wall: 0, isWall: noWalls, isClosed: true)
        guardWays[key] = w
        return w
    }
    /// Herbalists and Ambulances heal guards, and follow the nearest one who is out.
    private mutating func nurse(_ n: Int) {
        let me = guards[n], a = me.troop.arms
        func away(_ i: Int) -> Int { Self.square(guards[i].x - me.x, guards[i].y - me.y) }
        if me.wait == 0 {
            let weak = guards.indices.filter { $0 != n && guards[$0].isUp && guards[$0].health < guards[$0].most && away($0) <= a.reach * a.reach }
            if !weak.isEmpty {
                guards[n].wait = a.every
                guards[n].struck = step
                for i in weak { guards[i].health = min(guards[i].most, guards[i].health + Rules.grown(a.harm, me.rank)); events.append(.guardHeal(i)) }
            }
        }
        if me.friend < 0 || !guards[me.friend].isUp || !guards[me.friend].isOut {
            var best = Int.max, found = -1
            for i in guards.indices where guards[i].isUp && guards[i].isOut && !guards[i].troop.heals && !guards[i].troop.flies { let d = away(i); if d < best { best = d; found = i } }
            guards[n].friend = found
        }
        let f = guards[n].friend
        guard f >= 0 else { rest(n); return }
        if !me.isOut { guards[n].isOut = true; guards[n].hasBeenOut = true; events.append(.guardOut(n)) }
        if away(f) > 1600 * 1600 { approach(n, guards[f].x, guards[f].y) }
    }

    // MARK: Blows between guards and raiders

    private mutating func strike(guard n: Int, _ t: Int) {
        let g = guards[n], a = g.troop.arms, r = fighters[t]
        guards[n].lookX = r.x
        guards[n].lookY = r.y
        guard g.wait == 0 else { return }
        guards[n].wait = a.every
        guards[n].struck = step
        events.append(.guardBlow(n))
        let harm = weakened(Rules.grown(a.harm, g.rank) * Rules.own(g.troop) / 100 * (g.troop == .hunter && r.troop.isBeast ? Rules.hunting : 100) / 100, g.x, g.y, isGuard: true)
        if g.troop == .ram {
            // Its one blow, as in a raid: a tenth for what is no wall
            guards[n].health = 0
            events.append(.burst(nil, x: g.x, y: g.y))
            events.append(.guardBeaten(n))
            sweep(raiders: g.x, g.y, a.splash, harm / 10, flies: false, but: -1)
        } else if a.flight > 0 { volley(g, r, t, harm, isAttack: false) } else {
            if a.splash > 0 { sweep(raiders: r.x, r.y, a.splash, harm / 2, flies: r.troop.flies, but: t) }
            hurt(fighter: t, harm)
        }
        if g.troop == .jet {
            let least = grid.low * 1000, most = (grid.low + grid.side) * 1000 - 1
            var dx = r.x - g.x, dy = r.y - g.y
            if dx == 0, dy == 0 { dx = 1 }
            let d = max(1, Int(Double(Self.square(dx, dy)).squareRoot()))
            guards[n].goalX = min(max(least, r.x + dx * Rules.pass / 2 / d), most)
            guards[n].goalY = min(max(least, r.y + dy * Rules.pass / 2 / d), most)
            guards[n].isBound = true
        }
    }
    /// A raider strikes the guard nearest to it, if its weapon reaches so far. It does not go after guards. True when it stood still for one: a jet strikes in passing.
    mutating func clash(_ n: Int) -> Bool {
        let f = fighters[n], a = f.troop.arms
        // Its one blow is for a wall
        guard f.troop != .ram, f.troop != .jet || f.wait == 0 else { return false }
        func isNear(_ i: Int) -> Bool { guards[i].isUp && f.troop.reaches(guards[i].troop) && Self.square(guards[i].x - f.x, guards[i].y - f.y) <= a.reach * a.reach }
        if f.foe < 0 || !isNear(f.foe) {
            var best = Int.max, found = -1
            for i in guards.indices where isNear(i) { let d = Self.square(guards[i].x - f.x, guards[i].y - f.y); if d < best { best = d; found = i } }
            fighters[n].foe = found
        }
        let t = fighters[n].foe
        guard t >= 0 else { return false }
        let g = guards[t]
        fighters[n].lookX = g.x
        fighters[n].lookY = g.y
        guard f.wait == 0 else { return true }
        fighters[n].wait = a.every
        fighters[n].struck = step
        events.append(.blow(n))
        let harm = weakened(Rules.grown(a.harm, f.rank) * setup.might / 100, f.x, f.y, isGuard: false)
        if a.flight > 0 { volley(f, g, t, harm, isAttack: true) } else {
            if a.splash > 0 { sweep(guards: g.x, g.y, a.splash, harm / 2, flies: g.troop.flies, but: t) }
            hurt(guard: t, harm)
        }
        return f.troop != .jet
    }
    private mutating func volley(_ from: Fighter, _ to: Fighter, _ t: Int, _ harm: Int, isAttack: Bool) {
        let a = from.troop.arms
        for k in 0..<a.salvo { shots.append(Shot(kind: from.troop.shot, fromX: from.x, fromY: from.y, start: step, end: step + a.flight + k * 3, toX: to.x, toY: to.y, target: t, harm: harm, splash: a.splash, isAttack: isAttack, isFight: true)) }
    }
    /// A shot between a guard and a raider arrives where its target is now.
    mutating func arrive(_ s: Shot) {
        let to = s.isAttack ? guards[s.target] : fighters[s.target], flies = to.troop.flies
        events.append(s.splash > 0 ? .burst(s.kind, x: to.x, y: to.y) : .hit(s.kind, x: to.x, y: to.y, flies: flies))
        if s.splash > 0 { if s.isAttack { sweep(guards: to.x, to.y, s.splash, s.harm / 2, flies: flies, but: s.target) } else { sweep(raiders: to.x, to.y, s.splash, s.harm / 2, flies: flies, but: s.target) } }
        if s.isAttack { hurt(guard: s.target, s.harm) } else { hurt(fighter: s.target, s.harm) }
    }
    mutating func sweep(guards x: Int, _ y: Int, _ reach: Int, _ harm: Int, flies: Bool, but: Int) {
        for i in guards.indices where i != but && guards[i].isUp && guards[i].troop.flies == flies && Self.square(guards[i].x - x, guards[i].y - y) <= reach * reach { hurt(guard: i, harm) }
    }
    private mutating func sweep(raiders x: Int, _ y: Int, _ reach: Int, _ harm: Int, flies: Bool, but: Int) {
        for i in fighters.indices where i != but && fighters[i].isUp && fighters[i].troop.flies == flies && Self.square(fighters[i].x - x, fighters[i].y - y) <= reach * reach { hurt(fighter: i, harm) }
    }
    mutating func hurt(guard n: Int, _ harm: Int) {
        guard guards[n].isUp else { return }
        guards[n].health = max(0, guards[n].health - eased(harm, n, isGuard: true))
        if !guards[n].isUp { events.append(.guardBeaten(n)) }
    }
}

// MARK: Who guards

extension Kind {
    /// What a building sends out by itself. The Air Base flies with the strength of its Keep, as it has few levels of its own.
    public func sends(_ level: Int) -> [(troop: Troop, count: Int)] {
        switch self {
        case .hangar: [(.copter, 1 + level / 2), (.jet, max(0, level - 2))].filter { $0.1 > 0 }
        case .motorpool: [(.car, 1 + level / 2), (.tank, max(0, (level - 3) / 2))].filter { $0.1 > 0 }
        default: []
        }
    }
}

extension Base {
    /// The machines of the Air Base and the Motor Pool.
    public var machines: [Post] {
        var left = Rules.mostMachines, all: [Post] = []
        for b in buildings.sorted(by: { $0.id < $1.id }) {
            for (t, n) in b.kind.sends(b.level) where left > 0 { all.append(Post(t, rank: b.kind == .hangar ? keepLevel : b.level, count: min(left, n), from: b.id)); left -= n }
        }
        return all
    }
    /// An army at home, shared among the Muster Greens.
    func posts(_ army: Army, ranks: [Int]) -> [Post] {
        let greens = buildings.filter { $0.kind == .green }.map(\.id).sorted()
        guard !greens.isEmpty else { return [] }
        return Troop.allCases.flatMap { t in greens.enumerated().compactMap { n, id in
            let c = army[t] / greens.count + (n < army[t] % greens.count ? 1 : 0)
            return c > 0 ? Post(t, rank: ranks[t.number], count: c, from: id) : nil
        } }
    }
}

extension Realm {
    /// The strength of raiders against a guard, in hundredths. What somebody is worth is its room and its rank.
    static func might(_ heat: Int, _ raiders: Army, ranks: [Int], against guards: [Post], share: Int = Rules.answer) -> Int {
        let theirs = Troop.allCases.reduce(0) { $0 + raiders[$1] * $1.room * Rules.grown(100, ranks[$1.number]) }
        // A machine takes much room for what it does in defence, so it counts half.
        let ours = guards.reduce(0) { $0 + $1.count * $1.troop.room * Rules.grown(100, $1.rank) / ([.copter, .jet, .car, .tank].contains($1.troop) ? 2 : 1) }, part = min(Rules.mostWorth, ours * 100 / max(1, theirs))
        return min(1000, heat * (100 + share * part * part / 10_000) / 100)
    }
    /// Everybody who would come out against raiders now.
    public var guards: [Post] { (doesArmyDefend ? base.posts(army, ranks: ranks) : []) + base.machines + heroPosts + companionPosts }
}
