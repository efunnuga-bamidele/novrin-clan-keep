import AppKit
import KeepCore
import KeepView
import Observation

typealias Settings = KeepCore.Settings

/// Everything the window shows and every step that can be taken in it.
@MainActor @Observable final class AppModel {
    enum Page: String, CaseIterable {
        case village, trade, country, raids, battles, learn, festivals, settings
        /// In the order of the sidebar.
        static let menu: [(String, Page, String)] = [("Village", .village, "1"), ("Trade", .trade, "2"), ("Country", .country, "3"), ("Raids", .raids, "4"), ("Battles", .battles, "5"), ("How to Play", .learn, "6"), ("Festival", .festivals, "7"), ("Settings", .settings, ",")]
    }
    enum Panel: Equatable { case build, army, smithy, life, guild, tale, talebook, yard }
    enum Hand: Equatable { case placing(Kind), moving(Int), laying(Ground?), roads }
    struct Plan: Equatable {
        var base: Base, undo: [Base] = [], redo: [Base] = [], isWalls = false
        private(set) var start: Base
        /// What was raised in the meantime is raised in the plan, too.
        mutating func follow(_ now: Base) {
            func fresh(_ b: Base) -> Base { var b = b; b.wallLevel = now.wallLevel; for n in b.buildings.indices { if let l = now.building(b.buildings[n].id)?.level { b.buildings[n].level = l } }; return b }
            base = fresh(base); start = fresh(start); undo = undo.map(fresh); redo = redo.map(fresh)
        }
        init(_ b: Base) { base = b; start = b }
        var inHand: Int { start.walls.count - base.walls.count }
        /// How many of them are electric.
        var liveInHand: Int { start.live.count - base.live.count }
        mutating func change(_ work: (inout Base) -> Void) { var b = base; work(&b); guard b != base else { return }; undo.append(base); redo = []; base = b }
    }

    var page = Page.village { didSet { if page != oldValue { pageChanged() } } }
    var realm = Realm()
    private(set) var chronicle = Chronicle()
    var settings = Settings() { didSet { if settings != oldValue { settingsChanged(oldValue) } } }
    var panel: Panel? { didSet { if panel != nil { picked = nil; hand = nil; question = nil; hidesWelcome = true; areRaidersNear = false; areBeastsNear = false }; if panel != oldValue { row = nil; if oldValue == .tale, fight == nil { told = nil } }; refresh() } }
    /// The marked card of the open list: whichever moved last, the keys or the pointer.
    /// What came of the tale whose page is open, and whether its fight is being worked out.
    var told: Told?
    var isDeciding = false
    var row: Int?
    private(set) var buildTab = 0
    @ObservationIgnored private var planned: (base: Base, plan: RoadPlan)?
    /// The last square that was drawn.
    @ObservationIgnored private var drawn: Spot?
    private(set) var picked: FieldLook.Pick?
    private(set) var hand: Hand?
    private(set) var plan: Plan?
    private(set) var fight: Fight?
    /// Raiders stand at the border and wait for an answer. Whoever opens a list or chooses a building instead is asked again afterwards.
    private(set) var areRaidersNear = false { didSet { if areRaidersNear != oldValue { if areRaidersNear { planRaid() } else if !areRaidersAwaited { forgetRaid() } } } }
    /// They may come, but their attack is still being worked out.
    private(set) var areRaidersAwaited = false
    /// The attack of the raiders who are near, and the work on it.
    @ObservationIgnored private var coming: Realm.Coming?
    @ObservationIgnored private var planning: Task<Void, Never>?
    @ObservationIgnored private var raidStart: UInt64?
    /// Beasts at the edge of the woods wait for an answer, as raiders do. Never both.
    private(set) var areBeastsNear = false
    /// They may come, but their attack has to be worked out again, as the village has changed.
    private(set) var areBeastsAwaited = false
    /// The attack of the beasts who are near. It is kept while a list is open, until it was fought or they were sent away.
    private(set) var prowl: Realm.Prowl?
    @ObservationIgnored private var prowling: Task<Void, Never>?
    /// Somebody stands at the border, and the village waits for an answer.
    var isWarned: Bool { areRaidersNear || areBeastsNear }
    /// The village the raid page shows.
    var target = Realm.Target.village(1) { didSet { if page == .raids { field.drawAhead(Self.land(target)) } } }
    private(set) var notice: String?
    private(set) var troubles: [String] = []
    var isSystemLight = true { didSet { if isSystemLight != oldValue { refresh() } } }
    var hidesWelcome = false
    /// Name and level under the mouse.
    private(set) var hover: String?
    /// What the window shows of the field, in the scene, for the map.
    private(set) var sight = CGRect.zero
    /// A building stays in the hand after it was placed.
    var placesMany = false
    /// Asked before something is given up.
    var question: Question?
    enum Question: Equatable { case callHome, dropPlan, sell(Int), land, hire, letGo(Int) }

    @ObservationIgnored let field = FieldView(frame: NSRect(x: 0, y: 0, width: 800, height: 500))
    @ObservationIgnored let player: Player
    /// The files are written here, in order. Whoever reads them waits for what is still being written.
    static let desk = DispatchQueue(label: "files", qos: .userInitiated)
    @ObservationIgnored private let villageShelf: Scribe<Realm>
    @ObservationIgnored private let chronicleShelf: Scribe<Chronicle>
    @ObservationIgnored private let settingShelf: Scribe<Settings>
    @ObservationIgnored private var clock: Timer?
    @ObservationIgnored private var saving: Task<Void, Never>?
    @ObservationIgnored private var noticeEnd: Task<Void, Never>?
    @ObservationIgnored private var cannotSave: Set<String> = []
    @ObservationIgnored private var isUnsaved = false
    @ObservationIgnored private var isChronicleUnsaved = false
    @ObservationIgnored private var spot: Spot?
    @ObservationIgnored private(set) var cursor: Spot?
    @ObservationIgnored private var isDragging = false
    @ObservationIgnored private var isLaying = false
    @ObservationIgnored private var isTaking = false
    @ObservationIgnored private var pointer: (Double, Double)?
    @ObservationIgnored private var isHolding = false
    @ObservationIgnored private var sinceLanding = 0.0
    @ObservationIgnored private var heard: [Sound: Double] = [:]
    @ObservationIgnored private var sinceNote = 0.0
    @ObservationIgnored private var shownFight: ObjectIdentifier?
    @ObservationIgnored var isWatched = false { didSet { if isWatched != oldValue { runClock(); refresh() } } }
    @ObservationIgnored var now: () -> Double
    @ObservationIgnored var start: () -> UInt64 = { UInt64.random(in: .min ... .max) }

    init(folder: URL, isReal: Bool, now: @escaping () -> Double = { Date().timeIntervalSince1970 }) {
        self.now = now
        player = Player(isReal: isReal)
        let villages = Shelf<Realm>(folder: folder, name: "village", copies: 3)
        let chronicles = Shelf<Chronicle>(folder: folder, name: "replays")
        let choices = Shelf<Settings>(folder: folder, name: "settings")
        Self.desk.sync {}
        let v = villages.load(isSound: \.isSound), c = chronicles.load(isSound: \.isSound), s = choices.load()
        villageShelf = Scribe(villages, on: Self.desk); chronicleShelf = Scribe(chronicles, on: Self.desk); settingShelf = Scribe(choices, on: Self.desk)
        realm = v.value ?? Realm()
        chronicle = c.value ?? Chronicle()
        settings = s.value ?? Settings()
        for t in v.troubles { troubles.append(Self.words(t, "village", isNew: v.value == nil)) }
        for t in c.troubles { troubles.append(Self.words(t, "list of battles", isNew: c.value == nil)) }
        for t in s.troubles { troubles.append(Self.words(t, "settings", isNew: s.value == nil)) }
        if realm.callBackOldRaid() { troubles.append("Your last raid was fought by other rules than this version has. It was called off, and all its troops came home."); isUnsaved = true }
        target = .village(realm.nextVillage ?? 30)
        wire()
        passTime()
        resume()
        refresh()
    }
    private static func words(_ t: Trouble, _ what: String, isNew: Bool) -> String {
        switch t {
        case .damaged(let kept, let older):
            let file = kept.isEmpty ? "The file with your \(what) was gone." : "The file with your \(what) is damaged. It is kept as “\(kept)”."
            if let older { return file + " The app goes on from “\(older)”, so your last steps may be missing." }
            return file + (isNew ? " The app begins a new one." : "")
        case .newer: return "Your \(what) was saved by a newer version of this app. That file stays untouched; this version keeps its own beside it."
        case .unreadable(let why): return "The file with your \(what) cannot be read, and was not touched. \(why)" + (isNew ? " The app begins a new one beside it." : "")
        case .older(let name): return "The app goes on from “\(name)”, so your last steps may be missing."
        }
    }

    // MARK: Looking

    /// Which of the two lights the pictures have. By itself it goes with the battle that is shown, or with the clock of the village.
    var isLight: Bool {
        sky.light.isLight
    }
    /// The battle of this page, if there is one.
    var shownBattle: Fight? { fight?.page == page ? fight : nil }
    /// A raid that counts is not over yet.
    var isRaidOn: Bool { realm.raid != nil }
    var showsWelcome: Bool { !settings.hasSeenLesson && !hidesWelcome && realm.battles == 0 && fight == nil }
    var pickedBuilding: Building? { if case .building(let id)? = picked { realm.base.building(id) } else { nil } }
    private var isVillageShown: Bool { page == .village && shownBattle == nil }

