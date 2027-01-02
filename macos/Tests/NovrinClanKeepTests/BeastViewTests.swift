import Foundation
@testable import KeepCore
import Testing
@testable import NovrinClanKeep

@MainActor private final class Place {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clan-keep-test-\(UUID().uuidString)")
    func model() -> AppModel { let m = AppModel(folder: folder, isReal: false) { 1_000_000 }; m.hidesWelcome = true; return m }
    deinit { try? FileManager.default.removeItem(at: folder) }
}

@MainActor struct BeastViewTests {
    /// A village to which beasts come with the next second of play.
    private func village(_ p: Place) -> AppModel {
        let m = p.model()
        var r = Demo.realm(4, isFull: false)
        r.wild = Realm.Wild(until: 1)
        m.set(r); m.isWatched = true
        return m
    }
    private func wait(_ m: AppModel, _ most: Int = 200, until isDone: () -> Bool) async throws { for _ in 0..<most where !isDone() { m.tick(); try await Task.sleep(for: .milliseconds(50)) } }

    @Test func beastsAreToldOfAndComeWhenThePlayerDefends() async throws {
        let p = Place(), m = village(p)
        m.tick()
        #expect(!m.areBeastsNear)
        try await wait(m) { m.areBeastsNear }
        #expect(m.areBeastsNear && !m.areRaidersNear && !WildWords.who(m.prowl?.battle.setup.beasts).isEmpty)
        // A list opened meanwhile: they step back, and ask again afterwards
        m.panel = .army
        #expect(!m.areBeastsNear)
        m.tick()
        #expect(!m.areBeastsNear)
        m.panel = nil; m.tick()
        #expect(m.areBeastsNear)
        m.letBeastsCome()
        #expect(m.fight?.title == WildWords.title && m.fight?.battle.setup.beasts != nil && !m.areBeastsNear && m.prowl == nil)
        m.callHome()
        #expect(m.fight?.report?.spoils != nil && m.chronicle.entries.first.map { AppModel.title($0.target, $0.replay) } == WildWords.title)
    }
    @Test func beastsSentAwayCostNothingAndStayAway() async throws {
        let p = Place(), m = village(p)
        try await wait(m) { m.areBeastsNear }
        #expect(m.areBeastsNear)
        let had = (m.realm.stone, m.realm.honey)
        m.sendBeastsAway()
        #expect(!m.areBeastsNear && m.prowl == nil && m.realm.stone == had.0 && m.realm.honey == had.1)
        for _ in 0..<5 { m.tick() }
        #expect(!m.areBeastsNear && m.prowl == nil && m.fight == nil)
    }
    @Test func beastsNeverAskWithRaidersOrWhileSomethingIsPlaced() async throws {
        let p = Place(), m = village(p)
        m.callRaiders()
        try await wait(m, 30) { m.areBeastsNear || m.prowl != nil }
        #expect(m.areRaidersNear && !m.areBeastsNear && m.prowl == nil)
        let q = Place(), n = village(q)
        n.startPlan()
        try await wait(n, 30) { n.areBeastsNear || n.prowl != nil }
        #expect(n.plan != nil && !n.areBeastsNear && n.prowl == nil)
    }
    @Test func theSwitchSendsBeastsAwayAndIsKept() async throws {
        let p = Place(), m = village(p)
        try await wait(m) { m.areBeastsNear }
        #expect(m.doBeastsCome && m.areBeastsNear)
        m.doBeastsCome = false
        #expect(!m.areBeastsNear && m.prowl == nil && !m.realm.doBeastsCome)
        for _ in 0..<5 { m.tick() }
        #expect(!m.areBeastsNear && m.prowl == nil)
        m.save()
        let again = p.model()
        #expect(!again.doBeastsCome)
        again.doBeastsCome = true
        #expect(again.realm.doBeastsCome)
    }
    @Test func aTrollInDaylightIsStoneAndBeatenBeastsLie() throws {
        func battle(isNight: Bool) -> Battle { Realm.beasts(on: Demo.realm(4).base, Beasts([.init(.troll, 1), .init(.wolf, 1)], rank: 4, isNight: isNight)) }
        var day = battle(isNight: false), night = battle(isNight: true)
        for n in 0..<2 { day.fighters[n].health = 1; night.fighters[n].health = 1 }
        #expect(TroopArt.rest(day.fighters[0], in: day, isAway: false) == "troll-front-stone" && TroopArt.rest(day.fighters[1], in: day, isAway: false) == nil)
        #expect(TroopArt.rest(night.fighters[0], in: night, isAway: false) == nil)
        day.fighters[0].health = 0; day.fighters[1].health = 0
        #expect(TroopArt.rest(day.fighters[0], in: day, isAway: true) == "troll-back-fallen" && TroopArt.rest(day.fighters[1], in: day, isAway: false) == "wolf-front-fallen")
    }
    @Test func animalsHideInWordsOnlyWhereThereAreSome() {
        for (r, hasPens) in [(Demo.realm(8), false), (Demo.pens(), true)] {
            let p = Place(), m = p.model()
            m.set(r)
            #expect(WildWords.hiding(m.realm) == nil)
            m.call(Realm.Prowl(m.realm, 1, season: 0, isNight: false)); m.letBeastsCome(); m.callHome(); m.close()
            #expect(m.realm.areAnimalsHiding && (WildWords.hiding(m.realm) != nil) == hasPens)
        }
    }
    @Test func beastsHaveOneColouringAndMissingSheetsDoNoHarm() {
        #expect(Art.troop(.wolf, "stand", isAway: false, isFoe: true) == "wolf-front-stand")
        for t in Troop.beasts { _ = TroopArt.picture(t, .step, frame: 3, isFoe: true, scale: 1, isNight: false) }
    }
}
