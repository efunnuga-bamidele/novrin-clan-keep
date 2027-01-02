// `FieldScene` of `Field.swift` without the battle, which draws itself into `action` and `crowd`.
import { Container, Graphics, ImageSource, Sprite, Texture } from 'pixi.js'
import { Base, Grid, Spot, type Building } from '../core/Base.ts'
import { Kind } from '../core/Rules.ts'
import { Ground } from '../core/Traits.ts'
import { Doll } from './Stage.ts'
import { tier, type Art, type Picture as Drawn } from './Art.ts'
import { Iso, Turn, type Point } from './View.ts'
import { country, groundTurn, picture as thing, places, type Place } from './ground/GroundArt.ts'
import { coarse, groundScale, type Grounds } from './ground/Grounds.ts'
import { look as colors } from './ground/Look.ts'
import type { Picture } from './ground/Painter.ts'
import { VillagePaths, type Link, type Standing } from './ground/VillagePaths.ts'
import { Waterways, type Key } from './ground/Waterways.ts'
import type { Land } from './types.ts'

/** What the field shows apart from a battle. Give a new one for every change; `base` may be the same one, changed. */
export interface FieldLook {
    land: Land; isLight: boolean; isFoe: boolean; turn: Turn; base: Base
    /** How modern its roads are, 0 to 2. */
    roads: number
    /** How many people live here, and from which buildings something is on the way. */
    people: number; busy: ReadonlySet<number>
    picked: { building: number } | { wall: Spot } | null
    /** Shares of the work that is done, by building. */
    work: ReadonlyMap<number, number>
    hasGrid: boolean; showsReach: boolean
    ghost: { kind: Kind; level: number; at: Spot; isGood: boolean; id: number | null } | null
    cursor: Spot | null
}
export const fieldLook = (some: Partial<FieldLook> = {}): FieldLook => ({ land: 'vale', isLight: true, isFoe: false, turn: new Turn(), base: new Base(), roads: 0, people: 0, busy: new Set(), picked: null, work: new Map(), hasGrid: false, showsReach: false, ghost: null, cursor: null, ...some })

type Paint = { color: number; alpha?: number }
const standing = (b: Base): Standing[] => b.buildings.map(x => ({ id: x.id, kind: x.kind, at: x.at, size: Kind.size(x.kind) }))
const textureOf = (p: Picture): Drawn => ({ texture: new Texture({ source: new ImageSource({ resource: p.bitmap, scaleMode: 'linear' }) }), box: { x: -p.anchor.x * p.width, y: -p.anchor.y * p.height, width: p.width, height: p.height } })
function free(p: Drawn): void { const image = p.texture.source.resource as ImageBitmap; p.texture.destroy(true); image.close() }
/** Which neighbours are walls: bits as `Turn.beside`. */
export const wallMask = (s: Spot, walls: ReadonlySet<number>): number => Turn.beside.reduce((m, [x, y], n) => walls.has(Spot.keyAt(s.x + x, s.y + y)) ? m | 1 << n : m, 0)

