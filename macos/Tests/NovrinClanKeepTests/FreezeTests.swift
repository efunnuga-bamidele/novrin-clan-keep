import AppKit
import KeepCore
@testable import NovrinClanKeep
import os
import SpriteKit
import Testing

/// Nothing that takes long is the main thread's work. Work is counted, not seconds.
@MainActor struct FreezeTests {
    private func folder() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent("freeze \(UUID().uuidString)") }
    private func model(_ f: URL) -> AppModel { let m = AppModel(folder: f, isReal: false); m.hidesWelcome = true; return m }
    private func wait(_ done: () -> Bool) async throws {
        for _ in 0..<6000 where !done() { try await Task.sleep(for: .milliseconds(5)) }
        #expect(done())
    }

    @Test func aBattleDrawsNothingOnTheMainThread() async throws {
        let f = folder(); defer { try? FileManager.default.removeItem(at: f) }
        let m = model(f), s = m.field.field
        m.set(Demo.realm(8, army: 1)); s.isPatient = true
        let first = s.drawn.here
        m.scout(.village(12))
        Demo.lead(m, side: 4, seconds: 20)
        try await wait { s.isFinished }
        Demo.lead(m, side: 2, seconds: 60)
        m.callHome(isSure: true); m.close()
        try await wait { s.isFinished }
        #expect(s.drawn.here == first && s.drawn.beside > 50)
    }
    @Test func aRaisedBuildingShowsItsOldPictureMeanwhile() async throws {
        let s = FieldScene(grounds: Grounds { _ in .draw(CGRect(x: -2, y: -2, width: 4, height: 4), scale: 1, isNight: false) { _ in } })
        var l = FieldLook(); l.base.buildings = [Building(id: 1, .keep, 1, at: Spot(14, 14)), Building(id: 2, .house, 1, at: Spot(20, 20))]
        s.show(l, sharpness: 1); s.isPatient = true
        let old = s.houseTextures.map { $0.size() }, here = s.drawn.here
        l.base.buildings[1].level = 9; s.show(l, sharpness: 1)
        #expect(s.houseTextures.map { $0.size() } == old && s.drawn.here == here)
        let meanwhile = s.houseTextures
        try await wait { s.isFinished }
        #expect(s.houseTextures[0] === meanwhile[0] && s.houseTextures[1] !== meanwhile[1])
    }
    @Test func itGoesOnWhenTheGraphicsProcessorNeverAnswers() async throws {
        let s = FieldScene(grounds: Grounds { _ in .draw(CGRect(x: -2, y: -2, width: 4, height: 4), scale: 1, isNight: false) { _ in } })
        s.isPatient = true; s.preload = { _, _ in }
        s.show(FieldLook(), sharpness: 1)
        for _ in 0..<1000 where !s.isFinished { try await Task.sleep(for: .milliseconds(5)) }
        #expect(s.isFinished)
    }
    @Test func soundsAreMadeBesideTheMainThreadInOrderAndLateOnesAreDropped() async throws {
        let heard = OSAllocatedUnfairLock(initialState: [(Sound, Bool)]())
        let band = Band { s, _ in heard.withLock { $0.append((s, Thread.isMainThread)) } }, p = Player(isReal: true, band: band), three = Array(Sound.allCases.prefix(3))
        for s in three { p.play(s, Settings()) }
        band.queue.sync {}
        #expect(heard.withLock { $0.map(\.0) } == three && !heard.withLock { $0.contains(where: \.1) })
        band.queue.suspend()
        p.play(three[0], Settings())
        try await Task.sleep(for: .seconds(Band.latest + 0.1))
        p.play(three[1], Settings())
        band.queue.resume(); band.queue.sync {}
        #expect(heard.withLock { $0.map(\.0) } == three + [three[1]])
    }
    @Test func savingWaitsForNobodyAndLosesNothing() {
        let f = folder(); defer { try? FileManager.default.removeItem(at: f) }
        let m = model(f), file = f.appendingPathComponent("village.json")
        m.set(Demo.realm(4)); m.leave()
        let before = try? Data(contentsOf: file)
        AppModel.desk.suspend()
        m.set(Demo.realm(5)); m.leave(isLast: false)
        #expect(try! Data(contentsOf: file) == before, "the main thread does not write")
        m.set(Demo.realm(8)); m.leave(isLast: false)
        AppModel.desk.resume()
        m.leave()
        #expect(model(f).realm.base == Demo.realm(8).base)
    }
    @Test func aFieldThatStoodStillIsWoken() {
        let v = FieldView(frame: NSRect(x: 0, y: 0, width: 400, height: 300))
        v.isPaused = true; v.check()
        #expect(v.isPaused, "nothing moves")
        v.isBusy = true; v.isPaused = true; v.field.isPaused = true; v.check()
        #expect(!v.isPaused && !v.field.isPaused)
        let f = folder(); defer { try? FileManager.default.removeItem(at: f) }
        let m = model(f); m.field.isBusy = true; m.field.isPaused = true; m.tick()
        #expect(!m.field.isPaused)
    }
    /// Trees are scaled, and their size goes with it: pictures that come late may not change how large they stand.
    @Test func lateTreesStandAsLargeAsOthers() async throws {
        func scene() -> FieldScene { FieldScene(grounds: Grounds { _ in .draw(CGRect(x: -2, y: -2, width: 4, height: 4), scale: 1, isNight: false) { _ in } }) }
        func sizes(_ s: FieldScene) -> [[Int]] { s.plantNodes.map { [Int(($0.frame.width * 10).rounded()), Int(($0.frame.height * 10).rounded()), Int(($0.frame.minY * 10).rounded())] } }
        let now = scene(), late = scene()
        late.isPatient = true
        for s in [now, late] { s.show(FieldLook(), sharpness: 1) }
        try await wait { late.isFinished }
        let first = late.plantNodes
        #expect(first.count > 50 && sizes(late) == sizes(now))
        for s in [now, late] { s.show(FieldLook(), sharpness: 2) }
        try await wait { late.isFinished }
        #expect(sizes(late) == sizes(now))
        #expect(zip(first, late.plantNodes).allSatisfy { $0 === $1 }, "the trees stay, only their pictures change")
        #expect(late.plantNodes.allSatisfy { ($0.texture?.size().width ?? 0) > $0.frame.width / $0.xScale }, "they are sharper")
    }
    @Test func groundAndTurnGoOnWithoutAnAnswerToo() async throws {
        let g = Grounds { _ in .draw(CGRect(x: -2, y: -2, width: 4, height: 4), scale: 1, isNight: false) { _ in } }
        g.preload = { _, _ in }
        let v = FieldScene(grounds: g); v.isPatient = true; v.preload = { _, _ in }
        var l = FieldLook(); v.show(l, sharpness: 1)
        try await wait { v.isGrounded || { v.show(l, sharpness: 1); return v.isGrounded }() }
        l.turn = Turn(1)
        try await wait { v.canTurn(l, sharpness: 1) }
    }
}
