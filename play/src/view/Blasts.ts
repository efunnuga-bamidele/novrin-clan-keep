// `Blasts.swift`: flashes, smoke, dust and flying stones of a battle. Each picture follows from the battle's step alone, so pause, speed and replays need nothing of their own.
// On the Mac y goes up: here every way up is taken off y, and every angle is the other way round.
import type { Container } from 'pixi.js'
import type { Battle, Event, ShotKind } from '../core/Battle.ts'
import { Kind, Rules } from '../core/Rules.ts'
import { Doll, type Pictures } from './Stage.ts'
import { Iso, Turn } from './View.ts'

type What = { is: 'hit' | 'beaten' | 'muzzle' | 'bolt' } | { is: 'blast'; kind: ShotKind | undefined } | { is: 'fall'; kind: Kind } | { is: 'thorns'; reach: number }
export interface Effect { what: What; x: number; y: number; z: number; toX: number; toY: number; toZ: number; born: number; lasts: number; flashes: boolean }
/** One small picture at a moment. `tint`: white leaves its own colours. */
export type Lay = (name: string, x: number, y: number, z: number, size: number, wide: number, turn: number, alpha: number, tint: number) => void

const white = 0xFFFFFF, strikers = new Set(['ram', 'slinger', 'storm', 'gunner', 'drone', 'tank', 'copter', 'jet'])
/** A number between 0 and 1 that is always the same for the same effect and bit. */
const luck = (e: Effect, n: number): number => { const v = Math.sin(e.x * 12.99 + e.y * 78.23 + e.born * 3.7 + n * 37.72) * 43758.55; return v - Math.floor(v) }
const sizes: Partial<Record<ShotKind, number>> = { boulder: 1.2, bomb: 1.25, rocket: 0.9, missile: 0.9, storm: 0.8, flak: 0.8, lance: 0.65 }

