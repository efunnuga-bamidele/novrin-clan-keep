import AppKit
@testable import KeepCore
@testable import NovrinClanKeep
import SpriteKit
import os
import Testing

/// Notes which grounds are drawn. While it is shut, drawing waits.
private final class Painter: Sendable {
    private let all = OSAllocatedUnfairLock(initialState: [Grounds.Key]()), isShut = OSAllocatedUnfairLock(initialState: false)
    var drawn: [Grounds.Key] { all.withLock { $0 } }
    func shut(_ on: Bool) { isShut.withLock { $0 = on } }
    func draw(_ k: Grounds.Key) -> NovrinClanKeep.Picture {
        all.withLock { $0.append(k) }
        let end = Date().addingTimeInterval(300)
        while isShut.withLock({ $0 }), Date() < end { usleep(2000) }
        return .draw(CGRect(x: -2, y: -2, width: 4, height: 4), scale: 1, isNight: false) { _ in }
    }
}

@MainActor @Suite struct GroundTests {
    private func scene(_ p: Painter) -> (FieldScene, Grounds) { let g = Grounds { p.draw($0) }; return (FieldScene(grounds: g), g) }
    private func look(_ l: Land, isLight: Bool = true) -> FieldLook { var f = FieldLook(); f.land = l; f.isLight = isLight; return f }
    private func wait(_ done: () -> Bool) async throws {
        // Counted, not timed: other tests may hold the main thread for long
        for _ in 0..<12000 where !done() { try await Task.sleep(for: .milliseconds(5)) }
        #expect(done())
    }

    /// The same building of both clans in one land: each must wear its own clan's look, there and back.
    @Test func buildingsWearTheirOwnClansLook() {
        let (f, _) = scene(Painter())
        func seen(_ isFoe: Bool) -> [ObjectIdentifier] {
            var l = look(.vale); l.base = Realm().base; l.isFoe = isFoe
            f.show(l, sharpness: 2)
            return f.houseTextures.map { ObjectIdentifier($0) }
        }
        let own = seen(false), foe = seen(true), again = seen(false)
        #expect(!own.isEmpty && Set(own).isDisjoint(with: foe) && Set(again) == Set(own))
    }
    @Test func aKnownGroundIsNotDrawnAgain() async throws {
        let p = Painter(), (f, _) = scene(p)
        for l in [Land.vale, .moor] { f.show(look(l), sharpness: 2); try await wait { f.isGrounded } }
        #expect(p.drawn.map(\.land) == [.vale, .moor])
        f.show(look(.vale), sharpness: 2)
        #expect(f.isGrounded, "at once")
        // Sharper than any ground is drawn
        for s in [1.4, 2.8, 4] { f.show(look(.vale), sharpness: s); #expect(f.isGrounded) }
        try await Task.sleep(for: .milliseconds(100))
        #expect(p.drawn.count == 2)
        // Another light is another ground, and never stands in for it
        p.shut(true); f.show(look(.vale, isLight: false), sharpness: 2)
        #expect(f.laid == nil)
        p.shut(false); try await wait { f.isGrounded }
        #expect(p.drawn.count == 3)
    }
    @Test func aLateGroundOfALandThatWasLeftIsNotShown() async throws {
        let p = Painter(), (f, g) = scene(p)
        p.shut(true)
        f.show(look(.moor), sharpness: 1); try await wait { p.drawn.count == 1 }
        #expect(f.laid == nil)
        f.show(look(.shore), sharpness: 1)
        var seen: [Land?] = []
        let lay = g.onDrawn
        g.onDrawn = { lay?(); seen.append(f.laid?.land) }
        p.shut(false); try await wait { f.isGrounded }
        #expect(p.drawn.map(\.land) == [.moor, .shore] && seen == [nil, .shore], "\(seen)")
    }
    @Test func atMostThreeAreKept() async throws {
        let p = Painter(), (f, g) = scene(p)
        for l in Land.allCases { f.show(look(l), sharpness: 1); try await wait { f.isGrounded }; #expect(g.kept.count <= 3) }
        #expect(g.kept.map(\.land) == Land.allCases.suffix(3))
        // What is drawn ahead never drives out the land that is shown
        for l in Land.allCases { f.drawAhead(l, sharpness: 1); try await wait { g.kept.contains { $0.land == l } }; #expect(g.kept.count == 3 && g.kept.contains { $0.land == f.look.land }) }
    }
    /// Land and sharpness change one after the other when a battle opens.
    @Test func onlyTheLastOfSeveralChangesIsDrawn() async throws {
        let p = Painter(), (f, _) = scene(p)
        for (l, s) in [(Land.vale, 1.0), (.vale, 2), (.fells, 2)] { f.show(look(l), sharpness: s) }
        try await wait { f.isGrounded }
        #expect(p.drawn.map(\.land) == [.fells])
    }
    /// The raid finds the ground that was drawn while its village was chosen.
    @Test func theGroundOfARaidIsDrawnAhead() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clan-keep-ground-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let m = AppModel(folder: folder, isReal: false); m.hidesWelcome = true; m.set(Demo.realm(2, army: 0))
        m.field.setFrameSize(NSSize(width: 1000, height: 660))
        m.page = .raids; m.target = .village(6)
        try await wait { m.field.field.isGrounded && m.field.field.hasGround(.shore) }
        m.scout(.village(6))
        #expect(m.field.field.look.land == .shore && m.field.field.isGrounded)
    }
}
