import AppKit
import KeepCore
@testable import NovrinClanKeep
import SpriteKit
import Testing

/// What is drawn on the main thread, and where vehicles are seen.
@MainActor struct SmoothTests {
    private func wait(_ done: () -> Bool) async throws {
        for _ in 0..<12000 where !done() { try await Task.sleep(for: .milliseconds(5)) }
        #expect(done())
    }
    private func city() -> FieldLook { var l = FieldLook(); l.base = Demo.city().base; l.roads = 2; return l }
    private func sprites(_ n: SKNode) -> [SKSpriteNode] { n.children.flatMap { ((($0 as? SKSpriteNode).map { [$0] }) ?? []) + sprites($0) } }
    private func scene() -> FieldScene { FieldScene(grounds: Grounds { _ in .draw(CGRect(x: -2, y: -2, width: 4, height: 4), scale: 1, isNight: false) { _ in } }) }

    @Test func aZoomStepDrawsNothingOnTheMainThread() async throws {
        let f = scene(), l = city()
        f.show(l, sharpness: 1)
        #expect(f.drawn.here > 100 && f.isFinished, "without patience it is finished at once")
        let first = f.drawn.here, old = f.houseTextures
        f.isPatient = true
        f.show(l, sharpness: 1.4)
        #expect(f.drawn.here == first && f.houseTextures == old, "the old ones are shown meanwhile")
        // Two steps quickly one after the other: only the last may come
        f.show(l, sharpness: 2)
        try await wait { f.isFinished }
        let new = f.houseTextures
        #expect(f.drawn.here == first && f.drawn.beside > 100 && Set(new.map(ObjectIdentifier.init)).isDisjoint(with: old.map(ObjectIdentifier.init)))
        #expect(zip(new, old).allSatisfy { abs($0.size().width - 2 * $1.size().width) <= 2 }, "as sharp as the last step asks")
        // The light takes the same way
        var night = l; night.isLight = false
        f.show(night, sharpness: 2)
        try await wait { f.isFinished }
        #expect(f.drawn.here == first && f.pathsDrawn.here == 1)
        let whole = scene(); whole.show(night, sharpness: 2)
        try await wait { f.isGrounded && whole.isGrounded }
        #expect(sprites(f).count == sprites(whole).count && zip(f.houseTextures, whole.houseTextures).allSatisfy { $0.size() == $1.size() })
    }
    @Test func tilesAreNoFinerThanTheBuildings() {
        let f = scene(); var l = FieldLook(); l.base.ground[Spot(5, 5)] = .water
        f.show(l, sharpness: 6)
        #expect(sprites(f).contains { $0.size == CGSize(width: 66, height: 34) && $0.texture?.size().width == 66 * 3 })
    }
    @Test func aStreetPastOneHouseLeavesThePathsAlone() async throws {
        let f = scene(); var l = FieldLook()
        l.base.buildings = [Building(id: 1, .keep, 1, at: Spot(14, 14)), Building(id: 2, .house, 1, at: Spot(20, 20)), Building(id: 3, .house, 1, at: Spot(26, 20))]
        f.show(l, sharpness: 1)
        #expect(f.pathsDrawn.here == 1)
        l.base.ground[Spot(20, 19)] = .road; f.show(l, sharpness: 1)
        #expect(f.pathsDrawn.here == 1, "one house on a street: every path stays")
        for x in 21...26 { l.base.ground[Spot(x, 19)] = .road }
        f.isPatient = true
        let old = f.paths
        f.show(l, sharpness: 1)
        #expect(f.pathsDrawn.here == 1 && f.paths === old, "the old ones are shown meanwhile")
        try await wait { f.isFinished }
        #expect(f.pathsDrawn.here == 1 && f.pathsDrawn.beside == 1 && f.paths !== old)
    }

