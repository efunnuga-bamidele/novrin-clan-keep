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
default: print("show | speed | crowd | win | drops | need | endless | world [villages]")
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
