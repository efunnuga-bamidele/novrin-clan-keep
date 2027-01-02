import AppKit
@testable import KeepCore
@testable import NovrinClanKeep
import SwiftUI
import Testing

/// The lists that open over the field.
@MainActor @Suite struct ListTests {
    @Test func everyBuildingHasOneCard() {
        let all = AppModel.buildGroups.flatMap(\.items)
        #expect(all.count == Set(all).count && Set(all.compactMap { if case .kind(let k) = $0 { k } else { nil } }) == Set(Kind.allCases).subtracting([.keep]))
        #expect(Set(all).isSuperset(of: [.ground(.water), .ground(.road), .ground(.rail), .ground(nil)]))
        // Two rows are seen at once
        #expect(AppModel.buildGroups.allSatisfy { !$0.items.isEmpty && $0.items.count <= 2 * AppModel.buildColumns })
    }
    /// No building waits for a Keep level: what can be paid can be built, and the card shows what it costs now.
    @Test(arguments: [1, 3, 5]) func everyCardCanBeBuiltForItsPrice(_ level: Int) {
        let r = Demo.realm(level, isFull: false)
        #expect(r.level == level)
        for k in Kind.allCases where k != .keep {
            let s = BuildState.of(k, r), isThere = k.isSingle && r.base.count(k) > 0
            #expect(s == (isThere ? .built : r.whyNotBuild(k) == nil ? .ready : .short), "\(k)")
            #expect((s.tag == nil) != isThere, "\(k)")
            #expect(BuildState.words(k, r).contains("% more") == (!isThere && r.price(k) != k.price(1)), "\(k)")
        }
        if level == 1 { #expect(BuildState.words(.shock, r).hasPrefix("Your Keep does not provide for this yet, so this one costs 50% more.")) }
    }
    @Test("A card of the list that was open before cannot mark one that the shorter list does not have")
    func staleCard() {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clan-keep-list-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let m = AppModel(folder: folder, isReal: false); m.hidesWelcome = true; m.set(Demo.realm(4)); m.panel = .build
        for long in AppModel.buildGroups.indices {
            for short in AppModel.buildGroups.indices {
                m.openTab(long); let last = m.buildItems.count - 1
                m.point(at: last, in: .build); #expect(m.row(in: .build) == last)
                // The pointer lay on the last card of the long list, which tells of it only now
                m.openTab(short); m.point(at: last, in: .build)
                #expect(m.row(in: .build).map { m.buildItems.indices.contains($0) } != false, "\(long) to \(short)")
            }
        }
        // The list itself is drawn with it
        m.openTab(0); m.point(at: 99, in: .build); #expect(m.row(in: .build) == nil)
        let v = NSHostingView(rootView: BuildShelf(model: m)); v.frame = NSRect(x: 0, y: 0, width: 1280, height: 700); v.layoutSubtreeIfNeeded()
    }
    @Test func arrowsGoOverTheCards() {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clan-keep-list-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let m = AppModel(folder: folder, isReal: false); m.hidesWelcome = true
        func key(_ k: FieldView.Key) { _ = m.field.onKey?(k) }
        m.panel = .build
        key(.arrow(1, 0)); key(.arrow(1, 0))
        #expect(m.row.map { m.buildItems[$0] } == .kind(.thrower))
        key(.arrow(0, 1))
        #expect(m.row.map { m.buildItems[$0] } == .kind(.missiles))
        key(.tab(1)); #expect(m.buildTab == 1 && m.row == nil)
        key(.tab(-1)); key(.arrow(1, 0)); key(.enter)
        #expect(m.hand == .placing(.nest))
    }
    /// The marked card and the line at the foot follow whichever moved last, the keys or the pointer.
    @Test(arguments: [AppModel.Panel.build, .army, .smithy]) func keysAndPointerMarkOneCard(_ list: AppModel.Panel) {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clan-keep-list-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let m = AppModel(folder: folder, isReal: false); m.hidesWelcome = true; m.set(Demo.realm(4))
        func key(_ k: FieldView.Key) { _ = m.field.onKey?(k) }
        m.panel = list
        key(.arrow(1, 0))
        #expect(m.row(in: list) == 0)
        m.point(at: 5, in: list)
        #expect(m.row(in: list) == 5)
        // The keys go on from where the pointer was
        key(.arrow(1, 0))
        #expect(m.row(in: list) == 6)
        // A list that is closing neither shows a mark nor sets one
        let other = list == .army ? AppModel.Panel.smithy : .army
        m.point(at: 2, in: other)
        #expect(m.row(in: list) == 6 && m.row(in: other) == nil)
    }
    /// A locked troop or help names what really opens it.
    @Test(arguments: [1, 4, 8]) func aLockedTroopSaysWhatOpensIt(_ level: Int) {
        let r = Demo.realm(level, isFull: false)
        #expect(Set(TroopRows.all) == Set(Troop.allCases) && TroopRows.all.count == Troop.allCases.count && TroopRows.first.flatMap(TroopRows.of).count == TroopRows.columns)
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
        #expect(m.row == TroopRows.place(.gunner))
        key(.arrow(0, -1)); key(.enter)
        #expect(m.realm.army[.spear] == 1)
        // A number never sends anybody home
        for n in 1...11 { key(.number(n)) }
        #expect(m.realm.army[.spear] == 1)
        key(.delete)
        #expect(m.realm.army[.spear] == 0)
        // The second row is shorter: from the last column to its last card
        key(.arrow(-1, 0)); key(.arrow(0, -1)); key(.arrow(1, 0)); key(.arrow(0, 1))
        #expect(m.row == Troop.allCases.count + Help.allCases.count - 1)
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

    // MARK: The bar in a battle

    static let open: Realm = Demo.schools()
    /// All, some, one without helps, and helps nearly alone.
    nonisolated static let armies: [Army] = [
        Army(Dictionary(uniqueKeysWithValues: Troop.allCases.map { ($0, 1) }), [.balm: 1, .ward: 1, .roots: 1]),
        Army([.slinger: 3, .bull: 1, .gunner: 2, .tank: 1], [.ward: 1, .roots: 1]), Army([.tank: 1]), Army([.spear: 1], [.roots: 2])]
    /// Presses what stands on each slot, as the window and the menu would hear it.
    @Test(arguments: armies) func everyLabelChoosesItsOwnSlot(_ army: Army) throws {
        _ = NSApplication.shared
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clan-keep-list-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let m = AppModel(folder: folder, isReal: false); m.hidesWelcome = true
        var r = Self.open
        for t in Troop.allCases { for _ in 0..<army[t] { try r.train(t) } }
        for h in Help.allCases { for _ in 0..<army[h] { try r.train(h) } }
        m.set(r); m.scout(.village(3))
        let f = try #require(m.fight), d = AppDelegate()
        #expect(f.battle.setup.army == army)
        d.model = m; d.window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 50, height: 50), styleMask: [.borderless], backing: .buffered, defer: true); d.window.isReleasedWhenClosed = false
        let items = d.menu().items.flatMap { $0.submenu?.items ?? [] }
        func press(_ key: String) throws {
            if let i = items.first(where: { $0.keyEquivalent == key.lowercased() && $0.keyEquivalentModifierMask.isEmpty }) { if d.validateMenuItem(i) { d.command(i) }; return }
            let e = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil, characters: key, charactersIgnoringModifiers: key, isARepeat: false, keyCode: 200))
            m.field.keyDown(with: e)
        }
        let slots = BattleBar.slots(army), keys = slots.compactMap(\.key)
        #expect(slots.count == Troop.allCases.count { army[$0] > 0 } + Help.allCases.count { army[$0] > 0 } && Set(keys).count == keys.count)
        for s in slots { guard let k = s.key else { #expect(keys.count >= BattleBar.troopKeys.count); continue }; f.choice = nil; try press(k); #expect(f.choice == s.choice, "\(k)") }
        // A key without a slot does nothing
        for k in BattleBar.troopKeys + Help.allCases.map(\.key) where !keys.contains(k) { f.choice = nil; try press(k); #expect(f.choice == nil && m.fight === f, "\(k)") }
        for n in [0, 12, 99] { f.choice = nil; _ = m.field.onKey?(.number(n)); #expect(f.choice == nil) }
    }
    /// Everybody at once: no names, but all pictures, and still wide enough for a finger.
    @Test func allSlotsFit() {
        let n = Troop.allCases.count + Help.allCases.count, w = BattleBar.width(934, n)
        #expect(w * Double(n) + BattleBar.gap * Double(n) + BattleBar.split <= 934.01 && w >= 44 && !BattleBar.hasNames(w) && BattleBar.hasNames(BattleBar.width(934, 15)))
    }
    /// Fifteen slots in the smallest window: 934 points are left beside the pages.
    @Test func fifteenSlotsFitWithTheirNames() {
        let w = BattleBar.width(934, 15), font = NSFont.systemFont(ofSize: BattleBar.letters(w), weight: .bold)
        #expect(w * 15 + BattleBar.gap * 15 + BattleBar.split <= 934.01)
        let round = NSFont(descriptor: font.fontDescriptor.withDesign(.rounded)!, size: font.pointSize)!
        for n in Troop.allCases.map(\.name) + Help.allCases.map(\.name) { let long = NSAttributedString(string: n, attributes: [.font: round]).size().width; #expect(long * 0.86 <= w, "\(n) \(long) of \(w)") }
    }
}
