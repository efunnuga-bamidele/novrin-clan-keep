import AppKit
@testable import KeepCore
@testable import NovrinClanKeep
import Testing

@MainActor private final class Place {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clan-keep-test-\(UUID().uuidString)")
    var time = 1_000_000.0
    func model() -> AppModel { let m = AppModel(folder: folder, isReal: false) { self.time }; m.hidesWelcome = true; return m }
    deinit { try? FileManager.default.removeItem(at: folder) }
}

@MainActor @Suite struct ModelTests {
    /// A new village with room in its stores, some seconds into its first raid. All orders are given by then.
    private static func raid(_ p: Place) -> AppModel {
        let m = p.model()
        for _ in 0..<10 { m.train(.spear) }
        m.scout(.village(1))
        Demo.lead(m, side: 4, seconds: 4)
        return m
    }
    /// The clock of a village is asked once a second, for as long as the village is there.
    @Test func aVillageMayOutliveItsPlace() async throws {
        let m = Place().model()
        try await Task.sleep(for: .seconds(1.3))
        m.tick()
        #expect(m.realm.isSound)
    }
    /// Where the mouse points and where things are drawn are the same place, at every size of the view.
    @Test func theMouseFindsTheGroundItPointsAt() {
        let f = FieldView(frame: NSRect(x: 0, y: 0, width: 900, height: 600))
        for zoom in [1.0, 2.2, 0.6] {
            f.zoom(by: zoom, at: NSPoint(x: 200, y: 100))
            for (x, y) in [(0.0, 0.0), (16.5, 3.25), (31, 31)] { let g = f.ground(f.viewPoint(x, y)); #expect(abs(g.0 - x) < 1e-6 && abs(g.1 - y) < 1e-6) }
        }
    }
    /// The app may end at any moment of a raid. The next start goes on with the same battle, and in the end nothing was lost or won twice.
    @Test func aRaidSurvivesTheEndOfTheAppAtAnyMoment() {
        let p = Place()
        var m = p.model()
        m.set(Demo.realm(2, army: 0, isFull: false))
        let army = m.realm.army, battles = m.realm.battles
        m.scout(.village(1))
        Demo.lead(m, side: 4, seconds: 2)
        #expect(m.realm.raid != nil)
        for _ in 0..<12 where m.realm.raid != nil {
            let print = m.fight!.battle.print
            m.leave()
            m = p.model()
            #expect(m.fight?.battle.print == print && m.fight?.isPaused == true && m.page == .raids && m.realm.army.isEmpty)
            m.pause()
            Demo.run(m, seconds: 3)
        }
        while m.realm.raid != nil { Demo.run(m, seconds: 10) }
        #expect(m.realm.battles == battles + 1 && m.fight?.isDone == true && m.chronicle.entries.count == 1)
        #expect(Troop.allCases.allSatisfy { m.realm.army[$0] <= army[$0] })
        let after = m.realm
        m = p.model()
        #expect(m.realm.stars == after.stars && m.realm.army == after.army && m.realm.raid == nil && m.fight == nil)
    }
    /// While "Call everybody home?" is up, no way to pause or go on may run the battle behind the card.
    @Test func theBattleWaitsForTheAnswerWhetherToCallHome() {
        let p = Place(), m = Self.raid(p)
        m.callHome()
        let print = m.fight!.battle.print
        #expect(m.question == .callHome && m.fight!.isPaused && !m.canPause)
        m.pause(); Demo.run(m, seconds: 3)
        #expect(m.question == .callHome && m.fight!.isPaused && m.fight!.battle.print == print)
        // "Go on fighting"
        m.question = nil
        #expect(m.canPause)
        m.pause(); Demo.run(m, seconds: 1)
        #expect(!m.fight!.isPaused && m.fight!.battle.print != print)
    }
    private static func toTheEnd(_ m: AppModel) { for _ in 0..<60 where m.fight?.isDone == false { Demo.run(m, seconds: 10) } }
    /// Calling home early: the battle stands still until the answer, then everybody who stands or waits is back, and what was won is counted once.
    @Test func callingHomeEarlyKeepsWhatWasWon() throws {
        let p = Place()
        var m = Self.raid(p)
        for _ in 0..<600 where m.fight!.battle.outcome.loot == Purse() { Demo.run(m, seconds: 0.5) }
        let before = m.realm, b = m.fight!.battle
        #expect(!b.isOver && !b.home.isEmpty && b.outcome.loot != Purse())
        m.callHome()
        #expect(m.question == .callHome && m.realm.raid != nil && m.realm.army.isEmpty && m.realm.stone == before.stone && m.realm.honey == before.honey)
        m.callHome(isSure: true)
        let r = try #require(m.fight?.report), after = m.realm
        #expect(m.fight!.isDone && m.question == nil && after.raid == nil && after.army == b.home && r.outcome.loot == b.outcome.loot)
        #expect(after.stone == before.stone + r.won.stone + r.gift.stone && after.honey == before.honey + r.won.honey + r.gift.honey)
        #expect(r.won.stone + r.left.stone == b.outcome.loot.stone && r.won.honey + r.left.honey == b.outcome.loot.honey && r.won != Purse())
        #expect(after.starCount(1) == r.outcome.stars && after.festival?.raids == 1)
        // Once more changes nothing, nor does a new start
        m.callHome(isSure: true); m.pause(); Demo.run(m, seconds: 2)
        #expect(m.realm == after && m.chronicle.entries.count == 1)
        m.leave(); m = p.model()
        #expect(m.realm == after && m.fight == nil && m.chronicle.entries.count == 1)
    }
    /// Called home before anybody was hurt: the whole army is back, and nothing is won.
    @Test func callingHomeAtOnceCostsNobody() {
        let p = Place(), m = p.model()
        for _ in 0..<10 { m.train(.spear) }
        let before = m.realm
        m.scout(.village(1)); m.callHome()
        #expect(m.fight == nil && m.question == nil && m.realm == before)
        m.scout(.village(1)); Demo.lead(m, side: 4, seconds: 0.1)
        #expect(m.realm.raid != nil)
        m.callHome(); m.callHome(isSure: true)
        #expect(m.realm.raid == nil && m.realm.army == before.army && m.realm.stone == before.stone && m.realm.honey == before.honey && m.realm.starCount(1) == 0 && m.realm.festival?.raids == 0)
    }
    /// A pause stops the battle and changes nothing about how it ends. The same for an end of the app, also while the question is up.
    @Test func aRaidEndsTheSameWithPausesAndNewStarts() {
        let one = Place(), two = Place(), three = Place(), a = Self.raid(one), b = Self.raid(two)
        var c = Self.raid(three)
        let start = a.fight!.battle.print
        #expect(b.fight!.battle.print == start && c.fight!.battle.print == start && a.realm.raid != nil)
        Self.toTheEnd(a)
        for n in 0..<5 where !b.fight!.isDone {
            b.pause()
            let print = b.fight!.battle.print
            Demo.run(b, seconds: 5)
            #expect(b.fight!.isPaused && b.fight!.battle.print == print)
            b.pause(); Demo.run(b, seconds: Double(n + 1))
        }
        Self.toTheEnd(b)
        for n in 0..<5 where c.realm.raid != nil {
            if n % 2 == 1 { c.callHome() }
            c.leave(); c = three.model()
            #expect(c.question == nil && c.fight?.isPaused == true && c.chronicle.entries.isEmpty)
            c.pause(); Demo.run(c, seconds: Double(n + 1))
        }
        Self.toTheEnd(c)
        for m in [b, c] { #expect(m.fight!.isDone && m.fight!.battle.print == a.fight!.battle.print && m.fight!.report == a.fight!.report && m.realm == a.realm && m.chronicle.entries.count == 1) }
        #expect(a.fight!.report!.won != Purse() && a.realm.raid == nil)
    }
    /// Seeing a battle again, moving about in it, and quitting in the middle leave the village as it was.
    @Test func aReplayLeavesTheVillageAsItWas() {
        let p = Place()
        var m = Self.raid(p)
        Self.toTheEnd(m)
        let after = m.realm, print = m.fight!.battle.print
        m.watchAgain()
        #expect(m.fight?.isLive == false && m.fight?.isDone == false)
        Demo.run(m, seconds: 3); m.seek(60); m.pause(); m.pause(); m.order(5, 15)
        Self.toTheEnd(m)
        #expect(m.fight!.isDone && m.fight!.battle.print == print && m.fight!.report == nil)
        m.watchAgain(); Demo.run(m, seconds: 2)
        #expect(m.realm == after && m.chronicle.entries.count == 1)
        m.leave(); m = p.model()
        #expect(m.realm == after && m.fight == nil && m.chronicle.entries.count == 1)
    }
    /// From the card at the end straight into the next raid, with those who came back: a star already won brings no second gift.
    @Test func aSecondRaidStraightAfterCountsForItself() throws {
        let p = Place(), m = Self.raid(p)
        // Home with the first star, while somebody still stands
        for _ in 0..<600 where m.fight!.battle.outcome.stars == 0 { Demo.run(m, seconds: 0.5) }
        m.callHome(isSure: true)
        let first = try #require(m.fight?.report), between = m.realm
        #expect(first.newStars > 0 && first.gift != Purse() && between.army == first.home && !between.army.isEmpty)
        m.scout(.village(1))
        #expect(m.fight?.isBegun == false && m.fight?.isDone == false && m.fight?.battle.setup.army == between.army)
        Demo.lead(m, side: 4, seconds: 4)
        #expect(m.realm.raid?.id == first.id + 1 && m.realm.last == between.army)
        Self.toTheEnd(m)
        let second = try #require(m.fight?.report), both = first.outcome, o = second.outcome
        let new = (o.keep && !both.keep ? 1 : 0) + (o.defences && !both.defences ? 1 : 0) + (o.all && !both.all ? 1 : 0)
        #expect(second.newStars == new && m.realm.starCount(1) == first.newStars + new && m.realm.army == second.home)
        #expect(m.realm.stone == between.stone + second.won.stone + second.gift.stone && m.realm.honey == between.honey + second.won.honey + second.gift.honey)
        #expect(m.realm.battles == between.battles + 1 && m.chronicle.entries.count == 2 && Set(m.chronicle.entries.map(\.id)).count == 2)
    }
    /// A building may be ready while the player still plans. The plan stays good.
    @Test func aPlanOutlivesTheEndOfARaise() {
        let p = Place(), m = p.model()
        m.set(Demo.realm(2, isFull: false))
        let b = m.realm.base.buildings.first { m.realm.whyNotRaise($0.id) == nil && $0.kind != .keep }!
        m.raise(b.id)
        m.tick()
        m.startPlan()
        let one = m.realm.base.buildings.first { $0.kind == .quarry }!, to = m.firstPlace(.quarry)!
        m.field.onPlace?("building \(one.id)"); m.field.onPlace?("put \(to.x) \(to.y)")
        p.time += 400; m.tick()
        #expect(m.realm.jobs.isEmpty && m.realm.base.building(b.id)!.level == b.level + 1 && m.plan?.base.building(b.id)?.level == b.level + 1)
        m.endPlan(uses: true)
        #expect(m.plan == nil && m.realm.base.building(one.id)!.at == to && m.realm.base.building(b.id)!.level == b.level + 1)
    }
    /// Another size makes new pictures. Whoever stands on the field is still seen, also while the battle rests.
    @Test func troopsAreStillSeenAfterZoomingInAPause() {
        let p = Place(), m = p.model()
        m.set(Demo.realm(4, army: 0))
        m.scout(.village(8)); Demo.lead(m, side: 4, seconds: 5); m.pause()
        let before = m.field.field.fighterNodes, sharp = m.field.field.sharpness
        for z in [2.5, 1.6] { m.field.zoom(by: z) }
        #expect(m.field.field.sharpness != sharp && before > m.fight!.battle.pieces.count && m.field.field.fighterNodes >= m.fight!.battle.pieces.count { $0.kind != .wall || $0.isUp } + 2 * m.fight!.battle.fighters.count { $0.isUp })
    }
    /// The village without a mouse: build, train and send home, make better, raise.
    @Test func theVillageCanBeLedByKeys() {
        let p = Place(), m = p.model()
        func keys(_ k: FieldView.Key...) { for x in k { _ = m.field.onKey?(x) } }
        m.panel = .build
        keys(.arrow(1, 0))
        keys(.enter)
        #expect(m.hand == .placing(.nest))
        keys(.enter)
        #expect(m.realm.base.count(.nest) == 1)
        m.panel = .army
        keys(.arrow(0, 1), .enter, .enter, .enter, .delete)
        #expect(m.realm.army[.spear] == 2)
        m.panel = nil
        m.set(Demo.realm(3, isFull: false))
        keys(.tab(1), .enter)
        #expect(m.pickedBuilding != nil)
        m.pick(.building(1)); m.raisePicked()
        #expect(m.realm.job(1) != nil || m.realm.whyNotRaise(1) != nil)
        p.time += 400; m.tick()
        m.panel = .smithy
        keys(.arrow(0, 1), .enter)
        #expect(m.realm.troopJob?.troop == .spear || m.realm.whyNotRaise(.spear) != nil)
        m.panel = nil
        m.callRaiders(); m.startPlan()
        #expect(m.plan == nil)
        m.meetRaiders()
        #expect(m.fight?.kind == .defence)
    }
    /// Whoever trains with Return must not let raiders in with the same key.
    @Test func raidersWaitUntilAListIsClosed() {
        let p = Place(), m = p.model()
        m.set(Demo.realm(3, isFull: false)); m.isWatched = true
        m.panel = .army
        for _ in 0..<900 { m.tick() }
        #expect(!m.areRaidersNear && m.panel == .army)
        m.panel = nil; m.tick()
        #expect(m.areRaidersNear)
    }
    /// A list or a building opened while raiders ask: the question goes away, so Return belongs to the list, and comes back afterwards.
    @Test func raidersStepBackWhenAListIsOpened() {
        let p = Place(), m = p.model()
        m.set(Demo.realm(3, isFull: false))
        for _ in 0..<900 { m.tick() }
        #expect(m.areRaidersNear)
        // As "Train" on the page of raids does it
        m.page = .raids; m.page = .village; m.panel = .army
        #expect(!m.areRaidersNear && m.panel == .army)
        m.tick()
        #expect(!m.areRaidersNear)
        m.panel = nil; m.tick()
        #expect(m.areRaidersNear)
        m.pick(.building(1))
        #expect(!m.areRaidersNear && m.pickedBuilding != nil)
        m.letGo(); m.tick()
        #expect(m.areRaidersNear && m.realm.raid == nil)
    }
    /// Work of this thread alone, so that a busy computer changes nothing.
    private func work(_ what: () -> Void) -> Double { func t() -> Double { var s = timespec(); clock_gettime(CLOCK_THREAD_CPUTIME_ID, &s); return Double(s.tv_sec) + Double(s.tv_nsec) / 1e9 }; let a = t(); what(); return t() - a }
    private func wait(_ until: () -> Bool) async { for _ in 0..<6000 where !until() { try? await Task.sleep(for: .milliseconds(10)) } }
    /// The end of an attack is known from its beginning. It was worked out twice more on the main thread when the player closed it.
    @Test func closingAnAttackWorksNothingOutAgain() throws {
        let m = Place().model(), home = Demo.grown(4)
        m.start = { 7 }
        m.set(home)
        let planned = work { _ = Realm.Coming(m.realm, 7) }
        m.meetRaiders()
        var other = m.realm
        let closed = work { m.callHome() }
        #expect(closed < planned / 2, "closed in \(closed) s, the whole battle takes \(planned) s")
        let report = try #require(m.fight?.report), settled = other.settleAttack(), again = try #require(settled)
        #expect(report == again && m.realm == other && m.fight!.isDone && m.fight!.battle.isOver)
        m.close()
        #expect(m.fight == nil && m.realm.raid == nil)
    }
    /// The attack is worked out beside the main thread while the card asks, and it is the same one.
    @Test func raidersAreWorkedOutBeforeTheyCome() async throws {
        let p = Place(), m = p.model()
        m.start = { 7 }
        m.set(Demo.grown(4))
        m.callRaiders()
        await wait { m.isAttackReady }
        #expect(m.areRaidersNear && m.fight == nil && m.realm.raid == nil)
        // Time goes by while the player thinks: there is more to take
        p.time += 50
        // The same village without a warning: everything is worked out when they come
        let q = Place(), other = q.model()
        q.time = p.time; other.start = { 7 }
        other.set(m.realm); other.meetRaiders()
        let planned = work { _ = Realm.Coming(m.realm, 7) }
        #expect(work { m.letRaidersCome() } < planned / 2)
        #expect(m.fight?.whole == other.fight!.whole && m.realm == other.realm && !m.areRaidersNear)
        m.callHome(); other.callHome()
        #expect(m.fight!.battle.print == other.fight!.battle.print && m.fight!.report == other.fight!.report && m.realm == other.realm)
        #expect(m.fight!.battle.print == m.fight!.whole!.battle(at: Rules.longest).print)
    }
    /// The village changes, or the player answers, before the attack is ready.
    @Test func raidersComeToTheVillageAsItIsNow() async throws {
        let m = Place().model()
        m.start = { 7 }
        m.set(Demo.grown(4))
        m.callRaiders()
        await wait { m.isAttackReady }
        m.sell(try #require(m.realm.base.buildings.last).id)
        var other = m.realm
        m.letRaidersCome()
        #expect(m.fight == nil && m.areRaidersAwaited && !m.areRaidersNear)
        await wait { m.fight != nil }
        let whole = other.beginAttack(7)
        #expect(m.fight?.whole == whole && m.fight!.battle.setup.base == m.realm.base && !m.areRaidersAwaited)
    }
    @Test func raidersSentAwayDoNotComeLater() async {
        let m = Place().model()
        m.set(Demo.realm(3))
        m.letRaidersCome()
        #expect(m.areRaidersAwaited)
        m.sendRaidersAway()
        m.callRaiders(); m.sendRaidersAway()
        try? await Task.sleep(for: .seconds(1))
        #expect(!m.areRaidersAwaited && !m.isAttackReady && m.fight == nil && m.realm.raid == nil)
    }
    /// Raiders, too: whoever quits because it goes badly finds the same attack again.
    @Test func anAttackSurvivesTheEndOfTheApp() {
        let p = Place()
        var m = p.model()
        m.start = { 7 }
        m.set(Demo.realm(3))
        m.meetRaiders()
        Demo.run(m, seconds: 6)
        let print = m.fight!.battle.print, stone = m.realm.stone
        m.leave()
        m = p.model()
        #expect(m.fight?.kind == .defence && m.fight?.battle.print == print)
        m.callHome()
        #expect(m.fight?.isDone == true && m.fight?.report != nil && m.realm.raid == nil && m.realm.stone >= stone * 9 / 10)
        m.close()
        #expect(m.fight == nil)
    }
    /// What the quarries bring does not write a file every second.
    @Test func growingStoresDoNotWriteAllTheTime() throws {
        let p = Place(), m = p.model()
        m.leave()
        let file = p.folder.appendingPathComponent("village.json"), before = try Data(contentsOf: file)
        for _ in 0..<20 { p.time += 5; m.tick() }
        #expect(m.realm.stone > 320 && (try? Data(contentsOf: file)) == before)
        m.leave()
        #expect((try? Data(contentsOf: file)) != before)
    }
    /// One click never sells: the game asks, says what comes back, and Esc leaves everything as it was.
    @Test func sellingIsAskedFirst() throws {
        let p = Place(), m = p.model()
        m.set(Demo.realm(4))
        let b = try #require(m.realm.base.buildings.first { $0.kind == .thrower }), before = m.realm
        m.pick(.building(b.id))
        _ = m.field.onKey?(.delete)
        #expect(m.question == .sell(b.id) && m.realm == before)
        _ = m.field.onKey?(.escape)
        #expect(m.question == nil && m.realm == before && m.picked == .building(b.id))
        m.askSell(b.id); m.sell(b.id)
        #expect(m.question == nil && m.picked == nil && m.realm.base.building(b.id) == nil && m.realm.stone == before.stone + Realm.worth(b).stone && m.notice?.hasPrefix("Stone Thrower sold for ") == true)
        // What cannot be sold says why, and nothing is asked
        m.askSell(1)
        #expect(m.question == nil && m.notice == Realm.Refusal.last.text)
        m.leave()
        #expect(p.model().realm.base == m.realm.base)
    }
    /// The view shows the whole new field, it can be built on with the mouse, and it is there after a restart.
    @Test func boughtLandIsSeenAndUsed() throws {
        let p = Place(), m = p.model()
        m.set(Demo.realm(8))
        let zoom = m.field.fitZoom, land = m.realm.base.land
        m.askLand()
        #expect(m.question == .land)
        m.buyLand()
        #expect(m.question == nil && m.realm.base.grown == 1 && m.field.fitZoom < zoom && m.field.field.look.base.grown == 1)
        let s = Spot(land.lowerBound - 1, land.lowerBound - 1)
        m.choose(.wall)
        _ = m.field.onPress?(Double(s.x) + 0.5, Double(s.y) + 0.5); m.field.onRelease?(Double(s.x) + 0.5, Double(s.y) + 0.5, true); m.letGo()
        #expect(m.realm.base.walls.contains(s))
        // The keys reach it, too, and stop at the edge
        m.pick(.wall(s)); m.letGo()
        for _ in 0..<60 { _ = m.field.onKey?(.arrow(-1, 0)) }
        #expect(m.field.field.look.cursor?.x == -2)
        m.leave()
        let again = p.model()
        #expect(again.realm.base == m.realm.base && again.troubles.isEmpty && again.field.field.look.base.grown == 1)
        // Another clan's village keeps its size
        again.scout(.village(1))
        #expect(again.field.field.look.base.grown == 0 && again.field.fitZoom > 0)
    }
    /// The view goes far out, every corner comes to the middle, and the map leads there.
    @Test func theViewIsFree() throws {
        let p = Place(), m = p.model(), f = m.field
        m.set(Demo.realm(6))
        f.setFrameSize(NSSize(width: 1000, height: 600)); f.fit()
        let fit = f.field.zoom
        f.zoom(by: 0.001)
        #expect(abs(f.field.zoom - fit * 0.4) < 0.001)
        f.zoom(by: 1000)
        #expect(abs(f.field.zoom - 2.6) < 0.001)
        for (x, y) in [(3.0, 3.0), (29, 3), (29, 29), (3, 29)] {
            f.look(at: x, y)
            let v = f.viewPoint(x, y)
            #expect(abs(v.x - 500) < 1 && abs(v.y - 300) < 1, "\(x) \(y)")
        }
        // Near the edge a drag moves the view, in the middle it does not
        #expect(f.edge(NSPoint(x: 500, y: 300)) == .zero && f.edge(NSPoint(x: 2, y: 300)).width < -0.9 && f.edge(NSPoint(x: 500, y: 599)).height > 0.9)
    }
    /// A river drawn with a quick hand has no gaps, and a road over it becomes what it shall.
    @Test func groundIsDrawn() {
        let p = Place(), m = p.model()
        m.set(Demo.realm(4))
        m.take(.ground(.water))
        let free = m.realm.base.land.first { y in m.realm.base.land.allSatisfy { x in m.realm.base.fits(.wall, at: Spot(x, y)) } }!
        _ = m.field.onPress?(5.5, Double(free) + 0.5); m.field.onDrag?(12.5, Double(free) + 0.5); m.field.onRelease?(12.5, Double(free) + 0.5, false)
        #expect((5...12).allSatisfy { m.realm.base.ground[Spot($0, free)]?.isWater == true } && m.hand == .laying(.water))
        m.letGo(); m.take(.ground(nil))
        _ = m.field.onPress?(7.5, Double(free) + 0.5); m.field.onRelease?(7.5, Double(free) + 0.5, true)
        #expect(m.realm.base.ground[Spot(7, free)] == nil && m.realm.base.ground[Spot(8, free)] != nil)
    }
    /// What is laid is kept at once, and VoiceOver can lead a way from square to square.
    @Test func laidGroundIsKeptAndCanBeLedOn() throws {
        let p = Place(), m = p.model()
        m.set(Demo.realm(4)); m.leave()
        let n = p.model()
        n.take(.ground(.road))
        var laid: [Spot] = []
        for _ in 0..<5 {
            let all = n.field.places(), at = try #require(all.first { $0.id.hasPrefix("ground") && (laid.isEmpty || $0.words.contains("next to it")) })
            #expect(at.words.hasPrefix("Lay road") && n.hand == .laying(.road))
            n.field.onPlace?(at.id)
            let s = Spot(Int(at.x), Int(at.y))
            #expect(n.realm.base.ground[s] == .road && laid.last.map { abs($0.x - s.x) + abs($0.y - s.y) == 1 } ?? true)
            laid.append(s)
        }
        n.leave()
        #expect(p.model().realm.base.ground.count == n.realm.base.ground.count && n.realm.base.ground.count >= 5)
    }
    /// Several of the same are placed one after another, until it is put away or nothing more can be paid.
    @Test func severalArePlaced() throws {
        let p = Place(), m = p.model()
        m.set(Demo.realm(6))
        m.placesMany = true
        m.choose(.gunpost)
        let had = m.realm.base.count(.gunpost)
        for n in 1...3 {
            let s = try #require(m.firstPlace(.gunpost))
            _ = m.field.onPress?(Double(s.x) + 1, Double(s.y) + 1); m.field.onRelease?(Double(s.x) + 1, Double(s.y) + 1, true)
            #expect(m.realm.base.count(.gunpost) == had + n && m.hand == .placing(.gunpost))
        }
        m.letGo()
        #expect(m.hand == nil)
        m.askHire(); #expect(m.question == .hire)
        m.hire(); #expect(m.question == nil && m.realm.crews == 3)
    }
    /// Anything may be pressed at any time: the village stays sound, what is saved is what is there, and there is always a way back to the village.
    @Test(arguments: 0..<6) func noStepLeadsIntoADeadEnd(_ seed: Int) {
        let p = Place()
        var m = p.model(), dice = Dice(UInt64(seed) + 1), starts = UInt64(seed)
        m.start = { starts += 1; return starts }
        m.set(Demo.realm(1 + seed, army: seed, isFull: seed % 2 == 0))
        func roll(_ n: Int) -> Int { Int(dice.next() % UInt64(n)) }
        func spot() -> Spot { let all = m.realm.base.grid.squares; return Spot(all.lowerBound + roll(all.count), all.lowerBound + roll(all.count)) }
        for step in 0..<500 {
            let ids = m.realm.base.buildings.map(\.id)
            switch roll(44) {
            case 41: m.askHire()
            case 42: m.hire()
            case 43: m.placesMany.toggle(); m.field.look(at: Double(roll(40)) - 4, Double(roll(40)) - 4)
            case 36: m.pick(.building(ids[roll(ids.count)])); m.sellPicked()
            case 37: m.sell(ids[roll(ids.count)])
            case 38: m.askLand()
            case 39: m.buyLand()
            case 40: if m.question != nil { m.letGo() }
            case 0: m.page = [.village, .raids, .battles, .learn, .settings][roll(5)]
            case 1: m.panel = [nil, .build, .army, .smithy][roll(4)]
            case 2: m.choose((Kind.buildings + [.wall])[roll(Kind.buildings.count + 1)])
            case 3, 4: if m.page == .village { let s = spot(); _ = m.field.onPress?(Double(s.x), Double(s.y)); m.field.onRelease?(Double(s.x), Double(s.y), true) }
            case 5: if m.page == .village { let a = m.realm.base.buildings[roll(ids.count)].at, b = spot(); _ = m.field.onPress?(Double(a.x) + 0.5, Double(a.y) + 0.5); m.field.onDrag?(Double(b.x), Double(b.y)); m.field.onRelease?(Double(b.x), Double(b.y), false) }
            case 6: m.raise(ids[roll(ids.count)])
            case 7: m.raiseWalls()
            case 8: m.train(Troop.allCases[roll(Troop.allCases.count)])
            case 9: m.train(Help.allCases[roll(3)])
            case 10: m.trainAgain()
            case 11: m.raise(Troop.allCases[roll(Troop.allCases.count)])
            case 12: if m.page == .village, m.shownBattle == nil { m.startPlan() }
            case 13: m.planTakeAllWalls()
            case 14: m.planUndo()
            case 15: m.planRedo()
            case 16: m.endPlan(uses: roll(2) == 0, isSure: roll(2) == 0)
            case 17: m.scout(roll(2) == 0 ? .village(roll(30) + 1) : .endless(number: roll(1000) + 1, strength: roll(8) + 1))
            case 18, 19, 20: let s = spot(); m.order(Double(s.x), Double(s.y))
            case 21: m.pause()
            case 22: m.callHome(isSure: roll(2) == 0)
            case 23: m.close()
            case 24: m.practise()
            case 25: m.meetRaiders()
            case 26: m.startLesson(roll(4) + 1)
            case 27: if let e = m.chronicle.entries.first { m.watch(e) }
            case 28: m.seek(roll(3000))
            case 29: m.watchAgain()
            case 30: m.tryAgain()
            case 31: _ = m.field.onKey?([.arrow(1, 0), .arrow(0, -1), .enter, .tab(1), .number(roll(11) + 1), .space, .escape, .delete][roll(8)])
            case 32: let q = m.field.places().filter(\.isOn); if !q.isEmpty { m.field.onPlace?(q[roll(q.count)].id) }
            case 33: m.settings.hasTimes.toggle(); m.follow(m.realm.advice.what)
            case 34: p.time += Double(roll(400)); m.tick()
            default:
                m.leave()
                let old = m.realm
                m = p.model()
                m.start = { starts += 1; return starts }
                #expect(m.realm.base == old.base && m.realm.stars == old.stars && m.troubles.isEmpty, "step \(step)")
            }
            Demo.run(m, seconds: Double(roll(8)))
            #expect(m.realm.isSound, "seed \(seed) step \(step)")
            #expect(m.realm.raid == nil || m.fight != nil, "a raid without its battle")
        }
        // The way back, with nothing but what every player has
        m.question = nil
        if let f = m.fight { m.page = f.page; if m.realm.raid != nil { m.callHome(isSure: true); Demo.run(m, seconds: 1) }; m.close() }
        if m.plan != nil { m.page = .village; m.endPlan(uses: false, isSure: true) }
        m.page = .village
        #expect(m.fight == nil && m.realm.raid == nil && m.plan == nil)
        for _ in 0..<5 { m.letGo() }
        p.time += 400; m.tick()
        #expect(m.realm.jobs.isEmpty)
    }
}
