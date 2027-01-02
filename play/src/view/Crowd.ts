// `Crowd.swift`: people, animals, carts, boats, trains and aircraft of the own village. They only show what goes on: nothing in the rules depends on them.
import type { Container } from 'pixi.js'
import { Spot, type Base, type Building, type SpotKey } from '../core/Base.ts'
import { Dice } from '../core/Dice.ts'
import { Kind } from '../core/Rules.ts'
import { Lane, Vehicle } from '../core/Trade.ts'
import { Ground } from '../core/Traits.ts'
import { Doll, type Pictures } from './Stage.ts'
import { Iso, Turn } from './View.ts'

const steps = [[1, 0], [-1, 0], [0, 1], [0, -1]] as const
/** Where somebody may go, made anew when the village changes. */
export class CrowdMap {
    readonly free = new Set<SpotKey>()
    readonly roads = new Set<SpotKey>()
    constructor(b?: Base) {
        if (!b) return
        const taken = new Set(b.buildings.flatMap(h => h.spots.map(Spot.key))), l = b.land
        for (let y = l.low; y < l.high; y++) for (let x = l.low; x < l.high; x++) {
            const k = Spot.keyAt(x, y), g = b.ground.get(k)
            if (Ground.isRoad(g)) this.roads.add(k)
            if (!taken.has(k) && !b.walls.has(k) && (g === undefined || Ground.isRoad(g))) this.free.add(k)
        }
    }
    static beside(s: Spot): Spot[] { return steps.map(([x, y]) => Spot.at(s.x + x, s.y + y)) }
    /** The next square of a stroll: rather along a road and straight on than back. */
    next(s: Spot, from: Spot | null, chance: number): Spot | null {
        const all = CrowdMap.beside(s).filter(t => this.free.has(Spot.key(t)))
        const weight = (t: Spot): number => !from ? (this.roads.has(Spot.key(t)) ? 7 : 1) : t.x === from.x && t.y === from.y ? 0.15
            : (this.roads.has(Spot.key(t)) ? 7 : 1) * (t.x - s.x === s.x - from.x && t.y - s.y === s.y - from.y ? 4 : 1)
        let left = chance * all.reduce((n, t) => n + weight(t), 0)
        for (const t of all) { left -= weight(t); if (left <= 0) return t }
        return all.at(-1) ?? null
    }
    /** The shortest way from a building to the edge of the land, and some squares beyond it. */
    static way(b: Base, h: Building, lane: Lane): Spot[] | null {
        const is = lane === 'road' ? Ground.isRoad : lane === 'rail' ? Ground.isRail : Ground.isWater, isOn = (s: Spot) => is(b.groundAt(s)), n = Kind.size(h.kind), { x, y } = h.at
        const from = new Map<SpotKey, Spot>(), line: Spot[] = []
        for (let i = 0; i < n; i++) for (const s of [Spot.at(x + i, y - 1), Spot.at(x + i, y + n), Spot.at(x - 1, y + i), Spot.at(x + n, y + i)]) if (isOn(s)) { line.push(s); from.set(Spot.key(s), s) }
        for (const s of line) {
            const out = CrowdMap.beside(s).find(t => !b.isLand(t))
            if (out) {
                const way = [s]
                for (let at = s, p = from.get(Spot.key(at))!; p !== at; p = from.get(Spot.key(at))!) { way.push(p); at = p }
                way.reverse()
                for (let k = 1; k <= 5; k++) way.push(Spot.at(s.x + (out.x - s.x) * k, s.y + (out.y - s.y) * k))
                return way
            }
            // `line` grows while it is walked through
            for (const t of CrowdMap.beside(s)) if (isOn(t) && !from.has(Spot.key(t))) { from.set(Spot.key(t), s); line.push(t) }
        }
        return null
    }
}
interface Walker { name: string; home: number | null; node: Doll; speed: number; asideX: number; asideY: number; at: Spot; to: Spot; from: Spot | null; part: number; rest: number; walked: number; pose: number; faceX: number; faceY: number }
interface Ride {
    id: number; vehicle: Vehicle; nodes: Doll[]; way: Spot[]
    /** The building it belongs to, and how many squares the way goes on over the land. */
    house: Building; edge: number
    /** Squares from the building, and whether it is coming home. */
    gone: number; isHome: boolean; wait: number; poses: number[]
}
const same = (a: Spot[], b: Spot[]): boolean => a.length === b.length && a.every((s, i) => s.x === b[i].x && s.y === b[i].y)
/** The animals that graze round a building. */
function herd(h: Building): [string, number] | null {
    const third = Math.trunc(h.level / 3)
    return h.kind === 'henhouse' ? ['hen', 3 + third] : h.kind === 'cowshed' ? ['cow', 2 + Math.trunc(h.level / 4)] : h.kind === 'sheepfold' ? ['sheep', 3 + third] : null
}

