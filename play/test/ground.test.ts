// `golden/ground.json` is written by `GoldenGround.swift` on the Mac.
import { test } from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { Turn } from '../src/view/View.ts'
import type { Land } from '../src/view/types.ts'
import { country, picture, places, type Place } from '../src/view/ground/GroundArt.ts'
import { LandGround } from '../src/view/ground/LandGround.ts'
import { ValeGround } from '../src/view/ground/ValeGround.ts'
import { VillagePaths, type Link, type Standing } from '../src/view/ground/VillagePaths.ts'
import { Waterways, type Ground } from '../src/view/ground/Waterways.ts'
import { coarse, first, groundScale, queued, type Wish } from '../src/view/ground/Grounds.ts'

const golden = JSON.parse(readFileSync(new URL('golden/ground.json', import.meta.url), 'utf8')), lands: Land[] = ['shore', 'vale', 'moor', 'cliffs', 'fells']
const order: Ground[] = ['water', 'road', 'rail', 'bridge', 'railBridge'], river = new Map<string, Ground>(golden.river.map(([x, y, g]: number[]) => [`${x} ${y}`, order[g!]!]))
/** Words the same, numbers as far as the Mac wrote them. */
function same(mine: (string | number)[][], mac: string[], what: string): void {
    assert.equal(mine.length, mac.length, what)
    mac.forEach((line, n) => line.split(' ').forEach((v, i) => { const m = mine[n]![i]!; if (typeof m === 'string') assert.equal(m, v, `${what} ${n}`); else assert.ok(Math.abs(m - Number(v)) < 1e-4, `${what} ${n}: ${m} for ${v}`) }))
}
const plain = (all: readonly Place[]) => all.map(p => [p.thing, p.kind, p.x, p.y, p.size])
const mask = (x: number, y: number) => { const g = river.get(`${x} ${y}`)!, has = (...all: Ground[]) => (a: number, b: number) => all.includes(river.get(`${a} ${b}`)!); return Waterways.mask({ x, y }, g === 'road' ? has('road', 'bridge') : g === 'rail' ? has('rail', 'railBridge') : has('water', 'bridge', 'railBridge')) }

test('trees and stones stand where they stand on the Mac', () => {
    const sprites = JSON.parse(readFileSync(new URL('../assets/art/lands.json', import.meta.url), 'utf8')).sprites
    for (const l of lands) {
        const p = places(l, 1)
        same(plain(p.outside), golden.places[l].outside, l); same(plain(p.inside), golden.places[l].inside, l)
        for (const t of [...p.outside, ...p.inside]) assert.ok(sprites[picture(t.thing, t.kind, l)], `${l} ${t.thing}${t.kind} has a picture`)
    }
    same(plain(places('vale', 1, 4).outside.filter((_, n) => n % 7 === 0)), golden.grown, 'grown')
    assert.equal(country().length, golden.country.count); same(plain(country().filter((_, n) => n % 50 === 0)), golden.country.some, 'country')
})
test('the stones of the bank and the cracks in the ice are the same; y goes down here', () => {
    for (const l of lands) same((l === 'vale' ? ValeGround.stones(4, new Turn(1)) : LandGround.stones(l, new Turn(3))).map(s => [s.kind, s.at.x, -s.at.y, s.size]), golden.stones[l], l)
    same(LandGround.cracks(new Turn(1)).map(([line, wide]) => [wide, line.at(-1)!.x, -line.at(-1)!.y]), golden.cracks, 'cracks')
})
test('water, roads and rails: masks, names and points of the pictures', () => {
    for (const [x, y, , m] of golden.river) assert.equal(mask(x, y), m, `${x} ${y}`)
    for (const s of golden.squares) {
        const k = Waterways.key(river.get(`${s.x} ${s.y}`)!, s, mask(s.x, s.y), s.land, s.tier, s.night), { pixels } = Waterways.paint(k, 3)
        assert.equal(Waterways.name(k), s.name)
        s.some.forEach((v: number, n: number) => assert.ok(Math.abs(pixels[Math.floor(n / 4) * 331 * 4 + n % 4]! - v) <= 1, `${s.name} ${n}`))
    }
})
test('paths join the same buildings', () => {
    const v = golden.village, all: Standing[] = v.buildings.map(([id, keep, x, y, size]: number[]) => ({ id, kind: keep ? 'keep' : 'other', at: { x, y }, size })), roads = new Set(v.roads.map((r: number[]) => r.join(' ')))
    const centers = VillagePaths.centers(all), served = VillagePaths.served(all, (x, y) => roads.has(`${x} ${y}`))
    const check = (mine: Link[], mac: number[][]) => { assert.equal(mine.length, mac.length); mine.forEach((l, n) => [l.from.x, l.from.y, l.control.x, l.control.y, l.to.x, l.to.y, l.length].forEach((m, i) => assert.ok(Math.abs(m - mac[n]![i]!) < 1e-9, `${n}`))) }
    assert.ok(all.length > 20); assert.equal(served.length, v.served)
    check(VillagePaths.links(centers), v.links); check(VillagePaths.trodden(centers, served), v.trodden)
    // The Mac's demo village has one id twice
    const held = all.at(-1)!.id
    assert.equal(VillagePaths.centers(all, held).length, centers.length - all.filter(b => b.id === held).length)
})
test('a newer ground makes the waiting one needless, never a square of water', () => {
    const wish = (n: number, lane: Wish['lane']) => ({ n, wish: { lane } as Wish }), { kept, needless } = queued([wish(1, 'ground'), wish(2, 'water'), wish(3, 'paths')], wish(4, 'ground'))
    assert.deepEqual([kept.map(w => w.n), needless.map(w => w.n), first(kept)?.n], [[2, 3, 4], [1], 2])
    assert.equal(queued([wish(1, 'water')], wish(2, 'water')).needless.length, 0)
    assert.ok(groundScale('vale', 8, 3, true) > coarse && groundScale('vale', 8, 3, true) <= groundScale('vale', 8, 0.1) / 2)
    for (let grown = 0; grown < 9; grown++) assert.ok((3000 + 256 * grown) * groundScale('vale', grown, 3) <= 3750.001)
})
test('a coarse ground comes before water, paths and the fine one, and only where the land is not there yet', async () => {
    const wish = (n: number, lane: Wish['lane']) => ({ n, wish: { lane } as Wish }), all = [wish(1, 'ground'), wish(2, 'paths'), wish(3, 'water'), wish(4, 'coarse')], order: number[] = []
    while (all.length > 0) { const w = first(all)!; order.push(w.n); all.splice(all.indexOf(w), 1) }
    assert.deepEqual(order, [4, 3, 2, 1])
    const { nextGround } = await import('../src/view/Field.ts'), key = (turn: number) => ({ land: 'vale' as const, grown: 0, turn: new Turn(turn), scale: 0.7, isNight: false }), now = key(0), turned = key(1), ahead = key(2)
    const there = new Set<string>(), name = (k: { turn: Turn; scale: number }) => `${k.turn.n} ${k.scale}`, came: string[] = []
    for (let k; (k = nextGround({ now, turned, ahead }, k => there.has(name(k)), k => there.has(name(k)) || there.has(name({ ...k, scale: coarse }))));) { came.push(name(k)); there.add(name(k)) }
    assert.deepEqual(came, [`0 ${coarse}`, `1 ${coarse}`, '0 0.7', '1 0.7', '2 0.7'])
})
