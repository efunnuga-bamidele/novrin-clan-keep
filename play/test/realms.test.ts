import assert from "node:assert/strict"
import { readFileSync, writeFileSync } from "node:fs"
import { test } from "node:test"
import { Spot } from "../src/core/Base.ts"
import { Captain } from "../src/core/Captain.ts"
import { Campaign } from "../src/core/Campaign.ts"
import { Site, type Cost } from "../src/core/Country.ts"
import { Age, Duty, Law } from "../src/core/Living.ts"
import { Festival, Realm, Refusal, Refused, type RealmJSON, type Report, type Target } from "../src/core/Realm.ts"
import { Help, Kind, Rules, Troop, type Price } from "../src/core/Rules.ts"
import { Lane, Vehicle } from "../src/core/Trade.ts"
import { Goods, Ground } from "../src/core/Traits.ts"

// Written by `KeepLab golden` on the Mac: villages lived through by the same actions. After each action everything must be the same.
type State = Record<string, unknown>
type Step = { act: string, out: string, seen: number, change: State }
const book: { name: string, start: State, steps: Step[] }[] = JSON.parse(readFileSync(new URL("golden/realms.json", import.meta.url), "utf8"))

const purse = (p: { stone: number, honey: number }) => `${p.stone}/${p.honey}`
const each = (g: Partial<Record<Goods, number>>) => Goods.allCases.map(x => g[x] ?? 0).join(",")
const report = (x: Report | undefined) => x ? `${x.id} won ${purse(x.won)} left ${purse(x.left)} gift ${purse(x.gift)} lost ${purse(x.lost)} stars ${x.newStars} home ${x.home.count} share ${x.outcome.share}` : "none"

