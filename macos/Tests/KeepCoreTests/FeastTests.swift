import Foundation
import Testing
@testable import KeepCore

/// A village built for its Keep only as far as the feasts need it, in the season asked for.
func feastVillage(keep: Int, season: Int = 0) throws -> Realm {
    var r = Realm()
    r.paint { b in b.buildings[0].level = keep; for n in b.buildings.indices.dropFirst() where b.buildings[n].kind != .keep { b.buildings[n].level = b.buildings[n].kind.top(keep: keep) } }
    r.pass(to: 0); r.pass(to: 1)
    return try changed(r) { $0["sky"] = ["clock": Double(season) * Sky.season + 5, "number": 7] }
}
/// The same village after its file was changed by hand.
func changed(_ r: Realm, _ change: (inout [String: Any]) throws -> Void) throws -> Realm {
    var d = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(r)) as? [String: Any])
    try change(&d)
    return try JSONDecoder().decode(Realm.self, from: JSONSerialization.data(withJSONObject: d))
}

@Suite struct FeastTests {
    /// A real raid on the first village. Gives back its outcome.
    @discardableResult private func raid(_ r: inout Realm) throws -> Outcome {
        r.grant(honey: 2000)
        while r.army[.spear] < 12, r.whyNotTrain(.spear) == nil { try r.train(.spear) }
        var b = Battle(try #require(r.setup(.village(1))))
        for _ in 0..<r.army[.spear] { b.give(.land(.spear), x: 5500, y: 15_500) }
        let isBegun = r.begin(.village(1), b)
        #expect(isBegun)
        while !b.isOver { b.advance() }
        let report = r.settle(b)
        return try #require(report).outcome
    }

    @Test(arguments: [1, 5, 12, 20]) func allTasksCanBeDone(keep: Int) throws {
        for (n, s) in Season.allCases.enumerated() {
            var r = try feastVillage(keep: keep, season: n)
            let isNew = r.syncFeast(), isTwice = r.syncFeast()
            #expect(isNew && !isTwice && r.feast?.season == s && r.feast?.tasks.count == 3)
            let f = try #require(r.feast)
            for (i, t) in f.tasks.enumerated() {
                let isEarly = r.claimFeast(i)
                #expect(!isEarly)
                switch t.deed {
                // What the Keep alone holds is enough to bring it at once
                case .honey, .stone: #expect(f.goals[i] <= Kind.holds(.keep, keep)); r.grant(stone: f.goals[i], honey: f.goals[i]); let came = r.bring(toFeast: i), more = r.bring(toFeast: i); #expect(came == f.goals[i] && more == 0)
                case .train:
                    var left = 40
                    while r.feast!.done[i] < f.goals[i], left > 0 { left -= 1; r.grant(honey: 500); if r.whyNotTrain(.spear) == .room { try raid(&r) } else { try r.train(.spear) } }
                case .raids, .share:
                    var left = 5
                    while r.feast!.done[i] < f.goals[i], left > 0 { left -= 1; try raid(&r) }
                }
                #expect(r.feast!.done[i] == f.goals[i], "\(s) \(t.title) at \(keep)")
                let had = (r.stone, r.honey, r.coins), g = f.gifts[i], isClaimed = r.claimFeast(i), isAgain = r.claimFeast(i)
                #expect(isClaimed && !isAgain && r.stone == had.0 + g.stone && r.honey == had.1 + g.honey && r.coins == had.2 + g.coins && !g.isEmpty)
            }
            #expect(r.isSound)
            #expect(try changed(r) { _ in } == r)
        }
    }
    @Test func giftsAreSmall() {
        for keep in 1...Rules.top {
            let l = Village.loot(keep)
            // A tenth of ten raids and of what one quarry and one hive bring in a season
            let flow = Kind.brings(keep) * Int(Sky.season) / 60
            for s in Season.allCases {
                let g = s.tasks.map { $0.gift(keep) }
                #expect(g.reduce(0) { $0 + $1.stone } <= (10 * l.stone + flow) / 10 && g.reduce(0) { $0 + $1.honey } <= (10 * l.honey + flow) / 10 && g.reduce(0) { $0 + $1.coins } <= 5 * keep)
            }
        }
    }
    @Test func nothingIsLostWhenTheSeasonEnds() throws {
        // Autumn: honey half brought, stone brought but not claimed
        var r = try feastVillage(keep: 5, season: 2); r.syncFeast()
        let f = try #require(r.feast)
        r.grant(stone: 5000); r = try changed(r) { $0["honey"] = 30 }
        let had = (r.stone, r.coins), first = r.bring(toFeast: 0), second = r.bring(toFeast: 1)
        #expect(first == 30 && r.honey == 0 && second == f.goals[1])
        r = try changed(r) { $0["sky"] = ["clock": 3 * Sky.season + 1, "number": 7] }
        #expect(r.isSound)
        let isNew = r.syncFeast()
        #expect(isNew && r.feast?.season == .winter && r.honey == 30 + f.gifts[1].honey && r.stone == had.0 - f.goals[1] && r.coins == had.1 + f.gifts[1].coins)
    }
    @Test func whoeverIsSentHomeAgainDoesNotCount() throws {
        var r = try feastVillage(keep: 5); r.syncFeast(); r.grant(honey: 1000)
        try r.train(.spear); try r.train(.spear); r.dismiss(.spear)
        #expect(r.feast?.done == [0, 1, 0])
    }
    @Test func theSameTroopsDoNotCountTwice() throws {
        var r = try feastVillage(keep: 5)
        func train(_ n: Int) throws { for _ in 0..<n { r.grant(honey: 500); try r.train(.spear) } }
        try train(6)
        r.syncFeast()
        let goal = try #require(r.feast?.goals[1])
        #expect(goal == 6)
        // The old army goes home and comes again
        for _ in 0..<6 { r.dismiss(.spear) }
        try train(6)
        #expect(r.feast?.done[1] == 0 && r.isSound)
        for _ in 0..<2 { r.dismiss(.spear) }
        try train(3)
        #expect(r.feast?.done[1] == 1)
        // Troops of a gift that was given do not bring the next one
        r.dismiss(.spear); try train(7)
        let isPaid = r.claimFeast(1)
        #expect(isPaid)
        for _ in 0..<6 { r.dismiss(.spear) }
        #expect(r.isSound)
        r = try changed(r) { $0["sky"] = ["clock": Sky.season + 5, "number": 7] }
        r.syncFeast()
        try train(6)
        #expect(r.feast?.season == .summer && r.feast?.done[1] == 0 && r.isSound)
        try train(1)
        #expect(r.feast?.done[1] == 1)
    }
    @Test func whoeverCameAboveTheGoalGoesHomeFirst() throws {
        var r = try feastVillage(keep: 1)
        func train(_ n: Int) throws { for _ in 0..<n { r.grant(honey: 500); try r.train(.spear) } }
        func home(_ n: Int) { for _ in 0..<n { r.dismiss(.spear) } }
        func summer() throws { r = try changed(r) { $0["sky"] = ["clock": Sky.season + 5, "number": 7] }; r.syncFeast() }
        r.syncFeast()
        let start = r
        #expect(r.feast?.goals[1] == 4)
        try train(12); home(8)
        #expect(r.feast?.done[1] == 4 && r.isSound)
        home(1)
        #expect(r.feast?.done[1] == 3)
        // All of them: nothing was given, so nothing is owed, now or in the next feast
        home(3)
        #expect(r.feast == start.feast && r.isSound)
        try summer(); try train(1)
        #expect(r.feast?.done[1] == 1)
        // Once the gift was given the same troops bring no other one, whether it was taken or came by itself
        for isTaken in [true, false] {
            r = start
            try train(12)
            if isTaken { let isPaid = r.claimFeast(1); #expect(isPaid); home(12); try train(12); let again = r.claimFeast(1); #expect(!again) }
            try summer()
            home(12); try train(12)
            #expect(r.feast?.done[1] == 0 && r.isSound, "\(isTaken)")
        }
        #expect(try !changed(start) { var f = $0["feast"] as! [String: Any]; f["extra"] = 0; $0["feast"] = f }.isSound)
    }
    @Test func anOldFileOpensUnchangedAndADamagedOneIsRefused() throws {
        var r = try feastVillage(keep: 5)
        #expect(try !String(decoding: JSONEncoder().encode(r), as: UTF8.self).contains("feast"))
        #expect(r.feast == nil && r.isSound)
        r.syncFeast()
        #expect(r.isSound)
        let bad: [(String, Any)] = [("number", 1), ("number", -1), ("keep", 6), ("keep", 0), ("done", [0, 0]), ("done", [0, 0, 4]), ("done", [-1, 0, 0]), ("claimed", [true, false, false]), ("claimed", [Bool]())]
        for (k, v) in bad {
            let b = try changed(r) { var f = $0["feast"] as! [String: Any]; f[k] = v; $0["feast"] = f }
            #expect(!b.isSound, "\(k) \(v)")
        }
        #expect(try !changed(r) { $0["sky"] = nil }.isSound)
        var young = Realm()
        let isNew = young.syncFeast()
        #expect(!isNew && young == Realm())
    }
}
