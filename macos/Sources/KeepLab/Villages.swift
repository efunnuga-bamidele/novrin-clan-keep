import Foundation
import KeepCore

/// Villages lived through by written actions, for the version for Windows and Android: what was refused or came of it, what the village tells of itself, and what its file holds afterwards.
enum Villages {
    // MARK: Actions. The same words are understood in play/test/realms.test.ts

    static func purse(_ p: Purse) -> String { "\(p.stone)/\(p.honey)" }
    static func act(_ r: inout Realm, _ now: inout Double, _ line: String) -> String {
        let w = line.split(separator: " ").map(String.init)
        func n(_ i: Int) -> Int { Int(w[i])! }
        func at(_ i: Int) -> Spot { Spot(n(i), n(i + 1)) }
        func goods(_ i: Int) -> Goods? { Goods.allCases.first { "\($0)" == w[i] } }
        func site(_ i: Int) -> Site { Site.allCases.first { "\($0)" == w[i] }! }
        func lane(_ i: Int) -> Lane { Lane.allCases.first { "\($0)" == w[i] }! }
        func report(_ x: Realm.Report?) -> String { x.map { "\($0.id) won \(purse($0.won)) left \(purse($0.left)) gift \(purse($0.gift)) lost \(purse($0.lost)) stars \($0.newStars) home \($0.home.count) share \($0.outcome.share)" } ?? "none" }
        func target(_ i: Int) -> Realm.Target { w[i] == "village" ? .village(n(i + 1)) : .endless(number: n(i + 1), strength: n(i + 2)) }
        do {
            switch w[0] {
            case "build": return "\(try r.build(Kind(rawValue: w[1])!, at: at(2)))"
            case "raise": try r.raise(n(1))
            case "rank": try r.raise(Troop(rawValue: w[1])!)
            case "walls": try r.raiseWalls()
            case "move": try r.move(n(1), to: at(2))
            case "turn":
                // Everything turned over, left to right
                var b = r.base
                for i in b.buildings.indices { b.buildings[i].at = Spot(32 - b.buildings[i].at.x - b.buildings[i].kind.size, b.buildings[i].at.y) }
                b.walls = Set(b.walls.map { Spot(31 - $0.x, $0.y) }); b.live = Set(b.live.map { Spot(31 - $0.x, $0.y) })
                if let s = b.walls.sorted().first, n(1) > 0 { b.walls.remove(s); b.live.remove(s) }
                try r.take(plan: b)
            case "sell": return purse(try r.sell(n(1)))
            case "unwall": r.removeWall(at(1))
            case "lay": try r.lay(Ground.allCases.first { "\($0)" == w[1] }!, at: at(2))
            case "clear": try r.clear(at: at(1))
            case "enlarge": try r.enlarge()
            case "hire": try r.hire()
            case "train": if let t = Troop(rawValue: w[1]) { try r.train(t) } else { try r.train(Help(rawValue: w[1])!) }
            case "dismiss": if let t = Troop(rawValue: w[1]) { r.dismiss(t) } else { r.dismiss(Help(rawValue: w[1])!) }
            case "again": return "\(r.trainAgain())"
            case "market": if n(3) == 0 { try r.sell(goods(1)!, n(2)) } else { try r.buy(goods(1)!, n(2)) }
            case "send": return "\(try r.send(from: n(1), to: n(2), goods(3)!, for: goods(4)))"
            case "stop": r.stop(route: n(1))
            case "found": try r.found(site(1))
            case "grow": try r.raise(site(1))
            case "join": try r.join(site(1), lane(2))
            case "law": try r.toggle(Law.allCases.first { "\($0)" == w[1] }!)
            case "pass":
                now += Double(w[1])!
                let p = r.pass(to: now)
                return "\(p.done.count) \(p.stone)/\(p.honey) \(Goods.allCases.map { "\(p.goods[$0] ?? 0)" }.joined(separator: ",")) \(p.coins) \(p.age.map { "\($0)" } ?? "-")"
            case "finish": return "\(r.finishJobs().count)"
            case "play": return "\(r.play(Double(w[1])!))"
            case "away": r.sendRaidersAway(UInt64(w[1])!)
            case "attack": return r.beginAttack(UInt64(w[1])!).map { "\($0.step) \($0.orders.count)" } ?? "none"
            case "watch": r.note(step: n(1))
            case "defend": return report(r.settleAttack())
            case "launch":
                let t = target(3)
                guard let s = r.setup(t) else { return "none" }
                return "\(r.begin(t, Captain.fight(s, .init(side: n(1), width: n(2)))))"
            case "return":
                guard let raid = r.raid, raid.target != .home else { return "none" }
                let b = raid.replay.battle(at: Rules.longest)
                r.note(b)
                return report(r.settle(b))
            case "festival": return "\(r.syncFestival(at: now))"
            case "claim": return "\(r.claimFestival(n(1)))"
            default: fatalError(line)
            }
            return "ok"
        } catch { return (error as! Realm.Refusal).text }
    }
    /// All that the village answers when it is asked, in one text. The file holds only its fingerprint.
    static func told(_ r: Realm) -> String {
        func no(_ x: Realm.Refusal?) -> String { x?.text ?? "yes" }
        func price(_ p: Kind.Price) -> String { "\(p.stone)/\(p.honey)/\(p.time)/" + Goods.allCases.map { "\(p.goods[$0] ?? 0)" }.joined(separator: ",") }
        var o: [String] = []
        o.append("\(r.level) \(r.stoneRoom) \(r.honeyRoom) \(r.stoneFlow) \(r.honeyFlow) \(r.troopRoom) \(r.helpRoom) \(r.topRank) \(r.crews) \(r.crewsFree) \(r.worksDone) \(r.skill) \(r.time(1000)) \(r.allStars) \(r.nextVillage ?? 0)")
        o.append("\(r.homes) \(r.people) \(r.allPeople) \(r.age) \(r.isFed) \(r.joy) \(r.workPlaces) \(r.power.made) \(r.power.used) \(r.pace) \(r.hungerTenths) \(r.coinFlow) \(r.coins) \(r.goodsRoom) \(r.lawRoom) \(r.roads)")
        o.append([no(r.whyNotHire), no(r.whyNotEnlarge), no(r.whyNotRaiseWalls), r.advice.text].joined(separator: "|"))
        for c in r.joyCauses + r.paceCauses { o.append("\(c.name) \(c.has) \(c.most) \(c.help)") }
        for a in Age.allCases { for x in r.needs(a) { o.append("\(x.text) \(x.has) \(x.of)") } }
        for k in Kind.allCases { o.append("\(k.rawValue) \(r.extra(k)) \(price(r.price(k))) \(no(r.whyNotBuild(k)))") }
        for b in r.base.buildings {
            let work = switch r.work(b) { case .makes(let g, let n): "makes \(g) \(n)"; case .lacks(let g): "lacks \(g)"; case .full(let g): "full \(g)"; case .serves(let n): "serves \(n)"; case .power(let n): "power \(n)"; case .noCoal: "noCoal"; case .homes(let n): "homes \(n)"; case .cut(let w): "cut \(w)"; case .ready: "ready"; case .none: "none" }
            let w = Realm.worth(b), g = Realm.worthGoods(b)
            o.append("\(b.id) \(no(r.whyNotRaise(b.id))) \(no(r.whyNotSell(b.id))) \(work) \(purse(w)) \(Goods.allCases.map { "\(g[$0] ?? 0)" }.joined(separator: ",")) \(r.vehicles(b.id)) \(r.journey(from: b.id, to: 7)) \(r.journey(from: b.id, to: 1))")
        }
        for t in Troop.allCases { o.append("\(t.rawValue) \(no(r.whyNotTrain(t))) \(no(r.whyNotRaise(t)))") }
        for h in Help.allCases { o.append("\(h.rawValue) \(no(r.whyNotTrain(h)))") }
        for g in Goods.allCases { o.append("\(g) \(r.have(g)) \(r.flow(g)) \(r.pays(g, 7)) \(r.asks(g, 7)) \(r.mood(g)) \(no(r.whyNotSell(g, 5))) \(no(r.whyNotBuy(g, 5)))") }
        for s in Site.allCases { o.append("\(s) \(no(r.whyNotFound(s))) \(no(r.whyNotRaise(s))) " + Lane.allCases.map { no(r.whyNotJoin(s, $0)) }.joined(separator: "|") + " \(r.town(s).map { r.isJoined($0) } ?? false)") }
        for x in r.routes { o.append("\(x.id) \(r.isFull(x)) \(r.gain(x.gives, 50, village: x.village, for: x.wants))") }
        for g in Goods.allCases { o.append("\(r.gain(g, 50, village: 3, for: nil)) \(r.gain(g, 50, village: 12, for: .bread))") }
        o.append(Campaign.villages.map { "\(r.isOpen($0.id))" }.joined(separator: " "))
        o.append("\(r.festivalProgress(0)) \(r.festivalProgress(1)) \(r.festivalProgress(2)) \(r.festival?.name ?? "-") \(r.untilAttack == 0)")
        return o.joined(separator: "\n")
    }
    /// The tables of the world beyond the fortress, line by line.
    static var known: [String] {
        func cost(_ c: (price: Kind.Price, coins: Int)) -> String { "\(c.price.stone)/\(c.price.honey)/" + Goods.allCases.map { "\(c.price.goods[$0] ?? 0)" }.joined(separator: ",") + "/\(c.coins)" }
        var o: [String] = []
        for a in Age.allCases { o.append("\(a) \(a.name) \(a.gift) \(a.next.map { "\($0)" } ?? "-")") }
        for l in Law.allCases { o.append("\(l) \(l.name) \(l.about)") }
        for w in Lane.allCases { o.append("\(w) \(w.name) \(w.missing)") }
        for s in Site.allCases { o.append("\(s) \(s.name) \(s.about) " + (1...8).map { cost(s.price($0)) }.joined(separator: " ") + " " + Lane.allCases.map { cost(Realm().wayPrice(s, $0)) }.joined(separator: " ")) }
        for k in Kind.allCases { for l in 1...8 {
            o.append("\(k.rawValue) \(l) \(Kind.homes(k, l)) \(k.places(l)) \(k.serves(l)) \(k.power(l)) \(k.draws(l)) " + (Vehicle(k, l).map { "\($0.name) \($0.cargo) \($0.speed)" } ?? "-"))
        } }
        return o
    }
    static func print32(_ s: String) -> UInt32 { s.utf8.reduce(2_166_136_261) { ($0 ^ UInt32($1)) &* 16_777_619 } }