export class Crowd {
    static readonly folk = 6
    /** Every picture that a crowd may show, for `Art.hold`. */
    static names(has: (name: string) => boolean): string[] {
        const all: string[] = []
        for (const n of ['hen', 'cow', 'sheep', ...Array.from({ length: Crowd.folk }, (_, k) => `folk${k}`)]) for (const side of ['front', 'back']) { all.push(`${n}-${side}-stand`); for (let k = 0; k < 8; k++) all.push(`${n}-${side}-walk${k}`) }
        for (const v of [...Vehicle.allCases, 'waggon']) all.push(`${v}-front`, `${v}-back`)
        return all.filter(has)
    }
    readonly #layer: Container
    readonly #has: (name: string) => boolean
    readonly #pictures: Pick<Pictures, 'get'>
    #map = new CrowdMap()
    #base: Base | null = null
    #print = ''
    #people = 0
    #busy = new Set<number>()
    #walkers: Walker[] = []
    #rides: Ride[] = []
    #meadows = new Map<number, Set<SpotKey>>()
    #turn = new Turn()
    #hidden = false
    readonly #dice = new Dice(7)
    clock = 0
    constructor(layer: Container, has: (name: string) => boolean, pictures: Pick<Pictures, 'get'>) { this.#layer = layer; this.#has = has; this.#pictures = pictures }
    get count(): { walkers: number; rides: number } { return { walkers: this.#walkers.length, rides: this.#rides.length } }
    /** For tests: where everybody stands, and where each vehicle is. */
    get places(): Spot[] { return this.#walkers.flatMap(w => [w.at, w.to]) }
    get traffic(): { vehicle: Vehicle; nodes: Doll[]; gone: number; edge: number; waitsAtHome: boolean }[] { return this.#rides.map(r => ({ vehicle: r.vehicle, nodes: r.nodes, gone: r.gone, edge: r.edge, waitsAtHome: r.wait > 0 && !r.isHome })) }

    #chance(): number { return Number(this.#dice.next() >> 11n) / 9007199254740992 }

    /** The village as it stands now. `isNew`: every picture has to be drawn anew. */
    show(b: Base, people: number, busy: ReadonlySet<number>, isNew = false): void {
        if (isNew) { for (const w of this.#walkers) w.pose = -1; for (const r of this.#rides) r.poses.fill(-1) }
        // A base changes in place, so what it was is kept as text
        const print = JSON.stringify(b)
        if (print === this.#print && people === this.#people && busy.size === this.#busy.size && [...busy].every(n => this.#busy.has(n))) return
        if (print !== this.#print) { this.#print = print; this.#base = b.copy(); this.#map = new CrowdMap(b); this.#meadows.clear() }
        this.#people = people; this.#busy = new Set(busy)
        const base = this.#base!, free = this.#map.free
        // Whoever stands where something was built goes somewhere else
        this.#walkers = this.#walkers.filter(w => {
            const stays = free.has(Spot.key(w.at)) && free.has(Spot.key(w.to)) && (w.home === null || base.building(w.home) !== undefined)
            if (!stays) w.node.destroy()
            return stays
        })
        const wanted = people === 0 ? 0 : Math.min(26, 3 + Math.trunc(people / 9)), here = this.#walkers.filter(w => w.home === null).length
        for (let k = here; k < wanted; k++) this.#add(`folk${k % Crowd.folk}`, null, 0.5 + this.#chance() * 0.25)
        for (let k = wanted; k < here; k++) this.#walkers.splice(this.#walkers.findLastIndex(w => w.home === null), 1)[0]!.node.destroy()
        for (const h of base.buildings) {
            const animals = herd(h)
            if (!animals) continue
            const [name, most] = animals
            for (let k = this.#walkers.filter(w => w.home === h.id).length; k < most; k++) this.#add(name, h.id, name === 'hen' ? 0.4 : 0.22)
        }
        this.#rides = this.#rides.filter(r => {
            const h = base.building(r.id), w = h && busy.has(r.id) && Vehicle.of(h.kind, h.level) === r.vehicle ? this.#way(h) : null, stays = w !== null && same(w, r.way)
            if (!stays) for (const n of r.nodes) n.destroy()
            return stays
        })
        for (const h of base.buildings) {
            if (!busy.has(h.id) || this.#rides.some(r => r.id === h.id)) continue
            const v = Vehicle.of(h.kind, h.level), w = v && this.#has(`${v}-front`) ? this.#way(h) : null
            if (!v || !w) continue
            const nodes = Array.from({ length: v === 'train' ? 4 : 1 }, () => this.#layer.addChild(new Doll()))
            this.#rides.push({ id: h.id, vehicle: v, nodes, way: w, house: h, edge: this.#edge(w), gone: 0, isHome: false, wait: this.#chance() * 3, poses: nodes.map(() => -1) })
        }
    }
    /** The view was turned. An aircraft starts along the runway of its picture, which stays as it is; all others keep their way over the land. */
    set turn(t: Turn) {
        if (t.n === this.#turn.n) return
        this.#turn = t
        for (const r of this.#rides) if (r.vehicle === 'plane') { r.way = this.#way(r.house)!; r.edge = this.#edge(r.way) }
        this.move(0)
    }
    #edge(w: Spot[]): number { const n = w.findIndex(s => !this.#base!.isLand(s)); return (n < 0 ? w.length : n) - 0.5 }
    #way(h: Building): Spot[] | null {
        const l = Lane.of(h.kind)
        if (!l) return null
        if (l !== 'air') return CrowdMap.way(this.#base!, h, l)
        // Over the roofs and away
        const [x, y] = this.#turn.corner(h.at.x, h.at.y, Kind.size(h.kind)), back = this.#turn.back
        return Array.from({ length: 35 }, (_, k) => { const [a, b] = back.corner(x + 1, y + 1 - k); return Spot.at(a, b) })
    }
    #near(home: number): Set<SpotKey> {
        let all = this.#meadows.get(home)
        if (!all) {
            all = new Set(); this.#meadows.set(home, all)
            const h = this.#base!.building(home), n = h ? Kind.size(h.kind) : 0
            if (h) for (let y = -2; y < n + 2; y++) for (let x = -2; x < n + 2; x++) { const k = Spot.keyAt(h.at.x + x, h.at.y + y); if (this.#map.free.has(k) && !this.#map.roads.has(k)) all.add(k) }
        }
        return all
    }
    #add(name: string, home: number | null, speed: number): void {
        if (!this.#has(`${name}-front-stand`)) return
        const { roads, free } = this.#map, all = home !== null ? Spot.sorted(this.#near(home)) : Spot.sorted(roads.size > 8 ? [...roads].filter(k => free.has(k)) : free)
        if (all.length === 0) return
        const s = all[Math.trunc(this.#chance() * all.length)]!, node = this.#layer.addChild(new Doll())
        this.#walkers.push({ name, home, node, speed, asideX: 0.28 + this.#chance() * 0.44, asideY: 0.28 + this.#chance() * 0.44, at: s, to: s, from: null, part: 0, rest: this.#chance() * 4, walked: 0, pose: -1, faceX: 1, faceY: 0 })
    }

    /** Everybody goes on for `t` seconds. */
    move(t: number): void {
        this.clock += t
        for (const w of this.#walkers) this.#walk(w, t)
        for (const r of this.#rides) this.#ride(r, t)
    }
    #walk(w: Walker, t: number): void {
        const isFolk = w.home === null
        if (w.rest > 0) w.rest -= t
        else if (w.at === w.to) {
            let to: Spot | null
            if (w.home !== null) { const near = this.#near(w.home), all = CrowdMap.beside(w.at).filter(s => near.has(Spot.key(s))); to = all[Math.min(all.length - 1, Math.trunc(this.#chance() * all.length))] ?? null } else to = this.#map.next(w.at, w.from, this.#chance())
            if (to) { w.to = to; w.part = 0 } else w.rest = 3
        } else {
            w.part += t * w.speed; w.walked += t * w.speed
            if (w.part >= 1) {
                w.from = w.at; w.at = w.to; w.part = 0
                if (this.#chance() < (isFolk ? 0.08 : 0.6)) w.rest = 1.5 + this.#chance() * (isFolk ? 4 : 9)
            }
        }
        const dx = w.to.x - w.at.x, dy = w.to.y - w.at.y, isStep = w.rest <= 0 && w.at !== w.to
        if (isStep) { w.faceX = dx; w.faceY = dy }
        const face = this.#turn.direction(w.faceX, w.faceY), isAway = face[0] + face[1] < 0, at = this.#turn.point(w.at.x + dx * w.part + w.asideX, w.at.y + dy * w.part + w.asideY)
        const frames = isFolk ? 8 : 4, step = isStep ? Math.trunc(w.walked / (isFolk ? 0.5 : 0.4) * frames) % frames : -1, pose = (step + 1) * 2 + (isAway ? 1 : 0)
        if (pose !== w.pose) { const p = this.#pictures.get(`${w.name}-${isAway ? 'back' : 'front'}-${step < 0 ? 'stand' : `walk${step}`}`); if (p) { w.node.wear(p); w.node.visible = !this.#hidden; w.pose = pose } }
        w.node.stretch(face[0] - face[1] < 0 ? -1 : 1, 1)
        w.node.position.set((at[0] - at[1]) * Iso.half, (at[0] + at[1]) * Iso.quarter)
        w.node.zIndex = 5 + (at[0] + at[1]) * 10
    }
    #ride(r: Ride, t: number): void {
        if (r.wait > 0) { r.wait -= t; if (r.wait > 0) return }
        const isAir = r.vehicle === 'plane', end = r.way.length - 1, count = r.nodes.length
        // An aircraft is slow on the ground and quick above it
        const speed = isAir ? 1.2 + Math.min(6, r.gone * 0.7) : 0.55 + Vehicle.speed(r.vehicle) / 170
        r.gone += (r.isHome ? -t : t) * speed
        // A train is home when its last waggon is
        if (r.gone > end + 3 || r.gone < -0.98 * (count - 1) && r.isHome) {
            r.gone = r.isHome ? 0 : end + 2.9
            r.isHome = !r.isHome
            r.wait = r.isHome ? 5 + this.#chance() * 12 : 3 + this.#chance() * 6
            if (r.isHome || count > 1) for (const n of r.nodes) n.visible = false
            return
        }
        const back = r.isHome ? -1 : 1
        for (let k = 0; k < count; k++) {
            // The waggons come behind, whichever way it goes
            const n = r.nodes[k]!, d = r.gone - k * 0.98 * back
            if (d < 0 || d > end) { n.visible = false; continue }
            const q = Math.min(r.way.length - 2, Math.trunc(d)), f = d - q, one = r.way[q]!, two = r.way[q + 1]!, dx = two.x - one.x, dy = two.y - one.y
            const [x, y] = this.#turn.point(one.x + dx * f + 0.5, one.y + dy * f + 0.5), face = this.#turn.direction(dx * back, dy * back), isAway = face[0] + face[1] < 0, pose = isAway ? 1 : 0
            if (r.poses[k] !== pose) { const p = this.#pictures.get(`${k === 0 ? r.vehicle : 'waggon'}-${isAway ? 'back' : 'front'}`); if (p) { n.wear(p); r.poses[k] = pose } }
            n.visible = r.poses[k] !== -1 && !this.#hidden
            n.stretch(face[0] - face[1] < 0 ? -1 : 1, 1)
            const high = isAir ? Math.max(0, d - 4) * 0.42 : 0
            n.position.set((x - y) * Iso.half, (x + y) * Iso.quarter - high * Iso.half)
            let z = 6 + (x + y) * 10
            // The runway lies on the picture of its own airfield
            if (isAir) { const size = Kind.size(r.house.kind), c = this.#turn.corner(r.house.at.x, r.house.at.y, size); z = high > 0 ? 4600 : Math.max(z, (c[0] + c[1] + size) * 10 + 2) }
            // A boat goes through below a bridge, with its bow and stern too
            if (r.vehicle === 'boat' || r.vehicle === 'ship') for (let m = Math.max(0, q - 1); m <= Math.min(r.way.length - 1, q + 2); m++) {
                const s = r.way[m]!, g = Math.abs(m - d) < 1.6 ? this.#base!.groundAt(s) : undefined
                if (g === 'bridge' || g === 'railBridge') { const c = this.#turn.corner(s.x, s.y); z = Math.min(z, (c[0] + c[1]) * 10 + 4.5) }
            }
            n.zIndex = z
            // It comes out of the distance and goes into it: on the ground at the edge of the land, in the air beyond it
            n.alpha = Math.min(1, Math.max(0, isAir ? (r.edge + 4 - d) / 4 : (r.edge - d) / 2.5))
        }
    }
    /** Only its own nodes: the field may keep others in the same container. */
    hide(on: boolean): void {
        if (on === this.#hidden) return
        this.#hidden = on
        for (const w of this.#walkers) w.node.visible = !on && w.pose !== -1
        for (const r of this.#rides) for (const [k, n] of r.nodes.entries()) n.visible = !on && r.poses[k] !== -1 && r.wait <= 0
    }
}