/** The same words as in macos/Sources/KeepLab/Villages.swift. */
class Player {
    realm: Realm
    now = 1_799_000_000
    constructor(realm: Realm) { this.realm = realm }
    act(line: string): string {
        try { return this.work(line.split(" ")) ?? "ok" } catch (e) { if (e instanceof Refused) return Refusal.text(e.why); throw e }
    }
    private work(w: string[]): string | void {
        const r = this.realm, n = (i: number) => Number(w[i]), at = (i: number) => Spot.at(n(i), n(i + 1))
        const goods = (i: number) => Goods.allCases.find(g => g === w[i]), target = (i: number): Target => w[i] === "village" ? { is: "village", n: n(i + 1) } : { is: "endless", number: n(i + 1), strength: n(i + 2) }
        switch (w[0]) {
            case "build": return String(r.build(w[1] as Kind, at(2)))
            case "raise": return r.raise(n(1))
            case "rank": return r.raiseTroop(w[1] as Troop)
            case "walls": return r.raiseWalls()
            case "move": return r.move(n(1), at(2))
            case "turn": {
                const b = r.base.copy(), over = (s: Set<number>) => new Set([...s].map(k => Spot.keyAt(31 - Spot.of(k).x, Spot.of(k).y)))
                for (const x of b.buildings) x.at = Spot.at(32 - x.at.x - Kind.size(x.kind), x.at.y)
                b.walls = over(b.walls); b.live = over(b.live)
                if (b.walls.size > 0 && n(1) > 0) { const s = Math.min(...b.walls); b.walls.delete(s); b.live.delete(s) }
                return r.take(b)
            }
            case "sell": return purse(r.sell(n(1)))
            case "unwall": return r.removeWall(at(1))
            case "lay": return r.lay(w[1] as Ground, at(2))
            case "clear": return r.clear(at(1))
            case "enlarge": return r.enlarge()
            case "hire": return r.hire()
            case "train": return r.train(w[1] as Troop | Help)
            case "dismiss": return r.dismiss(w[1] as Troop | Help)
            case "again": return String(r.trainAgain())
            case "market": return n(3) === 0 ? r.sellGoods(goods(1)!, n(2)) : r.buyGoods(goods(1)!, n(2))
            case "send": return String(r.send(n(1), n(2), goods(3)!, goods(4)))
            case "stop": return r.stop(n(1))
            case "found": return r.found(w[1] as Site)
            case "grow": return r.raiseTown(w[1] as Site)
            case "join": return r.join(w[1] as Site, w[2] as Lane)
            case "law": return r.toggle(w[1] as Law)
            case "pass": {
                this.now += n(1)
                const p = r.pass(this.now)
                return `${p.done.length} ${purse(p)} ${each(p.goods)} ${p.coins} ${p.age ?? "-"}`
            }
            case "finish": return String(r.finishJobs().length)
            case "play": return String(r.play(n(1)))
            case "away": return r.sendRaidersAway(BigInt(w[1]))
            case "attack": { const a = r.beginAttack(BigInt(w[1])); return a ? `${a.step} ${a.orders.length}` : "none" }
            case "watch": return r.noteStep(n(1))
            case "defend": return report(r.settleAttack())
            case "launch": { const t = target(3), s = r.setup(t); return s ? String(r.begin(t, Captain.fight(s, { side: n(1), width: n(2) }))) : "none" }
            case "return": {
                if (!r.raid || r.raid.target.is === "home") return "none"
                const b = r.raid.replay.battle(Rules.longest)
                r.note(b)
                return report(r.settle(b))
            }
            case "festival": return String(r.syncFestival(this.now))
            case "claim": return String(r.claimFestival(n(1)))
            default: throw new Error(w.join(" "))
        }
    }
}
/** All that the village answers when it is asked, line by line as on the Mac. */
function told(r: Realm): string {
    const no = (x: Refusal | undefined) => x ? Refusal.text(x) : "yes", price = (p: Price) => `${p.stone}/${p.honey}/${p.time}/${each(p.goods)}`, o: string[] = []
    o.push(`${r.level} ${r.stoneRoom} ${r.honeyRoom} ${r.stoneFlow} ${r.honeyFlow} ${r.troopRoom} ${r.helpRoom} ${r.topRank} ${r.crews} ${r.crewsFree} ${r.worksDone} ${r.skill} ${r.time(1000)} ${r.allStars} ${r.nextVillage ?? 0}`)
    o.push(`${r.homes} ${r.people} ${r.allPeople} ${r.age} ${r.isFed} ${r.joy} ${r.workPlaces} ${r.power.made} ${r.power.used} ${r.pace} ${r.hungerTenths} ${r.coinFlow} ${r.coins} ${r.goodsRoom} ${r.lawRoom} ${r.roads}`)
    o.push([no(r.whyNotHire), no(r.whyNotEnlarge), no(r.whyNotRaiseWalls), r.advice.text].join("|"))
    for (const c of [...r.joyCauses, ...r.paceCauses]) o.push(`${c.name} ${c.has} ${c.most} ${c.help}`)
    for (const a of Age.allCases) for (const x of r.needs(a)) o.push(`${x.text} ${x.has} ${x.of}`)
    for (const k of Kind.allCases) o.push(`${k} ${r.extra(k)} ${price(r.price(k))} ${no(r.whyNotBuild(k))}`)
    for (const b of r.base.buildings) {
        const x = r.work(b), what = "goods" in x ? " " + x.goods : "way" in x ? " " + x.way : "", p = Realm.worth(b)
        o.push(`${b.id} ${no(r.whyNotRaise(b.id))} ${no(r.whyNotSell(b.id))} ${x.is}${what}${"n" in x ? " " + x.n : ""} ${purse(p)} ${each(p.goods)} ${r.vehicles(b.id)} ${r.journey(b.id, 7)} ${r.journey(b.id, 1)}`)
    }
    for (const t of Troop.allCases) o.push(`${t} ${no(r.whyNotTrain(t))} ${no(r.whyNotRaiseTroop(t))}`)
    for (const h of Help.allCases) o.push(`${h} ${no(r.whyNotTrain(h))}`)
    for (const g of Goods.allCases) o.push(`${g} ${r.have(g)} ${r.flow(g)} ${r.pays(g, 7)} ${r.asks(g, 7)} ${r.mood(g)} ${no(r.whyNotSellGoods(g, 5))} ${no(r.whyNotBuyGoods(g, 5))}`)
    for (const s of Site.allCases) { const t = r.town(s); o.push(`${s} ${no(r.whyNotFound(s))} ${no(r.whyNotRaiseTown(s))} ${Lane.allCases.map(w => no(r.whyNotJoin(s, w))).join("|")} ${t ? r.isJoined(t) : false}`) }
    for (const x of r.routes) o.push(`${x.id} ${r.isFull(x)} ${r.gain(x.gives, 50, x.village, x.wants)}`)
    for (const g of Goods.allCases) o.push(`${r.gain(g, 50, 3, undefined)} ${r.gain(g, 50, 12, "bread")}`)
    o.push(Campaign.villages.map(v => r.isOpen(v.id)).join(" "))
    o.push(`${r.festivalProgress(0)} ${r.festivalProgress(1)} ${r.festivalProgress(2)} ${r.festival ? Festival.name(r.festival) : "-"} ${r.untilAttack === 0}`)
    return o.join("\n")
}
const print32 = (s: string) => new TextEncoder().encode(s).reduce((h, c) => Math.imul(h ^ c, 16_777_619), 2_166_136_261 | 0) >>> 0