/** One picture with its zero point on its place, and its lamps in the evening. */
export class Piece extends Container {
    /** What it should show; until that is there it keeps what it has. */
    wants = ''
    readonly #body = new Sprite(Texture.EMPTY)
    #glow: Sprite | null = null
    constructor() { super(); this.addChild(this.#body) }
    get texture(): Texture { return this.#body.texture }
    wear(p: Drawn): void {
        const put = (s: Sprite, texture: Texture, b: Drawn['box']) => { s.texture = texture; s.position.set(b.x, b.y); s.setSize(b.width, b.height) }
        put(this.#body, p.texture, p.box)
        if (p.glow) { if (!this.#glow) { this.#glow = new Sprite(); this.#glow.blendMode = 'add'; this.addChild(this.#glow) } put(this.#glow, p.glow.texture, p.glow.box) } else { this.#glow?.destroy(); this.#glow = null }
    }
}

/** Some of the children of a container that others use too. */
class Own {
    readonly children = new Set<Container>()
    readonly #in: Container
    constructor(all: Container) { this.#in = all }
    addChild(...all: Container[]): void { for (const n of all) { this.children.add(n); n.once('removed', () => this.children.delete(n)); this.#in.addChild(n) } }
    clear(): void { for (const n of [...this.children]) n.destroy() }
}

/** The same numbers, the ones whose places are nearest to the middle of the sight at the end. */
export const nearest = (all: readonly number[], places: readonly Point[], { x, y }: Point): number[] => { const far = places.map(p => Math.hypot(p.x - x, (p.y - y) * 2)); return [...all].sort((a, b) => far[b]! - far[a]!) }
/** The ground to paint next: first a coarse one of what is shown, then one for a turn, unless the land is there in any sharpness; then the fine ones in the same order, and last one that may come. */
export function nextGround({ now, turned, ahead }: { now?: GroundKey; turned?: GroundKey; ahead?: GroundKey }, has: (k: GroundKey) => boolean, hasAny: (k: GroundKey) => boolean): GroundKey | undefined {
    const quick = [now, turned].find(k => k && !has(k) && !hasAny(k))
    return quick ? { ...quick, scale: coarse } : [now, turned, ahead].find(k => k && !has(k))
}

/** The grounds of the last lands. A missing one is painted in the worker, one at a time, in the order of `nextGround`. */
class Kept {
    static readonly most = 3
    /** The one used longest ago comes first. */
    readonly all = new Map<string, { of: GroundKey; picture: Drawn }>()
    onDrawn = (): void => {}
    #now?: GroundKey; #turned?: GroundKey; #ahead?: GroundKey; #isBusy = false
    readonly #failed = new Set<string>()
    readonly #grounds: Grounds
    constructor(grounds: Grounds) { this.#grounds = grounds }
    /** Until it is painted the same land in another sharpness will do, but never one that is turned another way: its roads and shores would lie beside everything that stands on them. */
    show(k: GroundKey): { of: GroundKey; picture: Drawn } | undefined {
        this.#now = k; void this.#next()
        const e = this.all.get(name(k)) ?? this.#like(k)
        if (e) this.#use(e.of)
        return e
    }
    #like(k: GroundKey) { return [...this.all.values()].findLast(e => isLike(e.of, k)) }
    /** The coarse one has gone from sight. */
    drop(k: GroundKey): void { const n = name(k), e = this.all.get(n); if (e) { this.all.delete(n); free(e.picture) } }
    isReady(k: GroundKey): boolean { this.#turned = k; void this.#next(); if (!this.all.has(name(k))) return this.#failed.has(name(k)); this.#use(k); return true }
    drawAhead(k: GroundKey): void { this.#ahead = k; void this.#next() }
    #use(k: GroundKey): void { const n = name(k), e = this.all.get(n); if (e) { this.all.delete(n); this.all.set(n, e) } }
    async #next(): Promise<void> {
        if (this.#isBusy) return
        this.#isBusy = true
        // Land and sharpness often change together, and only the last counts
        await Promise.resolve()
        const k = nextGround({ now: this.#now, turned: this.#turned, ahead: this.#ahead }, k => this.all.has(name(k)) || this.#failed.has(name(k)), k => !!this.#like(k) || this.#failed.has(name({ ...k, scale: coarse })))
        if (!k) { this.#isBusy = false; return }
        const p = await this.#grounds.ground(k.land, k.grown, k.turn, k.scale, k.isNight).catch(() => null)
        this.#isBusy = false
        if (p) this.all.set(name(k), { of: k, picture: textureOf(p) }); else this.#failed.add(name(k))
        if (this.#now) this.#use(this.#now)
        this.onDrawn()
        // A coarse one is small and does not count; it goes when nobody waits on it
        for (const [n, e] of this.all) if (e.of.scale === coarse && ![this.#now, this.#turned].some(w => w && isLike(w, e.of) && (w === this.#now || !this.all.has(name(w))))) { this.all.delete(n); free(e.picture) }
        for (const [n, e] of this.all) { if ([...this.all.values()].filter(e => e.of.scale !== coarse).length <= Kept.most) break; if (e.of.scale === coarse) continue; this.all.delete(n); free(e.picture) }
        void this.#next()
    }
}
export interface GroundKey { land: Land; grown: number; turn: Turn; scale: number; isNight: boolean }
const name = (k: GroundKey): string => `${k.land} ${k.grown} ${k.turn.n} ${k.scale} ${k.isNight}`
/** The same land in the same light, seen from the same side. */
const isLike = (a: GroundKey, b: GroundKey): boolean => name({ ...a, scale: b.scale }) === name(b)

export class Field {
    /** At most as long as a turn waits for its pictures, in seconds. */
    static readonly patience = 0.5
    readonly art: Art
    /** Everything; the camera moves it. */
    readonly world = new Container({ isRenderGroup: true })
    /** Ground, plants, buildings and marks, and the troops, shots and people of others, sorted by `zIndex` (`Field.z`). Everybody removes only their own children. */
    readonly action = new Container({ sortableChildren: true })
    get crowd(): Container { return this.action }
    look = fieldLook()
    sharpness = 0
    /** People move. Otherwise nobody is to be seen and the fields are ripe. */
    isAlive = false
    /** Seconds that people have been moving. */
    clock = 0
    readonly #also = new Map<string, readonly string[]>()
    /** Something new wants to be seen. */
    onDrawn = (): void => {}
    /** Ask again whether a turn can be shown. */
    onTurnable = (): void => {}
    /** The view was turned. */
    onTurned = (): void => {}

    readonly #ground = new Own(this.action); readonly #plants = new Own(this.action); readonly #houses = new Own(this.action); readonly #marks = new Own(this.action)
    readonly #grounds: Grounds; readonly #kept: Kept
    readonly #frames: ((seconds: number) => void)[] = []
    readonly #pictures = new Map<string, Drawn>(); readonly #pending = new Map<string, Promise<void>>()
    #dress = ''; #laid = ''
    readonly #water = new Map<string, Drawn>()
    readonly #shown = new Map<string, Piece>()
    readonly #works = new Map<number, { boards: Piece; bar: Graphics }>()
    readonly #over = new Map<string, { alpha?: number; tint?: number; name?: string; isHidden?: boolean }>()
    #planted = ''
    /** The turn that is being prepared: its pictures are not given back. */
    #coming: FieldLook | null = null
    /** What could not be drawn is not asked for again before another land or light, or a turn would wait for it for ever. */
    readonly #lost = new Set<string>()
    #route = ''; #links: Link[] = []; #paths: Drawn | null = null; #pathWay = ''; #ahead: { way: string; picture: Drawn | null } | null = null
    /** Paths are painted one after another, since of two waiting ones the worker would paint only the newest. */
    #lane: Promise<unknown> = Promise.resolve(); #turning = ''
    #border: { landing: ArrayLike<number | boolean>; grid: Grid } | null = null; #isBattle = false

    constructor(art: Art, grounds: Grounds) {
        this.art = art; this.#grounds = grounds; this.#kept = new Kept(grounds)
        this.world.addChild(this.action)
        this.#kept.onDrawn = () => { if (this.#dress !== '') this.#lay(); this.onTurnable(); this.onDrawn() }
    }
    /** Graphics memory of grounds, paths and water. */
    get bytes(): number { let n = 0; for (const p of [...[...this.#kept.all.values()].map(e => e.picture), this.#paths, this.#ahead?.picture, ...this.#water.values()]) if (p) n += p.texture.source.pixelWidth * p.texture.source.pixelHeight * 4; return n }
    /** Everything that stands here is as sharp as the screen shows it, as far as it is in sight. `sharpness`: pixels of the screen to a point. */
    focus(sharpness: number, { x, y, width, height }: { x: number; y: number; width: number; height: number }): void {
        // The largest picture reaches this far from its place
        const far = 380, seen: Texture[] = []
        this.#sight = { x: x + width / 2, y: y + height / 2 }
        for (const n of this.action.children) if ((n instanceof Piece || n instanceof Doll) && n.visible && n.x > x - far && n.y > y - far && n.x < x + width + far && n.y < y + height + far) seen.push(n.texture)
        this.art.look(sharpness, seen)
    }
    onFrame(fn: (seconds: number) => void): void { this.#frames.push(fn) }
    frame(seconds: number): void {
        if (this.isAlive && !this.#isBattle) { const old = Math.trunc(this.clock); this.clock += seconds; if (Math.trunc(this.clock) !== old) this.#ripen() }
        this.#sow()
        if (this.#veil) { this.#veilNode.alpha -= Math.min(seconds, 0.05) / 0.25; if (this.#veilNode.alpha <= 0.01) this.#unveil(); this.onDrawn() }
        for (const f of this.#frames) f(seconds)
    }
    static z(kind: Kind, at: Spot): number { return (at.x + at.y + Kind.size(kind)) * 10 }
    /** Below whoever is on it. */
    static bridge(at: Spot): number { return (at.x + at.y) * 10 + 5 }

    // Battle: the ids of buildings are `b<id>`, of walls `w<Spot.key>`

    /** In a battle there are no works, and the line is shown that troops may not land behind. */
    setBattle(isBattle: boolean, border: { landing: ArrayLike<number | boolean>; grid: Grid } | null = null): void { this.#isBattle = isBattle; this.#border = border; if (!isBattle) { const all = [...this.#over.keys()]; this.#over.clear(); for (const id of all) this.#override(id) } this.#build(); this.#mark() }
    /** Shows it again, if it was hidden. */
    setPiece(id: string, how: { alpha?: number; tint?: number; name?: string }): void { this.#over.set(id, { ...this.#over.get(id), ...how, isHidden: false }); this.#override(id) }
    hidePiece(id: string): void { this.#over.set(id, { ...this.#over.get(id), isHidden: true }); this.#override(id) }
    #override(id: string): void { const n = this.#shown.get(id), o = this.#over.get(id) ?? {}; if (!n) return; n.alpha = o.alpha ?? 1; n.tint = o.tint ?? 0xFFFFFF; n.visible = !o.isHidden; if (o.name) this.dress(n, o.name) }

    // Pictures

    /** Gives a piece a picture by its name. Nothing vanishes: until it is there, the piece keeps what it has, or wears the first of `old` that is there. */
    dress(n: Piece, name: string, old: readonly (string | null)[] = []): void {
        const isNew = n.wants === ''
        n.wants = name
        const p = this.#pictures.get(name)
        if (p) { n.wear(p); return }
        if (isNew) { const like = old.find(o => o && this.#pictures.has(o)); if (like) n.wear(this.#pictures.get(like)!) }
        void this.#ask(name)
    }
    get isFinished(): boolean { return this.#pending.size === 0 && !this.#turning && this.#sown.length === 0 }
    #ask(name: string): Promise<void> {
        const now = this.#pending.get(name)
        if (now) return now
        const dress = this.#dress, { land, isLight } = this.look
        const p = this.art.picture(name, land, !isLight).catch(() => null).then(made => {
            // A late one never takes the place of a newer one
            if (dress !== this.#dress) return
            this.#pending.delete(name)
            if (made) { this.#pictures.set(name, made); for (const n of this.#pieces()) if (n.wants === name) n.wear(made) } else this.#lost.add(name)
            if (this.#pending.size === 0) this.hold()
            this.onDrawn()
        })
        this.#pending.set(name, p)
        return p
    }
    *#pieces(): Iterable<Piece> { for (const n of this.action.children) if (n instanceof Piece) yield n }
    /** The pictures that somebody else shows (`key`: who) stay open too. */
    holdAlso(key: string, names: readonly string[]): void { this.#also.set(key, names); this.hold() }
    /** Only when all new pictures are there are the old sheets given back. */
    hold(): void {
        if (this.#pending.size > 0) return
        const all = new Set<string>()
        for (const n of this.#pieces()) if (this.art.has(n.wants)) all.add(n.wants)
        for (const i of this.#sown) { const p = this.#places[i]!; all.add(thing(p.thing, p.kind, this.look.land)) }
        for (const names of this.#also.values()) for (const n of names) all.add(n)
        if (this.#coming) for (const name of this.#missing(this.#coming, false).names) all.add(name)
        for (const name of this.#pictures.keys()) if (!all.has(name)) this.#pictures.delete(name)
        this.art.hold(all, this.look.land, !this.look.isLight)
    }
    #waterPicture(k: Key): { id: string; scale: number } { const scale = Math.min(this.sharpness, Waterways.sharpest); return { id: `${Waterways.name(k)} ${k.land} ${k.isNight} ${scale}`, scale } }
    async #pour(k: Key): Promise<void> {
        const { id, scale } = this.#waterPicture(k)
        if (this.#water.has(id) || this.#pouring.has(id)) return this.#pouring.get(id)
        const p = this.#grounds.water(k, scale).catch(() => null).then(made => {
            this.#pouring.delete(id)
            if (!made) { this.#lost.add(id); return }
            const t = textureOf(made)
            this.#water.set(id, t)
            for (const n of this.#houses.children) if (n instanceof Piece && n.wants === id) n.wear(t)
            if (this.#pouring.size === 0) this.#dry()
            this.onDrawn()
        })
        this.#pouring.set(id, p)
        return p
    }
    readonly #pouring = new Map<string, Promise<void>>()
    /** Gives back squares that nobody shows, when there are many. */
    #dry(): void {
        if (this.#water.size < 600) return
        const used = new Set<string>(); for (const n of this.#shown.values()) used.add(n.wants)
        for (const [id, t] of this.#water) if (!used.has(id)) { this.#water.delete(id); free(t) }
    }

    // The village

    show(next: FieldLook, sharpness: number): void {
        const old = this.look, isFirst = this.#dress === '', isTurned = next.turn.n !== old.turn.n, dress = `${next.land} ${next.isLight}`, isOther = dress !== this.#dress
        this.look = next; this.sharpness = sharpness
        if (isTurned || isOther) this.#coming = null
        if (isOther) {
            this.#dress = dress; this.#pending.clear(); this.#pictures.clear(); this.#lost.clear()
            // What stands there keeps its old picture until the new one comes
            for (const n of this.#pieces()) if (this.art.has(n.wants)) void this.#ask(n.wants)
        }
        if (next.land !== old.land || next.isFoe !== old.isFoe) { for (const n of this.#shown.values()) n.destroy(); this.#shown.clear(); this.#putPaths(null) }
        // Before the paths, so that the worker hears first of the coarse ground
        this.#lay()
        const way = this.#way(next)
        if (way !== this.#pathWay) {
            this.#pathWay = way
            if (this.#ahead?.way === way) { this.#putPaths(this.#ahead.picture); this.#ahead = null } else { if (isTurned || next.base.grown !== old.base.grown) this.#putPaths(null); this.#pave(way) }
        }
        this.#plant(); this.#build(); this.#ripen(); this.#mark()
        if (isTurned && !isFirst) this.onTurned()
        this.hold()
    }
    /** Where the paths run, for which land, light and turn. */
    #way(l: FieldLook): string {
        const all = standing(l.base), route = VillagePaths.centers(all, l.ghost?.id ?? undefined), served = VillagePaths.served(all, (x, y) => Ground.isRoad(l.base.ground.get(Spot.keyAt(x, y)))), now = JSON.stringify([route, served])
        if (now !== this.#route) { this.#route = now; this.#links = VillagePaths.trodden(route, served) }
        return JSON.stringify([this.#links, l.land, l.base.grown, l.isLight, l.turn.n])
    }
    #paint(way: string): Promise<Drawn | null> {
        const [links, land, grown, light, turn] = JSON.parse(way) as [Link[], Land, number, boolean, number]
        const p = this.#lane.then(() => links.length > 0 && (way === this.#pathWay || way === this.#turning) ? this.#grounds.paths(links, land, grown, light, new Turn(turn)) : null).catch(() => null).then(p => p && textureOf(p))
        this.#lane = p
        return p
    }
    #pave(way: string): void { void this.#paint(way).then(p => { if (way === this.#pathWay) { this.#putPaths(p); this.onDrawn() } else if (p) free(p) }) }
    readonly #pathNode = new Piece()
    #putPaths(p: Drawn | null): void {
        const old = this.#paths
        this.#paths = p
        this.#pathNode.zIndex = -1000; this.#pathNode.visible = p !== null
        if (p) { this.#pathNode.wear(p); if (!this.#pathNode.parent) this.#ground.addChild(this.#pathNode) } else this.#pathNode.wear({ texture: Texture.EMPTY, box: { x: 0, y: 0, width: 1, height: 1 } })
        if (old && old !== p) free(old)
    }
    #groundKey(l: FieldLook, sharpness = this.sharpness, grown = l.base.grown): GroundKey { const g = l.land === 'vale' ? grown : 0; return { land: l.land, grown: g, turn: groundTurn(l.land, l.turn), scale: groundScale(l.land, g, sharpness), isNight: !l.isLight } }
    /** Draws the ground of a battle that may come next. */
    drawAhead(land: Land, sharpness: number): void { this.#kept.drawAhead(this.#groundKey({ ...this.look, land }, sharpness, 0)) }
    /** The finished ground of this land, sharpness and light lies there. */
    get isGrounded(): boolean { return this.#laid === name(this.#groundKey(this.look)) }
    /** The colour round everything. */
    get background(): number { return this.#plain(colors(this.look.land).around) }
    #plain(c: readonly number[]): number { const k = this.look.isLight ? [1, 1, 1] : [0.44, 0.48, 0.66], add = this.look.isLight ? [0, 0, 0] : [0.015, 0.02, 0.05]; return c.reduce((n, v, i) => n * 256 + Math.round(Math.min(1, v * k[i]! + add[i]!) * 255), 0) }
    readonly #earth = new Piece(); readonly #flat = new Graphics()
    #lies: { of: GroundKey; picture: Drawn } | null = null; #veil: { of: GroundKey; picture: Drawn } | null = null; readonly #veilNode = new Piece()
    #unveil(): void {
        if (!this.#veil) return
        this.#veilNode.removeFromParent(); this.#veilNode.wear({ texture: Texture.EMPTY, box: { x: 0, y: 0, width: 1, height: 1 } })
        this.#kept.drop(this.#veil.of); this.#veil = null
    }
    #lay(): void {
        const e = this.#kept.show(this.#groundKey(this.look)), old = this.#lies
        this.#laid = e ? name(e.of) : ''; this.#lies = e ?? null
        if (old !== this.#lies) {
            this.#unveil()
            // The coarse one goes softly from over the fine one
            if (e && old && old.of.scale === coarse && isLike(old.of, e.of)) { this.#veil = old; this.#veilNode.wear(old.picture); this.#veilNode.alpha = 1; this.#veilNode.zIndex = -8999; this.#ground.addChild(this.#veilNode) }
        }
        for (const n of [this.#flat, this.#earth]) { n.zIndex = -9000; if (!n.parent) this.#ground.addChild(n) }
        this.#earth.visible = !!e; this.#flat.visible = !e
        if (e) this.#earth.wear(e.picture)
        else { const g = this.look.base.grid; this.#earth.wear({ texture: Texture.EMPTY, box: { x: 0, y: 0, width: 1, height: 1 } }); this.#flat.clear().poly(this.#diamond(g.low, g.low, g.side, g.side)).fill(this.#plain(colors(this.look.land).ground)) }
    }
    /** What grows on the land now. For another light it only gets other pictures, and for another side or size of the field other places. */
    #plant(): void {
        const { land, turn, base: { grown } } = this.look, way = `${land} ${grown} ${turn.n}`
        if (way === this.#planted) return
        const isOther = this.#planted.split(' ')[0] !== land
        this.#planted = way
        const more = 2 * grown, move = (v: number) => v < 0 ? v - more : v > 32 ? v + more : v, all = places(land, 1, grown)
        this.#places = [...all.inside, ...all.outside, ...land === 'vale' ? country().map(p => ({ ...p, x: move(p.x), y: move(p.y) })) : []]
        if (isOther) { this.#plants.clear(); this.#grown = []; this.#sown = this.#places.map((_, n) => n) }
        // A land has the same plants at every size, in the same order, so those that are there only move
        for (const [i, n] of this.#grown.entries()) if (n) this.#root(n, this.#places[i]!)
        if (this.#sown.length > 0) { const { x, y } = this.#sight; this.#sown = nearest(this.#sown, this.#places.map(p => this.#rootOf(p)), { x, y }) }
    }
    #places: Place[] = []; #grown: (Piece | undefined)[] = []
    /** What is still to be planted, the next one last. */
    #sown: number[] = []
    /** The middle of what is seen. */
    #sight: Point = { x: 0, y: 500 }
    #rootOf(p: Place): Point { const [x, y] = groundTurn(this.look.land, this.look.turn).point(p.x, p.y); return Iso.point(x, y) }
    #root(n: Piece, p: Place): void {
        const { land, turn, base: { grid } } = this.look, [x, y] = groundTurn(land, turn).point(p.x, p.y), at = Iso.point(x, y), high = grid.low + grid.side, isInside = x > grid.low && y > grid.low && x < high && y < high
        n.position.set(at.x, at.y); n.scale.set(p.size)
        n.zIndex = isInside ? -850 + (x + y) * 0.1 : (x + y) * 10
        n.alpha = isInside && land !== 'vale' ? 0.85 : 1
    }
    /** Plants for some milliseconds, and the rest in the next frames. */
    #sow(ms = 4): void {
        if (this.#sown.length === 0) return
        const t = performance.now()
        while (this.#sown.length > 0 && performance.now() - t < ms) for (const i of this.#sown.splice(-20).reverse()) {
            const n = new Piece(), p = this.#places[i]!
            this.dress(n, thing(p.thing, p.kind, this.look.land)); this.#root(n, p); this.#grown[i] = n; this.#plants.addChild(n)
        }
        this.onDrawn()
    }
    #house(kind: Kind, level: number): [string, (string | null)[]] {
        const a = this.art, foe = this.look.isFoe, size = Kind.size(kind), lower = Array.from({ length: Math.max(0, level - 1) }, (_, n) => a.building(kind, level - 1 - n, foe))
        return [a.building(kind, level, foe) ?? '', [...lower, a.scaffold(size)]]
    }
    #wall(s: Spot, turn = this.look.turn): string { const b = this.look.base; return this.art.wall(b.wallLevel, turn.four(wallMask(s, b.walls)), b.live.has(Spot.key(s))) ?? '' }
    /** Fields are sown, grow and are ripe, each in its own time. While nobody moves they are ripe. */
    #ripen(): void {
        if (this.#isBattle) return
        for (const b of this.look.base.buildings) {
            const n = b.kind === 'farm' ? this.#shown.get(`b${b.id}`) : undefined
            if (!n) continue
            const t = (Math.trunc(this.clock) + b.id * 37) % 120, name = `farm${tier(b.level)}${!this.isAlive || t >= 70 ? '' : t < 35 ? '.young' : '.half'}`
            if (this.art.has(name) && n.wants !== name) this.dress(n, name)
        }
    }
    /** Every square of water, road or rails as it is seen, and its bridge. */
    *#squares(l: FieldLook): Iterable<{ id: string; at: Spot; z: number; key?: Key; bridge?: string }> {
        const laid = l.base.ground, { turn } = l, is = (f: (g: Ground | undefined) => boolean) => (x: number, y: number) => f(laid.get(Spot.keyAt(x, y)))
        for (const [k, g] of laid) {
            const s = Spot.of(k), [x, y] = turn.corner(s.x, s.y), at = { x, y }
            // A road goes on over its bridges, and water goes on below them
            const [of, like, z]: ['water' | 'road' | 'rail', typeof Ground.isRoad, number] = Ground.isWater(g) ? ['water', Ground.isWater, -900] : Ground.isRoad(g) ? ['road', Ground.isRoad, -899] : ['rail', Ground.isRail, -898]
            yield { id: `g${s.x}.${s.y}`, at, z, key: Waterways.key(of, at, turn.eight(Waterways.mask(s, is(like))), l.land, of === 'road' ? l.roads : 0, !l.isLight) }
            if (g !== 'bridge' && g !== 'railBridge') continue
            const isRail = g === 'railBridge', on = is(isRail ? Ground.isRail : Ground.isRoad), name = this.art.bridge(l.roads, isRail, (on(s.x - 1, s.y) || on(s.x + 1, s.y)) !== turn.swaps)
            if (name) yield { id: `h${s.x}.${s.y}`, at, z: Field.bridge(at), bridge: name }
        }
    }
    #build(): void {
        const l = this.look, { turn, base } = l, wanted = new Set<string>()
        const want = (id: string, at: Spot, z: number, put: (n: Piece) => void) => {
            wanted.add(id)
            let n = this.#shown.get(id)
            if (!n) { n = new Piece(); this.#shown.set(id, n); this.#houses.addChild(n) }
            const p = Iso.point(at.x, at.y)
            n.position.set(p.x, p.y); n.zIndex = z
            put(n); this.#override(id)
        }
        for (const b of base.buildings) if (l.ghost?.id !== b.id) { const at = this.#corner(b); want(`b${b.id}`, at, Field.z(b.kind, at), n => { const [name, old] = this.#house(b.kind, b.level); if (b.kind !== 'farm' || !n.wants.startsWith(name)) this.dress(n, name, old) }) }
        for (const q of this.#squares(l)) want(q.id, q.at, q.z, n => {
            if (!q.key) { this.dress(n, q.bridge!); return }
            const { id } = this.#waterPicture(q.key), p = this.#water.get(id)
            if (n.wants === id) return
            n.wants = id
            if (p) n.wear(p); else void this.#pour(q.key)
        })
        for (const k of base.walls) { const s = Spot.of(k), [x, y] = turn.corner(s.x, s.y); want(`w${k}`, { x, y }, Field.z('wall', { x, y }), n => this.dress(n, this.#wall(s))) }
        for (const [id, n] of this.#shown) if (!wanted.has(id)) { n.destroy(); this.#shown.delete(id) }
        for (const [id, w] of this.#works) if (this.#isBattle || !l.work.has(id) || l.ghost?.id === id || !base.building(id)) { w.boards.destroy(); w.bar.destroy(); this.#works.delete(id) }
        if (!this.#isBattle) for (const [id, part] of l.work) {
            const b = base.building(id)
            if (!b || l.ghost?.id === id) continue
            let w = this.#works.get(id)
            if (!w) { w = { boards: new Piece(), bar: new Graphics() }; this.dress(w.boards, this.art.scaffold(Kind.size(b.kind)) ?? ''); this.#houses.addChild(w.boards, w.bar); this.#works.set(id, w) }
            const at = this.#corner(b), p = Iso.point(at.x, at.y), y = p.y + Kind.size(b.kind) * 16 - 58
            w.boards.position.set(p.x, p.y); w.boards.zIndex = Field.z(b.kind, at) + 1
            w.bar.position.set(p.x, y); w.bar.zIndex = w.boards.zIndex + 5000
            w.bar.clear().rect(-29, -4.5, 58, 9).fill({ color: 0x0D0D0D, alpha: 0.8 }).rect(-27, -2.5, 54 * Math.max(0.02, part), 5).fill(0xFFCC4D)
        }
    }
    #corner(b: Pick<Building, 'at' | 'kind'>): Spot { const [x, y] = this.look.turn.corner(b.at.x, b.at.y, Kind.size(b.kind)); return { x, y } }

    // Turning

    /** What looks different from another side: water, roads, rails, bridges, walls and fences. */
    #missing(l: FieldLook, isOnlyNew = true): { names: string[]; keys: Key[] } {
        const names = new Set<string>(), keys = new Map<string, Key>()
        for (const q of this.#squares(l)) { if (q.bridge) names.add(q.bridge); if (q.key) keys.set(this.#waterPicture(q.key).id, q.key) }
        for (const k of l.base.walls) names.add(this.#wall(Spot.of(k), l.turn))
        names.delete('')
        return { names: [...names].filter(n => !isOnlyNew || !this.#pictures.has(n) && !this.#lost.has(n)), keys: [...keys].filter(([id]) => !this.#water.has(id) && !this.#lost.has(id)).map(k => k[1]) }
    }
    /** Whether everything for this turn of the view is there. If not it is drawn, and until then the old turn stays: ground, paths, water, roads and all that stands change at once. */
    canTurn(next: FieldLook, sharpness: number): boolean {
        const l = this.look
        if (this.#dress === '' || next.land !== l.land || next.base.grown !== l.base.grown || next.isLight !== l.isLight || next.isFoe !== l.isFoe || sharpness !== this.sharpness) return true
        this.#coming = next
        const hasGround = this.#kept.isReady(this.#groundKey(next)), way = this.#way(next), { names, keys } = this.#missing(next), hasPaths = this.#ahead?.way === way || this.#pathWay === way
        if (hasGround && hasPaths && names.length === 0 && keys.length === 0) return true
        if (this.#turning === way || (hasPaths && names.length === 0 && keys.length === 0)) return false
        this.#turning = way
        void Promise.all([hasPaths ? null : this.#paint(way), ...names.map(n => this.#ask(n)), ...keys.map(k => this.#pour(k))]).then(([p]) => {
            const isIt = this.#turning === way
            if (isIt) this.#turning = ''
            if (!hasPaths && isIt && this.#pathWay !== way) { if (this.#ahead?.picture) free(this.#ahead.picture); this.#ahead = { way, picture: p ?? null } } else if (p) free(p)
            if (isIt) this.onTurnable()
        })
        return false
    }

    // Marks

    #seen(x: number, y: number): Point { return this.look.turn.screen(x, y) }
    #diamond(x: number, y: number, w: number, d: number): Point[] { return [this.#seen(x, y), this.#seen(x + w, y), this.#seen(x + w, y + d), this.#seen(x, y + d)] }
    /** Lines are no thinner when the field is seen from far. */
    zoom = 1
    #line(z: number, draw: (g: Graphics) => void, color: number, alpha: number, width: number, fill?: Paint): void {
        const g = new Graphics()
        draw(g)
        if (fill) g.fill(fill)
        g.stroke({ color, alpha, width: width / Math.min(1, this.zoom), join: 'round' }); g.zIndex = z
        this.#marks.addChild(g)
    }
    #circle(x: number, y: number, r: number, isDashed: boolean): (g: Graphics) => void {
        const m = this.#seen(x, y), w = Iso.round(r)
        if (!isDashed) return g => void g.ellipse(m.x, m.y, w, w / 2)
        // 14 drawn and 10 left out, along the line
        return g => {
            const at = (a: number): Point => ({ x: m.x + Math.cos(a) * w, y: m.y + Math.sin(a) * w / 2 }), steps = Math.ceil(w * 2)
            let way = 0, last = at(0), isOn = false
            for (let n = 1; n <= steps; n++) { const p = at(n / steps * 2 * Math.PI), on = way % 24 < 14; if (on) { if (!isOn) g.moveTo(last.x, last.y); g.lineTo(p.x, p.y) } isOn = on; way += Math.hypot(p.x - last.x, p.y - last.y); last = p }
        }
    }
    #reach(k: Kind, at: Spot, isStrong: boolean): void {
        const r = Kind.reach(k), h = Kind.size(k) / 2, blind = Kind.blind(k), color = k === 'kite' ? 0x8CCCFF : 0xFFDB73, alpha = k === 'kite' ? isStrong ? 0.95 : 0.6 : isStrong ? 0.95 : 0.55
        if (r === undefined) return
        this.#line(6000, this.#circle(at.x + h, at.y + h, r, k === 'kite'), color, alpha, isStrong ? 2.4 : 1.5, isStrong && k !== 'kite' ? { color, alpha: 0.08 } : undefined)
        if (blind > 0) this.#line(6000, this.#circle(at.x + h, at.y + h, blind, true), color, alpha, 1.5)
    }
    #mark(): void {
        this.#marks.clear()
        const l = this.look, { base } = l, lines = (all: [number, number, number, number][]) => (g: Graphics) => { for (const [a, b, c, d] of all) { const p = this.#seen(a, b), q = this.#seen(c, d); g.moveTo(p.x, p.y).lineTo(q.x, q.y) } }, poly = (x: number, y: number, w: number) => (g: Graphics) => void g.poly(this.#diamond(x, y, w, w))
        if (l.hasGrid) {
            const { low, high } = base.land, all: [number, number, number, number][] = []
            for (let v = low; v <= high; v++) all.push([v, low, v, high], [low, v, high, v])
            this.#line(-840, lines(all), l.isLight ? 0x1A1A1A : 0xFFFFFF, l.isLight ? 0.16 : 0.13, 1)
            this.#line(-839, poly(low, low, high - low), 0xFFFFFF, 0.6, 2)
        }
        if (this.#border) {
            const { landing, grid } = this.#border, open = (x: number, y: number) => !grid.contains({ x, y }) || !!landing[grid.index({ x, y })], all: [number, number, number, number][] = []
            for (let n = 0; n < landing.length; n++) {
                const { x, y } = grid.spot(n)
                if (open(x, y)) continue
                if (open(x - 1, y)) all.push([x, y, x, y + 1]); if (open(x + 1, y)) all.push([x + 1, y, x + 1, y + 1]); if (open(x, y - 1)) all.push([x, y, x + 1, y]); if (open(x, y + 1)) all.push([x, y + 1, x + 1, y + 1])
            }
            this.#line(-838.5, lines(all), 0x141F33, 0.4, 5); this.#line(-838, lines(all), 0xFFF2D9, 0.85, 2)
        }
        if (l.showsReach) for (const b of base.buildings) if (!this.#isBattle || (Kind.isDefence(b.kind) && !this.#over.get(`b${b.id}`)?.isHidden)) this.#reach(b.kind, b.at, false)
        if (l.picked && 'wall' in l.picked) this.#line(6001, poly(l.picked.wall.x, l.picked.wall.y, 1), 0xFFFFFF, 1, 3, { color: 0xFFFFFF, alpha: 0.25 })
        else if (l.picked) { const b = base.building(l.picked.building); if (b && l.ghost?.id !== b.id) { this.#line(-830, poly(b.at.x, b.at.y, Kind.size(b.kind)), 0xFFFFFF, 1, 3, { color: 0xFFFFFF, alpha: 0.18 }); this.#reach(b.kind, b.at, true) } }
        if (l.ghost) {
            const g = l.ghost, k = g.isGood ? 0x73F299 : 0xFF6659, size = Kind.size(g.kind), n = new Piece(), at = this.#corner(g), p = Iso.point(at.x, at.y)
            this.#line(6990, poly(g.at.x, g.at.y, size), k, 1, 3, { color: k, alpha: 0.35 })
            const [name, old] = Kind.isWall(g.kind) ? [this.art.wall(g.level, l.turn.four(wallMask(g.at, base.walls)), g.kind === 'fence') ?? '', []] : this.#house(g.kind, g.level)
            this.dress(n, name, old)
            n.position.set(p.x, p.y); n.zIndex = 7000; n.alpha = 0.85
            this.#marks.addChild(n)
            this.#reach(g.kind, g.at, true)
            // Not by colour alone
            const m = Iso.point(at.x + size, at.y + size)
            this.#line(7001, c => void c.ellipse(m.x, m.y + 14, 17, 17), k, 1, 2, { color: 0x141414, alpha: 0.85 })
            this.#line(7002, c => void (g.isGood ? c.moveTo(m.x - 9, m.y + 14).lineTo(m.x - 2, m.y + 21).lineTo(m.x + 10, m.y + 7) : c.moveTo(m.x - 8, m.y + 22).lineTo(m.x + 8, m.y + 6).moveTo(m.x + 8, m.y + 22).lineTo(m.x - 8, m.y + 6)), k, 1, 4)
        }
        if (l.cursor) this.#line(7100, poly(l.cursor.x + 0.04, l.cursor.y + 0.04, 0.92), 0xFFE666, 1, 3.5)
    }
}
