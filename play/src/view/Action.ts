// The battle of `Field.swift`: troops, bars, shots, rays and circles between two steps. Houses and walls belong to the field, which is told when one falls.
import { Container, Graphics, type Sprite } from 'pixi.js'
import { Spot, type SpotKey } from '../core/Base.ts'
import type { Battle, Event, ShotKind } from '../core/Battle.ts'
import { Help, Kind, Troop } from '../core/Rules.ts'
import { strikeFrame, type Pose } from './Art.ts'
import { Blasts } from './Blasts.ts'
import type { Crowd } from './Crowd.ts'
import { Doll, bar, pieceId, type Pictures, type Stage } from './Stage.ts'
import { Iso } from './View.ts'

const poses: readonly Pose[] = ['stand', 'step', 'strike'], shotKinds: readonly ShotKind[] = ['arrow', 'boulder', 'lance', 'stone', 'storm', 'bullet', 'rocket', 'spark', 'shell', 'flak', 'missile', 'bomb', 'mine']
const shotName = (k: ShotKind): string => k === 'flak' || k === 'bomb' || k === 'mine' ? 'shot.shell' : k === 'missile' ? 'shot.rocket' : `shot.${k}`
const shotNames = Object.fromEntries(shotKinds.map(k => [k, shotName(k)])) as Record<ShotKind, string>
const arcs: Partial<Record<ShotKind, number>> = { boulder: 110, bomb: 150, stone: 26, arrow: 14 }
/** How high a defence lets it go. */
const mouths: Partial<Record<ShotKind, number>> = { arrow: 1.8, boulder: 2, lance: 1.5, bomb: 1.5, flak: 1.3, missile: 1.3, ray: 1 }
const helpTones: Record<Help, number> = { balm: 0x8CF273, ward: 0x73BFFF, roots: 0xCC9959 }

interface Seen { node: Doll; back: Container; bar: Sprite; pose: number; isGone: boolean; isAway: boolean; walked: number; x: number; y: number; isSeen: boolean }
interface Health { back: Container; bar: Sprite; width: number }

