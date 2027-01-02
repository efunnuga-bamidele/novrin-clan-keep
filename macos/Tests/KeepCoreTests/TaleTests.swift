import Foundation
import Testing
@testable import KeepCore

/// Keep 16 with everything that a way of a tale may need, but no heroes yet.
private func village() throws -> Realm {
    var r = Realm()
    let all: [(Kind, Int, Int, Int)] = [(.keep, 16, 14, 14), (.guildhall, 8, 20, 20), (.quarry, 1, 3, 3), (.hive, 1, 3, 7), (.green, 1, 3, 11), (.drill, 1, 7, 20), (.stoneyard, 8, 24, 3), (.cellar, 8, 24, 8), (.beastyard, 2, 20, 14), (.school, 1, 10, 24), (.nest, 4, 9, 9)]
    r.paint { $0 = Base(buildings: all.enumerated().map { Building(id: $0 + 1, $1.0, $1.1, at: Spot($1.2, $1.3)) }) }
    r.pass(to: 0); r.pass(to: 1)
    r.grant(coins: 50_000, stone: 20_000, honey: 400_000)
    #expect(r.isSound)
    return r
}
private func rich() throws -> Realm {
    var r = try village()
    for t in r.knownHeroes { try r.teach(t) }
    return r
}
private func waiting(_ t: Tale, in r: Realm) -> Realm {
    var r = r; r.tales = r.tales ?? .init()
    if t.isSecond { let (first, way) = Tale.first(of: t); r.tales!.book.append(.init(tale: first, way: way, season: 0)) }
    r.tales!.waiting = .init(tale: t, keep: r.level); return r
}
extension Tale {
    fileprivate static func first(of t: Tale) -> (Tale, Int) { for a in allCases { if let n = a.ways.firstIndex(where: { $0.extra == .later(t) }) { return (a, n) } }; fatalError("\(t)") }
}

