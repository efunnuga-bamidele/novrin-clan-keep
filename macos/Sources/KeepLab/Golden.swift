import Foundation
import KeepCore

/// What the version for Windows and Android must reach to the last digit: numbers of chance, all rules, and battles with their fingerprint at many steps.
enum Golden {
    struct Chance: Encodable { let start: String, next: [String], below: [Int], shuffled: [Int] }
    struct Cost: Encodable {
        let stone: Int, honey: Int, time: Int, goods: [Int]
        init(_ p: Kind.Price) { stone = p.stone; honey = p.honey; time = p.time; goods = Goods.allCases.map { p.goods[$0] ?? 0 } }
    }
    struct Building: Encodable {
        let name: String, about: String, group: String, size: Int, first: Int, isDefence: Bool, isStore: Bool, isSingle: Bool, isWorld: Bool, needsWater: Bool, isWall: Bool, reach: Double?, blind: Double
        let health: [Int], count: [Int], top: [Int], harm: [Int], holds: [Int], holdsGoods: [Int], price: [Cost]
    }
    struct Fighter: Encodable {
        let name: String, strong: String, weak: String, goesFor: String, room: Int, price: Int, number: Int, school: String, yard: Int, flies: Bool, heals: Bool, beat: Int, reach: Double, pace: Double, health: [Int], harm: [Int]
    }
    struct Aid: Encodable { let name: String, about: String, price: Int, number: Int, radius: Double }
    struct Common: Encodable { let brings: [Int], room: [Int], helpRoom: [Int], wallSteps: [Cost], rankPrice: [Cost] }
    struct End: Encodable { let step: Int, print: String, keep: Bool, defences: Bool, all: Bool, share: Int, stars: Int, loot: Purse, pieces: [Int], fighters: [Int], home: Army }
    struct Fight: Encodable { let name: String, plan: Captain.Plan?, setup: Setup, orders: [Order], prints: [String], end: End }
    struct Book: Encodable { let chance: [Chance], kinds: [String: Building], troops: [String: Fighter], helps: [String: Aid], common: Common, fights: [Fight] }

