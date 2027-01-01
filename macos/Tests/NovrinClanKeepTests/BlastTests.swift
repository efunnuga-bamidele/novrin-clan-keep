import Foundation
@testable import KeepCore
import SpriteKit
import Testing
@testable import NovrinClanKeep

@MainActor struct BlastTests {
    /// A great battle on a field, step by step, without a window.
    private func fight(_ field: FieldScene, on base: Base? = nil, until isEnough: (Battle) -> Bool = { _ in false }) -> Battle {
        let r = Demo.modern()
        var army = Army()
        for t in Troop.allCases { army[t] = 30 }
        var b = Battle(Setup(base: base ?? r.base, army: army, ranks: Array(repeating: 8, count: Troop.allCases.count), helpLevel: 8)), c = Captain(.init(side: 2, width: 5), army: army, on: b)
        field.isCalm = { false }
        field.begin(b, isFoe: false)
        while !b.isOver, !isEnough(b) { c.lead(&b); b.advance(); field.happen(b.events, b); field.draw(b, before: [], part: 0.5) }
        return b
    }
    @Test func picturesAreRendered() { for n in ["puff0", "puff1", "flash", "spark", "muzzle", "stone", "block", "coin", "ring"] { #expect(Art.picture("fx.\(n)", scale: 1, isNight: false) != nil, "\(n)") } }
    @Test func nothingStaysAfterABattle() {
        let field = FieldScene()
        var most = 0, whats: [Blasts.What] = []
        let own = Demo.modern().base
        // That village has no rockets
        var armed = own
        armed.buildings = own.buildings.map { $0.kind == .thrower ? Building(id: $0.id, .rockets, 1, at: $0.at) : $0 }
        for base in [own, armed] {
            let b = fight(field, on: base) { _ in most = max(most, field.blasts.shown); whats += field.blasts.effects.map(\.what).filter { !whats.contains($0) }; return false }
            #expect(b.isOver && field.blasts.effects.isEmpty && field.blasts.layer.children.isEmpty)
        }
        #expect( most > 20 && most <= Blasts.most)
        for k in [Battle.Shot.Kind.boulder, .shell, .rocket, .storm, .lance] { #expect(whats.contains(.blast(k)), "\(k)") }
        #expect(whats.contains(.muzzle) && whats.contains(.bolt) && whats.contains(.hit))
    }
    /// Real time that passes changes nothing; only a step does.
    @Test func aPausedBattleStandsStill() {
        let field = FieldScene(), b = fight(field) { _ in field.blasts.shown > 20 }
        func seen() -> [String] { field.blasts.layer.children.filter { !$0.isHidden }.map { "\($0.position) \($0.alpha) \($0.xScale) \($0.zRotation) \($0.hasActions())" } }
        field.draw(b, before: [], part: 0.5)
        let before = seen()
        for t in 1...5 { field.update(Double(t)) }
        field.draw(b, before: [], part: 0.5)
        #expect(before.count > 20 && seen() == before && !before.contains { $0.hasSuffix("true") })
        field.draw(b, before: [], part: 0.9)
        #expect(seen() != before)
    }
    @Test func theCapHolds() {
        let field = FieldScene(), b = fight(field) { $0.step >= 1 }
        for _ in 0..<40 { field.blasts.happen((0..<20).map { .burst(.boulder, x: $0 * 1500, y: 9000) }, b, isCalm: false) }
        field.draw(b, before: [], part: 1)
        #expect(field.blasts.shown == Blasts.most && field.blasts.layer.children.count == Blasts.most && field.blasts.effects.count <= Blasts.mostEffects)
        // No more than three full flashes a second in one place
        #expect(field.blasts.effects.count { $0.flashes && $0.x < 1 } <= 3)
    }
    @Test func calmMeansStill() {
        let e = Blasts.Effect(what: .blast(.boulder), x: 5, y: 5, z: 0, toX: 5, toY: 5, toZ: 0, born: 0, lasts: 30, flashes: true)
        let a = Blasts.bits(e, age: 1, isCalm: true), b = Blasts.bits(e, age: 4, isCalm: true)
        #expect(a.count == 2 && a.map(\.at) == b.map(\.at) && a.map(\.size) == b.map(\.size) && Blasts.bits(e, age: 10, isCalm: true).count == 1)
    }
}
