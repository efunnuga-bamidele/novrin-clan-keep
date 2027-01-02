import KeepCore
@testable import NovrinClanKeep
import SpriteKit
import Testing

@MainActor struct CrowdTests {
    /// A village with a river, a road with a bridge, a Depot and a flock.
    private func village() -> Base {
        var b = Base()
        b.buildings = [Building(id: 1, .keep, 1, at: Spot(14, 14)), Building(id: 2, .depot, 3, at: Spot(20, 20)), Building(id: 3, .sheepfold, 1, at: Spot(5, 20))]
        for x in b.land { b.ground[Spot(x, 26)] = .water }
        for y in 23..<b.land.upperBound { b.ground[Spot(21, y)] = y == 26 ? .bridge : .road }
        return b
    }
    @Test func aWayLeadsOutOverTheBridge() throws {
        let b = village(), way = try #require(Crowd.Map.way(b, b.building(2)!, .road))
        #expect(way.first == Spot(21, 23) && way.contains(Spot(21, 26)) && !b.isLand(way.last!))
        #expect(zip(way, way.dropFirst()).allSatisfy { abs($0.x - $1.x) + abs($0.y - $1.y) == 1 })
        var cut = b; cut.ground[Spot(21, 26)] = .water
        #expect(Crowd.Map.way(cut, cut.building(2)!, .road) == nil)
    }
    @Test func nobodyWalksThroughHousesOrWater() {
        let b = village(), map = Crowd.Map(b)
        var names = Set<String>()
        let c = Crowd(has: { _ in true }) { names.insert($1) }
        c.show(b, people: 90, busy: [2], isNew: false)
        #expect(c.count.walkers == 13 + 3 && c.count.rides == 1)
        for _ in 0..<3000 { c.move(1 / 20); #expect(c.places.allSatisfy(map.free.contains)) }
        #expect(names.contains("cart-front") || names.contains("wagon-front"))
        #expect(names.contains { $0.hasPrefix("folk0-") && $0.contains("walk") } && names.contains { $0.hasPrefix("sheep-") })
        #expect(names.allSatisfy { !$0.contains("walk8") })
    }
    @Test func theyMakeRoomForWhatIsBuilt() {
        var b = village()
        let c = Crowd(has: { _ in true }) { _, _ in }
        c.show(b, people: 200, busy: [2], isNew: false)
        c.move(5)
        for (n, s) in b.places(.house).prefix(30).enumerated() where b.fits(.house, at: s) { b.buildings.append(Building(id: 50 + n, .house, 1, at: s)) }
        b.buildings.removeAll { $0.id == 2 || $0.id == 3 }
        c.show(b, people: 20, busy: [], isNew: false)
        let map = Crowd.Map(b)
        #expect(c.places.allSatisfy(map.free.contains) && c.count.rides == 0 && c.count.walkers == 5)
        c.show(b, people: 0, busy: [], isNew: false)
        #expect(c.count.walkers == 0 && c.layer.children.isEmpty)
    }
}
