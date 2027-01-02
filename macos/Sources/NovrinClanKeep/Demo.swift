#if DEBUG
import AppKit
import KeepCore

/// `NOVRIN_DEMO=1`: everything in a temporary folder of its own. Nothing real is shown or touched, and there is no sound.
@MainActor enum Demo {
    private(set) static var root: URL?
    static func folder() -> URL? {
        let e = ProcessInfo.processInfo.environment
        if let test = SelfTest.folder { return test.appendingPathComponent("data") }
        // A copy of a real village, looked at with the scene `saved`
        if e["NOVRIN_DATA"] != nil, e["NOVRIN_SCENE"]?.hasPrefix("saved") == true { return nil }
        guard e["NOVRIN_DEMO"] != nil || e["NOVRIN_SNAPSHOT"] != nil else { return nil }
        root = FileManager.default.temporaryDirectory.appendingPathComponent("novrin-clan-keep-demo-\(getpid())")
        if e["NOVRIN_SCENE"]?.hasPrefix("damaged") == true, let root { try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true); try? Data("nonsense".utf8).write(to: root.appendingPathComponent("village.json")) }
        return root
    }
    /// Only ever the folder made above.
    static func cleanUp() { if let root, root.lastPathComponent.hasPrefix("novrin-clan-keep-demo-") { try? FileManager.default.removeItem(at: root) } }

    /// A realm with parts written over, for what only time and luck bring.
    private static func patched(_ r: Realm, _ parts: [String: Any]) -> Realm {
        guard let d = try? JSONEncoder().encode(r), let old = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let new = try? JSONSerialization.data(withJSONObject: old.merging(parts) { $1 }) else { return r }
        return (try? JSONDecoder().decode(Realm.self, from: new)) ?? r
    }
    /// A Beast Yard with a wolf, a bear that rests, and two beasts that may be tamed.
    static func yard() -> Realm {
        var r = guild(8)
        try? r.teach(.tamer)
        r.paint { b in
            let all = (0...30).flatMap { y in (0...30).map { Spot($0, y) } }, id = (b.buildings.map(\.id).max() ?? 0) + 1
            if let s = all.first(where: { b.fits(.beastyard, at: $0) }) { b.buildings.append(Building(id: id, .beastyard, 3, at: s)) }
        }
        return patched(r, ["companions": [["troop": "wolf"], ["troop": "bear", "rests": 184.0]], "wild": ["until": 480.0, "isOff": false, "fright": 0, "owed": 0, "driven": 1, "suffered": 0, "beaten": ["boar", "bat"]]])
    }
    /// A village to which all nine keepsakes came.
    static func keepsakes() -> Realm {
        // A second part needs the first, told in the way that leads to it
        let book = Tale.allCases.flatMap { t in t.ways.indices.filter { switch t.ways[$0].extra { case .keepsake, .later: true; default: false } }.map { ["tale": t.rawValue, "way": $0, "season": 0] as [String: Any] } }
        return patched(realm(8, army: 1), ["tales": ["until": 600.0, "book": book, "owed": [String]()] as [String: Any]])
    }
    /// A village with a Guild Hall of that level and all a hero costs, with nobody called yet.
    static func guild(_ level: Int) -> Realm {
        var r = realm(8, army: 1)
        r.paint { b in
            let all = (0...30).flatMap { y in (0...30).map { Spot($0, y) } }, id = (b.buildings.map(\.id).max() ?? 0) + 1
            if let s = all.first(where: { b.fits(.guildhall, at: $0) }) { b.buildings.append(Building(id: id, .guildhall, level, at: s)) }
        }
        r.grant(coins: 5000, stone: 90_000, honey: 90_000)
        return r
    }
    /// The same with heroes at home, and three of them chosen for raids. One of the three has no pictures of its own yet.
    static func heroes(_ m: AppModel) {
        m.set(guild(8)); for t in [Troop.knight, .mage, .witch, .frost, .hunter, .tamer, .paladin] { m.teach(t) }; m.closeNotice()
        m.settings.raidHeroes = [.knight, .mage, .paladin]
    }
    /// The power of that hero in the middle of a raid; with "-home" at the end, as it defends.
    static func power(_ m: AppModel, _ text: String, wait own: Double? = nil) {
        let parts = text.split(separator: "-"), isHome = parts.contains("home")
        guard let t = Troop.heroes.first(where: { "\($0)" == parts.first ?? "" }) else { print("no \(text)"); return }
        m.set(guild(10)); m.teach(t); m.closeNotice(); m.settings.raidHeroes = [t]
        let wait = [.mage, .rogue, .paladin, .smith].contains(t) && !(isHome && t == .smith) ? 0.3 : 2.2
        func begun(_ b: Battle) -> Bool { b.events.contains { if case .power(_, let g) = $0 { g == isHome } else { false } } }
        if isHome { m.meetRaiders(); for _ in 0..<2400 { guard let f = m.fight, !f.isDone, !begun(f.battle) else { break }; m.frame(1.0 / 20) } } else {
            m.scout(.village(16)); lead(m, side: 2, seconds: 2)
            guard let f = m.fight, let p = Captain.spot(f.battle.setup.base, 2) else { return }
            m.choose(.hero(t)); m.order(Double(p.0) / 1000, Double(p.1) / 1000)
            run(m, seconds: 6); m.choose(.hero(t)); m.frame(1.0 / 20)
        }
        run(m, seconds: own ?? wait); m.closeNotice()
        let f = m.fight, who = f.flatMap { f in (isHome ? f.battle.guards : f.battle.fighters).first { $0.troop == t } }
        if let who { m.field.zoom(by: 1.5 / m.field.field.zoom); m.field.field.middle = m.turn.screen(Double(who.x) / 1000, Double(who.y) / 1000, 1) }
    }
    /// A village as it may look at a Keep level, built by the game's own steps.
    static func realm(_ level: Int, army mix: Int? = nil, isFull: Bool = true, hasWorks: Bool = false) -> Realm {
        var r = Realm(), t = 0.0
        func rest() { for _ in 0..<12 { t += 28_000; r.pass(to: t) } }
        /// Only what the Keep provides for.
        func can(_ k: Kind) -> Bool { r.whyNotBuild(k) == nil && r.base.count(k) < k.count(keep: r.level) }
        r.pass(to: t)
        let ring = { () -> [Spot] in var s: [Spot] = []; for v in 9...22 { s += [Spot(v, 9), Spot(v, 22), Spot(9, v), Spot(22, v)] }; for v in 12...19 { s += [Spot(v, 12), Spot(v, 19), Spot(12, v), Spot(19, v)] }; return s }()
        // First what stands there makes room for the walls
        for (id, at) in [(2, Spot(4, 11)), (3, Spot(4, 19)), (4, Spot(24, 17)), (5, Spot(24, 11))] { try? r.move(id, to: at) }
        let wanted: [Kind: [Spot]] = [.nest: [Spot(10, 10), Spot(20, 20), Spot(20, 10), Spot(10, 20), Spot(13, 6), Spot(17, 24)], .thrower: [Spot(15, 10), Spot(15, 20), Spot(10, 15), Spot(20, 15)], .bramble: [Spot(6, 15), Spot(24, 14), Spot(12, 10)], .sunglass: [Spot(17, 10), Spot(13, 20)], .kite: [Spot(10, 13), Spot(20, 17), Spot(17, 20)],
                                      .quarry: [Spot(4, 14), Spot(7, 6), Spot(10, 4), Spot(14, 3)], .hive: [Spot(4, 22), Spot(7, 24), Spot(10, 27), Spot(14, 27)], .stoneyard: [Spot(18, 4), Spot(22, 5), Spot(25, 7)], .cellar: [Spot(20, 25), Spot(24, 22), Spot(12, 24)], .green: [Spot(26, 25), Spot(26, 3), Spot(4, 4)], .smithy: [Spot(26, 20)], .hut: [Spot(4, 26)],
                                      .works: [Spot(22, 8)] + (3...28).flatMap { y in [Spot(27, y), Spot(1, y)] }, .gunpost: [Spot(17, 6), Spot(6, 18), Spot(23, 20)], .rockets: [Spot(13, 17), Spot(17, 13)], .shock: [Spot(20, 13), Spot(13, 13)]]
        while true {
            rest()
            // Before the walls take the last large place
            if hasWorks, can(.works), let s = (3...27).flatMap({ x in (3...27).map { Spot(x, $0) } }).first(where: { r.base.fits(.works, at: $0) }) { _ = try? r.build(.works, at: s); rest() }
            for k in Kind.buildings { for s in wanted[k] ?? [] where can(k) && r.base.fits(k, at: s) { _ = try? r.build(k, at: s); rest() } }
            for s in ring where can(.wall) && r.base.fits(.wall, at: s) { _ = try? r.build(.wall, at: s); rest() }
            guard isFull || r.level < level else { break }
            for b in r.base.buildings where b.kind != .keep { while r.whyNotRaise(b.id) == nil { try? r.raise(b.id); r.finishJobs(); rest() } }
            for x in Troop.allCases { while r.whyNotRaise(x) == nil { try? r.raise(x); r.finishJobs(); rest() } }
            while r.whyNotRaiseWalls == nil { try? r.raiseWalls(); rest() }
            guard r.level < level else { break }
            try? r.raise(1); r.finishJobs()
        }
        rest()
        if let mix { let a = Force(keep: r.level).army(mix); for x in Troop.allCases { for _ in 0..<a[x] { try? r.train(x) } }; for h in Help.allCases { for _ in 0..<a[h] { try? r.train(h) } } }
        return r
    }
    /// Keep level 8 with all troops and helps, every kind in the army.
    /// Keep level 8 with every school there is, and room for one of each.
    static func schools() -> Realm {
        var r = realm(8, hasWorks: true)
        r.paint { b in for k in [Kind.hangar, .hospital, .toolsmith, .green, .flak, .missiles, .mortar, .laser, .radar, .searchlight] { if let s = b.places(k).first { b.buildings.append(Building(id: 70 + b.buildings.count, k, k == .green ? 8 : 3, at: s)) } } }
        return r
    }
    /// All the land there is, a river with bridges, power in the fences, and everything there is to build, side by side on streets.
    static func city() -> Realm {
        var r = grown(4)
        let old = Set(realm(8).base.buildings.map(\.at))
        r.paint { b in
            b.buildings.removeAll { !old.contains($0.at) }
            b.live = b.walls
            let l = b.land, south = 29, all = Array(l)
            func put(_ g: Ground, _ x: Int, _ y: Int) {
                let s = Spot(x, y)
                guard b.isLand(s), !b.walls.contains(s), b.building(at: s) == nil else { return }
                b.ground[s] = b.ground[s] == .water && g == .road ? .bridge : b.ground[s] == .water && g == .rail ? .railBridge : g
            }
            for x in all { let y = south + 5 + Int((sin(Double(x) * 0.35) * 0.9).rounded()); for d in 0..<2 { put(.water, x, y + d) } }
            for x in all { put(.road, x, south + 1) }
            for y in all { put(.road, -3, y); put(.rail, 32, y) }
            for y in all where y > south { put(.road, 14, y) }
            var level = 1
            for round in 0..<3 {
                for k in Kind.world where !k.isWall && (round == 0 || !k.isSingle) {
                    /// How far from its street, its rails or the middle of the town.
                    func far(_ s: Spot) -> Int {
                        var best = 9
                        for x in s.x - 2...s.x + k.size + 1 { for y in s.y - 2...s.y + k.size + 1 { if let g = b.ground[Spot(x, y)], k == .station ? g.isRail : g.isRoad { best = min(best, max(s.x - x, x - s.x - k.size + 1, s.y - y, y - s.y - k.size + 1)) } } }
                        return best * 100 + abs(s.x - 12) + abs(s.y - south)
                    }
                    guard let at = b.places(k).min(by: { far($0) < far($1) }) else { continue }
                    b.buildings.append(Building(id: 400 + b.buildings.count, k, level, at: at)); level = level % 8 + 1
                }
            }
        }
        return r
    }
    static func modern() -> Realm {
        var r = schools()
        for t in Troop.allCases { try? r.train(t) }
        for h in Help.allCases { try? r.train(h) }
        for t in [Troop.spear, .gunner, .slinger] { for _ in 0..<12 { try? r.train(t) } }
        return r
    }
    /// The largest village there may be: Keep 20, all land, as many buildings and walls as allowed, roads, rails, a river and some of everything.
    static func grand(buildings: Int = Base.mostBuildings, walls: Int = Base.mostWalls) -> Realm {
        var b = Base(buildings: [Building(id: 1, .keep, Rules.top, at: Spot(14, 14))], wallLevel: Rules.top, grown: Base.mostGrown)
        func put(_ g: Ground, _ x: Int, _ y: Int) {
            let s = Spot(x, y)
            guard b.isLand(s), b.building(at: s) == nil else { return }
            b.ground[s] = b.ground[s] == .water ? (g == .road ? .bridge : g == .rail ? .railBridge : .water) : g
        }
        let all = Array(b.land)
        for x in all { let y = 33 + Int((sin(Double(x) * 0.35) * 0.9).rounded()); put(.water, x, y); put(.water, x, y + 1) }
        for v in [-12, 12, 40] { for a in all { put(.road, v, a); if v < 33 { put(.road, a, v) } } }
        for y in all { put(.rail, 27, y) }
        var taken = Set(b.ground.keys).union(b.buildings[0].spots), count = b.buildings.count, n = 0
        // What the Keep provides for in turns of one each, then more of what there may be several of
        let wanted = Kind.buildings.filter { $0 != .keep }
        var full: Set<Kind> = []
        func far(_ s: Spot) -> Int { let x = s.x - 14, y = s.y - 14; return x * x + y * y }
        func isLane(_ v: Int) -> Bool { v % 9 == 4 || v % 9 == -5 }
        var order: [Spot] = []
        for y in all { for x in all { order.append(Spot(x, y)) } }
        order.sort { far($0) < far($1) }
        // Two rings and the lanes of a net, until there are enough
        for s in order where b.walls.count < walls && !taken.contains(s) && (isLane(s.x) || isLane(s.y)) { b.walls.insert(s); taken.insert(s) }
        while count < buildings, full.count < wanted.count {
            let k = wanted[n % wanted.count], turn = n / wanted.count; n += 1
            if full.contains(k) || (k.isSingle && turn > 0) { full.insert(k); continue }
            guard let at = order.first(where: { s in Building.spots(k, s).allSatisfy { b.isLand($0) && !taken.contains($0) } && (!k.needsWater || b.fits(k, at: s)) }) else { full.insert(k); continue }
            count += 1; taken.formUnion(Building.spots(k, at))
            b.buildings.append(Building(id: 1000 + count, k, k.top(keep: Rules.top), at: at))
        }
        var r = modern()
        r.paint { $0 = b }
        return r
    }
    /// Keep level 8 with land bought `n` times, and more weapons than the Keep provides for.
    /// The city with its clock some seconds into a time of day, seen last at `now`.
    /// A village with animals.
    static func pens() -> Realm {
        var r = realm(8)
        r.paint { b in for (n, k) in [Kind.henhouse, .cowshed].enumerated() { if let s = b.places(k).first { b.buildings.append(Building(id: 900 + n, k, 1, at: s)) } } }
        return r
    }
    static func city(at t: DayTime, _ seconds: Double, now: Double) -> Realm {
        var r = city()
        // Going back in time changes nothing but the last sight
        r.pass(to: now + 1); r.pass(to: now + 2)
        let want = Double(DayTime.allCases.firstIndex(of: t)!) * Sky.day / 4 + seconds, have = r.sky!.clock.truncatingRemainder(dividingBy: Sky.day)
        r.pass(to: now - (want - have + Sky.day).truncatingRemainder(dividingBy: Sky.day)); r.pass(to: now, isAway: false)
        return r
    }
    /// The city in a season and a weather, at the first such moment of its clock.
    static func city(in s: Season, _ w: Weather, at t: DayTime = .noon, now: Double) -> Realm {
        var r = city()
        r.pass(to: now + 1); r.pass(to: now + 2)
        let own = r.sky!, goal = stride(from: own.clock, to: own.clock + 40 * Sky.year, by: 30).first { let k = Sky(number: own.number, clock: $0); return k.season == s && k.weather == w && k.time == t && k.turning == 0 } ?? own.clock
        // A long absence moves the clock by less than its length
        for _ in 0..<2000 { let left = goal - r.sky!.clock; if left < 0.5 { break }; r.pass(to: now - min(left, 600)); r.pass(to: now, isAway: false) }
        return r
    }
    static func grown(_ n: Int) -> Realm {
        var r = realm(8), t = 1e7
        func rest() { for _ in 0..<12 { t += 28_000; r.pass(to: t) } }
        for _ in 0..<n {
            rest()
            while r.whyNotEnlarge == .stores { for k in [Kind.stoneyard, .cellar] { if let s = r.base.places(k).first { _ = try? r.build(k, at: s); rest() } } }
            try? r.enlarge(); rest()
        }
        let low = r.base.land.lowerBound, high = r.base.land.upperBound - 2
        for (i, v) in stride(from: low, through: high, by: 5).enumerated() { for s in [Spot(v, low), Spot(v, high), Spot(low, v), Spot(high, v)] { _ = try? r.build([.gunpost, .nest, .rockets, .thrower, .shock][i % 5], at: s); rest() } }
        return r
    }
    /// Keep level 5 with a Smithy that has just become better, so that there is something to raise.
    static func forge() -> Realm {
        var r = realm(5, isFull: false)
        if let b = r.base.buildings.first(where: { $0.kind == .smithy }) { try? r.raise(b.id); r.finishJobs() }
        return r
    }
    static func run(_ m: AppModel, seconds: Double) { for _ in 0..<Int(seconds * 30) { m.frame(1.0 / 30) } }
    /// Fights the raid on the screen like the automatic player.
    static func lead(_ m: AppModel, side: Int, seconds: Double, until isEnough: (Battle) -> Bool = { _ in false }) {
        guard let f = m.fight else { return }
        // Its first wave may come later, but the time begins only with the first troop
        if !f.isBegun, let p = Captain.spot(f.battle.setup.base, side) { m.order(Double(p.0) / 1000, Double(p.1) / 1000) }
        var c = Captain(.init(side: side, width: 5), army: f.battle.setup.army, on: f.battle)
        for _ in 0..<Int(seconds * 20) where !f.isDone {
            var probe = f.battle
            let n = probe.orders.count
            c.lead(&probe)
            for o in probe.orders.dropFirst(n) {
                switch o.what { case .land(let t): m.choose(.troop(t)); case .help(let h): m.choose(.help(h)); case .home, .power: break }
                m.order(Double(o.x) / 1000, Double(o.y) / 1000)
            }
            m.frame(1.0 / 20)
            if isEnough(f.battle) { return }
        }
    }
}

