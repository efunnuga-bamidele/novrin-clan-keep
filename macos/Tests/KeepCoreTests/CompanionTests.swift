import Foundation
import Testing
@testable import KeepCore

@Suite struct GuardLimitTests {
    /// A full army, all machines, every hero and a full yard: a sound village may have them all.
    @Test func everybodyWhoMayGuardAVillageFitsIntoASoundBattle() {
        func setup(_ spears: Int) -> Setup {
            Setup(base: Realm().base, army: Army([.spear: 5]), ranks: Troop.allCases.map { _ in 1 }, helpLevel: 1, guards: [Post(.spear, rank: 1, count: spears, from: 1), Post(.tank, rank: 1, count: Rules.mostMachines, from: 1)]
                + Troop.heroes.map { Post($0, rank: 1, count: 1, from: 1) } + [.wolf, .bear, .wolf].map { Post($0, rank: 1, count: 1, from: 1) })
        }
        #expect(setup(Realm.mostTroops).isSound && Rules.mostCompanions == 3)
        #expect(!setup(Realm.mostTroops + 1).isSound)
    }
    /// What a file would be refused for never begins, and the next attack is planned all the same.
    @Test func noBattleBeginsThatIsNotSound() {
        var r = Realm()
        r.paint { b in b.grown = 6; b.buildings[0].level = 8; b.buildings.append(Building(id: 90, .beastyard, 1, at: b.places(.beastyard)[0])) }
        r.companions = [.init(troop: .troll)]
        for _ in 0..<20 { _ = r.play(60) }
        let raid = r.beginAttack(1)
        #expect(raid == nil && r.raid == nil && r.untilAttack > 0)
        let beasts = r.beginBeasts(.init(r, 1, season: 0, isNight: false))
        #expect(beasts == nil && r.raid == nil)
        r.companions = [.init(troop: .wolf)]
        let sound = r.beginAttack(1)
        #expect(sound != nil)
    }
}

/// A village of Keep 8 with the Tamer, a Beast Yard, and a wolf and a bear that were just driven off.
private func village(yard: Int = 2, hasTamer: Bool = true) throws -> Realm {
    var r = Realm()
    let all: [(Kind, Int, Int, Int)] = [(.keep, 8, 14, 14), (.guildhall, 4, 20, 20), (.quarry, 1, 3, 3), (.hive, 1, 3, 7), (.green, 1, 3, 11), (.drill, 1, 7, 20), (.stoneyard, 8, 24, 3), (.cellar, 8, 24, 8)] + (yard > 0 ? [(.beastyard, yard, 20, 14)] : [])
    r.paint { $0 = Base(buildings: all.enumerated().map { Building(id: $0 + 1, $1.0, $1.1, at: Spot($1.2, $1.3)) }) }
    r.grant(coins: 5000, honey: 100_000)
    if hasTamer { try r.teach(.tamer); r.grant(honey: 100_000) }
    r.wild = .init(); r.wild!.beaten = [.wolf, .bear]
    return r
}

