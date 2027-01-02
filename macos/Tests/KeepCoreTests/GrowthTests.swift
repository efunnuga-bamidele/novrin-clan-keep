import Foundation
import Testing
@testable import KeepCore

/// Buying more than the Keep provides for, selling, and more land.
@Suite struct GrowthTests {
    /// Stores full, by waiting.
    private func rich(_ r: inout Realm, _ clock: inout Double) { for _ in 0..<60 { clock += 28_000; r.pass(to: clock) } }
    private func village(_ level: Int = 1) throws -> (Realm, Double) {
        var r = Realm(), clock = 0.0
        r.pass(to: clock); rich(&r, &clock)
        while r.level < level { try r.raise(1); r.finishJobs(); rich(&r, &clock) }
        return (r, clock)
    }
    private func refused(_ e: Realm.Refusal, at: SourceLocation = #_sourceLocation, _ work: () throws -> Void) {
        do { try work(); Issue.record("done, not refused", sourceLocation: at) } catch { #expect(error as? Realm.Refusal == e, sourceLocation: at) }
    }
    private func full(_ b: Base, _ kinds: [Kind]) -> Base {
        var b = b, id = 1000
        for k in kinds { if let s = b.places(k).last { id += 1; b.buildings.append(Building(id: id, k, 1, at: s)) } }
        return b
    }

    @Test func whatCanBePaidCanBeBuilt() throws {
        var (r, clock) = try village()
        // A Keep of level 1 provides for none of these
        for k in [Kind.shock, .rockets, .kite, .gunpost, .sunglass, .works, .hut, .smithy] {
            let p = r.price(k), had = r.stone
            #expect(p.stone == k.price(1).stone * 3 / 2 && p.honey == k.price(1).honey * 3 / 2)
            try r.build(k, at: #require(r.base.places(k).first))
            #expect(r.stone == had - p.stone && r.isSound, "\(k)")
            rich(&r, &clock)
        }
        // Each more costs half the plain price more than the one before
        for n in 0..<5 {
            #expect(r.price(.nest).stone == 90 + 45 * n)
            guard r.whyNotBuild(.nest) == nil else { break }
            try r.build(.nest, at: #require(r.base.places(.nest).first)); rich(&r, &clock)
        }
        #expect(r.base.count(.nest) == 5 && r.isSound)
        // A second one would be of no use
        for k in [Kind.works, .smithy, .drill, .keep] { refused(.count) { try r.build(k, at: Spot(3, 3)) } }
        // The price of what the stores could never hold says so
        while r.price(.nest).stone <= r.stoneRoom { try r.build(.nest, at: #require(r.base.places(.nest).first)); rich(&r, &clock) }
        refused(.stores) { try r.build(.nest, at: Spot(3, 3)) }
    }
    @Test func sellingGivesHalfBack() throws {
        var (r, clock) = try village(3)
        let id = try r.build(.nest, at: Spot(5, 5)); rich(&r, &clock)
        try r.raise(id)
        refused(.work) { try r.sell(id) }
        r.finishJobs(); rich(&r, &clock)
        let had = r.stone, nests = r.base.count(.nest)
        let worth = try r.sell(id)
        // 90 and 198 stone were paid
        #expect(worth == Purse(stone: 144) && r.stone == had + 144 && r.base.count(.nest) == nests - 1 && r.isSound)
        refused(.unknown) { try r.sell(id) }
        #expect(r.base.fits(.nest, at: Spot(5, 5)))
        refused(.last) { try r.sell(1) }
        for k in [Kind.quarry, .hive, .green, .drill] { let b = try #require(r.base.buildings.first { $0.kind == k }); refused(.last) { try r.sell(b.id) } }
        // A second quarry may go, the last may not
        let second = try r.build(.quarry, at: #require(r.base.places(.quarry).first))
        try r.sell(2)
        refused(.last) { try r.sell(second) }
    }
    /// At every Keep level, for every kind and level: less comes back than was paid.
    @Test func sellingNeverBringsGain() throws {
        for level in [1, 4, 8] {
            let (r, _) = try village(level)
            for k in Kind.buildings where k != .keep {
                let w = Realm.worth(Building(id: 1, k, 1, at: Spot(3, 3))), p = r.price(k)
                #expect(w.stone <= p.stone && w.honey <= p.honey && w.stone + w.honey < p.stone + p.honey)
                for l in 2...Rules.top { let more = Realm.worth(Building(id: 1, k, l, at: Spot(3, 3))), q = k.price(l); #expect(more.stone - w.stone <= (2...l).reduce(0) { $0 + k.price($1).stone } && more.honey >= w.honey && q.time > 0) }
            }
        }
    }
    @Test func whatTheArmyNeedsIsNotSold() throws {
        var (r, clock) = try village(4)
        let green = try r.build(.green, at: #require(r.base.places(.green).first)); rich(&r, &clock)
        while r.whyNotTrain(.spear) == nil { try r.train(.spear) }
        refused(.home) { try r.sell(green) }
        for _ in 0..<20 { r.dismiss(.spear) }
        try r.sell(green)
        #expect(r.isSound)
        rich(&r, &clock)
        let hut = try r.build(.hut, at: #require(r.base.places(.hut).first)); rich(&r, &clock)
        try r.train(.balm)
        refused(.home) { try r.sell(hut) }
        r.dismiss(.balm); try r.sell(hut)
        #expect(r.isSound && r.whyNotTrain(.balm) == .hut)
        rich(&r, &clock)
        let works = try r.build(.works, at: #require(r.base.places(.works).first)); rich(&r, &clock)
        let smithy = try r.build(.smithy, at: #require(r.base.places(.smithy).first)); rich(&r, &clock)
        try r.train(.gunner)
        refused(.school) { try r.sell(works) }
        r.dismiss(.gunner)
        try r.raise(.gunner)
        refused(.forging) { try r.sell(works) }
        refused(.forging) { try r.sell(smithy) }
        r.finishJobs()
        refused(.ranks) { try r.sell(smithy) }
        try r.sell(works)
        #expect(r.isSound && r.ranks[Troop.gunner.number] == 2)
    }
    @Test func landGrowsAndKeepsEverything() throws {
        var (r, clock) = try village(Rules.top)
        refused(.stores) { var poor = Realm(); try poor.enlarge() }
        try r.build(.wall, at: Spot(3, 3)); try r.build(.wall, at: Spot(28, 28))
        for n in 1...Base.mostGrown {
            while r.whyNotEnlarge == .stores {
                if let low = r.base.buildings.first(where: { [.stoneyard, .cellar].contains($0.kind) && $0.level < Rules.top }) { rich(&r, &clock); try r.raise(low.id); r.finishJobs(); continue }
                try r.build(.stoneyard, at: #require(r.base.places(.stoneyard).first)); rich(&r, &clock); try r.build(.cellar, at: #require(r.base.places(.cellar).first)); rich(&r, &clock) }
            rich(&r, &clock)
            let old = r.base, price = try #require(r.landPrice), had = r.stone
            refused(.place) { try r.build(.wall, at: Spot(old.land.lowerBound - 1, 5)) }
            try r.enlarge()
            #expect(r.stone == had - price.stone && r.base.grown == n && r.base.land.count == 26 + 4 * n && r.base.buildings == old.buildings && r.base.walls == old.walls)
            // Into all four new corners
            rich(&r, &clock)
            let a = r.base.land.lowerBound, b = r.base.land.upperBound - 1
            for s in [Spot(a, a), Spot(a, b), Spot(b, a), Spot(b, b)] { try r.build(.wall, at: s) }
            let again = try JSONDecoder().decode(Realm.self, from: JSONEncoder().encode(r))
            #expect(again == r && again.isSound && r.isSound)
            // A plan may use the new land, but not bring some of its own
            var plan = r.base
            plan.grown -= 1
            refused(.unknown) { try r.take(plan: plan) }
        }
        #expect(r.landPrice == nil && r.whyNotEnlarge == .land && r.base.land == -21..<53)
        refused(.land) { try r.enlarge() }
    }
    /// A village that was never enlarged is written as 0.4.0 wrote it, so both can read it.
    @Test func oldVillagesStayReadable() throws {
        let old = #"{"buildings":[{"at":{"x":14,"y":14},"id":1,"kind":"keep","level":1}],"wallLevel":1,"walls":[100,923]}"#
        let b = try JSONDecoder().decode(Base.self, from: Data(old.utf8)), e = JSONEncoder()
        e.outputFormatting = .sortedKeys
        #expect(b.grown == 0 && b.walls == [Spot(4, 3), Spot(27, 28)] && b.isSound)
        #expect(try String(decoding: e.encode(b), as: UTF8.self) == old)
        for n in [-1, Base.mostGrown + 1, 99] { #expect(throws: DecodingError.self) { try JSONDecoder().decode(Base.self, from: Data(old.replacingOccurrences(of: #""wallLevel""#, with: #""grown":\#(n),"wallLevel""#).utf8)) } }
    }
    @Test func placesAreThoseThatFit() {
        var b = full(Realm().base, [.nest, .green, .wall, .hut])
        b.walls = [Spot(8, 8), Spot(20, 9)]
        for n in [0, 2, 4] {
            b.grown = n
            for k in [Kind.wall, .nest, .green, .keep] {
                let all = b.grid.squares.flatMap { y in b.grid.squares.map { Spot($0, y) } }
                #expect(b.places(k) == all.filter { b.fits(k, at: $0) }, "\(k) \(n)")
                #expect(b.places(.nest, without: 2) == all.filter { b.fits(.nest, at: $0, without: 2) })
            }
        }
    }
    /// From all sides of the largest land: raiders land on its edge, find their way, and the battle is the same a second time.
    @Test(arguments: [1, 2, 4]) func raidersComeOverTheNewLand(_ n: Int) throws {
        var b = Campaign.villages[11].base
        b.grown = n
        let low = b.land.lowerBound
        b = full(b, [.quarry, .hive, .stoneyard, .nest])
        for v in low..<(low + 10) { b.walls.insert(Spot(v, low)); b.walls.insert(Spot(low, v)) }
        #expect(b.isSound && b.buildings.contains { $0.at.x > 28 || $0.at.y > 28 })
        let f = Force(keep: 8)
        var falls = 0
        for side in 0..<16 {
            let spot = try #require(Captain.spot(b, side)), g = b.grid
            #expect(g.contains(x: spot.0, y: spot.1))
            let s = Setup(base: b, army: f.army(side % 2 == 0 ? 0 : 3), ranks: f.ranks, helpLevel: f.helpLevel), fight = Captain.fight(s, .init(side: side, width: 4))
            #expect(fight.isOver && fight.fighters.allSatisfy { g.contains(x: $0.x, y: $0.y) })
            falls += fight.outcome.all ? 1 : 0
            let again = Replay(fight).battle(at: Rules.longest)
            #expect(again.outcome == fight.outcome && again.step == fight.step && Replay(fight).isSound)
        }
        #expect(falls >= 12, "\(falls)")
    }
    /// The largest village there may be still runs far faster than it is watched.
    @Test func theLargestVillageIsQuick() {
        var b = Base(buildings: [Building(id: 1, .keep, 8, at: Spot(14, 14))], grown: 4)
        for n in 2...200 { let k: Kind = n % 2 == 0 ? .nest : .gunpost; if let s = b.places(k).dropFirst(n * 3 % 40).first { b.buildings.append(Building(id: n, k, 1, at: s)) } }
        for s in b.places(.wall).prefix(800) { b.walls.insert(s) }
        #expect(b.isSound && b.buildings.count == 200 && b.walls.count > 500)
        let f = Force(keep: 8), begun = ContinuousClock.now
        let fight = Captain.fight(Setup(base: b, army: f.army(0), ranks: f.ranks, helpLevel: 8), .init(side: 3, width: 5))
        let took = ContinuousClock.now - begun
        print("largest village: \(fight.step) steps in \(took)")
        #expect(fight.isOver && took < .seconds(Double(fight.step) / Double(Rules.second)))
    }
    @Test func theElderAsksForLandWhenThereIsNoRoom() throws {
        var (r, clock) = try village(3)
        // Walls everywhere: nothing larger than a wall finds a place
        while let s = r.base.places(.nest).first, r.base.walls.count < 700 { try r.build(.wall, at: s); if r.stone < 200 { rich(&r, &clock) } }
        rich(&r, &clock)
        while r.whyNotTrain(.spear) == nil, r.army.count < 3 { try r.train(.spear) }
        if r.base.count(.nest) == 0 { let w = r.base.walls.filter { $0.x < 5 && $0.y < 5 }; w.forEach { r.removeWall($0) }; try r.build(.nest, at: Spot(3, 3)) }
        rich(&r, &clock)
        #expect(r.whyNotEnlarge == nil && r.advice.what == .land, "\(r.advice)")
    }
    /// A village as a file could hold it.
    private func from(_ base: Base, stone: Int, honey: Int, army: Army = Army()) throws -> Realm {
        func object(_ v: some Encodable) throws -> Any { try JSONSerialization.jsonObject(with: JSONEncoder().encode(v)) }
        var all = try #require(try object(Realm()) as? [String: Any])
        all["base"] = try object(base); all["army"] = try object(army); all["stone"] = stone; all["honey"] = honey
        return try JSONDecoder().decode(Realm.self, from: JSONSerialization.data(withJSONObject: all))
    }
    /// However many greens and huts there are, the army stays as large as a battle and its file can hold.
    @Test func theLargestArmyCanBeSavedInARaid() throws {
        var b = Realm().base
        b.grown = Base.mostGrown
        for n in 0..<60 { if let s = b.places(.green).first { b.buildings.append(Building(id: 1000 + n, n < 48 ? .green : .hut, n < 48 ? 1 : 8, at: s)) } }
        var r = try from(b, stone: Realm.most, honey: Realm.most)
        #expect(r.troopRoom == 400 && r.helpRoom == 40)
        #expect(r.whyNotBuild(.green) == .army && r.whyNotBuild(.hut) == .army)
        while r.whyNotTrain(.spear) == nil { try r.train(.spear) }
        while r.whyNotTrain(.balm) == nil { try r.train(.balm) }
        #expect(r.army.count == 400 && r.army.helpRoom == 40 && r.whyNotTrain(.spear) == .army && r.whyNotTrain(.balm) == .army)
        // Greens beyond the limit can go; those the army needs cannot
        while let g = r.base.buildings.last(where: { $0.kind == .green && r.whyNotSell($0.id) == nil }) { try r.sell(g.id) }
        #expect(r.troopRoom == 400)
        var battle = Battle(try #require(r.setup(.village(1))))
        for _ in 0..<400 { battle.give(.land(.spear), x: 500, y: 500) }
        #expect(battle.orders.count == 400 && Replay(battle).isSound)
        let isBegun = r.begin(.village(1), battle)
        #expect(isBegun && r.raid?.replay.isSound == true && r.army.isSound)
    }
    @Test func theElderNeverAsksForANestWithoutRoom() throws {
        var b = Realm().base
        b.buildings.removeAll { $0.kind == .nest }
        while let s = b.places(.nest).first { b.walls.insert(s) }
        #expect(try from(b, stone: 400, honey: 0).advice.what == .wait)
        let keep = b.buildings.firstIndex { $0.kind == .keep }!
        b.buildings[keep].level = 8
        #expect(try from(b, stone: 1200, honey: 600).advice.what == .land)
    }
    /// More crews raise more at once, up to eight, and each costs twice as much as the one before.
    @Test func crewsAreHired() throws {
        var (r, clock) = try village(4)
        #expect(r.crews == 2 && r.crewsFree == 2)
        let price = try #require(r.crewPrice), had = (r.stone, r.honey)
        try r.hire()
        #expect(r.crews == 3 && r.stone == had.0 - price.stone && r.honey == had.1 - price.honey && r.crewPrice?.honey == 2 * price.honey && r.isSound)
        rich(&r, &clock)
        for b in r.base.buildings.filter({ r.whyNotRaise($0.id) == nil }).prefix(3) { try r.raise(b.id) }
        #expect(r.crewsFree == 0 && r.isSound)
        let next = try #require(r.base.buildings.first { $0.level < 4 && r.job($0.id) == nil })
        refused(.crews) { try r.raise(next.id) }
        let again = try JSONDecoder().decode(Realm.self, from: JSONEncoder().encode(r))
        #expect(again == r && again.isSound && again.crews == 3)
        var all = try from(r.base, stone: Realm.most, honey: Realm.most)
        while all.whyNotHire == nil { try all.hire() }
        #expect(all.crews == Realm.mostCrews && all.whyNotHire == .crewsAll && all.isSound)
    }
    /// Crews get quicker with what they have raised. A village from before counts what stands there.
    @Test func crewsLearn() throws {
        var (r, clock) = try village(3)
        let text = String(decoding: try JSONEncoder().encode(Realm()), as: UTF8.self)
        #expect(!text.contains("hands") && Realm().worksDone == 0 && Realm().skill == 0 && Realm().time(100) == 100)
        let before = r.worksDone, b = try #require(r.base.buildings.first { r.whyNotRaise($0.id) == nil })
        try r.raise(b.id); r.finishJobs(); rich(&r, &clock)
        #expect(r.worksDone == before + 1)
        #expect(try from(r.base, stone: 0, honey: 0).worksDone == r.base.buildings.reduce(0) { $0 + $1.level - 1 })
        for (n, s) in Realm.skills.enumerated() where n > 0 { #expect(s > Realm.skills[n - 1]) }
        var big = r.base
        for n in big.buildings.indices { big.buildings[n].level = 3 }
        let old = try from(big, stone: 0, honey: 0)
        #expect(old.skill >= 1 && old.time(100) == 100 - 8 * old.skill)
    }
}