    static func fight(_ name: String, _ setup: Setup, plan: Captain.Plan? = nil, lead: (inout Battle) -> Void) -> Fight {
        var b = Battle(setup), prints = [String(b.print)]
        while !b.isOver {
            lead(&b)
            if !b.isOver { b.advance() }
            if b.step % 20 == 0 { prints.append(String(b.print)) }
        }
        let o = b.outcome
        return Fight(name: name, plan: plan, setup: setup, orders: b.orders, prints: prints, end: End(step: b.step, print: String(b.print), keep: o.keep, defences: o.defences, all: o.all, share: o.share, stars: o.stars, loot: o.loot, pieces: b.pieces.indices.filter { b.pieces[$0].isUp }, fighters: b.fighters.indices.filter { b.fighters[$0].isUp }, home: b.home))
    }
    static func led(_ name: String, _ setup: Setup, _ plan: Captain.Plan) -> Fight {
        var c = Captain(plan, army: setup.army, on: Battle(setup))
        return fight(name, setup, plan: plan) { c.lead(&$0) }
    }
    /// The same village on more land, with one of each later defence, mines, fences, a river with a bridge, a road and rails.
    static func modern(_ old: Base, _ level: Int, grown: Int) -> Base {
        var b = Base(buildings: old.buildings, walls: old.walls, wallLevel: old.wallLevel, grown: grown), id = 1000
        let k = b.buildings[0].at
        for kind in [Kind.flak, .missiles, .radar, .searchlight, .mortar, .laser, .mine, .mine, .mine, .mine, .mine, .mine, .house, .park] {
            guard let at = b.places(kind).min(by: { max(abs($0.x - k.x), abs($0.y - k.y)) < max(abs($1.x - k.x), abs($1.y - k.y)) }) else { continue }
            b.buildings.append(KeepCore.Building(id: id, kind, kind.top(keep: level), at: at)); id += 1
        }
        for (n, s) in b.walls.sorted().enumerated() where n % 3 != 0 { b.live.insert(s) }
        for y in b.land { for x in [6, 7, 24] {
            let s = Spot(x, y)
            if !b.walls.contains(s), b.building(at: s) == nil { b.ground[s] = x == 24 ? (y % 2 == 0 ? .road : .rail) : y == 15 ? .bridge : y == 16 ? .railBridge : .water }
        } }
        return b
    }
    static func book() -> Book {
        let levels = Array(0...9)
        let chance = [0, 1, 37, 999_999, UInt64.max, 0x8000_0000_0000_0000].map { (s: UInt64) -> Chance in
            var a = Dice(s), b = Dice(s), c = Dice(s), list = Array(0..<50)
            c.shuffle(&list)
            return Chance(start: String(s), next: (0..<1000).map { _ in String(a.next()) }, below: (1...1000).map { b.below($0 * $0) }, shuffled: list)
        }
        var fights: [Fight] = []
        for v in Campaign.villages {
            let f = Force(keep: v.level, isModern: v.id % 2 == 0)
            fights.append(led("village \(v.id)", Campaign.setup(v, f, mix: v.id, might: v.id % 3 == 0 ? 150 : 100), .init(side: v.id * 5 % 16, width: 2 + v.id % 5)))
        }
        for n in 1...15 {
            let s = 2 + n % 7, f = Force(keep: s, isModern: true)
            fights.append(led("endless \(n * 37)", Setup(base: Endless.base(n * 37, strength: s), army: f.army(n + 3), ranks: f.ranks, helpLevel: f.helpLevel, loot: Purse(stone: 1001 * n, honey: 777 * n)), .init(side: n * 3, width: 1 + n % 6)))
        }
        for n in 0..<12 {
            let v = Campaign.villages[29 - n], f = Force(keep: 8, isModern: true)
            fights.append(led("modern \(v.id)", Setup(base: modern(v.base, v.level, grown: n % 5), army: f.army(n + 4), ranks: f.ranks, helpLevel: 8, loot: v.loot, might: 100 + n * 20), .init(side: n * 7, width: 3 + n % 4)))
        }
        // Each kind of troop, landed by fixed orders on two sides, with all helps
        for t in Troop.allCases {
            let v = Campaign.villages[10 + t.number], base = modern(v.base, v.level, grown: t.number % 5), many = t.heals ? 6 : max(4, 90 / t.room)
            let s = Setup(base: base, army: Army([t: many], [.balm: 0]) + Army([.spear: t.heals ? 20 : 3], [.balm: 2, .ward: 1, .roots: 2]), ranks: Troop.allCases.map { 1 + ($0.number + t.number) % 8 }, helpLevel: 1 + t.number % 8, loot: v.loot, might: 130)
            let a = Captain.spot(base, t.number)!, c = Captain.spot(base, t.number + 6)!
            fights.append(fight("only \(t.rawValue)", s) { b in
                let n = b.step
                if n == 0 { for _ in 0..<3 { b.give(.land(.spear), x: a.0, y: a.1) } }
                if n % 7 == 3, n < 800 { let p = n % 2 == 0 ? a : c; b.give(.land(t), x: p.0, y: p.1); if t.heals { b.give(.land(.spear), x: p.0, y: p.1) } }
                if n == 90 || n == 260 { b.give(.help(.roots), x: (a.0 + 16_000) / 2, y: (a.1 + 16_000) / 2) }
                if n == 120 || n == 200, let f = b.fighters.first(where: \.isUp) { b.give(.help(.balm), x: f.x, y: f.y) }
                if n == 150, let f = b.fighters.last(where: \.isUp) { b.give(.help(.ward), x: f.x, y: f.y) }
                if n == 900, t.number % 4 == 0 { b.give(.home) }
            })
        }
        for (n, army) in [Army([.spear: 120, .slinger: 120, .gunner: 80, .magpie: 40, .owl: 20, .drone: 20]), Army([.copter: 80, .jet: 80, .medic: 80, .engineer: 120, .spear: 40])].enumerated() {
            fights.append(led("crowd \(n)", Setup(base: Campaign.villages[29].base, army: army, ranks: Force(keep: 8).ranks, helpLevel: 1, might: 400), .init(side: 3, width: 6)))
        }
        return Book(
            chance: chance,
            kinds: Dictionary(uniqueKeysWithValues: Kind.allCases.map { k in (k.rawValue, Building(name: k.name, about: k.about, group: k.group.rawValue, size: k.size, first: k.first, isDefence: k.isDefence, isStore: k.isStore, isSingle: k.isSingle, isWorld: k.isWorld, needsWater: k.needsWater, isWall: k.isWall, reach: k.reach, blind: k.blind, health: levels.map { k.health($0) }, count: levels.map { k.count(keep: $0) }, top: levels.map { k.top(keep: $0) }, harm: levels.map { k.harm($0) }, holds: levels.map { Kind.holds(k, $0) }, holdsGoods: levels.map { Kind.holdsGoods(k, $0) }, price: levels.map { Cost(k.price($0)) })) }),
            troops: Dictionary(uniqueKeysWithValues: Troop.allCases.map { t in (t.rawValue, Fighter(name: t.name, strong: t.strong, weak: t.weak, goesFor: t.goesFor, room: t.room, price: t.price, number: t.number, school: t.school.rawValue, yard: t.yard, flies: t.flies, heals: t.heals, beat: t.beat, reach: t.reach, pace: t.pace, health: levels.map { t.health($0) }, harm: levels.map { t.harm($0) })) }),
            helps: Dictionary(uniqueKeysWithValues: Help.allCases.map { ($0.rawValue, Aid(name: $0.name, about: $0.about, price: $0.price, number: $0.number, radius: $0.radius)) }),
            common: Common(brings: levels.map { Kind.brings($0) }, room: levels.map { Kind.room($0) }, helpRoom: levels.map { Kind.helpRoom($0) }, wallSteps: Kind.wallSteps.map { Cost($0) }, rankPrice: levels.map { Cost(Troop.rankPrice($0)) }),
            fights: fights)
    }
    static func write(to folder: String) throws {
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let b = book(), data = try e.encode(b), file = URL(fileURLWithPath: folder).appendingPathComponent("battles.json")
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        try data.write(to: file)
        print(b.fights.count, "battles", data.count / 1000, "kB", b.fights.filter { !$0.setup.base.isSound }.map(\.name), "not sound, stars", b.fights.map(\.end.stars))
    }
}
