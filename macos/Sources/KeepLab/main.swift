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
    let all = (1...8).flatMap { s in (1...24).map { (s, $0 * 37) } }
    let r = await both(all, { (s, n) -> (Int, Int, Int) in
        let b = Endless.base(n, strength: s), f = Force(keep: s)
        let wins = plans.count { m, p in Captain.fight(Setup(base: b, army: f.army(m), ranks: f.ranks, helpLevel: f.helpLevel), p).outcome.isWin }
        return (s, wins, b.buildings.count)
    })
    for s in 1...8 { let one = r.filter { $0.0 == s }; print("strength \(s): wins of \(plans.count)", one.map(\.1).sorted(), "buildings", one.map(\.2).min()!, one.map(\.2).max()!) }
    print(Endless.base(37, strength: 4).text); print(); print(Endless.base(74, strength: 8).text)
case "lesson":
    for l in Lesson.all { print(l.id, l.setup.base.isSound, plans.filter { $0.mix == 0 }.map { Captain.fight(l.setup, $0.plan).outcome.stars }, (0..<16).map { d in Captain.spot(l.setup.base, d).map { Captain.drop(l.setup, x: $0.0, y: $0.1).outcome.stars } ?? -1 }) }
case "overlap":
    for v in villages { for a in v.base.buildings { for b in v.base.buildings where a.id < b.id && a.spots.contains(where: b.covers) { print(v.id, a, b) } } }
default: print("show | speed | win | drops | need | endless [villages]")
}
