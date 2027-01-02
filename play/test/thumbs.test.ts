import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { test } from 'node:test'
import { Base, Building, Spot } from '../src/core/Base.ts'
import { Help, Kind, Troop } from '../src/core/Rules.ts'
import type { Realm } from '../src/core/Realm.ts'
import { Goods } from '../src/core/Traits.ts'
import { nearest, sheetsOf, ThumbKitchen, type Order } from '../src/ui/ThumbKitchen.ts'
import { ThumbStore, type Wish } from '../src/ui/ThumbStore.ts'
import { Thumbs, time } from '../src/ui/Wishes.ts'
import { ArtNames, artSets } from '../src/view/Art.ts'
import type { ArtIndex } from '../src/view/types.ts'

type Fake = { width: number; height: number; isClosed: boolean; ratio: number; close(): void }
const wish = (key: string): Wish => ({ key, width: 5, height: 5, order: () => key as unknown as Order }), none = () => {}
/** A store whose worker answers only when told. */
function slow(most = 200, mostBytes = 32e6) {
    const begun: string[] = [], asked: { key: string; done: () => void; fail: () => void }[] = []
    const store = new ThumbStore<Fake>((o, ratio) => new Promise((go, no) => { const key = o as unknown as string; begun.push(key); asked.push({ key, done: () => { const i: Fake = { width: 10, height: 10, isClosed: false, ratio, close() { i.isClosed = true } }; go(i) }, fail: () => no(new Error(key)) }) }), most, mostBytes)
    const rest = () => new Promise<void>(go => setImmediate(go)), finish = async () => { await rest(); while (asked.length) { asked.shift()!.done(); await rest() } }
    return { store, begun, asked, rest, finish }
}

test('pictures come in the order of the page, at most four at a time, each once', async () => {
    const { store, begun, asked, rest, finish } = slow(), came: string[] = []
    store.prepare([wish('later'), wish('last')])
    for (const k of ['a', 'b', 'c', 'd', 'e', 'f', 'a']) store.want(wish(k), () => came.push(k))
    await rest()
    assert.deepEqual(begun, ['a', 'b', 'c', 'd']); assert.ok(!store.isIdle)
    asked.splice(1, 1)[0]!.done(); await rest()
    assert.deepEqual(begun.slice(4), ['e'])
    await finish()
    assert.deepEqual(begun, ['a', 'b', 'c', 'd', 'e', 'f', 'later', 'last']); assert.deepEqual(came.sort(), ['a', 'a', 'b', 'c', 'd', 'e', 'f']); assert.ok(store.isIdle)
    store.want(wish('a'), () => came.push('at once')); assert.equal(came.at(-1), 'at once'); assert.equal(store.drawn, 8)
})
test('who leaves before his picture is begun asks no more, and is told nothing after that', async () => {
    const { store, begun, rest, finish } = slow()
    let told = 0
    const leave = ['a', 'b', 'c', 'd', 'e', 'f'].map(k => store.want(wish(k), () => told++))
    leave[1]!(); await rest(); leave[0]!(); leave[5]!(); await finish()
    assert.deepEqual(begun, ['a', 'c', 'd', 'e']); assert.equal(told, 3); assert.ok(store.has('a'))
})
test('the one longest unseen goes first and is closed; what is on the screen stays', async () => {
    const { store, finish } = slow(3), made: Fake[] = []
    store.want(wish('stays'), i => made.push(i))
    for (const k of ['a', 'b']) { store.want(wish(k), i => made.push(i))(); store.prepare([wish(k)]); await finish() }
    store.want(wish('a'), none)(); store.prepare([wish('c')]); await finish()
    assert.deepEqual(['stays', 'a', 'b', 'c'].map(k => store.has(k)), [true, true, false, true]); assert.equal(store.count, 3); assert.equal(store.bytes, 1200)
    store.forget(); assert.equal(store.count, 1); assert.equal(store.bytes, 400); assert.ok(!made[0]!.isClosed)
    const small = slow(200, 1000)
    small.store.prepare(['a', 'b', 'c'].map(wish)); await small.finish()
    assert.deepEqual([small.store.has('a'), small.store.count, small.store.bytes], [false, 2, 800])
})
test('another sharpness draws again what is on the screen; what failed is tried again', async () => {
    const { store, asked, begun, rest, finish } = slow(), seen: number[] = []
    store.want(wish('a'), i => seen.push(i.ratio)); await finish()
    store.want(wish('b'), i => seen.push(i.ratio)); await rest(); store.sharpen(1); await finish()
    assert.deepEqual(seen, [2, 1, 1]); assert.equal(store.bytes, 800)
    const warn = console.warn; console.warn = none
    const leave = store.want(wish('x'), none); await rest(); asked.shift()!.fail(); await rest(); console.warn = warn
    assert.equal(store.failed, 1); leave(); store.want(wish('x'), none); await finish()
    assert.ok(store.has('x')); assert.equal(begun.filter(k => k === 'x').length, 2)
})

test('every small picture has something to show and a size; the same village has the same key', () => {
    const names = new ArtNames(Object.fromEntries(artSets.map(s => [s, JSON.parse(readFileSync(new URL(`../assets/art/${s}.json`, import.meta.url), 'utf8')) as ArtIndex])))
    const g = globalThis as unknown as Record<string, unknown>
    g.location = { href: 'http://x/' }; g.devicePixelRatio = 2; g.matchMedia = () => ({ addEventListener: none })
    Thumbs.begin(names, { postMessage: none } as unknown as Worker, 'assets/art/')
    const lists = Thumbs.lists({ base: new Base() } as Realm), all = [...lists, ...Kind.allCases.flatMap(k => [Thumbs.building(k, 1), Thumbs.building(k, 7)])]
    assert.ok(lists.length > Troop.allCases.length + Help.allCases.length + Goods.allCases.length)
    for (const w of all) { const o = w.order(); assert.ok(w.width > 20 && w.height > 20 && w.width <= 160.5 && w.height <= 160.5, w.key); assert.ok(o.parts.length > 0 || o.grass, w.key) }
    const b = new Base([new Building(1, 'keep', 3, Spot.at(14, 14))], new Set([Spot.keyAt(3, 3), Spot.keyAt(4, 3)])), c = b.copy(), key = (b: Base) => Thumbs.village(b, 'moor', true).key
    c.buildings.push(new Building(2, 'mine', 1, Spot.at(2, 2))); assert.equal(key(b), key(c))
    c.walls.add(Spot.keyAt(5, 3)); assert.notEqual(key(b), key(c))
    const w = Thumbs.village(b, 'moor', false), o = structuredClone(w.order())
    assert.deepEqual([w.width, w.height], [260, 151]); assert.ok(o.cuts.some(t => 'settled' in t) && o.cuts.length < o.parts.length)
})
test('of those that wait, one whose sheets are open is drawn first', () => {
    const order = (sheet: string) => ({ order: { cuts: [{ sheet }] } as unknown as Order }), all = [order('a'), order('b')]
    assert.equal(nearest(all, s => s === 'b'), all[1]); assert.equal(nearest(all, () => false), all[0]); assert.deepEqual(sheetsOf(all[0]!.order), ['a']); assert.equal(ThumbKitchen.mostSheets, 3)
})
test('times as on the Mac', () => assert.deepEqual([45, 120, 125].map(time), ['45 s', '2 min', '2:05']))