/** As the file holds it. What Swift writes in any order is sorted, and the land lies open. */
function plain(r: Realm): State {
    const { base, ...j } = JSON.parse(JSON.stringify(r))
    j.life?.laws.sort((a: number, b: number) => a - b)
    j.festival?.claimed.sort((a: number, b: number) => a - b)
    for (const k in base) j["base." + k] = base[k]
    return j
}
function realm(s: State): Realm {
    const j: State = {}, base: State = {}
    for (const k in s) if (k.startsWith("base.")) base[k.slice(5)] = s[k]; else j[k] = s[k]
    return Realm.from(structuredClone({ ...j, base }) as unknown as RealmJSON)
}
/** The first place where two differ. A value that is missing is not the same as one that is null. */
function differs(mac: unknown, here: unknown, path = ""): string | undefined {
    if (Object.is(mac, here)) return undefined
    if (typeof mac !== "object" || typeof here !== "object" || !mac || !here || Array.isArray(mac) !== Array.isArray(here)) return `${path}: ${JSON.stringify(mac)} on the Mac, ${JSON.stringify(here)} here`
    for (const k of new Set([...Object.keys(mac), ...Object.keys(here)])) { const d = differs((mac as State)[k], (here as State)[k], path ? `${path}.${k}` : k); if (d) return d }
    return undefined
}

test("the world's tables", () => {
    const levels = [1, 2, 3, 4, 5, 6, 7, 8], cost = (c: Cost) => `${purse(c.price)}/${each(c.price.goods)}/${c.coins}`
    assert.deepEqual([
        ...Age.allCases.map(a => `${a} ${Age.name(a)} ${Age.gift(a)} ${Age.next(a) ?? "-"}`),
        ...Law.allCases.map(l => `${l} ${Law.name(l)} ${Law.about(l)}`),
        ...Lane.allCases.map(w => `${w} ${Lane.name(w)} ${Lane.missing(w)}`),
        ...Site.allCases.map(s => `${s} ${Site.name(s)} ${Site.about(s)} ${levels.map(l => cost(Site.price(s, l))).join(" ")} ${Lane.allCases.map(w => cost(Site.wayPrice(s, w))).join(" ")}`),
        ...Kind.allCases.flatMap(k => levels.map(l => { const v = Vehicle.of(k, l); return `${k} ${l} ${Duty.homes(k, l)} ${Duty.places(k, l)} ${Duty.serves(k, l)} ${Duty.power(k, l)} ${Duty.draws(k, l)} ${v ? `${Vehicle.name(v)} ${Vehicle.cargo(v)} ${Vehicle.speed(v)}` : "-"}` })),
    ], JSON.parse(readFileSync(new URL("golden/world.json", import.meta.url), "utf8")))
})

