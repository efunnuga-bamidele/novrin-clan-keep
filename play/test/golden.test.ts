import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import { test } from "node:test"
import { Battle, Order, Replay, Setup, type Event } from "../src/core/Battle.ts"
import { Captain } from "../src/core/Captain.ts"
import { Dice } from "../src/core/Dice.ts"
import { Help, Kind, Troop, type Price } from "../src/core/Rules.ts"
import { Goods } from "../src/core/Traits.ts"

// Written by `KeepLab golden` on the Mac. Everything must be the same to the last digit.
const book = JSON.parse(readFileSync(new URL("golden/battles.json", import.meta.url), "utf8"))
const levels = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
const cost = (p: Price) => ({ stone: p.stone, honey: p.honey, time: p.time, goods: Goods.allCases.map(g => p.goods[g] ?? 0) })
const plain = (x: unknown) => JSON.parse(JSON.stringify(x))

test("dice", () => {
    assert.equal(book.chance.length, 6)
    for (const c of book.chance) {
        const a = new Dice(BigInt(c.start)), b = a.copy(), d = a.copy(), list = Array.from({ length: 50 }, (_, n) => n)
        d.shuffle(list)
        assert.deepEqual(c.next.map(() => String(a.next())), c.next)
        assert.deepEqual(c.below.map((_: number, n: number) => b.below((n + 1) * (n + 1))), c.below)
        assert.deepEqual(list, c.shuffled)
    }
})

test("rules", () => {
    assert.deepEqual(Object.keys(book.kinds).sort(), [...Kind.allCases].sort())
    for (const k of Kind.allCases) assert.deepEqual(plain({
        name: Kind.name(k), about: Kind.about(k), group: Kind.group(k), size: Kind.size(k), first: Kind.first(k), isDefence: Kind.isDefence(k), isStore: Kind.isStore(k), isSingle: Kind.isSingle(k), isWorld: Kind.isWorld(k), needsWater: Kind.needsWater(k), isWall: Kind.isWall(k), reach: Kind.reach(k), blind: Kind.blind(k),
        health: levels.map(l => Kind.health(k, l)), count: levels.map(l => Kind.count(k, l)), top: levels.map(l => Kind.top(k, l)), harm: levels.map(l => Kind.harm(k, l)), holds: levels.map(l => Kind.holds(k, l)), holdsGoods: levels.map(l => Kind.holdsGoods(k, l)), price: levels.map(l => cost(Kind.price(k, l))),
    }), book.kinds[k], k)
    assert.deepEqual(Object.keys(book.troops).sort(), [...Troop.allCases].sort())
    for (const t of Troop.allCases) assert.deepEqual({
        name: Troop.name(t), strong: Troop.strong(t), weak: Troop.weak(t), goesFor: Troop.goesFor(t), room: Troop.room(t), price: Troop.price(t), number: Troop.number(t), school: Troop.school(t), yard: Troop.yard(t), flies: Troop.flies(t), heals: Troop.heals(t), beat: Troop.beat(t), reach: Troop.reach(t), pace: Troop.pace(t),
        health: levels.map(l => Troop.health(t, l)), harm: levels.map(l => Troop.harm(t, l)),
    }, book.troops[t], t)
    for (const h of Help.allCases) assert.deepEqual({ name: Help.name(h), about: Help.about(h), price: Help.price(h), number: Help.number(h), radius: Help.radius(h) }, book.helps[h], h)
    assert.deepEqual({ brings: levels.map(Kind.brings), room: levels.map(Kind.room), helpRoom: levels.map(Kind.helpRoom), wallSteps: Kind.wallSteps.map(cost), rankPrice: levels.map(l => cost(Troop.rankPrice(l))) }, book.common)
})

