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
