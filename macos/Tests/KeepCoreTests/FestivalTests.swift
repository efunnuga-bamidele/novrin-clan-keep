import Foundation
@testable import KeepCore
import Testing

@Suite struct FestivalTests {
    private let week = 604_800.0, monday = 2893 * 604_800.0 - 3 * 86_400
    private func raid(_ r: inout Realm, troops: Int, until steps: Int) throws {
        r.pass(to: 1); for n in 1...30 { r.pass(to: 1 + Double(n) * 28_000) }
        while r.army[.spear] < troops { try r.train(.spear) }
        var b = Battle(try #require(r.setup(.village(1))))
        for _ in 0..<troops { b.give(.land(.spear), x: 5500, y: 15_500) }
        let isBegun = r.begin(.village(1), b)
        #expect(isBegun)
        for _ in 0..<steps where !b.isOver { b.advance() }
        if !b.isOver { b.give(.home) }
        r.note(b)
        let report = r.settle(b)
        #expect(report != nil)
    }
    @Test func onlyARaidThatBroughtSomethingDownCounts() throws {
        var r = Realm(); r.syncFestival(at: monday)
        try raid(&r, troops: 1, until: 3)
        #expect(r.festivalProgress(0) == 0)
        try raid(&r, troops: 10, until: Rules.longest)
        #expect(r.festivalProgress(0) == 1 && r.festivalProgress(1) > 0)
    }
    @Test func aClockThatJumpsKeepsTheFestival() throws {
        var r = Realm(); r.syncFestival(at: monday + 60)
        try raid(&r, troops: 10, until: Rules.longest)
        let had = r.festival
        let isBack = r.syncFestival(at: monday - 60), isThere = r.syncFestival(at: monday + 60)
        #expect(!isBack && !isThere && r.festival == had)
        // The next week begins anew, and only once
        let isNext = r.syncFestival(at: monday + week), isTwice = r.syncFestival(at: monday + week + 5)
        #expect(isNext && !isTwice && r.festivalProgress(0) == 0 && r.festivalProgress(1) == 0)
        // A clock that was years ahead does not hold the festivals up
        r.syncFestival(at: monday + 200 * week)
        let isRight = r.syncFestival(at: monday + 2 * week)
        #expect(isRight)
    }
    @Test func aVillageFromBeforeFestivalsIsRead() throws {
        var r = Realm(); r.syncFestival(at: monday)
        var d = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(r)) as? [String: Any])
        d["festival"] = nil
        var old = try JSONDecoder().decode(Realm.self, from: JSONSerialization.data(withJSONObject: d))
        #expect(old.festival == nil && old.isSound)
        old.syncFestival(at: monday)
        #expect(old == r)
    }

    /// A clock far in the future must not make a village that the next start takes for damaged.
    @Test func aFarClockKeepsTheVillageSound() {
        for time in [3_628_800_000.0, 3_700_000_000, 3_999_999_999, 4_000_000_000, 9e15] {
            var r = Realm(); r.syncFestival(at: time)
            #expect(r.isSound, "\(time)")
        }
    }
}
