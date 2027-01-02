import Foundation
import Testing
@testable import KeepCore

/// Air defence, mines, rays, electric fences and water in a fight.
@Suite struct WorldBattleTests {
    /// The Keep far away at 24, 24, and whatever is wanted besides.
    private func base(_ more: [(Kind, Int, Int)] = [], walls: [Spot] = [], live: Bool = false, ground: [Spot: Ground] = [:], keep: Spot = Spot(24, 24)) -> Base {
        var b = Base(buildings: [Building(id: 1, .keep, 1, at: keep)] + more.enumerated().map { Building(id: $0 + 2, $1.0, 1, at: Spot($1.1, $1.2)) }, walls: Set(walls))
        b.ground = ground
        if live { b.live = b.walls }
        return b
    }
    private func battle(_ b: Base, _ landing: [(Troop, Int, Int)], rank: Int = 1) -> Battle {
        #expect(b.isSound)
        var army = Army()
        for l in landing { army[l.0] += 1 }
        var f = Battle(Setup(base: b, army: army, ranks: Troop.allCases.map { _ in rank }, helpLevel: 1))
        for (t, x, y) in landing { let no = f.give(.land(t), x: x, y: y); #expect(no == nil) }
        return f
    }
    private func run(_ b: inout Battle, _ steps: Int) { for _ in 0..<steps { b.advance() } }
    private func lost(_ b: Battle) -> [Int] { b.fighters.map { $0.most - $0.health } }

    // The defence stands at 11, 11 (its middle)
    @Test(arguments: [Kind.flak, .missiles]) func airDefenceShootsOnlyFlyers(_ k: Kind) {
        // The walker is nearer, and is never aimed at
        var b = battle(base([(k, 10, 10)]), [(.bull, 9500, 5000), (.owl, 8500, 5000)])
        b.advance()
        #expect(b.pieces[1].aims == 1)
        run(&b, 30)
        #expect(lost(b)[0] == 0 && lost(b)[1] > 0)
        // Walkers alone bring it down, and that is the star for the defences
        var w = battle(base([(k, 10, 10)]), (0..<12).map { (.spear, 7000 + $0 * 100, 5000) })
        while !w.isOver, !w.outcome.defences { w.advance() }
        #expect(w.outcome.defences && !w.outcome.keep && lost(w).allSatisfy { $0 == 0 })
    }
    @Test func flakBurstsAmongFlyersAndAMissileHitsOneVeryHard() {
        func hit(_ k: Kind, _ steps: Int) -> [Int] { var b = battle(base([(k, 10, 10)]), [(.owl, 11_000, 4000), (.owl, 11_500, 4000), (.bull, 11_200, 4000)], rank: 8); run(&b, steps); return lost(b) }
        #expect(hit(.flak, 7) == [20, 20, 0])
        #expect(hit(.missiles, 17).sorted() == [0, 0, 180])
    }
    @Test func aRadarLetsOthersReachAFifthFarther() {
        // The nest reaches 7 squares, with a Radar near 8.4; two are no better than one
        func isHit(_ y: Int, _ more: [(Kind, Int, Int)]) -> Bool { var b = battle(base([(.nest, 10, 14)] + more), [(.storm, 11_000, y)]); b.advance(); return b.pieces[1].aims != nil }
        #expect(isHit(8200, []) && !isHit(7000, []))
        #expect(isHit(7000, [(.radar, 13, 14)]) && !isHit(7000, [(.radar, 18, 14)]))
        #expect(!isHit(6400, [(.radar, 13, 14), (.radar, 8, 14)]))
    }
    @Test func inTheLightEverybodyTakesAQuarterMore() {
        func first(_ t: Troop, _ more: [(Kind, Int, Int)]) -> Int {
            var b = battle(base([(.nest, 10, 10)] + more), [(t, 11_000, 5000)])
            while lost(b)[0] == 0, b.step < 100 { b.advance() }
            return lost(b)[0]
        }
        for t in [Troop.bull, .owl] {
            #expect(first(t, []) == 17 && first(t, [(.searchlight, 13, 10)]) == 21 && first(t, [(.searchlight, 13, 10), (.searchlight, 7, 10)]) == 21)
            #expect(first(t, [(.searchlight, 13, 20)]) == 17)
        }
    }
    @Test func aMineGoesOffOnceUnderWalkersAndCountsForNothing() {
        let mined = base([(.mine, 10, 10)], keep: Spot(14, 9))
        var b = battle(mined, [(.bull, 8500, 10_500), (.bull, 8500, 11_000)])
        var bursts = 0
        for _ in 0..<400 { b.advance(); for case .burst(.mine, _, _) in b.events { bursts += 1 } }
        #expect(bursts == 1 && lost(b) == [60, 60] && b.pieces.last!.kind == .mine && !b.pieces.last!.isUp && b.outcome.share == 0)
        var o = battle(mined, [(.owl, 8500, 10_500)])
        run(&o, 200)
        #expect(lost(o) == [0] && o.pieces.last!.isUp)
        // Nobody is told where it lies, no blow and no roots find it, and all is all without it
        #expect(mined.landing == base(keep: Spot(14, 9)).landing)
        var all = battle(mined, (0..<20).map { (.owl, 20_000 + $0 * 50, 16_000) }, rank: 8)
        while !all.isOver { all.advance() }
        #expect(all.outcome.all && all.outcome.defences && all.outcome.share == 100 && all.outcome.stars == 3 && all.pieces.last!.isUp)
    }
    @Test func aMortarThrowsFarOverWallsButNotNear() {
        // The mortar stands at 21, 21 behind a wall; 13 squares away, only walkers feel it
        var b = battle(base([(.mortar, 20, 20)], walls: (16...23).map { Spot($0, 17) }), [(.tank, 21_000, 8500), (.tank, 21_500, 8500), (.owl, 21_000, 8000)])
        run(&b, 36)
        #expect(lost(b) == [32, 32, 0])
        var near = battle(base([(.mortar, 20, 20)]), [(.bull, 18_500, 21_000)])
        run(&near, 120)
        #expect(lost(near) == [0] && near.pieces[1].health < near.pieces[1].most)
    }
    @Test func aRayGoesThroughEverybodyInItsLine() {
        var b = battle(base([(.laser, 10, 10)]), [(.bull, 11_000, 8400), (.owl, 11_000, 6000), (.bull, 11_200, 5000), (.bull, 13_000, 6000), (.bull, 11_000, 15_000), (.bull, 11_000, 2500)])
        b.advance()
        #expect(lost(b) == [22, 22, 22, 0, 0, 0] && b.shots.contains { $0.kind == .ray })
    }
    @Test func anElectricFenceStrikesBackAtCloseRangeOnly() {
        func hurtBy(_ live: Bool, _ t: Troop) -> (Int, Bool) {
            let ring = (20...29).flatMap { n in [Spot(n, 20), Spot(n, 28), Spot(20, n), Spot(28, n)] }.filter { $0.x <= 28 && $0.y <= 28 }
            var b = battle(base(walls: ring, live: live, keep: Spot(23, 23)), [(t, 16_000, 24_500)])
            for _ in 0..<700 where b.pieces.allSatisfy({ $0.kind != .wall || $0.isUp }) { b.advance() }
            return (lost(b)[0], b.pieces.contains { $0.kind == .wall && $0.health < $0.most })
        }
        #expect(hurtBy(false, .bull) == (0, true))
        // 300 health, 24 a blow: thirteen blows, and a stroke for each
        #expect(hurtBy(true, .bull) == (13 * 12, true))
        // Flyers and shooters go free, and the Ram Crew opens it
        #expect(hurtBy(true, .owl).0 == 0 && hurtBy(true, .slinger).0 == 0 && hurtBy(true, .ram).1)
    }

    // MARK: Water

    private func river(_ x: Int, _ ys: ClosedRange<Int> = 3...28, bridge: Int? = nil) -> [Spot: Ground] {
        var g: [Spot: Ground] = [:]
        for y in ys { for d in 0..<2 { g[Spot(x + d, y)] = y == bridge ? .bridge : .water } }
        return g
    }
    /// The steps until the troop has come to x, and whether it got wet.
    private func cross(_ t: Troop, _ g: [Spot: Ground], to x: Int = 17_000) -> (steps: Int, isWet: Bool) {
        var b = battle(base(ground: g, keep: Spot(24, 14)), [(t, 6500, 16_500)]), isWet = false
        while !b.isOver, b.fighters[0].x < x { b.advance(); if g[Spot(b.fighters[0].x / 1000, b.fighters[0].y / 1000)] == .water { isWet = true } }
        return (b.step, isWet)
    }
    @Test func walkersWadeSlowlyAndFlyersDoNotCare() {
        let dry = cross(.spear, [:]).steps, wet = cross(.spear, river(12))
        // Two squares at two fifths of the pace: three squares more, at 85 a step
        #expect(wet.isWet && (28...44).contains(wet.steps - dry))
        #expect(cross(.owl, river(12)).steps == cross(.owl, [:]).steps)
        let road = Dictionary(uniqueKeysWithValues: (4...20).map { (Spot($0, 16), Ground.road) })
        #expect(cross(.spear, road).steps == dry)
    }
    @Test func walkersTakeABridgeOrGoRoundWhenItIsNotMuchLonger() {
        #expect(!cross(.spear, river(12, bridge: 17)).isWet)
        #expect(!cross(.spear, river(12, 15...28)).isWet)
        #expect(cross(.spear, river(12, bridge: 27)).isWet)
    }
    @Test func nobodyLandsOnWaterAndNobodyIsStuckInIt() {
        let g = river(12, bridge: 17)
        var b = Battle(Setup(base: base(ground: g), army: Army([.owl: 2]), ranks: Troop.allCases.map { _ in 1 }, helpLevel: 1))
        #expect(b.give(.land(.owl), x: 12_500, y: 10_500) == .place && b.give(.land(.owl), x: 12_500, y: 17_500) == nil)
        // A lake over the whole land: everybody still comes to the Keep
        var lake: [Spot: Ground] = [:]
        for x in 3..<29 { for y in 3..<29 where !(13...18).contains(x) || !(13...18).contains(y) { lake[Spot(x, y)] = .water } }
        for t in Troop.allCases where t != .herb && t != .ram {
            var b = battle(base(ground: lake, keep: Spot(14, 14)), [(t, 1500, 1500)], rank: 8)
            while !b.isOver, b.pieces[0].health == b.pieces[0].most { b.advance() }
            #expect(b.pieces[0].health < b.pieces[0].most, "\(t)")
        }
    }

    /// Everything new in one village, and any army: it ends, and is the same when seen again.
    @Test func aFightWithAllOfItEndsAndCanBeSeenAgain() throws {
        var b = Campaign.villages[9].base
        b.ground = river(3, 3...28, bridge: 16)
        for k in [Kind.flak, .missiles, .radar, .searchlight, .mortar, .laser, .mine, .mine, .mine] { let p = try #require(b.places(k).last); b.buildings.append(Building(id: 100 + b.buildings.count, k, 1, at: p)) }
        b.live = b.walls
        #expect(b.isSound)
        let f = Force(keep: 6)
        for m in Force.mixes.indices {
            let fight = Captain.fight(Setup(base: b, army: f.army(m), ranks: f.ranks, helpLevel: 1), .init(side: m, width: 4))
            let read = try JSONDecoder().decode(Replay.self, from: JSONEncoder().encode(Replay(fight)))
            #expect(fight.isOver && fight.step <= Rules.longest && read.isSound && read.battle(at: Rules.longest).print == fight.print)
        }
    }
}