@Suite struct CompanionTests {
    @Test func oneBeastIsTamedForHoneyAndGuards() throws {
        var r = try village()
        let honey = r.honey
        #expect(r.isSound && r.whyNotTame(.boar) == .wild && r.whyNotTame(.troll) == .unknown && r.whyNotTame(.dragon) == .unknown)
        try r.tame(.bear)
        #expect(r.honey == honey - Realm.tamePrice(.bear) && r.companions?.map(\.troop) == [.bear] && r.isSound)
        #expect(r.guards.contains(Post(.bear, rank: 8, count: 1, from: 9)))
        // Only one of an attack
        #expect(r.whyNotTame(.wolf) == .wild)
        #expect(r.whyNotSell(9) == .companions)
        try r.letGo(0)
        #expect(r.companions == nil && r.isSound && r.whyNotSell(9) == nil && !r.guards.contains { $0.troop == .bear })
        #expect(throws: Realm.Refusal.unknown) { try r.letGo(0) }
    }
    @Test func theYardHoldsOneForEachLevel() throws {
        var r = try village(yard: 1)
        try r.tame(.wolf); r.wild!.beaten = [.wolf]
        #expect(r.whyNotTame(.wolf) == .build(.beastyard, 2))
        r.paint { $0.buildings[8].level = 2 }
        #expect(r.whyNotTame(.wolf) == nil)
        r.paint { $0.buildings[8].level = 3 }
        r.companions = Array(repeating: r.companions![0], count: 3)
        #expect(r.whyNotTame(.wolf) == .yardFull)
        r.paint { $0.buildings[8].level = 2 }
        #expect(!r.isSound)
        #expect(Kind.beastyard.top(keep: 7) == 1 && Kind.beastyard.top(keep: 20) == 3 && Kind.beastyard.isSingle)
        #expect(try village(yard: 0).whyNotTame(.wolf) == .build(.beastyard, 1))
        #expect(Realm().whyNotBuild(.beastyard) == .keep(7))
    }
    @Test func withoutTheTamerNothingIsTamed() throws {
        var r = try village(hasTamer: false)
        #expect(r.whyNotTame(.wolf) == .tamer && r.isSound)
        r.companions = [.init(troop: .wolf)]
        #expect(!r.isSound)
    }
    @Test func beastsThatWereDrivenOffMayBeTamed() throws {
        var seen = Set<Troop>()
        var held = 0
        for n in 0..<24 {
            // With towers alone about one village in three holds
            var r = Realm(); r.paint { $0 = Endless.base(n + 1, strength: 5) }
            let begun = r.beginBeasts(.init(r, UInt64(n), season: 0, isNight: true)), whole = try #require(begun), settled = r.settleAttack(), report = try #require(settled)
            let came = Set(whole.setup.beasts!.packs.map(\.troop))
            #expect(Set(r.tameable).isSubset(of: came.intersection(Troop.tamed)) && r.areCompanionsSound)
            if report.outcome.keep { #expect(r.tameable.isEmpty) } else { held += 1 }
            seen.formUnion(r.tameable)
        }
        #expect(held > 0 && !seen.isEmpty)
    }
    @Test func oneThatFellRestsAndNobodyElse() throws {
        var r = try village()
        try r.tame(.wolf); r.companions!.append(.init(troop: .wolf))
        var b = Battle(Setup(base: r.base, army: Army([.bull: 2]), ranks: Troop.allCases.map { _ in 1 }, helpLevel: 1, guards: r.guards))
        b.hurt(guard: b.guards.firstIndex { $0.troop == .wolf }!, 1_000_000)
        r.restCompanions(b.guards)
        #expect(r.companions!.map(\.rests) == [Rules.heroRest, nil] && r.isSound && r.guards.count { $0.troop == .wolf } == 1)
        // A wolf that the Tamer called is no companion
        b.guards = b.guards.map { var g = $0; g.until = 10; return g }
        r.restCompanions(b.guards)
        #expect(r.companions![1].rests == nil)
        for _ in 0..<5 { _ = r.play(60) }
        #expect(r.companions!.allSatisfy { $0.rests == nil })
    }
    @Test func oldFilesStayAndDamagedOnesAreRefused() throws {
        let e = JSONEncoder(); e.outputFormatting = .sortedKeys
        var plain = try village(); plain.wild = nil
        let old = try e.encode(plain), back = try JSONDecoder().decode(Realm.self, from: old)
        #expect(!String(decoding: old, as: UTF8.self).contains("companions") && back == plain)
        #expect(try e.encode(back) == old)
        var r = try village(); try r.tame(.wolf)
        #expect(try JSONDecoder().decode(Realm.self, from: e.encode(r)) == r && r.isSound)
        for change in [{ $0.troop = .troll }, { $0.troop = .knight }, { $0.rests = 0 }, { $0.rests = 1e9 }, { $0.rests = .nan }] as [(inout Realm.Companion) -> Void] {
            var bad = r; change(&bad.companions![0]); #expect(!bad.isSound)
        }
        for beaten in [[], [.dragon], [.wolf, .wolf]] as [[Troop]] { var bad = r; bad.wild = .init(); bad.wild!.beaten = beaten; #expect(!bad.isSound) }
        r.companions = []; #expect(!r.isSound)
    }
}
