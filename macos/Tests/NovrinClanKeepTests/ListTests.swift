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
}
