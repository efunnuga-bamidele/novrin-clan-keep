import Foundation
import Testing
@testable import KeepCore

/// Helicopter, Fighter Jet, Ambulance and Engineer.
@Suite struct FleetTests {
    /// The Keep far away at 24, 24, and whatever is wanted besides.
    private func battle(_ more: [(Kind, Int, Int)] = [], walls: [Spot] = [], live: Bool = false, _ landing: [(Troop, Int, Int)]) -> Battle {
        var b = Base(buildings: [Building(id: 1, .keep, 1, at: Spot(24, 24))] + more.enumerated().map { Building(id: $0 + 2, $1.0, 1, at: Spot($1.1, $1.2)) }, walls: Set(walls)), army = Army()
        if live { b.live = b.walls }
        #expect(b.isSound)
        for l in landing { army[l.0] += 1 }
        var f = Battle(Setup(base: b, army: army, ranks: Troop.allCases.map { _ in 1 }, helpLevel: 1))
        for (t, x, y) in landing { let no = f.give(.land(t), x: x, y: y); #expect(no == nil) }
        return f
    }
    private func run(_ b: inout Battle, _ steps: Int) { for _ in 0..<steps { b.advance() } }
    private func lost(_ b: Battle) -> [Int] { b.fighters.map { $0.most - $0.health } }

    @Test func flakHitsAHelicopterAndAMortarDoesNot() {
        func hit(_ k: Kind, _ t: Troop) -> Bool { var b = battle([(k, 10, 10)], [(t, 11_000, 3000)]); run(&b, 80); return lost(b)[0] > 0 }
        #expect(hit(.flak, .copter) && hit(.flak, .jet))
        #expect(!hit(.mortar, .copter) && hit(.mortar, .bull))
    }
    @Test func aHelicopterShootsBurstsAtTheNearestDefence() {
        // The Quarry is nearer
        var b = battle([(.quarry, 10, 7), (.thrower, 10, 12)], [(.copter, 11_000, 4000)]), blows: [Int] = []
        while blows.count < 2, !b.isOver { b.advance(); if b.events.contains(where: { if case .blow = $0 { true } else { false } }) { blows.append(b.step) } }
        #expect(blows.count == 2 && blows[1] - blows[0] == 50)
        #expect(b.pieces[1].health == b.pieces[1].most && b.pieces[2].most - b.pieces[2].health == 60)
    }
    @Test(arguments: [Kind.flak, .nest]) func aJetStrikesAirDefenceFirstAndNeedsLongForTheNext(_ k: Kind) {
        // The Mortar is nearer, and does not shoot at flyers
        var b = battle([(.mortar, 10, 8), (k, 10, 14)], [(.jet, 11_000, 3000)]), blows: [Int] = [], far = 0
        while blows.count < 2, !b.isOver {
            b.advance()
            if b.events.contains(where: { if case .blow = $0 { true } else { false } }) { blows.append(b.step) }
            if blows.count == 1 { far = max(far, b.fighters[0].y) }
            if b.step == (blows.first ?? 999) + 60 { #expect(b.pieces[2].most - b.pieces[2].health == 230 && b.pieces[1].health == b.pieces[1].most) }
        }
        // One alone does not live long enough beside a Flak Gun
        #expect(blows.count == (k == .nest ? 2 : 1) && (k != .nest || blows[1] - blows[0] >= 120), "\(blows)")
        // Over it, and far on
        #expect(far > 24_000)
    }
    /// Also over land that was added to the left and above, and never beyond it.
    @Test func aJetTurnsAtTheEdgeOfTheLand() {
        for (x, y) in [(20_000, 20_000), (4000, 20_000), (20_000, 4000), (-7000, -7000), (39_000, 39_000)] {
            var b = Base(buildings: [Building(id: 1, .keep, 9, at: Spot(3, 3))]), army = Army()
            b.grown = 4; army[.jet] = 1
            var f = Battle(Setup(base: b, army: army, ranks: Troop.allCases.map { _ in 1 }, helpLevel: 1)), least = Int.max
            let no = f.give(.land(.jet), x: x, y: y)
            guard no == nil else { continue }
            for _ in 0..<900 where !f.isOver { f.advance(); let j = f.fighters[0]; least = min(least, j.x, j.y); #expect(b.grid.contains(x: j.x, y: j.y)) }
            if x == 20_000, y == 20_000 { #expect(least < -2000, "\(least)") }
        }
    }
    @Test func anAmbulanceHealsPeopleAndMachinesAndNeverAttacks() {
        var b = battle([(.bramble, 10, 10)], [(.tank, 10_500, 8300), (.spear, 11_300, 8500), (.medic, 11_000, 7000)]), healed = Set<Int>()
        for _ in 0..<60 { b.advance(); for case .heal(let n) in b.events { healed.insert(n) }; #expect(!b.events.contains { if case .blow(2) = $0 { true } else { false } }) }
        #expect(healed == [0, 1])
        #expect(Troop.medic.harm(1) > Troop.herb.harm(1))
        // Alone it is the end of the battle
        var alone = battle([], [(.medic, 11_000, 7000)])
        alone.advance()
        #expect(alone.isOver && !Army([.medic: 3]).canFight)
    }
    @Test func anEngineerOpensAnElectricFenceUnharmed() {
        // The Quarry is nearer than the fence
        let fence = (8...14).map { Spot($0, 12) }
        func open(_ t: Troop) -> (Int, Battle) {
            var b = battle([(.quarry, 10, 6)], walls: fence, live: true, [(t, 4000, 9000)])
            while !b.isOver, !b.pieces.contains(where: { $0.kind == .wall && !$0.isUp }), b.step < 1500 { b.advance() }
            return (b.step, b)
        }
        let (steps, b) = open(.engineer)
        #expect(steps < 250 && lost(b) == [0] && b.pieces[1].health == b.pieces[1].most, "\(steps)")
        // Somebody else, who finds only the fence in the way, is hurt by it
        var s = battle(walls: (23...28).flatMap { [Spot($0, 23), Spot($0, 28), Spot(23, $0), Spot(28, $0)] }, live: true, [(.bull, 25_000, 19_000)])
        run(&s, 300)
        #expect(lost(s)[0] > 0)
        // When all walls are down it goes for the nearest building
        var on = battle([(.quarry, 10, 6)], walls: [Spot(6, 8)], [(.engineer, 4000, 9000)])
        run(&on, 500)
        #expect(!on.pieces[2].isUp && on.pieces[1].health < on.pieces[1].most)
    }
    @Test func aMineDoesNothingToAnEngineer() {
        var b = battle([(.mine, 10, 10), (.quarry, 15, 9)], walls: [Spot(13, 10)], [(.engineer, 8500, 10_500), (.spear, 8900, 10_800)]), bursts = 0
        for _ in 0..<120 { b.advance(); for case .burst(.mine, _, _) in b.events { bursts += 1 } }
        #expect(bursts == 1 && !b.pieces.last!.isUp && lost(b)[0] == 0 && lost(b)[1] == 60)
    }
    @Test(arguments: [(Troop.copter, Kind.hangar, 1, "This needs an Air Base of level 1."), (.jet, .hangar, 3, "This needs an Air Base of level 3."), (.medic, .hospital, 1, "This needs a Hospital of level 1."), (.engineer, .toolsmith, 1, "This needs a Toolmaker of level 1.")])
    func aTroopNeedsItsSchool(_ t: Troop, _ k: Kind, _ level: Int, _ text: String) throws {
        var r = Realm()
        #expect(r.whyNotTrain(t) == .build(k, level) && r.whyNotRaise(t) == .build(k, level) && r.whyNotTrain(t)?.text == text)
        if level > 1 { r.paint { $0.buildings.append(Building(id: 90, k, level - 1, at: Spot(2, 2))) }; #expect(r.whyNotTrain(t) == .build(k, level)); r.paint { $0.buildings.removeLast() } }
        r.paint { $0.buildings.append(Building(id: 90, k, level, at: Spot(2, 2))) }
        #expect(r.whyNotSell(90) == nil)
        try r.train(t)
        #expect(r.army[t] == 1 && r.whyNotSell(90) == .school)
        // A second one that is as good keeps them, where there may be two
        if !k.isSingle { r.paint { $0.buildings.append(Building(id: 91, k, level, at: Spot(2, 6))) }; #expect(r.whyNotSell(90) == nil) }
        r.paint { $0.buildings.removeAll { $0.id == 91 } }
        r.dismiss(t)
        #expect(r.whyNotSell(90) == nil)
    }
    @Test func aFileWithTwelveTroopsKeepsEverything() throws {
        func text(_ v: some Encodable) throws -> String { let e = JSONEncoder(); e.outputFormatting = .sortedKeys; return String(decoding: try e.encode(v), as: UTF8.self) }
        let twelve = #"{"helps":[1,2,3],"troops":[1,2,3,4,5,6,7,8,9,10,11,12]}"#
        let a = try JSONDecoder().decode(Army.self, from: Data(twelve.utf8))
        #expect(a.troops == Array(1...12) + [0, 0, 0, 0] && a.helps == [1, 2, 3] && a.isSound)
        // Written as it was, and with all sixteen as soon as there is one of the later troops
        #expect(try text(a) == twelve)
        var more = a
        more[.jet] = 2
        #expect(try text(more).contains("10,11,12,0,2,0,0]") && JSONDecoder().decode(Army.self, from: Data(text(more).utf8)) == more)
        #expect(try JSONDecoder().decode(Army.self, from: Data(text(a).utf8)) == a)
        let s = Setup(base: Campaign.villages[0].base, army: a, ranks: Array(1...8) + [1, 2, 3, 4, 1, 1, 1, 1], helpLevel: 1)
        let old = try text(s)
        #expect(old.contains("11,12]") && old.contains("\"ranks\":[1,2,3,4,5,6,7,8,1,2,3,4]"))
        let back = try JSONDecoder().decode(Setup.self, from: Data(old.utf8))
        #expect(back == s && back.isSound)
    }
    @Test func theCaptainLandsThem() {
        for t in [Troop.copter, .jet, .medic, .engineer] {
            let b = Captain.fight(Setup(base: Campaign.villages[0].base, army: Army([t: 5, .robot: 2]), ranks: Troop.allCases.map { _ in 3 }, helpLevel: 1), .init(side: 2, width: 3))
            #expect(b.fighters.count { $0.troop == t } == 5 && b.left.isEmpty, "\(t)")
        }
    }
    @Test func raidersMayGrowStronger() { #expect(Realm.mostHeat == 220) }
}
