import AppKit
@testable import KeepCore
@testable import NovrinClanKeep
import Testing

@MainActor private final class Place {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clan-keep-test-\(UUID().uuidString)")
    var time = 1_000_000_000.0
    private static let third = Demo.realm(3, army: 0, isFull: false)
    func model() -> AppModel { let m = AppModel(folder: folder, isReal: false) { [unowned self] in time }; m.hidesWelcome = true; return m }
    /// A village that can pay for the next steps.
    func village() -> AppModel { let m = model(); m.set(Self.third); m.tick(); time += Realm.mostAway; m.tick(); m.closeNotice(); return m }
    deinit { try? FileManager.default.removeItem(at: folder) }
}

@MainActor @Suite struct VillageTests {
    nonisolated private static let year = 365 * 86400.0
    /// The same village with so much honey.
    private static func honey(_ n: Int, _ r: Realm) throws -> Realm {
        var all = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(r)) as? [String: Any])
        all["honey"] = n
        return try JSONDecoder().decode(Realm.self, from: JSONSerialization.data(withJSONObject: all))
    }
    private static func middle(_ b: Building) -> (Double, Double) { (Double(b.at.x) + Double(b.kind.size) / 2, Double(b.at.y) + Double(b.kind.size) / 2) }
    /// Two buildings that can be raised now, not the Keep.
    private static func two(_ m: AppModel) throws -> (Building, Building) {
        let all = m.realm.base.buildings.filter { $0.kind != .keep && m.realm.whyNotRaise($0.id) == nil }
        try #require(all.count > 1)
        return (all[0], all[1])
    }

    /// The same army again: full camps and an empty cellar stop it, and nothing is paid for troops that do not come.
    @Test func trainingStopsAtFullCampsAndEmptyStores() throws {
        let p = Place(), m = p.village()
        while m.realm.whyNotTrain(.spear) == nil { m.train(.spear) }
        let full = m.realm
        #expect(full.whyNotTrain(.spear) == .room)
        m.train(.spear)
        #expect(m.realm == full && m.notice == Realm.Refusal.room.text)
        m.scout(.village(1)); Demo.lead(m, side: 4, seconds: 2); m.callHome(isSure: true); m.close()
        m.page = .village
        let want = m.realm.last[.spear], price = Troop.spear.price
        try #require(want > 3 && m.realm.raid == nil)
        while m.realm.army[.spear] > 0 { m.dismiss(.spear) }
        // Honey for three and a bit
        m.set(try Self.honey(price * 3 + price - 1, m.realm)); m.trainAgain()
        #expect(m.realm.army[.spear] == 3 && m.realm.honey == price - 1 && m.realm.isSound)
        m.trainAgain()
        #expect(m.realm.army[.spear] == 3 && m.realm.honey == price - 1 && m.notice != nil)
        // As soon as there is honey again, only the missing ones come
        m.set(try Self.honey(price * 1000, m.realm)); m.trainAgain()
        #expect(m.realm.army[.spear] == want && m.realm.honey == price * (1000 - want + 3))
    }
    /// Jobs go on while the app is closed. A clock set back holds them up and loses nothing, one set forward ends them.
    @Test(arguments: [0, -year, year]) func jobsEndWhileTheAppIsClosed(_ shift: Double) throws {
        let p = Place()
        var m = p.village()
        let (a, b) = try Self.two(m)
        m.raise(a.id); m.raise(b.id)
        try #require(m.realm.jobs.count == 2)
        m.leave()
        let stone = m.realm.stone, honey = m.realm.honey
        p.time += shift + (shift < 0 ? 0 : 7200)
        m = p.model()
        if shift < 0 {
            #expect(m.realm.jobs.count == 2 && m.realm.stone == stone && m.realm.honey == honey && m.troubles.isEmpty)
            m.leave(); p.time += 7200; m = p.model()
        }
        #expect(m.realm.jobs.isEmpty && m.realm.base.building(a.id)?.level == a.level + 1 && m.realm.base.building(b.id)?.level == b.level + 1 && m.realm.isSound)
        // Both are told, not only the last one
        #expect(m.notice?.contains("\(a.kind.name) is now level \(a.level + 1).") == true && m.notice?.contains("\(b.kind.name) is now level \(b.level + 1).") == true)
        m.leave(); m = p.model()
        #expect(m.realm.base.building(a.id)?.level == a.level + 1 && m.notice == nil)
    }
    /// What is in the hand may be raised, and still goes where the player puts it.
    @Test func aBuildingInTheHandCanBeRaised() throws {
        let p = Place(), m = p.village(), (a, _) = try Self.two(m), to = try #require(m.firstPlace(a.kind, without: a.id))
        m.pick(.building(a.id)); m.movePicked(); m.raisePicked()
        #expect(m.hand == .moving(a.id) && m.realm.job(a.id) != nil)
        p.time += 7200; m.tick()
        #expect(m.hand == .moving(a.id) && m.realm.base.building(a.id)?.level == a.level + 1)
        m.field.onPlace?("put \(to.x) \(to.y)")
        #expect(m.hand == nil && m.realm.base.building(a.id)?.at == to && m.realm.isSound)
    }
    /// Choosing another building puts the first one back. Otherwise the next click or Return would move a building nobody looks at.
    @Test func choosingAnotherBuildingEmptiesTheHand() throws {
        let p = Place(), m = p.village(), (a, b) = try Self.two(m), to = try #require(m.firstPlace(a.kind, without: a.id)), before = m.realm.base
        m.pick(.building(a.id)); m.movePicked()
        // As the Elder's "Show me" does it
        m.follow(.raise(b.id))
        #expect(m.hand == nil && m.pickedBuilding?.id == b.id)
        m.field.onRelease?(Double(to.x) + Double(a.kind.size) / 2, Double(to.y) + Double(a.kind.size) / 2, true)
        #expect(m.realm.base == before)
        m.choose(.wall); m.follow(.raise(b.id))
        #expect(m.hand == nil && m.pickedBuilding?.id == b.id)
    }
    /// A click on another building with one in the hand is no place for it: it stays in the hand, and nothing moves.
    @Test func oneBuildingIsNotPutOnAnother() throws {
        let p = Place(), m = p.village(), (a, b) = try Self.two(m), before = m.realm.base, at = Self.middle(b)
        m.pick(.building(a.id)); m.movePicked()
        _ = m.field.onPress?(at.0, at.1); m.field.onRelease?(at.0, at.1, true)
        #expect(m.hand == .moving(a.id) && m.realm.base == before && m.notice == Realm.Refusal.place.text)
        m.letGo()
        #expect(m.hand == nil && m.picked == .building(a.id))
    }
    /// Undo and redo over the end of a raise, then out of the plan: the raise stays, the moves do not.
    @Test func undoAndLeavingAPlanKeepWhatWasRaised() throws {
        let p = Place(), m = p.village(), (a, b) = try Self.two(m)
        m.raise(a.id); m.startPlan()
        func move(_ id: Int) throws { let k = m.plan!.base.building(id)!.kind, to = try #require(m.firstPlace(k, without: id)); m.field.onPlace?("building \(id)"); m.field.onPlace?("put \(to.x) \(to.y)") }
        try move(a.id); try move(b.id)
        let planned = m.plan!.base
        m.planUndo()
        m.field.onPlace?("building \(b.id)")
        p.time += 7200; m.tick()
        #expect(m.hand == .moving(b.id) && m.plan?.base.building(a.id)?.level == a.level + 1)
        m.planRedo()
        #expect(m.hand == nil && m.plan?.base.building(b.id)?.at == planned.building(b.id)?.at && m.plan?.base.building(a.id)?.level == a.level + 1)
        m.planUndo(); m.planUndo()
        #expect(m.plan?.base == m.plan?.start && m.plan?.base == m.realm.base)
        m.planRedo(); m.endPlan(uses: false)
        #expect(m.question == .dropPlan && m.plan != nil)
        m.endPlan(uses: false, isSure: true)
        #expect(m.plan == nil && m.question == nil && m.realm.base.building(a.id)?.at == a.at && m.realm.base.building(a.id)?.level == a.level + 1)
    }
    /// Taking up all walls lets go of a building in the hand: from then on the mouse draws walls.
    @Test func takingUpAllWallsEmptiesTheHand() throws {
        let p = Place(), m = p.village()
        try #require(!m.realm.base.walls.isEmpty)
        m.startPlan()
        let b = m.plan!.base.buildings[1], w = try #require(m.realm.base.walls.min())
        m.field.onPlace?("building \(b.id)")
        m.planTakeAllWalls()
        #expect(m.hand == nil && m.plan?.isWalls == true && m.plan?.base.walls.isEmpty == true)
        _ = m.field.onPress?(Double(w.x) + 0.5, Double(w.y) + 0.5); m.field.onRelease?(Double(w.x) + 0.5, Double(w.y) + 0.5, true)
        #expect(m.plan?.base.walls == [w] && m.plan?.base.building(b.id)?.at == b.at)
    }
    /// Walls are not raised out of a plan, and a plan made before they were raised does not take it back.
    @Test func wallsAndPlansDoNotUndoEachOther() throws {
        let p = Place(), m = p.village()
        let w = try #require(m.realm.base.walls.min()), level = m.realm.base.wallLevel
        try #require(m.realm.whyNotRaiseWalls == nil)
        m.pick(.wall(w)); m.startPlan(); m.raisePicked()
        #expect(m.realm.base.wallLevel == level)
        var old = m.realm.base; old.walls.remove(w)
        m.endPlan(uses: false); m.pick(.wall(w)); m.raisePicked()
        #expect(m.plan == nil && m.realm.base.wallLevel == level + 1)
        var r = m.realm; try r.take(plan: old)
        #expect(r.base.wallLevel == level + 1 && !r.base.walls.contains(w) && r.isSound)
    }
    /// Full stores take nothing more in, but what was paid comes back whole and stays.
    @Test func fullStoresGiveBackWhatWasPaid() throws {
        let p = Place(), m = p.village()
        m.train(.spear)
        p.time += Realm.mostAway; m.tick()
        #expect(m.realm.stone == m.realm.stoneRoom && m.realm.honey == m.realm.honeyRoom)
        m.dismiss(.spear)
        m.startPlan(); let walls = m.plan!.base.walls.count; try #require(walls > 0); m.planTakeAllWalls(); m.endPlan(uses: true)
        let stone = m.realm.stoneRoom + walls * Realm.wallPrice, honey = m.realm.honeyRoom + Troop.spear.price
        #expect(m.realm.stone == stone && m.realm.honey == honey)
        p.time += 3600; m.tick()
        #expect(m.realm.stone == stone && m.realm.honey == honey && m.realm.isSound)
    }
}
