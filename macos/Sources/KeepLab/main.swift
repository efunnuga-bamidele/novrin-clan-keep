import Foundation
import KeepCore

// Measures battles while the numbers are being chosen. At most two at a time: other work shares the Mac.
let words = CommandLine.arguments.dropFirst().map { $0 }
func both<T: Sendable, R: Sendable>(_ list: [T], _ work: @escaping @Sendable (T) -> R) async -> [R] {
    await withTaskGroup(of: (Int, R).self) { g in
        var out: [(Int, R)] = [], next = 0
        func add(_ g: inout TaskGroup<(Int, R)>) { if next < list.count { let n = next, t = list[n]; next += 1; g.addTask { (n, work(t)) } } }
        add(&g); add(&g)
        while let r = await g.next() { out.append(r); add(&g) }
        return out.sorted { $0.0 < $1.0 }.map(\.1)
    }
}
let plans = Captain.plans
@Sendable func report(_ v: Village) -> String {
    let f = Force(keep: v.level)
    var stars = [0, 0, 0, 0], byMix = Array(repeating: 0, count: Force.mixes.count), share = 0
    for (m, p) in plans { let b = Captain.fight(Campaign.setup(v, f, mix: m), p); stars[b.outcome.stars] += 1; share += b.outcome.share; if b.outcome.isWin { byMix[m] += 1 } }
    let d = Captain.drops(v, f)
    return "\(v.id)\tL\(v.level) arms \(v.base.keepLevel)\twins \(plans.count - stars[0])/\(plans.count) stars \(stars) share \(share / plans.count) mix \(byMix)\tneed \(Captain.need(v.base)) drop \(d.wins.count)/\(d.tried) \(d.wins.prefix(12).joined(separator: " "))"
}
setvbuf(stdout, nil, _IOLBF, 0)
let picked = Set(words.dropFirst().compactMap { Int($0) })
let villages = Campaign.villages.filter { picked.isEmpty || picked.contains($0.id) }