export class Action {
    readonly blasts: Blasts
    isCalm: () => boolean
    readonly #stage: Stage
    readonly #pictures: Pictures
    readonly #crowd: Crowd | null
    #battle: Battle | null = null
    #isFoe = false
    #turn = -1
    #health: number[] = []
    #bars: (Health | null)[] = []
    #rubble = new Map<number, Doll>()
    #walls = new Set<SpotKey>()
    #fighters: Seen[] = []
    #shots: { node: Doll; ray: Container | null }[] = []
    #rays = new Map<number, Sprite>()
    #circles: { node: Graphics; of: object | null }[] = []
    constructor(stage: Stage, pictures: Pictures, isCalm: () => boolean, crowd: Crowd | null = null) { this.#stage = stage; this.#pictures = pictures; this.isCalm = isCalm; this.#crowd = crowd; this.blasts = new Blasts(stage.action, pictures) }
    get isFighting(): boolean { return this.#battle !== null }

    /** Everything this battle may show, for `Art.hold` and to open it ahead. */
    names(b: Battle, isFoe: boolean): string[] {
        const art = this.#stage.art, all = [...Blasts.names, ...new Set(Object.values(shotNames)), 'rubble1', 'rubble2', 'rubble3', 'rubble4']
        for (const t of Troop.allCases) {
            if (b.setup.army.get(t) === 0 && b.left.get(t) === 0 && !b.fighters.some(f => f.troop === t)) continue
            for (const isAway of [false, true]) for (const [pose, count] of [['stand', 1], ['step', 8], ['strike', 5]] as const) for (let n = 0; n < count; n++) { const name = art.troop(t, pose, n, isAway, isFoe); if (name) all.push(name) }
        }
        return all.filter(n => art.has(n))
    }
    /** `isFoe`: the attackers are raiders, not the player's. The field already shows the battle's village. Also after a replay went back. */
    begin(b: Battle, isFoe: boolean): void {
        this.#strip()
        this.#battle = b; this.#isFoe = isFoe; this.#turn = -1
        this.#health = b.pieces.map(() => -1); this.#bars = b.pieces.map(() => null)
        for (const p of b.pieces) if (p.kind === 'wall' && p.isUp) this.#walls.add(Spot.key(p.at))
        this.#pictures.dress(this.#stage.look.land, !this.#stage.look.isLight)
        this.#pictures.ahead(this.names(b, isFoe))
        this.#crowd?.hide(true)
    }
    end(isAlive = true): void {
        for (const [n, p] of (this.#battle?.pieces ?? []).entries()) if (!p.isUp) this.#stage.setPiece(this.#id(n), { alpha: 1 })
        this.#strip(); this.#battle = null
        this.#crowd?.hide(!isAlive)
    }
    #strip(): void {
        this.blasts.clear()
        for (const b of this.#bars) b?.back.destroy({ children: true })
        for (const f of this.#fighters) if (!f.isGone) { f.node.destroy({ children: true }); f.back.destroy({ children: true }) }
        for (const s of this.#shots) { s.node.destroy({ children: true }); s.ray?.destroy({ children: true }) }
        for (const n of [...this.#rubble.values(), ...this.#rays.values()]) n.destroy({ children: true })
        for (const c of this.#circles) c.node.destroy()
        this.#bars = []; this.#fighters = []; this.#shots = []; this.#circles = []; this.#rubble.clear(); this.#rays.clear(); this.#walls.clear()
    }
    #id(n: number): string { const p = this.#battle!.pieces[n]!; return p.id === undefined ? pieceId.wall(p.at) : pieceId.building(p.id) }
    /** How a house or wall stands now. */
    #setPiece(n: number): void {
        const p = this.#battle!.pieces[n]!, { art, look } = this.#stage, size = Kind.size(p.kind)
        // The other clan's mines are not to be seen, and one that went off is gone
        if (p.kind === 'mine' && (!p.isUp || look.isFoe) || p.kind === 'wall' && !p.isUp) { this.#stage.hidePiece(this.#id(n)); return }
        if (p.isUp) {
            let mask = 0
            if (p.kind === 'wall') for (const [i, [x, y]] of [[-1, 0], [1, 0], [0, -1], [0, 1]].entries()) if (this.#walls.has(Spot.keyAt(p.at.x + x!, p.at.y + y!))) mask |= 1 << i
            const name = p.kind === 'wall' ? art.wall(p.level, look.turn.four(mask), p.isLive) : art.building(p.kind, p.level, look.isFoe)
            this.#stage.setPiece(this.#id(n), name ? { alpha: 1, name } : { alpha: 1 })
            return
        }
        let node = this.#rubble.get(n)
        if (!node) {
            const made = this.#pictures.get(`rubble${size}`)
            // The house stands until there is a picture of what is left of it
            if (!made) return
            node = this.#stage.action.addChild(new Doll()); node.wear(made); node.visible = true; node.zIndex = -820
            this.#rubble.set(n, node)
            this.#stage.hidePiece(this.#id(n))
        }
        const [x, y] = look.turn.corner(p.at.x, p.at.y, size)
        node.position.copyFrom(Iso.point(x, y))
    }
    happen(events: readonly Event[], b: Battle): void {
        if (!this.#battle) return
        this.#battle = b
        this.blasts.happen(events, b, this.isCalm())
        for (const e of events) {
            if (e.is !== 'fell') continue
            const p = b.pieces[e.n]!
            this.#bars[e.n]?.back.destroy({ children: true }); this.#bars[e.n] = null
            this.#rays.get(e.n)?.destroy(); this.#rays.delete(e.n)
            if (p.kind === 'wall') this.#walls.delete(Spot.key(p.at))
            this.#setPiece(e.n)
            if (p.kind === 'wall') for (const [m, o] of b.pieces.entries()) if (o.kind === 'wall' && o.isUp && Math.abs(o.at.x - p.at.x) + Math.abs(o.at.y - p.at.y) === 1) this.#setPiece(m)
        }
    }
    /** From another side everybody is looked at anew, as the Mac does, which makes them anew. */
    #face(): void { for (const f of this.#fighters) { f.isAway = false; f.walked = 0; f.isSeen = false; if (!f.isGone) f.node.stretch(1, 1) } }
    /** Where a fighter is drawn. Many stand on the same spot in the rules; drawn a little apart, each can be seen. */
    #standing(n: number, x: number, y: number, flies: boolean): { x: number; y: number; z: number } {
        const seen = this.#stage.look.turn.point(x, y), around = n * 2.4, wide = 5 + n % 5 * 3.5, aside = Math.sin(around) * wide
        return { x: (seen[0] - seen[1]) * Iso.half + Math.cos(around) * wide, y: (seen[0] + seen[1]) * Iso.quarter - (flies ? 0.7 * Iso.half : 0) - aside / 2, z: (flies ? 4000 : 5) + (seen[0] + seen[1]) * 10 - aside / 32 * 10 }
    }
    #placeBar(n: number): void {
        const p = this.#battle!.pieces[n]!, half = Kind.size(p.kind) / 2
        this.#bars[n]?.back.position.copyFrom(this.#stage.look.turn.screen(p.at.x + half, p.at.y + half, p.kind === 'wall' ? 0.9 : p.kind === 'keep' ? 4 : 2.3))
    }
    #plank(width: number, height: number, back: number, high: number, tint: number, z: number): Health {
        const all = new Container(), front = bar(tint, width, high, 1, 0)
        front.x = -width / 2; all.zIndex = z
        all.addChild(bar(0x0D0D0D, width + back, height, 0.85), front)
        return { back: this.#stage.action.addChild(all), bar: front, width }
    }
    /** Everything at its place between two steps. `before`: where the fighters stood one step ago (`Fight.before`). */
    draw(b: Battle, before: readonly number[], part: number): void {
        if (!this.#battle) return
        this.#battle = b
        const { look, art, action } = this.#stage, turn = look.turn, isStill = this.isCalm()
        // A turn or another light in the middle of a battle
        if (this.#pictures.dress(look.land, !look.isLight)) { this.#pictures.ahead(this.names(b, this.#isFoe)); for (const f of this.#fighters) f.pose = -1; for (const r of this.#rubble.values()) r.destroy({ children: true }); this.#rubble.clear(); this.#turn = -1 }
        if (this.#turn !== turn.n) { this.#turn = turn.n; this.blasts.turn = turn; for (let n = 0; n < b.pieces.length; n++) { this.#setPiece(n); this.#placeBar(n) }; for (const c of this.#circles) c.of = null; this.#face() }
        for (let n = 0; n < b.pieces.length; n++) {
            const p = b.pieces[n]!
            if (!p.isUp && p.kind !== 'wall' && p.kind !== 'mine' && !this.#rubble.has(n)) this.#setPiece(n)
            if (p.health === this.#health[n]) continue
            this.#health[n] = p.health
            if (!p.isUp || p.health >= p.most) continue
            if (!this.#bars[n]) { this.#bars[n] = this.#plank(p.kind === 'wall' ? 24 : 20 + Kind.size(p.kind) * 14, 7, 3, 4, 0xFFC74D, 5500); this.#placeBar(n) }
            const h = this.#bars[n]!
            h.bar.width = h.width * Math.max(0.02, p.health / p.most)
        }
        for (let n = 0; n < b.fighters.length; n++) {
            const f = b.fighters[n]!
            let d = this.#fighters[n]
            if (!d) { const h = this.#plank(22, 5, 2, 3, 0x80F299, 5400); h.back.visible = false; d = { node: action.addChild(new Doll()), back: h.back, bar: h.bar, pose: -1, isGone: false, isAway: false, walked: 0, x: 0, y: 0, isSeen: false }; this.#fighters.push(d) }
            if (!f.isUp) { if (!d.isGone) { d.isGone = true; d.node.destroy({ children: true }); d.back.destroy({ children: true }) }; continue }
            const nowX = f.x / 1000, nowY = f.y / 1000, has = n * 2 < before.length, oldX = has ? before[n * 2]! : nowX, oldY = has ? before[n * 2 + 1]! : nowY, x = oldX + (nowX - oldX) * part, y = oldY + (nowY - oldY) * part
            const at = this.#standing(n, x, y, f.flies)
            const way = turn.direction(f.lookX - f.x, f.lookY - f.y), right = way[0] - way[1], down = way[0] + way[1]
            if (Math.abs(down) > 60) d.isAway = down < 0
            if (d.isSeen) d.walked += Math.hypot(x - d.x, y - d.y)
            d.x = x; d.y = y; d.isSeen = true
            const since = b.step - f.struck, blow = strikeFrame(since, Troop.beat(f.troop)), pose = isStill ? 0 : since < 6 ? 2 : f.isMoving ? 1 : blow !== null ? 2 : 0
            // Two steps of the feet for 0.72 squares, so that they do not slide
            const frame = pose === 0 ? 0 : pose === 2 ? blow ?? 2 : (Math.trunc(d.walked / 0.72 * 8) + n) % 8, key = (pose * 8 + frame) * 2 + (d.isAway ? 1 : 0)
            if (d.pose !== key) { const name = art.troop(f.troop, poses[pose]!, frame, d.isAway, this.#isFoe), p = name && this.#pictures.get(name); if (p) { d.node.wear(p); d.node.visible = true; d.pose = key } }
            d.node.position.set(at.x, at.y)
            d.node.zIndex = at.z
            if (Math.abs(right) > 60) d.node.stretch(right < 0 ? -1 : 1, 1)
            d.back.visible = f.health !== f.most && d.node.visible
            if (d.back.visible) { d.back.position.set(at.x, at.y - (f.troop === 'bull' ? 72 : 52)); d.bar.width = 22 * Math.max(0.02, f.health / f.most) }
        }
        this.blasts.draw(b, part, isStill)
        this.#fly(b, part)
        this.#shine(b)
        this.#help(b)
    }
    /** What flies through the air. */
    #fly(b: Battle, part: number): void {
        const turn = this.#stage.look.turn
        for (let n = 0; n < b.shots.length; n++) {
            let s = this.#shots[n]
            if (!s) { s = { node: this.#stage.action.addChild(new Doll()), ray: null }; s.node.zIndex = 5300; this.#shots.push(s) }
            const h = b.shots[n]!, t = Math.min(1, Math.max(0, (b.step - h.start + part) / Math.max(1, h.end - h.start)))
            const from = turn.screen(h.fromX / 1000, h.fromY / 1000, h.isAttack ? 0.7 : mouths[h.kind] ?? 0.7), target = (h.kind === 'flak' || h.kind === 'missile') && !h.isAttack && h.target >= 0 ? this.#fighters[h.target] : undefined
            // What is made for flyers meets them where they are seen, or were seen last
            const to = target ? target.isGone ? this.#standing(h.target, target.x, target.y, b.fighters[h.target]!.flies) : target.node.position : turn.screen(h.toX / 1000, h.toY / 1000, h.kind === 'lance' || h.kind === 'stone' || h.kind === 'storm' ? 0.9 : 0.3), dx = to.x - from.x, dy = to.y - from.y
            if (s.ray) s.ray.visible = h.kind === 'ray'
            if (h.kind === 'ray') {
                // All of it at once, and gone in a moment
                if (!s.ray) { s.ray = new Container(); s.ray.zIndex = 5250; s.ray.addChild(bar(0xBF59FF, 1, 7), bar(0xFFEBFF, 1, 3)); this.#stage.action.addChild(s.ray) }
                s.node.visible = false
                s.ray.position.set(from.x + dx / 2, from.y + dy / 2); s.ray.rotation = Math.atan2(dy, dx); s.ray.scale.set(Math.hypot(dx, dy), 1 - t * 0.6); s.ray.alpha = 1 - t * 0.5
                continue
            }
            const p = this.#pictures.get(shotNames[h.kind]), high = arcs[h.kind] ?? 0, tumbles = h.kind === 'boulder' || h.kind === 'stone'
            s.node.visible = p !== null
            if (!p) continue
            s.node.wear(p)
            s.node.position.set(from.x + dx * t, from.y + dy * t - Math.sin(t * Math.PI) * high)
            s.node.rotation = tumbles ? -t * 7 : Math.atan2(dy - Math.cos(t * Math.PI) * high * Math.PI, dx)
            // Its lit side stays above, also on the way to the left
            s.node.stretch(1, !tumbles && dx < 0 ? -1 : 1)
        }
        for (let n = b.shots.length; n < this.#shots.length; n++) { const s = this.#shots[n]!; s.node.visible = false; if (s.ray) s.ray.visible = false }
    }
    /** The rays of the Sun Glasses. */
    #shine(b: Battle): void {
        for (let n = 0; n < b.pieces.length; n++) {
            const p = b.pieces[n]!
            if (p.kind !== 'sunglass') continue
            let r = this.#rays.get(n)
            const f = p.isUp && p.aims !== undefined && b.fighters[p.aims]?.isUp ? this.#fighters[p.aims] : undefined
            if (!f) { if (r) r.visible = false; continue }
            if (!r) { r = this.#stage.action.addChild(bar(0xFFE680, 1, 1, 1, 0)); r.zIndex = 5250; this.#rays.set(n, r) }
            const a = this.#stage.look.turn.screen(p.at.x + 1, p.at.y + 1, 1.86), dx = f.node.x - a.x, dy = f.node.y - 14 - a.y
            r.visible = true; r.position.copyFrom(a); r.rotation = Math.atan2(dy, dx); r.setSize(Math.hypot(dx, dy), 1.5 + p.glow * 6); r.alpha = 0.55 + p.glow * 0.4
        }
    }
    /** Helps on the ground. */
    #help(b: Battle): void {
        while (this.#circles.length > b.circles.length) this.#circles.pop()!.node.destroy()
        for (let n = 0; n < b.circles.length; n++) {
            const c = b.circles[n]!
            let d = this.#circles[n]
            if (!d) { d = { node: this.#stage.action.addChild(new Graphics()), of: null }; d.node.zIndex = -815; this.#circles.push(d) }
            if (d.of === c) continue
            d.of = c
            const g = d.node.clear(), a = Iso.round(Help.radius(c.help)), color = helpTones[c.help], dashes = Math.round(a / 8)
            d.node.position.copyFrom(this.#stage.look.turn.screen(c.x / 1000, c.y / 1000))
            g.ellipse(0, 0, a, a / 2).fill({ color, alpha: 0.22 })
            if (c.help !== 'ward') { g.ellipse(0, 0, a, a / 2).stroke({ color, width: 3 }); continue }
            for (let k = 0; k < dashes; k++) for (let m = 0; m < 4; m++) { const u = (k + m / 5) / dashes * 2 * Math.PI, x = Math.cos(u) * a, y = Math.sin(u) * a / 2; if (m === 0) g.moveTo(x, y); else g.lineTo(x, y) }
            g.stroke({ color, width: 3 })
        }
    }
}
