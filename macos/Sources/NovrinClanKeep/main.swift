import AppKit
import KeepCore
import NovrinKit
import NovrinUI
import SwiftUI

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuItemValidation {
    var model: AppModel!
    var window: NSWindow!
    private var lock: Lock?
    private var appearance: NSKeyValueObservation?

    func applicationDidFinishLaunching(_ notification: Notification) {
        var folder = AppFolder(app: "Novrin Clan Keep").url, isReal = true
        #if DEBUG
        if let demo = Demo.folder() { folder = demo; isReal = false }
        if ProcessInfo.processInfo.environment["NOVRIN_DATA"] != nil { isReal = false }
        #endif
        lock = Lock(folder: folder)
        if lock == nil {
            // Already running with these files: that one comes to the front
            let own = NSRunningApplication.current
            NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "").first { $0 != own }?.activate()
            exit(0)
        }
        // The village needs these at once
        let isNight = NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        Art.prepare(["defences", "economy", "lands", "modern", "folk", "traffic", "ways"], isNight: isNight)
        model = AppModel(folder: folder, isReal: isReal)
        Art.prepare(pictures: Set(model.realm.base.buildings.compactMap { Art.building($0.kind, level: $0.level, isFoe: false) }), isNight: isNight)
        window = AppWindow.make(title: "Novrin Clan Keep", minimum: NSSize(width: 1040, height: 660), content: RootView(model: model))
        window.isRestorable = false
        window.collectionBehavior.insert(.fullScreenPrimary)
        window.delegate = self
        NSApp.mainMenu = menu()
        appearance = NSApp.observe(\.effectiveAppearance, options: [.initial, .new]) { [weak self] _, _ in MainActor.assumeIsolated { self?.model.isSystemLight = NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .aqua } }
        #if DEBUG
        if Snapshot.runIfAsked(self) || Measure.runIfAsked(self) || SelfTest.runIfAsked(self) { return }
        #endif
        model.field.field.isPatient = true
        Thumbs.store.isPatient = true
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
        model.player.prepare(model.settings)
        // The village comes first, then the lists that are opened most
        Task { [model] in try? await Task.sleep(for: .seconds(4)); if let model { Thumbs.store.prepare(Thumbs.lists(model.realm)) } }
    }

    // MARK: A battle waits when nobody can see it

    func watch() { model.isWatched = NSApp.isActive && window.isVisible && !window.isMiniaturized && window.occlusionState.contains(.visible) }
    func applicationDidBecomeActive(_ notification: Notification) { guard model != nil else { return }; watch() }
    func applicationDidResignActive(_ notification: Notification) { guard model != nil else { return }; watch(); model.leave(isLast: false) }
    func windowDidChangeOcclusionState(_ notification: Notification) { watch(); if !model.isWatched { model.leave(isLast: false) } }
    func windowDidMiniaturize(_ notification: Notification) { watch() }
    func windowDidDeminiaturize(_ notification: Notification) { watch() }
    func windowWillClose(_ notification: Notification) { model.isWatched = false; model.leave() }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }
    func applicationWillTerminate(_ notification: Notification) { model?.leave() }

    // MARK: Menu

    private static func command(_ h: Help) -> Command { switch h { case .balm: .balm; case .ward: .ward; case .roots: .roots } }
    private static func help(_ c: Command?) -> Help? { Help.allCases.first { command($0) == c } }

    enum Command: Int { case build, army, land, hire, sell, plan, practise, raiders, pause, home, larger, smaller, fit, smithy, raise, move, again, walls, use, next, previous, newest, speed, lesson, takeWalls, advice, message, balm, ward, roots, life, turnLeft, turnRight, north, hero1, hero2, hero3 }
    /// The heroes who came along, from left to right in the bar.
    private static let heroes: [Command] = [.hero1, .hero2, .hero3]
    private func hero(_ c: Command?) -> Troop? { guard let n = c.flatMap(Self.heroes.firstIndex), let all = model.shownBattle?.battle.setup.heroes, all.indices.contains(n) else { return nil }; return all[n].troop }
    func menu() -> NSMenu {
        func item(_ c: Command, _ title: String, _ key: String, _ flags: NSEvent.ModifierFlags = []) -> NSMenuItem {
            let i = NSMenuItem(title: title, action: #selector(command(_:)), keyEquivalent: key)
            i.keyEquivalentModifierMask = flags; i.tag = c.rawValue; i.target = self
            return i
        }
        let game = NSMenu(title: "Village"), fight = NSMenu(title: "Battle"), go = NSMenu(title: "Go"), view = NSMenu(title: "View")
        for i in [item(.build, "Build", "b"), item(.army, "Troops", "t"), item(.again, "Same Army as Last Time", "a"), item(.smithy, "Smithy", "s"), item(.life, "Village Life", "v"), .separator(), item(.raise, "Raise What Is Chosen", "r"), item(.move, "Move What Is Chosen", "m"), item(.sell, "Sell What Is Chosen…", ""), .separator(), item(.land, "More Land…", "n"), item(.hire, "Hire a Building Crew…", ""),
                  item(.plan, "Plan the Layout", "l"), item(.walls, "Plan: Buildings or Walls", "w"), item(.takeWalls, "Plan: Take Up All Walls", "k"), item(.use, "Plan: Use It", "u"), .separator(), item(.practise, "Practice with Your Own Troops", ""), item(.raiders, "Call Raiders Now", "")] { game.addItem(i) }
        for i in [item(.pause, "Pause", "p"), item(.home, "Call Home", "h"), item(.speed, "Speed", "x"), .separator()] + zip(Self.heroes, BattleBar.heroKeys).enumerated().map({ item($1.0, "\(["First", "Second", "Third"][$0]) Hero or Power", $1.1.lowercased()) }) + Help.allCases.map({ item(Self.command($0), "Choose \($0.name)", $0.key.lowercased()) }) + [.separator(), item(.next, "Next Village", "\u{F703}", .command), item(.previous, "Previous Village", "\u{F702}", .command), .separator(), item(.newest, "Watch the Newest Battle", ""), item(.lesson, "Short Lesson", ""), item(.advice, "Follow the Elder’s Advice", "e"), item(.message, "Close the Message", "o")] { fight.addItem(i) }
        for (title, page, key) in AppModel.Page.menu {
            let i = NSMenuItem(title: title, action: #selector(goTo(_:)), keyEquivalent: key); i.representedObject = page.rawValue; i.target = self; go.addItem(i)
        }
        let full = NSMenuItem(title: "Enter Full Screen", action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f")
        full.keyEquivalentModifierMask = [.command, .control]
        for i in [item(.larger, "Larger", "+", .command), item(.smaller, "Smaller", "-", .command), item(.fit, "Show Everything", "0", .command), .separator(), item(.turnLeft, "Turn Left", ","), item(.turnRight, "Turn Right", "."), item(.north, "Face North", ""), .separator(), full] { view.addItem(i) }
        let main = MainMenu.make(app: "Novrin Clan Keep", extra: [game, fight, go, view].map { m in let h = NSMenuItem(); h.submenu = m; return h })
        if let e = main.items.first(where: { $0.submenu?.title == "Edit" })?.submenu {
            // Text fields still want copy and paste
            e.item(withTitle: "Undo")?.action = #selector(undoStep(_:)); e.item(withTitle: "Redo")?.action = #selector(redoStep(_:))
        }
        return main
    }
    @objc func goTo(_ sender: NSMenuItem) { if let p = (sender.representedObject as? String).flatMap(AppModel.Page.init) { model.page = p } }
    @objc func command(_ sender: NSMenuItem) {
        guard let c = Command(rawValue: sender.tag) else { return }
        if let e = NSApp.currentEvent, e.type == .keyDown, e.isARepeat, ![.larger, .smaller].contains(c) { return }
        switch c {
        case .build: model.panel = model.panel == .build ? nil : .build
        case .army: model.panel = model.panel == .army ? nil : .army
        case .plan: model.startPlan()
        case .land: model.askLand()
        case .hire: model.askHire()
        case .sell: model.sellPicked()
        case .practise: model.practise()
        case .raiders: model.letRaidersCome()
        case .pause: model.pause()
        case .home: model.callHome()
        case .larger: model.field.zoom(by: 1.3)
        case .smaller: model.field.zoom(by: 1 / 1.3)
        case .fit: model.field.fit()
        case .turnLeft: model.turnView(-1)
        case .turnRight: model.turnView(1)
        case .north: model.faceNorth()
        case .smithy: model.panel = model.panel == .smithy ? nil : .smithy
        case .life: model.panel = model.panel == .life ? nil : .life
        case .raise: model.raisePicked()
        case .move: model.movePicked()
        case .again: model.trainAgain()
        case .walls: model.planWalls(model.plan?.isWalls == false)
        case .use: model.endPlan(uses: true)
        case .next: model.nextTarget(1)
        case .previous: model.nextTarget(-1)
        case .newest: if let e = model.chronicle.entries.first { model.watch(e) }
        case .speed: if let f = model.shownBattle { f.speed = f.speed == 4 ? 1 : f.speed * 2 }
        case .lesson: model.startLesson(1)
        case .takeWalls: model.planTakeAllWalls()
        case .advice: model.followAdvice()
        case .message: model.closeTrouble()
        case .hero1, .hero2, .hero3: if let t = hero(c) { model.choose(.hero(t)) }
        case .balm, .ward, .roots: if let h = Self.help(c) { model.choose(.help(h)) }
        }
    }
    @objc func undoStep(_ sender: Any?) { model.planUndo() }
    @objc func redoStep(_ sender: Any?) { model.planRedo() }
    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        // While somebody types, letters belong to the text
        if item.keyEquivalentModifierMask.isEmpty, !item.keyEquivalent.isEmpty, window.firstResponder is NSText { return false }
        let f = model.shownBattle, isHome = model.page == .village && f == nil && model.plan == nil && model.question == nil && !model.isWarned
        switch item.action {
        case #selector(undoStep(_:)): return model.plan?.undo.isEmpty == false && model.question == nil && model.page == .village
        case #selector(redoStep(_:)): return model.plan?.redo.isEmpty == false && model.question == nil && model.page == .village
        case #selector(command(_:)):
            switch Command(rawValue: item.tag) {
            case .build, .army, .plan, .land, .hire, .life: return isHome
            case .smithy: return isHome && model.realm.level(.smithy) > 0
            case .raise, .sell: return isHome && model.picked != nil
            case .move: return isHome && model.pickedBuilding != nil
            case .again: return isHome && !model.realm.last.isEmpty && !model.isRaidOn
            case .walls: return model.page == .village && f == nil && model.plan != nil && model.question == nil
            case .use: return model.page == .village && f == nil && model.plan.map { $0.base != $0.start } == true && model.question == nil
            case .takeWalls: return model.page == .village && f == nil && model.plan?.base.walls.isEmpty == false && model.question == nil
            case .advice: return isHome && (model.advisesRoads || model.realm.advice.what != .wait)
            case .message: return !model.troubles.isEmpty
            case .hero1, .hero2, .hero3: return f?.isLive == true && f?.isDone == false && model.question == nil && hero(Command(rawValue: item.tag)) != nil
            case .balm, .ward, .roots: return f?.isLive == true && f?.isDone == false && model.question == nil && Self.help(Command(rawValue: item.tag)).map { f!.battle.setup.army[$0] > 0 } == true
            case .next, .previous: return !(window.firstResponder is NSText) && model.page == .raids && f == nil
            case .newest: return !model.chronicle.entries.isEmpty && !model.isRaidOn && model.plan == nil && f == nil && !model.isWarned
            case .speed: return f != nil && f?.isDone == false
            case .lesson: return !model.isRaidOn && model.plan == nil && f == nil && !model.isWarned
            case .practise, .raiders: return isHome && !model.isRaidOn
            case .pause: item.title = f?.isPaused == true ? "Go On" : "Pause"; return model.canPause
            case .home: return f != nil && f?.isDone == false && model.question == nil
            case .larger, .smaller, .fit, .turnLeft, .turnRight, .north: return model.page == .village || f != nil
            case nil: return false
            }
        default: return true
        }
    }
}

#if DEBUG
Sheet.runIfAsked()
#endif
AppIcon.runIfAsked()
let delegate = AppDelegate()
NSApplication.shared.delegate = delegate
NSApp.setActivationPolicy(.regular)
NSApp.run()