    // MARK: Files

    static func plain(_ r: Realm) -> [String: Any] { sorted(try! JSONSerialization.jsonObject(with: JSONEncoder().encode(r)) as! [String: Any]) }
    /// Sets are written in any order, so they are sorted here. The land lies open, so that a change to it is small.
    static func sorted(_ j: [String: Any]) -> [String: Any] {
        var j = j
        if var l = j["life"] as? [String: Any] { l["laws"] = (l["laws"] as! [Int]).sorted(); j["life"] = l }
        if var f = j["festival"] as? [String: Any] { f["claimed"] = (f["claimed"] as! [Int]).sorted(); j["festival"] = f }
        for (k, v) in j.removeValue(forKey: "base") as? [String: Any] ?? [:] { j["base." + k] = v }
        return j
    }
    static func realm(_ j: [String: Any]) -> Realm {
        var j = j, b: [String: Any] = [:]
        for (k, v) in j where k.hasPrefix("base.") { b[String(k.dropFirst(5))] = v; j[k] = nil }
        j["base"] = b
        return try! JSONDecoder().decode(Realm.self, from: JSONSerialization.data(withJSONObject: j))
    }
    static func life(_ r: Realm, _ goods: Int, people: Int = 0) -> Realm {
        var r = r
        r.grant(coins: 1)
        var j = plain(r), l = j["life"] as! [String: Any]
        l["goods"] = goods == 0 ? [] : Goods.allCases.map { _ in goods }; l["people"] = min(people, max(0, r.homes - 6)); l["coins"] = goods * 20; j["life"] = l
        return realm(j)
    }