    /// One building at the edge of the land or within it, with its way to the edge.
    private func trade(_ k: Kind, at: Spot, _ ground: Ground, bridge: Spot? = nil) -> (Crowd, Base) {
        var b = Base()
        b.buildings = [Building(id: 2, k, 3, at: at)]
        if k != .airfield { for y in (at.y + k.size)..<b.land.upperBound { b.ground[Spot(at.x, y)] = ground } }
        if let bridge { b.ground[bridge] = .bridge }
        let c = Crowd(has: { _ in true }) { _, _ in }
        c.show(b, people: 0, busy: [2], isNew: false)
        return (c, b)
    }
    @Test func anAircraftIsAboveItsAirfield() {
        let (c, b) = trade(.airfield, at: Spot(14, 14), .road), house = FieldScene.z(.airfield, b.buildings[0].at)
        var seen = 0
        for _ in 0..<2000 { c.move(1 / 30); let t = c.traffic[0]; if !t.nodes[0].isHidden { seen += 1; #expect(t.nodes[0].zPosition > house) } }
        #expect(seen > 100)
    }
    @Test func aBoatIsInFrontOfWhatIsBehindItAndBelowBridges() {
        let under = Spot(12, 22), (c, b) = trade(.harbour, at: Spot(12, 12), .water, bridge: Spot(12, 22)), house = FieldScene.z(.harbour, b.buildings[0].at)
        var below = 0, free = 0
        for _ in 0..<3000 {
            c.move(1 / 30)
            let t = c.traffic[0], n = t.nodes[0], y = Double(12 + Kind.harbour.size) + 0.5 + t.gone
            guard !n.isHidden, t.gone > 0, t.gone < t.edge else { continue }
            if abs(y - Double(under.y) - 0.5) < 1.5 { below += 1; #expect(n.zPosition < FieldScene.bridge(under)) } else { free += 1; #expect(n.zPosition > house - 10 * Double(Kind.harbour.size)) }
            if t.gone > 4 { #expect(n.zPosition > house, "it has left the harbour behind") }
        }
        #expect(below > 10 && free > 50)
    }
    @Test func nothingIsAtFullStrengthPastTheEdge() {
        for (k, g) in [(Kind.depot, Ground.road), (.station, .rail), (.harbour, .water), (.airfield, .road)] {
            let (c, b) = trade(k, at: Spot(14, 14), g)
            var past = 0, full = 0
            for _ in 0..<4000 {
                c.move(1 / 30)
                for n in c.traffic[0].nodes where !n.isHidden {
                    let p = Iso.ground(n.position)
                    if n.alpha == 1 { full += 1 }
                    if k == .airfield {
                        if c.traffic[0].gone > c.traffic[0].edge + 0.01 { past += 1; #expect(n.alpha < 1) }
                    } else if p.y >= Double(b.land.upperBound) + 0.01 { past += 1; #expect(n.alpha == 0, "\(k)") }
                }
            }
            #expect(past > 0 && full > 0)
        }
    }
    @Test func waggonsGoHomeWithTheirTrain() {
        let (c, _) = trade(.station, at: Spot(14, 14), .rail)
        var hasLeft = false, waits = 0
        for _ in 0..<12000 {
            c.move(1 / 30)
            let t = c.traffic[0]
            #expect(t.vehicle == .train && t.nodes.count == 4)
            if t.gone > 6 { hasLeft = true }
            if hasLeft, t.waitsAtHome { waits += 1; let out = t.nodes.dropFirst().filter { !$0.isHidden }.count; #expect(out == 0) }
        }
        #expect(waits > 30)
    }
    @Test func groundIsTornUpUnderMovingVehicles() {
        for (k, g) in [(Kind.depot, Ground.road), (.station, .rail), (.harbour, .water)] {
            for after in [1, 60, 150, 400, 900] {
                let (c, start) = trade(k, at: Spot(14, 14), g)
                var b = start
                for _ in 0..<after { c.move(1 / 30) }
                #expect(c.count.rides == 1)
                // The square under it, then all others one by one
                b.ground[Spot(14, 22)] = nil
                c.show(b, people: 0, busy: [2], isNew: false)
                #expect(c.count.rides == 0 && c.layer.children.isEmpty, "\(k)")
                for s in b.ground.keys.sorted() { b.ground[s] = nil; c.show(b, people: 0, busy: [2], isNew: false); c.move(1 / 30) }
                #expect(c.count.rides == 0)
                c.show(start, people: 0, busy: [2], isNew: false)
                #expect(c.count.rides == 1, "and comes again when the way is whole")
            }
        }
    }
    @Test func reduceMotionStopsTheCrowdAtOnce() {
        let v = FieldView(frame: NSRect(x: 0, y: 0, width: 400, height: 300)), w = NSWindow(contentRect: v.frame, styleMask: .borderless, backing: .buffered, defer: true)
        w.isReleasedWhenClosed = false
        // Not the computer's own, which the fields of other tests hear too
        v.calmNews = NotificationCenter()
        w.contentView = v
        #expect(v.calmWatch != nil)
        v.field.isCalm = { false }; v.isAlive = true
        v.field.isCalm = { true }
        v.calmNews.post(name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
        #expect(!v.isAlive && v.field.crowd.layer.isHidden)
        w.contentView = nil
        #expect(v.calmWatch == nil)
    }
}
