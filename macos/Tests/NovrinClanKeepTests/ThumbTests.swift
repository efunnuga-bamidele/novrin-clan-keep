import AppKit
@testable import KeepCore
@testable import NovrinClanKeep
import SwiftUI
import Testing

/// Small pictures never hold up the window. Work is counted, not seconds.
@MainActor @Suite(.serialized) struct ThumbTests {
    private func patient(most: Int = 200, bytes: Int = 32_000_000) -> ThumbStore { let s = ThumbStore(most: most, mostBytes: bytes); s.isPatient = true; return s }
    private func wait(_ isIt: () -> Bool) async { for _ in 0..<1500 where !isIt() { try? await Task.sleep(for: .milliseconds(10)) } }
    private func rest(_ s: ThumbStore) async { await wait { s.isIdle } }

    @Test(arguments: [AppModel.Page.raids, .battles, .learn, .country, .trade, .village]) func noPageDrawsOnTheMainThread(_ page: AppModel.Page) async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clan-keep-thumb-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let m = AppModel(folder: folder, isReal: false); m.hidesWelcome = true
        m.set(Demo.realm(8, army: 1)); m.scout(.village(3)); Demo.lead(m, side: 4, seconds: 160)
        if let f = m.fight, let r = f.report { var c = Chronicle(); c.add(r, Replay(f.battle), date: 1); m.close(); m.set(c) }
        let store = Thumbs.store, w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1280, height: 800), styleMask: .titled, backing: .buffered, defer: true)
        store.isPatient = true; w.isReleasedWhenClosed = false
        defer { store.isPatient = false; w.contentView = nil }
        for panel in page == .village ? [AppModel.Panel.smithy, .army, .build] : [nil] {
            m.page = page; m.panel = panel
            store.forget()
            let here = store.drawn.here, beside = store.drawn.beside
            w.contentView = NSHostingView(rootView: RootView(model: m)); w.contentView?.layoutSubtreeIfNeeded()
            await wait { store.drawn.beside > beside && store.isIdle }
            #expect(store.drawn.here == here && store.drawn.beside > beside, "\(page) \(panel.map { "\($0)" } ?? "")")
        }
    }
    @Test func twoAskersGetOneDrawing() async {
        let s = patient(), w = Thumbs.building(.keep, 3)
        s.want(w); s.want(Thumbs.building(.keep, 3))
        await rest(s)
        #expect(s.drawn == (0, 1) && s.slot(w).image != nil)
        s.want(w); await rest(s)
        #expect(s.drawn == (0, 1))
    }
    @Test func whatIsNoLongerWantedIsNotDrawn() async {
        let s = patient(), all = Troop.allCases.map(Thumbs.troop)
        for w in all { s.want(w) }
        for w in all.dropFirst(2) { s.drop(w.key) }
        await rest(s)
        #expect(s.drawn == (0, 2) && s.slot(all[2]).image == nil)
    }
    /// A view that was scrolled away and comes back still looks at the same place.
    @Test func whoComesBackSeesThePicture() async {
        let s = patient(), w = Thumbs.troop(.bull), seen = s.slot(w)
        s.want(w); s.drop(w.key); s.want(w)
        await rest(s)
        #expect(seen.image != nil)
    }
    @Test func theStoreStaysWithinItsBounds() async {
        let few = patient(most: 5)
        for t in Troop.allCases { let w = Thumbs.troop(t); few.want(w); await rest(few); few.drop(w.key) }
        #expect(few.count == 5 && few.drawn.beside == Troop.allCases.count)
        let small = patient(bytes: 300_000)
        for t in Troop.allCases { let w = Thumbs.troop(t); small.want(w); await rest(small); small.drop(w.key); #expect(small.bytes <= 300_000) }
        // What is being looked at stays, however much it is
        let seen = patient(most: 2), all = Troop.allCases.prefix(6).map(Thumbs.troop)
        for w in all { seen.want(w) }
        await rest(seen)
        #expect(all.allSatisfy { seen.slot($0).image != nil })
    }
    @Test func sixtyBattlesInFourVillagesDrawFourPictures() async {
        let s = patient()
        for n in 0..<60 {
            var b = Campaign.villages[n % 4].base
            // Other numbers, the same village
            b.buildings = b.buildings.map { Building(id: $0.id + n * 1000, $0.kind, $0.level, at: $0.at) }
            s.want(Thumbs.village(b, .vale, isLight: true, width: 236))
        }
        await rest(s)
        #expect(s.drawn == (0, 4))
    }
    /// Nothing may move when a picture comes, and none is larger than it is shown.
    @Test func theSizeIsKnownBefore() {
        for w in Thumbs.lists(Demo.realm(8, army: 1)) + [Thumbs.building(.keep, 8), Thumbs.village(Base(), .moor, isLight: false, width: 236)] {
            let i = w.draw()
            #expect(i.width == w.width && i.height == w.height && i.width <= 320 && i.height <= 320, "\(w.key): \(i.width) × \(i.height), said \(w.width) × \(w.height)")
        }
    }
}
