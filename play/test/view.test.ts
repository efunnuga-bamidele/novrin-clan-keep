import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { join } from 'node:path'
import { test } from 'node:test'
import { bytesOf, cutOf, shrinkFor, type Shrink } from '../src/view/Cut.ts'
import { Art, artSets, strikeFrame, type Pose } from '../src/view/Art.ts'
import { settle, turf, type Order, nextOrder } from '../src/view/Kitchen.ts'
import { Iso, Turn } from '../src/view/View.ts'
import type { ArtIndex } from '../src/view/types.ts'

const lists = () => Object.fromEntries(artSets.map(s => [s, JSON.parse(readFileSync(join(import.meta.dirname, `../assets/art/${s}.json`), 'utf8')) as ArtIndex]))
/** Makes no pictures, only notes what was asked for. */
const fake = () => { const orders: Order[] = []; return { orders, make: async (o: Order) => { orders.push(o); return { width: 2048, height: 2048, close() {} } as ImageBitmap } } }

test('all troops have all their moments, from both sides, for both clans', () => {
    const art = new Art(lists(), '', fake())
    for (const t of ['spear', 'slinger', 'magpie', 'ram', 'bull', 'herb', 'owl', 'storm', 'gunner', 'robot', 'drone', 'tank']) for (const isAway of [false, true]) for (const isFoe of [false, true]) {
        const all: [Pose, number][] = [['stand', 0], ...[0, 1, 2, 3, 4, 5, 6, 7].map(n => ['step', n] as [Pose, number]), ...[0, 1, 2, 3, 4].map(n => ['strike', n] as [Pose, number])]
        for (const [pose, n] of all) assert.ok(art.troop(t, pose, n, isAway, isFoe), `${t} ${pose} ${n}`)
    }
})
test('names of buildings, walls and bridges, and how large they are', () => {
    const art = new Art(lists(), '', fake())
    assert.equal(art.building('keep', 1), 'keep0'); assert.equal(art.building('nest', 4, true), 'nest1.foe'); assert.equal(art.building('bakery', 9, true), 'bakery3')
    assert.equal(art.wall(3, 5), 'wall1.5'); assert.equal(art.wall(1, 2, true), 'fence0.2'); assert.equal(art.bridge(0, true, true), 'railbridge.x'); assert.equal(art.building('nothing', 1), null)
    const s = lists().defences!.sprites.nest0!, b = art.box('nest0')!
    assert.ok(Math.abs(b.y + (s.h - s.ay) / 3) < 1e-9 && Math.abs(b.x + s.ax / 3) < 1e-9 && Math.abs(b.y + b.height - s.ay / 3) < 1e-9)
    assert.deepEqual([0, 1, 2, 4, 6, 7, 8, 9].map(n => strikeFrame(n, 10)), [2, 2, 3, 4, 0, 0, 1, 1])
})
const sizeOf = (names: string[], shrink: Shrink) => names.reduce((n, name) => n + bytesOf(Object.values(lists()).map(l => l.sprites[name]).find(x => x)!, shrink), 0)
test('a cut-out keeps the place in the blocks of its sheet, and its halves are whole pixels', () => {
    for (const l of Object.values(lists())) for (const s of [...Object.values(l.sprites), ...Object.values(l.glows)]) for (const k of [1, 2, 4] as const) {
        const c = cutOf(s, k)
        assert.ok(Number.isInteger(c.width) && Number.isInteger(c.height) && (s.x - c.left) % 4 === 0 && (s.y - c.top) % 4 === 0)
        assert.ok(c.frame.x + c.frame.width <= c.width && c.frame.y + c.frame.height <= c.height && c.width * k < s.w + 8 && c.height * k < s.h + 8)
    }
    assert.deepEqual([0.5, 0.75, 0.8, 1.5, 1.6, 6].map(shrinkFor), [4, 4, 2, 2, 1, 1])
})
test('what the scene does not hold is given back, what it holds never', async () => {
    const kitchen = fake(), art = new Art(lists(), '', kitchen, 0)
    const names = ['troops', 'machines', 'riders', 'folk'].map(s => Object.keys(lists()[s]!.sprites)[0]!)
    const first = (await art.picture(names[0]!))!, second = (await art.picture(names[1]!))!
    await art.prepare(names.slice(0, 3)); assert.equal(art.bytes, sizeOf(names.slice(0, 3), 2)); assert.equal(kitchen.orders.length, 3)
    art.hold([names[0]!, names[3]!]); assert.equal(art.bytes, sizeOf(names.slice(0, 1), 2))
    assert.ok(!art.isGone(first) && art.isGone(second))
    await art.picture(names[0]!); assert.equal(kitchen.orders.length, 3)
    art.hold([]); assert.equal(art.bytes, 0)
    const p = (await art.picture('nest0', 'moor', true))!
    assert.ok(p.glow && kitchen.orders.some(o => o.settled?.land === 'moor' && o.isNight) && kitchen.orders.some(o => o.sheet.includes('glow') && !o.isNight))
})
test('only what is in sight is sharp, within the bound, in the same texture; a lost context is made again', async () => {
    const kitchen = fake(), all = lists().economy!, [a, b] = Object.keys(all.sprites) as [string, string], art = new Art(lists(), '', kitchen, sizeOf([a], 1) + sizeOf([b], 2)), settled = async () => { while (!art.isSettled) await new Promise(setImmediate) }
    const p = (await art.picture(a))!; await art.picture(b)
    const size = [p.texture.width, p.texture.height]
    art.look(3, [p.texture]); await settled()
    assert.equal(art.bytes, sizeOf([a], 1) + sizeOf([b], 2)); assert.deepEqual([p.texture.width, p.texture.height], size)
    art.bound--; art.look(3, [p.texture]); await settled(); assert.equal(art.bytes, sizeOf([a, b], 2))
    art.look(0.5, [p.texture]); await settled(); assert.equal(art.bytes, sizeOf([a, b], 4))
    art.blank(); assert.equal(art.bytes, 0); art.restock(); await settled(); assert.equal(art.bytes, sizeOf([a, b], 4)); assert.ok(!art.isGone(p))
})
test('the kitchen first cuts what its open sheets have', () => {
    const order = (sheet: string) => ({ order: { sheet } as Order }), all = [order('a'), order('b'), order('c')]
    assert.equal(nextOrder(all, new Set(['b'])), all[1]); assert.equal(nextOrder(all, new Set()), all[0]); assert.equal(nextOrder([], new Set()), undefined)
})
test('grass takes the colour of the land, what is neither grass nor plot stays', () => {
    const w = 20, h = 20, c = new Uint8ClampedArray(w * h * 4), m = new Uint8ClampedArray(w * h * 4)
    for (let i = 0; i < w * h; i++) { c.set([100, 180, 60, 255], i * 4); m.set([i < 300 ? 255 : 0, 0, 0, 255], i * 4) }
    settle(c, m, { sheet: 0, x: 0, y: 0, w, h, ax: 10, ay: 10, size: 2 }, 'fells', 3)
    assert.deepEqual([...c.slice(-4)], [100, 180, 60, 255])
    const light = (100 * 0.3 + 180 * 0.6 + 60 * 0.1) / 255, lit = 1.05 * (light / (Math.trunc(light * 255) / 255)) ** 1.4
    turf('fells').forEach((k, j) => assert.ok(Math.abs(c[j]! - Math.min(255, k * lit * 255)) <= 1))
})
test('a turn and its way back, places and neighbours', () => {
    for (let n = 0; n < 4; n++) {
        const t = new Turn(n)
        assert.deepEqual(t.back.point(...t.point(3, 7.5)), [3, 7.5]); assert.deepEqual(t.back.corner(...t.corner(3, 7, 2), 2), [3, 7])
        for (let m = 0; m < 256; m++) { assert.equal(t.back.eight(t.eight(m)), m); if (m < 16) assert.equal(t.back.four(t.four(m)), m) }
    }
    assert.equal(new Turn(1).four(1), 4); assert.deepEqual(Iso.ground(Iso.point(4, 9)), { x: 4, y: 9 }); assert.equal(Iso.point(0, 0, 1).y, -32)
})
