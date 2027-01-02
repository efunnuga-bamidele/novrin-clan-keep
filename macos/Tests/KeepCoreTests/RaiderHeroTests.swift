import Foundation
import Testing
@testable import KeepCore

/// A village of Keep 8 with a Tamer and a knight, a wolf of its own and a few towers.
private func village(keep: Int = 8) throws -> Realm {
    var r = Realm()
    let all: [(Kind, Int, Int, Int)] = [(.keep, keep, 14, 14), (.guildhall, 4, 20, 20), (.quarry, 1, 3, 3), (.hive, 1, 3, 7), (.green, 1, 3, 11), (.drill, 1, 7, 20), (.stoneyard, 8, 24, 3), (.cellar, 8, 24, 8), (.beastyard, 1, 20, 14), (.nest, 5, 11, 11), (.nest, 5, 18, 11)]
    r.paint { $0 = Base(buildings: all.enumerated().map { Building(id: $0 + 1, $1.0, $1.1, at: Spot($1.2, $1.3)) }) }
    for t in [Troop.tamer, .knight] { r.grant(coins: 5000, honey: 100_000); try r.teach(t) }
    r.grant(honey: 100_000)
    r.wild = .init(); r.wild!.beaten = [.wolf]
    try r.tame(.wolf)
    return r
}
/// The first start of an attack that brings heroes, or none.
private func start(keep: Int, with heroes: Bool = true) -> UInt64 { (0...).first { (Called.raiders(keep: keep, $0) != nil) == heroes }! }

@Suite struct RaiderHeroTests {
    @Test func theyComeNowAndThenFromKeepSixOn() {
        for k in 1...Rules.top {
            let all = (0..<3000).map { Called.raiders(keep: k, UInt64($0)) }, came = all.compactMap { $0 }
            if k < 6 { #expect(came.isEmpty); continue }
            #expect((900...1100).contains(came.count), "Keep \(k): \(came.count)")
            #expect(Set(came.map(\.count)) == (k < 14 ? [1] : [1, 2]))
            #expect(Set(came.flatMap { $0.map(\.troop) }) == [.witch, .knight, .mage])
            #expect(came.allSatisfy { $0.allSatisfy { $0.isSound && $0.rank == k } && Set($0.map(\.troop)).count == $0.count && Called.areRaiders($0, keep: k) })
        }
    }
    @Test func belowKeepSixAndWithoutHeroesNothingChanges() {
        for (k, s) in [(5, start(keep: 6)), (8, start(keep: 8, with: false))] {
            let b = Endless.base(7, strength: k)
            let now = Realm.attack(on: b, stone: 9000, honey: 9000, heat: 100, s), before = Realm.attack(on: b, stone: 9000, honey: 9000, heat: 100, heroes: false, s)
            #expect(now.setup == before.setup && now.setup.heroes == nil && now.orders == before.orders && now.print == before.print)
        }
    }
    @Test func theyArePaidForLandAndUseTheirPowers() {
        for k in [8, 14] {
            // One of each, so that every power is seen
            for t in Called.raiders {
                let s = (0...).first { Called.raiders(keep: k, $0)?.first?.troop == t }! as UInt64, b = Endless.base(7, strength: k)
                let with = Realm.attack(on: b, stone: 9000, honey: 9000, heat: 100, s), without = Realm.attack(on: b, stone: 9000, honey: 9000, heat: 100, heroes: false, s)
                #expect(with.setup.army == without.setup.army && with.setup.might < without.setup.might && with.setup.might >= 50)
                #expect(with.setup.heroes == Called.raiders(keep: k, s) && with.fighters.contains { $0.troop == t })
                #expect(with.orders.contains { $0.what == .power(t) }, "Keep \(k) \(t)")
                let r = Replay(with)
                #expect(r.isSound && r.battle(at: Rules.longest).print == with.print)
                #expect(Realm.attack(on: b, stone: 9000, honey: 9000, heat: 100, s).print == with.print)
            }
        }
    }
    @Test func aFileWithThemOpensAndADamagedOneIsRefused() throws {
        var r = try village()
        let begun = r.beginAttack(start(keep: 8))
        #expect(begun?.setup.heroes?.count == 1 && r.isSound)
        #expect(try JSONDecoder().decode(Realm.self, from: JSONEncoder().encode(r)) == r)
        for heroes in [[], [Called(.rogue, rank: 8)], [Called(.witch, rank: 9)], [Called(.witch, rank: 0)], [Called(.witch, rank: 8), Called(.mage, rank: 8)], [Called(.bull, rank: 8)]] as [[Called]] {
            var bad = r; bad.raid!.replay.setup.heroes = heroes; #expect(!bad.isSound, "\(heroes)")
        }
        #expect(!Called.areRaiders([Called(.witch, rank: 5)], keep: 5))
        #expect(!Called.areRaiders([.witch, .mage, .knight].map { Called($0, rank: 14) }, keep: 14))
        // It can be settled from the file, and the village's own knight is not the raiders'
        var back = try JSONDecoder().decode(Realm.self, from: JSONEncoder().encode(r))
        let one = r.settleAttack(), two = back.settleAttack()
        #expect(one != nil && one == two && r == back && r.isSound)
    }
    /// The whole way: an attack, a fall, rest, an attack without it, and then it is back.
    @Test(arguments: [Troop.wolf, .knight]) func whoFallsAtHomeRestsAndDefendsAgain(_ t: Troop) throws {
        let fresh = try village()
        func rests(_ r: Realm) -> Double? { t == .wolf ? r.companions![0].rests : r.hero(t)!.rests }
        func stands(_ w: Replay) -> Int { w.battle(at: 1).guards.count { $0.troop == t } }
        var fell: Realm?
        for n in 0..<40 {
            var r = fresh
            let begun = r.beginAttack(UInt64(n)), whole = try #require(begun)
            #expect(stands(whole) == 1)
            // Called wolves have an end; the companion has none
            let isDown = whole.battle(at: Rules.longest).guards.contains { $0.troop == t && $0.until == .max && !$0.isUp }
            let report = r.settleAttack()
            #expect(report != nil && r.isSound && rests(r) == (isDown ? Rules.heroRest : nil))
            if isDown { fell = r; break }
        }
        var r = try #require(fell)
        #expect(!r.guards.contains { $0.troop == t })
        let second = r.beginAttack(100), without = try #require(second)
        #expect(stands(without) == 0)
        let settled = r.settleAttack(); #expect(settled != nil && rests(r) == Rules.heroRest)
        for _ in 0..<4 { _ = r.play(60) }
        #expect(rests(r) == 60 && !r.guards.contains { $0.troop == t })
        _ = r.play(60)
        #expect(rests(r) == nil && r.isSound)
        let third = r.beginAttack(101), again = try #require(third)
        #expect(again.setup.guards?.contains { $0.troop == t } == true && stands(again) == 1 && r.isSound)
    }
}
