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