test("battles", t => {
    const seen = new Set<string>(), watch = (b: Battle) => {
        for (const e of b.events as Event[]) seen.add(e.is === "shot" ? `shot ${e.kind}` : e.is === "burst" && e.kind === "mine" ? "mine" : e.is === "hit" && e.kind === "spark" && !e.flies ? "spark" : e.is)
        for (const f of b.fighters) if (f.struck === b.step) seen.add(`struck ${f.troop}`)
        // The Sunglass tells of no shots, here and on the Mac: it grows hot
        if (!seen.has("shot sunglass") && b.pieces.some(p => p.kind === "sunglass" && p.heat > 5)) seen.add("shot sunglass")
        if (b.setup.base.grown > 0) seen.add("grown")
        if (b.setup.base.ground.size > 0) seen.add("water")
    }
    for (const g of book.fights) {
        const setup = Setup.from(g.setup), orders: Order[] = g.orders.map(Order.from), b = new Battle(setup), prints = [String(b.print)]
        assert.ok(setup.isSound, g.name)
        assert.deepEqual(plain(setup), g.setup, g.name)
        assert.deepEqual(orders.map(Order.json), g.orders)
        let given = 0
        while (!b.isOver) {
            while (given < orders.length && orders[given].step === b.step) { const o = orders[given++]; assert.equal(b.give(o.what, o.x, o.y), undefined); if (o.what.is === "help") seen.add(`help ${o.what.help}`) }
            if (!b.isOver) { b.advance(); watch(b) }
            if (b.step % 20 === 0) { prints.push(String(b.print)); assert.equal(prints.at(-1), g.prints[prints.length - 1], `${g.name}: differs between step ${b.step - 20} and ${b.step}`) }
        }
        assert.deepEqual(prints, g.prints, g.name)
        const o = b.outcome, up = (list: readonly { isUp: boolean }[]) => list.flatMap((x, n) => x.isUp ? [n] : [])
        assert.deepEqual(plain({ step: b.step, print: String(b.print), keep: o.keep, defences: o.defences, all: o.all, share: o.share, stars: o.stars, loot: o.loot, pieces: up(b.pieces), fighters: up(b.fighters), home: b.home }), g.end, g.name)
        // The same captain gives the same orders; a replay and a copy from its middle end the same
        if (g.plan) assert.deepEqual(Captain.fight(setup, g.plan).orders.map(Order.json), g.orders, g.name)
        const r = Replay.from(plain(Replay.of(b)))
        assert.ok(r.isSound && r.isCurrent)
        assert.equal(r.battle(b.step).print, b.print)
    }
    for (const k of Kind.allCases) if (Kind.arms(k) && k !== "mine") assert.ok(seen.has(`shot ${k}`), `${k} never shot`)
    for (const x of Troop.allCases) assert.ok(seen.has(`struck ${x}`), `${x} never struck`)
    for (const x of ["help balm", "help ward", "help roots", "mine", "spark", "grown", "water", "heal"]) assert.ok(seen.has(x), `no ${x}`)
    assert.ok(book.fights.length >= 60)
    t.diagnostic(`${book.fights.length} battles compared`)
})

test("a copy goes on by itself", () => {
    const g = book.fights.find((f: { name: string }) => f.name === "crowd 0"), b = new Battle(Setup.from(g.setup)), orders: Order[] = g.orders.map(Order.from)
    for (const o of orders) { while (b.step < o.step) b.advance(); b.give(o.what, o.x, o.y) }
    for (let n = 0; n < 50; n++) b.advance()
    const before = b.print, c = b.copy()
    while (!c.isOver) c.advance()
    assert.equal(b.print, before)
    while (!b.isOver) b.advance()
    assert.equal(b.print, c.print)
    assert.equal(String(b.print), g.end.print)
})

test("a step is quick", t => {
    for (const name of ["crowd 0", "crowd 1"]) {
        const g = book.fights.find((f: { name: string }) => f.name === name), setup = Setup.from(g.setup)
        let all = 0, most = 0, steps = 0
        for (let round = 0; round < 3; round++) {
            const b = new Battle(setup), c = new Captain(g.plan, setup.army, b)
            while (!b.isOver) { c.lead(b); const from = performance.now(); b.advance(); const ms = performance.now() - from; if (round > 0) { all += ms; steps++; most = Math.max(most, ms) } }
        }
        t.diagnostic(`${name}: ${setup.army.count} troops, ${setup.base.walls.size} walls, ${(all / steps).toFixed(3)} ms a step, longest ${most.toFixed(2)} ms`)
        assert.ok(all / steps < 2)
    }
})
