import Foundation
@testable import KeepCore
import Testing
@testable import NovrinClanKeep

@MainActor private final class Place {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clan-keep-test-\(UUID().uuidString)")
    func model() -> AppModel { let m = AppModel(folder: folder, isReal: false) { 1_000_000 }; m.hidesWelcome = true; return m }
    deinit { try? FileManager.default.removeItem(at: folder) }
}

@MainActor struct HeroViewTests {
    /// Whether raiders come or not.
    @Test func whoeverRestsIsFreshAgainInTime() throws {
        for hasRaiders in [true, false] {
            let place = Place(), m = place.model()
            var r = Demo.guild(8)
            if r.hero(.knight) == nil { try r.teach(.knight) }
            r.heroes![0].rests = 3; r.companions = [.init(troop: .wolf, rests: 3)]
            m.set(r)
            m.settings.hasRaiders = hasRaiders
            for _ in 0..<2 { m.tick() }
            #expect(m.realm.heroes![0].rests == 1)
            m.tick()
            #expect(m.realm.heroes![0].rests == nil && m.realm.companions![0].rests == nil)
        }
    }
    @Test func callAndTeach() {
        let place = Place(), m = place.model()
        m.set(Demo.guild(1))
        m.panel = .guild
        m.teach(.knight)
        #expect(m.realm.hero(.knight)?.level == 1)
        m.teach(.knight)
        #expect(m.realm.hero(.knight)?.level == 2)
        // Comes with a higher hall: nothing is paid, and the card says which one
        let coins = m.realm.coins
        m.teach(.necromancer)
        #expect(m.realm.hero(.necromancer) == nil && m.realm.coins == coins)
        #expect(GuildShelf.opens(.necromancer, m.realm) == 10 && GuildShelf.opens(.knight, m.realm) == nil)
        #expect(GuildShelf.spoken(.knight, m.realm).contains("level 2"))
    }
    @Test func missingPicturesDoNoHarm() {
        for t in Troop.heroes {
            #expect(HeroArt.portrait(t) != nil, "\(t)")
            if Art.has("\(t.rawValue)-portrait") { #expect(HeroArt.portrait(t) == "\(t.rawValue)-portrait") }
        }
    }
}

/// Heroes on a raid: chosen before, set down like troops, then the same card is their power.
@MainActor struct HeroRaidTests {
    private func raid(_ m: AppModel, _ heroes: [Troop]) throws -> (Fight, Double, Double) {
        m.set(Demo.guild(8))
        for t in heroes { m.teach(t) }
        for t in heroes.prefix(3) { m.takeAlong(t) }
        m.scout(.village(1))
        let f = try #require(m.fight), p = try #require(Captain.spot(f.battle.setup.base, 2))
        return (f, Double(p.0) / 1000, Double(p.1) / 1000)
    }
    @Test func threeAndNoFourthAndRemembered() {
        let place = Place(), m = place.model()
        m.set(Demo.guild(8))
        for t in [Troop.knight, .mage, .witch, .frost] { m.teach(t); m.takeAlong(t) }
        #expect(m.raidHeroes == [.knight, .mage, .witch])
        m.takeAlong(.bard)
        #expect(m.raidHeroes.count == 3, "nobody who was never called")
        m.takeAlong(.mage); m.takeAlong(.frost)
        #expect(m.raidHeroes == [.knight, .witch, .frost])
        let back = try? JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(m.settings))
        #expect(back?.raidHeroes == [.knight, .witch, .frost])
        #expect((try? JSONDecoder().decode(Settings.self, from: Data("{}".utf8)))?.raidHeroes == [])
    }
    @Test func landThenPowerThenGrey() throws {
        let place = Place(), m = place.model(), (f, x, y) = try raid(m, [.knight, .paladin])
        #expect(f.status.heroes == [.knight: .waiting, .paladin: .waiting])
        m.choose(.hero(.knight)); m.order(x, y)
        #expect(f.battle.fighters.map(\.troop) == [.knight] && f.status.heroes[.knight] == .up(2) && m.realm.raid != nil)
        if case .hero(.knight)? = f.choice { Issue.record("the card is its power now") }
        m.choose(.hero(.knight))
        #expect(f.status.heroes[.knight] == .up(1))
        // Not twice at a time
        m.choose(.hero(.knight))
        #expect(f.status.heroes[.knight] == .up(1))
        for _ in 0..<8 { f.pass(1) { _, _ in } }
        m.choose(.hero(.knight))
        #expect(f.status.heroes[.knight] == .up(0))
        for _ in 0..<8 { f.pass(1) { _, _ in } }
        let n = f.battle.orders.count
        m.choose(.hero(.knight))
        #expect(f.battle.orders.count == n && f.status.heroes[.knight] == .up(0))
        #expect(m.realm.raid?.replay.orders.count == n)
    }
    @Test func withoutHeroesAsBefore() throws {
        let place = Place(), m = place.model(), (f, _, _) = try raid(m, [])
        #expect(f.battle.setup == m.realm.setup(.village(1)) && f.status.heroes.isEmpty)
        #expect(BattleBar.slots(f.battle.setup.army, heroes: f.battle.setup.heroes).map(\.name) == BattleBar.slots(f.battle.setup.army).map(\.name))
    }
    @Test func everybodyHasAPictureOnTheField() {
        for t in Troop.heroes + [.shade] {
            #expect(Art.isRendered(t), "\(t)")
            for isFoe in [false, true] { for isAway in [false, true] {
                for frame in ["stand", "fallen"] + (0..<8).map({ "walk\($0)" }) + (0..<5).map({ "strike\($0)" }) where t != .shade || frame != "fallen" {
                    #expect(HeroArt.field(t, frame, isAway: isAway, isFoe: isFoe) != nil, "\(t) \(frame)")
                }
            } }
        }
    }
}