    /// How the field is turned, in the village and in battles.
    var turn: Turn { Turn(settings.turn ?? 0) }
    /// 1 is a quarter clockwise.
    func turnView(_ d: Int) { let t = turn.adding(d); settings.turn = t.n == 0 ? nil : t.n }
    func faceNorth() { settings.turn = nil }
    /// Every change of what the field shows comes through here.
    func refresh() {
        var l = FieldLook()
        l.turn = turn
        l.isLight = isLight; l.season = sky.season
        field.show(sky)
        field.isWide = shownBattle != nil
        if let f = shownBattle {
            l.land = switch f.kind { case .raid(let t): Self.land(t); case .lesson: .shore; case .replay(let e): Self.land(e.target); case .practice, .defence: .vale }
            l.base = f.battle.setup.base
            l.isFoe = switch f.kind { case .raid, .lesson: true; case .replay(let e): e.target != .home; default: false }
            if f.kind == .defence { l.keepsakes = realm.keepsakes }
            l.showsReach = settings.showsReach || (f.isLive && !f.isBegun)
            l.cursor = f.isLive ? cursor : nil
            if shownFight != ObjectIdentifier(f) { field.field.end() }
            field.show(l)
            if shownFight != ObjectIdentifier(f) || !field.field.isFighting { field.field.begin(f.battle, isFoe: f.kind == .defence || { if case .replay(let e) = f.kind { e.target == .home } else { false } }()); shownFight = ObjectIdentifier(f) }
            field.field.showBorder(f.isLive && !f.isDone)
            field.field.draw(f.battle, before: f.before, part: f.part)
        } else {
            if shownFight != nil { field.field.end(); shownFight = nil }
            l.base = plan?.base ?? realm.base; l.keepsakes = realm.keepsakes
            l.picked = plan == nil ? picked : nil
            if plan == nil { for j in realm.jobs { if case .building(let id) = j.what { l.work[id] = j.part } } }
            l.hasGrid = plan != nil || hand != nil
            l.showsReach = plan != nil && settings.showsReach
            l.cursor = cursor
            if let g = ghost { l.ghost = g }
            if hand == .roads { l.plan = Array(roadPlan.squares.prefix(realm.pays(for: roadPlan))) }
            l.roads = realm.roads; l.people = realm.people
            l.busy = Set(realm.base.buildings.filter { b in b.kind.way.map { w in realm.routes.contains { $0.from == b.id } || realm.towns.contains { $0.way == w } } ?? false }.map(\.id))
            field.show(l)
        }
        field.isBusy = shownBattle?.isRunning == true
        field.isAlive = isVillageShown && isWatched && panel == nil && plan == nil && settings.hasLife && !field.field.isCalm()
    }
    private var ghost: FieldLook.Ghost? {
        guard let s = spot else { return nil }
        let base = plan?.base ?? realm.base
        switch hand {
        case .placing(let k): return .init(kind: k, level: k.isWall ? realm.base.wallLevel : 1, at: s, isGood: canStand(k, s) && realm.whyNotBuild(k) == nil, id: nil)
        case .moving(let id): return base.building(id).map { .init(kind: $0.kind, level: $0.level, at: s, isGood: base.fits($0.kind, at: s, without: id), id: id) }
        case .laying, .roads, nil: return nil
        }
    }

    /// An electric fence may also take the place of a wall.
    private func canStand(_ k: Kind, _ s: Spot) -> Bool { let b = realm.base; return b.fits(k, at: s) || k == .fence && b.walls.contains(s) && !b.live.contains(s) }
    private var wallInHand: Kind? { if case .placing(let k)? = hand, k.isWall { k } else { nil } }

    // MARK: Words and sounds

    func say(_ text: String, _ sound: Sound? = nil) {
        if let sound { self.sound(sound) }
        notice = text
        announce(text)
        noticeEnd?.cancel()
        noticeEnd = Task { [weak self] in try? await Task.sleep(for: .seconds(4.5)); if !Task.isCancelled { self?.notice = nil } }
    }
    func closeNotice() { noticeEnd?.cancel(); notice = nil }
    func announce(_ text: String) { NSAccessibility.post(element: field, notification: .announcementRequested, userInfo: [.announcement: text, .priority: NSAccessibilityPriorityLevel.high.rawValue]) }
    /// The same sound at most a few times a second.
    func sound(_ s: Sound) {
        let t = ProcessInfo.processInfo.systemUptime
        guard t - (heard[s] ?? -1) > 0.07 else { return }
        heard[s] = t
        player.play(s, settings)
    }
    func closeTrouble() { if !troubles.isEmpty { troubles.removeFirst() } }
    private func settingsChanged(_ old: Settings) {
        settingShelf.save(settings)
        if !settings.hasTimes, old.hasTimes, !realm.jobs.isEmpty { done(realm.finishJobs()); saveSoon() }
        if settings.light != old.light || settings.showsReach != old.showsReach || settings.turn != old.turn { refresh() }
    }

    // MARK: Saving

    private func cannot(_ what: String, _ error: any Error) { if cannotSave.insert(what).inserted { troubles.append("Your \(what) cannot be saved. You can go on playing, but new steps may be lost. \(error.localizedDescription)") } }
    /// Many quick steps are saved together a moment later.
    func saveSoon() {
        isUnsaved = true
        guard saving == nil else { return }
        saving = Task { [weak self] in try? await Task.sleep(for: .seconds(0.4)); guard !Task.isCancelled else { return }; self?.save() }
    }
    func save() {
        saving?.cancel(); saving = nil
        if isUnsaved { isUnsaved = false; villageShelf.save(realm) }
        if isChronicleUnsaved { isChronicleUnsaved = false; chronicleShelf.save(chronicle) }
    }
    /// What could not be written is tried again with the next step.
    private func listen() {
        villageShelf.onWritten = { [weak self] e in if let e { self?.isUnsaved = true; self?.cannot("village", e) } else { self?.cannotSave.remove("village") } }
        chronicleShelf.onWritten = { [weak self] e in if let e { self?.isChronicleUnsaved = true; self?.cannot("battles", e) } else { self?.cannotSave.remove("battles") } }
        settingShelf.onWritten = { [weak self] e in if let e { self?.cannot("settings", e) } else { self?.cannotSave.remove("settings") } }
    }
    /// Waits until everything is on the disk.
    func finishSaving() { villageShelf.finish(); chronicleShelf.finish(); settingShelf.finish() }
    /// The window is left, closed, or the app ends. `isLast`: nothing may come after it, so it waits for the disk.
    func leave(isLast: Bool = true) {
        isHolding = false
        if let f = fight, f.isRunning { f.isPaused = true; refresh() }
        noteRaid()
        passTime()
        isUnsaved = true
        save()
        guard isLast else { return }
        finishSaving()
        // What could not be written gets a second chance: there is no next step
        if isUnsaved || isChronicleUnsaved { save(); finishSaving() }
    }
    private func noteRaid() {
        guard let f = fight, realm.raid != nil else { return }
        if case .raid = f.kind, f.isBegun { realm.note(f.battle); isUnsaved = true }
        if f.kind == .defence { realm.note(step: f.battle.step); isUnsaved = true }
    }

    // MARK: Time

