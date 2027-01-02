import Foundation
import Testing
@testable import KeepCore

/// People, food, work, power, ages, trade and the country.
@Suite struct LivingTests {
    private func again(_ r: Realm) throws -> Realm { try JSONDecoder().decode(Realm.self, from: JSONEncoder().encode(r)) }
    private func refused(_ e: Realm.Refusal, at: SourceLocation = #_sourceLocation, _ work: () throws -> Void) {
        do { try work(); Issue.record("done, not refused", sourceLocation: at) } catch { #expect(error as? Realm.Refusal == e, sourceLocation: at) }
    }
    /// A village with these buildings at a level, side by side, whether they can be paid for or not.
    private func village(_ kinds: [Kind], level: Int = 3, goods: Int = 0) -> Realm {
        var r = Realm()
        r.paint { b in
            b.grown = 4
            b.buildings[0].level = Rules.top
            var id = 40
            for k in kinds { guard let s = b.places(k).first else { Issue.record("no room for \(k)"); continue }; b.buildings.append(Building(id: id, k, level, at: s)); id += 1 }
        }
        if goods > 0 { for g in Goods.allCases { r.store(g, goods) } }
        return r
    }
    private func minutes(_ r: inout Realm, _ n: Double, from: Double = 0) -> Realm.Passed { r.pass(to: from); return r.pass(to: from + n * 60) }

    @Test func aFortressStaysWhatItWas() throws {
        var r = Realm()
        let out = minutes(&r, 300)
        #expect(r.life == nil && out.goods.isEmpty && out.coins == 0 && r.people == 6 && r.age == .fortress)
        #expect(try !String(decoding: JSONEncoder().encode(r), as: UTF8.self).contains("life"))
    }
    @Test func breadComesFromGrainAndFlour() throws {
        var r = village([.farm, .mill, .bakery, .house])
        #expect(r.work(r.base.buildings.last { $0.kind == .bakery }!) == .lacks(.flour))
        let out = minutes(&r, 20)
        #expect(out.goods[.grain]! > 50 && out.goods[.flour]! > 50 && out.goods[.bread]! > 50)
        // Nothing comes out of nothing
        #expect(out.goods[.flour]! <= out.goods[.grain]! && out.goods[.bread]! <= out.goods[.flour]! && r.have(.grain) == out.goods[.grain]! - out.goods[.flour]!)
        #expect(r.isFed && r.people > 6 && r.isSound)
        #expect(try again(r) == r)
    }
    /// However often it is looked at, the same comes out.
    @Test func lifeDoesNotDependOnLooking() {
        var a = village([.farm, .mill, .bakery, .house, .house, .woodcutter, .market, .claypit, .brickworks, .well, .coalmine, .powerhouse]), b = a
        a.pass(to: 0); b.pass(to: 0)
        a.pass(to: 3600, isAway: false)
        for n in 1...720 { b.pass(to: Double(n) * 5) }
        #expect(a == b && a.people > 20 && a.coins > 0)
    }
    /// Without food, work or power nobody leaves, and nothing falls below half.
    @Test func whatIsMissingHurtsNobody() {
        var r = village([.house, .house, .woodcutter, .brickworks, .foundry, .market, .hospital])
        r.pass(to: 0); r.pass(to: 28_000)
        let n = r.people
        #expect(n == (r.homes + 1) / 2 && !r.isFed && r.pace >= 50 && r.have(.wood) == r.goodsRoom && r.have(.bricks) == 0)
        r.pass(to: 56_000)
        #expect(r.people == n && r.isSound)
    }
    @Test func joyPowerAndHandsMakeWorkFaster() {
        var poor = village([.woodcutter, .woodcutter]), rich = village([.woodcutter, .woodcutter, .house, .house, .house, .well, .well, .park, .park, .hospital, .school, .solar, .solar, .solar, .orchard, .henhouse, .cowshed, .monument])
        rich.store(.cloth, 9); rich.store(.tools, 9)
        poor.pass(to: 0); rich.pass(to: 0); poor.pass(to: 7200); rich.pass(to: 7200)
        #expect(rich.joy > 70 && rich.pace > poor.pace * 3 / 2 && rich.flow(.wood) > poor.flow(.wood))
        #expect(rich.joyCauses.reduce(0) { $0 + $1.most } == 100 && rich.joyCauses.allSatisfy { (0...$0.most).contains($0.has) } && rich.paceCauses.allSatisfy { (0...$0.most).contains($0.has) })
        // The parts the window shows are the pace
        let c = rich.paceCauses
        #expect(rich.pace == (50 + c[0].has) * (100 + c.dropFirst().reduce(0) { $0 + $1.has }) / 100)
    }
    @Test func coalIsBurnt() {
        var r = village([.powerhouse, .foundry], level: 8, goods: 100)
        #expect(r.power.made == 240)
        r.pass(to: 0); r.pass(to: 1800)
        #expect(r.have(.coal) == 0 && r.power.made == 0 && r.have(.steel) > 100 && r.isSound)
        #expect(r.work(r.base.buildings.first { $0.kind == .powerhouse }!) == .noCoal)
    }
    @Test func agesComeAndStay() throws {
        var r = village(Array(repeating: .house, count: 6) + [.farm, .farm, .mill, .bakery, .market, .hospital, .turbine, .townhall], level: 8)
        #expect(r.needs(.village).contains { !$0.isMet })
        r.pass(to: 0); let out = r.pass(to: 28_000)
        #expect(out.age == .village && r.age == .village && r.needs(.town).count { !$0.isMet } == 1)
        let free = r.base.land.flatMap { x in r.base.land.map { Spot(x, $0) } }.filter { r.base.fits(.wall, at: $0) }.prefix(20)
        r.paint { b in for s in free { b.ground[s] = .road } }
        let more = r.pass(to: 28_010)
        #expect(more.age == .city && r.age == .city && r.people >= 250)
        for h in r.base.buildings.filter({ $0.kind == .house }) { try r.sell(h.id) }
        #expect(r.people == 6 && r.age == .city && r.isSound && r.needs(.country).count == 1)
    }
    @Test func lawsNeedATownHall() throws {
        var r = village([.market])
        refused(.laws) { try r.toggle(.feasts) }
        r = village([.townhall, .market], level: 3)
        #expect(r.lawRoom == 2)
        let time = r.time(100), joy = r.joy
        try r.toggle(.feasts); try r.toggle(.buildersPay)
        #expect(r.joy == joy + 15 && r.time(100) == time * 85 / 100)
        refused(.laws) { try r.toggle(.craft) }
        try r.toggle(.feasts); try r.toggle(.craft)
        try r.sell(r.base.buildings.first { $0.kind == .townhall }!.id)
        #expect(r.laws.isEmpty && r.isSound)
    }
    /// Buying and selling again and again brings nothing.
    @Test func theMarketIsNoMint() throws {
        refused(.market) { var r = village([], goods: 50); try r.sell(.wood, 10) }
        var r = village([.market], goods: 300)
        refused(.coins(r.asks(.bread, 10))) { r.change { $0[.bread] = 0 }; try r.buy(.bread, 10) }
        try r.sell(.tools, 100)
        #expect(r.coins == 1400 && r.mood(.tools) == -20 && r.pays(.tools, 10) == 112)
        for g in Goods.allCases {
            for n in [1, 5, 20, 90] {
                var t = r
                t.change { $0.coins = 100_000; $0[g] = 100 }
                for _ in 0..<12 { try t.buy(g, n); try t.sell(g, n) }
                #expect(t.coins <= 100_000 && t.isSound, "\(g) \(n)")
                for _ in 0..<12 where t.have(g) >= n { try t.sell(g, n); try t.buy(g, n) }
                #expect(t.coins <= 100_000, "\(g) \(n)")
            }
        }
        r.pass(to: 0); r.pass(to: 300)
        #expect(r.mood(.tools) == 0)
    }
    @Test func cartsNeedARoadAndComeBack() throws {
        var r = village([], goods: 200)
        // Where nothing stands between it and the edge
        let n = Kind.depot.size, free = r.base.places(.depot).first { at in at.x + n < r.base.land.upperBound && (at.x + n..<r.base.land.upperBound).allSatisfy { r.base.fits(.wall, at: Spot($0, at.y)) } }!
        let d = Building(id: 50, .depot, 1, at: free)
        r.paint { $0.buildings.append(d) }
        refused(.unknown) { try r.send(from: d.id, to: 1, .wood, for: nil) }
        r = try beaten(r, 3)
        refused(.way(.road)) { try r.send(from: d.id, to: 1, .wood, for: nil) }
        r.paint { b in
            for x in d.at.x + n..<b.land.upperBound { b.ground[Spot(x, d.at.y)] = .road }
        }
        #expect(r.base.leads(d, .road))
        let id = try r.send(from: d.id, to: 1, .tools, for: nil)
        refused(.routes) { try r.send(from: d.id, to: 1, .wood, for: nil) }
        r.pass(to: 0); r.pass(to: 10)
        #expect(r.routes[0].isAway && r.have(.tools) == 190 && r.routes[0].load == 10)
        let out = r.pass(to: 10 + Double(r.journey(from: d.id, to: 1)))
        #expect(out.coins == r.gain(.tools, 10, village: 1, for: nil) && out.coins >= 98 && r.have(.tools) == 180)
        #expect(try again(r) == r && r.isSound)
        r.stop(route: id)
        #expect(r.routes.isEmpty && r.have(.tools) == 190)
        try r.send(from: d.id, to: 2, .tools, for: .eggs)
        try r.sell(d.id)
        #expect(r.routes.isEmpty && r.isSound)
    }
    /// An Airport, a full store of everything, and five beaten villages.
    private func airport(_ goods: Int = 500) throws -> Realm {
        var r = try beaten(village([.airfield, .warehouse], level: 8), 5)
        for g in Goods.allCases { r.store(g, goods) }
        return r
    }
    /// What has no room is not fetched, and nothing is lost when the store fills up on the way.
    @Test func nothingIsGivenAwayForAFullStore() throws {
        var r = try airport()
        let room = r.goodsRoom
        r.change { $0[.clay] = room }
        let id = try r.send(from: 40, to: 1, .iron, for: .clay), had = r.have(.iron)
        r.pass(to: 0); r.pass(to: 3600)
        #expect(r.have(.iron) == had && r.have(.clay) == r.goodsRoom && !r.routes[0].isAway && r.isFull(r.routes[0]))
        // There is room again, and it goes
        r.change { $0[.clay] = 0 }
        r.pass(to: 3610)
        #expect(r.routes[0].isAway && !r.isFull(r.routes[0]))
        let won = r.gain(.iron, r.routes[0].load, village: 1, for: .clay)
        r.change { $0[.clay] = room; $0.coins = 0 }
        let out = r.pass(to: 3610 + Double(r.journey(from: 40, to: 1)))
        #expect(won > 0 && out.coins == won * Goods.clay.value && r.coins == out.coins && r.have(.clay) == r.goodsRoom)
        r.stop(route: id)
    }
    @Test func sellingAnAirportBringsTheLoadsHome() throws {
        var r = try airport(), other = r
        try other.sell(40)
        for v in 1...3 { try r.send(from: 40, to: v, .tools, for: nil) }
        let had = r.have(.tools)
        r.pass(to: 0); r.pass(to: 10)
        #expect(r.routes.allSatisfy(\.isAway) && r.have(.tools) == had - 3 * Vehicle.plane.cargo)
        try r.sell(40)
        #expect(r.routes.isEmpty && r.have(.tools) == other.have(.tools) && r.isSound)
    }
    /// A file with such a route is set aside like any other damaged one.
    @Test(arguments: [(-1, 0), (-1, -1), (Int.min, 0), (5, 6), (5, -1), (Int.max, 1)]) func aBrokenRouteIsNotSound(_ whole: Int, _ left: Int) throws {
        var r = try airport()
        try r.send(from: 40, to: 1, .tools, for: nil)
        r.change { $0.routes[0].whole = whole; $0.routes[0].left = left }
        #expect(!r.routes[0].isSound)
    }
    @Test func aSettlementNeedsTheBuildingItsGoodsArriveAt() throws {
        var r = try airport(0)
        r.change { $0.towns = [Town(site: .irondale, level: 5, way: .air)] }
        r.pass(to: 0); r.pass(to: 600)
        let had = r.have(.iron)
        #expect(had > 0 && r.isJoined(r.towns[0]))
        try r.sell(40)
        r.pass(to: 1200)
        #expect(r.have(.iron) == had && !r.isJoined(r.towns[0]))
    }
    private func beaten(_ r: Realm, _ n: Int) throws -> Realm {
        var o = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(r)) as? [String: Any])
        o["stars"] = Array(repeating: 1, count: n)
        return try JSONDecoder().decode(Realm.self, from: JSONSerialization.data(withJSONObject: o))
    }
    /// Nobody can carry the same goods round and round and become rich from nothing: what one place asks is more than it pays itself.
    @Test func villagesAskMoreThanTheyPay() {
        for v in Campaign.villages { for g in Goods.allCases { #expect(v.asks(g) > v.pays(g) || v.wants.contains(g), "\(v.name) \(g)") }; #expect(!v.wants.isEmpty && !v.offers.isEmpty) }
    }
    @Test func aCountryOfSettlements() throws {
        var r = village([.airfield, .market, .warehouse], level: 8)
        refused(.town) { try r.join(.woodham, .air) }
        for s in Site.allCases {
            for l in 1...Rules.top { let p = s.price(l); #expect(p.price.goods.values.allSatisfy { $0 <= Kind.holdsGoods(.keep, l) + Kind.holdsGoods(.warehouse, l) } && p.coins > 0) }
            for w in Lane.allCases { #expect(r.wayPrice(s, w).coins > 0) }
        }
        for g in Goods.allCases { r.store(g, 400) }
        r.change { $0.coins = 50_000 }
        refused(.stone(1080)) { try r.found(.goldacre) }
        r.giveBack(Kind.Price(stone: 100_000, honey: 100_000))
        try r.found(.woodham); try r.found(.irondale); try r.found(.saltmere)
        refused(.count) { try r.found(.woodham) }
        refused(.way(.rail)) { try r.join(.woodham, .rail) }
        r.change { l in for g in Goods.allCases { l[g] = 0 } }
        r.pass(to: 0); r.pass(to: 600)
        #expect(r.have(.iron) == 0)
        for s in [Site.woodham, .irondale, .saltmere] { try r.join(s, .air) }
        #expect(r.needs(.country).allSatisfy(\.isMet) && r.allPeople > r.people)
        r.pass(to: 1200)
        #expect(r.have(.iron) == 48 && r.have(.coal) == 48 && r.have(.fish) > 0)
        refused(.goods(.bricks, 22)) { try r.raise(.woodham) }
        #expect(try again(r) == r && r.isSound)
    }
    /// A new village can reach every building and every age with what it makes itself, without a single raid.
    @Test func aCountryCanGrowFromNothing() {
        var r = Realm(), clock = 0.0
        r.pass(to: clock)
        var wanted: [Kind] = [.woodcutter, .claypit, .brickworks, .farm, .orchard, .house, .house, .mill, .ironmine, .coalmine, .foundry, .toolsmith, .bakery, .market, .house, .house, .hospital, .townhall, .turbine, .well, .school, .house, .house, .house, .farm, .depot, .station]
        // Ten minutes at a time
        for _ in 0..<600 where r.age < .city || !wanted.isEmpty {
            clock += 600; r.pass(to: clock)
            if let k = wanted.first {
                if (try? { for s in r.base.places(k) { if (try? r.build(k, at: s)) != nil { return } }; throw Realm.Refusal.place }()) != nil { wanted.removeFirst(); continue }
            }
            if r.whyNotEnlarge == nil { try? r.enlarge() }
            for b in r.base.buildings where [.keep, .house, .stoneyard, .cellar, .quarry, .hive, .farm, .bakery, .mill].contains(b.kind) { try? r.raise(b.id) }
            if r.extra(.stoneyard) == 0, let s = r.base.places(.stoneyard).first { _ = try? r.build(.stoneyard, at: s) }
            if r.extra(.cellar) == 0, let s = r.base.places(.cellar).first { _ = try? r.build(.cellar, at: s) }
            if r.age == .village, r.base.ground.count < 20, let s = r.base.land.flatMap({ x in r.base.land.map { Spot(x, $0) } }).last(where: { r.base.fits(.wall, at: $0) }) { try? r.lay(.road, at: s) }
        }
        #expect(r.age >= .city && wanted.isEmpty && r.isSound, "\(r.age), \(r.people) people, left: \(wanted), after \(Int(clock / 3600)) hours")
        #expect(clock < 60 * 3600)
    }
}