@MainActor struct HeroWordsTests {
    @Test func theReportNamesWhoRests() throws {
        var r = Demo.guild(8)
        for t in [Troop.knight, .mage] { try r.teach(t) }
        var b = Battle(Setup(base: r.base, army: Army([.spear: 1]), ranks: r.ranks, helpLevel: 1, guards: r.guards))
        #expect(HeroWords.beaten(b, isHome: true, r) == nil)
        func fall(_ t: Troop) throws { let n = try #require(b.guards.firstIndex { $0.troop == t }); b.guards[n].health = 0; b.guards[n].hasBeenOut = true }
        try fall(.knight)
        r.heroes![0].rests = Rules.heroRest
        #expect(HeroWords.beaten(b, isHome: true, r) == "Aldric Thornwall was beaten and rests for 5 minutes.")
        // A hero is not well again at once, as the troops are
        #expect(GuardWords.after(b)?.hasSuffix("None of your troops was beaten.") == true)
        // The raiders' own are not ours
        #expect(HeroWords.beaten(b, isHome: false, r) == nil)
        try fall(.mage)
        r.heroes![1].rests = Rules.heroRest
        #expect(HeroWords.beaten(b, isHome: true, r) == "Aldric Thornwall and Ysolde Emberlane were beaten and rest for 5 minutes.")
    }
    @Test func theWarningNamesWhoComes() {
        #expect(HeroWords.with([]) == nil && HeroWords.with([.witch]) == "with a Witch" && HeroWords.with([.witch, .knight]) == "with a Witch and a Knight")
        let place = Place(), m = place.model()
        m.set(Demo.guild(8))
        #expect(m.raiderHeroes.isEmpty)
        for _ in 0..<60 where m.raiderHeroes.isEmpty { m.sendRaidersAway(); m.callRaiders() }
        let told = m.raiderHeroes
        #expect(told.count == 1)
        m.meetRaiders()
        #expect(m.fight?.battle.setup.heroes?.map(\.troop) == told)
    }
}

@MainActor struct CrownTests {
    @Test func noCrownCoversAnother() {
        let feet = [(0, 0), (4, 3), (12, -6), (25, 10), (200, 0), (2, 21)].map { CGPoint(x: $0.0, y: $0.1) }, lifts = FieldScene.lifts(feet)
        #expect(lifts[0] == 0 && lifts[4] == 0 && lifts.allSatisfy { $0 >= 0 })
        let at = zip(feet, lifts).map { CGPoint(x: $0.x, y: $0.y + $1) }
        for a in at.indices { for b in at.indices where b < a { #expect(abs(at[a].x - at[b].x) >= 30 || abs(at[a].y - at[b].y) >= 20) } }
    }
}

@MainActor struct FlashTests {
    /// The sizes that were seen while a node's former scale undid the small ones.
    @Test(arguments: [Battle.Shot.Kind.lance, .storm, .rocket, .shell, .boulder]) func flashesOfSmallShotsAreSeen(_ k: Battle.Shot.Kind) throws {
        let e = Blasts.Effect(what: .blast(k), x: 5, y: 5, z: 0, toX: 5, toY: 5, toZ: 0, born: 0, lasts: 30, flashes: true)
        let flash = try #require(Blasts.bits(e, age: 2, isCalm: false).first { $0.name == "fx.flash" })
        #expect((0.8...1.15).contains(flash.size))
    }
}
