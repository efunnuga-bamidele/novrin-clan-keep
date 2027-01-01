import AppKit
@testable import KeepCore
@testable import NovrinClanKeep
import Testing

/// The lists that open over the field.
@MainActor @Suite struct ListTests {
    @Test func everyBuildingHasOneCard() {
        #expect(AppModel.buildRows.count == Set(AppModel.buildRows).count && Set(AppModel.buildRows) == Set(Kind.allCases).subtracting([.keep]))
        // Two full rows, so that up and down stay in their column
        #expect(AppModel.buildRows.count == 2 * AppModel.buildColumns)
    }
    /// A locked card names the Keep level that really opens it.
    @Test(arguments: [1, 3, 5]) func aLockedCardSaysTheRightLevel(_ level: Int) {
        let r = Demo.realm(level, isFull: false)
        #expect(r.level == level)
        for k in AppModel.buildRows {
            let s = BuildState.of(k, r), opens = (1...Rules.top).first { k.count(keep: $0) > 0 }!
            #expect(s.isLocked == (opens > level), "\(k)")
            if s.isLocked { #expect(s.tag == "Keep level \(opens)" && r.whyNotBuild(k) == .keep(opens), "\(k)") }
            if case .full(let n?) = s { #expect(r.whyNotBuild(k) == .keep(n), "\(k)") }
        }
        if level == 1 { #expect(BuildState.of(.shock, r).tag == "Keep level 6") }
    }
    @Test func arrowsGoOverTheCards() {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clan-keep-list-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let m = AppModel(folder: folder, isReal: false); m.hidesWelcome = true
        func key(_ k: FieldView.Key) { _ = m.field.onKey?(k) }
        m.panel = .build
        key(.arrow(1, 0)); key(.arrow(1, 0))
        #expect(m.row.map { AppModel.buildRows[$0] } == .thrower)
        key(.arrow(0, 1))
        #expect(m.row.map { AppModel.buildRows[$0] } == .hive)
        key(.arrow(0, -1)); key(.arrow(-1, 0)); key(.enter)
        #expect(m.hand == .placing(.nest))
    }
    /// A locked troop or help names what really opens it.
    @Test(arguments: [1, 4, 8]) func aLockedTroopSaysWhatOpensIt(_ level: Int) {
        let r = Demo.realm(level, isFull: false)
        #expect(TroopRows.all == Troop.allCases)
        for t in Troop.allCases {
            let has = r.base.buildings.filter { $0.kind == t.school }.map(\.level).max() ?? 0
            #expect(Opens.tag(t, r) == (has >= t.yard ? nil : "\(t.school.name) level \(t.yard)"), "\(t)")
        }
        for h in Help.allCases { #expect((Opens.tag(h, r) == nil) == r.base.buildings.contains { $0.kind == .hut }) }
    }
    @Test func arrowsGoOverTheTroops() {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clan-keep-list-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let m = AppModel(folder: folder, isReal: false); m.hidesWelcome = true; m.set(Demo.realm(4))
        func key(_ k: FieldView.Key) { _ = m.field.onKey?(k) }
        m.panel = .army
        key(.arrow(1, 0)); key(.arrow(0, 1))
        #expect(m.row == Troop.gunner.number)
        key(.arrow(0, -1)); key(.enter)
        #expect(m.realm.army[.spear] == 1)
        // A number never sends anybody home
        for n in 1...11 { key(.number(n)) }
        #expect(m.realm.army[.spear] == 1)
        key(.delete)
        #expect(m.realm.army[.spear] == 0)
        // The second row is shorter: from the last column to its last card
        key(.arrow(-1, 0)); key(.arrow(0, -1)); key(.arrow(1, 0)); key(.arrow(0, 1))
        #expect(m.row == 14)
    }
    /// A card of the Smithy is open exactly when the rules are, and names what is missing.
    @Test(arguments: [2, 5, 8]) func aSmithyCardSaysWhatIsMissing(_ level: Int) {
        let r = Demo.realm(level, isFull: false, hasWorks: true)
        for t in Troop.allCases {
            let s = RankState.of(t, r), why = r.whyNotRaise(t)
            #expect((s == .ready) == (why == nil) && s.isLocked == !r.knows(t) && (s == .finished) == (why == .top), "\(t)")
            if case .small(let n) = s { #expect(s.tag == "Smithy level \(n)" && r.level(.smithy) < n, "\(t)") }
        }
    }
    @Test func theSmithyRaisesTheChosenCard() {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clan-keep-list-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let m = AppModel(folder: folder, isReal: false); m.hidesWelcome = true; m.set(Demo.forge())
        m.panel = .smithy
        for _ in 0..<3 { _ = m.field.onKey?(.arrow(1, 0)) }
        #expect(RankState.of(.magpie, m.realm) == .ready)
        _ = m.field.onKey?(.enter)
        #expect(RankState.of(.magpie, m.realm) == .atWork && RankState.of(.spear, m.realm) == .busy)
    }
}
