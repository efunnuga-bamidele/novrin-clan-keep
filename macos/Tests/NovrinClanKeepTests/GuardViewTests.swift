import Foundation
@testable import KeepCore
import SpriteKit
import Testing
@testable import NovrinClanKeep

@MainActor struct GuardViewTests {
    @Test func aGuardAppearsInTheField() {
        let r = Demo.guarded(), field = FieldScene()
        #expect(r.base.count(.motorpool) > 0 && r.base.count(.hangar) > 0)
        var b = Battle(Setup(base: r.base, army: Army([.bull: 20, .gunner: 20]), ranks: r.ranks, helpLevel: 1, guards: r.guards))
        field.begin(b, isFoe: true)
        let empty = field.fighterNodes
        field.draw(b, before: [], part: 0.5)
        // Each has its picture and its health, once
        #expect(b.guards.count > 0 && field.fighterNodes == empty + b.guards.count * 2)
        field.draw(b, before: [], part: 0.9)
        #expect(field.fighterNodes == empty + b.guards.count * 2)
        // Raiders come after the guard and shots find both
        var c = Captain(.init(side: 2, width: 3), army: b.setup.army, on: b), shots = 0, beaten = 0
        while !b.isOver { c.lead(&b); b.advance(); field.happen(b.events, b); field.draw(b, before: [], part: 0.5); shots += b.shots.count { $0.isFight }; beaten += b.fighters.count { !$0.isUp } }
        #expect(shots > 0 && beaten > 0)
    }
    @Test func theSwitchKeepsTheArmyHome() {
        var r = Demo.guarded()
        #expect(GuardWords.now(r).contains("\(r.army.count) troops") && GuardWords.now(r).contains("Air Base") && GuardWords.now(r).contains("Motor Pool"))
        r.doesArmyDefend = false
        #expect(!GuardWords.now(r).contains("troops") && GuardWords.now(r).contains("Motor Pool"))
    }
    @Test func theReportNamesTheGuard() {
        let r = Demo.guarded(), army = Army([.spear: 1])
        let b = Battle(Setup(base: r.base, army: army, ranks: r.ranks, helpLevel: 1, guards: r.guards))
        #expect(GuardWords.after(b) == "Your guard: \(GuardWords.who(r.guards, r.base)!). Nobody was beaten.")
        #expect(GuardWords.after(Battle(Setup(base: r.base, army: army, ranks: r.ranks, helpLevel: 1))) == nil)
    }
}