    private func runClock() {
        clock?.invalidate(); clock = nil
        passTime()
        guard isWatched else { return }
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.tick() } }
        t.tolerance = 0.2
        RunLoop.main.add(t, forMode: .common)
        clock = t
    }
    func tick() {
        field.check()
        guard !isDeciding else { return }
        passTime()
        // Raiders come only while nothing else is going on
        guard isVillageShown, fight == nil, plan == nil, hand == nil, question == nil, !isWarned, !areRaidersAwaited, !areBeastsAwaited, !showsWelcome, realm.raid == nil else { return }
        // Not in the middle of a list or a choice: the next Return would let them in
        if settings.hasRaiders {
            if realm.play(1), panel == nil, picked == nil { areRaidersNear = true; panel = nil; sound(.horn); announce("Raiders are at the border\(HeroWords.with(raiderHeroes).map { " \($0)" } ?? "")."); return }
        } else {
            realm.recover(1)
            // Else beasts would wait for ever for raiders who never come
            if realm.untilAttack < 120 { realm.sendRaidersAway(start()) }
        }
        roam()
        wander()
    }
    private func passTime() {
        if realm.syncFestival(at: now()) { saveSoon() }
        let was = sky, p = realm.pass(to: now())
        if realm.syncFeast() { saveSoon() }
        // The season turns a little after it has become light
        if isLight != was.light.isLight || sky.season != was.season { refresh() } else { field.show(sky) }
        if !p.done.isEmpty { done(p.done) }
        // What the quarries bring is worked out from the time anyway, so it need not be written every second
        if p.stone + p.honey + p.coins > 0 || !p.goods.isEmpty { isUnsaved = true }
        if let a = p.age { say("Your home is a \(a.name) now! \(a.gift.formatted()) coins for everybody’s work.", .done); saveSoon(); refresh() }
        if !p.done.isEmpty { saveSoon() }
        if !realm.jobs.isEmpty || !p.done.isEmpty, isVillageShown { refresh() }
    }
    func claimFestival(_ index: Int) {
        if realm.syncFestival(at: now()) { saveSoon() }
        guard realm.claimFestival(index) else { return }
        saveSoon()
        say("Festival reward collected.", .done)
    }
    private func done(_ what: [Realm.Job.What]) {
        plan?.follow(realm.base)
        // One notice for all: a second one would take the place of the first
        let told = what.compactMap { w in
            switch w {
            case .building(let id): realm.base.building(id).map { "\($0.kind.name) is now level \($0.level)." }
            case .troop(let t): "\(t.name): now rank \(realm.ranks[t.number])."
            }
        }
        if !told.isEmpty { say(told.joined(separator: "\n"), .done) }
        refresh()
    }
    private func pageChanged() {
        closeNotice()
        hover = nil; question = nil; isHolding = false
        if page != .village { hand = nil; spot = nil }
        cursor = nil
        // A battle that nobody sees waits
        if let f = fight, f.page != page {
            if f.isRunning { f.isPaused = true }
            noteRaid()
            // Nothing is lost with these
            if !isRaidOn { fight = nil; told = nil }
            save()
        }
        refresh()
        field.fit()
        if page == .raids, fight == nil { field.drawAhead(Self.land(target)) }
    }

    // MARK: The village

    func attempt(_ sound: Sound, _ work: () throws -> Void) -> Bool {
        do { try work() } catch { say((error as? Realm.Refusal)?.text ?? "This cannot be done.", .no); return false }
        self.sound(sound)
        saveSoon()
        refresh()
        return true
    }
    // MARK: Life, trade and the country

    /// The place the Country page shows first.
    var site: Site?
    func toggle(_ l: Law) { _ = attempt(.tap) { try realm.toggle(l) } }
    func sell(_ g: Goods, _ n: Int) { _ = attempt(.tap) { try realm.sell(g, n) } }
    func buy(_ g: Goods, _ n: Int) { _ = attempt(.tap) { try realm.buy(g, n) } }
    func send(from id: Int, to village: Int, _ gives: Goods, for wants: Goods?) { _ = attempt(.done) { try realm.send(from: id, to: village, gives, for: wants) } }
    func stop(_ r: Route) { realm.stop(route: r.id); sound(.tap); saveSoon() }
    func found(_ s: Site) { if attempt(.build, { try realm.found(s) }) { say("\(s.name) is founded.") } }
    func raise(_ s: Site) { _ = attempt(.build) { try realm.raise(s) } }
    func join(_ s: Site, _ w: Lane) { if attempt(.build, { try realm.join(s, w) }) { say("\(s.name) is joined. What it makes comes home now.") } }

    func choose(_ k: Kind) {
        if let r = realm.whyNotBuild(k) { say(r.text, .no); return }
        guard let first = firstPlace(k) else { say(realm.landPrice == nil ? "There is no room left for this. Move or sell something first." : "There is no room left for this. Buy more land, or sell something first.", .no); return }
        picked = nil
        hand = .placing(k)
        panel = nil
        spot = first
        cursor = spot
        sound(.tap)
        say(k.isWall ? k == .wall ? "Click or draw to set walls. Esc ends it." : "Click or draw, also over walls that stand. Esc ends it." : "Click where the \(k.name) shall stand. Esc puts it away.")
        refresh()
        takeKeys()
    }
    /// The free place nearest to the Keep.
    func firstPlace(_ k: Kind, without id: Int? = nil) -> Spot? { freePlaces(k, without: id).first }
    private func freePlaces(_ k: Kind, without id: Int? = nil) -> [Spot] {
        let base = plan?.base ?? realm.base
        return base.places(k, without: id).sorted { a, b in
            func far(_ s: Spot) -> Int { let x = s.x * 2 + k.size - 32, y = s.y * 2 + k.size - 32; return x * x + y * y }
            return (far(a), a) < (far(b), b)
        }
    }
    private func put(at s: Spot) {
        switch hand {
        case .placing(let k):
            let isOver = !attempt(.build) { try realm.build(k, at: s) }
            if isOver { return }
            // Walls go on, everything else once
            if k.isWall || (!k.isSingle && (placesMany || NSEvent.modifierFlags.contains(.shift))) {
                refresh()
                if let r = realm.whyNotBuild(k) { letGo(); say(r.text) } else if !k.isWall, firstPlace(k) == nil { letGo(); say("There is no room left for another one.") }
            } else { hand = nil; spot = nil; cursor = nil; if let b = realm.base.building(at: s) { picked = .building(b.id) }; refresh() }
        case .moving(let id):
            if plan != nil {
                guard let k = plan!.base.building(id)?.kind, plan!.base.fits(k, at: s, without: id) else { say(Realm.Refusal.place.text, .no); return }
                plan!.change { b in if let n = b.buildings.firstIndex(where: { $0.id == id }) { b.buildings[n].at = s } }
                sound(.build)
            } else if !attempt(.build, { try realm.move(id, to: s) }) { return }
            hand = nil; spot = nil
            refresh()
        case .laying, .roads, nil: break
        }
    }
    /// Takes a card of the build list in hand.
    func take(_ i: BuildItem) {
        switch i {
        case .kind(let k): choose(k)
        case .roads:
            if let r = i.refusal(realm) { say(roadPlan.squares.isEmpty ? Self.roadWords(roadPlan, realm) : r.text, .no); return }
            panel = nil; picked = nil; spot = nil; cursor = nil; hand = .roads; sound(.tap); field.fit(); refresh(); takeKeys()
            announce("A plan for roads. \(Self.roadWords(roadPlan, realm)) Return lays them, Esc leaves it.")
        case .ground(let g):
            if let r = i.refusal(realm) { say(r.text, .no); return }
            panel = nil; picked = nil; spot = nil; hand = .laying(g); sound(.tap); refresh(); takeKeys()
            say(g == nil ? "Click or draw over what shall go. Esc ends it." : "Click or draw where it shall lie. Esc ends it.")
        }
    }
    /// The plan for the village as it stands. It is made once for each village.
    var roadPlan: RoadPlan {
        if planned?.base != realm.base { planned = (realm.base, realm.base.plannedRoads) }
        return planned!.plan
    }
    func layRoads() {
        let p = roadPlan
        var n = 0
        guard attempt(.build, { n = try realm.lay(p) }) else { return }
        hand = nil; spot = nil; saveSoon(); refresh()
        say(n < p.squares.count ? "\(n) squares of road are laid. Ask again for the rest when there is more stone." : "The roads are laid. Look, somebody is on the way already.", .done)
    }
    /// Lays or takes up every square from the last one to this, so that a quick hand leaves no gaps.
    private func draw(_ g: Ground?, to s: Spot) {
        var at = drawn ?? s, way = [at]
        while at != s { let dx = s.x - at.x, dy = s.y - at.y; if abs(dx) >= abs(dy) { at.x += dx.signum() } else { at.y += dy.signum() }; way.append(at) }
        drawn = s
        var n = 0
        for w in way {
            let now = realm.base.ground[w]
            if g == nil ? now == nil : now == g || (g == .road && now == .bridge) || (g == .rail && now == .railBridge) || (g == .water && now?.isWater == true) { continue }
            do throws(Realm.Refusal) { if let g { try realm.lay(g, at: w) } else { try realm.clear(at: w) }; n += 1 } catch { if way.count == 1 || error != .place { say(error.text, .no); break } }
        }
        if n > 0 { sound(g == nil ? .tap : .build); saveSoon() }
        refresh()
    }
    func startMoving(_ id: Int) { hand = .moving(id); spot = realm.base.building(id)?.at; cursor = spot; sound(.tap); refresh(); say("Click where it shall stand. Esc leaves it."); takeKeys() }
    func raise(_ id: Int) {
        guard attempt(.build, { try realm.raise(id) }) else { return }
        if !settings.hasTimes { done(realm.finishJobs()); saveSoon() }
    }
    func raiseWalls() { if attempt(.build, { try realm.raiseWalls() }) { say("All walls are now level \(realm.base.wallLevel).", .done) } }
    static func words(_ p: Purse) -> String { [p.stone > 0 ? "\(p.stone.formatted()) stone" : nil, p.honey > 0 ? "\(p.honey.formatted()) honey" : nil].compactMap { $0 }.joined(separator: " and ") }
    /// Nothing is sold by one click.
    func askSell(_ id: Int) {
        if let r = realm.whyNotSell(id) { say(r.text, .no) } else { question = .sell(id); sound(.tap) }
    }
    func sell(_ id: Int) {
        question = nil
        guard let b = realm.base.building(id) else { return }
        if attempt(.tap, { try realm.sell(id) }) { if picked == .building(id) { picked = nil; refresh() }; say("\(b.kind.name) sold for \(Self.words(Realm.worth(b))).") }
    }
    func askLand() {
        guard plan == nil, !isWarned else { return }
        panel = nil; picked = nil; hand = nil; spot = nil
        question = .land
        sound(.tap); refresh()
    }
    func askHire() {
        guard fight == nil, plan == nil, page == .village, !isWarned else { return }
        letGo()
        question = .hire
        announce("Building crews. \(realm.whyNotHire?.text ?? "You can hire another one.")")
    }
    func hire() {
        question = nil
        if attempt(.done, { try realm.hire() }) { say("You now have \(realm.crews) building crews.") }
    }
    func buyLand() {
        question = nil
        if attempt(.done, { try realm.enlarge() }) { say("Your land is now \(realm.base.land.count) by \(realm.base.land.count) squares.") }
    }
    func takeWall() {
        guard case .wall(let s)? = picked else { return }
        realm.removeWall(s)
        picked = nil
        sound(.tap); saveSoon(); refresh()
    }
    func pick(_ p: FieldLook.Pick?) {
        guard plan == nil else { return }
        if p != nil { panel = nil; hand = nil; spot = nil; areRaidersNear = false; areBeastsNear = false }
        picked = p
        if p != nil { sound(.tap) }
        refresh()
    }
    /// Esc: one thing after the other.
    func letGo() {
        if question != nil { question = nil; return }
        if hand != nil || isDragging { hand = nil; spot = nil; isDragging = false; cursor = nil } else if picked != nil { picked = nil } else if panel != nil { panel = nil } else if notice != nil { closeNotice() } else { cursor = nil }
        refresh()
    }
    func follow(_ a: Realm.Advice) {
        switch a {
        case .build(let k): choose(k)
        case .raise(let id): pick(.building(id)); if let b = realm.base.building(id) { field.reveal(b.at) }
        case .land: askLand()
        case .walls: if let w = realm.base.walls.min() { pick(.wall(w)) }
        case .train: panel = .army
        case .smith: panel = .smithy
        case .raid(let n): target = n > 0 ? .village(n) : .endless(number: Int(start() % 999_999) + 1, strength: realm.level); page = .raids
        case .wait: break
        }
    }

    // MARK: Troops

    func train(_ t: Troop) { _ = attempt(.train) { try realm.train(t) } }
    func train(_ h: Help) { _ = attempt(.train) { try realm.train(h) } }
    func dismiss(_ t: Troop) { realm.dismiss(t); sound(.tap); saveSoon() }
    func dismiss(_ h: Help) { realm.dismiss(h); sound(.tap); saveSoon() }
    func trainAgain() { let n = realm.trainAgain(); if n > 0 { sound(.train); saveSoon() } else { say("Nothing more fits, or there is not enough honey.", .no) } }
    /// Calls a hero, or teaches one who is here.
    func teach(_ t: Troop) { if attempt(.done, { try realm.teach(t) }) { say(realm.hero(t)?.level == 1 ? "\(t.ownName) has come to your Guild Hall." : "\(t.ownName) is now level \(realm.hero(t)?.level ?? 1).") } }
    func raise(_ t: Troop) {
        guard attempt(.build, { try realm.raise(t) }) else { return }
        if !settings.hasTimes { done(realm.finishJobs()); saveSoon() }
    }

    // MARK: Planning

    func startPlan() {
        guard !isWarned, plan == nil else { return }
        question = nil
        panel = nil; picked = nil; hand = nil; spot = nil; cursor = nil
        plan = Plan(realm.base)
        sound(.tap); refresh(); takeKeys()
    }
    func planUndo() { guard plan != nil, let b = plan!.undo.popLast() else { return }; plan!.redo.append(plan!.base); plan!.base = b; hand = nil; spot = nil; sound(.tap); refresh() }
    func planRedo() { guard plan != nil, let b = plan!.redo.popLast() else { return }; plan!.undo.append(plan!.base); plan!.base = b; hand = nil; spot = nil; sound(.tap); refresh() }
    func planWalls(_ on: Bool) { plan?.isWalls = on; hand = nil; spot = nil; refresh() }
    func planTakeAllWalls() { plan?.change { $0.walls = []; $0.live = [] }; plan?.isWalls = true; hand = nil; spot = nil; sound(.tap); refresh() }
    func endPlan(uses: Bool, isSure: Bool = false) {
        guard let p = plan else { return }
        if !uses, p.base != p.start, !isSure { question = .dropPlan; return }
        question = nil
        if uses, !attempt(.done, { try realm.take(plan: p.base) }) { return }
        plan = nil; hand = nil; spot = nil; cursor = nil
        if uses { say(p.inHand > 0 ? "Your village stands as planned. \(p.inHand) walls went back for \(Self.words(Purse(stone: p.inHand * Realm.wallPrice, honey: p.liveInHand * Kind.fence.price(1).honey)))." : "Your village stands as planned.") }
        refresh()
    }

    // MARK: Battles

    /// A raid that counts must end before anything else is fought.
    private func isFree() -> Bool {
        guard isRaidOn else { return true }
        say("Your troops are still out on a raid. End it first.", .no)
        return false
    }
    static func title(_ t: Realm.Target) -> String { switch t { case .village(let n): Campaign.villages.indices.contains(n - 1) ? Campaign.villages[n - 1].name : "Raid"; case .endless(let n, let s): "Village \(n), strength \(s)"; case .home: "Raiders at home" } }
    static func title(_ t: Realm.Target, _ r: Replay) -> String { r.setup.beasts == nil ? title(t) : WildWords.title }
    /// The land a village lies in; the player's own lies in the vale.
    static func land(_ t: Realm.Target) -> Land { switch t { case .village(let n): Campaign.villages[max(0, min(Campaign.villages.count, n) - 1)].land; case .endless(let n, _): Land.allCases[abs(n % 5)]; case .home: .vale } }
    func open(_ f: Fight) {
        fight = f; isGuardOut = false
        // A tale ends after its own fight, or after that was watched again, and not after any other
        if f.isLive { told = nil }
        closeNotice()
        panel = nil; picked = nil; hand = nil; spot = nil; cursor = nil; areRaidersNear = false; areBeastsNear = false; areBeastsAwaited = false; question = nil
        page = f.page
        refresh()
        field.fit()
        takeKeys()
    }
    /// Who goes along on the next raid: the chosen ones who are not resting.
    var raidHeroes: [Troop] { settings.raidHeroes.filter { t in realm.freshHeroes.contains { $0.troop == t } } }
    /// Chooses a hero for raids, or leaves it at home. The choice stays for the next raids.
    func takeAlong(_ t: Troop) {
        guard let h = realm.hero(t) else { return }
        if let n = settings.raidHeroes.firstIndex(of: t) { settings.raidHeroes.remove(at: n); sound(.tap); return }
        if h.rests != nil { say("\(h.troop.ownName) is still resting.", .no); return }
        guard raidHeroes.count < Rules.mostCalled else { say("No more than three heroes go along. Leave one at home first.", .no); return }
        // One who rests gives its place to one who can go
        if settings.raidHeroes.count >= Rules.mostCalled, let n = settings.raidHeroes.firstIndex(where: { !raidHeroes.contains($0) }) { settings.raidHeroes.remove(at: n) }
        settings.raidHeroes.append(t)
        sound(.tap)
    }
    func scout(_ t: Realm.Target) {
        guard isFree(), let s = realm.setup(t, heroes: realm.army.isEmpty ? [] : raidHeroes) else { return }
        open(Fight(.raid(t), page: .raids, title: Self.title(t), battle: Battle(s)))
        sound(.tap)
        if !s.army.canFight { say("You have no troops yet. You can look round; train some in your village first.") }
    }
    func practise() {
        guard isFree(), let s = realm.setup(.home) else { return }
        guard s.army.canFight else { panel = .army; say("Train some troops first. Practice costs none of them.", .no); return }
        open(Fight(.practice, page: .village, title: "Practice", battle: Battle(s)))
    }
    func startLesson(_ n: Int) {
        guard isFree(), let l = Lesson.all.first(where: { $0.id == n }) else { return }
        settings.hasSeenLesson = true
        open(Fight(.lesson(n), page: .learn, title: l.title, battle: Battle(l.setup)))
    }
    func watch(_ e: Chronicle.Entry) {
        guard isFree() else { return }
        guard e.replay.isCurrent else { say("This battle was fought by older rules and cannot be shown any more.", .no); return }
        watching?.cancel()
        // How it ends is worked out first. For a large village that takes longer than a frame may
        let r = e.replay
        guard r.setup.base.buildings.count > 60 else { show(e, r.battle(at: Rules.longest)); return }
        watching = Task { [weak self] in
            let end = await Task.detached(priority: .userInitiated) { r.battle(at: Rules.longest) }.value
            guard !Task.isCancelled, let self, fight == nil else { return }
            show(e, end)
        }
    }
    @ObservationIgnored private var watching: Task<Void, Never>?
    private func show(_ e: Chronicle.Entry, _ end: Battle) {
        let f = Fight(.replay(e), page: .battles, title: Self.title(e.target, e.replay), replay: e.replay, end: end)
        f.speed = settings.speed
        open(f)
    }
    /// Already told of in this battle.
    @ObservationIgnored private var isGuardOut = false
    /// Whether the troops at home fight beside the towers.
    func defend(_ on: Bool) { realm.doesArmyDefend = on; saveSoon(); refresh(); announce(on ? "Your army defends the village." : "Your army stays out of it.") }
    func meetRaiders() {
        guard isFree(), plan == nil else { return }
        passTime()
        // Worked out here only when nobody did it before, or the village has changed since
        let c = coming.flatMap { $0.battle(for: realm) == nil ? nil : $0 } ?? Realm.Coming(realm, raidStart ?? start()), whole = c.battle(for: realm)
        areRaidersAwaited = false; areRaidersNear = false; forgetRaid()
        guard let r = realm.beginAttack(c) else { return }
        isUnsaved = true; save()
        open(Fight(.defence, page: .village, title: "Raiders at home", replay: r, end: whole))
        sound(.horn)
    }
    /// The player lets them come: at once when their attack is ready, else as soon as it is worked out. The main thread never waits for it.
    func letRaidersCome() {
        guard isFree(), plan == nil else { areRaidersAwaited = false; forgetRaid(); if plan != nil { say("The raiders wait for another time, as you are planning.") }; return }
        passTime()
        if coming?.battle(for: realm) != nil { meetRaiders(); return }
        areRaidersAwaited = true; areRaidersNear = false
        coming = nil
        if planning == nil { planRaid() }
    }
    /// The heroes of those who stand at the border. They hang on nothing but the start and the Keep, so the warning need not wait for the attack.
    var raiderHeroes: [Troop] { areRaidersNear ? raidStart.flatMap { Called.raiders(keep: realm.base.keepLevel, $0) }?.map(\.troop) ?? [] : [] }
    private func planRaid() {
        planning?.cancel()
        let s = raidStart ?? start(), r = realm
        raidStart = s
        planning = Task { [weak self] in
            let c = await Task.detached(priority: .userInitiated) { Realm.Coming(r, s) }.value
            guard !Task.isCancelled, let self else { return }
            coming = c; planning = nil
            guard areRaidersAwaited else { return }
            // Something else has begun meanwhile: they wait for another time
            if fight != nil { areRaidersAwaited = false; forgetRaid() } else { letRaidersCome() }
        }
    }
    /// Who comes is known only when the attack is worked out, so that is done before the warning.
    private func roam() {
        let sky = realm.sky ?? Sky(), season = Season.allCases.firstIndex(of: sky.season) ?? 0
        guard realm.roam(1, season: season, isNight: sky.time == .night), panel == nil, picked == nil else { return }
        guard let p = prowl, p.battle(for: realm) != nil else { planProwl(); return }
        areBeastsNear = true
        sound(.horn); announce(WildWords.near(p) + ".")
    }
    private func planProwl() {
        guard prowling == nil else { return }
        let old = prowl, sky = realm.sky ?? Sky(), r = realm, s = old?.start ?? start()
        let season = old?.season ?? Season.allCases.firstIndex(of: sky.season) ?? 0, isNight = old?.isNight ?? (sky.time == .night)
        prowling = Task { [weak self] in
            let p = await Task.detached(priority: .userInitiated) { Realm.Prowl(r, s, season: season, isNight: isNight) }.value
            guard !Task.isCancelled, let self else { return }
            prowl = p; prowling = nil
            if areBeastsAwaited { letBeastsCome() }
        }
    }
    private func forgetProwl() { prowling?.cancel(); prowling = nil; prowl = nil; areBeastsNear = false; areBeastsAwaited = false }
    /// The player defends the village: at once when the attack fits the village, else as soon as it is worked out again.
    func letBeastsCome() {
        guard fight == nil, isFree(), plan == nil else { areBeastsNear = false; areBeastsAwaited = false; return }
        passTime()
        guard let p = prowl, let whole = p.battle(for: realm) else { areBeastsAwaited = true; areBeastsNear = false; planProwl(); return }
        forgetProwl()
        guard let r = realm.beginBeasts(p) else { return }
        isUnsaved = true; save()
        open(Fight(.defence, page: .village, title: WildWords.title, replay: r, end: whole))
        sound(.horn)
    }
    /// Kept with the village, not with the settings. Turned off, those who are near go as well.
    var doBeastsCome: Bool { get { realm.doBeastsCome } set { realm.doBeastsCome = newValue; if !newValue { forgetProwl() }; saveSoon() } }
    func sendBeastsAway() { forgetProwl(); realm.sendBeastsAway(start()); saveSoon(); say("The beasts go back into the woods. Nothing is lost.") }
    private func forgetRaid() { planning?.cancel(); planning = nil; coming = nil; raidStart = nil }
    func sendRaidersAway() { areRaidersAwaited = false; areRaidersNear = false; forgetRaid(); realm.sendRaidersAway(start()); saveSoon(); say("The raiders turn back. Nothing is lost.") }
    /// A raid that was going on when the app ended.
    private func resume() {
        guard let r = realm.raid else { return }
        let f: Fight
        if r.target == .home {
            guard let whole = realm.attack else { return }
            f = Fight(.defence, page: .village, title: Self.title(.home, whole), replay: whole, from: r.replay.step)
        } else { f = Fight(.raid(r.target), page: .raids, title: Self.title(r.target), battle: r.replay.battle(at: r.replay.step)); f.isBegun = true }
        f.isPaused = true
        open(f)
        if f.isAtEnd { finish() } else { notice = "This battle was going on when you left. Go on whenever you like." }
    }

    /// Where the pointer is, in the field. Does nothing for replays.
    func order(_ x: Double, _ y: Double) {
        guard let f = shownBattle, f.isLive, !f.isDone, question == nil else { return }
        guard let c = f.choice else { say("Choose a troop below first.", .no); return }
        // A click on a covered field only goes on
        if f.isPaused { pause(); return }
        let px = Int(x * 1000), py = Int(y * 1000), isFirst = !f.isBegun
        // Helps make sense only once somebody is there
        if isFirst, case .help = c { say("Land some troops first.", .no); return }
        let r: Battle.Refusal? = switch c { case .troop(let t): f.give(.land(t), x: px, y: py); case .help(let h): f.give(.help(h), x: px, y: py); case .hero(let t): f.give(.land(t), x: px, y: py) }
        switch r {
        case nil:
            if case .raid(let t) = f.kind {
                if isFirst { guard realm.begin(t, f.battle) else { fight = nil; say("Your army has changed. Look at the village again.", .no); refresh(); return }; isUnsaved = true; save() } else { realm.note(f.battle); saveSoon() }
            }
            switch c {
            case .troop(let t): sound(.land); if f.battle.left[t] == 0 { nextChoice(f) }
            case .hero(let t): sound(.land); announce("\(t.ownName) is on the field. The same card starts \(t.power.name)."); nextChoice(f)
            case .help(let h): sound(.help); happen(f.battle.events.filter { if case .fell = $0 { true } else { false } }, f.battle); if f.battle.left[h] == 0 { nextChoice(f) }
            }
        case .place?: say(isHelp(c) ? "Outside the field." : "Too near to the village. Land outside the white line.", .no); isHolding = false
        case Battle.Refusal.none?: say("None of these are left.", .no); isHolding = false; nextChoice(f)
        case .over?: break
        }
        refresh()
    }
    private func isHelp(_ c: Fight.Choice) -> Bool { if case .help = c { true } else { false } }
    private func nextChoice(_ f: Fight) {
        isHolding = false
        f.choice = Fight.next(f.battle)
        refresh()
    }
    func choose(_ c: Fight.Choice) {
        guard let f = shownBattle, f.isLive else { return }
        if case .hero(let t) = c, f.status.heroes[t] != .waiting { power(t, f); return }
        let n = switch c { case .troop(let t): f.battle.left[t]; case .help(let h): f.battle.left[h]; case .hero: 1 }
        guard n > 0 else { say("None of these are left.", .no); return }
        f.choice = c
        sound(.tap)
        refresh()
        takeKeys()
    }
    /// Starts what a hero on the field can do.
    private func power(_ t: Troop, _ f: Fight) {
        guard !f.isDone, question == nil else { return }
        // As with a click on the field: it only goes on
        if f.isPaused { pause(); return }
        guard f.status.heroes[t] != .beaten else { say("\(t.ownName) is beaten.", .no); return }
        guard f.battle.ready(t) != nil else { say("\(t.power.name) is used up.", .no); return }
        guard !f.battle.spells.contains(where: { $0.troop == t && !$0.isGuard }) else { say("\(t.power.name) is still at work.", .no); return }
        let old = f.battle.events.count
        guard f.give(.power(t)) == nil else { return }
        if case .raid = f.kind { realm.note(f.battle); saveSoon() }
        sound(.help)
        happen(Array(f.battle.events.dropFirst(old)), f.battle)
        announce("\(t.ownName): \(t.power.name)")
        refresh()
        takeKeys()
    }
    /// Not while a question waits: the battle would run behind the card.
    var canPause: Bool { question == nil && shownBattle.map { $0.isBegun && !$0.isDone } == true }
    func pause() { guard canPause, let f = shownBattle else { return }; f.isPaused.toggle(); if f.isPaused { noteRaid(); save() }; refresh() }
    func callHome(isSure: Bool = false) {
        guard let f = shownBattle, !f.isDone else { return }
        if !f.isBegun { close(); return }
        if !f.isLive { if f.kind == .defence { f.goToEnd(); finish() } else { close() }; return }
        if !isSure, case .raid = f.kind { question = .callHome; f.isPaused = true; noteRaid(); refresh(); return }
        question = nil
        _ = f.give(.home)
        finish()
    }
    func seek(_ step: Int) { guard let f = shownBattle, case .replay = f.kind else { return }; f.go(to: step); field.field.end(); refresh(); if f.isAtEnd { finish() } }
    /// Every frame, while something moves.
    func frame(_ seconds: Double) {
        if let f = shownBattle, f.isRunning {
            if isHolding, let p = pointer { sinceLanding += seconds; while sinceLanding > 0.1, isHolding { sinceLanding -= 0.1; order(p.0, p.1) } }
            f.pass(seconds) { happen($0, $1) }
            field.field.draw(f.battle, before: f.before, part: f.part)
            sinceNote += seconds
            if sinceNote > 5 { sinceNote = 0; noteRaid(); if isUnsaved { saveSoon() } }
            if f.battle.isOver || f.isAtEnd { finish() }
        }
        field.rest()
    }
    private func happen(_ events: [Battle.Event], _ b: Battle) {
        guard !events.isEmpty else { return }
        field.field.happen(events, b)
        for e in events {
            switch e {
            case .fell(let n): sound(b.pieces[n].kind == .wall ? .stone : .fall); if b.pieces[n].kind == .keep { announce("The Keep has fallen.") }
            case .shot(.nest, _): sound(.shot)
            case .shot(.thrower, _), .shot(.kite, _), .shot(.mortar, _), .shot(.missiles, _): sound(.stone)
            case .burst(let k, _, _) where k != .shell && k != .storm: sound(.thud)
            case .guardOut: if !isGuardOut { isGuardOut = true; sound(.land); announce("Your guard goes out to meet the \(b.setup.beasts == nil ? "raiders" : "beasts").") }
            case .guardBlow(let n) where [.slinger, .gunner, .car].contains(b.guards[n].troop): sound(.shot)
            default: break
            }
        }
    }
    /// The battle is over: what was won is stored in the same step.
    private func finish() {
        guard let f = fight, !f.isDone else { return }
        isHolding = false
        switch f.kind {
        case .raid:
            if let r = realm.settle(f.battle) {
                f.report = r
                chronicle.add(r, Replay(f.battle), date: now())
                isChronicleUnsaved = true
                if case .village(let n) = r.target, r.newStars > 0, realm.starCount(n) == r.newStars, n < Campaign.villages.count { target = .village(n + 1) }
            }
            isUnsaved = true; save()
        case .defence:
            if let whole = f.whole, let r = realm.settleAttack(f.battle) {
                f.report = r
                var seen = whole; seen.step = f.battle.step
                chronicle.add(r, seen, date: now())
                isChronicleUnsaved = true
            }
            isUnsaved = true; save()
        case .practice, .lesson, .replay: break
        }
        f.isDone = true
        f.isPaused = false
        f.look()
        question = nil
        let o = f.battle.outcome, isGood = switch f.kind { case .defence: !o.keep; case .replay(let e): e.target == .home ? !o.keep : o.isWin; default: o.isWin }
        if case .replay = f.kind {} else { sound(isGood ? .win : .lose) }
        announce("The battle is over. \(o.stars) \(o.stars == 1 ? "star" : "stars"), \(o.share) percent.")
        refresh()
    }
    func close() {
        guard fight != nil, !isRaidOn else { return }
        fight = nil
        question = nil
        cursor = nil
        refresh()
        field.fit()
        if told != nil { panel = .tale }
    }
    func watchAgain() {
        guard let f = fight, f.isDone else { return }
        if case .replay = f.kind { f.go(to: 0); f.isPaused = false; field.field.end(); refresh(); return }
        if let r = f.report, let e = chronicle.entries.first(where: { $0.id == r.id }) { close(); watch(e) }
    }
    func tryAgain() {
        guard let f = fight, f.isDone else { return }
        switch f.kind { case .lesson(let n): startLesson(n); case .practice: practise(); default: break }
    }

    // MARK: Lists by keys

    /// What can be taken in hand out of the build list. `ground(nil)` takes up what lies there.
    enum BuildItem: Hashable, Sendable {
        case kind(Kind), ground(Ground?), roads
        var name: String { switch self { case .roads: "Roads by themselves"; case .kind(let k): k.name; case .ground(.water?): "Water"; case .ground(.road?): "Road"; case .ground(.rail?): "Rails"; case .ground: "Take up" } }
        var about: String {
            switch self {
            case .kind(let k): k.about
            case .roads: "Joins every building by roads. First you see the plan; nothing is laid until you say so."
            case .ground(.water?): "Draw a river, a canal or a pond. Raiders on foot wade through it slowly. Fishing Huts and Harbours stand beside it."
            case .ground(.road?): "Draw a road. Over water it becomes a bridge. Carts and lorries need a road from the Depot to the edge of the land."
            case .ground(.rail?): "Draw a railway from the Station to the edge of the land. Over water it becomes a bridge."
            case .ground: "Takes up water, roads and rails again, for their full price."
            }
        }
        /// Nil when it can be taken in hand.
        func refusal(_ r: Realm) -> Realm.Refusal? { switch self { case .roads: r.whyNotLay(r.base.plannedRoads); case .kind(let k): r.whyNotBuild(k); case .ground(let g): g.flatMap { r.whyNotPay($0.price) } } }
    }
    struct BuildGroup: Sendable {
        let name: String, items: [BuildItem]
        init(_ group: Group) { name = group.name; items = (group == .defence ? [Kind.nest, .thrower, .bramble, .gunpost, .sunglass, .kite, .rockets, .shock, .wall] : group == .army ? [.green, .drill, .works, .smithy, .hut] : group == .works ? [.quarry, .hive, .stoneyard, .cellar] : []).map { .kind($0) } + Kind.world.filter { $0.group == group }.map { .kind($0) } }
        init(name: String, items: [BuildItem]) { self.name = name; self.items = items }
    }
    /// One tab each. No more than two rows, so that every card is seen at once.
    static let buildGroups = Group.allCases.map { BuildGroup($0) } + [BuildGroup(name: "Water and roads", items: [.roads, .ground(.water), .ground(.road), .ground(.rail), .ground(nil)])]
    static let buildColumns = 9
    var buildItems: [BuildItem] { Self.buildGroups[buildTab].items }
    func turnTab(_ d: Int) { buildTab = (buildTab + d + Self.buildGroups.count) % Self.buildGroups.count; row = nil; announce(Self.buildGroups[buildTab].name) }
    func openTab(_ n: Int) { buildTab = n; row = nil; sound(.tap) }
    /// To the card beside, or with `isDown` to the one above or below: the same column, or the last of a shorter row.
    private func moveRow(_ d: Int, isDown: Bool = false) {
        guard let panel, panel != .life else { return }
        let most = switch panel { case .build: buildItems.count; case .army: Troop.allCases.count + Help.allCases.count; case .guild: Troop.heroes.count; case .tale: told == nil ? realm.tales?.waiting?.tale.ways.count ?? 0 : 0; case .talebook: realm.taleBook.count; case .smithy: Troop.allCases.count; case .yard: yardRows; case .life: 0 }
        guard most > 0 else { return }
        let wide = panel == .build ? Self.buildColumns : panel == .talebook || panel == .yard ? 1 : TroopRows.columns, lines = (most + wide - 1) / wide
        let n = row.map { isDown ? min(most - 1, ($0 / wide + d + lines) % lines * wide + $0 % wide) : ($0 + d + most) % most } ?? (d > 0 ? 0 : most - 1)
        row = n
        switch panel {
        case .build: let i = buildItems[n]; if case .kind(let k) = i { announce("\(k.name), \(realm.base.count(k)) built. \(realm.whyNotBuild(k)?.text ?? "")") } else { announce("\(i.name). \(i.about)") }
        case .army: if n < Troop.allCases.count { let t = TroopRows.all[n]; announce("\(t.name), \(realm.army[t]). \(realm.whyNotTrain(t)?.text ?? "")") } else { let h = Help.allCases[n - Troop.allCases.count]; announce("\(h.name), \(realm.army[h]). \(realm.whyNotTrain(h)?.text ?? "")") }
        case .guild: announce(GuildShelf.spoken(Troop.heroes[n], realm))
        case .tale: if let t = realm.tales?.waiting { announce(Self.spoken(n, of: t, realm)) }
        case .talebook: let p = realm.taleBook.reversed()[n]; announce("\(p.tale.title). \(p.tale.text) \(p.chosen.title). \(p.chosen.end)")
        case .smithy: let t = TroopRows.all[n]; announce("\(t.name), rank \(realm.ranks[t.number]). \(realm.whyNotRaise(t)?.text ?? "")")
        case .yard: announce(YardShelf.spoken(n, realm))
        case .life: break
        }
    }
    /// The pointer came over a card. A list that is just closing has no say.
    /// Nor has a card of the build list that was open before: it can stand further on than the new list is long.
    func point(at n: Int, in list: Panel) { if panel == list, list != .build || buildItems.indices.contains(n), row != n { row = n } }
    /// The marked card of this list; nil while it closes.
    func row(in list: Panel) -> Int? { panel == list ? row : nil }
    private func useRow() {
        if panel == .tale, told != nil { panel = nil; return }
        guard let n = row else { moveRow(1); return }
        switch panel {
        case .build: take(buildItems[n])
        case .army: if n < Troop.allCases.count { train(TroopRows.all[n]) } else { train(Help.allCases[n - Troop.allCases.count]) }
        case .guild: teach(Troop.heroes[n])
        case .tale: takeWay(n)
        case .yard: useYard(n)
        case .smithy: raise(TroopRows.all[n])
        case .life, .talebook, nil: break
        }
    }
    private func takeRow() { guard panel == .army, let n = row else { return }; if n < Troop.allCases.count { dismiss(TroopRows.all[n]) } else { dismiss(Help.allCases[n - Troop.allCases.count]) } }
    func raisePicked() { switch picked { case .building(let id): raise(id); case .wall: raiseWalls(); case nil: break } }
    func sellPicked() { switch picked { case .building(let id): askSell(id); case .wall: takeWall(); case nil: break } }
    func movePicked() { if case .building(let id)? = picked { startMoving(id) } }
    /// The next village on the raid page that is open.
    func nextTarget(_ d: Int) {
        var n = 1
        if case .village(let now) = target { n = min(Campaign.villages.count, max(1, now + d)) } else { n = realm.nextVillage ?? 30 }
        guard realm.isOpen(n) else { return }
        target = .village(n); sound(.tap)
        announce("\(Self.title(target)), \(realm.starCount(n)) of 3 stars")
    }

    // MARK: The field's mouse and keys

    private func takeKeys() { DispatchQueue.main.async { [field] in field.window?.makeFirstResponder(field) } }
    private func wire() {
        listen()
        field.field.onFrame = { [weak self] in self?.frame($0) }
        field.field.onDressed = { [weak self] in if let self, let f = self.shownBattle { self.field.field.draw(f.battle, before: f.before, part: f.part) } }
        field.onCalm = { [weak self] in self?.refresh() }
        field.onTurn = { [weak self] in self?.turnView($0) }
        field.takesRows = { [weak self] in self?.arrowsGoThroughRows ?? false }
        field.onSight = { [weak self] s in if let self, self.sight != s { DispatchQueue.main.async { self.sight = s } } }
        field.onPress = { [weak self] in self?.press($0, $1) ?? .pan }
        field.onDrag = { [weak self] in self?.drag($0, $1) }
        field.onRelease = { [weak self] in self?.release($0, $1, $2) }
        field.onHover = { [weak self] in self?.hovered($0, $1) }
        field.onKey = { [weak self] in self?.key($0) ?? false }
        field.places = { [weak self] in self?.places ?? [] }
        field.onPlace = { [weak self] in self?.place($0) }
        field.title = { [weak self] in self?.fieldTitle ?? "Field" }
    }
    private static func spot(_ x: Double, _ y: Double) -> Spot { Spot(Int(x.rounded(.down)), Int(y.rounded(.down))) }
    /// The upper corner of something whose middle is under the pointer.
    private static func corner(_ k: Kind, _ x: Double, _ y: Double) -> Spot { spot(x - Double(k.size - 1) / 2, y - Double(k.size - 1) / 2) }
    private func handKind() -> Kind? { switch hand { case .placing(let k): k; case .moving(let id): (plan?.base ?? realm.base).building(id)?.kind; case .laying, .roads, nil: nil } }

    private func press(_ x: Double, _ y: Double) -> FieldView.Press {
        cursor = nil
        if let f = shownBattle {
            guard f.isLive, !f.isDone, f.choice != nil else { return .pan }
            pointer = (x, y); sinceLanding = -0.25
            if case .troop? = f.choice { isHolding = true }
            order(x, y)
            return .hold
        }
        guard question == nil else { return .pan }
        let s = Self.spot(x, y)
        if plan != nil {
            if plan!.isWalls { isLaying = true; isTaking = plan!.base.walls.contains(s); lay(s); return .hold }
            if hand != nil { return .pan }
            if let b = plan!.base.building(at: s) { hand = .moving(b.id); spot = b.at; isDragging = true; refresh(); return .hold }
            return .pan
        }
        if hand == .roads { return .pan }
        if case .laying(let g)? = hand { isLaying = true; drawn = nil; draw(g, to: s); return .hold }
        if let k = wallInHand { isLaying = true; isTaking = false; if canStand(k, s) { put(at: s) } else { say(Realm.Refusal.place.text, .no) }; return .hold }
        if hand == nil, case .building(let id)? = picked, realm.base.building(id)?.covers(s) == true { isDragging = true; return .hold }
        return .pan
    }
    private func lay(_ s: Spot) {
        guard plan != nil else { return }
        if isTaking { if plan!.base.walls.contains(s) { plan!.change { $0.walls.remove(s); $0.live.remove(s) }; sound(.tap) } } else if plan!.inHand > 0, plan!.base.fits(.wall, at: s) { let isLive = plan!.liveInHand > 0; plan!.change { $0.walls.insert(s); if isLive { $0.live.insert(s) } }; sound(.build) } else if !isDragging, plan!.inHand == 0 { say("No walls are in your hand. Click a wall to take it up.", .no); isLaying = false }
        refresh()
    }
    private func drag(_ x: Double, _ y: Double) {
        let s = Self.spot(x, y)
        if shownBattle != nil { pointer = (x, y); return }
        if isLaying {
            if plan != nil { if plan!.inHand > 0 || isTaking { lay(s) } } else if case .laying(let g)? = hand { if s != drawn { draw(g, to: s) } } else if let k = wallInHand, canStand(k, s) { put(at: s) }
            return
        }
        guard isDragging else { return }
        if hand == nil, case .building(let id)? = picked { hand = .moving(id) }
        if let k = handKind() { let c = Self.corner(k, x, y); if c != spot { spot = c; refresh() } }
    }
    private func release(_ x: Double, _ y: Double, _ isClick: Bool) {
        isHolding = false
        defer { isLaying = false; isDragging = false }
        if shownBattle != nil || isLaying { return }
        let s = Self.spot(x, y)
        if isDragging {
            if isClick { if plan != nil { spot = nil; hand = nil }; if plan == nil { hand = nil; pick(nil) }; refresh(); return }
            if let to = spot, hand != nil { put(at: to); hand = nil; spot = nil; refresh() }
            return
        }
        guard isClick, question == nil else { return }
        if let k = handKind() { let c = Self.corner(k, x, y); spot = c; put(at: c); refresh(); return }
        guard plan == nil else { return }
        if let b = realm.base.building(at: s) { pick(.building(b.id)) } else if realm.base.walls.contains(s) { pick(.wall(s)) } else { picked = nil; panel = nil; refresh() }
    }
    private func hovered(_ x: Double, _ y: Double) {
        let s = Self.spot(x, y)
        if shownBattle == nil, let k = handKind(), !isDragging { let c = Self.corner(k, x, y); if c != spot { spot = c; cursor = nil; refresh() } }
        let base = shownBattle?.battle.setup.base ?? plan?.base ?? realm.base
        let text = base.building(at: s).map { "\($0.kind.name), level \($0.level)" } ?? (base.live.contains(s) ? "Electric Fence, level \(base.wallLevel)" : base.walls.contains(s) ? "Wall, level \(base.wallLevel)" : base.ground[s].map { switch $0 { case .water: "Water"; case .road: "Road"; case .rail: "Rails"; case .bridge, .railBridge: "Bridge" } })
        if text != hover { hover = text }
    }
    private var arrowsGoThroughRows: Bool {
        if let f = shownBattle { if case .replay = f.kind { return true } else { return false } }
        return panel != nil && plan == nil
    }
    private func key(_ k: FieldView.Key) -> Bool {
        if question != nil { if case .escape = k { question = nil; return true }; return false }
        let f = shownBattle
        if f == nil, panel != nil, plan == nil {
            switch k {
            case .arrow(let x, let y): if x != 0 { moveRow(x) } else { moveRow(y, isDown: true) }; return true
            case .tab(let d): if panel == .build { turnTab(d) } else { moveRow(d) }; return true
            case .enter: useRow(); return true
            case .delete: takeRow(); return true
            case .number(let n) where panel == .tale && told == nil: takeWay(n - 1); return true
            default: break
            }
        }
        if let f, case .replay = f.kind, case .arrow(let d, _) = k { if d != 0 { seek(min(f.length, max(0, f.battle.step + d * 5 * Rules.second))) }; return true }
        switch k {
        case .arrow(let dx, let dy):
            let c = cursor ?? spot ?? Spot(f == nil ? 14 : 2, f == nil ? 20 : 16), all = (f?.battle.setup.base ?? realm.base).grid.squares, n = Spot(min(all.upperBound - 1, max(all.lowerBound, c.x + dx)), min(all.upperBound - 1, max(all.lowerBound, c.y + dy)))
            cursor = n
            if f == nil, hand != nil { spot = n }
            field.reveal(n)
            refresh()
            let base = f?.battle.setup.base ?? plan?.base ?? realm.base
            if let b = base.building(at: n) { announce("\(b.kind.name), level \(b.level)") } else if case .laying(let g)? = hand { announce(base.walls.contains(n) ? "Wall" : (base.ground[n]?.name ?? "Free") + ((g.map { realm.whyNotLay($0, at: n) == nil } ?? (realm.whyNotClear(at: n) == nil)) ? "" : ", not here")) }
        case .enter:
            if let f { if f.isDone { return false }; guard let c = cursor else { cursor = Spot(2, 16); refresh(); return true }; order(Double(c.x) + 0.5, Double(c.y) + 0.5); return true }
            if hand == .roads { layRoads(); return true }
            if case .laying(let g)? = hand { if let c = cursor { drawn = nil; draw(g, to: c) }; return true }
            if hand != nil { if let s = spot { put(at: s) }; return true }
            guard let c = cursor else { return false }
            if plan != nil { if plan!.isWalls { isTaking = plan!.base.walls.contains(c); lay(c) } else if let b = plan!.base.building(at: c) { hand = .moving(b.id); spot = b.at; cursor = b.at; refresh() }; return true }
            if let b = realm.base.building(at: c) { if picked == .building(b.id) { startMoving(b.id) } else { pick(.building(b.id)) } } else if realm.base.walls.contains(c) { pick(.wall(c)) }
        case .tab(let d):
            guard f == nil else { return false }
            // As they are seen: from the top down, and from left to right
            func seen(_ b: Building) -> (Int, Int) { let s = turn.spot(b.at, size: b.kind.size); return (s.x + s.y, s.x) }
            let all = (plan?.base ?? realm.base).buildings.sorted { seen($0) < seen($1) }, now = all.firstIndex { $0.at == cursor } ?? (d > 0 ? -1 : 0), b = all[(now + d + all.count) % all.count]
            guard hand == nil else { return true }
            cursor = b.at; field.reveal(b.at); refresh(); announce("\(b.kind.name), level \(b.level)")
        case .number(let n):
            guard let f, f.isLive else { return false }
            if let c = BattleBar.choice(n, in: f.battle.setup.army) { choose(c) }
        case .space: guard f != nil else { return false }; pause()
        case .escape: if let f { if f.isDone { close() } else if !f.isBegun || { if case .replay = f.kind { true } else { false } }() { close() } else { return false } } else if plan != nil, hand == nil { endPlan(uses: false) } else { letGo() }
        case .delete:
            guard f == nil, plan == nil else { return false }
            switch picked { case .wall: takeWall(); case .building(let id): askSell(id); case nil: return false }
        }
        return true
    }

    // MARK: VoiceOver

    private func side(_ x: Double, _ y: Double) -> String { let p = turn.point(x, y); return Self.side(p.0, p.1) }
    /// Where something lies, seen from the middle.
    static func side(_ x: Double, _ y: Double) -> String {
        let p = Iso.point(x - 16, y - 16)
        if hypot(p.x, p.y * 2) < 90 { return "in the middle" }
        let n = Int((atan2(p.y * 2, p.x) / (.pi / 4)).rounded() + 8) % 8
        return ["right", "upper right", "top", "upper left", "left", "lower left", "bottom", "lower right"][n]
    }
    private var fieldTitle: String {
        if let f = shownBattle { let o = f.battle.outcome; return "\(f.title). \(f.battle.fighters.count { $0.isUp }) \(f.battle.guards.isEmpty ? "troops on the field" : "\(f.battle.setup.beasts == nil ? "raiders" : "beasts") and \(f.battle.guards.count { $0.isUp }) of your guard on the field"), \(f.battle.left.count) waiting, \(o.stars) stars, \(o.share) percent, \(Int(f.battle.secondsLeft)) seconds left" }
        return plan != nil ? "Plan of your village" : "Your village, Keep level \(realm.level)"
    }
    private var places: [FieldPlace] {
        if let f = shownBattle {
            guard f.isLive, !f.isDone, let c = f.choice else { return [] }
            if case .help(let h) = c {
                guard let m = crowd(f.battle) else { return [] }
                return [FieldPlace(id: "help", words: "Use \(h.name) on the largest group, \(side(m.0, m.1))", x: m.0, y: m.1, size: 2)]
            }
            let t: Troop = switch c { case .troop(let t), .hero(let t): t; case .help: .spear }
            return stride(from: 0, to: 16, by: 2).compactMap { d in Captain.spot(f.battle.setup.base, d).map { let x = Double($0.0) / 1000, y = Double($0.1) / 1000; return FieldPlace(id: "land \(d)", words: "Land \(t.name), \(side(x, y))", x: x, y: y, size: 1.5) } }
        }
        let base = plan?.base ?? realm.base
        if let k = handKind() {
            var id: Int?
            if case .moving(let n)? = hand { id = n }
            var seen: [String: Spot] = [:], order: [String] = []
            for s in freePlaces(k, without: id) { let w = side(Double(s.x) + Double(k.size) / 2, Double(s.y) + Double(k.size) / 2); if seen[w] == nil { seen[w] = s; order.append(w); if order.count == 9 { break } } }
            return order.map { w in let s = seen[w]!; return FieldPlace(id: "put \(s.x) \(s.y)", words: "Put the \(k.name) here, \(w)", x: Double(s.x) + Double(k.size) / 2, y: Double(s.y) + Double(k.size) / 2, size: Double(k.size)) }
        }
        if case .laying(let g)? = hand { return groundPlaces(g) }
        return base.buildings.map { b in
            let x = Double(b.at.x) + Double(b.kind.size) / 2, y = Double(b.at.y) + Double(b.kind.size) / 2
            return FieldPlace(id: "building \(b.id)", words: "\(b.kind.name), level \(b.level), \(side(x, y))" + (plan == nil && realm.job(b.id) != nil ? ", being raised" : "") + (picked == .building(b.id) ? ", chosen" : ""), x: x, y: y, size: Double(b.kind.size))
        }
    }
    /// The four squares round the one where the last was laid, so that a way can be led on, and one in each direction to begin.
    private func groundPlaces(_ g: Ground?) -> [FieldPlace] {
        func can(_ s: Spot) -> Bool { g.map { realm.whyNotLay($0, at: s) == nil } ?? (realm.base.ground[s] != nil) }
        let what = g.map { "Lay \($0.name.lowercased())" } ?? "Take up what lies"
        func place(_ s: Spot, _ where_: String) -> FieldPlace { FieldPlace(id: "ground \(s.x) \(s.y)", words: "\(what) \(where_)", x: Double(s.x) + 0.5, y: Double(s.y) + 0.5, size: 1) }
        let c = cursor ?? drawn
        var all: [FieldPlace] = c.map { c in [(0, 0, "here"), (1, 0, "next to it, lower right"), (0, 1, "next to it, lower left"), (-1, 0, "next to it, upper left"), (0, -1, "next to it, upper right")].map { let d = turn.back.direction($0.0, $0.1); return (d.0, d.1, $0.2) }.compactMap { (dx, dy, w) -> FieldPlace? in let s = Spot(c.x + dx, c.y + dy); return can(s) ? place(s, w) : nil } } ?? []
        var seen = Set<String>()
        for y in realm.base.land { for x in realm.base.land where seen.count < 9 {
            let s = Spot(x, y), w = side(Double(x) + 0.5, Double(y) + 0.5)
            if !seen.contains(w), can(s) { seen.insert(w); if !all.contains(where: { $0.id == "ground \(x) \(y)" }) { all.append(place(s, w)) } }
        } }
        return all
    }
    private func crowd(_ b: Battle) -> (Double, Double)? {
        let up = b.fighters.filter(\.isUp)
        guard let f = up.max(by: { p, q in up.count { abs($0.x - p.x) + abs($0.y - p.y) < 3000 } < up.count { abs($0.x - q.x) + abs($0.y - q.y) < 3000 } }) else { return nil }
        return (Double(f.x) / 1000, Double(f.y) / 1000)
    }
    private func place(_ id: String) {
        let w = id.split(separator: " ")
        switch w.first {
        case "building": if let n = Int(w[1]) { if plan != nil { hand = .moving(n); spot = plan!.base.building(n)?.at; refresh() } else { pick(.building(n)) } }
        case "put": if let x = Int(w[1]), let y = Int(w[2]) { spot = Spot(x, y); put(at: Spot(x, y)) }
        case "ground": if case .laying(let g)? = hand, let x = Int(w[1]), let y = Int(w[2]) { cursor = Spot(x, y); drawn = nil; draw(g, to: Spot(x, y)) }
        case "land", "help": if let p = places.first(where: { $0.id == id }) { order(p.x, p.y) }
        default: break
        }
    }

    #if DEBUG
    /// Only for tests, pictures and measuring.
    func set(_ r: Realm) { realm = r; target = .village(r.nextVillage ?? 30); refresh() }
    func set(_ c: Chronicle) { chronicle = c }
    func callRaiders() { areRaidersNear = true }
    /// Beasts at the edge of the woods, worked out already.
    func call(_ p: Realm.Prowl) { forgetProwl(); prowl = p; areBeastsNear = true }
    var isAttackReady: Bool { coming != nil }
    func addTrouble(_ t: String) { troubles.append(t) }
    #endif
}
