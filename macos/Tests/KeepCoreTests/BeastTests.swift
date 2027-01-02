import Foundation
import Testing
@testable import KeepCore

private func base(_ more: [(Kind, Int, Int, Int)] = [], level: Int = 3, walls: [Spot] = []) -> Base {
    Base(buildings: [Building(id: 1, .keep, level, at: Spot(14, 14))] + more.enumerated().map { Building(id: $0 + 2, $1.0, $1.1, at: Spot($1.2, $1.3)) }, walls: Set(walls))
}
private func setup(_ b: Base, _ t: Troop, _ n: Int = 1, isNight: Bool = true, guards: [Post] = []) -> Setup {
    var s = Setup(base: b, army: Army(), ranks: Troop.allCases.map { _ in 1 }, helpLevel: 1, guards: guards)
    s.beasts = Beasts([.init(t, n)], rank: 1, isNight: isNight)
    return s
}
private func run(_ b: inout Battle, _ steps: Int, until: (Battle) -> Bool = { _ in false }) { for _ in 0..<steps where !b.isOver && !until(b) { b.advance() } }
/// A closed ring of walls around the Keep.
private let ring = (10...21).flatMap { n in [Spot(n, 10), Spot(n, 21), Spot(10, n), Spot(21, n)] }

@Suite struct BeastTests {
    @Test func anArmyHasNoBeastsOrHeroes() {
        var a = Army(); a[.spear] = 3
        #expect((Troop.beasts + Troop.heroes).allSatisfy { a[$0] == 0 } && a[.spear] == 3)
    }
    @Test func wolvesGoForPens() {
        var b = Battle(setup(base([(.quarry, 1, 5, 5), (.henhouse, 1, 22, 22)]), .wolf))
        b.advance()
        #expect(b.pieces[b.fighters[0].target].kind == .henhouse)
    }
    @Test func boarsAndTrollsBreakWallsHarderThanBuildings() {
        for (t, more) in [(Troop.boar, Rules.tusks), (.troll, Rules.fists)] {
            var b = Battle(setup(base(walls: ring), t))
            run(&b, 2000) { $0.pieces.contains { $0.health < $0.most } }
            let p = b.pieces.first { $0.health < $0.most }
            #expect(p?.kind == .wall)
            #expect(p.map { $0.most - $0.health } == min(p?.most ?? 0, t.arms.harm * more))
        }
    }
    @Test func aBoarRunsIntoAWallThoughThereIsAWayRound() {
        let gap = ring.filter { $0 != Spot(21, 21) && $0 != Spot(20, 21) && $0 != Spot(21, 20) }
        func breaks(_ t: Troop) -> Bool { var b = Battle(setup(base(walls: gap), t)); run(&b, 900) { $0.pieces[0].health < $0.pieces[0].most }; return b.pieces.contains { $0.kind == .wall && $0.health < $0.most } }
        #expect(breaks(.boar))
        #expect(!breaks(.spider))
    }
    @Test func aBearIsStrongAndSlow() { #expect(Troop.bear.arms.health > 4 * Troop.wolf.arms.health && Troop.bear.arms.harm > 3 * Troop.wolf.arms.harm && Troop.bear.arms.pace * 2 < Troop.wolf.arms.pace) }
    @Test func spidersAndBatsPassWallsAndLeaveThemWhole() {
        for t in [Troop.spider, .bat] {
            var b = Battle(setup(base(walls: ring), t))
            run(&b, 1500) { $0.pieces[0].health < $0.pieces[0].most }
            #expect(b.pieces[0].health < b.pieces[0].most)
            #expect(b.pieces.allSatisfy { $0.kind != .wall || $0.health == $0.most })
        }
        #expect(Troop.bat.flies && !Troop.spider.flies)
    }
    @Test func aTrollIsStoneByDay() {
        func way(_ isNight: Bool) -> (Int, Int) {
            var b = Battle(setup(base(), .troll, isNight: isNight)); let x = b.fighters[0].x, y = b.fighters[0].y
            run(&b, 60); let f = b.fighters[0], d = Battle.square(f.x - x, f.y - y); b.hurt(fighter: 0, 100); return (d, f.health - b.fighters[0].health)
        }
        let night = way(true), day = way(false)
        #expect(day.0 < night.0 && day.0 > 0)
        #expect(night.1 == 100 && day.1 == 50)
    }
    @Test func frostSlowsTowersAndFireBurnsAnArea() {
        func shots(_ t: Troop) -> Int {
            var b = Battle(setup(base([(.nest, 1, 11, 14)]), t)), n = 0
            for _ in 0..<700 where !b.isOver { b.advance(); for e in b.events { if case .shot = e { n += 1 } } }
            return n
        }
        // The Dragon flies faster, so it is in reach for longer, and yet the numbers are far apart
        #expect(shots(.wyrm) * 4 < shots(.dragon) * 3)
        var b = Battle(setup(base([(.quarry, 1, 5, 5), (.hive, 1, 7, 5)]), .dragon))
        run(&b, 1500) { $0.pieces.count { $0.health < $0.most } > 1 }
        #expect(b.pieces.count { $0.health < $0.most } > 1)
    }
    @Test func towersGuardsAndMinesFightThem() {
        for (b, g) in [(base([(.nest, 3, 11, 14)]), []), (base(), [Post(.spear, rank: 3, count: 8, from: 1)])] {
            #expect(Battle.wild(setup(b, .wolf, guards: g)).fighters[0].health == 0)
        }
    }
    @Test func everyBattleEndsAndReplaysTheSame() {
        for t in Troop.beasts { for isNight in [true, false] {
            let s = setup(Endless.base(5, strength: 6), t, 3, isNight: isNight), b = Battle.wild(s), r = Replay(b)
            #expect(b.isOver && b.step <= Rules.longest && s.isSound && r.isSound)
            #expect(r.battle(at: Rules.longest).print == b.print)
            #expect(b.home.isEmpty)
        } }
    }
    @Test func whoComes() {
        for k in 3...20 { for season in 0...3 { for n in 0..<60 {
            var d = Dice(UInt64(n)); let isNight = n % 2 == 0, b = Beasts.come(keep: k, season: season, isNight: isNight, &d), t = b.packs.map(\.troop)
            #expect(b.isSound)
            #expect(!t.contains(.bat) || isNight)
            #expect(!t.contains(.wyrm) || (season == 3 && k >= 7))
            #expect(!t.contains(.dragon) || (season == 1 && k >= 7))
        } } }
    }
    @Test func aDamagedFileIsRefused() {
        let b = base(), ranks = Troop.allCases.map { _ in 1 }
        for t in Troop.beasts {
            // A single one may be a companion, see CompanionTests
            #expect(Setup(base: b, army: Army(), ranks: ranks, helpLevel: 1, guards: [Post(t, rank: 1, count: 1, from: 1)]).isSound == t.isTame)
            #expect(!Post(t, rank: 1, count: 2, from: 1).isSound)
            #expect(!Order(step: 0, .land(t)).isSound && !t.isTrained && !Troop.allCases.contains(t))
        }
        #expect(setup(b, .wolf).isSound)
        #expect(!setup(b, .spear).isSound)
        #expect(!setup(b, .wolf, 61).isSound)
        var s = setup(b, .wolf); s.army = Army([.spear: 1]); #expect(!s.isSound)
        s = setup(b, .wolf); s.beasts?.side = 16; #expect(!s.isSound)
        s = setup(b, .wolf); s.beasts?.season = 4; #expect(!s.isSound)
    }
    private func village() -> Realm { var r = Realm(); r.paint { $0.buildings[$0.buildings.firstIndex { $0.kind == .keep }!].level = 3 }; return r }
    @Test func anOldVillageStaysAsItIs() throws {
        let e = JSONEncoder(); e.outputFormatting = .sortedKeys
        let old = try e.encode(village()), r = try JSONDecoder().decode(Realm.self, from: old)
        #expect(!String(decoding: old, as: UTF8.self).contains("wild") && r.doBeastsCome && r.isSound)
        #expect(try e.encode(r) == old)
    }
    @Test func theyComeBetweenRaidsAndCostNothingToSendAway() {
        var r = village(), calm = 0, dark = 0
        while !r.roam(1, season: 0, isNight: false) { calm += 1 }
        var s = village(); while !s.roam(1, season: 3, isNight: true) { dark += 1 }
        #expect(dark * 2 <= calm + 2)
        let stone = r.stone, honey = r.honey
        r.sendBeastsAway(1)
        var isHere = r.roam(1, season: 0, isNight: false)
        #expect(r.stone == stone && r.honey == honey && !isHere)
        // Raiders are near: the beasts wait
        while r.untilAttack > 60 { _ = r.play(1) }
        for _ in 0..<1000 { isHere = r.roam(1, season: 0, isNight: false); #expect(!isHere) }
        var off = village(); off.doBeastsCome = false
        for _ in 0..<1000 { isHere = off.roam(1, season: 3, isNight: true); #expect(!isHere) }
        let none = off.beginBeasts(.init(off, 1, season: 0, isNight: false))
        #expect(none == nil)
    }
    @Test func whatItCostsAndBrings() throws {
        var fell = 0, held = 0
        for n in 0..<40 {
            var r = village()
            let before = r, begun = r.beginBeasts(.init(r, UInt64(n), season: 0, isNight: true)), second = r.beginAttack(1), whole = try #require(begun)
            #expect(r.raid != nil && second == nil && r.isSound)
            #expect(whole.setup.loot.stone * 20 <= before.stone && whole.setup.loot.honey * 20 <= before.honey)
            let settled = r.settleAttack(), report = try #require(settled), s = try #require(report.spoils)
            #expect(r.base == before.base && r.army == before.army && r.heat == before.heat && r.held == before.held && r.fell == before.fell)
            #expect(r.stone == before.stone - report.lost.stone && r.honey == before.honey - report.lost.honey && r.areAnimalsHiding && r.isSound)
            if report.outcome.keep { fell += 1; #expect(s.coins == 0) } else { held += 1; #expect(s.coins > 0 && report.lost.isEmpty) }
        }
        #expect(fell + held == 40)
    }
    @Test func whatAnimalsGiveComesLaterAndIsNotLost() {
        var r = village(), work = 0
        r.wild = .init(); r.wild?.fright = 30
        for n in 0..<60 { let c = r.calm(); work += c; if n < 30 { #expect(c == 0) } }
        let after = r.calm()
        #expect(work == 60 && after == 1)
    }
}
