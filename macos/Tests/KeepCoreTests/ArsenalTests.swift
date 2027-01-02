import Foundation
import Testing
@testable import KeepCore

/// The modern defences and troops, and files from before they came.
@Suite struct ArsenalTests {
    private func battle(_ drawing: String, _ army: Army, level: Int = 1, landing: [(Troop, Int, Int)]) -> Battle {
        var b = Battle(Setup(base: Drawing.base(drawing, level: level, wall: 1, arms: level), army: army, ranks: Troop.allCases.map { _ in level }, helpLevel: 1))
        for (t, x, y) in landing { let no = b.give(.land(t), x: x, y: y); #expect(no == nil) }
        return b
    }
    private func lost(_ b: Battle) -> [Int] { b.fighters.map { $0.most - $0.health } }

    // The defence stands at 16, 12
    @Test(arguments: [("M", 7000, 40), ("R", 5000, 40), ("Z", 7000, 20)]) func modernDefencesHitGroundAndAir(_ sign: String, _ y: Int, _ steps: Int) {
        for t in [Troop.bull, .owl] {
            var b = battle("K 14 14; \(sign) 15 11", Army([t: 1]), landing: [(t, 16_000, y)])
            for _ in 0..<steps { b.advance() }
            #expect(lost(b)[0] > 0, "\(sign) \(t)")
        }
    }
    @Test func theMachineGunShootsOneAtATimeAndFast() {
        var b = battle("K 14 14; M 15 11", Army([.tank: 2]), landing: [(.tank, 16_000, 7500), (.tank, 16_300, 7000)]), shots = 0
        for _ in 0..<40 { b.advance(); for case .shot(.gunpost, _) in b.events { shots += 1 } }
        #expect(shots == 8 && lost(b)[0] >= 6 * 7 && lost(b)[1] == 0)
    }
    @Test func rocketsHitAGroupButNotCloseBy() {
        // Walkers and flyers together
        var b = battle("K 14 14; R 15 11", Army([.tank: 2, .owl: 1]), landing: [(.tank, 16_000, 5000), (.tank, 16_500, 5000), (.owl, 16_000, 4500)])
        for _ in 0..<22 { b.advance() }
        #expect(lost(b)[0] > 0 && lost(b)[1] > 0)
        var air = battle("K 14 14; R 15 11", Army([.owl: 1, .tank: 1]), landing: [(.tank, 16_000, 3500), (.owl, 16_000, 3000)])
        for _ in 0..<22 { air.advance() }
        #expect(air.shots.contains { $0.kind == .rocket } || lost(air).contains { $0 > 0 })
        var near = battle("K 14 14; R 15 11", Army([.tank: 1]), landing: [(.tank, 16_000, 9500)])
        for _ in 0..<100 { near.advance() }
        #expect(lost(near) == [0] && near.pieces[1].health < near.pieces[1].most)
    }
    @Test func theShockJumpsAndGrowsWeaker() {
        // Five in a row, one square apart; the last is far away from the others
        var b = battle("K 14 14; Z 15 11", Army([.tank: 6]), landing: (0..<5).map { (.tank, 16_000 + $0 * 1000, 7000) } + [(.tank, 27_000, 7000)])
        for _ in 0..<4 { b.advance() }
        #expect(lost(b) == [90, 54, 32, 19, 0, 0])
    }
    @Test func modernTroopsLandThroughTheCaptain() {
        for t in [Troop.gunner, .robot, .drone, .tank] {
            let b = Captain.fight(Setup(base: Campaign.villages[0].base, army: Army([t: 5]), ranks: Troop.allCases.map { _ in 3 }, helpLevel: 1), .init(side: 2, width: 3))
            #expect(b.fighters.count == 5 && b.fighters.allSatisfy { $0.troop == t } && b.left.isEmpty && b.outcome.share > 0, "\(t)")
        }
    }
    @Test func modernTroopsGoForWhatTheySay() {
        func first(_ t: Troop) -> Kind? {
            var b = battle("K 14 14; G 7 15; N 25 25", Army([t: 1]), level: 3, landing: [(t, 4000, 16_000)])
            while !b.isOver { b.advance(); for case .fell(let n) in b.events { return b.pieces[n].kind } }
            return nil
        }
        #expect(first(.robot) == .nest && first(.gunner) == .green && first(.drone) == .green && first(.tank) == .green)
        // Over the wall, not through it
        var b = battle("K 14 14; r 11 11 20 20", Army([.drone: 2]), level: 4, landing: [(.drone, 4000, 16_000), (.drone, 4000, 16_500)])
        for _ in 0..<1500 { b.advance() }
        #expect(b.pieces[0].health < b.pieces[0].most && b.pieces.allSatisfy { $0.kind != .wall || $0.health == $0.most })
    }
    @Test func ironWorksBringOneTroopAtATime() {
        for (n, t) in [Troop.gunner, .robot, .drone, .tank].enumerated() {
            #expect(t.school == .works && t.yard == n + 1)
            #expect(!Force(keep: n + 3).knows(t) && Force(keep: n + 4).knows(t))
        }
        #expect(!Realm().knows(.gunner) && Realm().whyNotTrain(.gunner) == .works(1))
        for k in 1...8 { for m in Force.mixes.indices { let f = Force(keep: k), a = f.army(m); #expect(a.room <= f.room && Troop.allCases.allSatisfy { a[$0] == 0 || f.knows($0) }) } }
        #expect(Force(keep: 7).army(10)[.tank] > 0 && Force(keep: 3).army(10).canFight)
    }

    // MARK: Files of 0.1.0 to 0.3.0

    /// Lists of eight troops, and the rules of that time.
    private func old(_ json: String) -> String {
        json.replacing(/"(troops|ranks)":\[((?:\d+,){7}\d+)(?:,\d+){4,8}\]/) { "\"\($0.output.1)\":[\($0.output.2)]" }.replacing("\"rules\":\(Rules.version)", with: "\"rules\":1")
    }
    private func text(_ v: some Encodable) throws -> String { let e = JSONEncoder(); e.outputFormatting = .sortedKeys; return String(decoding: try e.encode(v), as: UTF8.self) }

    @Test func anOldVillageKeepsEverything() throws {
        // A village of Keep 8 as 0.3.0 wrote it
        let base = Base(buildings: [(Kind.keep, 8, 14, 14), (.quarry, 5, 10, 12), (.hive, 6, 10, 17), (.green, 8, 20, 17), (.drill, 7, 20, 12), (.smithy, 7, 4, 4), (.hut, 6, 4, 8), (.kite, 3, 8, 4)].enumerated().map { Building(id: $0 + 1, $1.0, $1.1, at: Spot($1.2, $1.3)) }, walls: [Spot(12, 12)], wallLevel: 4)
        var json = try text(Realm())
        let plain = try text(Realm().base)
        json = json.replacing("\"base\":\(plain)", with: "\"base\":\(try text(base))")
            .replacing("\"ranks\":[1,1,1,1,1,1,1,1,1,1,1,1]", with: "\"ranks\":[8,7,6,5,4,3,2,8]")
            .replacing("\"army\":{\"helps\":[0,0,0],\"troops\":[0,0,0,0,0,0,0,0,0,0,0,0]}", with: "\"army\":{\"helps\":[1,1,1],\"troops\":[2,3,1,1,1,1,1,1]}")
            .replacing("\"last\":{\"helps\":[0,0,0],\"troops\":[0,0,0,0,0,0,0,0,0,0,0,0]}", with: "\"last\":{\"helps\":[0,0,0],\"troops\":[9,8,7,6,5,4,3,2]}")
        #expect(json.contains("\"ranks\":[8,7,6,5,4,3,2,8]") && json.contains("[9,8,7,6,5,4,3,2]") && json.contains("[2,3,1,1,1,1,1,1]"))
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("keep-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try Data("{\"content\":\(json),\"version\":1}".utf8).write(to: folder.appendingPathComponent("village.json"))
        let got = Shelf<Realm>(folder: folder, name: "village").load { $0.isSound }
        #expect(got.troubles == [])
        var r = try #require(got.value)
        #expect(r.ranks == [8, 7, 6, 5, 4, 3, 2, 8, 1, 1, 1, 1, 1, 1, 1, 1] && r.army.troops == [2, 3, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0] && r.army.helps == [1, 1, 1] && r.last.troops == [9, 8, 7, 6, 5, 4, 3, 2, 0, 0, 0, 0, 0, 0, 0, 0])
        #expect(r.base == base && r.level == 8)

        // The same with a raid that is going on, written in the old form
        let before = r.army
        var b = Battle(try #require(r.setup(.village(3))))
        let p = try #require(Captain.spot(b.setup.base, 0))
        b.give(.land(.spear), x: p.0, y: p.1)
        let began = r.begin(.village(3), b)
        #expect(began)
        let written = old(try text(r))
        #expect(written.contains("\"rules\":1") && written.contains(/"ranks":\[8,7,6,5,4,3,2,8\]/) && !written.contains("2,8,1,1,1,1]"))
        var back = try JSONDecoder().decode(Realm.self, from: Data(written.utf8))
        #expect(back.isSound)
        let isBack = back.callBackOldRaid()
        #expect(isBack && back.army == before && back.raid == nil && back.isSound)
    }
    @Test func anOldReplayStaysInTheHistory() throws {
        let written = old(try text(Replay(Captain.fight(Campaign.setup(Campaign.villages[2], Force(keep: 3), mix: 0), .init(side: 0, width: 3)))))
        let r = try JSONDecoder().decode(Replay.self, from: Data(written.utf8))
        #expect(written.contains("\"ranks\":[3,3,3,3,3,3,3,3]") && r.isSound && !r.isCurrent && r.setup.army == Force(keep: 3).army(0))
    }
}