@Suite struct TaleTests {
    @Test func everyTaleIsWholeAndHasAFreeNo() {
        #expect(Tale.allCases.count { !$0.isSecond } >= 12 && Set(Tale.allCases.map(\.title)).count == Tale.allCases.count)
        for t in Tale.allCases {
            #expect((2...3).contains(t.ways.count) && t.ways.count(where: \.isNo) == 1 && t.ways.last!.isNo && !t.text.isEmpty)
            #expect(t.ways.allSatisfy { !$0.title.isEmpty && !$0.end.isEmpty })
            #expect(t.isSecond == Tale.allCases.contains { $0.ways.contains { $0.extra == .later(t) } })
            // At any Keep somebody without heroes finds something to choose
            #expect(t.ways.contains { w in if case .beast = w.extra { return false }; return !w.isNo && w.need == nil }, "\(t)")
        }
        let kept = Tale.allCases.flatMap(\.ways).compactMap { w -> Keepsake? in if case .keepsake(let k) = w.extra { k } else { nil } }
        #expect(kept.count == Keepsake.allCases.count && Set(kept) == Set(Keepsake.allCases))
    }
    @Test func giftsAreSmall() {
        for keep in 1...Rules.top {
            let l = Village.loot(keep), flow = Kind.brings(keep) * Rules.betweenTales.least / 60
            for w in Tale.allCases.flatMap(\.ways) {
                let g = w.brings(keep: keep)
                // A tenth of three raids and of one quarry and one hive between two tales
                #expect(g.stone <= (3 * l.stone + flow) / 10 && g.honey <= (3 * l.honey + flow) / 10 && g.coins <= 6 * keep, "\(w.title) \(keep)")
            }
        }
    }
    @Test func everyWayDoesWhatItSays() throws {
        let start = try rich()
        for t in Tale.allCases {
            for (n, w) in t.ways.enumerated() {
                var r = waiting(t, in: start)
                if w.extra == .rested { for i in r.heroes!.indices { r.heroes![i].rests = 50 } }
                #expect(r.isSound && r.whyNotChoose(n) == nil, "\(t) \(w.title) \(String(describing: r.whyNotChoose(n)))")
                let before = r, c = w.costs(keep: 16), g = w.brings(keep: 16), says = w.terms(keep: 16)
                let bout = try r.choose(n)
                #expect(r.stone == before.stone - c.stone + g.stone && r.honey == before.honey - c.honey + g.honey && r.coins == before.coins - c.coins + g.coins)
                #expect(r.isSound && r.tales?.waiting == nil && r.taleBook.last == .init(tale: t, way: n, season: 0) && r.taleBook.last?.chosen == w)
                #expect(c.isEmpty || says.contains("Costs \(c.text)."))
                #expect(g.isEmpty || says.contains("Brings \(g.text)."))
                #expect(try changed(r) { _ in } == r)
                // Nothing else has changed but what was said
                #expect((r.companions != before.companions) == { if case .beast = w.extra { true } else { false } }())
                #expect((r.heroes != before.heroes) == (w.extra == .rested))
                #expect((bout != nil) == { if case .bout = w.extra { true } else { false } }() && (r.raid != nil) == (bout != nil))
                switch w.extra {
                case .rested: #expect(r.freshHeroes.count == r.heroes?.count && says.contains("fresh"))
                case .beast(let b): #expect(r.companions?.map(\.troop) == [b] && says.contains(b.name) && says.contains("Tamer"))
                case .keepsake(let k): #expect(r.keepsakes == [k] && says.contains(k.name) && waiting(t, in: r).whyNotChoose(n) == .count)
                case .bout(let b): #expect(says.contains(b.name))
                case .later: #expect(says.contains("another time"))
                case nil: break
                }
                if w.isNo { var same = r; same.tales = before.tales; #expect(same == before) }
            }
        }
    }
    @Test func whatIsMissingIsSaid() throws {
        var r = Realm(); r.pass(to: 0); r.pass(to: 1)
        func why(_ t: Tale, _ n: Int) -> Realm.Refusal? { waiting(t, in: r).whyNotChoose(n) }
        #expect(why(.tourney, 0) == .hero(.knight) && Realm.Refusal.hero(.knight).text.contains("Knight"))
        #expect(why(.riddlingTroll, 0) == .build(.school, 1) && why(.minstrels, 0) == .build(.guildhall, 1) && why(.cubAtTheGate, 0) == .keep(Rules.yardKeep))
        #expect(why(.wolfWager, 0) == .keep(Rules.beastKeep) && why(.merchantOfWonders, 0) == .coins(3) && why(.tourney, 3) == .unknown && r.whyNotChoose(0) == .unknown)
        for t in Tale.allCases { #expect(why(t, t.ways.count - 1) == nil) }
        var w = waiting(.tourney, in: r); let same = w
        #expect(throws: Realm.Refusal.hero(.knight)) { try w.choose(0) }
        #expect(w == same)
        r = try village()
        #expect(why(.honeyBear, 0) == .tamer)
        try r.teach(.tamer); r.companions = [.init(troop: .wolf), .init(troop: .wolf)]
        #expect(why(.honeyBear, 0) == .build(.beastyard, 3))
    }
    @Test func aFriendlyFightTakesNothing() throws {
        for isGuarded in [true, false] {
            var r = waiting(.wolfWager, in: try rich())
            for n in r.heroes!.indices { r.heroes![n].level = r.topHero }
            if !isGuarded { r.heroes = nil; r.paint { $0.buildings.removeAll { $0.kind == .nest } } }
            let before = r
            let bout = try r.choose(0), seen = try #require(bout)
            #expect(seen.setup.beasts?.packs.first?.troop == .wolf && r.attack?.setup == seen.setup && r.isSound)
            let end = r.settleAttack(), report = try #require(end)
            #expect(report.lost.isEmpty && report.outcome.keep == !isGuarded)
            #expect(r.stone == before.stone && r.honey == before.honey && r.coins >= before.coins && r.heat == before.heat && r.raid == nil && r.isSound)
        }
    }
    /// Won or lost, only who fell rests: the beasts of the woods, the coins and the animals know nothing of it.
    @Test func aFriendlyFightChangesNothingElse() throws {
        for isGuarded in [true, false] {
            var r = waiting(.wolfWager, in: try rich())
            for n in r.heroes!.indices { r.heroes![n].level = r.topHero }
            if !isGuarded { r.heroes = nil; r.paint { $0.buildings.removeAll { $0.kind == .nest } } }
            r.wild = .init(); r.wild!.beaten = [.boar]
            try r.choose(0)
            var should = r
            should.raid = nil
            let end = r.settleAttack(), report = try #require(end)
            #expect(report.outcome.keep == !isGuarded && report.spoils?.coins ?? 0 == 0)
            should.heroes = r.heroes; should.companions = r.companions
            #expect(r == should)
        }
    }
    /// Plays until a traveller comes. Gives back after how many seconds.
    private func wait(_ r: inout Realm) -> Int { var n = 0; while n < 5000 { n += 1; if r.wander(1) { return n } }; return n }
    @Test func theDiceOfTheVillageSayWhoComesAndWhen() throws {
        func life(_ number: Int, pieces: Bool = false) throws -> [String] {
            var r = try changed(try feastVillage(keep: 8)) { $0["sky"] = ["clock": 5, "number": number] }, all: [String] = []
            for n in 0..<24 {
                let s = wait(&r), t = try #require(r.tales?.waiting?.tale)
                #expect(n == 0 ? s == 600 : (900..<1500).contains(s))
                all.append("\(t) \(s)")
                // A tale waits, and nobody else comes meanwhile
                let isMore = r.wander(60)
                #expect(!isMore && r.tales?.waiting?.tale == t)
                try r.choose(pieces ? t.ways.count - 1 : t.ways.firstIndex { !$0.isNo && r.whyNotChoose(t.ways.firstIndex(of: $0)!) == nil } ?? t.ways.count - 1)
                #expect(r.isSound)
                if r.raid != nil { _ = r.settleAttack() }
                r.grant(coins: 500, stone: 5000, honey: 5000)
                if pieces { r = try changed(r) { _ in } }
            }
            #expect(r.isSound)
            // Each first part once before any comes again
            let firsts = r.taleBook.map(\.tale).filter { !$0.isSecond }, kinds = Tale.allCases.count { !$0.isSecond }
            #expect(Set(firsts.prefix(kinds)).count == kinds)
            if !pieces { #expect(r.taleBook.contains { $0.tale.isSecond }) } else { #expect(!r.taleBook.contains { $0.tale.isSecond }) }
            return all
        }
        #expect(try life(7) == life(7))
        #expect(try life(7) != life(8))
        #expect(try life(7, pieces: true) == life(7, pieces: true))
    }
    @Test func aSecondPartComesLaterButNotAtOnce() throws {
        var r = waiting(.dragonsEgg, in: try rich())
        try r.choose(0)
        _ = wait(&r)
        #expect(r.tales?.waiting?.tale.isSecond == false)
        try r.choose(r.tales!.waiting!.tale.ways.count - 1)
        _ = wait(&r)
        #expect(r.tales?.waiting?.tale == .hatchling && r.isSound)
        try r.choose(2)
        #expect(r.tales?.owed == [])
    }
    @Test func nobodyComesDuringAnAttack() throws {
        var r = try feastVillage(keep: 5); r.tales = .init(); r.tales!.until = 1
        _ = r.beginAttack(3)
        let isHere = r.wander(60)
        #expect(!isHere && r.tales?.until == 1 && r.tales?.waiting == nil)
        r.tales!.waiting = .init(tale: .beekeeper, keep: 5)
        #expect(r.whyNotChoose(0) == .busy && r.whyNotChoose(2) == nil)
        _ = r.settleAttack(); r.tales!.waiting = nil
        // Raiders are at the border
        r = try changed(r) { $0["untilAttack"] = 0 }
        let isNear = r.wander(60)
        #expect(!isNear)
        r.sendRaidersAway(4)
        let isNow = r.wander(1)
        #expect(isNow)
    }
    @Test func whatWasSaidStaysSoWhileTheKeepGrows() throws {
        var r = try feastVillage(keep: 5); r.tales = .init(); r.tales!.waiting = .init(tale: .beekeeper, keep: 1)
        let had = r.honey
        try r.choose(0)
        #expect(r.honey == had + Village.loot(1).honey / 5)
    }
    @Test func anOldFileOpensUnchangedAndADamagedOneIsRefused() throws {
        var r = try feastVillage(keep: 5)
        #expect(try !String(decoding: JSONEncoder().encode(r), as: UTF8.self).contains("tales") && r.taleBook.isEmpty && r.keepsakes.isEmpty)
        r.tales = .init()
        r.tales!.book = [.init(tale: .dragonsEgg, way: 0, season: 0), .init(tale: .hatchling, way: 1, season: 0)]
        r.tales!.waiting = .init(tale: .beekeeper, keep: 5)
        #expect(r.isSound && r.keepsakes == [.eggNest])
        func page(_ t: String, _ way: Int, _ season: Int) -> [String: Any] { ["tale": t, "way": way, "season": season] }
        let bad: [(String, Any)] = [("until", -1), ("until", 1e9), ("waiting", ["tale": "beekeeper", "keep": 6]), ("waiting", ["tale": "beekeeper", "keep": 0]), ("waiting", ["tale": "hatchling", "keep": 5]),
                                    ("book", [page("beekeeper", 3, 0)]), ("book", [page("beekeeper", -1, 0)]), ("book", [page("beekeeper", 0, 1)]), ("book", [page("hatchling", 0, 0)]),
                                    ("book", Array(repeating: page("beekeeper", 0, 0), count: Rules.mostPages + 1))]
        for (k, v) in bad { #expect(try !changed(r) { var t = $0["tales"] as! [String: Any]; t[k] = v; $0["tales"] = t }.isSound, "\(k) \(String("\(v)".prefix(60)))") }
        #expect(throws: (any Error).self) { try changed(r) { var t = $0["tales"] as! [String: Any]; t["waiting"] = ["tale": "nobody", "keep": 1]; $0["tales"] = t } }
    }
    @Test func feastsAndTalesDoNotTouchAFight() throws {
        let plain = try rich()
        var r = plain; r.syncFeast(); _ = r.wander(1)
        let isSame = r.beginAttack(11) == { var p = plain; return p.beginAttack(11) }()
        #expect(isSame && r.guards == plain.guards)
    }
}
