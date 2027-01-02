import Foundation
import Testing
@testable import KeepCore

private func base(_ more: [(Kind, Int, Int, Int)] = [], level: Int = 5, walls: [Spot] = []) -> Base {
    Base(buildings: [Building(id: 1, .keep, level, at: Spot(14, 14))] + more.enumerated().map { Building(id: $0 + 2, $1.0, $1.1, at: Spot($1.2, $1.3)) }, walls: Set(walls))
}
/// A raid of heroes and some Bullhides, all landed side by side in the corner.
private func raid(_ heroes: [Troop], _ b: Base = base([(.nest, 5, 3, 3)]), bulls: Int = 2, guards: [Post] = []) -> Battle {
    var s = Setup(base: b, army: Army([.bull: bulls]), ranks: Troop.allCases.map { _ in 5 }, helpLevel: 1, loot: Purse(stone: 1000, honey: 1000), guards: guards)
    s.heroes = heroes.map { Called($0, rank: 5) }
    var fight = Battle(s)
    for t in heroes { #expect(fight.give(.land(t), x: 500, y: 500) == nil) }
    for _ in 0..<bulls { #expect(fight.give(.land(.bull), x: 900, y: 500) == nil) }
    return fight
}
private func village() -> Realm {
    var r = Realm()
    r.paint { $0 = base([(.guildhall, 4, 20, 20), (.quarry, 1, 3, 3), (.hive, 1, 3, 7), (.green, 1, 3, 11), (.drill, 1, 7, 20), (.stoneyard, 5, 24, 3), (.cellar, 5, 24, 8)], level: 8) }
    r.grant(coins: 5000, honey: 100_000)
    return r
}

@Suite struct HeroTests {
    @Test func aShieldHalvesHarmAndMarksDoubleIt() {
        var b = raid([.knight, .hunter])
        func lost(_ n: Int) -> Int { let h = b.fighters[n].health; b.hurt(fighter: n, 100); return h - b.fighters[n].health }
        #expect(lost(2) == 100)
        #expect(b.give(.power(.knight)) == nil)
        #expect(lost(2) == Rules.shielded)
        #expect(b.give(.power(.hunter)) == nil)
        let n = b.spells.last!.target, h = b.pieces[n].health
        #expect(b.pieces[n].kind == .nest)
        b.hurt(piece: n, 10)
        #expect(h - b.pieces[n].health == 20)
    }
    @Test func fireRootsLightAndHammer() {
        var b = raid([.mage, .paladin, .smith])
        b.advance()
        let nest = b.pieces.firstIndex { $0.kind == .nest }!
        var h = b.pieces[nest].health
        b.give(.power(.mage)); #expect(b.pieces[nest].health < h)
        h = b.pieces[nest].health
        b.give(.power(.smith)); #expect(b.pieces[nest].health < h)
        b.hurt(fighter: 3, 500); h = b.fighters[3].health
        b.give(.power(.paladin)); #expect(b.fighters[3].health > h)
        var d = raid([.druid], guards: [Post(.spear, rank: 5, count: 1, from: 2)])
        d.hurt(fighter: 1, 500); h = d.fighters[1].health
        d.give(.power(.druid))
        #expect(d.fighters[1].health > h && d.paced(100, d.guards[0], isGuard: true) == 0 && d.paced(100, d.fighters[1], isGuard: false) == 100)
    }
    @Test func coldCurseAndSongChangePaceAndStrength() {
        var b = raid([.frost, .witch, .bard], guards: [Post(.spear, rank: 5, count: 1, from: 2)])
        for t in [Troop.frost, .witch, .bard] { #expect(b.give(.power(t)) == nil) }
        #expect(b.paced(100, b.guards[0], isGuard: true) == 50 && b.paced(100, b.fighters[0], isGuard: false) == 150)
        #expect(b.weakened(100, 3000, 3000, isGuard: true) == Rules.cursed && b.weakened(100, 3000, 3000, isGuard: false) == 100)
        b.advance(); if b.step % 2 == 1 { b.advance() }
        #expect(b.tempo(3000, 3000, isGuard: true) == 0 && b.tempo(900, 500, isGuard: false) == 2)
        while b.spells.count > 0, !b.isOver { b.advance() }
        #expect(b.step <= 201)
    }
    @Test func shadesAndWolvesComeAndGo() {
        for (t, n) in [(Troop.necromancer, 6), (.tamer, 5)] {
            var b = raid([t], base([(.quarry, 5, 24, 24)], level: 20), bulls: 1)
            b.give(.power(t))
            #expect(b.fighters.count == 2 + n)
            for _ in 0...t.hero.lasts { b.advance() }
            #expect(b.fighters.dropFirst(2).allSatisfy { !$0.isUp } && b.fighters[1].isUp)
            #expect(b.home.room == Troop.bull.room)
        }
    }
    @Test func theRogueOpensWallsAndBringsMore() {
        let walls = (0..<6).map { Spot(4, $0) }
        var b = raid([.rogue], base([(.nest, 1, 6, 1)], walls: walls))
        b.give(.power(.rogue))
        #expect(b.pieces.count { $0.kind == .wall && !$0.isUp } == 3)
        for i in b.pieces.indices { b.hurt(piece: i, 1_000_000) }
        #expect(b.outcome.loot == Purse(stone: 1100, honey: 1100))
    }
    @Test func powersRunOutAndNobodyElseHasOne() {
        var b = raid([.witch])
        for _ in 0..<Troop.witch.hero.uses { #expect(b.give(.power(.witch)) == nil) }
        for what in [Order.What.power(.witch), .power(.mage), .land(.witch), .land(.shade)] { let no = b.give(what, x: 500, y: 500); #expect(no != nil) }
    }
    @Test func aRaidWithAllHeroesReplaysExactly() {
        for n in 0..<4 {
            var b = raid(Array(Troop.heroes[n * 3..<n * 3 + 3]), guards: [Post(.gunner, rank: 5, count: 8, from: 2)])
            while !b.isOver { b.advance(); if b.step == 60 || b.step == 300 { for t in Troop.heroes { b.give(.power(t)) } } }
            let r = Replay(b)
            #expect(r.isSound && r.battle(at: Rules.longest).print == b.print)
        }
    }
    @Test func everyHeroAtHomeStartsItsPower() {
        for t in Troop.heroes {
            var s = Setup(base: base([(.guildhall, 1, 3, 3), (.nest, 1, 7, 3)]), army: Army([.bull: 6]), ranks: Troop.allCases.map { _ in 5 }, helpLevel: 1, guards: [Post(t, rank: 5, count: 1, from: 2)])
            s.loot = Purse()
            var b = Battle(s), isUsed = false
            for _ in 0..<6 { b.give(.land(.bull), x: 500, y: 500) }
            while !b.isOver { b.advance(); if b.events.contains(where: { if case .power(_, true) = $0 { true } else { false } }) { isUsed = true } }
            #expect(isUsed, "\(t)")
        }
    }

    // MARK: The village

    @Test func heroesAreCalledTaughtAndRest() throws {
        var r = village()
        #expect(r.whyNotTeach(.necromancer) == .build(.guildhall, 10))
        for _ in 0..<5 { try r.teach(.knight); r.grant(honey: 100_000) }
        #expect(r.hero(.knight)?.level == 5 && r.isSound)
        #expect(r.guards.contains(Post(.knight, rank: 5, count: 1, from: 2)))
        #expect(r.whyNotSell(2) == .heroes)
        var s = r.setup(.village(1), heroes: [.knight, .mage])!
        #expect(s.heroes == [Called(.knight, rank: 5)])
        s.army = Army([.spear: 1])
        r.grant(honey: 1000); try r.train(.spear)
        var b = Battle(r.setup(.village(1), heroes: [.knight])!)
        b.give(.land(.knight), x: 500, y: 500)
        let hasBegun = r.begin(.village(1), b); #expect(hasBegun)
        b.hurt(fighter: 0, 1_000_000)
        b.give(.home)
        r.note(b)
        let report = r.settle(b)
        #expect(report != nil && r.isSound)
        #expect(r.hero(.knight)?.rests == Rules.heroRest && r.guards.allSatisfy { !$0.troop.isHero })
        #expect(r.setup(.village(1), heroes: [.knight])?.heroes == nil && r.isSound)
        for _ in 0..<5 { _ = r.play(60) }
        #expect(r.hero(.knight)?.rests == nil)
    }
    @Test func oldFilesOpenAndDamagedOnesAreRefused() throws {
        let plain = village(), text = String(decoding: try JSONEncoder().encode(plain), as: UTF8.self)
        #expect(!text.contains("heroes"))
        #expect(try JSONDecoder().decode(Realm.self, from: Data(text.utf8)) == plain)
        var r = plain; try r.teach(.knight)
        #expect(try JSONDecoder().decode(Realm.self, from: JSONEncoder().encode(r)) == r && r.isSound)
        for change in [{ $0.level = 21 }, { $0.level = 9 }, { $0.rests = -1 }, { $0.rests = .infinity }, { $0.troop = .bull }, { $0.troop = .necromancer }] as [(inout Realm.Hero) -> Void] {
            var bad = r; change(&bad.heroes![0]); #expect(!bad.isSound)
        }
        r.heroes! += r.heroes!; #expect(!r.isSound)
        var s = raid([.knight]).setup
        #expect(s.isSound)
        s.heroes = [Called(.knight, rank: 0)]; #expect(!s.isSound)
        s.heroes = [Called(.shade, rank: 1)]; #expect(!s.isSound)
        s.heroes = [Called(.mage, rank: 1), Called(.mage, rank: 1)]; #expect(!s.isSound)
        s.heroes = Troop.heroes.prefix(4).map { Called($0, rank: 1) }; #expect(!s.isSound)
        #expect(!Post(.knight, rank: 1, count: 2, from: 1).isSound && !Post(.shade, rank: 1, count: 1, from: 1).isSound)
        #expect(!Order(step: 0, .power(.bull)).isSound && !Order(step: 0, .land(.shade)).isSound)
    }
}

@Suite struct HeroCaptainTests {
    /// The automatic player lands heroes and starts their powers by orders, so the battle can be fought again from them.
    @Test func theCaptainLeadsHeroes() {
        var s = Setup(base: base([(.nest, 5, 10, 10), (.quarry, 5, 20, 20)]), army: Army([.bull: 4]), ranks: Troop.allCases.map { _ in 5 }, helpLevel: 1)
        s.heroes = [Called(.witch, rank: 5), Called(.knight, rank: 5)]
        let b = Captain.fight(s, .init(side: 10, width: 3))
        #expect(b.orders.count { $0.what == .land(.witch) || $0.what == .land(.knight) } == 2)
        #expect(b.orders.contains { $0.what == .power(.witch) } && b.orders.contains { $0.what == .power(.knight) })
        let again = Replay(b).battle(at: b.step)
        #expect(again.outcome == b.outcome && again.fighters.map(\.health) == b.fighters.map(\.health))
    }
}
