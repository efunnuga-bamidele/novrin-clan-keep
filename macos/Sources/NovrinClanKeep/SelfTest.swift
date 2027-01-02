#if DEBUG
import AppKit
import KeepCore
import OSLog

/// The app's own buttons, found and pressed the way VoiceOver does it. Only this app is touched.
@MainActor enum Controls {
    static func wake() { _ = NSApp.perform(NSSelectorFromString("accessibilitySetValue:forAttribute:"), with: true, with: "AXEnhancedUserInterface") }
    private static func all(_ e: AnyObject, _ depth: Int = 0) -> [AnyObject] { depth > 60 ? [] : [e] + (e.accessibilityChildren?() ?? []).flatMap { all($0 as AnyObject, depth + 1) } }
    static func find(_ name: String) -> AnyObject? {
        for w in NSApp.windows { if let v = w.contentView, let f = all(v).first(where: { e in (e.accessibilityLabel?() ?? nil)?.hasPrefix(name) == true && (e.accessibilityRole?() ?? nil) == .button && e.isAccessibilityEnabled?() != false }) { return f } }
        return nil
    }
    static var names: [String] { NSApp.windows.compactMap(\.contentView).flatMap { all($0) }.compactMap { e in (e.accessibilityRole?() ?? nil) == .button ? (e.accessibilityLabel?() ?? nil) : nil } }
    @discardableResult static func press(_ name: String) async -> Bool {
        for _ in 0..<100 {
            if let e = find(name) { let ok = e.accessibilityPerformPress?() ?? false; try? await Task.sleep(for: .milliseconds(60)); return ok }
            try? await Task.sleep(for: .milliseconds(20))
        }
        return false
    }
}
/// `NOVRIN_SELFTEST=<empty folder>` plays through the app's own buttons, keys, menu and field, with its data in that folder. The window
/// stays invisible, and there is no sound. Exit code 0 when everything was right.
@MainActor enum SelfTest {
    static let folder = ProcessInfo.processInfo.environment["NOVRIN_SELFTEST"].map { URL(fileURLWithPath: $0, isDirectory: true) }
    private static var bad = 0
    private static var checks = 0

