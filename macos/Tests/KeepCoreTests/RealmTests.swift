import Foundation
import Testing
@testable import KeepCore

private var sorted: JSONEncoder { let e = JSONEncoder(); e.outputFormatting = .sortedKeys; return e }
private func placed(_ r: Realm, _ k: Kind) -> Spot? { r.base.places(k).first }
private extension Realm {
    /// Lets time pass until the stores are full and nobody works.
    mutating func rest(_ clock: inout Double) { for _ in 0..<40 { clock += 28_000; pass(to: clock) } }
}

private func refused(_ e: Realm.Refusal, at: SourceLocation = #_sourceLocation, _ work: () throws -> Void) {
    do { try work(); Issue.record("done, not refused", sourceLocation: at) } catch { #expect(error as? Realm.Refusal == e, sourceLocation: at) }
}

@Suite struct RealmTests {
    @Test func aNewVillageIsSound() {
        let r = Realm()
        #expect(r.isSound && r.level == 1 && r.troopRoom == 12 && r.honeyFlow > 0 && r.stone <= r.stoneRoom)
        #expect(Realm().advice.what == .build(.nest))
    }
    /// What is held only grows, so whatever was bought before, the same things can be bought later. One way to the end is enough.
    @Test func everythingCanBeReachedFromNothing() throws {
        var r = Realm(), clock = 0.0, steps = 0
        r.pass(to: clock)
        var isMoving = true
        while isMoving, steps < 5000 {
            isMoving = false
            r.rest(&clock)
            for k in Kind.buildings where r.base.count(k) < k.count(keep: r.level) {
                while placed(r, k) == nil, r.whyNotEnlarge != .land { try r.enlarge(); r.rest(&clock) }
                guard let s = placed(r, k) else { continue }
                try r.build(k, at: s)
                isMoving = true; steps += 1
                r.rest(&clock)
            }
            for b in r.base.buildings where b.kind != .keep && b.level < b.kind.top(keep: r.level) {
                try r.raise(b.id)
                isMoving = true; steps += 1
                r.rest(&clock)
            }
            for t in Troop.allCases where r.knows(t) && r.ranks[t.number] < r.topRank { try r.raise(t); r.rest(&clock); isMoving = true; steps += 1 }
            while r.base.wallLevel < r.level { try r.raiseWalls(); r.rest(&clock); isMoving = true }
            if r.level < Rules.top { try r.raise(r.base.buildings.first { $0.kind == .keep }!.id); r.rest(&clock); isMoving = true; steps += 1 }
            #expect(r.isSound)
        }
        #expect(r.level == Rules.top && Troop.allCases.allSatisfy { r.ranks[$0.number] == Rules.top || !Kind.fortress.contains($0.school) } && r.level(.drill) == 7 && r.base.wallLevel == Rules.top)
        #expect(Kind.buildings.allSatisfy { r.base.count($0) == $0.count(keep: Rules.top) })
        // There is still room for all the walls
        var walls = 0
        while placed(r, .wall) == nil || r.base.places(.wall).count < Kind.wall.count(keep: Rules.top), r.whyNotEnlarge == nil { try r.enlarge(); r.rest(&clock) }
        while r.base.count(.wall) < Kind.wall.count(keep: Rules.top), let s = placed(r, .wall) { r.rest(&clock); try! r.build(.wall, at: s); walls += 1 }
        #expect(walls == 404 && r.isSound)
    }
    /// The Keep alone holds enough for every price of its level, whatever stores were built.
    @Test func noPriceIsHigherThanTheKeepHolds() {
        for level in 1...Rules.top {
            let room = Kind.holds(.keep, level)
            var prices = Kind.buildings.filter { $0 != .keep && $0.count(keep: level) > 0 }.flatMap { k in (1...k.top(keep: level)).map(k.price) }
            if level < Rules.top { prices.append(Kind.keep.price(level + 1)); prices.append(Kind.wallSteps[level]) }
            prices += (1...level).map(Troop.rankPrice)
            for p in prices { #expect(p.stone <= room && p.honey <= room) }
        }
    }
    @Test func theFirstArmyComesFromTheHiveAlone() {
        var r = Realm(), clock = 0.0
        while r.whyNotTrain(.spear) == nil { try! r.train(.spear) }
        while r.army[.spear] > 0 { r.dismiss(.spear) }
        // All the honey is gone, and no troops
        r = Realm()
        let b = Battle(Setup(base: Campaign.villages[0].base, army: Army(), ranks: r.ranks, helpLevel: 1))
        let isBegun = r.begin(.village(1), b)
        #expect(!isBegun)
        while r.whyNotBuild(.hive) == nil, let s = placed(r, .hive) { try! r.build(.hive, at: s) }
        r.pass(to: clock)
        clock += 120
        let had = r.honey
        r.pass(to: clock)
        #expect(r.honey - had == r.honeyFlow * 2 && r.honey - had >= Troop.spear.price * 12)
    }
    @Test func timeAndClocks() {
        var r = Realm()
        let none = r.pass(to: 1000)
        #expect(none == Realm.Passed())
        let a = r.pass(to: 1060)
        #expect(a.stone == r.stoneFlow && a.honey == r.honeyFlow)
        // Set back: nothing is gained or lost
        let before = r
        let back = r.pass(to: 10)
        #expect(back.seconds == 0 && r.stone == before.stone && r.honey == before.honey)
        let odd = [r.pass(to: .nan), r.pass(to: .infinity)]
        #expect(odd.allSatisfy { $0.seconds == 0 })
        // Far forward: at most what the stores hold
        let far = r.pass(to: 1e12)
        #expect(far.seconds == Realm.mostAway && r.stone == r.stoneRoom && r.honey == r.honeyRoom && r.isSound)
        // Many small steps bring as much as one large one
        var s = Realm(), t = Realm()
        s.pass(to: 0); t.pass(to: 0)
        for n in 1...600 { s.pass(to: Double(n) / 10) }
        t.pass(to: 60)
        #expect(abs(s.stone - t.stone) <= 1 && abs(s.honey - t.honey) <= 1)
    }
    /// A raised Keep holds more and a raised quarry brings more from the moment they are ready, also when nobody looks.
    @Test(arguments: [Kind.keep, .quarry, .hive]) func timeAwayBringsAsMuchAsTimeSpentHere(_ k: Kind) throws {
        var r = Realm()
        r.pass(to: 0); r.pass(to: Realm.mostAway)
        if k != .keep { try r.raise(1); r.finishJobs() }
        let id = try #require(r.base.buildings.first { $0.kind == k }?.id)
        try r.raise(id)
        let end = Int(r.jobs[0].left) + (k == .keep ? 1200 : 240) // Before the stores are full again, where only the flow counts
        var away = r, here = r
        let p = away.pass(to: Realm.mostAway + Double(end))
        for n in 1...end { here.pass(to: Realm.mostAway + Double(n)) }
        #expect(away.jobs.isEmpty && here.jobs.isEmpty && away.base == here.base && p.done == [.building(id)])
        #expect(abs(away.stone - here.stone) <= 1 && abs(away.honey - here.honey) <= 1)
        #expect(p.stone == away.stone - r.stone && p.honey == away.honey - r.honey && p.seconds == Double(end))
    }
    @Test func buildingAndMoving() throws {
        var r = Realm(), clock = 0.0
        r.pass(to: clock)
        refused(Realm.Refusal.place) { try r.build(.nest, at: Spot(14, 14)) }
        refused(Realm.Refusal.place) { try r.build(.nest, at: Spot(2, 14)) }
        refused(Realm.Refusal.count) { try r.build(.keep, at: Spot(5, 5)) }
        let had = r.stone, id = try r.build(.nest, at: Spot(5, 5))
        #expect(r.stone == had - 90 && r.base.building(id)?.level == 1)
        try r.move(id, to: Spot(6, 5))
        refused(Realm.Refusal.place) { try r.move(id, to: Spot(13, 13)) }
        #expect(r.base.building(id)?.at == Spot(6, 5))
        refused(Realm.Refusal.keep(2)) { try r.raise(id) }
        r.rest(&clock)
        try r.raise(1)
        #expect(r.crewsFree == 1 && r.level == 1 && true)
        refused(.unknown) { try r.raise(1) }
        clock += Double(Kind.keep.price(2).time)
        let done = r.pass(to: clock).done
        #expect(done == [.building(1)] && r.level == 2 && r.jobs.isEmpty)
        // Walls cost and give back the same
        let stone = r.stone
        try r.build(.wall, at: Spot(4, 20)); try r.build(.wall, at: Spot(4, 21))
        r.removeWall(Spot(4, 20)); r.removeWall(Spot(4, 20)); r.removeWall(Spot(9, 9))
        #expect(r.stone == stone - Realm.wallPrice && r.base.walls == [Spot(4, 21)])
    }
    @Test func aPlanIsTakenWholeOrNotAtAll() throws {
        var r = Realm()
        try r.build(.wall, at: Spot(4, 20)); try r.build(.wall, at: Spot(4, 21))
        var plan = r.base
        plan.buildings[1].at = Spot(4, 4)
        plan.walls = [Spot(5, 5 + 3)]
        let stone = r.stone
        try r.take(plan: plan)
        #expect(r.base.buildings == plan.buildings && r.stone == stone + Realm.wallPrice)
        let good = r
        for spoil in [{ (b: inout Base) in _ = b.buildings.removeLast() }, { $0.buildings[0].kind = .hive }, { $0.buildings[1].at = Spot(14, 14) }, { $0.walls = [Spot(4, 9), Spot(4, 10)] }, { $0.wallLevel = 1; $0.buildings[1].id = 77 }] as [(inout Base) -> Void] {
            var p = r.base
            spoil(&p)
            refused(Realm.Refusal.unknown) { try r.take(plan: p) }
            #expect(r == good)
        }
        var walled = r.base
        walled.wallLevel = 8
        try r.take(plan: walled)
        #expect(r.base.wallLevel == 1)
        // Levels are not places: what was raised meanwhile stays as it is, and a plan raises nothing
        var other = r.base
        other.buildings[0].level = 5
        try r.take(plan: other)
        #expect(r.level == 1)
    }
    /// Numbers that no game writes are damage, not a crash.
    @Test func oddNumbersInAFileAreDamage() throws {
        var r = Realm()
        try r.train(.spear)
        let b = Battle(r.setup(.village(1))!)
        let isBegun = r.begin(.village(1), b)
        #expect(isBegun)
        let good = String(decoding: try sorted.encode(r), as: UTF8.self)
        func isTaken(_ from: String, _ to: String) -> Bool {
            let text = good.replacingOccurrences(of: from, with: to, options: .regularExpression)
            #expect(text != good, "\(from)")
            return (try? JSONDecoder().decode(Realm.self, from: Data(text.utf8))).map(\.isSound) ?? false
        }
        #expect((try? JSONDecoder().decode(Realm.self, from: Data(good.utf8)))?.isSound == true)
        for n in [Int.max, Int.min, -1, 1 << 40] {
            for key in ["x", "y", "held", "fell", "stone", "honey", "level", "wallLevel", "step", "might", "helpLevel", "battles", "nextID"] where good.contains("\"\(key)\":") { #expect(!isTaken("\"\(key)\":-?[0-9]+", "\"\(key)\":\(n)"), "\(key) \(n)") }
            var c = b
            let places = [c.give(.land(.spear), x: n, y: n), c.give(.help(.balm), x: n, y: n), c.give(.land(.spear), x: 0, y: n)]
            #expect(places[0] == .place && places[1] != nil && places[2] == .place)
            #expect(!Realm.Target.village(n).isSound && !Realm.Target.endless(number: n, strength: 1).isSound && Realm().setup(.village(n)) == nil)
        }
    }
    @Test func aRamOpensAWallOfItsOwnRank() { for n in 1...Rules.top { #expect(Troop.ram.harm(n) >= Kind.wall.health(n)) } }
    @Test func aRaidPaysOnceAndTroopsComeHome() throws {
        var r = Realm()
        for _ in 0..<10 { try r.train(.spear) }
        try r.train(.slinger)
        let army = r.army, s = try #require(r.setup(.village(1)))
        var b = Battle(s)
        // Only looking costs nothing
        #expect(r.raid == nil && r.army == army)
        for _ in 0..<9 { b.give(.land(.spear), x: 5500, y: 15_500) }
        let isBegun = r.begin(.village(1), b)
        #expect(isBegun && r.army.isEmpty && r.last == army && r.isSound)
        let isTwice = r.begin(.village(1), b)
        #expect(!isTwice)
        refused(Realm.Refusal.busy) { try r.train(.spear) }
        let early = r.settle(b)
        #expect(early == nil)
        while !b.isOver { b.advance() }
        r.note(b)
        // Saved, read, and settled from the replay alone
        var read = try JSONDecoder().decode(Realm.self, from: sorted.encode(r))
        #expect(read == r && read.isSound)
        let again = read.raid!.replay.battle(at: read.raid!.replay.step), before = read
        let settled = read.settle(again), report = try #require(settled)
        #expect(report.outcome.isWin && report.newStars == report.outcome.stars && read.starCount(1) == report.newStars && read.isOpen(2) && !read.isOpen(3))
        #expect(read.army == b.home && read.army[.slinger] == 1 && read.army[.spear] <= 10)
        #expect(read.stone == before.stone + report.won.stone + report.gift.stone && read.honey == before.honey + report.won.honey + report.gift.honey)
        #expect(read.isSound || read.stone > read.stoneRoom)
        let after = read
        let second = read.settle(again)
        #expect(second == nil && read == after)
    }
    @Test func aRaidGoesOnAtTheSameStep() throws {
        var r = Realm()
        for _ in 0..<12 { try r.train(.spear) }
        var b = Battle(r.setup(.village(1))!)
        for n in 0..<6 { b.give(.land(.spear), x: 5500, y: 12_500 + n * 700) }
        r.begin(.village(1), b)
        for _ in 0..<137 { b.advance() }
        b.give(.land(.spear), x: 25_500, y: 8500)
        r.note(b)
        let read = try JSONDecoder().decode(Realm.self, from: sorted.encode(r))
        var on = read.raid!.replay.battle(at: read.raid!.replay.step)
        #expect(on.print == b.print && on.orders == b.orders && !on.isOver)
        while !b.isOver { b.advance(); on.advance() }
        #expect(on.print == b.print)
    }
    @Test func aRaidByOtherRulesGivesTheTroopsBack() throws {
        var r = Realm()
        for _ in 0..<12 { try r.train(.spear) }
        let army = r.army
        var b = Battle(r.setup(.village(1))!)
        b.give(.land(.spear), x: 5500, y: 12_500)
        r.begin(.village(1), b)
        let isBack = r.callBackOldRaid()
        #expect(!isBack)
        let text = String(decoding: try sorted.encode(r), as: UTF8.self).replacingOccurrences(of: "\"rules\":\(Rules.version)", with: "\"rules\":0")
        var old = try JSONDecoder().decode(Realm.self, from: Data(text.utf8))
        #expect(old.isSound)
        let isHome = old.callBackOldRaid()
        #expect(isHome && old.army == army && old.raid == nil && old.isSound)
    }
    @Test func raidersTakeLittleAndNeverMoreThanThereIs() throws {
        var held = 0, fell = 0
        for n in 0..<40 {
            var r = Realm(), clock = 0.0
            r.pass(to: clock)
            r.rest(&clock)
            if n % 2 == 0 { for x in [10, 14, 18] where r.extra(.nest) == 0 { _ = try? r.build(.nest, at: Spot(x, 10)) }; try r.raise(1); r.finishJobs(); r.rest(&clock); _ = try? r.build(.thrower, at: Spot(18, 10)); if r.extra(.nest) == 0 { _ = try? r.build(.nest, at: Spot(10, 21)) }; r.rest(&clock); for b in r.base.buildings where b.level == 1 { try r.raise(b.id); r.finishJobs(); r.rest(&clock) } }
            let before = r, begun = r.beginAttack(UInt64(n)), whole = try #require(begun), twice = r.beginAttack(1)
            #expect(twice == nil && r.isSound && r.army == before.army)
            // Left in the middle, it goes on where it was
            r.note(step: 200)
            var read = try JSONDecoder().decode(Realm.self, from: sorted.encode(r))
            #expect(read.isSound && read.raid?.replay.step == 200 && read.attack!.battle(at: 5000).print == whole.battle(at: 5000).print)
            let settled = read.settleAttack(), report = try #require(settled), again = read.settleAttack()
            #expect(report.lost.stone * 10 <= before.stone && report.lost.honey * 10 <= before.honey && read.base == before.base && again == nil && read.untilAttack >= 480)
            if report.outcome.keep { fell += 1; #expect(read.heat < before.heat && report.gift.isEmpty) } else { held += 1; #expect(read.heat > before.heat && report.lost.isEmpty && read.stone >= before.stone) }
        }
        #expect(held > 5 && fell > 5, "\(held) held, \(fell) fell")
    }
    @Test func raidersWaitForPlayAndKeepTwo() throws {
        var r = Realm()
        let isEarly = r.play(1e6)
        #expect(!isEarly)
        var clock = 0.0
        r.rest(&clock)
        try r.raise(1)
        r.finishJobs()
        var n = 0
        while !r.play(1) { n += 1; if n > 5000 { break } }
        #expect((500...700).contains(n))
        r.sendRaidersAway(5)
        let isAgain = r.play(1)
        #expect(r.untilAttack >= 478 && !isAgain)
    }
    /// Any order of any steps: nothing is made or lost but by the known ways, and the village stays possible.
    @Test func anyStepsKeepTheBooks() async {
        let bad = await both((0..<16).map { UInt64($0) }) { start -> String? in
            var r = Realm(), d = Dice(start), clock = 1000.0, log = ""
            r.pass(to: clock)
            for n in 0..<1500 {
                let s0 = r.stone, h0 = r.honey, room = r.army.room, old = r
                var ds = 0, dh = 0
                func price(_ p: Kind.Price) { ds -= p.stone; dh -= p.honey }
                switch d.below(16) {
                case 0, 1, 2: clock += Double(d.below(400)); let p = r.pass(to: clock); ds += p.stone; dh += p.honey
                case 3, 4: let k = Kind.allCases[d.below(15)]; let p = r.price(k), all = r.base.grid.squares; if (try? r.build(k, at: Spot(all.lowerBound + d.below(all.count), all.lowerBound + d.below(all.count)))) != nil { price(p) }
                case 5, 6: let b = r.base.buildings[d.below(r.base.buildings.count)]; if (try? r.raise(b.id)) != nil { price(b.kind.price(b.level + 1)) }
                case 7: let b = r.base.buildings[d.below(r.base.buildings.count)]; try? r.move(b.id, to: Spot(d.below(32), d.below(32)))
                case 8, 9: let t = Troop.allCases[d.below(Troop.allCases.count)]; if (try? r.train(t)) != nil { dh -= t.price }
                case 10: let t = Troop.allCases[d.below(Troop.allCases.count)]; if r.army[t] > 0, r.raid == nil { dh += t.price }; r.dismiss(t)
                case 11: let t = Troop.allCases[d.below(Troop.allCases.count)], p = Troop.rankPrice(r.ranks[t.number] + 1); if (try? r.raise(t)) != nil { price(p) } else { let w = r.wallPrice; if (try? r.raiseWalls()) != nil { price(w) } }
                case 12: if let w = r.base.walls.min(), d.below(2) == 0 { r.removeWall(w); ds += 5 } else if d.below(3) == 0 { r.finishJobs() }
                case 13: let b = r.base.buildings[d.below(r.base.buildings.count)]; if let w = try? r.sell(b.id) { ds += w.stone; dh += w.honey }
                case 14: if d.below(20) == 0, let p = r.landPrice, (try? r.enlarge()) != nil { price(p) }
                default:
                    guard r.army.canFight else { break }
                    let target: Realm.Target = d.below(2) == 0 ? .village(r.nextVillage ?? 1) : .endless(number: d.below(9999) + 1, strength: r.level), had = r.army
                    var b = Battle(r.setup(target)!), c = Captain(.init(side: d.below(16), width: 4), army: b.setup.army, on: b)
                    c.lead(&b)
                    guard r.begin(target, b) else { break }
                    while !b.isOver { c.lead(&b); if !b.isOver { b.advance() } }
                    guard let o = r.settle(b) else { return "\(start): not settled" }
                    ds += o.won.stone + o.gift.stone; dh += o.won.honey + o.gift.honey
                    for t in Troop.allCases where r.army[t] > had[t] { return "\(start): troops from nothing" }
                }
                if r.stone != s0 + ds || r.honey != h0 + dh { return "\(start) step \(n): \(r.stone - s0) stone for \(ds), \(r.honey - h0) honey for \(dh)" }
                if !r.isSound { return "\(start) step \(n): not sound, room \(room), before \(old.isSound) \(log)" }
                log = "\(n)"
            }
            return nil
        }.compactMap { $0 }
        #expect(bad == [])
    }
    @Test func theElderSaysOnlyWhatCanBeDone() throws {
        var r = Realm(), clock = 0.0, raids = 0, isDone = false
        r.pass(to: clock)
        for _ in 0..<12_000 {
            clock += 20
            r.pass(to: clock)
            switch r.advice.what {
            case .build(let k): guard let s = placed(r, k) else { Issue.record("no room for \(k)"); return }; try r.build(k, at: s)
            case .raise(let id): try r.raise(id)
            case .walls: try r.raiseWalls()
            case .land: try r.enlarge()
            case .train: while (try? r.train(r.knows(.bull) && r.army[.bull] < 4 ? .bull : .slinger)) != nil {}
            case .smith: if let t = Troop.allCases.first(where: { r.whyNotRaise($0) == nil && r.army[$0] > 0 }) { try! r.raise(t) }
            case .raid(let n):
                #expect(n == 0 || r.isOpen(n))
                raids += 1
                // A player who has little luck: every third raid brings what lies in it
                if raids % 3 == 0 { clock += 600; r.pass(to: clock) }
                while r.army.count > 0 { for t in Troop.allCases { r.dismiss(t) } }
                clock += 60
            case .wait: break
            }
            if r.level == Rules.top { isDone = true; break }
        }
        #expect(isDone && r.isSound, "Keep \(r.level)")
    }
    @Test func impossibleVillagesAreNotTaken() throws {
        let good = String(decoding: try sorted.encode(Realm()), as: UTF8.self)
        func read(_ a: String, _ b: String) -> Bool? { #expect(good.contains(a), "\(a)"); return (try? JSONDecoder().decode(Realm.self, from: Data(good.replacingOccurrences(of: a, with: b).utf8)))?.isSound }
        #expect(read("\"stone\":320", "\"stone\":320") == true)
        #expect(read("\"stone\":320", "\"stone\":-1") == false)
        #expect(read("\"stone\":320", "\"stone\":99999999999") == false)
        #expect(read("\"heat\":55", "\"heat\":5500") == false)
        #expect(read("\"kind\":\"quarry\"", "\"kind\":\"kite\"") == false)
        #expect(read("\"kind\":\"quarry\"", "\"kind\":\"moon\"") == nil)
        #expect(read("\"kind\":\"keep\"", "\"kind\":\"hut\"") == false)
        #expect(read("\"walls\":[]", "\"walls\":[500,-3]") == false)
        #expect(read("\"walls\":[]", "\"walls\":[\(16 * 32 + 16)]") == false)
        #expect(read("\"ranks\":[1,1,1,1,1,1,1,1,1,1,1,1]", "\"ranks\":[1,1]") == false)
        #expect(read("\"ranks\":[1,1,1,1,1,1,1,1,1,1,1,1]", "\"ranks\":[9,1,1,1,1,1,1,1,1,1,1,1]") == false)
        #expect(read("\"army\":{\"helps\":[0,0,0],\"troops\":[0,", "\"army\":{\"helps\":[0,0,0],\"troops\":[400,") == false)
        #expect(read("\"army\":{\"helps\":[0,0,0]", "\"army\":{\"helps\":[]") == false)
    }
}

@Suite struct FileTests {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("novrin-clan-keep-test-\(UUID().uuidString)")
    private func names() -> [String] { ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).filter { !$0.hasPrefix(".") }.sorted() }
    private func write(_ text: String, _ name: String) throws { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); try Data(text.utf8).write(to: folder.appendingPathComponent(name)) }
    private func shelf() -> Shelf<Realm> { Shelf(folder: folder, name: "village", copies: 3) }
    private func clean() { try? FileManager.default.removeItem(at: folder) }

    @Test func savedAndReadAgain() throws {
        defer { clean() }
        let s = shelf()
        #expect(s.load(isSound: \.isSound) == (nil, []))
        var r = Realm()
        try r.train(.spear)
        try s.save(r)
        #expect(shelf().load(isSound: \.isSound) == (r, []))
        #expect((try FileManager.default.attributesOfItem(atPath: folder.appendingPathComponent("village.json").path)[.posixPermissions] as? Int) == 0o600)
    }
    @Test func aDamagedVillageComesBackFromAnOlderCopy() throws {
        defer { clean() }
        var r = Realm()
        try r.train(.spear)
        let s = shelf()
        _ = s.load()
        try s.save(r)
        // The next start makes a copy before its first change
        let t = shelf()
        _ = t.load()
        var later = r
        try later.train(.spear)
        try t.save(later)
        #expect(names() == ["village older 1.json", "village.json"])
        try write("{\"version\":1,\"content\":{\"stone\":", "village.json")
        let u = shelf(), got = u.load(isSound: \.isSound)
        #expect(got.value == r && got.troubles == [.damaged(kept: "village damaged 1.json", older: "village older 1.json")])
        try u.save(r)
        #expect(names() == ["village damaged 1.json", "village older 1.json", "village.json"])
        // Not possible by the rules counts as damaged, too
        try write(String(decoding: Data(contentsOf: folder.appendingPathComponent("village.json")), as: UTF8.self).replacingOccurrences(of: "\"heat\":55", with: "\"heat\":-5"), "village.json")
        #expect(shelf().load(isSound: \.isSound).troubles == [.damaged(kept: "village damaged 2.json", older: "village older 1.json")])
    }
    /// Beside a newer file, or one that cannot be read, this version goes on from its own newest copy, not from nothing.
    @Test func olderCopiesAreUsedBesideAFileThatStays() throws {
        defer { clean() }
        var r = Realm()
        try r.train(.spear)
        let s = shelf(); _ = s.load(); try s.save(r)
        let t = shelf(); _ = t.load(); try t.save(r)
        try write("{\"version\":2}", "village.json")
        try write("nonsense", "village v1.json")
        let got = shelf().load(isSound: \.isSound)
        #expect(got.value == r && got.troubles == [.newer, .damaged(kept: "village v1 damaged 1.json", older: "village older 1.json")])
        #expect(try String(contentsOf: folder.appendingPathComponent("village.json"), encoding: .utf8) == "{\"version\":2}")
        try FileManager.default.removeItem(at: folder.appendingPathComponent("village v1 damaged 1.json"))
        #expect(shelf().load(isSound: \.isSound).troubles == [.newer, .older("village older 1.json")])
        // Playing on beside it never uses up the copies of the other version
        let old = try Data(contentsOf: folder.appendingPathComponent("village older 1.json"))
        for _ in 0..<5 {
            for f in names() { try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -3600)], ofItemAtPath: folder.appendingPathComponent(f).path) }
            let u = shelf(); _ = u.load(isSound: \.isSound); try u.save(Realm())
        }
        #expect(names() == ["village older 1.json", "village v1 older 1.json", "village v1 older 2.json", "village v1 older 3.json", "village v1.json", "village.json"])
        #expect(try Data(contentsOf: folder.appendingPathComponent("village older 1.json")) == old)
    }
    @Test func copiesMoveOnlyAfterTenMinutes() throws {
        defer { clean() }
        for n in 0..<6 {
            let s = shelf()
            _ = s.load()
            var r = Realm()
            for _ in 0..<n { try r.train(.spear) }
            try s.save(r)
            #expect(names().count <= 2)
        }
        // As if they were older
        for n in 0..<5 {
            for f in names() { try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -3600)], ofItemAtPath: folder.appendingPathComponent(f).path) }
            let s = shelf()
            _ = s.load()
            try s.save(Realm())
            #expect(names().count == min(4, n + 3))
        }
        #expect(names() == ["village older 1.json", "village older 2.json", "village older 3.json", "village.json"])
    }
    @Test func aNewerVillageIsNotTouched() throws {
        defer { clean() }
        let newer = "{\"version\":2,\"content\":{\"gold\":7}}"
        try write(newer, "village.json")
        let s = shelf()
        #expect(s.load(isSound: \.isSound) == (nil, [.newer]))
        var r = Realm()
        try s.save(r)
        try r.train(.spear)
        try s.save(r)
        #expect(try String(contentsOf: folder.appendingPathComponent("village.json"), encoding: .utf8) == newer)
        #expect(shelf().load(isSound: \.isSound) == (r, [.newer]))
        // The newer one is gone: what was kept beside it is taken
        try FileManager.default.removeItem(at: folder.appendingPathComponent("village.json"))
        #expect(shelf().load(isSound: \.isSound).value == r)
    }
    @Test func whatCannotBeReadIsNotOverwritten() throws {
        defer { clean() }
        try FileManager.default.createDirectory(at: folder.appendingPathComponent("village.json"), withIntermediateDirectories: true)
        let s = shelf()
        let got = s.load(isSound: \.isSound)
        #expect(got.value == nil && !got.troubles.isEmpty)
        try s.save(Realm())
        var isFolder: ObjCBool = false
        #expect(FileManager.default.fileExists(atPath: folder.appendingPathComponent("village.json").path, isDirectory: &isFolder) && isFolder.boolValue)
        #expect(shelf().load(isSound: \.isSound).value == Realm())
    }
    @Test func onlyOneAppAtATime() {
        defer { clean() }
        var a = Lock(folder: folder)
        #expect(a != nil && Lock(folder: folder) == nil)
        a = nil
        #expect(Lock(folder: folder) != nil)
    }
    @Test func soundsAreQuietAndWhole() {
        for s in Sound.allCases {
            let w = s.wave
            #expect(!w.isEmpty && w.allSatisfy { $0.isFinite && abs($0) <= 0.75 } && abs(w.last!) < 0.01, "\(s) \(w.map(abs).max()!)")
            #expect(s.file.count == 44 + w.count * 2)
        }
    }
    @Test func replaysAreFewAndOnlyOnce() {
        var c = Chronicle(), r = Realm()
        for _ in 0..<12 { try! r.train(.spear) }
        var b = Battle(r.setup(.village(1))!)
        b.give(.land(.spear), x: 5500, y: 12_500)
        r.begin(.village(1), b)
        while !b.isOver { b.advance() }
        let report = r.settle(b)!
        for n in 0..<30 { c.add(report, Replay(b), date: Double(n)); c.add(report, Replay(b), date: Double(n)) }
        #expect(c.entries.count == 20 && c.entries[0].date == 29 && c.isSound)
    }
}
private func == (a: (value: Realm?, troubles: [Trouble]), b: (Realm?, [Trouble])) -> Bool { a.value == b.0 && a.troubles == b.1 }
