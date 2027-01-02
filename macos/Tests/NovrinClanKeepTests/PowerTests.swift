import Foundation
@testable import KeepCore
import SpriteKit
import Testing
@testable import NovrinClanKeep

@MainActor struct PowerTests {
    /// Somebody who stands there and does not fall.
    private func one(_ t: Troop, _ x: Int, _ y: Int) -> Battle.Fighter { Battle.Fighter(troop: t, rank: 5, most: 900_000, x: x, y: y, health: 800_000, lookX: x, lookY: y, offX: 0, offY: 0) }
    private func battle() -> Battle {
        var b = Battle(Setup(base: Demo.realm(6).base, army: Army(), ranks: Array(repeating: 5, count: Troop.allCases.count), helpLevel: 1))
        // Beside a wall, so that the Rogue finds one
        let w = b.pieces.first { $0.kind == .wall }!.at, x = w.x * 1000 - 500, y = w.y * 1000 + 500
        b.guards = [one(.spear, x + 900, y), one(.spear, x, y + 900)]
        b.fighters = [one(.spear, x + 500, y + 300), one(.spear, x - 400, y)]; b.hunted = [0, 0]
        return b
    }
    /// At home and on a raid: something is seen from the first moment on, as long as the power lasts, and nothing afterwards.
    @Test(arguments: Troop.heroes) func everyPowerIsSeenAndGone(_ t: Troop) {
        for isGuard in [false, true] {
            let field = FieldScene()
            field.isCalm = { false }
            var b = battle()
            var me = one(t, b.fighters[1].x, b.fighters[1].y)
            // No second time by itself
            me.used = 9
            if isGuard { b.guards.append(me); b.guards[2].target = 0 } else { b.fighters.append(me); b.hunted.append(0) }
            field.begin(b, isFoe: isGuard)
            field.draw(b, before: [], part: 0.5)
            #expect(field.blasts.ofPowers == 0)
            b.events = []
            b.start(2, isGuard: isGuard)
            field.happen(b.events, b)
            let lasts = max(Double(b.spells.first.map { $0.end - $0.start } ?? 0), field.blasts.casts.first?.lasts ?? 0)
            #expect(lasts >= 30, "\(t) \(isGuard)")
            for step in 1...Int(lasts) + 2 {
                b.advance()
                field.happen(b.events, b)
                field.draw(b, before: [], part: 0)
                if Double(step) < lasts - 2 { #expect(field.blasts.ofPowers > 0, "\(t) \(isGuard) \(step)") }
                #expect(field.blasts.shown <= Blasts.most)
            }
            #expect(field.blasts.ofPowers == 0 && field.blasts.casts.isEmpty, "\(t) \(isGuard)")
        }
    }
    /// With Reduce Motion everything keeps its place, size and angle; it only comes and goes.
    @Test(arguments: Troop.heroes) func calmPowersStandStill(_ t: Troop) {
        let near = [Powers.Place(x: 11, y: 10), .init(x: 9, y: 11, isHigh: true)]
        for isGuard in [false, true] { for lasts in [34.0, 200] {
            let c = Powers.Cast(troop: t, isGuard: isGuard, at: .init(x: 10, y: 10), friends: near, foes: near, born: 7, lasts: lasts)
            func still(_ age: Double) -> Set<String> { Set(Powers.bits(c, age: age, isCalm: true).map { "\($0.name) \($0.at) \($0.size) \($0.wide) \($0.turn)" }) }
            let all = stride(from: 0, to: lasts, by: 1).map(still)
            #expect(all.reduce(into: Set<String>()) { $0.formUnion($1) }.count == all.map(\.count).max() && !all[10].isEmpty, "\(t)")
        } }
    }
    @Test func everyPictureIsThere() { for n in Powers.names { #expect(Powers.picture(n, scale: 1) != nil, "\(n)") } }
    /// A node that showed something small before shows the next picture as large as it should be.
    @Test func sizeDoesNotDependOnWhatWasThereBefore() {
        let field = FieldScene()
        field.isCalm = { true }
        var b = battle()
        b.guards.append(one(.knight, b.fighters[1].x, b.fighters[1].y))
        field.begin(b, isFoe: true)
        b.start(2, isGuard: true)
        func sizes() -> [CGSize] { field.blasts.layer.children.filter { !$0.isHidden }.map { ($0 as! SKSpriteNode).size } }
        for _ in 0..<20 { b.advance() }
        field.draw(b, before: [], part: 0)
        let first = sizes()
        field.draw(b, before: [], part: 0)
        #expect(!first.isEmpty && zip(first, sizes()).allSatisfy { abs($0.width - $1.width) < 0.01 && abs($0.height - $1.height) < 0.01 })
    }
}
