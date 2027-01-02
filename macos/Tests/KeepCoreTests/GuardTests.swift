import Foundation
import Testing
@testable import KeepCore

private func base(_ more: [(Kind, Int, Int, Int)] = [], level: Int = 3, walls: [Spot] = []) -> Base {
    Base(buildings: [Building(id: 1, .keep, level, at: Spot(14, 14))] + more.enumerated().map { Building(id: $0 + 2, $1.0, $1.1, at: Spot($1.2, $1.3)) }, walls: Set(walls))
}
private func battle(_ b: Base, _ army: Army, _ guards: [Post], might: Int = 100) -> Battle {
    Battle(Setup(base: b, army: army, ranks: Troop.allCases.map { _ in 1 }, helpLevel: 1, might: might, guards: guards))
}
private func run(_ b: inout Battle, _ steps: Int, _ each: (Battle) -> Void = { _ in }) { for _ in 0..<steps where !b.isOver { b.advance(); each(b) } }

@Suite struct GuardTests {
    @Test func withoutAGuardNothingIsWrittenAndOldFilesRead() throws {
        let s = Setup(base: base(), army: Army([.spear: 3]), ranks: Troop.allCases.map { _ in 1 }, helpLevel: 1)
        let d = try JSONEncoder().encode(s)
        #expect(!String(decoding: d, as: UTF8.self).contains("guards"))
        #expect(try JSONDecoder().decode(Setup.self, from: d).guards == nil)
        var t = s
        t.guards = [Post(.car, rank: 2, count: 3, from: 1)]
        #expect(try JSONDecoder().decode(Setup.self, from: JSONEncoder().encode(t)) == t && t.isSound)
        t.guards = [Post(.car, rank: 2, count: Rules.mostGuards + 1, from: 1)]
        #expect(!t.isSound)
    }
    /// A damaged file may name the Armed Car where only trained troops belong.
    @Test func nobodyTrainsOrSendsTheArmedCar() throws {
        var b = battle(base(), Army([.spear: 3]), [])
        b.give(.land(.spear), x: 16_500, y: 8_500)
        b.advance()
        var w = Replay(b)
        #expect(w.isSound && !w.orders.isEmpty)
        w.orders[0].what = .land(.car)
        #expect(!w.isSound)
        var r = Realm()
        r.base = base([(.motorpool, 1, 19, 19), (.smithy, 2, 7, 7), (.drill, 2, 7, 19), (.quarry, 1, 3, 3), (.hive, 1, 3, 7), (.green, 1, 3, 11)], level: 8)
        r.giveBack(Kind.Price(stone: 100_000, honey: 100_000))
        try r.raise(.spear)
        #expect(r.isSound)
        let file = String(decoding: try JSONEncoder().encode(r), as: UTF8.self), bad = file.replacingOccurrences(of: #""troop":{"_0":"spear"}"#, with: #""troop":{"_0":"car"}"#)
        #expect(bad != file)
        #expect(try !JSONDecoder().decode(Realm.self, from: Data(bad.utf8)).isSound)
    }
    @Test func aGuardComesOutStrikesAndGoesHome() {
        var b = battle(base(), Army([.spear: 1]), [Post(.bull, rank: 3, count: 2, from: 1)]), seen = Set<String>()
        let home = b.guards.map { [$0.x, $0.y] }
        b.give(.land(.spear), x: 16_500, y: 8_500)
        // Somebody far away keeps the battle going
        run(&b, 400) { b in for e in b.events { switch e { case .guardOut: seen.insert("out"); case .guardBlow: seen.insert("blow"); case .beaten: seen.insert("beaten"); default: break } } }
        #expect(seen == ["out", "blow", "beaten"])
        var c = battle(base(), Army([.spear: 2]), [Post(.bull, rank: 3, count: 2, from: 1)]), isBack = false
        c.give(.land(.spear), x: 16_500, y: 8_500)
        run(&c, 900) { b in for case .guardHome in b.events { isBack = true } }
        #expect(isBack && c.guards.map { [$0.x, $0.y] } == home && c.guards.allSatisfy { !$0.isOut })
    }
    /// A village whose land has grown to its end, and a raider in the farthest corner of it.
    private func far(_ raider: Troop, _ guards: [Post], roads: [Spot] = [], more: [Building] = [], might: Int = 100) -> Battle {
        var v = Base(buildings: base().buildings + more, walls: [], grown: Base.mostGrown)
        for s in roads { v.ground[s] = .road }
        var b = battle(v, Army([raider: 2]), guards, might: might)
        let corner = v.grid.low * 1000 + 500
        #expect(b.give(.land(raider), x: corner, y: corner) == nil)
        return b
    }
    @Test func everybodyGoesToTheFarEdgeAsSoonAsRaidersLandAndNobodyLeavesTheLand() {
        for t in [Troop.copter, .jet, .owl, .car, .tank, .spear] {
            var b = far(.bull, [Post(t, rank: Rules.top, count: 1, from: 1)]), isThere = false
            b.advance()
            #expect(b.guards[0].isOut, "\(t)")
            // The raider walks to the village; its guard must meet it out there, not at home
            run(&b, 1200) { b in
                #expect(b.grid.contains(x: b.guards[0].x, y: b.guards[0].y))
                for case .guardBlow in b.events where Battle.square(b.guards[0].x - b.guards[0].homeX, b.guards[0].y - b.guards[0].homeY) > 8000 * 8000 { isThere = true }
            }
            #expect(isThere, "\(t)")
        }
    }
    @Test func aFlyerReachesRaidersAtTheEdgeWhileTheyAreStillThere() {
        var b = far(.bull, [Post(.copter, rank: 3, count: 1, from: 1)], might: 1000), at = -1
        let low = b.grid.low * 1000
        run(&b, 500) { b in for case .guardBlow in b.events where at < 0 { at = b.fighters[0].x - low } }
        #expect(at >= 0 && at < 20_000)
    }
    @Test func theyShareTheRaidersAmongThem() {
        var b = battle(base(), Army([.bull: 4]), [Post(.spear, rank: 1, count: 8, from: 1)], might: 1000)
        for n in 0..<4 { b.give(.land(.bull), x: 6500 + n * 1000, y: 1500) }
        run(&b, 11)
        #expect(Set(b.guards.map(\.target)).count == 4)
        #expect((0..<4).allSatisfy { t in b.guards.count { $0.target == t } == 2 })
    }
    @Test func carsTakeTheWayOverRoadsWhereItIsQuicker() {
        // The raider stays out there with a house. A road that does not lead straight there: up from the Keep, and along the edge
        let low = Grid(grown: Base.mostGrown).low
        let road = (low...15).flatMap { [Spot($0, 12), Spot($0, 13), Spot(low, $0), Spot(low + 1, $0)] }
        func drive(_ roads: [Spot]) -> (steps: Int, onRoad: Int) {
            var b = far(.slinger, [Post(.car, rank: 1, count: 1, from: 1)], roads: roads, more: [Building(id: 2, .house, 8, at: Spot(low + 5, low + 5))], might: 10), n = 0, on = 0
            let all = Set(roads)
            while !b.events.contains(where: { if case .guardBlow = $0 { true } else { false } }), n < 900 {
                b.advance(); n += 1
                if all.contains(Spot(Int((Double(b.guards[0].x) / 1000).rounded(.down)), Int((Double(b.guards[0].y) / 1000).rounded(.down)))) { on += 1 }
            }
            return (n, on)
        }
        let with = drive(road), without = drive([])
        #expect(with.steps < without.steps && with.onRoad * 2 > with.steps, "\(with) \(without)")
    }
    @Test func raidersStrikeBackExceptRamCrews() {
        for (t, strikes) in [(Troop.spear, true), (.gunner, true), (.jet, true), (.ram, false)] {
            var b = battle(base(level: 8), Army([t: 2]), [Post(.bull, rank: 8, count: 4, from: 1)], might: 400), isHurt = false
            b.give(.land(t), x: 16_500, y: 2_500)
            // Until it is at a building, where a Ram Crew goes off beside guards
            for _ in 0..<200 where b.fighters[0].isUp { b.advance(); if b.fighters[0].isUp, b.guards.contains(where: { $0.health < $0.most }) { isHurt = true } }
            #expect(isHurt == strikes, "\(t)")
        }
    }
    @Test func towersSpareGuardsWhoStandAroundTheirTarget() {
        // A raider who cannot hurt anybody, so every wound would be from a tower
        let towers: [(Kind, Int, Int, Int)] = [(.thrower, 8, 12, 20), (.nest, 8, 18, 20), (.shock, 8, 15, 20), (.mortar, 8, 21, 20), (.rockets, 8, 9, 20), (.laser, 8, 21, 16), (.bramble, 8, 9, 16)]
        let all = [Post(.spear, rank: 1, count: 12, from: 1), Post(.copter, rank: 1, count: 4, from: 1)]
        var b = Battle(Setup(base: base(towers, level: 8), army: Army([.herb: 8, .spear: 1]), ranks: Troop.allCases.map { _ in Rules.top }, helpLevel: 1, might: 1000, guards: all)), bursts = 0
        for _ in 0..<8 { b.give(.land(.herb), x: 15_500, y: 25_500) }
        run(&b, 300) { b in
            for case .burst(_, let x, let y) in b.events where b.guards.contains(where: { Battle.square($0.x - x, $0.y - y) < 1300 * 1300 }) { bursts += 1 }
        }
        #expect(bursts > 3 && b.guards.allSatisfy { $0.health == $0.most })
    }
    @Test func guardsPassTheirOwnWallsAndGoRoundBuildings() {
        let ring = (11...20).flatMap { n in [Spot(n, 11), Spot(n, 20), Spot(11, n), Spot(20, n)] }
        var b = battle(base([(.house, 1, 14, 7), (.house, 1, 16, 7)], walls: ring), Army([.slinger: 1]), [Post(.spear, rank: 8, count: 1, from: 1)], might: 1000)
        b.give(.land(.slinger), x: 16_000, y: 3_500)
        var isOutside = false
        run(&b, 300) { b in
            let g = b.guards[0], s = Spot(g.x / 1000, g.y / 1000)
            if s.y < 11 { isOutside = true }
            #expect(!b.pieces.contains { $0.isUp && $0.kind != .wall && $0.kind != .keep && Building.spots($0.kind, $0.at).contains(s) })
        }
        #expect(isOutside && b.pieces.allSatisfy { $0.kind != .wall || $0.isUp })
    }
    @Test func theSplashOfRaidersHurtsGuards() {
        // Towers of the village beside its own guards
        var b = battle(base([(.thrower, 3, 12, 20), (.nest, 3, 18, 20), (.shock, 3, 15, 20)]), Army([.tank: 2]), [Post(.spear, rank: 1, count: 12, from: 1)])
        for _ in 0..<2 { b.give(.land(.tank), x: 16_500, y: 8_500) }
        var most = 0
        run(&b, 300) { b in most = max(most, b.events.count { if case .guardBeaten = $0 { true } else { false } }) }
        #expect(b.guards.contains { !$0.isUp } && most > 1)
    }
    @Test func onlyWeaponsThatShootReachFlyers() {
        #expect(!Troop.spear.reaches(.drone) && !Troop.tank.reaches(.jet) && Troop.slinger.reaches(.owl) && Troop.owl.reaches(.copter) && Troop.car.reaches(.jet) && Troop.spear.reaches(.car))
        for (t, isHurt) in [(Troop.spear, false), (.gunner, true), (.copter, true), (.jet, true)] {
            var b = battle(base(), Army([.owl: 1]), [Post(t, rank: 3, count: 6, from: 1)])
            b.give(.land(.owl), x: 16_500, y: 8_500)
            run(&b, 200)
            #expect((b.fighters[0].health < b.fighters[0].most) == isHurt, "\(t)")
        }
    }
    @Test func ambulancesHealGuardsAndTheHelpsOfRaidersDoNot() {
        func health(_ medics: Int, balm: Bool = false) -> Int {
            var b = battle(base(level: 8), Army([.gunner: 3], [.balm: 1]), [Post(.bull, rank: 3, count: 1, from: 1)] + (medics > 0 ? [Post(.medic, rank: 3, count: medics, from: 1)] : []), might: 100)
            for _ in 0..<3 { b.give(.land(.gunner), x: 16_500, y: 9_500) }
            run(&b, 60)
            if balm { b.give(.help(.balm), x: b.guards[0].x, y: b.guards[0].y) }
            run(&b, 60)
            return b.guards[0].health
        }
        #expect(health(2) > health(0))
        #expect(health(0, balm: true) <= health(0))
    }
    @Test func carsDriveFasterOnRoads() {
        func steps(_ road: Bool) -> Int {
            var v = base()
            if road { for x in 3..<29 { for y in 3..<13 { v.ground[Spot(x, y)] = .road } } }
            var b = battle(v, Army([.bull: 1]), [Post(.car, rank: 1, count: 1, from: 1)])
            b.give(.land(.bull), x: 16_500, y: 3_200)
            var n = 0
            while !b.events.contains(where: { if case .guardBlow = $0 { true } else { false } }), n < 500 { b.advance(); n += 1 }
            return n
        }
        #expect(steps(true) < steps(false))
    }
    @Test func theSameBattleEachTime() {
        func print() -> UInt64 { let b = Base(buildings: Endless.base(7, strength: 6).buildings, walls: Endless.base(7, strength: 6).walls, wallLevel: 6); return Realm.attack(on: b, stone: 9000, honey: 9000, heat: 100, guards: b.posts(Force(keep: 6, isModern: true).army(9), ranks: Troop.allCases.map { _ in 6 }) + [Post(.car, rank: 6, count: 5, from: 1)], 5).print }
        #expect(print() == print())
    }
    @Test func whatTheBuildingsSend() {
        func count(_ k: Kind, _ l: Int) -> [Troop: Int] { Dictionary(uniqueKeysWithValues: k.sends(l).map { ($0.troop, $0.count) }) }
        #expect(count(.hangar, 1) == [.copter: 1] && count(.hangar, 3) == [.copter: 2, .jet: 1])
        #expect(count(.motorpool, 4) == [.car: 3] && count(.motorpool, 5) == [.car: 3, .tank: 1])
        for l in 2...Rules.top { for k in [Kind.hangar, .motorpool] { #expect(k.sends(l).reduce(0) { $0 + $1.count } >= k.sends(l - 1).reduce(0) { $0 + $1.count }) } }
        #expect(!Troop.allCases.contains(.car) && Kind.motorpool.size == 3 && Kind.motorpool.group == .army)
        let b = base([(.hangar, 2, 4, 4), (.motorpool, 5, 20, 20)], level: 5)
        #expect(b.machines == [Post(.copter, rank: 5, count: 2, from: 2), Post(.car, rank: 5, count: 3, from: 3), Post(.tank, rank: 5, count: 1, from: 3)])
    }
    @Test func theArmyDefendsUnlessItIsToldNotToAndNobodyIsLost() throws {
        var r = Realm()
        while r.whyNotTrain(.spear) == nil { try r.train(.spear) }
        let army = r.army
        #expect(army.count > 0 && r.doesArmyDefend && r.guards.reduce(0) { $0 + $1.count } == army.count)
        #expect(!String(decoding: try JSONEncoder().encode(r), as: UTF8.self).contains("armyRests"))
        let heat = r.heat, begun = r.beginAttack(3), whole = try #require(begun)
        #expect(whole.setup.guards == r.guards && r.isSound && whole.isSound)
        let settled = r.settleAttack(), report = try #require(settled)
        #expect(r.army == army && r.heat == (report.outcome.keep ? max(25, heat - 12) : heat + Rules.warier))
        r.doesArmyDefend = false
        #expect(r.guards.isEmpty)
        #expect(try JSONDecoder().decode(Realm.self, from: JSONEncoder().encode(r)).doesArmyDefend == false)
        let alone = r.beginAttack(3)
        #expect(alone != nil && alone?.setup.guards == nil)
    }
    @Test func aGuardHoldsMoreOften() async {
        for k in [3, 5, 8] {
            let rows = await both(Array(0..<160)) { n in
                let b = Endless.base(n / 4 + 1, strength: k), f = Force(keep: k), g = b.posts(f.army(n % 11), ranks: f.ranks)
                func held(_ g: [Post]) -> Int { Realm.attack(on: b, stone: 0, honey: 0, heat: [55, 75, 100, 130][n % 4], guards: g, UInt64(n)).outcome.keep ? 0 : 1 }
                return [held([]), held(g)]
            }
            let without = rows.reduce(0) { $0 + $1[0] }, with = rows.reduce(0) { $0 + $1[1] }
            #expect(with >= without + 16, "Keep \(k): \(without) and \(with) of 160")
        }
    }
}
