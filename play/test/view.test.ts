import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { join } from 'node:path'
import { test } from 'node:test'
import { bytesOf, cutOf, shrinkFor, type Shrink } from '../src/view/Cut.ts'
import { Art, artSets, strikeFrame, type Pose } from '../src/view/Art.ts'
import { settle, turf, type Order, nextOrder } from '../src/view/Kitchen.ts'
import { Camera } from '../src/view/Camera.ts'
import { Iso, Turn } from '../src/view/View.ts'
import { roomOf } from '../src/ui/Layout.ts'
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
test('a frame brings in no more than it may, but always one picture', async () => {
    const art = new Art(lists(), '', fake()), came: unknown[] = [], names = Object.keys(lists().economy!.sprites).slice(0, 6)
    art.upload = s => { came.push(s) }
    const all = names.map(n => art.picture(n)), rest = () => new Promise(r => setTimeout(r, 5))
    await rest()
    art.pour(1000, 1); assert.equal(came.length, 1)
    art.pour(1000, 1); assert.equal(came.length, 2)
    art.pour(1000, sizeOf(names.slice(2, 4), 2)); assert.equal(came.length, 4)
    art.pour(1000); assert.equal(came.length, 6)
    await Promise.all(all)
})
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

/** Where the corners of the land are in the window. */
const corners = (c: Camera) => { const h = (c.isWide ? 2048 : 1536) / 2 / 32 / 2, a = 16 - h, b = 16 + h; return [[a, a], [b, a], [b, b], [a, b]].map(([x, y]) => c.view(x!, y!)) }
const sides = (top: number, right = 0, bottom = 0, left = 0) => ({ top, right, bottom, left })
test('the whole field, the first view and a picked building lie in the part that bars and cards leave free', () => {
    for (const [width, height] of [[360, 640], [700, 308], [840, 700], [1184, 714]] as const) for (const isWide of [false, true]) for (const r of [sides(0), sides(100, 0, 140), sides(20, 70, 60, 50)]) {
        const c = new Camera(); c.isWide = isWide; c.room = { whole: r, one: r }; c.resize(width, height)
        const isIn = (p: { x: number; y: number }, air = 0) => p.x >= r.left + air - 0.01 && p.x <= width - r.right - air + 0.01 && p.y >= r.top + air - 0.01 && p.y <= height - r.bottom - air + 0.01
        if (c.zoom > 0.1) for (const p of corners(c)) assert.ok(isIn(p), `${width}x${height} ${isWide} ${JSON.stringify([r, p])}`)
        c.zoomBy(3)
        for (const [x, y] of [[4, 4], [26, 4], [26, 26], [4, 26]] as const) { c.look(40 - x, 40 - y); c.reveal({ x, y }, 3); assert.ok(isIn(c.view(x + 1.5, y + 1.5), 5), `${width}x${height} ${x} ${y}`) }
        c.fit(); assert.ok(!c.hasOwnView)
    }
})
test('bars do not hold the player: every corner comes to the middle, and a place that is seen is left alone', () => {
    const c = new Camera(); c.isWide = false; const r = sides(100, 0, 200); c.room = { whole: r, one: r }; c.resize(360, 640); c.zoomBy(4)
    for (const [x, y] of [[4, 4], [28, 4], [28, 28], [4, 28]] as const) { c.look(x, y); const p = c.view(x, y); assert.ok(Math.hypot(p.x - 180, p.y - 320) < 0.01) }
    c.fit(); const was = c.middle; c.reveal({ x: 16, y: 16 }); assert.deepEqual(c.middle, was); assert.ok(!c.hasOwnView)
})
test('what covers only a corner takes nothing from the diamond of the land', () => {
    const field = { left: 80, top: 52, right: 780, bottom: 360 }, box = (left: number, top: number, right: number, bottom: number) => ({ left, top, right, bottom })
    const room = roomOf(field, [{ side: 'top', box: box(88, 60, 258, 116) }, { side: 'bottom', box: box(560, 290, 772, 350) }, { side: 'bottom', box: box(0, 400, 360, 460) }, { side: 'top', box: box(0, 0, 0, 0) }])
    assert.deepEqual(room, { whole: sides(0, 0, 5), one: sides(64, 0, 70) })
    assert.deepEqual(roomOf(field, [{ side: 'bottom', box: box(200, 260, 700, 350) }]).whole, sides(0, 0, 100))
})