switch words.first {
case "show":
    for v in villages { print("\n\(v.id) \(v.name)  level \(v.level) sound \(v.base.isSound) walls \(v.base.walls.count)\n\(v.base.text)") }
case "speed":
    let c = ContinuousClock()
    for v in villages { let t = c.measure { _ = Captain.fight(Campaign.setup(v, Force(keep: v.level), mix: 0), .init(side: 3, width: 4)) }; print(v.id, t) }
case "crowd":
    // The largest army there can be, against the last village
    let c = ContinuousClock()
    for army in [Army([.spear: 120, .slinger: 120, .gunner: 80, .magpie: 40, .owl: 20, .drone: 20]), Army([.copter: 80, .jet: 80, .medic: 80, .engineer: 120, .spear: 40])] {
        let s = Setup(base: Campaign.villages[29].base, army: army, ranks: Force(keep: 8).ranks, helpLevel: 1, might: 400)
        for _ in 0..<5 { var n = 0; let t = c.measure { n = Captain.fight(s, .init(side: 3, width: 6)).step }; print(army.count, "troops", n, "steps", t / n, "a step") }
    }
case "win": for r in await both(villages, { report($0) }) { print(r) }
case "drops":
    // Wins by mix, and which mixes win in one heap; much faster than "win"
    for r in await both(villages, { (v: Village) -> String in
        let f = Force(keep: v.level), d = Captain.drops(v, f)
        let won = plans.filter { m, p in Captain.fight(Campaign.setup(v, f, mix: m), p).outcome.isWin }.map(\.mix)
        let heaps = Dictionary(grouping: d.wins) { $0.split(separator: ".")[0] }.mapValues(\.count).sorted { Int($0.key)! < Int($1.key)! }.map { "\($0.key):\($0.value)" }
        return "\(v.id)\t\(won.count)/\(plans.count) \(Force.mixes.indices.map { m in won.count { $0 == m } }) heaps \(heaps.joined(separator: " "))"
    }) { print(r) }
case "tune":
    // Each village with weaker and stronger defences
    let all = villages.flatMap { v in stride(from: v.level, through: min(8, v.level + (v.id < 15 ? 3 : 2)), by: 1).map { Campaign.village(v.id - 1, arms: $0) } }
    for r in await both(all, { report($0) }) { print(r) }
case "need": for r in await both(villages, { (v: Village) -> String in "\(v.id)\tL\(v.level)\t\(Captain.need(v.base))\t\(v.name)" }) { print(r) }
case "endless":
    let all = (1...Rules.top).flatMap { s in (1...24).map { (s, $0 * 37) } }
    let r = await both(all, { (s, n) -> (Int, Int, Int) in
        let b = Endless.base(n, strength: s), f = Force(keep: s)
        let wins = plans.count { m, p in Captain.fight(Setup(base: b, army: f.army(m), ranks: f.ranks, helpLevel: f.helpLevel), p).outcome.isWin }
        return (s, wins, b.buildings.count)
    })
    for s in 1...Rules.top { let one = r.filter { $0.0 == s }; print("strength \(s): wins of \(plans.count)", one.map(\.1).sorted(), "buildings", one.map(\.2).min()!, one.map(\.2).max()!) }
    print(Endless.base(37, strength: 4).text); print(); print(Endless.base(74, strength: 8).text)
case "world":
    // Endless villages as they are, and with one of each new defence and four mines as near to the Keep as there is room
    @Sendable func more(_ b: Base, _ level: Int, _ kinds: [Kind]) -> Base {
        var b = b, id = 1000
        let k = b.buildings[0].at
        for kind in kinds {
            guard let at = b.places(kind).min(by: { max(abs($0.x - k.x), abs($0.y - k.y)) < max(abs($1.x - k.x), abs($1.y - k.y)) }) else { continue }
            b.buildings.append(Building(id: id, kind, kind.top(keep: level), at: at)); id += 1
        }
        return b
    }
    for s in 5...8 {
        let f = Force(keep: s)
        let r = await both((1...12).map { $0 * 37 }, { (n: Int) -> [[Int]] in
            let b = Endless.base(n, strength: s)
            return [b, more(b, s, [.flak, .missiles, .radar, .searchlight, .mortar, .laser, .mine, .mine, .mine, .mine]), more(b, s, [.kite, .rockets, .nest, .gunpost, .thrower, .shock])].map { v in Force.mixes.indices.map { m in plans.count { $0.mix == m && Captain.fight(Setup(base: v, army: f.army(m), ranks: f.ranks, helpLevel: f.helpLevel), $0.plan).outcome.isWin } } }
        })
        let air = [2, 5, 9]
        func share(_ which: Int, _ isAir: Bool) -> Int { let m = Force.mixes.indices.filter { air.contains($0) == isAir }; return r.reduce(0) { a, v in a + m.reduce(0) { $0 + v[which][$1] } } * 100 / (r.count * m.count * 8) }
        print("strength \(s): on foot \(share(0, false)) -> \(share(1, false)) % (six plain ones \(share(2, false)) %), by air \(share(0, true)) -> \(share(1, true)) % (\(share(2, true)) %)")
    }
case "lesson":
    for l in Lesson.all { print(l.id, l.setup.base.isSound, plans.filter { $0.mix == 0 }.map { Captain.fight(l.setup, $0.plan).outcome.stars }, (0..<16).map { d in Captain.spot(l.setup.base, d).map { Captain.drop(l.setup, x: $0.0, y: $0.1).outcome.stars } ?? -1 }) }
case "overlap":
    for v in villages { for a in v.base.buildings { for b in v.base.buildings where a.id < b.id && a.spots.contains(where: b.covers) { print(v.id, a, b) } } }
case "golden":
    let folder = words.dropFirst().first ?? "."
    try Golden.write(to: folder)
    try Villages.write(to: folder)
case "check": try Villages.check(words.dropFirst().first ?? "realms.json")
case "told" where words.count == 4: try Villages.tell(words[1], Int(words[2]) ?? -1, in: words[3])
default: print("golden <folder> | check <file> | told <village> <action> <folder> | show | speed | crowd | win | drops | need | endless | world [villages]")
}
// guard [Keep] [fights a cell] [share]: how often villages hold against raiders at home, without and with a guard, at the same strength and when raiders learn.
// guard time: the time of a step
if words.first == "guard", words.last != "time" {
    let k = picked.isEmpty ? 8 : Int(words[1])!, cell = words.count > 2 ? Int(words[2])! : 24, share = words.count > 3 ? Int(words[3])! : Rules.answer
    let f = Force(keep: k)
    for (name, parts) in [("nobody", ""), ("army", "a"), ("Air Base", "h"), ("Motor Pool", "m"), ("all", "ahm")] {
        @Sendable func attack(_ n: Int, _ heat: Int) -> Bool {
            let b = Endless.base(n % 40 + 1, strength: k), from = b.buildings[0].id
            var g: [Post] = []
            if parts.contains("a") { let a = f.army(n % 11); for t in Troop.allCases where a[t] > 0 { g.append(Post(t, rank: k, count: a[t], from: b.buildings.first { $0.kind == .green }?.id ?? from)) } }
            for (c, kind) in [("h", Kind.hangar), ("m", .motorpool)] where parts.contains(c) { for (t, n) in kind.sends(kind.top(keep: k)) { g.append(Post(t, rank: k, count: n, from: from)) } }
            return !Realm.attack(on: b, stone: 0, honey: 0, heat: heat, guards: g, share: share, UInt64(n)).outcome.keep
        }
        var line = "Keep \(k) share \(share) \(name):"
        for heat in [55, 100, 150, 220] { let r = await both(Array(0..<cell), { attack($0, heat) }); line += " \(heat): \(r.count { $0 } * 100 / cell)%" }
        print(line)
    }
}
if words == ["guard", "time"] {
    var b = Endless.base(7, strength: 8)
    b = Base(buildings: b.buildings, walls: b.walls, wallLevel: 8, grown: Base.mostGrown)
    let keep = b.buildings[0].id, ranks = Troop.allCases.map { _ in 8 }
    let s = Setup(base: b, army: Army([.gunner: 120, .bull: 40, .copter: 20, .tank: 20]), ranks: ranks, helpLevel: 8, might: 300, guards: [Post(.gunner, rank: 8, count: 50, from: keep), Post(.car, rank: 8, count: 30, from: keep), Post(.jet, rank: 8, count: 20, from: keep)])
    var fight = Battle(s), captain = Captain(.init(side: 3, width: 6), army: s.army, on: fight), worst = Duration.zero
    let clock = ContinuousClock()
    let whole = clock.measure { while !fight.isOver { captain.lead(&fight); let t = clock.measure { fight.advance() }; worst = max(worst, t) } }
    print("200 raiders, 100 guards:", fight.step, "steps,", whole / max(1, fight.step), "a step, slowest", worst)
}
// beasts Keep [fights a cell]: how often a village built to its level drives beasts off, with its army at home and with towers alone, and each kind for itself.
// beasts scan Keep fights strength ...: the same for strengths of beasts in hundredths, one line for each kind: with its army / towers alone.
// beasts time: the time of a step
if words.count > 4, words[0] == "beasts", words[1] == "scan" {
    let k = Int(words[2])!, cell = Int(words[3])!, f = Force(keep: k), mights = words.dropFirst(4).map { Int($0)! }
    @Sendable func holds(_ n: Int, _ isBare: Bool, _ might: Int, _ b: Beasts) -> Bool {
        let v = Endless.base(n % 40 + 1, strength: k), a = f.army(n % 11), from = v.buildings.first { $0.kind == .green }?.id ?? v.buildings[0].id
        return !Realm.beasts(on: v, guards: isBare ? [] : Troop.allCases.filter { a[$0] > 0 }.map { Post($0, rank: k, count: a[$0], from: from) }, might: might, b).outcome.keep
    }
    for t in Troop.beasts where (t != .wyrm && t != .dragon) || k >= 7 {
        var s = "Keep \(k) \(t.name):"
        for m in mights {
            s += "  \(m):"
            for isBare in [false, true] { let r = await both(Array(0..<cell), { n in holds(n, isBare, m, Beasts([.init(t, t == .wyrm || t == .dragon ? 1 : Beasts.count(t, keep: k))], rank: k, season: t == .wyrm ? 3 : 1, isNight: n % 2 == 0 || t == .bat, side: n * 5 % 16)) }); s += " \(r.count { $0 } * 100 / cell)" }
        }
        print(s)
    }
} else if words.first == "beasts", words.last != "time" {
    let k = Int(words[1])!, cell = words.count > 2 ? Int(words[2])! : 48, f = Force(keep: k)
    @Sendable func fight(_ n: Int, _ isBare: Bool, _ b: Beasts) -> Bool {
        let v = Endless.base(n % 40 + 1, strength: k), from = v.buildings[0].id
        var g: [Post] = []
        if !isBare {
            let a = f.army(n % 11)
            for t in Troop.allCases where a[t] > 0 { g.append(Post(t, rank: k, count: a[t], from: v.buildings.first { $0.kind == .green }?.id ?? from)) }
        }
        return !Realm.beasts(on: v, guards: g, b).outcome.keep
    }
    func line(_ name: String, _ make: @escaping @Sendable (Int) -> Beasts) async {
        var s = "Keep \(k) \(name):"
        for isBare in [false, true] { let r = await both(Array(0..<cell), { fight($0, isBare, make($0)) }); s += " \(isBare ? "towers only" : "with its army") \(r.count { $0 } * 100 / cell)" }
        print(s)
    }
    await line("usual") { n in var i = UInt64(n) * 4; while true { var d = Dice(i); let b = Beasts.come(keep: k, season: n % 4, isNight: n / 4 % 2 == 0, &d); if !b.isGreat { return b }; i += 1000 } }
    if k >= 7 { for t in [Troop.wyrm, .dragon] { await line(t.name) { n in Beasts([.init(t, 1)], rank: k, season: t == .wyrm ? 3 : 1, side: n * 5 % 16) } } }
    if words.count > 3 { for t in Troop.beasts.prefix(6) { await line(t.name) { n in Beasts([.init(t, Beasts.count(t, keep: k))], rank: k, side: n * 5 % 16) } } }
}
if words == ["beasts", "time"] {
    let v = Endless.base(7, strength: 20), b = Base(buildings: v.buildings, walls: v.walls, wallLevel: 20, grown: Base.mostGrown)
    var s = Setup(base: b, army: Army(), ranks: Troop.allCases.map { _ in 1 }, helpLevel: 1, might: 300, guards: [Post(.gunner, rank: 20, count: 60, from: b.buildings[0].id)])
    s.beasts = Beasts([.init(.wolf, 20), .init(.boar, 10), .init(.bat, 10), .init(.spider, 10), .init(.troll, 8), .init(.wyrm, 2)], rank: 20)
    var fight = Battle(s), worst = Duration.zero
    let clock = ContinuousClock(), whole = clock.measure { while !fight.isOver { let t = clock.measure { fight.advance() }; worst = max(worst, t) } }
    print("60 beasts, 60 guards:", fight.step, "steps,", whole / max(1, fight.step), "a step, slowest", worst)
}
// heroes Keep [fights a cell]: what each hero of that level is worth, in housing room of troops, on a raid and at home.
// A band of 60 room, half of it at home, and a village with as many defences as such a band would find. The hero is measured beside it against more of the same troops: what share of the health of all buildings is lost.
if words.first == "heroes", words.last != "time" {
    let k = Int(words[1])!, cell = words.count > 2 ? Int(words[2])! : 80, f = Force(keep: k), mixes = [0, 1, 3, 4, 6, 7, 8]
    @Sendable func band(_ m: Int, _ room: Int) -> Army { var g = Force(room: room, yard: f.yard, works: f.works, rank: k, helps: 0, helpLevel: f.helpLevel); g.isModern = false; return g.army(mixes[m % mixes.count]) }
    @Sendable func lost(_ n: Int, _ isHome: Bool, _ more: Int, _ h: Troop?) -> Int {
        var v = Endless.base(n % 40 + 1, strength: k), seen = 0
        let all = v.buildings.count { $0.kind.isDefence }, most = max(2, all * 60 / f.room)
        v.buildings.removeAll { guard $0.kind.isDefence else { return false }; seen += 1; return seen * most / all == (seen - 1) * most / all }
        let from = v.buildings[0].id, own = band(n, isHome ? 30 + more : 60 + more)
        var g: [Post] = []
        if isHome { g = Troop.allCases.filter { own[$0] > 0 }.map { Post($0, rank: k, count: own[$0], from: from) }; if let h { g.append(Post(h, rank: k, count: 1, from: from)) } }
        var s = Setup(base: v, army: isHome ? band(n / 7 + 2, 90) : own, ranks: f.ranks, helpLevel: f.helpLevel, guards: g)
        if !isHome, let h { s.heroes = [Called(h, rank: k)] }
        let b = Captain.fight(s, .init(side: n * 5 % 16, width: 3)), p = b.pieces.filter { $0.kind != .wall && $0.kind != .mine }
        return p.reduce(0) { $0 + ($1.most - $1.health) * 1000 / $1.most } / p.count
    }
    for isHome in [false, true] {
        func mean(_ more: Int, _ h: Troop?) async -> Double { Double(await both(Array(0..<cell), { lost($0, isHome, more, h) }).reduce(0, +)) / Double(cell) }
        // A straight line through 0, 6, 12, 18 and 24 more room
        var y: [Double] = []
        for x in [0, 6, 12, 18, 24] { y.append(await mean(x, nil)) }
        let middle = y.reduce(0, +) / 5, slope = zip([-12.0, -6, 0, 6, 12], y).reduce(0) { $0 + $1.0 * $1.1 } / 360
        var s = "Keep \(k) \(isHome ? "at home" : "raid") (\(y.map { Int($0) })):"
        for h in Troop.heroes { s += " \(h) \(String(format: "%.1f", 12 + (await mean(0, h) - middle) / slope))" }
        print(s)
    }
}
// raiders Keep [fights a cell] [heats]: how often villages hold against raiders at home, without and with heroes among the raiders.
// Every attack measured here has heroes, and the same attack without them stands beside it.
if words.first == "raiders" {
    let k = Int(words[1])!, cell = words.count > 2 ? Int(words[2])! : 200, f = Force(keep: k)
    // Attacks that bring heroes
    let starts = Array((0..<cell * 9).filter { Called.raiders(keep: k, UInt64($0)) != nil }.prefix(cell))
    for (name, isGuarded) in [("towers only", false), ("with its army", true)] {
        var line = "Keep \(k) \(name):"
        for heat in words.count > 3 ? words.dropFirst(3).map({ Int($0)! }) : [55, 100, 150] {
            let r = await both(starts, { (n: Int) -> [Bool] in
                let b = Endless.base(n % 40 + 1, strength: k), a = f.army(n % 11), from = b.buildings.first { $0.kind == .green }?.id ?? b.buildings[0].id
                let g = isGuarded ? Troop.allCases.filter { a[$0] > 0 }.map { Post($0, rank: k, count: a[$0], from: from) } : []
                return [false, true].map { !Realm.attack(on: b, stone: 0, honey: 0, heat: heat, guards: g, heroes: $0, UInt64(n)).outcome.keep }
            })
            line += "  \(heat): \(r.count { $0[0] } * 100 / r.count) -> \(r.count { $0[1] } * 100 / r.count)"
        }
        print(line)
    }
}
