import AppKit
import Foundation
@testable import KeepCore
import KeepView
import SpriteKit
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
        let zoom = v.field.zoom
        for n in [1, 2, 3, 0] {
            l.turn = Turn(n); v.show(l)
            let g = v.ground(NSPoint(x: v.bounds.midX, y: v.bounds.midY))
            #expect(abs(g.0 - 9) < 0.01 && abs(g.1 - 21) < 0.01)
            #expect(v.field.zoom == zoom)
        }
    }
    /// In the window the old turn stays until ground, paths and water of the new one are there; then all change at once, and nothing is drawn on the main thread.
    @MainActor @Test func comesAtOnce() async {
        var (v, l) = Self.view(Turn(), Demo.city().base)
        func wait(_ isDone: () -> Bool) async { let end = Date().addingTimeInterval(60); while !isDone(), Date() < end { try? await Task.sleep(for: .milliseconds(10)) } }
        await wait { v.field.isGrounded }
        v.field.isPatient = true
        let here = v.field.drawn.here, paths = v.field.pathsDrawn.here
        l.turn = Turn(1); v.show(l)
        #expect(v.field.look.turn == Turn() && v.field.isGrounded)
        // Another wish before the first came: only the last is shown
        l.turn = Turn(2); v.show(l)
        var seen: [Turn] = []
        await wait { if seen.last != v.field.look.turn { seen.append(v.field.look.turn) }; return v.field.look.turn == Turn(2) }
        #expect(seen == [Turn(), Turn(2)] && v.field.isGrounded)
        #expect(v.field.drawn.here == here && v.field.pathsDrawn.here == paths)
    }
    /// The ground of another turn never lies there.
    @MainActor @Test func groundOfTheTurn() async {
        let g = Grounds(draw: { _ in .missing })
        let a = Grounds.Key(.vale, sharpness: 1, isNight: false), b = Grounds.Key(.vale, turn: Turn(1), sharpness: 1, isNight: false)
        _ = g.show(a)
        let end = Date().addingTimeInterval(90)
        while g.kept.isEmpty, Date() < end { try? await Task.sleep(for: .milliseconds(5)) }
        #expect(g.show(a) != nil && g.show(b) == nil)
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

    // MARK: Through the mouse

    private final class Place {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clan-keep-turn-\(UUID().uuidString)")
        @MainActor func model(_ t: Turn? = nil) -> AppModel {
            let m = AppModel(folder: folder, isReal: false) { 1_000_000 }
            m.hidesWelcome = true
            m.field.frame = NSRect(x: 0, y: 0, width: 1000, height: 640)
            if let t { m.turnView(t.n) }
            return m
        }
        deinit { try? FileManager.default.removeItem(at: folder) }
    }
    /// Where a place of the land is seen, reckoned here without the app's own way: a quarter brings (x, y) to (32 - y, x).
    private func seen(_ v: FieldView, _ t: Turn, _ x: Double, _ y: Double) -> NSPoint {
        let q = (0..<t.n).reduce((x, y)) { p, _ in (32 - p.1, p.0) }, s = Iso.point(q.0, q.1)
        return NSPoint(x: v.bounds.midX + (s.x - v.field.middle.x) * v.field.zoom, y: v.bounds.midY + (s.y - v.field.middle.y) * v.field.zoom)
    }
    private func mouse(_ v: FieldView, _ type: NSEvent.EventType, _ p: NSPoint) {
        let e = NSEvent.mouseEvent(with: type, location: v.convert(p, to: nil), modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
        switch type { case .leftMouseDown: v.mouseDown(with: e); case .leftMouseDragged: v.mouseDragged(with: e); default: v.mouseUp(with: e) }
    }
    private func click(_ v: FieldView, _ p: NSPoint) { mouse(v, .leftMouseDown, p); mouse(v, .leftMouseUp, p) }

    @Test(arguments: all) func aWallLiesUnderThePointer(_ t: Turn) {
        let p = Place(), m = p.model(t), v = m.field
        m.set(Demo.realm(4, isFull: true))
        let b = m.realm.base, row = b.land.first { y in (4..<9).allSatisfy { x in b.isLand(Spot(x, y)) && !b.walls.contains(Spot(x, y)) && b.ground[Spot(x, y)] == nil && b.building(at: Spot(x, y)) == nil } }!
        m.choose(.wall)
        mouse(v, .leftMouseDown, seen(v, t, 4.5, Double(row) + 0.5))
        for i in 1...40 { mouse(v, .leftMouseDragged, seen(v, t, 4.5 + Double(i) / 10, Double(row) + 0.5)) }
        mouse(v, .leftMouseUp, seen(v, t, 8.5, Double(row) + 0.5))
        #expect(Set(m.realm.base.walls).subtracting(b.walls) == Set((4..<9).map { Spot($0, row) }))
    }
    @Test(arguments: all) func aClickPicksEachBuilding(_ t: Turn) {
        let p = Place(), m = p.model(t), v = m.field
        m.set(Demo.realm(2))
        #expect(m.realm.base.buildings.count > 5)
        for b in m.realm.base.buildings {
            m.pick(nil)
            click(v, seen(v, t, Double(b.at.x) + Double(b.kind.size) / 2, Double(b.at.y) + Double(b.kind.size) / 2))
            #expect(m.picked == .building(b.id))
        }
    }
    /// A little further from the village: the Captain's places are on the very line within which nobody may land.
    private static func outward(_ n: Int) -> Double { let v = Double(n) / 1000; return v + (v - 16) * 0.03 }
    @Test(arguments: all) func troopsLandWhereClicked(_ t: Turn) throws {
        let p = Place(), m = p.model(t), v = m.field
        m.set(Demo.realm(4, army: 1))
        m.scout(.village(3))
        #expect(v.field.look.turn == t && m.fight != nil)
        for side in [0, 4, 8, 12] {
            let fight = try #require(m.fight), c = try #require(Captain.spot(fight.battle.setup.base, side)), x = Self.outward(c.0), y = Self.outward(c.1), before = fight.battle.fighters.count
            click(v, seen(v, t, x, y))
            #expect(m.fight!.battle.fighters.count == before + 1)
            let f = try #require(m.fight!.battle.fighters.last)
            #expect(abs(Double(f.x) / 1000 - x) < 0.02 && abs(Double(f.y) / 1000 - y) < 0.02)
        }
    }
    @Test func theTurnIsThereAfterARestart() throws {
        let p = Place(), m = p.model()
        m.settings.speed = 2
        m.turnView(-1)
        #expect(p.model().turn == Turn(3))
        // As the file was before there were turns
        let files = try FileManager.default.subpathsOfDirectory(atPath: p.folder.path).filter { $0.contains("settings") }.map { p.folder.appendingPathComponent($0) }
        #expect(!files.isEmpty)
        for f in files {
            let old = try String(contentsOf: f, encoding: .utf8), new = old.replacingOccurrences(of: #""turn"\s*:\s*3\s*,|,\s*"turn"\s*:\s*3"#, with: "", options: .regularExpression)
            try new.write(to: f, atomically: true, encoding: .utf8)
        }
        let again = p.model()
        #expect(again.turn == Turn() && again.settings.speed == 2)
    }
    @Test(arguments: all) func tabFollowsTheScreen(_ t: Turn) {
        let p = Place(), m = p.model(t), v = m.field
        m.set(Demo.realm(4))
        // The top corner of each building on the screen
        func top(_ b: Building) -> NSPoint { let s = Double(b.kind.size), x = Double(b.at.x), y = Double(b.at.y); return [(x, y), (x + s, y), (x, y + s), (x + s, y + s)].map { seen(v, t, $0.0, $0.1) }.max { $0.y < $1.y }! }
        var tops: [NSPoint] = [], ids = Set<Int>()
        for _ in m.realm.base.buildings {
            #expect(v.onKey?(.tab(1)) == true)
            if let c = m.cursor, let b = m.realm.base.buildings.first(where: { $0.at == c }) { tops.append(top(b)); ids.insert(b.id) }
        }
        #expect(ids.count == m.realm.base.buildings.count)
        for (a, b) in zip(tops, tops.dropFirst()) { #expect(a.y > b.y + 0.01 || abs(a.y - b.y) <= 0.01 && a.x < b.x) }
    }

    // MARK: Directions

    /// How somebody looks who moves into a corner of the screen.
    private struct Corner: Hashable { let isRight: Bool, isUp: Bool }
    private struct Looks: Hashable { let isAway: Bool, isMirrored: Bool }
    private static let usual = [Corner(isRight: true, isUp: false): Looks(isAway: false, isMirrored: false), Corner(isRight: false, isUp: false): Looks(isAway: false, isMirrored: true),
                                Corner(isRight: true, isUp: true): Looks(isAway: true, isMirrored: false), Corner(isRight: false, isUp: true): Looks(isAway: true, isMirrored: true)]

    @Test(arguments: all) func villagersAndVehiclesFaceTheirWay(_ t: Turn) {
        var b = Base()
        b.buildings = [Building(id: 1, .keep, 1, at: Spot(14, 14)), Building(id: 2, .depot, 3, at: Spot(20, 20)), Building(id: 3, .depot, 3, at: Spot(20, 4))]
        for y in 23..<b.land.upperBound { b.ground[Spot(21, y)] = .road }
        for x in 23..<b.land.upperBound { b.ground[Spot(x, 5)] = .road }
        var names: [ObjectIdentifier: String] = [:], last: [ObjectIdentifier: CGPoint] = [:], folk: [Corner: Set<Looks>] = [:], carts: [Corner: Set<Looks>] = [:]
        let c = Crowd(has: { _ in true }) { names[ObjectIdentifier($0)] = $1 }
        c.turn = t
        c.show(b, people: 40, busy: [2, 3], isNew: false)
        #expect(c.count.rides == 2)
        for _ in 0..<4000 {
            c.move(1 / 20)
            for case let n as SKSpriteNode in c.layer.children {
                let id = ObjectIdentifier(n), old = last[id]
                last[id] = n.isHidden ? nil : n.position
                // Straight along one side of the squares; who goes round a corner in this moment does not count
                guard !n.isHidden, let old, let name = names[id] else { continue }
                let dx = n.position.x - old.x, dy = n.position.y - old.y
                guard abs(dx) > 0.2, abs(dx) < 20, abs(abs(dx) - 2 * abs(dy)) < 0.01 * abs(dx) else { continue }
                let corner = Corner(isRight: dx > 0, isUp: dy > 0), looks = Looks(isAway: name.contains("-back"), isMirrored: n.xScale < 0)
                if name.hasPrefix("folk") { folk[corner, default: []].insert(looks) } else if name.hasPrefix("cart") || name.hasPrefix("wagon") || name.hasPrefix("lorry") { carts[corner, default: []].insert(looks) }
            }
        }
        #expect(folk == Self.usual.mapValues { [$0] })
        #expect(carts == Self.usual.mapValues { [$0] })
    }
    @Test func troopsFaceTheirWay() throws {
        let p = Place(), m = p.model(), v = m.field
        m.set(Demo.realm(4, army: 1))
        m.practise()
        let c = try #require(Captain.spot(m.fight!.battle.setup.base, 4))
        m.choose(.troop(try #require(Troop.allCases.first { Art.troops.contains($0) && !$0.flies && m.fight!.battle.left[$0] > 0 })))
        m.order(Double(c.0) / 1000, Double(c.1) / 1000)
        var b = m.fight!.battle
        #expect(b.fighters.count == 1)
        // The screen direction of each way without a turn, then the same ways over the land at every turn
        var usual: [Corner: (SKTexture, Bool)] = [:]
        for t in Self.all {
            m.turnView(t.n - m.turn.n)
            for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                b.fighters[0].x = 16_000; b.fighters[0].y = 16_000; b.fighters[0].lookX = 16_000 + dx * 1000; b.fighters[0].lookY = 16_000 + dy * 1000; b.fighters[0].isMoving = true
                v.field.end(); v.field.begin(b, isFoe: false)
                let old = Set(Self.sprites(v.field).map(ObjectIdentifier.init))
                v.field.draw(b, before: [CGPoint(x: 16, y: 16)], part: 1)
                let n = try #require(Self.sprites(v.field).first { !old.contains(ObjectIdentifier($0)) && $0.texture != nil })
                let from = seen(v, t, 16, 16), to = seen(v, t, 16 + Double(dx), 16 + Double(dy)), corner = Corner(isRight: to.x > from.x, isUp: to.y > from.y), texture = try #require(n.texture)
                if t == Turn() { usual[corner] = (texture, n.xScale < 0); #expect((n.xScale < 0) != corner.isRight) }
                let u = try #require(usual[corner])
                #expect(u.0 === texture && u.1 == (n.xScale < 0))
            }
        }
        #expect(usual.count == 4)
        #expect(Set(usual.filter(\.key.isUp).map { ObjectIdentifier($0.value.0) }).isDisjoint(with: usual.filter { !$0.key.isUp }.map { ObjectIdentifier($0.value.0) }))
    }
    private static func sprites(_ n: SKNode) -> [SKSpriteNode] { n.children.flatMap { ($0 as? SKSpriteNode).map { [$0] } ?? [] + sprites($0) } }

    // MARK: The fade

    private static func bytes(_ t: SKTexture?) -> Data? { t?.cgImage().dataProvider?.data as Data? }
    /// The window is never shown, so there are no frames either.
    @Test func theOldTurnFades() async throws {
        let (v, look) = Self.view(Turn(), Demo.realm(2).base), w = NSWindow(contentRect: v.frame, styleMask: [.borderless], backing: .buffered, defer: true)
        w.isReleasedWhenClosed = false
        v.field.isCalm = { false }
        w.contentView?.addSubview(v)
        v.isPaused = true
        let ready = Date().addingTimeInterval(90)
        while v.field.laid == nil, Date() < ready { try? await Task.sleep(for: .milliseconds(10)) }
        #expect(!w.isVisible && v.field.laid != nil)
        let old = try #require(Self.bytes(v.texture(from: v.field)))
        var l = look; l.turn = Turn(1); v.show(l)
        let cover = try #require(v.field.old as? SKSpriteNode)
        #expect(v.field.isCovered && v.field.look.turn == Turn(1) && Self.bytes(cover.texture) == old)
        let end = Date().addingTimeInterval(5)
        while v.field.isCovered, Date() < end { try? await Task.sleep(for: .milliseconds(20)) }
        #expect(!v.field.isCovered)
        #expect(Self.bytes(v.texture(from: v.field)) != old)
        // The ground of the new turn must lie there, or there is nothing that could fade
        let laid = Date().addingTimeInterval(90)
        while v.field.laid == nil, Date() < laid { try? await Task.sleep(for: .milliseconds(10)) }
        #expect(v.field.laid != nil)
        v.field.isCalm = { true }
        l.turn = Turn(2); v.show(l)
        #expect(v.field.look.turn == Turn(2) && !v.field.isCovered && v.field.old === cover)
    }
    /// The paths of a turn are drawn once, also when the picture of the old turn is laid over the field first.
    @Test func aTurnDrawsItsPathsOnce() async throws {
        var (v, l) = Self.view(Turn(), Demo.realm(4).base)
        let w = NSWindow(contentRect: v.frame, styleMask: [.borderless], backing: .buffered, defer: true)
        w.isReleasedWhenClosed = false; w.contentView?.addSubview(v)
        func wait(_ isDone: () -> Bool) async { let end = Date().addingTimeInterval(90); while !isDone(), Date() < end { try? await Task.sleep(for: .milliseconds(10)) } }
        await wait { v.field.isGrounded && v.field.isFinished }
        v.field.isCalm = { false }; v.field.isPatient = true
        for n in 1...3 {
            let before = v.field.pathsDrawn
            l.turn = Turn(n); v.show(l)
            await wait { v.field.look.turn == Turn(n) }
            #expect(v.field.isCovered, "the old turn lies over it and goes")
            await wait { !v.field.isCovered && v.field.isFinished }
            #expect(v.field.pathsDrawn.beside == before.beside + 1 && v.field.pathsDrawn.here == before.here)
        }
    }
    /// A wall that is laid while its picture is drawn for a turn gets that picture.
    @Test func whatIsLaidMeanwhileIsSeen() async throws {
        var (v, l) = Self.view(Turn(), Demo.realm(4).base)
        func wait(_ isDone: () -> Bool) async { let end = Date().addingTimeInterval(90); while !isDone(), Date() < end { try? await Task.sleep(for: .milliseconds(10)) } }
        await wait { v.field.isGrounded && v.field.isFinished }
        v.field.isPatient = true
        // One wall alone looks the same from every side
        let all = l.base.buildings.map(\.at), free = try #require((2..<30).lazy.flatMap { x in (2..<30).map { Spot(x, $0) } }.first { s in !all.contains { abs($0.x - s.x) < 5 && abs($0.y - s.y) < 5 } && l.base.ground[s] == nil && !l.base.walls.contains { abs($0.x - s.x) < 2 && abs($0.y - s.y) < 2 } })
        l.base.walls.insert(free); l.turn = Turn(1)
        #expect(!v.field.canTurn(l, sharpness: v.field.sharpness))
        l.turn = Turn(); v.field.show(l, sharpness: v.field.sharpness)
        l.turn = Turn(1)
        await wait { v.field.canTurn(l, sharpness: v.field.sharpness) && v.field.isFinished }
        #expect(v.field.wallWidths.count == l.base.walls.count && v.field.wallWidths.allSatisfy { $0 > 10 }, "none is an empty place")
    }
}
