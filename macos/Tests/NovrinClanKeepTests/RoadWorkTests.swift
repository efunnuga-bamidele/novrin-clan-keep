import Foundation
import KeepCore
@testable import NovrinClanKeep
import Testing

@MainActor struct RoadWorkTests {
    @Test func thePlanIsShownAndThenLaid() {
        let m = AppModel(folder: FileManager.default.temporaryDirectory.appending(path: "roads-\(UUID())"), isReal: false) { 1000 }; m.hidesWelcome = true
        m.set(Demo.realm(6))
        #expect(m.advisesRoads)
        m.followAdvice()
        #expect(m.panel == .build && m.buildItems.first == .roads && !m.advisesRoads)
        let before = m.realm
        m.take(.roads)
        #expect(m.hand == .roads && m.realm == before)
        m.letGo()
        #expect(m.hand == nil && m.realm == before)
        m.take(.roads)
        let p = m.roadPlan, n = before.pays(for: p)
        _ = m.field.onKey?(.enter)
        #expect(m.hand == nil && n > 0 && Set(m.realm.base.ground.keys).isSuperset(of: p.squares.prefix(n)) && m.realm.base.buildings == before.base.buildings && m.realm.base.walls == before.base.walls)
    }
    @Test(arguments: [true, false]) func somebodyDrivesWithoutADepot(leadsOut: Bool) {
        var b = Base(buildings: [Building(id: 1, .keep, 1, at: Spot(14, 14)), Building(id: 2, .house, 1, at: Spot(8, 19))])
        for x in (leadsOut ? b.land.lowerBound : 6)..<20 { b.ground[Spot(x, 18)] = .road }
        let c = Crowd(has: { _ in true }) { _, _ in }
        c.show(b, people: 0, busy: [], isNew: false)
        for _ in 0..<150 { c.move(1 / 30) }
        #expect(c.traffic.contains { $0.vehicle == .cart && $0.nodes.contains { !$0.isHidden } })
        b.ground = [:]
        c.show(b, people: 0, busy: [], isNew: false)
        #expect(c.count.rides == 0)
    }
}