    static func runIfAsked(_ app: AppDelegate) -> Bool {
        guard let folder else { return false }
        Task { try? await Task.sleep(for: .seconds(58)); say("done within a minute", false); exit(1) }
        Task {
            await run(app, folder)
            print(bad == 0 ? "ok   all \(checks) checks" : "BAD  \(bad) of \(checks) wrong")
            exit(bad == 0 ? 0 : 1)
        }
        return true
    }
    private static func say(_ what: String, _ ok: Bool) { checks += 1; if !ok { bad += 1 }; print(ok ? "ok  " : "BAD ", what); fflush(stdout); if bad == 3 { print("BAD  stopped after three"); exit(1) } }
    private static func expect(_ what: String, within seconds: Double = 4, _ check: () -> Bool) async {
        let end = Date().addingTimeInterval(seconds)
        while !check(), Date() < end { try? await Task.sleep(for: .milliseconds(15)) }
        say(what, check())
    }
    private static func pads(_ v: NSView) -> [MapPad.Pad] { (v as? MapPad.Pad).map { [$0] } ?? v.subviews.flatMap(pads) }
    private static func rest(_ s: Double = 0.05) async { try? await Task.sleep(for: .seconds(s)) }
    /// As the keyboard: the menu first, then the window.
    private static func key(_ code: UInt16, _ text: String, _ flags: NSEvent.ModifierFlags = [], in w: NSWindow) {
        var e = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: w.windowNumber, context: nil,
                                 characters: text, charactersIgnoringModifiers: text, isARepeat: false, keyCode: code)!
        // The menu wants an event with everything a keyboard gives. It is only handed to this app's menu, never sent to the system
        if flags.contains(.command), let c = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: true) {
            c.flags = flags.contains(.shift) ? [.maskCommand, .maskShift] : .maskCommand
            e = NSEvent(cgEvent: c) ?? e
        }
        if NSApp.mainMenu?.performKeyEquivalent(with: e) != true { w.firstResponder?.keyDown(with: e) }
    }

    private static func run(_ app: AppDelegate, _ root: URL) async {
        let w = app.window!, m = app.model!, f = m.field, data = root.appendingPathComponent("data")
        let began = ProcessInfo.processInfo.systemUptime
        var time = 1_798_545_600.0
        m.now = { time }
        m.start = { 20 }
        Controls.wake()
        Snapshot.hide(w, size: "1200x740")
        func mouse(_ t: NSEvent.EventType, _ x: Double, _ y: Double) {
            let e = NSEvent.mouseEvent(with: t, location: f.convert(f.viewPoint(x, y), to: nil), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: w.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
            switch t { case .leftMouseDown: f.mouseDown(with: e); case .leftMouseDragged: f.mouseDragged(with: e); default: f.mouseUp(with: e) }
        }
        func click(_ x: Double, _ y: Double) { mouse(.leftMouseDown, x, y); mouse(.leftMouseUp, x, y) }
        func drag(_ from: (Double, Double), _ to: (Double, Double)) { mouse(.leftMouseDown, from.0, from.1); for i in 1...20 { let t = Double(i) / 20; mouse(.leftMouseDragged, from.0 + (to.0 - from.0) * t, from.1 + (to.1 - from.1) * t) }; mouse(.leftMouseUp, to.0, to.1) }
        func fightOn(_ most: Double = 160) { Demo.run(m, seconds: most) }
        let file = Shelf<Realm>(folder: data, name: "village", copies: 3)

        say("nothing real is touched and nothing is heard", !m.player.isReal && root.path.count > 1)
        say("the window cannot get too small", w.contentMinSize.width >= 1000 && w.contentMinSize.height >= 640)

        // The lesson, by VoiceOver's places
        await expect("a new player is offered the lesson") { Controls.find("Play the short lesson") != nil && f.window === w }
        say("it begins", await Controls.press("Play the short lesson") && m.fight?.kind == .lesson(1) && m.page == .learn)
        await expect("the field moves along to its page") { f.window === w }
        await expect("VoiceOver finds the places to land") { Controls.find("Land Spearfolk, bottom") != nil }
        for _ in 0..<12 { await Controls.press("Land Spearfolk, bottom") }
        await expect("VoiceOver lands troops") { m.fight?.battle.fighters.count == 12 && m.fight?.choice == .troop(.slinger) }
        fightOn()
        say("the first lesson is won", m.fight?.isDone == true && m.fight!.battle.outcome.isWin)
        await expect("the next one follows") { Controls.find("Next lesson") != nil }
        await Controls.press("Next lesson")
        say("it is the second", m.fight?.kind == .lesson(2))

        // Keys in a battle
        await rest(0.2)
        w.makeFirstResponder(f)
        let first = Troop.allCases.first { m.fight!.battle.left[$0] > 0 }!
        key(18, "1", in: w)
        say("1 chooses the first in the bar", m.fight?.choice == .troop(first))
        for _ in 0..<2 { key(36, "\r", in: w) }
        say("Return lands at the marked place", m.fight?.battle.fighters.count == 1)
        key(49, " ", in: w)
        say("Space covers it", m.fight?.isPaused == true && !f.isBusy)
        let still = m.fight!.battle.step
        fightOn(1)
        say("and time stands still", m.fight?.battle.step == still)
        click(2.5, 20.5)
        say("a click only goes on, and lands nobody", m.fight?.isPaused == false && m.fight?.battle.fighters.count == 1)
        m.callHome()
        await Controls.press("To your village")
        m.page = .village
        say("lessons cost and bring nothing", m.realm.battles == 0 && m.fight == nil || m.fight == nil && m.realm.allStars == 0)

        // Building
        await rest(0.2)
        say("Build opens the list", await Controls.press("Build") && m.panel == .build)
        await expect("the Arrow Nest is in it") { Controls.find("Arrow Nest, 0 built") != nil }
        await Controls.press("Arrow Nest, 0 built")
        say("it is in the hand", m.hand == .placing(.nest))
        await rest()
        let at = m.firstPlace(.nest)!
        say("a click on the field reaches the field", w.contentView!.hitTest(w.contentView!.superview!.convert(f.convert(f.viewPoint(Double(at.x) + 1, Double(at.y) + 1), to: nil), from: nil)) === f)
        let stone = m.realm.stone
        click(16, 16)
        say("not on the Keep", m.realm.base.count(.nest) == 0 && m.player.asked.last == .no)
        click(Double(at.x) + 1, Double(at.y) + 1)
        let nest = m.realm.base.building(at: at)
        say("a click builds it", nest?.kind == .nest && m.realm.stone < stone && m.hand == nil && m.picked == .building(nest!.id))
        await expect("and it is saved") { file.load(isSound: \.isSound).value?.base == m.realm.base }
        let to = Spot(6, 6)
        drag((Double(at.x) + 1, Double(at.y) + 1), (7, 7))
        say("dragged, it stands elsewhere", m.realm.base.building(nest!.id)?.at == to)
        m.choose(.wall)
        drag((10.5, 7.5), (14.5, 7.5))
        say("walls are drawn with the mouse", m.realm.base.walls.count == 5 && m.hand == .placing(.wall))
        key(53, "\u{1b}", in: w)
        say("Esc puts them away", m.hand == nil)

        // The small map, life in the village and the ground
        if let p = pads(w.contentView!).first {
            let old = f.field.middle
            for (kind, at) in [(NSEvent.EventType.leftMouseDown, NSPoint(x: p.bounds.width * 0.25, y: p.bounds.midY)), (.leftMouseUp, NSPoint(x: p.bounds.width * 0.25, y: p.bounds.midY))] {
                if let e = NSEvent.mouseEvent(with: kind, location: p.convert(at, to: nil), modifierFlags: [], timestamp: 0, windowNumber: w.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1) { kind == .leftMouseDown ? p.mouseDown(with: e) : p.mouseUp(with: e) }
            }
            say("a click on the small map goes there", f.field.middle.x < old.x - 200)
            f.fit()
        } else { say("the small map is there", false) }
        // The view turned
        key(53, "\u{1b}", in: w)
        let straight = f.viewPoint(7, 7)
        key(47, ".", in: w)
        await expect("the key turns the view") { f.field.look.turn.n == 1 && hypot(f.viewPoint(7, 7).x - straight.x, f.viewPoint(7, 7).y - straight.y) > 100 }
        click(7, 7)
        say("a click finds the same building there", m.picked == .building(nest!.id))
        key(53, "\u{1b}", in: w)
        _ = await Controls.press("Turn left")
        await expect("the button turns it back") { f.field.look.turn.n == 0 && f.viewPoint(7, 7) == straight }
        key(9, "v", in: w)
        say("V shows life in the village", m.panel == .life)
        key(9, "v", in: w)
        say("and closes it", m.panel == nil)
        m.take(.ground(.water))
        drag((3.5, 10.5), (8.5, 10.5))
        say("a river is drawn with the mouse", m.realm.base.ground.count == 6)
        m.take(.ground(.road))
        drag((5.5, 8.5), (5.5, 12.5))
        say("a road crosses it on a bridge", m.realm.base.ground[Spot(5, 10)] == .bridge && m.realm.base.ground.count == 10)
        m.take(.ground(nil))
        drag((5.5, 8.5), (5.5, 12.5)); drag((3.5, 10.5), (8.5, 10.5))
        say("and both are taken up again", m.realm.base.ground.isEmpty)
        key(53, "\u{1b}", in: w)

        // The plan
        key(37, "l", in: w)
        say("L plans", m.plan != nil)
        drag((7, 7), (24, 24))
        say("a building moves in the plan only", m.plan?.base.building(nest!.id)?.at == Spot(23, 23) && m.realm.base.building(nest!.id)?.at == to)
        key(6, "z", .command, in: w)
        say("⌘Z takes it back", m.plan?.base == m.realm.base)
        await Controls.press("Take up all walls")
        drag((10.5, 24.5), (14.5, 24.5))
        say("walls go through the hand", m.plan?.inHand == 0 && m.plan!.base.walls == Set((10...14).map { Spot($0, 24) }))
        await Controls.press("Use this plan")
        say("the plan is used", m.plan == nil && m.realm.base.walls.contains(Spot(12, 24)) && m.realm.isSound)

        // Selling and land
        m.pick(.building(nest!.id))
        say("Sell asks first", await Controls.press("Sell") && m.question == .sell(nest!.id) && m.realm.base.building(nest!.id) != nil)
        await Controls.press("Keep it")
        say("and nothing is sold", m.question == nil && m.realm.base.building(nest!.id) != nil)
        m.letGo()
        say("Land opens its dialog", await Controls.press("More land") && m.question == .land)
        await Controls.press("Close")
        say("and closes it", m.question == nil && m.realm.base.grown == 0)
        m.pick(.building(nest!.id))
        key(51, "\u{7f}", in: w)
        await Controls.press("Sell it")
        say("sold for half", m.realm.base.building(nest!.id) == nil && m.notice == "Arrow Nest sold for 45 stone.")

        // Troops
        time += 3_600
        m.tick()
        key(17, "t", in: w)
        await expect("T opens the troops") { m.panel == .army && Controls.find("Train Spearfolk") != nil }
        for _ in 0..<12 { await Controls.press("Train Spearfolk") }
        say("twelve are ready at once", m.realm.army[.spear] == 12)

        // A raid
        key(21, "4", .command, in: w)
        await expect("⌘4 goes to the raids") { m.page == .raids && Controls.find("Go there") != nil }
        await Controls.press("Go there")
        await expect("the village can be looked at") { m.fight?.kind == .raid(.village(1)) && f.window === w && Controls.find("Leave") != nil }
        await Controls.press("Leave")
        say("leaving before the first troop costs nothing", m.fight == nil && m.realm.army[.spear] == 12 && m.realm.battles == 0)
        await rest()
        await Controls.press("Go there")
        await rest(0.1)
        click(16, 16)
        say("nobody lands in the middle of the village", m.fight?.battle.fighters.isEmpty == true && m.realm.raid == nil)
        let p = Captain.spot(m.fight!.battle.setup.base, 2)!, land = (Double(p.0) / 1000, Double(p.1) / 1000)
        mouse(.leftMouseDown, land.0, land.1)
        Demo.run(m, seconds: 0.8)
        mouse(.leftMouseUp, land.0, land.1)
        let landed = m.fight!.battle.fighters.count
        say("a held button lands more (\(landed))", landed > 3 && landed < 12)
        say("the raid is in the file from the first troop", file.load(isSound: \.isSound).value?.raid?.target == .village(1))
        while m.fight!.battle.left[.spear] > 0 { click(land.0, land.1) }
        key(18, "1", .command, in: w)
        await expect("another page lets the battle wait") { m.page == .village && m.fight?.isPaused == true }
        say("nothing else can be fought meanwhile", { m.practise(); m.meetRaiders(); return m.fight?.kind == .raid(.village(1)) }())
        m.leave()
        let next = AppModel(folder: data, isReal: false)
        say("after a new start the battle waits at the same step", next.fight?.battle.step == m.fight!.battle.step && next.fight?.battle.print == m.fight!.battle.print && next.fight?.isPaused == true && next.troubles.isEmpty)
        key(21, "4", .command, in: w)
        await expect("back on its page it can go on") { f.window === w && Controls.find("Go on") != nil }
        await Controls.press("Go on")
        await expect("and goes on") { m.fight?.isRunning == true }
        fightOn()
        await expect("it comes to an end") { m.fight?.isDone == true && m.fight?.report != nil && m.realm.raid == nil }
        say("everybody who stood is home, and the loot is in the stores", m.realm.army == m.fight!.battle.home && m.realm.isSound)
        say("won with twelve Spearfolk", m.fight!.report!.newStars > 0 && m.realm.isOpen(2))
        m.finishSaving()
        say("the result is in the file", file.load(isSound: \.isSound).value?.starCount(1) == m.realm.starCount(1))
        let raid = m.fight!.battle.outcome
        await Controls.press("Watch it again")
        await expect("it can be seen again") { m.page == .battles && m.fight?.isLive == false && f.window === w }
        await expect("and runs") { m.fight?.isRunning == true || m.fight?.isDone == true }
        m.fight?.speed = 4
        fightOn(45)
        say("and ends the same way", m.fight?.isDone == true && m.fight!.battle.outcome == raid)
        m.seek(100)
        say("any moment can be gone to", m.fight?.battle.step == 100 && m.fight?.isDone == false)
        key(53, "\u{1b}", in: w)
        await expect("Esc leaves it") { m.fight == nil && Controls.find("Watch Otter") != nil || m.fight == nil && Controls.names.contains { $0.hasPrefix("Watch ") } }

        // Raiders
        m.page = .village
        m.set(Demo.realm(3, army: 2))
        m.callRaiders()
        await expect("raiders ask first") { Controls.find("Let them come") != nil }
        key(21, "4", .command, in: w)
        await expect("the raids can still be looked at") { m.page == .raids && Controls.find("Train") != nil }
        await Controls.press("Train")
        await expect("with a list open they wait") { m.panel == .army && Controls.find("Let them come") == nil }
        m.panel = nil
        m.callRaiders()
        let before = (m.realm.stone, m.realm.honey), base = m.realm.base
        await Controls.press("Let them come")
        await expect("they come") { m.fight?.kind == .defence }
        fightOn(3)
        await Controls.press("Skip to the end")
        say("the village stands as before", m.fight?.isDone == true && m.realm.base == base && m.realm.raid == nil && m.realm.stone >= before.0 * 9 / 10 && m.realm.honey >= before.1 * 9 / 10)
        await Controls.press("Back to the village")
        say("Practice costs nothing", { let a = m.realm.army; m.practise(); Demo.lead(m, side: 4, seconds: 150); return m.fight?.kind == .practice && m.realm.army == a }())
        m.callHome(); m.close()

        // Every page in many window sizes. A page that never comes to rest makes macOS throw in its own drawing code, where nobody sees it
        for state in ["village", "build", "army", "smithy", "raids", "battles", "learn", "settings", "scout"] {
            m.fight.map { _ in m.close() }
            m.panel = nil
            m.page = AppModel.Page(rawValue: state) ?? (state == "scout" ? .raids : .village)
            if state == "build" { m.panel = .build } else if state == "army" { m.panel = .army } else if state == "smithy" { m.panel = .smithy } else if state == "scout" { m.scout(.village(1)) }
            for step in 0..<36 { w.setContentSize(NSSize(width: 1040 + step * 37 % 800, height: 660 + step * 53 % 700)); await rest(0.012) }
            if ["village", "scout"].contains(state) { say("\(state): the field fills its place", f.window === w && f.bounds.width > 600 && f.bounds.height > 300) }
        }
        m.close()
        let start = Date().addingTimeInterval(-ProcessInfo.processInfo.systemUptime + began)
        let thrown = (try? OSLogStore(scope: .currentProcessIdentifier)).flatMap { store in try? store.getEntries(at: store.position(date: start)).filter { $0.composedMessage.contains("passes than there are views") }.count }
        say("every page comes to rest in every size (\(thrown.map(String.init) ?? "?") did not)", thrown == 0)

        // Rest, and the next start
        w.setContentSize(NSSize(width: 1200, height: 740))
        m.page = .village
        m.isWatched = true
        say("people move in a village that is looked at", f.isAlive && !f.isPaused)
        m.isWatched = false
        await rest(0.6)
        // Before its first frame after a change a hidden window may not have paused: what counts is what is drawn
        let drawn = f.frames
        await rest(1)
        say("a village nobody looks at is not drawn again and again", !f.isAlive && f.frames - drawn < 4)
        m.leave()
        say("a second start finds everything", { let n = AppModel(folder: data, isReal: false); return n.realm.base == m.realm.base && n.chronicle.entries.count == m.chronicle.entries.count && n.troubles.isEmpty }())
        try? Data("nonsense".utf8).write(to: data.appendingPathComponent("village.json"))
        let after = AppModel(folder: data, isReal: false)
        say("after damage an older copy is used, and the damaged file is kept", after.troubles.count == 1 && after.realm.isSound && (try? Data(contentsOf: data.appendingPathComponent("village damaged 1.json"))) == Data("nonsense".utf8))
    }
}
#endif