/// `NOVRIN_SNAPSHOT=<folder>` draws the window into files there and quits, without showing it. `NOVRIN_SCENE` is a list of scenes, each with `:dark` for the evening, `NOVRIN_SIZE` is `1200x740`.
@MainActor enum Snapshot {
    static func runIfAsked(_ app: AppDelegate) -> Bool {
        let e = ProcessInfo.processInfo.environment
        guard let path = e["NOVRIN_SNAPSHOT"] else { return false }
        Task {
            Controls.wake()
            let w = app.window!, m = app.model!
            hide(w, size: e["NOVRIN_SIZE"])
            m.start = { 20 }
            m.now = { 1_798_545_600 }
            // `NOVRIN_PATIENT=1`: as the real window draws, with pictures that come later
            let isPatient = e["NOVRIN_PATIENT"] != nil
            m.field.field.isPatient = isPatient; Thumbs.store.isPatient = isPatient
            for asked in (e["NOVRIN_SCENE"] ?? "start").split(separator: ",").map(String.init) {
                // `city@1` is the city with the view turned once
                let bits = asked.split(separator: "@").map(String.init), one = bits[0]
                defer { m.settings.turn = nil }
                if one.hasPrefix("lands") { lands(to: path, isNight: one.hasSuffix(":dark")); continue }
                if bits.count > 1, let n = Int(bits[1]), one.hasPrefix("blasts") || one.hasPrefix("shots") { m.turnView(n) }
                if one.hasPrefix("blasts") { await blasts(one, m, to: path); continue }
                if one == "powers" { powers(m, to: path); continue }
                if one.hasPrefix("shots") { await shots(one, m, to: path); continue }
                // Scenes and pictures are made on the main thread, which cannot watch itself
                let limit = DispatchWorkItem { print("\(one) is not done after five minutes"); exit(1) }
                DispatchQueue.global().asyncAfter(deadline: .now() + 300, execute: limit)
                defer { limit.cancel() }
                let page = m.page
                if !one.hasPrefix("saved") { set(one, m) }
                if bits.count > 1, let n = Int(bits[1]) { m.turnView(n) }
                // Everybody in the battle stands as the turn wants it
                if let f = m.fight { m.field.field.draw(f.battle, before: f.before, part: f.part) }
                // Another page takes a while to come
                if m.page != page { try? await Task.sleep(for: .seconds(3)) }
                try? await Task.sleep(for: .seconds(0.9))
                if await !isGrounded(m) { print("\(one) has no finished ground") }
                // Hidden windows pause a raid; these scenes show it without the card
                if one.hasPrefix("modern") || one.hasPrefix("guard") || one.hasPrefix("beasts"), m.fight?.isPaused == true { m.pause(); try? await Task.sleep(for: .seconds(0.1)) }
                for _ in 0..<100 where m.field.field.isCovered { try? await Task.sleep(for: .milliseconds(30)) }
                if isPatient { for _ in 0..<300 where !m.field.field.isFinished { try? await Task.sleep(for: .milliseconds(30)) }; try? await Task.sleep(for: .seconds(0.5)) }
                if m.field.field.isCovered { print("\(asked) is still covered by the old turn") }
                if one == "learnbeasts" { scroll(w.contentView, to: 0.5); try? await Task.sleep(for: .seconds(1)) }
                m.field.display()
                write(w, m, to: path + "/" + asked.replacingOccurrences(of: ":", with: "-") + ".png")
            }
            Demo.cleanUp()
            exit(0)
        }
        return true
    }
    /// Waits for the finished ground, at most a minute.
    static func isGrounded(_ m: AppModel) async -> Bool {
        let end = Date().addingTimeInterval(60)
        while !m.field.field.isGrounded, Date() < end { try? await Task.sleep(for: .milliseconds(20)) }
        return m.field.field.isGrounded
    }
    /// Every land without a village, and how long its ground takes to draw.
    private static func lands(to path: String, isNight: Bool) {
        for l in Land.allCases {
            let begun = clock(), times = (0..<5).map { _ in let t = Date(); _ = GroundArt.ground(l, scale: 1.25, isNight: isNight); return Date().timeIntervalSince(t) * 1000 }
            print(l.rawValue, String(format: "ground %.0f ms, middle of five, %.0f ms of processor", times.sorted()[2], Double(clock() - begun) / 5000))
            let image = Thumbs.village(Base(), l, isLight: !isNight, width: 1900).draw()
            try? NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "\(path)/land-\(l.rawValue)\(isNight ? "-dark" : "").png"))
        }
    }
    /// `shots`: a battle stopped while each kind of shot is in the air, to the right and to the left, seen from near. Only the field is drawn, so no time passes before the picture.
    private static func shots(_ scene: String, _ m: AppModel, to path: String) async {
        let all: [Battle.Shot.Kind] = [.arrow, .boulder, .lance, .stone, .bullet, .rocket, .shell, .spark, .storm, .flak, .missile, .bomb, .ray]
        // `shots=ray,bomb`: only these
        let only = scene.split(separator: "=").dropFirst().first.map { $0.split(separator: "+").map(String.init) }, kinds = all.filter { only?.contains("\($0)") ?? true }
        m.settings.light = scene.hasSuffix(":dark") ? .dark : .light
        for k in kinds { for isLeft in [false, true] {
            clear(m)
            m.set(Demo.modern())
            // Against the own village, which has every defence
            m.practise()
            guard let f = m.fight, await isGrounded(m) else { continue }
            func wanted(_ b: Battle) -> Battle.Shot? { b.shots.first { s in
                let d = m.turn.direction(s.toX - s.fromX, s.toY - s.fromY), way = d.0 - d.1, part = Double(b.step - s.start) / Double(max(1, s.end - s.start))
                return s.kind == k && (isLeft ? way < -700 : way > 700) && part > 0.25 && part < 0.8
            } }
            for side in [2, 10, 6, 14] where wanted(f.battle) == nil { Demo.lead(m, side: side, seconds: 25) { wanted($0) != nil } }
            guard let s = wanted(f.battle) else { print("no \(k) to the \(isLeft ? "left" : "right")"); continue }
            let v = m.field, part = Double(f.battle.step - s.start) / Double(max(1, s.end - s.start)), at = m.turn.screen((Double(s.fromX) + Double(s.toX - s.fromX) * part) / 1000, (Double(s.fromY) + Double(s.toY - s.fromY) * part) / 1000, 1)
            v.zoom(by: 2.2 / v.field.zoom)
            v.field.middle = CGPoint(x: at.x, y: at.y + (k == .boulder || k == .bomb ? sin(part * .pi) * 100 : 0))
            v.field.draw(f.battle, before: f.before, part: f.part)
            if let t = v.texture(from: v.field) { try? NSBitmapImageRep(cgImage: t.cgImage()).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "\(path)/shot-\(k)-\(isLeft ? "left" : "right").png")) }
        } }
    }
    /// `blasts`: a battle stopped some steps after each kind of effect began, seen from near.
    private static func blasts(_ scene: String, _ m: AppModel, to path: String) async {
        m.settings.light = scene.hasSuffix(":dark") ? .dark : .light
        typealias What = Blasts.What
        let wanted: [(String, [Int], (What) -> Bool)] = [("boulder", [2, 8, 16], { $0 == .blast(.boulder) }), ("shell", [2, 10], { $0 == .blast(.shell) }), ("rocket", [2, 10], { $0 == .blast(.rocket) }), ("storm", [2, 10], { $0 == .blast(.storm) }), ("lance", [2, 8], { $0 == .blast(.lance) }),
            ("muzzle", [1], { $0 == .muzzle }), ("bolt", [3], { $0 == .bolt }), ("store", [6, 14, 50], { if case .fall(let k) = $0 { k.isStore } else { false } }), ("calm", [2, 8], { $0 == .blast(.boulder) })]
        for (name, ages, isWanted) in wanted {
            clear(m)
            m.set(Demo.modern())
            // The own village has no rockets
            let armed = (1...12).map { Realm.Target.endless(number: 4711, strength: $0) }.first { m.realm.setup($0)?.base.count(.rockets) ?? 0 > 0 }
            if name == "rocket", let armed { m.scout(armed) } else { m.practise() }
            guard let f = m.fight, await isGrounded(m) else { continue }
            let v = m.field, old = v.field.isCalm
            v.field.isCalm = { name == "calm" }
            defer { v.field.isCalm = old }
            func found() -> Blasts.Effect? { v.field.blasts.effects.last { isWanted($0.what) && ($0.flashes || name == "store") } }
            for side in [2, 10, 6, 14] where found() == nil { Demo.lead(m, side: side, seconds: 40) { _ in found() != nil } }
            guard let e = found() else { print("no \(name)"); continue }
            let at = m.turn.screen(e.x, e.y, 1)
            v.zoom(by: 2 / v.field.zoom)
            for age in ages {
                while !f.isDone, Double(f.battle.step) < e.born + Double(age) { Demo.run(m, seconds: 1.0 / 30) }
                v.field.middle = at
                v.field.draw(f.battle, before: f.before, part: f.part)
                if let t = v.texture(from: v.field) { try? NSBitmapImageRep(cgImage: t.cgImage()).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "\(path)/blast-\(name)-\(age).png")) }
            }
        }
    }
    /// All twelve powers of heroes on a raid, each at its best moment, as pictures of the field alone.
    private static func powers(_ m: AppModel, to path: String) {
        for t in Troop.heroes {
            Demo.power(m, "\(t)", wait: [.mage, .paladin, .rogue, .smith].contains(t) ? 0.6 : 0.9)
            guard let f = m.fight else { continue }
            let v = m.field, b = f.battle
            if let c = v.field.blasts.casts.last ?? Powers.lasting(b, before: [], part: 0).first { let p = [.hunter, .rogue].contains(t) ? c.foes.first ?? c.at : c.at; v.field.middle = m.turn.screen(p.x, p.y, 1) }
            v.field.draw(b, before: f.before, part: f.part)
            if let t = v.texture(from: v.field) { try? NSBitmapImageRep(cgImage: t.cgImage()).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "\(path)/heropower=\(b.setup.heroes!.first!.troop).png")) }
        }
    }
    static func hide(_ w: NSWindow, size: String?) {
        w.setFrameAutosaveName("")
        let s = (size ?? "1200x740").split(separator: "x").compactMap { Double($0) }
        if s.count == 2 { w.setContentSize(NSSize(width: s[0], height: s[1])) }
        w.alphaValue = 0
        w.ignoresMouseEvents = true
        w.orderFrontRegardless()
    }
    private static func scroll(_ v: NSView?, to part: Double) {
        if let s = v as? NSScrollView, let d = s.documentView, d.frame.height > s.contentSize.height + 200 { s.contentView.scroll(to: NSPoint(x: 0, y: (d.frame.height - s.contentSize.height) * part)); s.reflectScrolledClipView(s.contentView) }
        v?.subviews.forEach { scroll($0, to: part) }
    }
    /// `beasts` by day, `beastsnight`, `beastswarn` before the attack, `beastsreport` after it.
    private static func beasts(_ scene: String, _ m: AppModel) {
        let bits = scene.split(separator: "=").map(String.init), isNight = bits[0] == "beastsnight"
        let kind = bits.count > 1 ? Troop(rawValue: bits[1]) ?? .wolf : isNight ? .bat : .troll, season = kind == .wyrm ? 3 : kind == .dragon ? 1 : 2
        if isNight { m.settings.light = .dark }
        m.set(bits[0] == "beastshide" ? Demo.pens() : Demo.realm(8, army: 1))
        let start = (0..<4000 as Range<UInt64>).first { var d = Dice($0); return Beasts.come(keep: 8, season: season, isNight: isNight, &d).packs.contains { $0.troop == kind } }
        guard let start else { print("no \(kind) comes \(isNight ? "at night" : "by day")"); return }
        m.call(Realm.Prowl(m.realm, start, season: season, isNight: isNight))
        guard bits[0] != "beastswarn" else { return }
        m.letBeastsCome()
        guard bits[0] != "beastsreport" else { m.callHome(); return }
        if bits[0] == "beastshide" { m.callHome(); m.close(); return }
        // Until the first of them lie there and others still fight
        for _ in 0..<60 { guard let b = m.fight?.battle, !b.isOver, b.fighters.count > 1 ? b.fighters.count(where: { !$0.isUp }) < 3 : b.fighters[0].health * 10 > b.fighters[0].most * 7 else { break }; Demo.run(m, seconds: 0.5) }
        guard let b = m.fight?.battle, let f = b.fighters.first(where: { $0.troop == kind && $0.isUp }) ?? b.fighters.first(where: \.isUp) else { return }
        m.field.zoom(by: 2.4); m.field.look(at: Double(f.x) / 1000, Double(f.y) / 1000)
    }
    private static func clear(_ m: AppModel) {
        while m.plan != nil { m.endPlan(uses: false, isSure: true) }
        if let f = m.fight { if m.isRaidOn { if f.isPaused { m.pause() }; m.page = f.page; m.callHome(isSure: true) }; m.close() }
        m.panel = nil; m.hidesWelcome = true; m.page = .village; m.letGo(); m.letGo(); m.closeNotice()
        m.sendRaidersAway(); m.closeNotice()
        // What a scene before looked at is forgotten, or each would begin where the last one ended
        m.field.fit()
    }
    private static func set(_ text: String, _ m: AppModel) {
        let parts = text.split(separator: ":").map(String.init)
        m.settings.light = parts.contains("dark") ? .dark : .light
        if parts[0] != "start", parts[0] != "damaged" { clear(m) }
        switch parts[0] {
        case "start", "damaged": break
        case "new": m.set(Realm())
        case "morning", "noon", "evening", "night", "dusk": m.settings.light = .cycle; m.set(Demo.city(at: DayTime(rawValue: parts[0]) ?? .noon, parts[0] == "dusk" ? 329.9 : 180, now: m.now()))
        case "spring", "summer", "autumn", "winter", "winternight", "snowfall", "rain", "storm", "mist":
            m.settings.light = .cycle
            let (s, w): (Season, Weather) = switch parts[0] { case "spring": (.spring, .clear); case "rain": (.spring, .rain); case "summer": (.summer, .clear); case "storm": (.summer, .storm); case "autumn": (.autumn, .clear); case "mist": (.autumn, .mist); case "snowfall": (.winter, .snow); default: (.winter, .clear) }
            m.set(Demo.city(in: s, w, at: parts[0] == "winternight" ? .night : .noon, now: m.now()))
            if parts.contains("near") { m.field.zoom(by: 2) }
            // What falls is only there while the village lives
            m.isWatched = true; m.refresh()
        case "village2": m.set(Demo.realm(2))
        case "village4": m.set(Demo.realm(4, army: 0)); m.pick(.building(1))
        case "village8": m.set(Demo.realm(8, army: 1)); m.pick(.building(m.realm.base.buildings.first { $0.kind == .thrower }!.id))
        case "work": m.set(Demo.realm(3)); for b in m.realm.base.buildings.suffix(2) { m.raise(b.id) }; m.raise(1)
        case "buildfood", "buildland": m.set(Demo.realm(5)); m.panel = .build; m.openTab(parts[0] == "buildfood" ? 3 : 7)
        case "build": m.set(Demo.realm(2, isFull: false)); m.panel = .build
        // `beasts=bear`: an attack with this kind in it
        case let s where s.hasPrefix("beasts"): beasts(s, m)
        case "build5": m.set(Demo.realm(5, isFull: false)); m.panel = .build; for _ in 0..<7 { _ = m.field.onKey?(.arrow(1, 0)) }
        case "build8": m.set(Demo.realm(8, isFull: false)); m.panel = .build
        case "grown1", "grown2", "grown4": m.set(Demo.grown(Int(parts[0].dropFirst(5))!))
        case "life", "trade", "country", "strip", "pickedfarm":
            var r = Demo.grown(4)
            for n in 1...5 { r = won(r, n) }
            r.paint { b in
                b.walls = []
                var id = 60
                for k in [Kind.house, .house, .house, .house, .well, .park, .farm, .mill, .bakery, .orchard, .henhouse, .cowshed, .woodcutter, .claypit, .brickworks, .ironmine, .coalmine, .foundry, .toolsmith, .market, .school, .hospital, .townhall, .turbine, .solar, .depot, .airfield, .warehouse] { if let s = b.places(k).first { b.buildings.append(Building(id: id, k, 4, at: s)); id += 1 } }
            }
            var t = m.now(); r.pass(to: t); t += 28_000; r.pass(to: t)
            try? r.toggle(.craft); try? r.toggle(.marketDays)
            r.grant(coins: 20_000, stone: 60_000, honey: 60_000)
            for s in [Site.woodham, .saltmere, .irondale] { try? r.found(s) }
            try? r.join(.woodham, .air); try? r.join(.saltmere, .air); try? r.raise(.woodham)
            if let a = r.base.buildings.first(where: { $0.kind == .airfield }) { _ = try? r.send(from: a.id, to: 2, .wood, for: nil); _ = try? r.send(from: a.id, to: 3, .tools, for: .eggs); r.pass(to: t + 20) }
            m.set(r)
            switch parts[0] { case "life": m.panel = .life; case "trade": m.page = .trade; case "country": m.site = .woodham; m.page = .country; case "pickedfarm": m.pick(.building(r.base.buildings.first { $0.kind == .foundry }!.id)); default: break }
        case "river", "town":
            var r = Demo.grown(2)
            r.paint { b in
                func put(_ g: Ground, _ s: Spot) { if b.isLand(s), !b.walls.contains(s), b.building(at: s) == nil { b.ground[s] = g } }
                let l = b.land
                for x in l { let y = 27 + Int((sin(Double(x) * 0.45) * 1.6).rounded()); for d in 0..<3 { put(.water, Spot(x, y + d)) } }
                for y in 4...7 { for x in 4...8 where hypot(Double(x) - 6, (Double(y) - 5.5) * 1.2) < 2.4 { put(.water, Spot(x, y)) } }
                for y in l where b.ground[Spot(1, y)] == nil { put(.road, Spot(1, y)) }
                for x in 1...24 { put(.road, Spot(x, 24)) }
                for y in 18...24 { put(.road, Spot(24, y)) }
                for x in l { put(.rail, Spot(x, 0)) }
                for y in 0...8 { put(.rail, Spot(30, y)) }
            }
            m.set(r)
            if parts[0] == "town" { m.field.zoom(by: 2.2); m.field.look(at: 6, 24) }
        case "city", "citynear", "citybridge", "cityfence", "citywest", "cityeast":
            m.set(Demo.city())
            let at: (Double, Double, Double) = switch parts[0] { case "citynear": (1.8, 4, 32); case "citybridge": (2.6, 14, 34); case "cityfence": (3, 16, 9); case "citywest": (1.8, -4, 10); case "cityeast": (1.8, 34, 20); default: (0.9, 16, 16) }
            m.field.zoom(by: at.0); if at.0 > 1 { m.field.look(at: at.1, at.2) }
            if parts[0] != "cityfence" {
                // Everything on its way, as if all routes were open
                let f = m.field.field, b = m.realm.base
                f.isAlive = true
                f.crowd.show(b, people: 200, busy: Set(b.buildings.filter { $0.kind.way != nil }.map(\.id)), isNew: false)
                for _ in 0..<270 { f.crowd.move(1 / 30) }
            }
        case "far": m.set(Demo.realm(6)); m.field.zoom(by: 0.01)
        case "farmost": m.set(Demo.grown(4)); m.field.zoom(by: 0.01)
        case "grand": m.set(Demo.grand())
        case "grandfar": m.set(Demo.grand()); m.field.zoom(by: 0.01)
        case "grandraid": m.set(Demo.grand()); m.meetRaiders(); Demo.run(m, seconds: 12)
        case "corner": m.set(Demo.realm(6)); m.field.zoom(by: 1.6); m.field.look(at: 29, 3)
        case "hire": m.set(Demo.realm(5)); m.askHire()
        case "several": m.set(Demo.realm(6)); m.placesMany = true; m.choose(.gunpost)
        case "grownplan": m.set(Demo.grown(4)); m.startPlan()
        case "grownraid": m.set(Demo.grown(4)); m.meetRaiders(); Demo.run(m, seconds: 12)
        case "sell": m.set(Demo.realm(6)); let b = m.realm.base.buildings.last { $0.kind == .gunpost }!; m.pick(.building(b.id)); m.askSell(b.id)
        case "land": m.set(Demo.realm(6)); m.askLand()
        case "noland": m.set(Demo.realm(1)); m.askLand()
        case "buildmore": m.set(Demo.realm(6)); m.panel = .build; for _ in 0..<4 { _ = m.field.onKey?(.arrow(1, 0)) }
        case "army": m.set(Demo.realm(4, army: 0)); m.panel = .army
        case "army2": m.set(Demo.realm(2, army: 0)); m.panel = .army; for _ in 0..<10 { _ = m.field.onKey?(.arrow(1, 0)) }
        case "army8": m.set(Demo.realm(8, army: 1)); m.panel = .army; _ = m.field.onKey?(.arrow(1, 0))
        case "smithy8": m.set(Demo.realm(8)); m.panel = .smithy
        case "heroraid":
            Demo.heroes(m); m.scout(.village(16)); Demo.lead(m, side: 2, seconds: 2)
            if let f = m.fight, let p = Captain.spot(f.battle.setup.base, 2) {
                for t in [Troop.knight, .mage] where f.status.heroes[t] == .waiting { m.choose(.hero(t)); m.order(Double(p.0) / 1000, Double(p.1) / 1000) }
                Demo.run(m, seconds: 7)
                if f.status.heroes[.knight] != .waiting { m.choose(.hero(.knight)) }
                Demo.run(m, seconds: 1); m.closeNotice()
            }
        case let s where s.hasPrefix("heropower="): Demo.power(m, String(s.dropFirst(10)))
        case "heroparty": Demo.heroes(m); m.page = .raids
        case "herohome":
            // The raid is over before ten seconds
            Demo.heroes(m); m.meetRaiders(); Demo.run(m, seconds: 6); m.closeNotice()
        case "guildhall":
            m.set(Demo.guild(5)); for t in [Troop.knight, .mage, .hunter, .tamer, .witch] { m.teach(t) }; m.teach(.knight); m.teach(.mage); m.closeNotice()
            m.panel = .guild; _ = m.field.onKey?(.arrow(1, 0))
        case "smithy": m.set(Demo.realm(5, isFull: false)); m.panel = .smithy
        case "army9": m.set(Demo.modern()); m.panel = .army
        case "smithy9": m.set(Demo.modern()); m.panel = .smithy
        case "smithywork": m.set(Demo.forge()); m.raise(.magpie); m.panel = .smithy; _ = m.field.onKey?(.arrow(1, 0))
        case "bar15": m.set(Demo.modern()); m.scout(.village(16)); Demo.run(m, seconds: 1); _ = m.field.onKey?(.number(3))
        case "roads", "roadsplan", "roadscard", "roadselder", "roadsdone", "roadsnear", "roadsevening":
            var r = Demo.grown(4)
            // A gate to the south
            r.paint { b in let low = b.walls.map(\.y).max() ?? 0; for s in b.walls where s.y == low && (15...16).contains(s.x) { b.walls.remove(s) }
                // A hundred buildings, with a square between them
                let kinds: [Kind] = [.house, .farm, .house, .bakery, .house, .mill, .market]
                for n in 0..<(100 - b.buildings.count) {
                    let k = kinds[n % kinds.count]
                    if let s = b.places(k).first(where: { s in s.x % 2 == 0 && !b.buildings.contains { $0.at.x <= s.x + k.size && $0.at.y <= s.y + k.size && $0.at.x + $0.kind.size >= s.x && $0.at.y + $0.kind.size >= s.y } && abs(s.x - 16) < 17 && abs(s.y - 16) < 17 }) { b.buildings.append(Building(id: 500 + n, k, 3, at: s)) }
                }
            }
            r.grant(coins: 0, stone: 20_000, honey: 0)
            r.pass(to: m.now() - 28_000); r.pass(to: m.now())
            m.set(r); m.refresh(); m.field.zoom(by: 0.9)
            switch parts[0] {
            case "roadsplan": m.take(.roads)
            case "roadscard": m.showRoads()
            case "roadselder", "roads": break
            default:
                m.take(.roads); m.layRoads(); m.closeNotice(); m.settings.hasHeardOfRoads = true
                if parts[0] == "roadsevening" { m.settings.light = .dark }
                m.field.field.isAlive = true
                for _ in 0..<240 { m.field.field.crowd.move(1 / 30) }
                print("on the way: \(m.field.field.crowd.traffic.map { "\($0.vehicle) \($0.nodes[0].isHidden ? "away" : "seen")" })")
                if parts[0] == "roadsnear" { 
                    // Where the first cart is
                    let o = Iso.point(0, 0), a = Iso.point(1, 0), b = Iso.point(0, 1), n = m.field.field.crowd.traffic.first { !$0.nodes[0].isHidden && $0.nodes[0].alpha > 0.9 }?.nodes[0]
                    if let n {
                        let p = CGPoint(x: n.position.x - o.x, y: n.position.y - o.y), u = CGPoint(x: a.x - o.x, y: a.y - o.y), v = CGPoint(x: b.x - o.x, y: b.y - o.y), det = u.x * v.y - u.y * v.x
                        m.field.zoom(by: 3); m.field.look(at: (p.x * v.y - p.y * v.x) / det, (u.x * p.y - u.y * p.x) / det)
                    }
                }
            }
            print("\(r.base.buildings.count) buildings, \(r.base.walls.count) walls, missed \(r.base.plannedRoads.missed.count), out \(r.base.plannedRoads.leadsOut)")
        case "placing": m.set(Realm()); m.choose(.nest)
        case "wall": m.set(Demo.realm(4)); m.pick(.wall(m.realm.base.walls.min()!))
        case "plan": m.set(Demo.realm(5)); m.startPlan(); m.planTakeAllWalls(); m.planUndo(); m.planWalls(false)
        case "guard", "guarddark": m.settings.light = text.hasSuffix("dark") ? .dark : .light; m.set(Demo.guarded()); m.meetRaiders(); Demo.meet(m)
        case "defence", "defencedark": m.settings.light = text.hasSuffix("dark") ? .dark : .light; m.set(Demo.guarded()); m.panel = .build; m.openTab(AppModel.buildGroups.firstIndex { $0.name == KeepCore.Group.defence.name }!)
        case "raiders": m.set(Demo.realm(3)); m.callRaiders()
        case "raids": var r = Demo.realm(4, army: 0); for n in 1...9 { r = won(r, n) }; m.set(r); m.page = .raids
        case "endless": m.set(Demo.realm(6, army: 1)); m.page = .raids; m.target = .endless(number: 4711, strength: 6)
        case "scout": m.set(Demo.realm(8, army: 0)); m.scout(.village(16))
        case "raid", "raid30", "fells", "cliffs", "moor", "vale", "shore":
            let n = ["raid": 16, "raid30": 30, "fells": 28, "cliffs": 20, "moor": 13, "vale": 8, "shore": 6][parts[0]]!
            m.set(Demo.realm(min(8, Campaign.villages[n - 1].level + 1), army: parts[0] == "raid" ? 1 : 0)); m.scout(.village(n)); Demo.lead(m, side: 2, seconds: parts[0] == "raid30" ? 22 : 14)
        // A robot army with gunners, early and late in the fight
        case "modern", "modern2": m.set(Demo.modern()); m.scout(.village(16)); Demo.lead(m, side: 2, seconds: parts[0] == "modern" ? 9 : 15)
        // Troops come from all four sides of the own village, seen from near; `clashwest` and others are the sides
        case "clash", "clashwest", "clasheast", "clashnorth", "clashsouth":
            m.set(Demo.modern()); m.practise()
            if let f = m.fight {
                for side in [0, 4, 8, 12] { if let p = Captain.spot(f.battle.setup.base, side) { for t in Troop.allCases { for _ in 0..<2 where f.battle.left[t] > 0 { m.choose(.troop(t)); m.order(Double(p.0) / 1000, Double(p.1) / 1000) } } } }
                Demo.run(m, seconds: 4)
                let at = ["clashnorth": 0, "clasheast": 4, "clashsouth": 8, "clashwest": 12][parts[0]].flatMap { Captain.spot(f.battle.setup.base, $0) }.map { (Double($0.0) / 1000, Double($0.1) / 1000) } ?? (16, 16)
                m.field.zoom(by: parts[0] == "clash" ? 1.3 : 2.4); m.field.look(at: at.0 + (16 - at.0) * 0.2, at.1 + (16 - at.1) * 0.2)
            }
        case "paused": m.set(Demo.realm(5, army: 6)); m.scout(.village(12)); Demo.lead(m, side: 6, seconds: 10); m.pause()
        case "won": m.set(Demo.realm(8, army: 1)); m.scout(.village(10)); Demo.lead(m, side: 4, seconds: 160)
        case "lost": m.set(Demo.realm(3, army: 0)); m.scout(.village(16)); Demo.lead(m, side: 4, seconds: 160)
        case "home": m.set(Demo.realm(6)); m.meetRaiders(); Demo.run(m, seconds: 12)
        case "battles": m.set(Demo.realm(8, army: 1)); for n in [3, 12, 22] { m.scout(.village(n)); Demo.lead(m, side: 4, seconds: 160); m.close(); m.trainAgain() }; m.page = .village; m.meetRaiders(); m.callHome(); m.close(); m.page = .battles
        case "replay": if let e = m.chronicle.entries.last { m.watch(e); Demo.run(m, seconds: 14) }
        case "nobattles": m.set(Chronicle()); m.page = .battles
        // One gift collected, one ready, one still to earn
        case "tale", "talebook":
            var r = Demo.guild(8)
            func come() { while r.tales?.waiting == nil { r.wander(60) } }
            if parts[0] == "talebook" { for n in 0..<9 { come(); if let w = r.tales?.waiting, let k = w.tale.ways.indices.first(where: { k in if case .bout? = w.tale.ways[k].extra { false } else { r.whyNotChoose((k + n) % w.tale.ways.count) == nil } }) { _ = try? r.choose((k + n) % w.tale.ways.count) } } }
            come(); m.set(r); m.panel = parts[0] == "tale" ? .tale : .talebook
        case "beastyard", "beastyardask": m.set(Demo.yard()); m.panel = .yard; _ = m.field.onKey?(.arrow(1, 0)); _ = m.field.onKey?(.arrow(1, 0)); if parts[0] == "beastyardask" { m.askLetGo(1) }
        case "keepsakes", "keepsakesclose": m.set(Demo.keepsakes()); if parts[0] == "keepsakesclose" { m.field.zoom(by: 2.2); m.field.look(at: 16, 33) }
        case "traveller": var r = Demo.guild(8); while r.tales?.waiting == nil { r.wander(60) }; m.set(r)
        case "feast":
            var r = Demo.city(in: .autumn, .clear, now: m.now()); r.syncFestival(at: m.now()); r.syncFeast(); r.grant(coins: 0, stone: 90_000, honey: 90_000)
            r.bring(toFeast: 0); r.claimFeast(0); r.bring(toFeast: 1); m.set(r); m.page = .festivals
        case "festival": var r = Demo.realm(4, army: 0); r.syncFestival(at: m.now()); for n in 1...3 { r = won(r, n) }; r.claimFestival(1); m.set(r); m.page = .festivals
        case "learn", "learnbeasts": m.page = .learn
        case "lesson1", "lesson3": m.startLesson(parts[0] == "lesson1" ? 1 : 3)
        case "settings": m.page = .settings
        case "calling": m.set(Demo.realm(5, army: 0)); m.scout(.village(9)); Demo.lead(m, side: 6, seconds: 6); m.callHome()
        default: print("unknown scene \(parts[0])")
        }
    }
    /// As if this village had been won.
    private static func won(_ r: Realm, _ n: Int) -> Realm {
        var r = r
        guard let s = r.setup(.village(n)) else { return r }
        for side in 0..<16 { let b = Captain.fight(s, .init(side: side, width: 4)); if b.outcome.stars > (n % 3 == 0 ? 2 : 0), r.begin(.village(n), b) { _ = r.settle(b); r.trainAgain(); break } }
        return r
    }
    /// Pictures of the window do not hold what the graphics card draws, so the field is laid over it.
    static func picture(_ window: NSWindow, _ m: AppModel) -> NSBitmapImageRep? {
        guard let view = window.contentView else { return nil }
        var cover: NSImageView?
        let f = m.field
        if f.window === window, let t = f.texture(from: f.field) {
            let i = NSImageView(frame: f.bounds)
            i.image = NSImage(cgImage: t.cgImage(), size: f.bounds.size); i.imageScaling = .scaleAxesIndependently
            f.addSubview(i); cover = i
        }
        defer { cover?.removeFromSuperview() }
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return nil }
        view.cacheDisplay(in: view.bounds, to: rep)
        return rep
    }
    static func write(_ window: NSWindow, _ m: AppModel, to path: String) { try? picture(window, m)?.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path)) }
}

