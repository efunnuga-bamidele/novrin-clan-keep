import Foundation
import Testing
@testable import KeepCore

struct RoadTests {
    /// A village with rows of buildings round the Keep, a wall with a gate to the south, and a river.
    static func village(_ n: Int, grown: Int, gap: Int = 1, hasGate: Bool = true, river: Int? = nil, kinds: [Kind] = [.house, .quarry, .farm, .nest, .house, .well, .mill]) -> Base {
        var b = Base(buildings: [Building(id: 1, .keep, 1, at: Spot(14, 14))], grown: grown)
        if let y = river { for x in b.land { b.ground[Spot(x, y)] = .water } }
        let l = b.land, ring = (l.lowerBound + 2)...(l.upperBound - 3)
        for i in ring { for s in [Spot(i, ring.lowerBound), Spot(i, ring.upperBound), Spot(ring.lowerBound, i), Spot(ring.upperBound, i)] where b.ground[s] == nil { b.walls.insert(s) } }
        if hasGate { b.walls.remove(Spot(15, ring.upperBound)) }
        var taken = b.walls.union(b.ground.keys).union(b.buildings[0].spots), id = 2
        for s in l.flatMap({ y in l.map { Spot($0, y) } }) where id <= n && ring.contains(s.x) && ring.contains(s.y) {
            let k = kinds[id % kinds.count], all = (-gap..<(k.size + gap)).flatMap { y in (-gap..<(k.size + gap)).map { Spot(s.x + $0, s.y + y) } }
            guard all.allSatisfy({ !taken.contains($0) }) else { continue }
            b.buildings.append(Building(id: id, k, 1, at: s)); taken.formUnion(b.buildings.last!.spots); id += 1
        }
        return b
    }
    static func laid(_ b: Base) throws -> (base: Base, plan: RoadPlan) {
        var r = Realm(); r.base = b; r.grant(coins: 0, stone: 100_000, honey: 0)
        let p = b.plannedRoads
        #expect(try r.lay(p) == p.squares.count)
        return (r.base, p)
    }
    /// The road squares that hang together with the first of the plan.
    static func net(_ b: Base, from s: Spot) -> Set<Spot> {
        var open = [s], seen: Set = [s]
        while let s = open.popLast() { for t in [Spot(s.x - 1, s.y), Spot(s.x + 1, s.y), Spot(s.x, s.y - 1), Spot(s.x, s.y + 1)] where b.ground[t]?.isRoad == true && seen.insert(t).inserted { open.append(t) } }
        return seen
    }
    static func stands(_ h: Building, on net: Set<Spot>) -> Bool { let n = h.kind.size; return (0..<n).contains { i in [Spot(h.at.x + i, h.at.y - 1), Spot(h.at.x + i, h.at.y + n), Spot(h.at.x - 1, h.at.y + i), Spot(h.at.x + n, h.at.y + i)].contains(where: net.contains) } }

    @Test(arguments: [nil, 21]) func allBuildingsStandOnOneNet(river: Int?) throws {
        let b = Self.village(river == nil ? 100 : 80, grown: 4, river: river)
        #expect(b.buildings.count == (river == nil ? 100 : 80))
        let (after, p) = try Self.laid(b), net = Self.net(after, from: p.squares[0])
        #expect(p.missed.isEmpty && p.leadsOut && p.squares.allSatisfy(net.contains) && after.buildings.allSatisfy { Self.stands($0, on: net) })
        #expect(after.leads(after.buildings[0], .road) && after.isSound)
        // Nothing else changes
        #expect(after.buildings == b.buildings && after.walls == b.walls && after.live == b.live)
        #expect(b.ground.allSatisfy { at, g in after.ground[at] == g || g == .water && after.ground[at] == .bridge })
        #expect(river == nil || after.ground.values.contains(.bridge))
        // The same again, and nothing more once it lies there
        #expect(b.plannedRoads == p && after.plannedRoads.squares.isEmpty)
    }
    @Test func aRingWithoutAGateIsLeftWhole() throws {
        var b = Self.village(30, grown: 4, hasGate: false)
        b.buildings.append(Building(id: 900, .house, 1, at: Spot(b.land.lowerBound, b.land.lowerBound)))
        let (after, p) = try Self.laid(b)
        #expect(!p.leadsOut && p.missed == [900] && after.walls == b.walls && !p.squares.isEmpty)
    }
    @Test func aWalledInKeepDoesNotKeepTheOthersFromRoads() throws {
        var b = Self.village(30, grown: 4)
        b.buildings.removeAll { $0.at.x > 8 && $0.at.x < 20 && $0.at.y > 8 && $0.at.y < 20 && $0.kind != .keep }
        for i in 12...19 { b.walls.formUnion([Spot(i, 12), Spot(i, 19), Spot(12, i), Spot(19, i)]) }
        let (after, p) = try Self.laid(b)
        #expect(p.missed == [1] && p.leadsOut && after.walls == b.walls)
    }
    @Test func itCostsItsSquaresAndGoesAsFarAsTheStoresPay() throws {
        let b = Self.village(100, grown: 4), p = b.plannedRoads
        #expect(p.price == Kind.Price(stone: 3 * p.squares.count))
        var r = Realm(); r.base = b
        let had = r.stone, n = had / 3
        #expect(n < p.squares.count && r.pays(for: p) == n)
        #expect(try r.lay(p) == n && r.stone == had - 3 * n)
        #expect(Set(r.base.ground.keys) == Set(p.squares.prefix(n)) && Self.net(r.base, from: p.squares[0]).count == n && Self.stands(b.buildings[0], on: [p.squares[0]]))
        #expect(throws: Realm.Refusal.self) { while true { try r.lay(r.base.plannedRoads) } }
        #expect(r.base.isSound)
    }
    @Test func roadsThatLieThereAreUsed() throws {
        var b = Self.village(40, grown: 2)
        for s in b.plannedRoads.squares.prefix(60) { b.ground[s] = .road }
        let (after, p) = try Self.laid(b)
        #expect(p.missed.isEmpty && Set(p.squares).isDisjoint(with: b.ground.keys) && Self.net(after, from: p.squares[0]).count == after.ground.count)
    }
    @Test func theLargestVillageIsPlannedQuickly() {
        let b = Self.village(600, grown: Base.mostGrown, kinds: [.well, .house, .well, .nest])
        #expect(b.buildings.count == 600)
        let t = ContinuousClock().measure { #expect(b.plannedRoads.missed.isEmpty) }
        print("600 buildings: \(t)")
        // Without optimisation, on a busy machine; the app plans beside the main thread
        #expect(t < .seconds(5))
    }
    @Test func onlyAVillageOfSomeSizeWantsRoads() {
        var r = Realm(); r.base = Self.village(9, grown: 2)
        #expect(!r.wantsRoads)
        r.base = Self.village(10, grown: 2)
        #expect(r.wantsRoads)
        r.base.ground[Spot(r.base.land.lowerBound, 0)] = .road
        #expect(!r.wantsRoads)
    }
}
