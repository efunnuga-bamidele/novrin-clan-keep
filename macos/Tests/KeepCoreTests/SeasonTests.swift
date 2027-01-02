import Foundation
import Testing
@testable import KeepCore

/// The day, the year, the weather, and what they do.
@Suite struct SeasonTests {
    private func coded(_ r: Realm) throws -> String { let e = JSONEncoder(); e.outputFormatting = .sortedKeys; return String(decoding: try e.encode(r), as: UTF8.self) }
    private func read(_ s: String) throws -> Realm { try JSONDecoder().decode(Realm.self, from: Data(s.utf8)) }
    private func village(at clock: Double) throws -> Realm {
        var r = Realm()
        // A Fishing Hut needs water, and fish have no season
        r.paint { b in
            b.grown = 6
            for k in [Kind.house, .house] + Recipe.all.map(\.kind) where !k.needsWater { if let s = b.places(k).first { b.buildings.append(Building(id: 50 + b.buildings.count, k, 3, at: s)) } }
        }
        r.pass(to: 0); r.pass(to: 1)
        let text = try coded(r), old = try coded(r).firstRange(of: "\"clock\":1")
        return try read(text.replacingCharacters(in: try #require(old), with: "\"clock\":\(clock)"))
    }

    @Test func anOldVillageOpensUnchangedInASpringMorning() throws {
        var r = Realm(); r.pass(to: 5000)
        let text = try coded(r)
        #expect(!text.contains("\"sky\""))
        var old = try read(text)
        #expect(old == r && old.isSound && old.sky == nil)
        #expect(try coded(old) == text)
        old.pass(to: 5010)
        #expect(old.sky?.clock == 10 && old.sky?.time == .morning && old.sky?.season == .spring && old.isSound)
        #expect(try read(coded(old)) == old)
    }
    @Test func theDayAndTheYearGoRound() {
        func sky(_ t: Double) -> Sky { Sky(clock: t) }
        #expect((0..<5).map { sky(Double($0) * 360).time } == [.morning, .noon, .evening, .night, .morning])
        #expect((0..<5).map { sky(Double($0) * 4320).season } == [.spring, .summer, .autumn, .winter, .spring])
        #expect(sky(299).turning == 0 && sky(330).turning == 0.5 && sky(359.9).turning > 0.99 && sky(360).turning == 0)
        #expect(zip(300..<359, 301..<360).allSatisfy { sky(Double($0)).turning < sky(Double($1)).turning })
    }
    @Test func theSameClockGivesTheSameWeather() {
        func year(_ n: UInt64) -> [Weather] { stride(from: 0, to: Sky.year, by: 60).map { Sky(number: n, clock: $0).weather } }
        #expect(year(7) == year(7) && year(7) != year(8))
        for n in 0..<40 as Range<UInt64> {
            for t in stride(from: 0, to: Sky.year, by: 240) {
                let s = Sky(number: n, clock: t)
                #expect(s.weather != .snow || s.season == .winter)
                #expect(s.weather != .storm || s.season == .summer)
            }
        }
        #expect(Set((0..<40).flatMap { year($0) }) == Set(Weather.allCases))
    }
    @Test func timeAwayIsNoTimeOfPlay() throws {
        var r = try village(at: 4300)
        r.syncFeast()
        let before = r
        r.pass(to: 1 + 9 * 3600); r.syncFeast()
        #expect(r.sky == before.sky && r.feast == before.feast)
        // A minute without a look at the clock is still play
        r.pass(to: 1 + 9 * 3600 + 60)
        #expect(r.sky?.clock == 4360)
        r.pass(to: 50)
        #expect(r.sky?.clock == 4360, "a clock set back changes nothing")
        // Away it is an average day, whatever the season
        func away(_ clock: Double) throws -> Realm.Passed { var r = try village(at: clock); return r.pass(to: 400) }
        let all = try (0..<4).map { try away(Double($0) * Sky.season + 5) }
        #expect(all.allSatisfy { $0 == all[0] } && all[0].goods[.grain] ?? 0 > 0 && all[0].stone > 0)
    }
    @Test func timeInPiecesIsTheSameAsInOne() throws {
        let start = try village(at: 4300)
        var a = start, b = start
        a.pass(to: 601, isAway: false); for n in 2...601 { b.pass(to: Double(n)) }
        #expect(a.sky == b.sky && a.sky?.season == .summer)
        #expect(Goods.allCases.allSatisfy { a.have($0) == b.have($0) })
    }
    @Test func noSeasonMakesAnythingSmaller() throws {
        for (n, s) in Season.allCases.enumerated() {
            let r = try village(at: Double(n) * Sky.season), c = Census(r.base), pace = r.pace
            #expect(r.season == s)
            for g in Goods.allCases where g != .fish {
                let plain = c.makes[g.rawValue] * pace / 100
                #expect(plain > 0 && r.flow(g) >= plain, "\(s) \(g)")
                #expect(s.gifts.contains(g) ? r.flow(g) == c.makes[g.rawValue] * pace * 110 / 10_000 : r.flow(g) == plain, "\(s) \(g)")
            }
        }
        // And what really comes in: the same minutes, before the stores are full, in a season with a gift and in one without
        func grain(_ clock: Double) throws -> Int { var r = try village(at: clock), out = 0; for n in 1...5 { out += r.pass(to: 1 + Double(n) * 60).goods[.grain] ?? 0 }; return out }
        let plain = try grain(Sky.season * 3), summer = try grain(Sky.season)
        #expect(plain > 0 && summer > plain, "\(plain) \(summer)")
    }
    private func night(_ base: Base, _ time: DayTime?) -> Setup {
        var s = Setup(base: base, army: Army([.spear: 30, .owl: 4]), ranks: Troop.allCases.map { _ in 4 }, helpLevel: 1)
        s.time = time; s.season = time == nil ? nil : .winter
        return s
    }
    @Test func aNightBattleReplaysTheSame() throws {
        let b = Captain.fight(night(Campaign.villages[8].base, .night), .init(side: 3, width: 4)), day = Captain.fight(night(Campaign.villages[8].base, nil), .init(side: 3, width: 4))
        let again = try JSONDecoder().decode(Replay.self, from: JSONEncoder().encode(Replay(b)))
        #expect(again.setup.time == .night && again.setup.season == .winter && again.battle(at: Rules.longest).print == b.print)
        #expect(b.print != day.print)
        // By day, and in every season, it goes as without a clock
        for t in [DayTime.morning, .noon, .evening] { #expect(Captain.fight(night(Campaign.villages[8].base, t), .init(side: 3, width: 4)).print == day.print) }
        #expect(!String(decoding: try JSONEncoder().encode(day.setup), as: UTF8.self).contains("season"))
    }
    @Test func atNightATowerSeesATenthLessFarUnlessASearchlightIsNear() {
        /// The step in which the nest first aims at somebody who comes from the left.
        func first(_ time: DayTime?, _ light: Spot?) -> Int {
            var base = Base(buildings: [Building(id: 1, .keep, 1, at: Spot(24, 24)), Building(id: 2, .nest, 1, at: Spot(18, 14))])
            if let light { base.buildings.append(Building(id: 3, .searchlight, 1, at: light)) }
            var b = Battle(night(base, time))
            b.give(.land(.spear), x: 3500, y: 15_000)
            while !b.isOver, !b.pieces.contains(where: { $0.kind == .nest && $0.aims != nil }) { b.advance() }
            return b.step
        }
        #expect(first(.night, nil) > first(nil, nil) && first(.noon, nil) == first(nil, nil))
        #expect(first(.night, Spot(18, 18)) == first(nil, Spot(18, 18)), "lit")
        #expect(first(.night, Spot(28, 4)) == first(.night, nil), "too far away")
    }
    /// The same as at version 1.3.0 before reaches were kept: sixty nights with Radars and Searchlights, some of which fall.
    @Test func nightsWithLightsGoAsTheyAlwaysDid() {
        var all: UInt64 = 0xCBF2_9CE4_8422_2325, seen: Set<String> = [], fallen = 0
        for n in 0..<60 {
            var d = Dice(UInt64(n) + 1)
            var base = Base(buildings: [Building(id: 1, .keep, 6, at: Spot(14, 14))])
            for y in stride(from: 5, to: 27, by: 3) {
                for x in stride(from: 5, to: 27, by: 3) where !(12...17).contains(x) || !(12...17).contains(y) {
                    let k: Kind? = switch d.below(9) { case 0: .searchlight; case 1: .radar; case 2: .nest; case 3: .flak; case 4: .mortar; case 5: .laser; default: nil }
                    if let k { base.buildings.append(Building(id: 10 + base.buildings.count, k, 1 + d.below(3), at: Spot(x, y))) }
                }
            }
            var s = night(base, .night)
            s.army = Army([.spear: 30, .owl: 6, .bull: 4, .copter: 3]); s.might = 250
            let b = Captain.fight(s, .init(side: d.below(16), width: 4))
            fallen += b.pieces.count { [.radar, .searchlight].contains($0.kind) && !$0.isUp }
            seen.insert("\(b.print)")
            for c in "\(b.print)".utf8 { all = (all ^ UInt64(c)) &* 0x100_0000_01B3 }
        }
        #expect(seen.count > 55 && fallen > 60, "\(seen.count) \(fallen)")
        #expect(all == 10_388_050_413_309_776_076)
    }
    /// Many towers, Searchlights and Radars that do not reach each other: the night is no slower than the day by more than a little.
    @Test func aNightStepIsNotSlow() {
        func cost(_ time: DayTime) -> UInt64 {
            var base = Base(buildings: [Building(id: 1, .keep, 1, at: Spot(24, 24))])
            for n in 0..<80 {
                for (i, k) in [Kind.nest, .searchlight, .radar].enumerated() { base.buildings.append(Building(id: 10 + n * 3 + i, k, 1, at: Spot(n % 10 * 2 + [-22, 26, -22][i], n / 10 * 2 + [-22, -22, 26][i]))) }
            }
            base.grown = 12
            var b = Battle(night(base, time))
            let start = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
            for _ in 0..<10 { b.advance() }
            return clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - start
        }
        _ = cost(.noon)
        let day = cost(.noon), dark = cost(.night)
        #expect(dark < 5 * day, "\(day) \(dark)")
    }
    @Test func aBattleTakesTheTimeOfTheVillage() throws {
        let r = try village(at: Sky.season * 3 + 1100), s = try #require(r.setup(.village(1)))
        #expect(s.time == .night && s.season == .winter)
        #expect(Realm.Coming(r, 4).battle(for: r)?.setup.time == .night)
    }
    @Test func whoeverChoseALightKeepsIt() throws {
        func read(_ s: String) throws -> Settings.Light { try JSONDecoder().decode(Settings.self, from: Data(s.utf8)).light }
        #expect(Settings().light == .cycle)
        #expect(try read(#"{"light":"light"}"#) == .light && read(#"{"light":"dark"}"#) == .dark && read(#"{"light":"system","raidHeroes":[]}"#) == .system)
        // Before 1.3.0 this was what everybody had without choosing it
        #expect(try read(#"{"light":"system"}"#) == .cycle)
    }
}
