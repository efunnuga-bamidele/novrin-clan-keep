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
        var b = Battle(Setup(base: r.base, army: army, ranks: r.ranks, helpLevel: 1, guards: r.guards))
        #expect(GuardWords.after(b) == "Your guard stayed at its posts.")
        for y in b.grid.squares where b.fighters.isEmpty { b.give(.land(.spear), x: 16_500, y: y * 1000 + 500) }
        b.advance()
        #expect(b.guards.contains { $0.isOut } && GuardWords.after(b) == "Your guard came out: \(GuardWords.who(r.guards, r.base)!). Nobody was beaten.")
        // Nobody who strikes by hand comes out for a flyer
        var air = Battle(Setup(base: r.base, army: Army([.owl: 1]), ranks: r.ranks, helpLevel: 1, guards: [Post(.spear, rank: 1, count: 3, from: 1), Post(.gunner, rank: 1, count: 2, from: 1)]))
        for y in air.grid.squares where air.fighters.isEmpty { air.give(.land(.owl), x: 16_500, y: y * 1000 + 500) }
        air.advance()
        #expect(GuardWords.after(air)?.contains("came out: 2 troops") == true)
        #expect(GuardWords.after(Battle(Setup(base: r.base, army: army, ranks: r.ranks, helpLevel: 1))) == nil)
    }
    @Test func healingAndComingHomeAreSeen() {
        let r = Demo.guarded(), b = Battle(Setup(base: r.base, army: Army([.spear: 1]), ranks: r.ranks, helpLevel: 1, guards: r.guards))
        let blasts = Blasts { _ in (SKTexture(), .zero, .zero) }
        blasts.happen([.guardHeal(0), .guardHeal(0), .guardHome(1)], b, isCalm: false)
        #expect(blasts.effects.map(\.what) == [.healed, .home])
        for e in blasts.effects { for isCalm in [true, false] { #expect(!Blasts.bits(e, age: 3, isCalm: isCalm).isEmpty) } }
    }
}