/// `NOVRIN_MEASURE=<seconds>` with `NOVRIN_DEMO=1`: how much of one processor core the app needs. `NOVRIN_SCENE` is `rest`, `battle` or `stalls`.
@MainActor enum Measure {
    static func used() -> Double { var u = rusage(); getrusage(RUSAGE_SELF, &u); return Double(u.ru_utime.tv_sec + u.ru_stime.tv_sec) + Double(u.ru_utime.tv_usec + u.ru_stime.tv_usec) / 1e6 }
    /// `turn`: how long a turn of the largest city takes to come, and the longest time in which the main thread did nothing else.
    private static func turn(_ m: AppModel) async {
        m.field.field.isPatient = true
        m.set(Demo.city())
        m.field.zoom(by: 1.8)
        try? await Task.sleep(for: .seconds(4))
        var last = CACurrentMediaTime(), longest = 0.0
        let t = Timer(timeInterval: 0.001, repeats: true) { _ in MainActor.assumeIsolated { let now = CACurrentMediaTime(); longest = max(longest, now - last); last = now } }
        RunLoop.main.add(t, forMode: .common)
        try? await Task.sleep(for: .seconds(2))
        print(String(format: "at rest: longest block %.1f ms", longest * 1000))
        for n in 1...5 {
            last = CACurrentMediaTime(); longest = 0
            let began = last, here = m.field.field.drawn.here
            m.turnView(1)
            let asked = CACurrentMediaTime() - began
            while m.field.field.look.turn != m.turn, CACurrentMediaTime() - began < 20 { try? await Task.sleep(for: .milliseconds(1)) }
            let came = CACurrentMediaTime() - began
            try? await Task.sleep(for: .seconds(1.5))
            print(String(format: "turn %d: asked for in %.1f ms, seen after %.0f ms, longest block %.1f ms, %d pictures on the main thread", n, asked * 1000, came * 1000, longest * 1000, m.field.field.drawn.here - here))
        }
        t.invalidate()
    }
    /// `light`: what a frame needs at noon and while the evening comes, in a city of over a hundred buildings.
    private static func light(_ m: AppModel, seconds: Double) async {
        m.field.field.isPatient = true
        m.settings.light = .cycle
        let start = m.now(), began = CACurrentMediaTime()
        var from = began, quick = 0.0
        m.now = { start }
        m.set(Demo.city(at: ProcessInfo.processInfo.environment["NOVRIN_FROM"] == "evening" ? .evening : .noon, 300, now: start))
        print("\(m.realm.base.buildings.count) buildings")
        try? await Task.sleep(for: .seconds(5))
        func own() -> Double { Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)) / 1e9 }
        // The pictures change in the middle of `dusk`
        for (name, way) in [("noon", 0.0), ("first half of dusk", 29), ("the pictures change", 2), ("second half of dusk", 29), ("evening", 0), ("noon again", 0)] {
            if name == "noon again" { m.settings.light = .light; for _ in 0..<400 where !m.field.field.isFinished { try? await Task.sleep(for: .milliseconds(50)) } }
            // What was gone through stays gone through
            let gone = m.now() - start
            from = CACurrentMediaTime(); quick = way / seconds
            m.now = { start + gone + (CACurrentMediaTime() - from) * quick }
            var gaps: [Double] = [], last = from, work = 0.0
            m.field.field.onFrame = { t in let a = CACurrentMediaTime(); m.frame(t); work += CACurrentMediaTime() - a; gaps.append(a - last); last = a; m.field.wake() }
            m.field.wake()
            let before = used(), mine = own(), pictures = m.field.field.drawn
            for _ in 0..<Int(seconds) { m.tick(); try? await Task.sleep(for: .seconds(1)) }
            let n = Double(max(1, gaps.count)), cost = (used() - before) / n * 1000, main = (own() - mine) / n * 1000
            guard !gaps.isEmpty else { print(name, "no frames"); continue }
            gaps.sort()
            print(String(format: "%@: %d frames, %.2f ms of processor a frame, %.2f of them on the main thread, own work %.3f ms, middle gap %.1f ms, 99th %.1f ms, longest %.1f ms, %d pictures beside and %d on the main thread, %@", name, gaps.count, cost, main, work / n * 1000, gaps[gaps.count / 2] * 1000, gaps[gaps.count * 99 / 100] * 1000, gaps.last! * 1000, m.field.field.drawn.beside - pictures.beside, m.field.field.drawn.here - pictures.here, m.field.field.isFinished ? "all there" : "some to come"))
        }
    }
    /// `snow`: what a frame needs in the same city in a clear summer and in falling snow.
    private static func snow(_ m: AppModel, seconds: Double) async {
        m.field.field.isPatient = true; m.settings.light = .cycle
        for (name, s, w) in [("summer", Season.summer, Weather.clear), ("snowfall", .winter, .snow), ("storm", .summer, .storm), ("summer again", .summer, .clear)] {
            let start = m.now()
            m.now = { start }
            m.set(Demo.city(in: s, w, now: start))
            for _ in 0..<400 where !(m.field.field.isFinished && m.field.field.isGrounded) { try? await Task.sleep(for: .milliseconds(50)) }
            m.isWatched = true; m.refresh()
            try? await Task.sleep(for: .seconds(3))
            var gaps: [Double] = [], last = CACurrentMediaTime()
            m.field.field.onFrame = { t in let a = CACurrentMediaTime(); m.frame(t); gaps.append(a - last); last = a; m.field.wake() }
            m.field.wake()
            let before = used()
            try? await Task.sleep(for: .seconds(seconds))
            let n = Double(max(1, gaps.count)); gaps.sort()
            if !m.field.isAlive { print("\(name): not valid, the village was at rest") }
            print(String(format: "%@ (%@, %@): %d buildings, %d emitters, %.1f frames a second, %.2f ms of processor a frame, middle gap %.1f ms, 99th %.1f ms", name, m.sky.season.rawValue, m.sky.weather.rawValue, m.realm.base.buildings.count, m.field.field.weather.emitters, n / seconds, (used() - before) / n * 1000, gaps.isEmpty ? 0 : gaps[gaps.count / 2] * 1000, gaps.isEmpty ? 0 : gaps[gaps.count * 99 / 100] * 1000))
        }
    }
    static func runIfAsked(_ app: AppDelegate) -> Bool {
        let e = ProcessInfo.processInfo.environment
        guard Demo.root != nil, let seconds = e["NOVRIN_MEASURE"].flatMap(Double.init) else { return false }
        Task {
            let w = app.window!, m = app.model!, scene = e["NOVRIN_SCENE"] ?? "rest"
            Snapshot.hide(w, size: e["NOVRIN_SIZE"] ?? "1500x900")
            m.hidesWelcome = true
            if scene == "stalls" { m.isWatched = true; await Stalls.play(m, seconds: seconds); Demo.cleanUp(); exit(0) }
            if scene == "largest" || scene == "largest4" { await Stalls.largest(m, scene == "largest" ? Demo.grand() : Demo.grown(4), seconds: seconds); Demo.cleanUp(); exit(0) }
            m.set(Demo.realm(8, army: 3))
            m.isWatched = true
            if scene == "light" { await light(m, seconds: seconds); Demo.cleanUp(); exit(0) }
            if scene == "snow" { await snow(m, seconds: seconds); Demo.cleanUp(); exit(0) }
            if scene == "turn" { await turn(m); Demo.cleanUp(); exit(0) }
            if scene == "battle" { m.scout(.village(24)) }
            try? await Task.sleep(for: .seconds(3))
            if scene == "battle" {
                for side in 0..<8 { if let p = Captain.spot(m.fight!.battle.setup.base, side * 2) { for t in Troop.allCases { for _ in 0..<4 where m.fight!.battle.left[t] > 0 { m.choose(.troop(t)); m.order(Double(p.0) / 1000, Double(p.1) / 1000) } } } }
            }
            var frames = 0, work = 0.0, slowest = 0.0, gaps: [Double] = [], last = CACurrentMediaTime()
            m.field.field.onFrame = { t in
                let a = CACurrentMediaTime(); m.frame(t); let b = CACurrentMediaTime(); frames += 1; work += b - a; slowest = max(slowest, b - a); gaps.append(a - last); last = a
            }
            let before = used(), began = CACurrentMediaTime(), step = m.fight?.battle.step ?? 0
            try? await Task.sleep(for: .seconds(seconds))
            let long = CACurrentMediaTime() - began
            gaps.sort()
            print(String(format: "%@: %.2f %% of one core over %.0f s, %d frames, own work %.2f ms a frame, slowest %.1f ms, middle gap %.1f ms, 99th %.1f ms", scene, (used() - before) / long * 100, long, frames, frames > 0 ? work / Double(frames) * 1000 : 0, slowest * 1000, gaps.isEmpty ? 0 : gaps[gaps.count / 2] * 1000, gaps.isEmpty ? 0 : gaps[gaps.count * 99 / 100] * 1000), "steps", (m.fight?.battle.step ?? 0) - step, "troops", m.fight?.status.onField ?? 0)
            Demo.cleanUp()
            exit(0)
        }
        return true
    }
}
#endif
