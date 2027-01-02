import Foundation
import Testing
@testable import KeepCore

/// At most two at a time: other work shares the Mac.
func both<T: Sendable, R: Sendable>(_ list: [T], _ work: @escaping @Sendable (T) -> R) async -> [R] {
    await withTaskGroup(of: (Int, R).self) { g in
        var out: [(Int, R)] = [], next = 0
        func add(_ g: inout TaskGroup<(Int, R)>) { if next < list.count { let n = next, t = list[n]; next += 1; g.addTask { (n, work(t)) } } }
        add(&g); add(&g)
        while let r = await g.next() { out.append(r); add(&g) }
        return out.sorted { $0.0 < $1.0 }.map(\.1)
    }
}
private func setup(_ drawing: String, _ army: Army, level: Int = 1, wall: Int = 1, loot: Purse = Purse()) -> Setup {
    Setup(base: Drawing.base(drawing, level: level, wall: wall, arms: level), army: army, ranks: Troop.allCases.map { _ in level }, helpLevel: 1, loot: loot)
}
/// Any orders at all, sensible or not.
private func wild(_ s: Setup, _ start: UInt64) -> Battle {
    var b = Battle(s), d = Dice(start)
    while !b.isOver {
        if d.below(8) == 0 {
            let x = d.below(34_000) - 1000, y = d.below(34_000) - 1000
            if d.below(6) == 0 { b.give(.help(Help.allCases[d.below(3)]), x: x, y: y) } else { b.give(.land(Troop.allCases[d.below(Troop.allCases.count)]), x: x, y: y) }
        }
        if !b.isOver { b.advance() }
        if d.below(3000) == 0 { b.give(.home) }
    }
    return b
}

