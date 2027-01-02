import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { test } from 'node:test'
import { Container, Texture } from 'pixi.js'
import { Base, Building, Spot } from '../src/core/Base.ts'
import { Battle, Order, Replay, Setup, type Event } from '../src/core/Battle.ts'
import { Kind } from '../src/core/Rules.ts'
import { Ground } from '../src/core/Traits.ts'
import { Fight } from '../src/ui/Fight.ts'
import { ArtNames, artSets, type Art, type Picture } from '../src/view/Art.ts'
import { Action } from '../src/view/Action.ts'
import { Blasts, bits, type Effect } from '../src/view/Blasts.ts'
import { Crowd, CrowdMap } from '../src/view/Crowd.ts'
import { Pictures, type Stage } from '../src/view/Stage.ts'
import { Turn } from '../src/view/View.ts'

const read = (f: string) => JSON.parse(readFileSync(new URL(f, import.meta.url), 'utf8')), book = read('golden/battles.json')
const names = new ArtNames(Object.fromEntries(artSets.map(s => [s, read(`../assets/art/${s}.json`)]))), picture: Picture = { texture: Texture.WHITE, box: { x: -5, y: -9, width: 10, height: 10 } }
const ready = { get: () => picture }
/** A depot at a road to the edge, a harbour at a river with a bridge, a henhouse, an airfield. */
function village(): Base {
    const b = new Base([new Building(1, 'keep', 5, Spot.at(14, 14)), new Building(2, 'depot', 1, Spot.at(8, 8)), new Building(3, 'harbour', 1, Spot.at(20, 8)), new Building(4, 'henhouse', 3, Spot.at(8, 20)), new Building(5, 'airfield', 1, Spot.at(20, 20))])
    for (let x = b.land.low; x < b.land.high; x++) b.ground.set(Spot.keyAt(x, 11), 'road')
    for (let y = b.land.low; y < b.land.high; y++) b.ground.set(Spot.keyAt(19, y), y === 11 ? 'bridge' : 'water')
    return b
}

test('a way leads from its building over its own ground to the edge, and beyond', () => {
    const b = village()
    for (const [id, lane, is] of [[2, 'road', Ground.isRoad], [3, 'water', Ground.isWater]] as const) {
        const h = b.building(id)!, w = CrowdMap.way(b, h, lane)!, edge = w.findIndex(s => !b.isLand(s))
        assert.ok(h.spots.some(s => Math.abs(s.x - w[0]!.x) + Math.abs(s.y - w[0]!.y) === 1))
        assert.ok(w.slice(0, edge).every(s => is(b.groundAt(s))))
        assert.equal(w.length - edge, 5)
        for (let i = 1; i < w.length; i++) assert.equal(Math.abs(w[i]!.x - w[i - 1]!.x) + Math.abs(w[i]!.y - w[i - 1]!.y), 1)
    }
    assert.equal(CrowdMap.way(b, b.building(2)!, 'rail'), null)
})

test('strolls stay where one may walk, also after something was built', () => {
    const b = village(), layer = new Container(), c = new Crowd(layer, n => names.has(n), ready), busy = new Set([2, 3, 5])
    c.show(b, 200, busy)
    assert.deepEqual(c.count, { walkers: 29, rides: 3 })
    const isFree = (): void => { const free = new CrowdMap(b).free; for (const s of c.places) assert.ok(free.has(Spot.key(s)), `${s.x} ${s.y}`) }
    const began = c.places.map(Spot.key)
    for (let n = 0; n < 1200; n++) { c.move(0.05); if (n % 100 === 0) isFree() }
    assert.notDeepEqual(c.places.map(Spot.key), began)
    assert.ok(c.traffic.some(t => t.gone > 0))
    b.buildings.push(new Building(6, 'park', 1, Spot.at(10, 12)))
    c.show(b, 200, new Set([3])); isFree()
    assert.equal(c.count.rides, 1)
    c.turn = new Turn(1); c.move(1)
    c.show(b, 0, new Set())
    assert.equal(c.count.walkers, 4)
    assert.equal(layer.children.length, 4)
})

test('nobody is seen before his picture is there, and keeps the old one until the next is', () => {
    const b = village(), layer = new Container()
    let isOpen = false
    const c = new Crowd(layer, n => names.has(n), { get: () => isOpen ? picture : null })
    c.show(b, 50, new Set([2])); for (let n = 0; n < 100; n++) c.move(0.1)
    assert.ok(layer.children.every(n => !n.visible))
    isOpen = true; c.move(0.01)
    assert.ok(layer.children.filter(n => n.visible).length >= c.count.walkers)
    isOpen = false; c.show(b, 50, new Set([2]), true); c.move(0.01)
    assert.ok(layer.children.filter(n => n.visible).length >= c.count.walkers)
    c.hide(true); assert.ok(layer.children.every(n => !n.visible))
})

