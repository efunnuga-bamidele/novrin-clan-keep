import Foundation
@testable import KeepCore
import Testing
@testable import NovrinClanKeep

@MainActor private final class Place {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clan-keep-test-\(UUID().uuidString)")
    func model() -> AppModel { let m = AppModel(folder: folder, isReal: false) { 1_000_000 }; m.hidesWelcome = true; m.settings.hasRaiders = false; return m }
    deinit { try? FileManager.default.removeItem(at: folder) }
}

@MainActor struct TaleViewTests {
    private func waits(_ t: Tale, _ m: AppModel) { var r = Demo.guild(8); r.tales = Realm.Tales(waiting: .init(tale: t, keep: r.level)); m.set(r) }

    @Test func comesWhilePlayingAndNeverOverAPanel() {
        let place = Place(), m = place.model()
        var r = Demo.guild(8); r.tales = Realm.Tales(until: 2); m.set(r)
        m.tick(); #expect(!m.showsTraveller)
        m.tick(); #expect(m.showsTraveller)
        m.panel = .build; #expect(!m.showsTraveller)
        m.panel = nil; #expect(m.showsTraveller)
        m.practise(); #expect(m.fight != nil && !m.showsTraveller)
    }
    @Test func choosingPaysAndIsWrittenIntoTheBook() {
        let place = Place(), m = place.model()
        waits(.weatherWife, m)
        m.hearTale()
        #expect(m.panel == .tale)
        let stone = m.realm.stone
        _ = m.field.onKey?(.number(1))
        #expect(m.realm.stone < stone && m.realm.tales?.waiting == nil && m.realm.taleBook.count == 1)
        #expect(m.panel == .tale && m.told?.end == Tale.weatherWife.ways[0].end)
        _ = m.field.onKey?(.enter)
        #expect(m.panel == nil && m.told == nil)
    }
    @Test func whatIsMissingIsSaidAndNothingIsPaid() {
        let place = Place(), m = place.model()
        waits(.cubAtTheGate, m)
        m.hearTale(); m.takeWay(0)
        #expect(m.realm.tales?.waiting != nil && m.told == nil && m.notice != nil)
        #expect(AppModel.spoken(0, of: m.realm.tales!.waiting!, m.realm).contains(m.realm.whyNotChoose(0)!.text))
    }
    @Test func aFriendlyFightGoesOnAndThenTheTaleEnds() async throws {
        let place = Place(), m = place.model()
        waits(.wolfWager, m)
        m.hearTale(); m.takeWay(0)
        #expect(m.isDeciding)
        for _ in 0..<600 where m.fight == nil { try await Task.sleep(for: .milliseconds(50)) }
        let f = try #require(m.fight)
        #expect(!m.isDeciding && m.realm.raid != nil && m.realm.taleBook.count == 1)
        f.isPaused = false
        for _ in 0..<20_000 where !f.isDone { m.frame(0.1) }
        #expect(f.isDone && m.realm.raid == nil)
        m.close()
        #expect(m.panel == .tale && m.told?.tale == .wolfWager)
    }
    @Test func whoeverLeavesTheFightHearsNoOldEnding() async throws {
        let place = Place(), m = place.model()
        func fought() async throws {
            waits(.wolfWager, m)
            m.hearTale(); m.takeWay(0)
            for _ in 0..<600 where m.fight == nil { try await Task.sleep(for: .milliseconds(50)) }
            m.callHome()
            #expect(m.fight?.isDone == true && !m.isRaidOn && m.told != nil)
        }
        // To another page instead of closing the report
        try await fought()
        m.page = .raids; m.page = .village
        #expect(m.fight == nil && m.told == nil)
        waits(.weatherWife, m); m.hearTale()
        #expect(m.panel == .tale && m.told == nil)
        m.panel = nil
        // To another battle, out of the menu
        try await fought()
        m.startLesson(1); m.close()
        #expect(m.fight == nil && m.told == nil && m.panel == nil)
    }
    @Test func everyTaleHasAPicture() { for t in Tale.allCases { #expect(!TaleScene.props(t).isEmpty && TaleScene.props(t).allSatisfy { $0.image.width > 20 }, "\(t)") } }
    @Test func aGiftOfTheFeastIsCollectedOnce() throws {
        let place = Place(), m = place.model()
        m.set(Demo.guild(8)); m.tick()
        let n = try #require(m.realm.feast?.tasks.firstIndex { $0.isBrought })
        m.claimFeast(n); #expect(m.realm.feast?.claimed[n] == false)
        for _ in 0..<5 { m.bring(toFeast: n) }
        m.claimFeast(n)
        #expect(m.realm.feast?.claimed[n] == true)
        let (coins, stone, honey) = (m.realm.coins, m.realm.stone, m.realm.honey)
        m.claimFeast(n)
        #expect(m.realm.coins == coins && m.realm.stone == stone && m.realm.honey == honey)
    }
}
