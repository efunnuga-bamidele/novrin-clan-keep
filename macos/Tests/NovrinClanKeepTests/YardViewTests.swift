import Foundation
@testable import KeepCore
import KeepView
import Testing
@testable import NovrinClanKeep

@MainActor private final class Place {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clan-keep-test-\(UUID().uuidString)")
    func model() -> AppModel { let m = AppModel(folder: folder, isReal: false) { 1_000_000 }; m.hidesWelcome = true; return m }
    deinit { try? FileManager.default.removeItem(at: folder) }
}

@MainActor struct YardViewTests {
    @Test func tameWithTheKeys() {
        let place = Place(), m = place.model()
        m.set(Demo.yard()); m.panel = .yard
        #expect(m.realm.areCompanionsSound && m.yardRows == 4 && m.realm.tameable == [.boar, .bat])
        _ = m.field.onKey?(.arrow(1, 0)); _ = m.field.onKey?(.arrow(1, 0)); _ = m.field.onKey?(.arrow(1, 0))
        #expect(m.row(in: .yard) == 2 && YardShelf.spoken(2, m.realm).contains("Boar"))
        let honey = m.realm.honey
        m.useYard(2)
        #expect(m.realm.companions?.map(\.troop) == [.wolf, .bear, .boar] && m.realm.honey == honey - Realm.tamePrice(.boar) && m.realm.tameable.isEmpty && m.row(in: .yard) == nil)
    }
    @Test func letGoOnlyAfterAsking() {
        let place = Place(), m = place.model()
        m.set(Demo.yard()); m.panel = .yard
        #expect(YardShelf.rests(m.realm.companions![1]) != nil)
        m.useYard(1)
        #expect(m.question == .letGo(1) && m.realm.companions?.count == 2)
        m.letGo(1)
        #expect(m.question == nil && m.realm.companions?.map(\.troop) == [.wolf])
        m.letGo(5)
        #expect(m.realm.companions?.count == 1)
    }
    @Test func keepsakesStandInAllTurnsAndTakeNoClick() {
        let place = Place(), m = place.model()
        m.set(Demo.keepsakes())
        #expect(m.realm.tales!.isSound(level: m.realm.level, sky: m.realm.sky) && Set(m.realm.keepsakes) == Set(Keepsake.allCases))
        for k in Keepsake.allCases { #expect(Art.has(KeepsakeArt.name(k)), "\(k)") }
        for grown in [0, 2] { for t in 0..<4 {
            let f = FieldScene(); var l = FieldLook()
            l.base.grown = grown; l.turn = Turn(t); l.keepsakes = m.realm.keepsakes
            f.show(l, sharpness: 1)
            let field = l.base.grid.squares
            #expect(f.keepsakeNodes.count == 9)
            for (k, n) in zip(l.keepsakes, f.keepsakeNodes) {
                let p = KeepsakeArt.place(k, field)
                let at = l.turn.screen(p.x, p.y)
                #expect(abs(n.position.x - at.x) < 0.01 && abs(n.position.y - at.y) < 0.01 && !l.base.isLand(Spot(Int(p.x), Int(p.y))) && !n.isHidden && n.size.height > 20, "\(k) \(t) \(n.size)")
                // Where it stands before the land, its top still covers no square
                let top = Iso.ground(CGPoint(x: n.position.x, y: n.position.y + n.size.height * (1 - n.anchorPoint.y))), g = l.turn.back.point(top.x, top.y)
                #expect(g.1 > Double(field.upperBound) || t == 1 || t == 2, "\(k) \(t)")
            }
        } }
        let p = KeepsakeArt.place(.lantern, m.realm.base.grid.squares)
        m.field.onRelease?(p.x, p.y, true)
        #expect(m.picked == nil && m.panel == nil)
    }
}