function puff(lay: Lay, e: Effect, age: number, isCalm: boolean, n: number, x: number, y: number, size: number, alpha: number, tint: number, z: number): void {
    lay(n % 2 ? 'fx.puff1' : 'fx.puff0', x, y, z + n * 0.01, size, 1, isCalm ? 0 : -(luck(e, n + 50) * 6 + age * 0.02), Math.max(0, Math.min(1, alpha)), tint)
}
/** Thrown up, comes down, hops once and fades. */
function thrown(lay: Lay, e: Effect, age: number, x: number, y: number, n: number, name: string, reach: number, high: number, size: number, over: number): void {
    const u = age / over
    if (u >= 1) return
    const a = luck(e, n) * 2 * Math.PI, far = (0.45 + luck(e, n + 9) * 0.55) * reach * Math.min(1, u * 1.15), isCoin = name === 'fx.coin'
    const up = u < 0.62 ? Math.sin(u / 0.62 * Math.PI) * high * (0.7 + luck(e, n + 17) * 0.5) : Math.sin((u - 0.62) / 0.38 * Math.PI) * high * 0.18
    lay(name, x + Math.cos(a) * far, y - Math.sin(a) * far / 2 - up, 5360 + n * 0.01, size * (0.75 + luck(e, n + 25) * 0.5), isCoin ? Math.max(0.25, Math.abs(Math.cos(age * 0.45 + n))) : 1, isCoin ? 0 : age * 0.25 * (n % 2 === 0 ? -1 : 1), Math.min(1, (1 - u) * 5), white)
}
/** Lays the bits of an effect, `age` steps after it began. `e` is as it is seen. With `isCalm` nothing moves: a still flash and a puff that fades. */
export function bits(e: Effect, age: number, isCalm: boolean, lay: Lay): void {
    if (age < 0 || age >= e.lasts) return
    const px = (e.x - e.y) * Iso.half, py = (e.x + e.y) * Iso.quarter - e.z * Iso.half, t = age / e.lasts, w = e.what
    switch (w.is) {
        case 'hit': puff(lay, e, age, isCalm, 0, px, py - (isCalm ? 0 : 4 * t), isCalm ? 0.36 : 0.22 + 0.24 * t, 0.9 * (1 - t), 0xFFF3DA, 5340); return
        case 'beaten':
            for (let n = 0; n < (isCalm ? 1 : 3); n++) puff(lay, e, age, isCalm, n, px + (isCalm ? 0 : (n - 1) * (5 + 9 * t)), py - (isCalm ? 6 : 4 + n % 2 * 6 + 12 * t), isCalm ? 0.6 : 0.34 + 0.3 * t, 0.95 * (1 - t), white, 5330)
            return
        case 'blast': {
            const k = w.kind, s = (k && sizes[k]) ?? 1, isStorm = k === 'storm'
            if (e.flashes && age < 5) lay('fx.flash', px, py - 8 * s, 5380, isCalm ? s * 0.8 : s * (0.6 + age * 0.12), 1, -luck(e, 3), isCalm ? 1 : Math.min(1, (5 - age) / 2), white)
            if (isCalm) { puff(lay, e, age, true, 0, px, py - 10 * s, s * 1.1, 0.85 * (1 - t), isStorm ? 0xF2EDDD : 0xB9AC9C, 5350); return }
            if (k !== 'lance' && k !== 'flak' && age < 10) lay('fx.ring', px, py, 5345, s * (0.5 + age * 0.14), 1, 0, (1 - age / 10) * 0.9, white)
            // Warm at first, then smoke
            const isWarm = age < 4, count = k === 'lance' ? 5 : 7
            for (let n = 0; n < count; n++) {
                const a = (n + luck(e, n) * 0.7) / count * 2 * Math.PI, out = (1 - (1 - t) ** 3) * (17 + luck(e, n + 9) * 13) * s, rise = (n % 3 === 0 ? 34 : 17) * t * s
                const tone = isWarm && !isStorm ? n % 2 === 0 ? 0xFFB347 : 0xFF8F3C : isStorm ? 0xFFF4CF : k === 'lance' ? 0xF3E6CC : n % 2 === 0 ? 0xD8C9B4 : 0xA89A8C
                puff(lay, e, age, false, n, px + Math.cos(a) * out, py - (Math.sin(a) * out * 0.55 + 7 * s + rise), s * (0.42 + 0.5 * Math.min(1, t * 2.2)), Math.min(1, (1 - t) * 1.7), tone, 5350)
            }
            if (!isStorm && k !== 'lance' && k !== 'flak' && k !== 'missile') for (let n = 0; n < (k === 'rocket' ? 3 : 5); n++) thrown(lay, e, age, px, py, n, 'fx.stone', 46 * s, 42 * s, 0.9, 20)
            return
        }
        case 'fall': {
            const k = w.kind, size = Kind.size(k), wide = size * 32, isWall = k === 'wall', dust = isWall ? 18 : 26, count = isWall ? 4 : 5 + size * 2
            if (age < dust) {
                const d = age / dust
                if (isCalm) puff(lay, e, age, true, 0, px, py - wide * 0.3, wide / 30, 0.8 * (1 - d), 0xEADCC2, 5300)
                else for (let n = 0; n < count; n++) {
                    const a = (n + luck(e, n) * 0.6) / count * 2 * Math.PI, out = wide * (n % 2 === 0 ? 0.15 + 0.35 * d : 0.35 + 0.4 * (1 - (1 - d) ** 2))
                    puff(lay, e, age, false, n, px + Math.cos(a) * out, py - (Math.sin(a) * out * 0.5 + wide * 0.22 + 14 * d), (isWall ? 0.5 : 0.75 + size * 0.14) * (0.7 + 0.6 * d), Math.min(1, (1 - d) * 1.6), n % 3 === 0 ? 0xCDBB9E : 0xEADCC2, 5300)
                }
            }
            if (isCalm) return
            if (isWall) { for (let n = 0; n < 3; n++) thrown(lay, e, age, px, py, n, 'fx.stone', 34, 26, 0.9, 16); return }
            if (Kind.isStore(k) || k === 'keep' || k === 'works') for (let n = 0; n < (k === 'keep' ? 10 : 7); n++) thrown(lay, e, age, px, py, n, k === 'hive' || k === 'cellar' || k === 'keep' && n % 2 === 0 ? 'fx.coin' : 'fx.block', wide * 1.05, 62, 1, 28)
            // Thin smoke over the rubble: each wisp rises, is gone, and the next one follows
            if (age > 14) for (let n = 0; n <= size; n++) {
                const u = (age - 14) / 34 + n / (size + 1), v = u - Math.floor(u)
                puff(lay, e, age, false, n + 20, px + (luck(e, n + 70) - 0.5) * wide * 0.7 + Math.sin(u * 3) * 5, py - wide * 0.1 - v * 62, 0.35 + v * 0.6, Math.sin(v * Math.PI) * 0.7 * Math.min(1, (1 - t) * 3) * Math.min(1, (age - 14) / 10), 0x9C938A, (e.x + e.y) * 10 + 5)
            }
            return
        }
        case 'muzzle': {
            const qx = (e.toX - e.toY) * Iso.half, qy = (e.toX + e.toY) * Iso.quarter - e.toZ * Iso.half, turn = Math.atan2(qy - py, qx - px)
            if (e.flashes && age < 3) lay('fx.muzzle', px, py, 5320, isCalm ? 0.9 : 0.8 + age * 0.15, 1, turn, isCalm ? 1 : Math.min(1, 3 - age), white)
            if (!isCalm || e.flashes) puff(lay, e, age, isCalm, 0, px + (isCalm ? 0 : Math.cos(turn) * 14 * t), py + (isCalm ? 0 : Math.sin(turn) * 14 * t - 5 * t), 0.18 + (isCalm ? 0.1 : 0.2 * t), 0.7 * (1 - t), 0xF4EEE2, 5319)
            return
        }
        case 'bolt': {
            const qx = (e.toX - e.toY) * Iso.half, qy = (e.toX + e.toY) * Iso.quarter - e.toZ * Iso.half, far = Math.hypot(qx - px, qy - py), count = Math.max(1, Math.min(8, Math.round(far / 42))), turn = Math.atan2(qy - py, qx - px), long = far / count / 45
            for (let n = 0; n < count; n++) { const u = (n + 0.5) / count; lay('shot.spark', px + (qx - px) * u, py + (qy - py) * u, 5310 + n * 0.01, 1.35, long / 1.35, turn, Math.min(1, (1 - t) * 3), white) }
            if (e.flashes && age < 5) lay('fx.spark', qx, qy, 5315, isCalm ? 0.6 : 0.45 + age * 0.07, 1, -luck(e, 1), isCalm ? 1 : Math.min(1, (5 - age) / 2), white)
            return
        }
        case 'thorns': lay('fx.ring', px, py, -810, w.reach / 0.7, 1, 0, 0.55 * (1 - t), 0xBFFF8C)
    }
}

