import Foundation
import Testing
@testable import KeepCore

/// Goods, water, roads and rails, fences.
@Suite struct WorldTests {
    private func refused(_ e: Realm.Refusal, at: SourceLocation = #_sourceLocation, _ work: () throws -> Void) {
        do { try work(); Issue.record("done, not refused", sourceLocation: at) } catch { #expect(error as? Realm.Refusal == e, sourceLocation: at) }
    }
    private func again(_ r: Realm) throws -> Realm { try JSONDecoder().decode(Realm.self, from: JSONEncoder().encode(r)) }
    /// Full stores, and all goods that find room.
    private func rich(_ level: Int = 1) throws -> Realm {
        var r = Realm(), clock = 0.0
        func rest() { for _ in 0..<60 { clock += 28_000; r.pass(to: clock) } }
        r.pass(to: clock); rest()
        while r.level < level { try r.raise(1); r.finishJobs(); rest() }
        for g in Goods.allCases { r.store(g, Realm.most) }
        return r
    }

    @Test func goodsArePaidAndMissed() throws {
        var r = try rich(3)
        #expect(r.have(.wood) == r.goodsRoom && r.goodsRoom == 95 && r.store(.wood, 5) == 0 && r.isSound)
        r.change { $0[.bricks] = 1 }
        // Brickworks: 3 wood. Foundry: 3 wood and 3 bricks
        try r.build(.brickworks, at: #require(r.base.places(.brickworks).first))
        #expect(r.have(.wood) == 92)
        refused(.goods(.bricks, 2)) { try r.build(.foundry, at: #require(r.base.places(.foundry).first)) }
        #expect(Realm.Refusal.goods(.bricks, 2).text == "You need 2 more bricks. The Brickworks makes them out of clay.")
        #expect(Realm.Refusal.goods(.wood, 7).text == "You need 7 more wood. The Woodcutter brings it.")
        #expect(try again(r) == r && again(r).isSound)
        // Half of the goods come back, also into full stores
        let works = try #require(r.base.buildings.first { $0.kind == .brickworks })
        try r.raise(works.id); r.finishJobs()
        #expect(r.have(.wood) == 92 - 6 && Realm.worthGoods(r.base.building(works.id)!) == [.wood: 4])
        try r.sell(works.id)
        #expect(r.have(.wood) == 90 && r.isSound)
        r.change { $0[.wood] = 0 }
        refused(.goods(.wood, 3)) { try r.build(.brickworks, at: Spot(3, 3)) }
        // What no store could ever hold says so
        var dear = r
        while dear.price(.station).goods[.steel]! <= dear.goodsRoom { dear.base.buildings.append(Building(id: 900 + dear.base.buildings.count, .station, 1, at: Spot(3, 3))) }
        #expect(throws: Realm.Refusal.goodsRoom) { try dear.check(Kind.Price(goods: [.steel: dear.goodsRoom + 1])) }
    }
    /// From stone and honey alone everything can be made that any building costs, and a Keep holds enough of it.
    @Test func nothingIsADeadEnd() {
        var made = Set<Goods>(), isMoving = true
        while isMoving {
            isMoving = false
            for r in Recipe.all where !made.contains(r.makes) && made.isSuperset(of: r.uses) && made.isSuperset(of: r.kind.price(1).goods.keys) { made.insert(r.makes); isMoving = true }
        }
        #expect(made == Set(Goods.allCases) && Set(Recipe.all.map(\.makes)).count == Recipe.all.count)
        for k in Kind.buildings { for l in 1...Rules.top { for (g, n) in k.price(l).goods { #expect(n > 0 && n <= Kind.holdsGoods(.keep, l), "\(k) \(l) \(g)") } } }
        for g in Ground.allCases { #expect(made.isSuperset(of: g.price.goods.keys)) }
    }
    @Test func waterRoadsRailsAndBridges() throws {
        var r = try rich(2)
        let was = r, s = Spot(4, 4)
        try r.lay(.water, at: s)
        #expect(r.base.ground[s] == .water && r.stone == was.stone - 4 && !r.base.fits(.nest, at: s))
        refused(.place) { try r.lay(.water, at: s) }
        try r.lay(.road, at: s)
        #expect(r.base.ground[s] == .bridge && r.top(at: s) == .road)
        refused(.place) { try r.lay(.rail, at: s) }
        try r.clear(at: s)
        #expect(r.base.ground[s] == .water)
        try r.lay(.rail, at: s)
        #expect(r.base.ground[s] == .railBridge && r.have(.steel) == was.have(.steel) - 1 && r.isSound)
        #expect(try again(r) == r)
        try r.clear(at: s); try r.clear(at: s)
        #expect(r == was)
        refused(.unknown) { try r.clear(at: s) }
        // The other way round: water led under a road
        try r.lay(.road, at: s); try r.lay(.water, at: s)
        #expect(r.base.ground[s] == .bridge && r.stone == was.stone - Ground.bridge.price.stone)
        refused(.unknown) { try r.lay(.bridge, at: Spot(5, 5)) }
        refused(.place) { try r.lay(.road, at: r.base.buildings[0].at) }
        refused(.place) { try r.lay(.road, at: Spot(0, 0)) }
        r.change { $0[.steel] = 0 }
        refused(.goods(.steel, 1)) { try r.lay(.rail, at: Spot(5, 5)) }
    }
    @Test func waterStaysWhereItIsNeeded() throws {
        var r = try rich(2)
        refused(.shore) { try r.build(.fishery, at: Spot(4, 4)) }
        try r.lay(.water, at: Spot(3, 4))
        refused(.shore) { try r.build(.fishery, at: Spot(24, 24)) }
        let id = try r.build(.fishery, at: Spot(4, 4))
        refused(.water) { try r.clear(at: Spot(3, 4)) }
        refused(.place) { try r.move(id, to: Spot(24, 24)) }
        // A bridge is water, too, and its road may go
        try r.lay(.road, at: Spot(3, 4)); try r.clear(at: Spot(3, 4))
        refused(.water) { try r.clear(at: Spot(3, 4)) }
        // A plan made before neither takes the water away nor the hut from it
        var plan = r.base
        plan.buildings[plan.buildings.firstIndex { $0.id == id }!].at = Spot(24, 24)
        let had = r
        refused(.place) { try r.take(plan: plan) }
        #expect(r == had)
        plan = r.base; plan.ground = [:]
        try r.take(plan: plan)
        #expect(r == had)
        try r.lay(.water, at: Spot(6, 4)); try r.clear(at: Spot(3, 4))
        try r.sell(id); try r.clear(at: Spot(6, 4))
        #expect(r.base.ground.isEmpty && r.isSound)
    }
    @Test func aWallBecomesAFence() throws {
        var r = try rich(2)
        let was = r, a = Spot(4, 20), b = Spot(5, 20)
        try r.build(.wall, at: a); try r.build(.fence, at: a); try r.build(.fence, at: b)
        #expect(r.base.live == [a, b] && r.base.walls == [a, b] && r.stone == was.stone - 10 && r.honey == was.honey - 20 && r.isSound)
        #expect(try again(r) == r)
        refused(.place) { try r.build(.fence, at: a) }
        // A plan may make a wall of a fence, and brings back what the fence cost more
        var plan = r.base
        plan.live = [b]
        try r.take(plan: plan)
        #expect(r.base.live == [b] && r.stone == was.stone - 10 && r.honey == was.honey - 10)
        plan.live = [a, b]
        refused(.unknown) { try r.take(plan: plan) }
        r.removeWall(a); r.removeWall(b)
        #expect(r == was)
    }
    /// Without goods or ground nothing new is written, so the file is the one older versions wrote.
    @Test func aVillageWithoutGoodsIsWrittenAsBefore() throws {
        let e = JSONEncoder(); e.outputFormatting = .sortedKeys
        // Written by 0.5.0 itself
        let text = Self.old, r = try JSONDecoder().decode(Realm.self, from: Data(text.utf8))
        #expect(r.isSound && r.level == 4 && r.base.grown == 1 && r.base.walls.count == 4 && r.jobs.count == 2 && r.army.count == 2)
        #expect(Goods.allCases.allSatisfy { r.have($0) == 0 } && r.coins == 0 && r.goodsRoom == 130)
        #expect(try String(decoding: e.encode(r), as: UTF8.self) == text)
        // And it goes on: the same stone and honey, and the new things
        var on = r
        on.finishJobs(); on.store(.wood, 20)
        #expect(on.life != nil && on.isSound)
        on.change { $0[.wood] = 0 }
        #expect(on.life == nil)
    }
    @Test func oddGoodsAreDamage() throws {
        var r = Realm()
        r.store(.clay, 7)
        let good = String(decoding: try JSONEncoder().encode(r), as: UTF8.self)
        #expect(good.contains("[0,7]"))
        for bad in ["[0,-7]", "[0,7,0]", "[0,99999999999]", "[\(Array(repeating: "1", count: 40).joined(separator: ","))]"] {
            #expect((try? JSONDecoder().decode(Realm.self, from: Data(good.replacingOccurrences(of: "[0,7]", with: bad).utf8)))?.isSound == false, "\(bad)")
        }
    }
    /// Any order of any steps with goods and ground: the books are right, and the village stays possible.
    @Test func anyStepsKeepTheBooksOfGoods() throws {
        var laid = 0, built = 0, sold = 0
        for start in 0..<12 as Range<UInt64> {
            var r = try rich(Int(start % 4) + 1), d = Dice(start), clock = 1e9
            r.pass(to: clock)
            func spot() -> Spot { Spot(3 + d.below(26), 3 + d.below(26)) }
            for n in 0..<1500 {
                var should = Goods.allCases.map(r.have)
                func count(_ goods: [Goods: Int], _ sign: Int) { for (g, n) in goods { should[g.rawValue] += sign * n } }
                switch d.below(9) {
                case 0, 1: let g = Ground.allCases[d.below(5)]; if (try? r.lay(g, at: spot())) != nil { count(g.price.goods, -1); laid += 1 }
                case 2: let s = r.base.ground.keys.sorted(), at = s.isEmpty ? spot() : s[d.below(s.count)], g = r.top(at: at); if (try? r.clear(at: at)) != nil { count(g!.price.goods, 1) }
                case 3: let k = Kind.allCases[d.below(Kind.allCases.count)], p = r.price(k); if (try? r.build(k, at: spot())) != nil { count(p.goods, -1); built += 1 }
                case 4: let b = r.base.buildings[d.below(r.base.buildings.count)]; if (try? r.raise(b.id)) != nil { count(b.kind.price(b.level + 1).goods, -1) }
                case 5: let b = r.base.buildings[d.below(r.base.buildings.count)]; if (try? r.sell(b.id)) != nil { count(Realm.worthGoods(b), 1); sold += 1 }
                case 6: let b = r.base.buildings[d.below(r.base.buildings.count)]; try? r.move(b.id, to: spot())
                case 7: if let w = r.base.walls.sorted().first { r.removeWall(w) }
                default: clock += Double(d.below(4000)); r.pass(to: clock); should = Goods.allCases.map(r.have) /* time makes and eats goods, see LivingTests */; let g = Goods.allCases[d.below(17)]; should[g.rawValue] += r.store(g, d.below(40))
                }
                guard Goods.allCases.map(r.have) == should, r.isSound, r.base.isWatered, try n % 50 != 0 || again(r) == r else { Issue.record("\(start) step \(n)"); return }
            }
        }
        #expect(laid > 1000 && built > 200 && sold > 50, "\(laid) \(built) \(sold)")
    }

    private static let old = #"""
{"army":{"helps":[0,0,0],"troops":[1,1,0,0,0,0,0,0,0,0,0,0]},"base":{"buildings":[{"at":{"x":14,"y":14},"id":1,"kind":"keep","level":4},{"at":{"x":10,"y":12},"id":2,"kind":"quarry","level":1},{"at":{"x":10,"y":17},"id":3,"kind":"hive","level":1},{"at":{"x":20,"y":17},"id":4,"kind":"green","level":1},{"at":{"x":20,"y":12},"id":5,"kind":"drill","level":1},{"at":{"x":3,"y":3},"id":101,"kind":"nest","level":1},{"at":{"x":5,"y":3},"id":102,"kind":"stoneyard","level":1},{"at":{"x":8,"y":3},"id":103,"kind":"cellar","level":1},{"at":{"x":11,"y":3},"id":104,"kind":"smithy","level":1},{"at":{"x":14,"y":3},"id":105,"kind":"hut","level":1},{"at":{"x":17,"y":3},"id":106,"kind":"quarry","level":1}],"grown":1,"wallLevel":1,"walls":[112,113,114,115]},"battles":0,"fell":0,"heat":55,"held":0,"honey":2379,"honeyPart":0,"jobs":[{"left":8,"what":{"troop":{"_0":"spear"}},"whole":8},{"left":8,"what":{"building":{"_0":2}},"whole":8}],"last":{"helps":[0,0,0],"troops":[0,0,0,0,0,0,0,0,0,0,0,0]},"nextID":106,"ranks":[1,1,1,1,1,1,1,1,1,1,1,1],"seen":6161000,"stars":[],"stone":2610,"stonePart":0,"untilAttack":600}
"""#
}
