// What the small pictures show and how large they are (`Thumbs` of `Thumbs.swift`). Every length is as on the Mac, but y goes down.
import { Help, Kind, Troop } from '../core/Rules.ts'
import { Goods, Ground } from '../core/Traits.ts'
import { Spot, type Base } from '../core/Base.ts'
import type { Realm } from '../core/Realm.ts'
import type { ArtNames, Box } from '../view/Art.ts'
import type { Land, Sprite } from '../view/types.ts'
import { Iso } from '../view/View.ts'
import { picture, places } from '../view/ground/GroundArt.ts'
import { look } from '../view/ground/Look.ts'
import { Waterways } from '../view/ground/Waterways.ts'
import { buildGroups, type BuildItem } from './Lists.ts'
import { pixels, sheetsOf, type Cut, type Order } from './ThumbKitchen.ts'
import { ThumbStore, type Wish } from './ThumbStore.ts'

let names: ArtNames | undefined, worker: Worker | undefined, asked = 0
const waiting = new Map<number, { done: (i: ImageBitmap) => void; fail: (e: Error) => void }>()
const art = (): ArtNames => { if (!names) throw new Error('Thumbs.begin comes before the first picture'); return names }

/** `scale`: pixels to a point of the drawing, for two pixels to a point of the page. */
const wish = (key: string, box: Box, scale: number, order: () => Omit<Order, 'box' | 'scale'>, ground?: Wish['ground']): Wish => ({ key, width: pixels(box.width, scale) / 2, height: pixels(box.height, scale) / 2, ground, order: () => ({ box, scale, ...order() }) })
/** Collects what an order draws; the same thing is cut out only once. */
class Scene {
    readonly cuts: Cut[] = []
    readonly parts: [number, number, number, number?][] = []
    readonly #known = new Map<string, number>()
    /** At a place of the field. */
    put(name: string, cut: () => Cut | undefined, x: number, y: number, size = 1): void {
        let n = this.#known.get(name)
        if (n === undefined) { const c = cut(); n = c ? this.cuts.push(c) - 1 : -1; this.#known.set(name, n) }
        const q = Iso.point(x, y)
        if (n >= 0) this.parts.push([n, q.x * size, q.y * size, size])
    }
    art(name: string | null, x: number, y: number, land: Land = 'vale', isNight = false): void { if (name) this.put(name, () => cutOf(name, land, isNight), x, y) }
}
function cutOf(name: string, land: Land = 'vale', isNight = false): Cut | undefined {
    const s = art().find(name), mark = land === 'vale' ? undefined : art().marks(name)
    if (!s) return undefined
    const part = (p: Sprite) => ({ sheet: s.index.sheets[p.sheet]!, sprite: p }), glow = isNight ? s.index.glows[name] : undefined
    return { ...part(s.sprite), scale: s.index.scale, ...(mark && { settled: { ...part(mark), land } }), ...(glow && { glow: part(glow) }) }
}
/** `place`: the largest that shows it, in pixels: a card of a list, at two pixels to a point. */
function one(key: string, name: string | null, most: number, width: number, height: number): Wish {
    const b = name ? art().box(name) : null
    if (!name || !b) return wish(key, { x: -1, y: -1, width: 2, height: 2 }, 0.5, () => ({ cuts: [], parts: [] }))
    return wish(key, b, Math.min(most, width / b.width, height / b.height), () => ({ cuts: [cutOf(name)!], parts: [[0, 0, 0]] }))
}
/** Everything of a village that its picture shows, and nothing else: the same village has the same picture, whoever fought there and when. */
function content(b: Base): string {
    let one = 0x811C9DC5, two = 0x1B873593
    const add = (n: number) => { one = Math.imul(one ^ n, 0x01000193); two = Math.imul(two ^ n, 0x5BD1E995); two ^= two >>> 15 }
    for (const x of b.buildings) if (x.kind !== 'mine') { add(Kind.allCases.indexOf(x.kind)); add(x.level); add(Spot.key(x.at)) }
    for (const s of [b.walls, b.live]) { add(-1); for (const k of [...s].sort((p, q) => p - q)) add(k) }
    add(b.wallLevel)
    for (const [k, g] of [...b.ground].sort((p, q) => p[0] - q[0])) { add(k); add(Ground.number(g)) }
    return `${(one >>> 0).toString(36)}${(two >>> 0).toString(36)}`
}

/** Small pictures for buttons, cards and lists, drawn once each. */
export const Thumbs = {
    store: new ThumbStore((order, ratio) => new Promise<ImageBitmap>((done, fail) => { if (!worker) { fail(new Error('No worker')); return } waiting.set(++asked, { done, fail }); worker.postMessage([asked, order, ratio]) })),
    /** Once, before the first page is shown. `all`: the field's `Art`; `own`: the built `thumbs.worker.ts`; `folder`: the address of the sheets, ends with `/`. */
    begin(all: ArtNames, own: Worker, folder: string): void {
        names = all; worker = own
        const at = new URL(folder, location.href).href
        own.postMessage(at)
        own.onmessage = (e: MessageEvent<[number, ImageBitmap | null, string?]>) => { const [n, image, fault] = e.data, w = waiting.get(n); waiting.delete(n); if (image) w?.done(image); else w?.fail(new Error(fault)) }
        own.onerror = e => { for (const w of waiting.values()) w.fail(new Error(e.message)); waiting.clear() }
        const sharp = () => { Thumbs.store.sharpen(Math.min(2, Math.max(1, devicePixelRatio))); matchMedia(`(resolution: ${devicePixelRatio}dppx)`).addEventListener('change', sharp, { once: true }) }
        sharp()
    },
    building: (k: Kind, level: number): Wish => Kind.isWall(k) ? walls(k, level) : one(`b ${k} ${level}`, art().building(k, level), 2, 240, 264),
    goods: (g: Goods): Wish | undefined => art().has(`goods-${g}`) ? one(`g ${g}`, `goods-${g}`, 3, 320, 320) : undefined,
    /** A piece of river, road or rails; nothing but grass for taking up. */
    ground: (g: Ground | undefined): Wish => wish(`ground ${g ?? 'none'}`, { x: -78, y: -8, width: 156, height: 92 }, 1.5, () => {
        const s = new Scene(), spots = [[0, 1], [1, 1], [2, 1], ...(g === 'water' ? [[1, 0], [2, 0]] : g === 'road' ? [[1, 2]] : [])] as [number, number][], all = new Set(spots.map(p => Spot.keyAt(...p)))
        if (g) for (const q of Spot.sorted(all)) s.put(`${q.x} ${q.y}`, () => ({ water: Waterways.key(g, q, Waterways.mask(q, (x, y) => all.has(Spot.keyAt(x, y))), 'vale', 1, false) }), q.x, q.y, 0.8)
        const corner = (x: number, y: number) => { const p = Iso.point(x, y); return [p.x, p.y] as const }
        return { cuts: s.cuts, parts: s.parts, grass: { corners: [corner(0, 0), corner(2.4, 0), corner(2.4, 2.4), corner(0, 2.4)], color: 'rgb(142.8 191.25 76.5)' } }
    }),
    troop: (t: Troop): Wish => one(`t ${t}`, art().troop(t, 'stand', 0, false, false), 3, 320, 320),
    help: (h: Help): Wish => one(`h ${h}`, art().help(h), 3, 320, 320),
    item: (i: BuildItem, r: Realm): Wish => i.is === 'kind' ? Thumbs.building(i.kind, Kind.isWall(i.kind) ? r.base.wallLevel : 1) : Thumbs.ground(i.ground),
    /** What the Build, Troops and Smithy lists show, for `store.prepare`: those of one sheet after each other, so that each is opened once. */
    lists(r: Realm): Wish[] {
        const all = [...buildGroups.flatMap(g => g.items).map(i => Thumbs.item(i, r)), ...Troop.allCases.map(Thumbs.troop), ...Help.allCases.map(Thumbs.help), ...Goods.allCases.flatMap(g => Thumbs.goods(g) ?? [])]
        return all.map(w => ({ w, sheet: sheetsOf(w.order())[0] ?? '' })).sort((a, b) => a.sheet < b.sheet ? -1 : a.sheet > b.sheet ? 1 : 0).map(x => x.w)
    },
    /** A whole village from above. `width`: in pixels at two to a point, twice the width of its place. */
    village(b: Base, land: Land, isLight: boolean, width = 520): Wish {
        const plain = look(land).ground, k = isLight ? 1 : 0.5
        return wish(`v ${content(b)} ${land} ${isLight} ${width}`, { x: -950, y: -90, width: 1900, height: 1100 }, width / 1900, () => village(b, land, !isLight), [plain[0] * k, plain[1] * k, plain[2] * k])
    },
}
function walls(k: Kind, level: number): Wish {
    return wish(`b ${k} ${level}`, { x: -44, y: -34, width: 100, height: 96 }, 2, () => {
        const s = new Scene()
        for (const [x, y, m] of [[0, 0, 2 | 8], [1, 0, 1], [0, 1, 4]] as const) s.art(art().wall(level, m, k === 'fence'), x, y)
        return s
    })
}
function village(b: Base, land: Land, isNight: boolean): Omit<Order, 'box' | 'scale'> {
    const s = new Scene(), isLaid = (k: Ground) => k === 'water' ? Ground.isWater : k === 'road' ? Ground.isRoad : Ground.isRail
    const laid = [...b.ground].map(([at, g]) => ({ at, g: Ground.isWater(g) ? 'water' as const : g })).filter(l => l.g === 'water' || l.g === 'road' || l.g === 'rail')
    for (const { at, g } of laid.sort((p, q) => (p.g === 'water' ? 0 : 1) - (q.g === 'water' ? 0 : 1) || p.at - q.at)) {
        const q = Spot.of(at), isIt = isLaid(g), key = Waterways.key(g, q, Waterways.mask(q, (x, y) => isIt(b.ground.get(Spot.keyAt(x, y)))), land, 0, isNight)
        s.put(Waterways.name(key), () => ({ water: key }), q.x, q.y)
    }
    const things: { z: number; name: string | null; x: number; y: number }[] = places(land, 1).outside.map(t => ({ z: t.x + t.y, name: picture(t.thing, t.kind, land), x: t.x, y: t.y }))
    for (const h of b.buildings) if (h.kind !== 'mine') things.push({ z: h.at.x + h.at.y + Kind.size(h.kind), name: art().building(h.kind, h.level, true), x: h.at.x, y: h.at.y })
    for (const k of b.walls) { const { x, y } = Spot.of(k), m = [[x - 1, y], [x + 1, y], [x, y - 1], [x, y + 1]].reduce((m, [p, q], n) => b.walls.has(Spot.keyAt(p!, q!)) ? m | 1 << n : m, 0); things.push({ z: x + y + 1, name: art().wall(b.wallLevel, m, b.live.has(k)), x, y }) }
    for (const t of things.sort((p, q) => p.z - q.z)) s.art(t.name, t.x, t.y, land, isNight)
    return { land, isNight, cuts: s.cuts, parts: s.parts }
}
/** Seconds as they stand on cards. */
export const time = (s: number): string => s < 60 ? `${s} s` : s % 60 === 0 ? `${s / 60} min` : `${Math.trunc(s / 60)}:${String(s % 60).padStart(2, '0')}`