    // MARK: The villages

    /// So many of each kind, all as high as the Keep lets them, on free places of chance.
    static func village(_ level: Int, _ kinds: [Kind], of many: Int = 1, grown: Int = 0, ways: Bool = false, from old: Base? = nil, stone: Int, honey: Int, _ seed: UInt64) -> Realm {
        var r = Realm(), d = Dice(seed), id = 1000
        r.paint { b in
            let was = old ?? b
            b = Base(buildings: was.buildings, walls: was.walls, wallLevel: was.wallLevel, grown: grown)
            b.buildings.indices.forEach { b.buildings[$0].level = min(b.buildings[$0].kind == .keep ? level : max(1, level - 1), b.buildings[$0].kind == .keep ? 8 : b.buildings[$0].kind.top(keep: level)) }
            if ways { for y in b.land { for (x, g) in [(5, Ground.water), (26, .road), (27, .rail)] where b.building(at: Spot(x, y)) == nil && !b.walls.contains(Spot(x, y)) { b.ground[Spot(x, y)] = g } } }
            for k in [Kind.quarry, .hive, .green, .drill].filter({ b.count($0) == 0 }) + (0..<many).flatMap({ _ in kinds }) where !(k.isSingle && b.count(k) > 0) {
                var all = b.places(k)
                if let w = k.way, w != .air { all = all.filter { b.leads(Building(id: 0, k, 1, at: $0), w) } }
                if all.isEmpty { continue }
                b.buildings.append(Building(id: id, k, max(1, min(level, k.top(keep: level)) - d.below(3)), at: all[d.below(all.count)])); id += 1
            }
        }
        var j = plain(r)
        j["nextID"] = id; j["stone"] = stone; j["honey"] = honey
        return realm(j)
    }
    static var starts: [(String, Realm)] {
        let food: [Kind] = [.farm, .mill, .bakery, .orchard, .henhouse, .cowshed, .pigsty, .fishery], craft: [Kind] = [.woodcutter, .claypit, .ironmine, .coalmine, .brickworks, .foundry, .toolsmith, .sheepfold, .weaver]
        let town: [Kind] = [.house, .house, .well, .park, .school, .hospital, .firehouse, .market], army: [Kind] = [.smithy, .hut, .works, .green, .nest, .thrower], trade: [Kind] = [.depot, .harbour, .station, .airfield], power: [Kind] = [.turbine, .solar, .powerhouse]
        let all = trade + [.townhall, .warehouse, .monument, .stable] + town + food + craft + power + army
        var fenced = village(5, trade + town + army + [.fishery, .mill], ways: true, from: Campaign.villages[17].base, stone: 6000, honey: 6000, 6)
        fenced.paint { b in for s in b.walls.sorted().enumerated() where s.offset % 2 == 0 { b.live.insert(s.element) } }
        var fair = village(4, army + [.house, .farm, .green], stone: 3000, honey: 4000, 8)
        _ = fair.syncFestival(at: 1_799_000_000)
        var old = plain(village(3, army, stone: 900, honey: 900, 10))
        for k in ["life", "hands", "festival", "seen"] { old[k] = nil }
        return [
            ("new", Realm()), ("middle", life(village(4, town + army + [.woodcutter, .farm, .orchard, .claypit], stone: 2500, honey: 2500, 2), 30, people: 20)),
            ("country", life(village(8, all, of: 2, grown: 4, ways: true, stone: 60_000, honey: 60_000, 3), 2000, people: 400)), ("campaign", life(village(6, [.smithy, .hut, .works], from: Campaign.villages[21].base, stone: 9000, honey: 9000, 4), 0)),
            ("grown", life(village(5, town + craft + [.warehouse], grown: 2, stone: 8000, honey: 8000, 5), 150, people: 60)), ("fenced", life(fenced, 300, people: 30)),
            ("hungry", life(village(5, [.house, .house, .house, .market, .townhall, .woodcutter], of: 2, stone: 4000, honey: 4000, 7), 0, people: 200)), ("festival", life(fair, 50)), ("trade", life(village(7, trade + [.market, .warehouse, .stable, .townhall], ways: true, stone: 20_000, honey: 20_000, 9), 900, people: 50)),
            ("old", realm(old)), ("endless", life(village(7, town + power, from: Endless.base(37, strength: 7), stone: 9000, honey: 9000, 11), 400)), ("war", village(8, army + [.firehouse, .hangar, .toolsmith, .hospital, .green, .green], stone: 20_000, honey: 20_000, 12)), ("poor", village(2, [.house, .farm], stone: 10, honey: 10, 13)),
        ]
    }
    static let given = [
        "new": ["pass 0", "build nest 9 20", "train spear", "pass 0.5", "pass 30.25", "raise 2", "pass 7.125", "raise 99", "pass 3600", "raise 1", "pass 86400", "walls", "build woodcutter 24 9", "build house 24 12", "build orchard 24 20", "pass 11", "pass 3599.9"],
        "country": Law.allCases.flatMap { ["law \($0)", "pass 600", "law \($0)"] } + ["lay road 5 10", "lay rail 5 11", "lay road 5 12", "clear 5 12", "lay water 5 12", "build wall 0 0", "build wall 1 0", "build fence 1 0", "build fence 2 0", "build mine 0 2", "unwall 1 0", "found woodham", "join woodham rail", "found millbrook", "join millbrook road", "found saltmere", "join saltmere water", "law feasts", "hire", "raise 1000", "raise 1004", "raise 1008", "rank spear", "pass 86400", "raise 1001", "raise 1005", "pass 259200", "pass 86400"],
        "hungry": ["pass 600", "market bread 60 1", "pass 60", "pass 3600", "build orchard 24 20", "raise 1000", "raise 1001", "pass 86400", "pass 86400"],
        "middle": ["build wall 24 24", "build fence 25 24"] + Array(repeating: "play 55.5", count: 11) + ["attack 5", "play 55.5", "watch 50", "defend", "attack 6", "defend", "raise 1", "pass 86400"],
        "festival": ["festival", "train bull", "train bull", "train slinger", "train slinger", "train slinger", "train spear", "launch 3 3 village 1", "festival", "sell 1000", "return", "again", "launch 5 2 village 1", "return", "again", "launch 3 3 village 1", "return", "launch 9 2 village 2", "return", "claim 0", "claim 0", "claim 1", "attack 77", "watch 90", "pass 40", "defend", "claim 2"],
        "trade": ["train spear", "train gunner", "train spear", "train slinger", "train slinger", "train bull", "launch 3 3 village 1", "return", "send 1000 1 wood bread", "send 1000 1 steel -", "send 1001 1 clay fish", "send 1002 1 tools -", "send 1003 2 iron -", "found woodham", "join woodham road", "found millbrook", "join millbrook water", "found saltmere", "join saltmere air", "grow woodham", "law feasts", "law longDays", "pass 300", "pass 3600", "market bread 40 0", "market tools 3 1", "stop 2", "pass 86400", "sell 1000"],
    ]
    /// What chance brings next: mostly what may work.
    static func next(_ r: Realm, _ d: inout Dice) -> String {
        func pick<T>(_ a: [T]) -> T { a[d.below(a.count)] }
        func any() -> String { "\(r.base.land.lowerBound + d.below(r.base.land.count)) \(r.base.land.lowerBound + d.below(r.base.land.count))" }
        func near(_ k: Kind) -> String { let p = r.base.places(k); return p.isEmpty || d.below(9) == 0 ? any() : { "\($0.x) \($0.y)" }(pick(p)) }
        let b = pick(r.base.buildings), g = pick(Goods.allCases), ground = r.base.ground.keys.sorted(), walls = r.base.walls.sorted()
        switch d.below(30) {
        case 0...4: let k = pick(Kind.allCases.filter { r.whyNotBuild($0) == nil } + [pick(Kind.allCases)]); return "build \(k.rawValue) \(near(k))"
        case 5...7: return "raise \(b.id)"
        case 8: return "move \(b.id) \(near(b.kind))"
        case 9: return "sell \(b.id)"
        case 10: return "turn \(d.below(2))"
        case 11: return walls.isEmpty ? "walls" : "unwall \({ "\($0.x) \($0.y)" }(pick(walls)))"
        case 12, 13: return "lay \(pick(Ground.laid)) \(ground.isEmpty || d.below(2) == 0 ? any() : { "\($0.x) \($0.y)" }(pick(ground)))"
        case 14: return "clear \(ground.isEmpty ? any() : { "\($0.x) \($0.y)" }(pick(ground)))"
        case 15: return pick(["enlarge", "hire", "walls", "finish", "again", "festival", "claim 1", "play 55.5", "away \(d.below(1000))"])
        case 16, 17: return pick(["train ", "train ", "dismiss "]) + pick(Troop.allCases.map(\.rawValue) + Help.allCases.map(\.rawValue) + ["spear", "slinger"])
        case 18: return "rank \(pick(Troop.allCases).rawValue)"
        case 19, 20: return "market \(g) \(1 + d.below(60)) \(d.below(2))"
        case 21: let w = r.base.buildings.filter { $0.kind.way != nil }; return "send \((w.isEmpty ? b : pick(w)).id) \(1 + d.below(3)) \(g) \(d.below(2) == 0 ? "-" : "\(pick(Goods.allCases))")"
        case 22: let s = pick(Site.allCases); return pick(["found \(s)", "grow \(s)", "join \(s) \(pick(Lane.allCases))"])
        case 23: return "law \(pick(Law.allCases))"
        case 24: return r.raid == nil ? pick(["attack \(d.below(100_000))", "launch \(d.below(16)) 3 village \(r.nextVillage ?? 1)", "launch \(d.below(16)) 4 endless \(1 + d.below(5000)) 2"]) : r.raid?.target == .home ? "defend" : "return"
        default: return "pass " + pick(["1", "9.75", "33.3", "600", "3600", "28800", "86400", "0.1", "-5"])
        }
    }
    static func write(to folder: String) throws {
        var out: [[String: Any]] = []
        for (n, (name, start)) in starts.enumerated() {
            var r = start, now = 1_799_000_000.0, d = Dice(UInt64(n + 500)), last = plain(r), steps: [[String: Any]] = [], todo = given[name] ?? [], refused = 0
            let first = last
            todo.insert("pass 0", at: 0)
            for i in 0..<(todo.count + 130) {
                let line = i < todo.count ? todo[i] : next(r, &d), said = act(&r, &now, line), j = plain(r)
                if said.hasSuffix(".") { refused += 1 }
                var change: [String: Any] = [:]
                for k in Set(j.keys).union(last.keys) where !((j[k] as? NSObject)?.isEqual(last[k]) ?? false) { change[k] = j[k] ?? NSNull() }
                last = j
                steps.append(["act": line, "out": said, "seen": print32(told(r)), "change": change])
                if !r.isSound { print("NOT SOUND", name, i, line) }
            }
            out.append(["name": name, "start": first, "steps": steps])
            print(name, "sound", start.isSound, "buildings", start.base.buildings.count, "steps", steps.count, "refused", refused, "age", r.age, "people", r.people, "battles", r.battles, "stars", r.allStars)
        }
        let data = try JSONSerialization.data(withJSONObject: out, options: [.sortedKeys, .withoutEscapingSlashes])
        try data.write(to: URL(fileURLWithPath: folder).appendingPathComponent("realms.json"))
        try JSONSerialization.data(withJSONObject: known, options: [.withoutEscapingSlashes]).write(to: URL(fileURLWithPath: folder).appendingPathComponent("world.json"))
        print(out.count, "villages", data.count / 1000, "kB")
    }
    /// What a village answers after an action, in full: for finding what differs when a fingerprint does.
    static func tell(_ name: String, _ action: Int, in folder: String) throws {
        let list = try JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: folder).appendingPathComponent("realms.json"))) as! [[String: Any]]
        guard let v = list.first(where: { $0["name"] as? String == name }), let steps = v["steps"] as? [[String: Any]], steps.indices.contains(action) else { return print("no such village or action") }
        var r = realm(v["start"] as! [String: Any]), now = 1_799_000_000.0
        for s in steps[...action] { _ = act(&r, &now, s["act"] as! String) }
        print(told(r))
    }
    /// Reads villages that TypeScript wrote, one after another in a list, and writes each again: it must hold the same.
    static func check(_ file: String) throws {
        let list = try JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: file))) as! [[String: Any]]
        var bad = 0
        for (n, j) in list.enumerated() {
            let r = try JSONDecoder().decode(Realm.self, from: JSONSerialization.data(withJSONObject: j))
            if !r.isSound || !(plain(r) as NSDictionary).isEqual(to: sorted(j)) { bad += 1; print("different or not sound:", n) }
        }
        print(list.count, "villages read,", bad, "different")
        if bad > 0 || list.isEmpty { exit(1) }
    }
}