private func answer(_ want: Battle.Refusal?, _ got: Battle.Refusal?, at: SourceLocation = #_sourceLocation) { #expect(got == want, sourceLocation: at) }

private extension Spot { var index: Int { Grid().index(self) } }

@Suite struct BattleTests {
    @Test func theSameOrdersGiveTheSameBattle() {
        for v in Campaign.villages {
            let s = Campaign.setup(v, Force(keep: v.level), mix: v.id % 7), b = Captain.fight(s, .init(side: v.id % 16, width: 4))
            let again = Replay(b).battle(at: Rules.longest)
            #expect(again.print == b.print && again.outcome == b.outcome && again.orders == b.orders)
            // Also when saved, read, and stopped on the way
            let read = try! JSONDecoder().decode(Replay.self, from: JSONEncoder().encode(Replay(b)))
            var p = Replay.Player(read)
            p.go(to: b.step / 3); p.go(to: b.step / 2); p.go(to: Rules.longest)
            #expect(p.battle.print == b.print)
        }
    }
    /// When this fails, battles go differently than before: raise `Rules.version`, or old replays show something that never happened.
    @Test func theRulesHaveNotChangedUnnoticed() {
        #expect(Rules.version == 4)
        let prints = [2, 9, 17, 30].map { n in Captain.fight(Campaign.setup(Campaign.villages[n - 1], Force(keep: 8), mix: n % 7), .init(side: n % 16, width: 4)).print }
        #expect(prints == Known.prints, "\(prints)")
        #expect(Endless.base(4711, strength: 6).text.utf8.reduce(UInt64(0)) { $0 &* 31 &+ UInt64($1) } == Known.endless, "\(Endless.base(4711, strength: 6).text.utf8.reduce(UInt64(0)) { $0 &* 31 &+ UInt64($1) })")
    }
    @Test func theOrderOfTheBuildingsInTheFileDoesNotMatter() {
        var s = Campaign.setup(Campaign.villages[20], Force(keep: 6), mix: 0)
        let a = Captain.fight(s, .init(side: 3, width: 4))
        s.base.buildings.reverse()
        #expect(Captain.fight(s, .init(side: 3, width: 4)).print == a.print)
    }
    @Test func everyBattleEndsAndNothingComesFromNothing() async {
        let all = (0..<240).map { UInt64($0) }
        let bad = await both(all) { n -> String? in
            let v = Campaign.villages[Int(n) % 30], s = Setup(base: n % 3 == 0 ? Endless.base(Int(n) + 1, strength: Int(n) % 8 + 1) : v.base, army: Force(keep: v.level).army(Int(n) % 7) + Army([.magpie: 3]), ranks: Force(keep: v.level).ranks, helpLevel: 2, loot: v.loot)
            let b = wild(s, n)
            if !b.isOver || b.step > Rules.longest { return "\(n): no end" }
            var landed = Army()
            for o in b.orders { switch o.what { case .land(let t): landed[t] += 1; case .help(let h): landed[h] += 1; case .home, .power: break } }
            if landed + b.left != s.army { return "\(n): troops" }
            for t in Troop.allCases where b.home[t] > s.army[t] { return "\(n): more \(t) came home" }
            if b.outcome.loot.stone > s.loot.stone || b.outcome.loot.honey > s.loot.honey { return "\(n): loot" }
            if b.fighters.contains(where: { $0.x < 0 || $0.y < 0 || $0.x >= 32_000 || $0.y >= 32_000 }) { return "\(n): left the field" }
            if Replay(b).battle(at: Rules.longest).print != b.print { return "\(n): the replay differs" }
            return nil
        }.compactMap { $0 }
        #expect(bad == [])
    }
    @Test func allTheLootAndNoMore() {
        for v in Campaign.villages.prefix(8) {
            var s = Campaign.setup(v, Force(keep: 8), mix: 1)
            s.might = 1000
            let b = Captain.fight(s, .init(side: 2, width: 4))
            #expect(b.outcome.all && b.outcome.stars == 3 && b.outcome.share == 100 && b.outcome.loot == v.loot, "\(v.name)")
        }
    }
    @Test func aBattleWithoutTroopsEndsAtOnceAndWithoutMercyFollowsTheRules() {
        var b = Battle(setup("K 14 14; N 20 15", Army()))
        b.advance()
        #expect(b.isOver && !b.outcome.isWin)
        // Only healers: nobody can fight
        var h = Battle(setup("K 14 14", Army([.herb: 2], [.balm: 1])))
        h.give(.land(.herb), x: 3500, y: 3500)
        h.advance()
        #expect(h.isOver && h.home[.herb] == 2)
        // Waiting is allowed until the time is over
        var w = Battle(setup("K 14 14", Army([.spear: 1])))
        while !w.isOver { w.advance() }
        #expect(w.step == Rules.longest && w.home[.spear] == 1)
        answer(Battle.Refusal.over, w.give(.land(.spear), x: 3500, y: 3500))
    }
    @Test func landingOnlyBesideTheVillage() {
        var b = Battle(setup("K 14 14; r 10 10 22 22", Army([.spear: 5])))
        answer(Battle.Refusal.place, b.give(.land(.spear), x: 14_500, y: 14_500))
        answer(Battle.Refusal.place, b.give(.land(.spear), x: 9500, y: 15_000))
        answer(Battle.Refusal.place, b.give(.land(.spear), x: -1, y: 500))
        answer(Battle.Refusal.place, b.give(.land(.spear), x: 32_000, y: 500))
        answer(Battle.Refusal.none, b.give(.land(.owl), x: 500, y: 500))
        answer(nil, b.give(.land(.spear), x: 8500, y: 15_000))
        // The hole inside is large enough
        answer(nil, b.give(.land(.spear), x: 12_500, y: 20_500))
        #expect(b.left[.spear] == 3)
    }
    @Test func walkersGoRoundAShortWallAndThroughALongOne() {
        func walls(_ d: String, _ t: Troop, _ x: Int) -> Int {
            var b = Battle(setup(d, Army([t: 1])))
            b.give(.land(t), x: x, y: 16_000)
            while !b.isOver { b.advance() }
            return b.pieces.count { $0.kind == .wall && !$0.isUp }
        }
        #expect(walls("K 14 14; l 11 14 11 17", .spear, 4000) == 0)
        #expect(walls("K 14 14; r 11 11 20 20", .spear, 4000) == 1)
        // A gate on the near side is used, one on the far side is too far
        #expect(walls("K 14 14; r 11 11 20 20; - 11 18; - 11 19", .spear, 4000) == 0)
        #expect(walls("K 14 14; r 5 5 26 26; - 26 16", .spear, 3000) == 1)
        // Slingers and flyers need no hole here
        #expect(walls("K 14 14; r 11 11 20 20", .slinger, 4000) == 0)
        #expect(walls("K 14 14; r 11 11 20 20", .owl, 4000) == 0)
        #expect(walls("K 14 14; r 11 11 20 20", .ram, 4000) >= 3)
    }
    @Test func nobodySqueezesThroughACorner() {
        // Two walls that touch only at their corners, everything else closed
        let way = Way(to: [Spot(20, 16)], solid: { var s = Array(repeating: -1, count: 1024); for y in 0..<32 { s[Spot(y < 16 ? 10 : 11, y).index] = 0 }; return s }(), target: 5, wall: 80, isWall: [true])
        var at = Spot(5, 16), steps = 0, broke = 0
        while way.next[at.index] >= 0, steps < 100 {
            let n = Int(way.next[at.index]), to = Spot(n % 32, n / 32)
            if to.x == 11 && to.y >= 16 || to.x == 10 && to.y < 16 { broke += 1; #expect(to.x == at.x || to.y == at.y) }
            at = to
            steps += 1
        }
        #expect(at == Spot(20, 16) && broke == 1)
    }
    @Test func thereIsAWayFromEverywhere() {
        for v in Campaign.villages {
            let b = Battle(Campaign.setup(v, Force(keep: 1), mix: 0))
            var solid = Array(repeating: -1, count: 1024)
            for (n, p) in b.pieces.enumerated() { for s in Building.spots(p.kind, p.at) { solid[s.index] = n } }
            let way = Way(to: v.base.buildings[0].spots, solid: solid, target: 0, wall: 80, isWall: b.pieces.map { $0.kind == .wall })
            for start in 0..<1024 {
                var at = start, n = 0
                while way.next[at] >= 0, n < 1024 { at = Int(way.next[at]); n += 1 }
                #expect(solid[at] == 0)
            }
        }
    }
    @Test func eachTroopGoesForWhatItSays() {
        func first(_ t: Troop, _ d: String) -> Kind? {
            var b = Battle(setup(d, Army([t: 1])))
            b.give(.land(t), x: 4000, y: 16_000)
            for _ in 0..<2900 { b.advance(); for case .fell(let n) in b.events where b.pieces[n].kind != .wall { return b.pieces[n].kind } }
            return nil
        }
        // The hive is nearest, then the green; the nest cannot reach them there
        let d = "K 14 14; G 7 15; q 10 25; N 25 25"
        #expect(first(.spear, d) == .green)
        #expect(first(.magpie, d) == .quarry)
        var b = Battle(setup(d, Army([.bull: 1])))
        b.give(.land(.bull), x: 4000, y: 16_000)
        while !b.isOver, !b.fighters[0].isMoving || b.step < 400 { b.advance(); if b.step > 1200 { break } }
        #expect(b.pieces.allSatisfy { $0.kind == .nest || $0.health == $0.most })
    }
    @Test func eachDefenceHasItsWeakSide() {
        func beaten(_ d: String, _ a: Army, _ steps: Int) -> Battle {
            var b = Battle(setup(d, a, level: 3))
            for t in Troop.allCases { for n in 0..<a[t] { b.give(.land(t), x: 13_000 + n * 200, y: 7500) } }
            for _ in 0..<steps { b.advance() }
            return b
        }
        // Throwers and brambles see only walkers
        #expect(beaten("K 14 14; A 15 11", Army([.owl: 3]), 150).fighters.contains { !$0.isUp })
        for d in ["T", "B"] { #expect(beaten("K 14 14; \(d) 15 11", Army([.owl: 2]), 150).fighters.allSatisfy { $0.health == $0.most }) }
        // The Sunglass: one great one suffers more than its share
        let one = beaten("K 14 14; L 15 11", Army([.bull: 1]), 200), lost = one.fighters[0].most - one.fighters[0].health
        #expect(lost > 6 * 2 * Rules.grown(20, 3) / 2)
    }
    /// At Keep 5, where the first one is built, raiders can come without any flyer.
    @Test func theKiteLanceShootsWalkersWhenNoFlyerIsInReach() {
        // The lance stands at 16, 12 and reaches 8.5 squares; nobody gets to strike in this time
        func lance(_ a: Army) -> Battle { Battle(setup("K 14 14; A 15 11", a, level: 3)) }
        func lost(_ b: Battle, _ n: Int) -> Int { b.fighters[n].most - b.fighters[n].health }
        func first(_ t: Troop) -> Battle {
            var b = lance(Army([t: 3]))
            for n in 0..<3 { b.give(.land(t), x: 16_000 + n * 300, y: 5000) }
            while b.step < 200, (0..<3).allSatisfy({ lost(b, $0) == 0 }) { b.advance() }
            return b
        }
        // One walker is hit, with a tenth of the harm; of the flyers all that are close together
        let whole = Rules.grown(76, 3), low = first(.bull), high = first(.owl)
        #expect((0..<3).map { lost(low, $0) }.sorted() == [0, 0, whole * 10 / 100])
        #expect((0..<3).allSatisfy { lost(high, $0) == whole })
        // A flyer that comes into reach is shot at once, though the walker is nearer
        var b = lance(Army([.bull: 1, .owl: 1]))
        b.give(.land(.bull), x: 16_000, y: 7000)
        for _ in 0..<30 { b.advance() }
        #expect(b.pieces[1].aims == 0 && lost(b, 0) > 0)
        b.give(.land(.owl), x: 16_000, y: 4000)
        b.advance()
        #expect(b.pieces[1].aims == 1 && b.fighters[0].isUp)
        while b.step < 300, b.fighters[1].isUp { b.advance(); if b.fighters[1].isUp { #expect(b.pieces[1].aims == 1) } }
        #expect(!b.fighters[1].isUp && b.pieces[1].isUp)
        // And back to the walker
        b.advance()
        #expect(b.pieces[1].aims == 0)
    }
    @Test func helpsDoWhatTheySay() {
        let d = "K 14 14; r 11 11 20 20; 4N 9 9", army = Army([.bull: 3], [.balm: 1, .ward: 1, .roots: 1])
        func health(_ h: Help?) -> Int {
            var b = Battle(setup(d, army, level: 2))
            for n in 0..<3 { b.give(.land(.bull), x: 6000, y: 9000 + n * 500) }
            for _ in 0..<150 { b.advance() }
            if let h { answer(nil, b.give(.help(h), x: b.fighters[1].x, y: b.fighters[1].y)) }
            for _ in 0..<100 { b.advance() }
            return b.fighters.reduce(0) { $0 + $1.health }
        }
        let none = health(nil)
        #expect(health(.balm) > none && health(.ward) > none && health(.roots) == none)
        var b = Battle(setup(d, army))
        let before = b.pieces.count { $0.isUp }
        answer(nil, b.give(.help(.roots), x: 11_500, y: 15_500))
        #expect(b.pieces.count { $0.isUp } < before && b.pieces.filter { $0.kind != .wall }.allSatisfy { $0.health == $0.most })
        answer(Battle.Refusal.none, b.give(.help(.roots), x: 11_500, y: 15_500))
    }
}

/// The campaign, measured by fighting.
@Suite(.serialized) struct CampaignTests {
    @Test func villagesAreSound() {
        #expect(Campaign.villages.count == 30 && Set(Campaign.villages.map(\.name)).count == 30)
        for v in Campaign.villages {
            #expect(v.base.isSound, "\(v.name)")
            #expect(v.base.count(.keep) == 1 && v.base.buildings.contains { $0.kind.isDefence }, "\(v.name)")
        }
        #expect(zip(Campaign.villages, Campaign.villages.dropFirst()).allSatisfy { $0.level <= $1.level })
    }
    /// With what a Keep of the village's level can have, the automatic player wins.
    @Test func everyVillageCanBeWon() async {
        let wins = await both(Campaign.villages) { v in Captain.plans.count { m, p in Captain.fight(Campaign.setup(v, Force(keep: v.level), mix: m), p).outcome.isWin } }
        for (v, w) in zip(Campaign.villages, wins) { #expect(w >= 4, "\(v.id) \(v.name): \(w) of \(Captain.plans.count)") }
    }
    @Test func fromTheMiddleOnNoneIsWonByDroppingEverythingInOnePlace() async {
        for (v, d) in await both(Campaign.villages.filter { $0.id >= 15 }, { ($0, Captain.drops($0, Force(keep: $0.level))) }) { #expect(d.wins.isEmpty && d.tried > 150, "\(v.id) \(v.name): \(d.wins)") }
    }
    @Test func theyBecomeHarder() async {
        let need = await both(Campaign.villages) { Captain.need($0.base) }
        var top = 0
        for (v, n) in zip(Campaign.villages, need) { #expect(n * 100 >= top * 96, "\(v.id) \(v.name) needs \(n) after \(top)"); top = max(top, n) }
        #expect(need[29] > need[14] * 3 && need[14] > need[4] * 3)
    }
    /// Other clans may have newer defences, but no more of them than their Keep provides for, and none above its level.
    private func isFair(_ b: Base, _ s: Int) -> Bool {
        let most = Kind.fortress.filter(\.isDefence).reduce(0) { $0 + $1.count(keep: s) }
        return b.isLevel(keep: s) && b.buildings.count { $0.kind.isDefence && $0.kind != .mine } <= most && b.count(.mine) < 8 && Kind.fortress.allSatisfy { b.count($0) <= $0.count(keep: s) }
    }
    @Test func someVillagesWithoutEndAreModern() {
        let all = (1...200).map { Endless.base($0, strength: 8) }, kinds = Set(all.flatMap { $0.buildings.map(\.kind) })
        #expect(kinds.isSuperset(of: [.flak, .missiles, .radar, .searchlight, .mortar, .laser, .mine, .house, .farm, .park]))
        #expect(all.contains { !$0.live.isEmpty && $0.live != $0.walls } && all.contains { !$0.live.isEmpty && $0.live == $0.walls } && all.contains { !$0.buildings.contains { $0.kind.isWorld } })
        #expect(all.allSatisfy { isFair($0, 8) } && (1...3).allSatisfy { s in !Endless.base(5, strength: s).buildings.contains { $0.kind.isWorld } })
    }
    /// Raiders with everything new are stronger, but not by far, and bring all there is.
    @Test func raidersGoWithTheTimes() async {
        var seen = Set<Troop>()
        for s in 1...Rules.top { let f = Force(keep: s, isModern: true); for m in f.mixes.indices { let a = f.army(m); #expect(a.isSound && a.room <= f.room && a.room > 0); for t in Troop.allCases where a[t] > 0 { seen.insert(t); #expect(f.knows(t)) } } }
        #expect(seen.isSuperset(of: [.copter, .jet, .medic, .engineer]))
        let shares = await both(Array(0..<14), { m -> Int in
            let f = Force(keep: 8, isModern: true), all = Campaign.villages.suffix(4).map { v in Captain.fight(Setup(base: v.base, army: f.army(m + 1), ranks: f.ranks, helpLevel: f.helpLevel), .init(side: m, width: 4)).outcome.share }
            return all.reduce(0, +) / all.count
        })
        let old = shares.prefix(10).reduce(0, +) / 10
        #expect(shares.suffix(4).allSatisfy { $0 > old / 2 && $0 < old * 2 }, "\(shares)")
    }
    @Test func villagesWithoutEndAreSoundAndCanBeWon() async {
        let all = (1...Rules.top).flatMap { s in [1, 7, 500_000, 999_999].map { (s, $0) } }
        for r in await both(all, { (s, n) -> String? in
            let b = Endless.base(n, strength: s), f = Force(keep: s)
            // Its walls may be longer than a player's
            if !b.isSound || b != Endless.base(n, strength: s) || !isFair(b, s) { return "\(n) at \(s) is not sound" }
            return Captain.plans.count { m, p in Captain.fight(Setup(base: b, army: f.army(m), ranks: f.ranks, helpLevel: f.helpLevel), p).outcome.isWin } >= 8 ? nil : "\(n) at \(s) is too hard"
        }) { #expect(r == nil, "\(r ?? "")") }
        for n in 1...3000 { let b = Endless.base(n, strength: n % 8 + 1); #expect(b.isSound && b.buildings.count >= 7) }
    }
    @Test func lessonsCanBeWonAndTheThirdNotInOneHeap() {
        for l in Lesson.all where l.id != 3 { #expect(l.setup.isSound && Captain.plans.prefix(8).contains { Captain.fight(l.setup, $0.plan).outcome.isWin }, "\(l.title)") }
        let l = Lesson.all[2]
        #expect((0..<16).count { d in Captain.spot(l.setup.base, d).map { Captain.drop(l.setup, x: $0.0, y: $0.1).outcome.isWin } ?? false } == 0)
        // Three groups on three sides, each spread out
        for d in 0..<16 {
            var b = Battle(l.setup)
            for n in 0..<24 { let p = Captain.edge(b, [d, d + 5, d + 11][n % 3], (n / 3 - 4) * 1500)!; b.give(.land(.slinger), x: p.0, y: p.1) }
            while !b.isOver { b.advance() }
            #expect(b.outcome.isWin)
        }
    }
}