const golden = (n: number): { setup: Setup; orders: Order[]; end: { step: number; print: string } } => { const g = book.fights[n]; return { setup: Setup.from(g.setup), orders: g.orders.map(Order.from), end: g.end } }
/** Plays the orders by hand, frame by frame. */
function play(n: number, seen: (events: readonly Event[], b: Battle) => void = () => {}, frame: (f: Fight) => void = () => {}): Fight {
    const { setup, orders } = golden(n), f = Fight.live({ is: 'practice' }, 'village', '', new Battle(setup))
    let given = 0
    const give = (): void => { while (given < orders.length && orders[given]!.step === f.battle.step) { const o = orders[given++]!; assert.equal(f.give(o.what, o.x, o.y), undefined) } }
    give(); f.isBegun = true
    for (let k = 0; k < 9000 && !f.battle.isOver; k++) { f.pass(1 / 20, (e, b) => { seen(e, b); give() }); frame(f) }
    return f
}

test('a battle is played to its end through Fight, and the replay ends the same', () => {
    for (const n of [0, 5, book.fights.length - 1]) {
        const f = play(n), { end } = golden(n)
        assert.ok(f.battle.isOver && !f.isRunning)
        assert.equal(String(f.battle.print), end.print); assert.equal(f.battle.step, end.step)
        assert.ok(f.status.isOver)
        assert.equal(f.give({ is: 'home' }), 'over')
        const r = Fight.again({ is: 'practice' }, 'village', '', Replay.of(f.battle))
        assert.equal(r.length, end.step)
        r.pass(1, () => {}); assert.equal(r.battle.step, 20)
        r.isPaused = true; r.pass(1, () => {}); assert.equal(r.battle.step, 20)
        r.isPaused = false; r.speed = 4
        let changes = 0; r.changed = () => changes++
        for (let k = 0; k < 9000 && r.isRunning; k++) r.pass(1 / 60, () => {})
        assert.equal(r.battle.print, f.battle.print)
        assert.ok(changes > 5 && changes < end.step)
        r.go(100); assert.equal(r.battle.step, 100); assert.equal(r.before.length, r.battle.fighters.length * 2)
        r.go(end.step); assert.equal(r.battle.print, f.battle.print)
    }
})

test('a battle on the field: every fallen house is hidden, nodes are used again, and nothing stays', async () => {
    const { setup } = golden(book.fights.length - 1), action = new Container(), hidden = new Set<string>()
    let turn = new Turn()
    const art = Object.assign(names, { picture: async () => picture }) as unknown as Art
    const stage: Stage = { action, crowd: action, art, onFrame() {}, get look() { return { base: setup.base, land: 'vale' as const, isLight: true, isFoe: true, turn } }, setPiece(id) { hidden.delete(id) }, hidePiece(id) { hidden.add(id) } }
    const pictures = new Pictures(art), a = new Action(stage, pictures, () => false)
    a.begin(new Battle(setup), false)
    await new Promise(go => setImmediate(go))
    assert.equal(pictures.missing, 0)
    let frames = 0
    const f = play(book.fights.length - 1, (e, b) => a.happen(e, b), f => { if (++frames === 200) turn = new Turn(1); a.draw(f.battle, f.before, f.part) })
    assert.equal(pictures.missing, 0, 'something was not asked for ahead')
    const gone = f.battle.pieces.filter(p => !p.isUp && p.kind !== 'mine').length, mines = f.battle.pieces.filter(p => p.kind === 'mine').length
    assert.ok(gone > 0); assert.equal(hidden.size, gone + mines)
    assert.ok(a.blasts.effects.length <= Blasts.mostEffects)
    a.end(); assert.equal(hidden.size, 0)
    assert.ok(action.children.every(n => !n.visible))
})

test('dust and stones go up, and with Reduce Motion nothing moves', () => {
    const e: Effect = { what: { is: 'blast', kind: 'boulder' }, x: 10, y: 10, z: 0, toX: 10, toY: 10, toZ: 0, born: 0, lasts: 30, flashes: true }, at = (age: number, isCalm: boolean): number[] => { const all: number[] = []; bits(e, age, isCalm, (_, x, y) => all.push(x, y)); return all }
    const high = at(6, false).filter((_, i) => i % 2 === 1)
    assert.ok(high.reduce((a, b) => a + b) / high.length < 320)
    assert.deepEqual(at(7, true), at(20, true))
    assert.equal(at(30, false).length, 0)
    assert.ok(Kind.size('keep') > 1)
})