const reached = new Set<string>(), written: unknown[] = []
for (const { name, start, steps } of book) test(`village ${name}`, t => {
    const p = new Player(realm(start)), want = { ...start }
    assert.equal(differs(start, plain(p.realm)), undefined, `${name}, as it is read`)
    for (const [i, s] of steps.entries()) {
        const where = `${name}, action ${i} "${s.act}"`, kept = p.realm.copy(), before = JSON.stringify(kept), fed = p.realm.isFed
        assert.equal(p.act(s.act), s.out, where)
        for (const k in s.change) if (s.change[k] === null) delete want[k]; else want[k] = s.change[k]
        const is = plain(p.realm), d = differs(want, is)
        assert.ok(d === undefined, `${where}: ${d}`)
        assert.equal(JSON.stringify(kept), before, `${where}: changed a copy too`)
        assert.ok(p.realm.isSound, `${where}: not sound`)
        const says = told(p.realm)
        assert.ok(print32(says) === s.seen, `${where}: answers differ. Compare with: KeepLab told ${name} ${i} play/test/golden${process.env.TOLD ? "\n" + says : ", and TOLD=1 here"}`)
        assert.equal(told(realm(is)), says, `${where}: read again, it answers differently`)
        if (i % 10 === 0 || i === steps.length - 1) written.push(JSON.parse(JSON.stringify(p.realm)))
        // What came of it
        const w = s.act.split(" "), out = s.out.split(" ")
        if (!s.out.endsWith(".") && !["none", "false"].includes(s.out)) { reached.add(w[0]); if (["build", "lay", "join", "law"].includes(w[0])) reached.add(w[0] + " " + w[w[0] === "join" ? 2 : 1]) }
        if (w[0] === "pass" && Number(w[1]) >= 86_400 && Number(out[0]) > 1) reached.add("jobs done while away")
        if (w[0] === "pass" && fed && !p.realm.isFed) reached.add("hunger")
        if (w[0] === "defend" && s.out !== "none") reached.add(s.out.includes("lost 0/0") ? "held" : "fell")
        if (w[0] === "return" && /stars [123]/.test(s.out)) reached.add("new star")
        if ([...p.realm.base.ground.values()].includes("bridge")) reached.add("bridge")
        if ([...p.realm.base.ground.values()].includes("railBridge")) reached.add("railBridge")
    }
    t.diagnostic(`${name}: ${steps.length} actions the same`)
})
test("the actions reach everything", t => {
    assert.ok(book.length >= 12)
    const all = ["build", "build wall", "build fence", "build mine", "raise", "rank", "walls", "move", "turn", "sell", "unwall", "clear", "lay road", "lay rail", "lay water", "bridge", "railBridge", "enlarge", "hire", "train", "dismiss", "again", "market", "send", "stop", "found", "grow", "join road", "join rail", "join water", "join air", "law", "finish", "play", "away", "attack", "watch", "defend", "held", "fell", "launch", "return", "new star", "festival", "claim", "hunger", "jobs done while away", ...Law.allCases.map(l => `law ${l}`)]
    assert.deepEqual(all.filter(x => !reached.has(x)), [])
    t.diagnostic(`${book.length} villages, ${book.reduce((n, v) => n + v.steps.length, 0)} actions`)
    // For `KeepLab check`
    if (process.env.REALMS) writeFileSync(process.env.REALMS, JSON.stringify(written))
})

test("a village with more on the way than its buildings have vehicles is refused", () => {
    const b = book.find(b => b.steps.some(s => (s.change["life"] as { routes?: unknown[] } | undefined)?.routes?.length === 4))!, j = structuredClone(b.start)
    for (const s of b.steps) { for (const k in s.change) if (s.change[k] === null) delete j[k]; else j[k] = structuredClone(s.change[k]); if ((s.change["life"] as { routes?: unknown[] } | undefined)?.routes?.length === 4) break }
    const l = j["life"] as { routes: { id: number }[], lastRoute: number }
    assert.ok(realm(j).isSound)
    l.routes = Array.from({ length: 5000 }, (_, n) => ({ ...l.routes[0]!, id: n + 1 })); l.lastRoute = 5000
    assert.ok(!realm(j).isSound)
})
