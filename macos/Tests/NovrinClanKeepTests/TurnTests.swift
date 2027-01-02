import AppKit
import Foundation
import KeepCore
import KeepView
import Testing
@testable import NovrinClanKeep

@MainActor struct TurnTests {
    nonisolated static let all = (0..<4).map { Turn($0) }

    @Test(arguments: all) func thereAndBack(_ t: Turn) {
        #expect(t.adding(1).adding(1).adding(1).adding(1) == t && t.adding(-1).adding(1) == t && t.back.back == t)
        for (x, y) in [(0.0, 0.0), (16, 16), (31.5, 2.25), (-8, 40)] {
            let p = t.point(x, y), q = t.back.point(p.0, p.1), r = Turn(1).point(p.0, p.1), s = t.adding(1).point(x, y)
            #expect(q == (x, y) && r == s)
        }
        // Also on land that grew
        for size in 1...4 { for s in [Spot(3, 7), Spot(-8, 30), Spot(36, 12)] {
            let c = t.spot(s, size: size), a = t.point(Double(s.x), Double(s.y)), b = t.point(Double(s.x + size), Double(s.y + size))
            #expect(t.back.spot(c, size: size) == s)
            #expect(Double(c.x) == min(a.0, b.0) && Double(c.y) == min(a.1, b.1))
        } }
    }
    @Test(arguments: all) func neighbours(_ t: Turn) {
        for m in 0..<16 {
            #expect(t.back.four(t.four(m)) == m)
            let on = Set((0..<4).filter { m & 1 << $0 != 0 }.map { Spot(10 + Turn.beside[$0].0, 12 + Turn.beside[$0].1) }), seen = Set(on.map { t.spot($0) })
            #expect(FieldScene.mask(t.spot(Spot(10, 12)), seen.contains) == t.four(FieldScene.mask(Spot(10, 12), on.contains)))
        }
        for m in 0..<256 {
            let on = Set((0..<8).filter { m & 1 << $0 != 0 }.map { Spot(10 + Turn.around[$0].0, 12 + Turn.around[$0].1) }), seen = Set(on.map { t.spot($0) })
            #expect(t.back.eight(t.eight(m)) == m && Waterways.mask(t.spot(Spot(10, 12)), seen.contains) == t.eight(m))
        }
    }
    @Test func directions() {
        #expect(Turn(1).direction(1, 0) == (0, 1) && Turn(2).direction(1, 0) == (-1, 0) && Turn(3).direction(1, 0) == (0, -1))
        #expect(Turn(1).swaps && !Turn(2).swaps)
    }
    /// Older files have no turn, and a wrong one is none.
    @Test func setting() throws {
        var s = Settings(); s.turn = 3
        #expect(try JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(s)).turn == 3)
        #expect(try JSONDecoder().decode(Settings.self, from: Data(#"{"speed":2}"#.utf8)) == { var u = Settings(); u.speed = 2; return u }())
        #expect(try JSONDecoder().decode(Settings.self, from: Data(#"{"turn":9}"#.utf8)).turn == nil)
    }

    @MainActor private static func view(_ t: Turn, _ b: Base) -> (FieldView, FieldLook) {
        let v = FieldView(frame: NSRect(x: 0, y: 0, width: 1000, height: 640))
        var l = FieldLook(); l.base = b; l.turn = t
        v.show(l)
        return (v, l)
    }
    @MainActor @Test(arguments: all) func clicksAndOrder(_ t: Turn) throws {
        let base = Demo.modern().base, (v, _) = Self.view(t, base)
        for b in base.buildings {
            let n = Double(b.kind.size) / 2, p = v.viewPoint(Double(b.at.x) + n, Double(b.at.y) + n), g = v.ground(p)
            #expect(base.building(at: Spot(Int(g.0.rounded(.down)), Int(g.1.rounded(.down))))?.id == b.id)
        }
        // Whoever stands behind another is drawn before it
        for a in base.buildings { for b in base.buildings where a.id != b.id {
            let p = t.spot(a.at, size: a.kind.size), q = t.spot(b.at, size: b.kind.size)
            if p.x + a.kind.size <= q.x, p.y + a.kind.size <= q.y { #expect(FieldScene.z(a.kind, p) < FieldScene.z(b.kind, q)) }
        } }
    }
    @MainActor @Test func middleStays() {
        let base = Demo.modern().base
        var (v, l) = Self.view(Turn(), base)
        v.zoom(by: 2); v.look(at: 9, 21)
        for n in [1, 2, 3, 0] {
            l.turn = Turn(n); v.show(l)
            let g = v.ground(NSPoint(x: v.bounds.midX, y: v.bounds.midY))
            #expect(abs(g.0 - 9) < 0.01 && abs(g.1 - 21) < 0.01)
        }
    }
    @MainActor @Test func gesture() {
        let v = FieldView(frame: NSRect(x: 0, y: 0, width: 400, height: 300))
        var turns: [Int] = []
        v.onTurn = { turns.append($0) }
        v.twist(6, isNew: true); v.twist(6, isNew: false)
        #expect(turns.isEmpty)
        v.twist(20, isNew: false); v.twist(60, isNew: false); v.twist(-30, isNew: true)
        #expect(turns == [-1, 1])
    }
}
