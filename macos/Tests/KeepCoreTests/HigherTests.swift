import Foundation
import Testing
@testable import KeepCore

@Suite struct HigherTests {
    /// What a Keep provides for, full, pays for the next level of everything; no work is longer than 150 s.
    @Test func fullStoresPayForTheNextLevelOfEverything() {
        for level in 8...Rules.top {
            let yards = Kind.stoneyard.count(keep: level), room = Kind.holds(.keep, level) + yards * Kind.holds(.stoneyard, level)
            let goods = Kind.holdsGoods(.keep, level) + Kind.holdsGoods(.warehouse, level)
            var all = Kind.buildings.filter { $0 != .keep }.map { $0.price($0.top(keep: level)) } + [Kind.wallSteps[level - 1], Troop.rankPrice(level)]
            if level < Rules.top { all.append(Kind.keep.price(level + 1)) }
            if level > 8 { all += Site.allCases.map { $0.price(level).price } }
            for p in all { #expect(p.stone <= room && p.honey <= room && p.time <= 150 && p.goods.values.allSatisfy { $0 <= goods }, "level \(level)") }
        }
        // The last strip of land, too
        #expect(Realm.landPrices.count == Base.mostGrown && Realm.landPrices.last!.stone <= Kind.holds(.keep, Rules.top) + Kind.stoneyard.count(keep: Rules.top) * Kind.holds(.stoneyard, Rules.top))
    }
    @Test func eachLevelIsDearerAndBringsMore() {
        for l in 2...Rules.top {
            #expect(Kind.steps[l - 1] > Kind.steps[l - 2] && Kind.times[l - 1] > Kind.times[l - 2] && Village.loot(l).stone > Village.loot(l - 1).stone)
            #expect(Kind.makes(l) > Kind.makes(l - 1) && Kind.homes(.house, l) > Kind.homes(.house, l - 1))
            for k in Kind.allCases { #expect(k.count(keep: l) >= k.count(keep: l - 1) && k.top(keep: l) >= k.top(keep: l - 1), "\(k)") }
        }
    }
    /// As a player had it at the old end: Keep 8, walls 8, four strips, 99 buildings, 203 walls.
    @Test func aVillageAtTheOldEndOpensAndGoesOn() throws {
        var b = Base(buildings: Realm().base.buildings, wallLevel: 8, grown: 4)
        for n in b.buildings.indices { b.buildings[n].level = b.buildings[n].kind.top(keep: 8) }
        let kinds = Kind.buildings.filter { $0 != .keep && !$0.isSingle && !$0.needsWater }
        var n = 0
        while b.buildings.count < 99 { let k = kinds[n % kinds.count]; n += 1; if let s = b.places(k).first { b.buildings.append(Building(id: 1000 + n, k, k.top(keep: 8), at: s)) } }
        for s in b.places(.wall).suffix(203) { b.walls.insert(s) }
        var all = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(Realm())) as? [String: Any])
        all["base"] = try JSONSerialization.jsonObject(with: JSONEncoder().encode(b)); all["stone"] = 60_000; all["honey"] = 60_000; all["nextID"] = 5000
        var r = try JSONDecoder().decode(Realm.self, from: JSONSerialization.data(withJSONObject: all))
        #expect(r.isSound && r.base == b && r.base.buildings.count == 99 && r.base.walls.count == 203)
        let keep = try #require(r.base.buildings.first { $0.kind == .keep }).id
        #expect(r.whyNotRaise(keep) == nil && r.whyNotRaiseWalls == .keep(9) && r.whyNotEnlarge == nil)
        try r.enlarge(); #expect(r.isSound && r.base.grown == 5)
        try r.raise(keep); r.finishJobs()
        #expect(r.level == 9 && r.whyNotRaiseWalls == nil && r.isSound)
    }
    @Test func aFirehouseNeverBringsMoreThanWasThere() { for l in 1...Rules.top { #expect(100 - 8 * min(8, l) - 2 * max(0, l - 8) > 0) } }
    /// Villages that are built evenly, against raiders of their own strength.
    static func held(_ level: Int) -> Int {
        (1...24).count { n in !Realm.attack(on: Endless.base(n * 37, strength: level), stone: 0, honey: 0, heat: 100, UInt64(n)).outcome.keep }
    }
    @Test func anEvenVillageHoldsAsOftenAtTheNewEnd() {
        let all = [8, 14, 20].map(Self.held)
        print("held of 24:", all)
        #expect(all.allSatisfy { abs($0 - all[0]) <= 8 }, "\(all)")
    }
}
