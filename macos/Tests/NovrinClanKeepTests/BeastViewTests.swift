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
    @Test func beastsHaveOneColouringAndMissingSheetsDoNoHarm() {
        #expect(Art.troop(.wolf, "stand", isAway: false, isFoe: true) == "wolf-front-stand")
        for t in Troop.beasts { _ = TroopArt.picture(t, .step, frame: 3, isFoe: true, scale: 1, isNight: false) }
    }
}