export class Blasts {
    /** Never more pictures than this, and never more effects waiting for one. */
    static readonly most = 260
    static readonly mostEffects = 160
    static readonly names = ['fx.puff0', 'fx.puff1', 'fx.block', 'fx.coin', 'fx.flash', 'fx.muzzle', 'fx.ring', 'fx.spark', 'fx.stone', 'shot.spark']
    effects: Effect[] = []
    turn = new Turn()
    readonly #layer: Container
    readonly #pictures: Pick<Pictures, 'get'>
    readonly #nodes: Doll[] = []
    #used = 0
    readonly #seen: Effect = { what: { is: 'hit' }, x: 0, y: 0, z: 0, toX: 0, toY: 0, toZ: 0, born: 0, lasts: 0, flashes: false }
    constructor(layer: Container, pictures: Pick<Pictures, 'get'>) { this.#layer = layer; this.#pictures = pictures }
    get shown(): number { return this.#nodes.filter(n => n.visible).length }
    clear(): void { this.effects = []; for (const n of this.#nodes) n.visible = false }

    #add(what: What, x: number, y: number, z: number, at: number, lasts: number, toX = x, toY = y, toZ = z): void {
        // At most three full flashes a second in one place
        let near = 0
        const canFlash = what.is === 'blast' || what.is === 'muzzle' || what.is === 'bolt'
        if (canFlash) for (const e of this.effects) if (e.flashes && at - e.born < Rules.second && Math.hypot(e.x - x, e.y - y) < 2) near++
        if (this.effects.length >= Blasts.mostEffects) this.effects.splice(Math.max(0, this.effects.findIndex(e => e.what.is === 'hit')), 1)
        this.effects.push({ what, x, y, z, toX, toY, toZ, born: at, lasts, flashes: canFlash && near < 3 })
    }
    #hit(x: number, y: number, z: number, now: number): void { if (!this.effects.some(e => e.what.is === 'hit' && now - e.born < 4 && Math.hypot(e.x - x, e.y - y) < 0.4)) this.#add({ is: 'hit' }, x, y, z, now, 9) }
    happen(events: readonly Event[], b: Battle, isCalm: boolean): void {
        const now = b.step
        let hasJumped = false
        for (const e of events) {
            if (e.is === 'burst') this.#add({ is: 'blast', kind: e.kind }, e.x / 1000, e.y / 1000, e.kind === 'lance' ? 0.9 : e.kind === 'flak' ? 1.1 : e.kind === 'missile' ? 0.6 : 0.1, now, 30)
            else if (e.is === 'hit') this.#hit(e.x / 1000, e.y / 1000, e.flies ? 1.1 : 0.5, now)
            else if (e.is === 'blow') {
                const f = b.fighters[e.n]!
                if (strikers.has(f.troop)) continue
                const x = f.x / 1000, y = f.y / 1000, dx = f.lookX / 1000 - x, dy = f.lookY / 1000 - y, part = Math.min(1, 0.75 / Math.max(0.01, Math.hypot(dx, dy)))
                this.#hit(x + dx * part, y + dy * part, 0.6, now)
            } else if (e.is === 'beaten') { const f = b.fighters[e.n]!; this.#add({ is: 'beaten' }, f.x / 1000, f.y / 1000, f.flies ? 1 : 0.2, now, 14) }
            else if (e.is === 'fell') { const p = b.pieces[e.n]!, half = Kind.size(p.kind) / 2; this.#add({ is: 'fall', kind: p.kind }, p.at.x + half, p.at.y + half, 0, now, p.kind === 'wall' ? 18 : Rules.second * 6) }
            else if (e.is === 'shot' && e.kind === 'gunpost') {
                const p = b.pieces[e.n]!, f = p.aims === undefined ? undefined : b.fighters[p.aims]
                if (!f) continue
                const x = p.at.x + 1, y = p.at.y + 1, dx = f.x / 1000 - x, dy = f.y / 1000 - y, far = Math.max(0.01, Math.hypot(dx, dy))
                this.#add({ is: 'muzzle' }, x + dx / far * 0.8, y + dy / far * 0.8, 1.05, now, 7, x + dx / far * 1.8, y + dy / far * 1.8, 1.05)
            } else if (e.is === 'shot' && e.kind === 'shock' && !hasJumped) {
                hasJumped = true
                const high = (x: number, y: number): number => b.fighters.some(f => f.flies && f.x === x && f.y === y) ? 1.1 : 0.45
                let order = 0
                for (const s of b.shots) if (s.kind === 'spark' && s.start === b.step) {
                    const isFirst = b.pieces.some(p => p.kind === 'shock' && (p.at.x + 1) * 1000 === s.fromX && (p.at.y + 1) * 1000 === s.fromY)
                    order = isFirst ? 0 : order + 2
                    this.#add({ is: 'bolt' }, s.fromX / 1000, s.fromY / 1000, isFirst ? 2.3 : high(s.fromX, s.fromY), now + order, 7, s.toX / 1000, s.toY / 1000, high(s.toX, s.toY))
                }
            } else if (e.is === 'shot' && e.kind === 'bramble' && !isCalm) { const p = b.pieces[e.n]!; this.#add({ is: 'thorns', reach: Kind.reach(p.kind) ?? 1 }, p.at.x + 1, p.at.y + 1, 0, now, 9) }
        }
    }

    readonly #lay: Lay = (name, x, y, z, size, wide, turn, alpha, tint) => {
        if (alpha <= 0.01 || this.#used >= Blasts.most) return
        const p = this.#pictures.get(name)
        if (!p) return
        let n = this.#nodes[this.#used]
        if (!n) { n = this.#layer.addChild(new Doll()); this.#nodes.push(n) }
        this.#used++
        n.wear(p); n.stretch(size * wide, size)
        n.visible = true; n.position.set(x, y); n.zIndex = z; n.rotation = turn; n.alpha = alpha; n.tint = tint
    }
    #one(e: Effect, now: number, isCalm: boolean): void {
        const s = this.#seen, a = this.turn.point(e.x, e.y), b = this.turn.point(e.toX, e.toY)
        s.what = e.what; s.x = a[0]; s.y = a[1]; s.z = e.z; s.toX = b[0]; s.toY = b[1]; s.toZ = e.toZ; s.born = e.born; s.lasts = e.lasts; s.flashes = e.flashes
        bits(s, now - e.born, isCalm, this.#lay)
    }
    /** Everything at a moment of the battle. The great ones come first when there are too many. */
    draw(b: Battle, part: number, isCalm: boolean): void {
        if (b.isOver) { this.clear(); return }
        const now = b.step + part, all = this.effects
        let kept = 0
        for (const e of all) if (now - e.born < e.lasts) all[kept++] = e
        all.length = kept; this.#used = 0
        for (let n = kept - 1; n >= 0; n--) if (all[n]!.what.is !== 'hit') this.#one(all[n]!, now, isCalm)
        for (let n = kept - 1; n >= 0; n--) if (all[n]!.what.is === 'hit') this.#one(all[n]!, now, isCalm)
        for (let n = this.#used; n < this.#nodes.length; n++) this.#nodes[n]!.visible = false
    }
}
