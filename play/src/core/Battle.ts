import { Base, Building, Grid, Spot, type BaseJSON } from "./Base.ts"
import { Army, Help, Kind, Rules, Troop, div, type ArmyJSON, type KindArms, type TroopArms } from "./Rules.ts"
import { Ground } from "./Traits.ts"

/** What there is to win. */
export type Purse = { stone: number, honey: number }
export const purse = (stone = 0, honey = 0): Purse => ({ stone, honey })

export type SetupJSON = { base: BaseJSON, army: ArmyJSON, ranks: number[], helpLevel: number, loot: Purse, might: number }
/** All that decides a battle, apart from the orders. */
export class Setup {
    base: Base
    army: Army
    /** Of each kind of troop, and of the Herb Hut. */
    ranks: number[]
    helpLevel: number
    loot: Purse
    /** Strength of the attackers, in hundredths. */
    might: number
    constructor(base: Base, army: Army, ranks: number[], helpLevel: number, loot: Purse = purse(), might = 100) { this.base = base; this.army = army; this.ranks = ranks; this.helpLevel = helpLevel; this.loot = loot; this.might = might }
    copy(): Setup { return new Setup(this.base.copy(), this.army.copy(), [...this.ranks], this.helpLevel, { ...this.loot }, this.might) }
    static from(j: SetupJSON): Setup { return new Setup(Base.from(j.base), Army.from(j.army), Troop.filled(j.ranks, 1), j.helpLevel, purse(j.loot.stone, j.loot.honey), j.might) }
    toJSON(): SetupJSON { return { base: this.base.toJSON(), army: this.army.toJSON(), ranks: Troop.written(this.ranks, 1), helpLevel: this.helpLevel, loot: { ...this.loot }, might: this.might } }
    get isSound(): boolean {
        const is = (n: number, low: number, high: number) => Number.isInteger(n) && n >= low && n <= high
        return this.base.isSound && this.army.isSound && this.army.count <= 400 && this.ranks.length === Troop.allCases.length && this.ranks.every(r => is(r, 1, Rules.top)) && is(this.helpLevel, 1, Rules.top)
            && is(this.loot.stone, 0, 1_000_000) && is(this.loot.honey, 0, 1_000_000) && is(this.might, 10, 1000)
    }
}

export type What = { is: "land", troop: Troop } | { is: "help", help: Help } | { is: "home" }
/** Something the attacker does, before the step after this one. Places are in thousandths of a square. */
export type Order = { step: number, what: What, x: number, y: number }
export type OrderJSON = { step: number, what: { land?: { _0: Troop }, help?: { _0: Help }, home?: object }, x: number, y: number }
export const Order = {
    from(j: OrderJSON): Order {
        const w = j.what, what: What | undefined = w.land && Troop.allCases.includes(w.land._0) ? { is: "land", troop: w.land._0 } : w.help && Help.allCases.includes(w.help._0) ? { is: "help", help: w.help._0 } : w.home ? { is: "home" } : undefined
        if (!what) throw new Error("No such order")
        return { step: j.step, what, x: j.x, y: j.y }
    },
    json: (o: Order): OrderJSON => ({ step: o.step, what: o.what.is === "land" ? { land: { _0: o.what.troop } } : o.what.is === "help" ? { help: { _0: o.what.help } } : { home: {} }, x: o.x, y: o.y }),
}

export class Outcome {
    /** Each star for itself. */
    keep = false
    defences = false
    all = false
    /** Buildings that fell, in hundredths. */
    share = 0
    loot: Purse = purse()
    steps = 0
    copy(): Outcome { return Object.assign(new Outcome(), this, { loot: { ...this.loot } }) }
    get stars(): number { return (this.keep ? 1 : 0) + (this.defences ? 1 : 0) + (this.all ? 1 : 0) }
    get isWin(): boolean { return this.stars > 0 }
}

export class Piece {
    /** The number of the building; walls have none. */
    readonly id: number | undefined
    readonly kind: Kind
    readonly level: number
    readonly at: Spot
    readonly most: number
    /** A wall that is an electric fence. */
    readonly isLive: boolean
    readonly midX: number
    readonly midY: number
    readonly size: number
    health: number
    wait = 0
    target = -1
    heat = 0
    /** The fighter it aims at. */
    aims: number | undefined = undefined
    constructor(id: number | undefined, kind: Kind, level: number, at: Spot, most: number, isLive = false) {
        this.id = id; this.kind = kind; this.level = level; this.at = at; this.most = most; this.health = most; this.isLive = isLive
        this.size = Kind.size(kind); this.midX = (at.x * 2 + this.size) * 500; this.midY = (at.y * 2 + this.size) * 500
    }
    copy(): Piece { return Object.assign(new Piece(this.id, this.kind, this.level, this.at, this.most, this.isLive), this) }
    get isUp(): boolean { return this.health > 0 }
    /** For the Sunglass: 0 cold, 1 as hot as it gets. */
    get glow(): number { return this.heat / 80 }
}
export class Fighter {
    readonly troop: Troop
    readonly rank: number
    readonly most: number
    readonly flies: boolean
    readonly heals: boolean
    readonly arms: TroopArms
    x: number
    y: number
    health: number
    /** Where it goes or strikes, for drawing. */
    lookX = 16_000
    lookY = 16_000
    isMoving = false
    /** The step of its last blow. */
    struck = -100
    target = -1
    friend = -1
    wait = 6
    /** The square it walks to, and the exact place in it. */
    isBound = false
    goalX = 0
    goalY = 0
    readonly offX: number
    readonly offY: number
    slowed = 0
    constructor(troop: Troop, rank: number, most: number, x: number, y: number, offX: number, offY: number) {
        this.troop = troop; this.rank = rank; this.most = most; this.health = most; this.x = x; this.y = y; this.offX = offX; this.offY = offY
        this.flies = Troop.flies(troop); this.heals = Troop.heals(troop); this.arms = Troop.arms(troop)
    }
    copy(): Fighter { return Object.assign(new Fighter(this.troop, this.rank, this.most, this.x, this.y, this.offX, this.offY), this) }
    get isUp(): boolean { return this.health > 0 }
}
export type ShotKind = "arrow" | "boulder" | "lance" | "stone" | "storm" | "bullet" | "rocket" | "spark" | "shell" | "flak" | "missile" | "bomb" | "ray" | "mine"
export type Shot = {
    readonly kind: ShotKind, readonly fromX: number, readonly fromY: number, readonly start: number, readonly end: number
    toX: number, toY: number
    /** A fighter when a building shot, a piece when a troop did. -1: only a place. */
    target: number
    readonly harm: number, readonly splash: number, readonly isAttack: boolean
}
export type Circle = { readonly help: Help, readonly x: number, readonly y: number, readonly start: number, readonly end: number, readonly level: number }
/** For sounds and flying pieces. Forgotten at the next step, and never asked by the battle itself. A burst without a kind is the Ram Crew. */
export type Event = { is: "landed" | "fell" | "beaten" | "blow" | "heal", n: number } | { is: "shot", kind: Kind, n: number } | { is: "burst", kind: ShotKind | undefined, x: number, y: number }
    | { is: "hit", kind: ShotKind, x: number, y: number, flies: boolean } | { is: "help", help: Help, x: number, y: number }
/** Why an order was not done. */
export type Refusal = "over" | "none" | "place"

const square = (x: number, y: number): number => x * x + y * y
const root = (n: number): number => Math.trunc(Math.sqrt(n))
const shotOf: Partial<Record<Kind, ShotKind>> = { nest: "arrow", kite: "lance", gunpost: "bullet", rockets: "rocket", shock: "spark", flak: "flak", missiles: "missile", mortar: "bomb" }
const attackOf: Partial<Record<Troop, ShotKind>> = { storm: "storm", tank: "shell", slinger: "stone", jet: "missile" }
const radarAura = Kind.aura("radar")!
const anything = () => true, shootsUp = (k: Kind) => Kind.arms(k)?.air === true

/** A battle in fixed steps. The same setup and orders always give the same battle, here and on the Mac. Changes in place: whoever needs it as it was makes a `copy()`. */
export class Battle {
    readonly setup: Setup
    pieces: Piece[]
    fighters: Fighter[] = []
    shots: Shot[] = []
    circles: Circle[] = []
    step = 0
    left: Army
    orders: Order[] = []
    isOver = false
    outcome = new Outcome()
    /** One list, emptied at each step. */
    events: Event[] = []
    readonly landing: Uint8Array
    readonly grid: Grid
    /** Which piece stands on a square, or -1. */
    private solid: Int16Array
    private ways = new Map<number, Int16Array>()
    /** Mines come last among the pieces, and count for nothing. `buildingCount` is without them. */
    private readonly defenders: number[]
    private readonly buildingCount: number
    private readonly radars: number[]
    private readonly lights: number[]
    private readonly mines: number[]
    private readonly isWall: Uint8Array
    /** Squares with water to wade through. Nothing when there is none. */
    private readonly wet: Uint8Array | undefined
    private readonly lootShare: Partial<Record<Kind, number>> = {}

    constructor(given: Setup) {
        const setup = given.copy(), base = setup.base
        this.setup = setup
        this.left = setup.army.copy()
        // Always in the same order, whatever order the walls come in
        const piece = (b: Building) => new Piece(b.id, b.kind, b.level, b.at, Kind.health(b.kind, b.level))
        const sorted = [...base.buildings].sort((a, b) => a.id - b.id), wall = Kind.health("wall", base.wallLevel)
        this.pieces = sorted.filter(b => b.kind !== "mine").map(piece)
        this.buildingCount = this.pieces.length
        for (const s of Spot.sorted(base.walls)) this.pieces.push(new Piece(undefined, "wall", base.wallLevel, s, wall, base.live.has(Spot.key(s))))
        for (const b of sorted) if (b.kind === "mine") this.pieces.push(piece(b))
        this.grid = base.grid
        const all = this.grid.side * this.grid.side, every = (is: (k: Kind) => boolean) => this.pieces.flatMap((p, n) => is(p.kind) ? [n] : [])
        this.solid = new Int16Array(all).fill(-1)
        this.pieces.forEach((p, n) => { if (p.kind !== "mine") for (const s of Building.spots(p.kind, p.at)) if (this.grid.contains(s)) this.solid[this.grid.index(s)] = n })
        this.isWall = Uint8Array.from(this.pieces, p => p.kind === "wall" ? 1 : 0)
        this.landing = base.landing
        this.defenders = every(Kind.isDefence)
        this.radars = every(k => k === "radar"); this.lights = every(k => k === "searchlight"); this.mines = every(k => k === "mine")
        let wet: Uint8Array | undefined
        for (const [k, what] of base.ground) if (Ground.isWet(what)) { wet ??= new Uint8Array(all); wet[this.grid.index(Spot.of(k))] = 1 }
        this.wet = wet
        for (const k of ["keep", "quarry", "hive", "stoneyard", "cellar"] as const) this.lootShare[k] = base.count(k)
    }
    /** As it stands now, without its events. Both go on by themselves. */
    copy(): Battle {
        const b = new Battle(this.setup)
        b.pieces = this.pieces.map(p => p.copy())
        b.fighters = this.fighters.map(f => f.copy())
        b.shots = this.shots.map(s => ({ ...s }))
        b.circles = [...this.circles]
        b.step = this.step; b.left = this.left.copy(); b.orders = [...this.orders]; b.isOver = this.isOver; b.outcome = this.outcome.copy()
        b.solid = this.solid.slice()
        b.ways = new Map(this.ways)
        return b
    }

    get secondsLeft(): number { return (Rules.longest - this.step) / Rules.second }

    // MARK: Orders

    canLand(x: number, y: number): boolean { return this.grid.containsPlace(x, y) && this.landing[this.grid.indexOfPlace(x, y)] === 1 }
    /** Undefined when it was done, otherwise why not. */
    give(what: What, x = 0, y = 0): Refusal | undefined {
        if (this.isOver) return "over"
        if (what.is === "land") {
            const t = what.troop
            if (this.left.get(t) <= 0) return "none"
            if (!this.canLand(x, y)) return "place"
            this.left.add(t, -1)
            const rank = this.setup.ranks[Troop.number(t)], n = this.fighters.length
            // Everybody walks a little beside the others
            const f = new Fighter(t, rank, Math.max(1, div(Troop.health(t, rank) * this.setup.might, 100)), x, y, n * 211 % 520 - 260, n * 347 % 520 - 260)
            // So fast that it may be there at once
            if (t === "jet") f.wait = 0
            this.fighters.push(f)
            this.events.push({ is: "landed", n })
        } else if (what.is === "help") {
            const h = what.help, reach = Help.reach(h)
            if (this.left.get(h) <= 0) return "none"
            if (!this.grid.containsPlace(x, y)) return "place"
            this.left.add(h, -1)
            this.circles.push({ help: h, x, y, start: this.step, end: this.step + Help.lasts(h), level: this.setup.helpLevel })
            this.events.push({ is: "help", help: h, x, y })
            if (h === "roots") for (let n = 0; n < this.pieces.length; n++) { const p = this.pieces[n]; if (p.kind === "wall" && p.isUp && square(p.midX - x, p.midY - y) <= reach * reach) this.hurtPiece(n, Rules.grown(Help.rootsHarm, this.setup.helpLevel)) }
        } else this.finish()
        this.orders.push({ step: this.step, what, x, y })
        return undefined
    }

    // MARK: One step

    advance(): void {
        if (this.isOver) return
        this.events.length = 0
        this.step += 1
        this.land()
        if (this.circles.some(c => c.end <= this.step)) this.circles = this.circles.filter(c => c.end > this.step)
        for (const c of this.circles) if (c.help === "balm" && (this.step - c.start) % 10 === 0) {
            const r = Help.reach("balm")
            for (let n = 0; n < this.fighters.length; n++) { const f = this.fighters[n]; if (f.isUp && square(f.x - c.x, f.y - c.y) <= r * r) this.heal(n, Rules.grown(Help.balmHeals, c.level)) }
        }
        for (let n = 0; n < this.fighters.length; n++) if (this.fighters[n].isUp) this.act(n)
        for (const n of this.mines) if (this.pieces[n].isUp) this.lurk(n)
        for (const n of this.defenders) if (this.pieces[n].isUp) this.defend(n)
        this.look()
    }
    private look(): void {
        const canFight = this.fighters.some(f => f.isUp && !f.heals)
        if (this.outcome.all || this.step >= Rules.longest || (!canFight && !this.left.canFight && !this.shots.some(s => s.isAttack))) this.finish()
    }
    private finish(): void { this.isOver = true; this.outcome.steps = this.step }

    // MARK: Harm

    private hurtPiece(n: number, harm: number): void {
        const p = this.pieces[n], o = this.outcome
        // Nobody sees a mine, so nobody breaks one
        if (!p.isUp || p.kind === "mine") return
        p.health = Math.max(0, p.health - harm)
        if (p.isUp) return
        p.aims = undefined
        for (const s of Building.spots(p.kind, p.at)) this.solid[this.grid.index(s)] = -1
        this.ways.clear()
        this.events.push({ is: "fell", n })
        if (p.kind === "wall") return
        let fallen = 0
        for (let i = 0; i < this.buildingCount; i++) if (!this.pieces[i].isUp) fallen++
        o.share = div(fallen * 100, this.buildingCount)
        if (p.kind === "keep") o.keep = true
        if (fallen === this.buildingCount) o.all = true
        // Without any defence this star comes with the last building
        if (this.defenders.length > 0 ? !this.defenders.some(d => this.pieces[d].isUp) : o.all) o.defences = true
        o.loot = purse(this.loot(this.setup.loot.stone, "stoneyard", "quarry"), this.loot(this.setup.loot.honey, "cellar", "hive"))
    }
    /** Three tenths in the Keep, half in the stores, two tenths in the mines; what has no place lies in the Keep. */
    private loot(total: number, store: Kind, mine: Kind): number {
        const s = this.lootShare[store] ?? 0, m = this.lootShare[mine] ?? 0, inStore = s > 0 ? div(div(total, 2), s) : 0, inMine = m > 0 ? div(div(total, 5), m) : 0
        let sum = 0
        for (let i = 0; i < this.buildingCount; i++) { const p = this.pieces[i]; if (!p.isUp) sum += p.kind === "keep" ? total - inStore * s - inMine * m : p.kind === store ? inStore : p.kind === mine ? inMine : 0 }
        return sum
    }
    private hurtFighter(n: number, harm: number): void {
        const f = this.fighters[n]
        if (!f.isUp) return
        let h = harm
        // One light or many: a quarter more
        for (const l of this.lights) { const p = this.pieces[l]; if (p.isUp && square(f.x - p.midX, f.y - p.midY) <= square(this.reach(l), 0)) { h = div(h * 5, 4); break } }
        for (const c of this.circles) if (c.help === "ward") { const r = Help.reach("ward"); if (square(f.x - c.x, f.y - c.y) <= r * r) { h = Math.max(1, div(h, 3)); break } }
        f.health = Math.max(0, f.health - h)
        if (!f.isUp) this.events.push({ is: "beaten", n })
    }
    private heal(n: number, by: number): void {
        const f = this.fighters[n]
        if (!f.isUp || f.health >= f.most) return
        f.health = Math.min(f.most, f.health + by)
        this.events.push({ is: "heal", n })
    }
    /** The square of the distance from a place to the edge of a piece. */
    private far(x: number, y: number, n: number): number {
        const p = this.pieces[n], w = p.size * 1000, left = p.at.x * 1000, up = p.at.y * 1000
        const dx = x < left ? left - x : x > left + w ? x - left - w : 0, dy = y < up ? up - y : y > up + w ? y - up - w : 0
        return dx * dx + dy * dy
    }

    // MARK: Shots

    private land(): void {
        const shots = this.shots
        let kept = 0
        for (let n = 0; n < shots.length; n++) {
            const s = shots[n]
            if (s.end > this.step) { shots[kept++] = s; continue }
            if (s.isAttack) {
                this.events.push(s.splash > 0 ? { is: "burst", kind: s.kind, x: s.toX, y: s.toY } : { is: "hit", kind: s.kind, x: s.toX, y: s.toY, flies: false })
                if (s.splash > 0) this.strike(s.toX, s.toY, s.splash, s.harm, s.target)
                if (s.target >= 0) this.hurtPiece(s.target, s.harm)
            } else if (s.splash > 0) {
                // A boulder falls where the group was; a lance bursts at its target
                const isAir = s.target >= 0, x = isAir ? this.fighters[s.target].x : s.toX, y = isAir ? this.fighters[s.target].y : s.toY
                this.events.push({ is: "burst", kind: s.kind, x, y })
                for (let i = 0; i < this.fighters.length; i++) { const f = this.fighters[i]; if (f.isUp && (s.kind === "rocket" || f.flies === isAir) && square(f.x - x, f.y - y) <= s.splash * s.splash) this.hurtFighter(i, s.harm) }
            } else if (s.target >= 0) { const f = this.fighters[s.target]; this.events.push({ is: "hit", kind: s.kind, x: f.x, y: f.y, flies: f.flies }); this.hurtFighter(s.target, s.harm) }
        }
        shots.length = kept
        // Drawn towards where their target is now
        for (const s of shots) if (!s.isAttack && s.target >= 0) { s.toX = this.fighters[s.target].x; s.toY = this.fighters[s.target].y }
    }
    /** Half the harm for everything near, apart from the target itself. */
    private strike(x: number, y: number, reach: number, harm: number, but: number): void {
        for (let n = 0; n < this.pieces.length; n++) if (n !== but && this.pieces[n].isUp && this.far(x, y, n) <= reach * reach) this.hurtPiece(n, div(harm, 2))
    }

    // MARK: Defences

    /** How far it reaches now: a fifth farther while a Radar stands near. A second one adds nothing. */
    private reach(n: number): number {
        const p = this.pieces[n], r = Kind.arms(p.kind)?.reach ?? Kind.aura(p.kind) ?? 0
        for (const i of this.radars) { const q = this.pieces[i]; if (i !== n && q.isUp && square(q.midX - p.midX, q.midY - p.midY) <= radarAura * radarAura) return div(r * 6, 5) }
        return r
    }
    /** A mine goes off under the first walker, once, and hits all walkers near. */
    private lurk(n: number): void {
        const p = this.pieces[n], a = Kind.arms("mine")!, isNear = (f: Fighter, r: number) => f.isUp && !f.flies && square(f.x - p.midX, f.y - p.midY) <= r * r
        if (!this.fighters.some(f => isNear(f, a.reach))) return
        p.health = 0
        this.events.push({ is: "burst", kind: "mine", x: p.midX, y: p.midY })
        for (let i = 0; i < this.fighters.length; i++) { const f = this.fighters[i]; if (isNear(f, a.splash) && f.troop !== "engineer") this.hurtFighter(i, Rules.grown(a.harm, p.level)) }
    }
    /** The ray of the Laser Tower: from the tower through its target as far as it reaches. Everybody near the line is hit. */
    private burn(n: number, t: number, a: KindArms, harm: number): void {
        const p = this.pieces[n], x = p.midX, y = p.midY, far = this.reach(n), dx = this.fighters[t].x - x, dy = this.fighters[t].y - y, long = square(dx, dy), d = Math.max(1, root(long))
        this.events.push({ is: "shot", kind: "laser", n })
        // Only to be seen: it has done its harm already
        this.shots.push({ kind: "ray", fromX: x, fromY: y, start: this.step, end: this.step + 4, toX: x + div(dx * far, d), toY: y + div(dy * far, d), target: -1, harm: 0, splash: 0, isAttack: false })
        for (let i = 0; i < this.fighters.length; i++) {
            const f = this.fighters[i]
            if (!f.isUp) continue
            // Within its reach (9600 at most) `beside * beside` stays below 2^53; farther away it is not asked
            const fx = f.x - x, fy = f.y - y, away = square(fx, fy), beside = fx * dy - fy * dx
            if (i === t || (away <= far * far && (long === 0 ? away <= a.splash * a.splash : fx * dx + fy * dy >= 0 && beside * beside <= a.splash * a.splash * long))) this.hurtFighter(i, harm)
        }
    }

    private defend(n: number): void {
        const p = this.pieces[n], a = Kind.arms(p.kind)
        // Radar and Searchlight do not shoot
        if (!a) return
        const x = p.midX, y = p.midY, far = this.reach(n), most = far * far, least = a.blind * a.blind, fighters = this.fighters
        if (p.wait > 0) p.wait -= 1
        const reaches = (f: Fighter): boolean => {
            if (!f.isUp || !(f.flies ? a.air : a.ground)) return false
            const d = square(f.x - x, f.y - y)
            return d <= most && d >= least
        }
        if (p.kind === "bramble") {
            if (p.wait !== 0 || !fighters.some(reaches)) return
            p.wait = a.every
            this.events.push({ is: "shot", kind: "bramble", n })
            for (let i = 0; i < fighters.length; i++) if (reaches(fighters[i])) { this.hurtFighter(i, Rules.grown(a.harm, p.level)); fighters[i].slowed = this.step + a.every + 2 }
            return
        }
        // What is made against flyers lets go of a walker as soon as one of them comes
        const isFlyer = a.walkers < 100 && fighters.some(f => f.flies && reaches(f))
        if (p.target < 0 || !reaches(fighters[p.target]) || (isFlyer && !fighters[p.target].flies)) {
            let best = Infinity, found = -1
            for (let i = 0; i < fighters.length; i++) {
                const f = fighters[i]
                if (!reaches(f) || (isFlyer && !f.flies)) continue
                const d = square(f.x - x, f.y - y)
                if (d < best) { best = d; found = i }
            }
            p.target = found
            p.heat = 0
        }
        const t = p.target
        p.aims = t < 0 ? undefined : t
        if (t < 0) return
        if (p.kind === "sunglass" && p.heat < 80) p.heat += 1
        if (p.wait !== 0) return
        p.wait = a.every
        const harm = Rules.grown(a.harm, p.level)
        if (p.kind === "laser") this.burn(n, t, a, harm)
        else if (p.kind === "sunglass") this.hurtFighter(t, div(harm * (10 + div(p.heat * 7, 8)), 10))
        else {
            const f = fighters[t], isLess = a.walkers < 100 && !f.flies, kind = shotOf[p.kind] ?? "boulder"
            this.events.push({ is: "shot", kind: p.kind, n })
            // The rockets of a salvo come down one after another
            for (let k = 0; k < a.salvo; k++) this.shots.push({ kind, fromX: x, fromY: y, start: this.step, end: this.step + a.flight + k * 4, toX: f.x, toY: f.y, target: kind === "boulder" || kind === "rocket" || kind === "bomb" ? -1 : t, harm: isLess ? div(harm * a.walkers, 100) : harm, splash: isLess ? 0 : a.splash, isAttack: false })
            if (a.jumps > 0) this.jump(t, harm, a)
        }
    }
    /** A stroke goes on to the nearest one it has not hit, each time with six tenths of the harm. */
    private jump(first: number, whole: number, a: KindArms): void {
        const hit = [first]
        let harm = whole
        for (let k = 0; k < a.jumps; k++) {
            const last = this.fighters[hit[hit.length - 1]]
            let best = 2000 * 2000 + 1, found = -1
            for (let i = 0; i < this.fighters.length; i++) {
                const f = this.fighters[i]
                if (!f.isUp || hit.includes(i)) continue
                const d = square(f.x - last.x, f.y - last.y)
                if (d < best) { best = d; found = i }
            }
            if (found < 0) return
            harm = div(harm * 6, 10)
            hit.push(found)
            this.shots.push({ kind: "spark", fromX: last.x, fromY: last.y, start: this.step, end: this.step + a.flight, toX: this.fighters[found].x, toY: this.fighters[found].y, target: found, harm, splash: 0, isAttack: false })
        }
    }

    // MARK: Troops

    private nearest(f: Fighter, from: number, to: number, isWanted: (k: Kind) => boolean): number {
        let best = Infinity, found = -1
        for (let i = from; i < to; i++) if (this.pieces[i].isUp && isWanted(this.pieces[i].kind)) { const d = this.far(f.x, f.y, i); if (d < best) { best = d; found = i } }
        return found
    }
    private choose(f: Fighter): number {
        const end = this.buildingCount
        let t = -1
        switch (f.troop) {
            case "magpie": t = this.nearest(f, 0, end, Kind.isStore); break
            case "engineer": t = this.nearest(f, end, this.pieces.length - this.mines.length, anything); break
            case "jet": t = this.nearest(f, 0, end, shootsUp); if (t < 0) t = this.nearest(f, 0, end, Kind.isDefence); break
            case "bull": case "robot": case "copter": t = this.nearest(f, 0, end, Kind.isDefence); break
        }
        return t >= 0 ? t : this.nearest(f, 0, end, anything)
    }
    private act(n: number): void {
        const f = this.fighters[n]
        if (f.wait > 0) f.wait -= 1
        f.isMoving = false
        if (f.heals) { this.tend(n); return }
        if (f.target < 0 || !this.pieces[f.target].isUp) {
            f.target = this.choose(f)
            if (f.target < 0) return
        }
        const t = f.target, r = f.arms.reach
        if (f.troop === "jet") { this.pass(n, t, r); return }
        if (this.far(f.x, f.y, t) <= r * r) { this.attack(n, t); return }
        if (f.flies) { this.go(f, this.pieces[t].midX, this.pieces[t].midY); return }
        const block = this.walk(f, t)
        if (block >= 0) this.attack(n, block)
    }
    /** The Fighter Jet never stands: over its target, straight on, and back from there. */
    private pass(n: number, t: number, r: number): void {
        const f = this.fighters[n], p = this.pieces[t]
        if (!f.isBound && this.far(f.x, f.y, t) <= r * r) {
            const least = this.grid.low * 1000, most = (this.grid.low + this.grid.side) * 1000 - 1
            let dx = p.midX - f.x
            const dy = p.midY - f.y
            if (dx === 0 && dy === 0) dx = 1
            const d = Math.max(1, root(square(dx, dy)))
            this.attack(n, t)
            f.goalX = Math.min(Math.max(least, p.midX + div(dx * Rules.pass, d)), most)
            f.goalY = Math.min(Math.max(least, p.midY + div(dy * Rules.pass, d)), most)
            f.isBound = true
        }
        if (!f.isBound) this.go(f, p.midX, p.midY); else if (this.go(f, f.goalX, f.goalY)) f.isBound = false
    }
    private attack(n: number, t: number): void {
        const f = this.fighters[n], a = f.arms, p = this.pieces[t]
        // To the middle, so a fighter looks at what it strikes
        f.lookX = p.midX
        f.lookY = p.midY
        if (f.wait !== 0) return
        f.wait = a.every
        f.struck = this.step
        const harm = div(Rules.grown(a.harm, f.rank) * this.setup.might, 100)
        this.events.push({ is: "blow", n })
        // Whoever strikes an electric fence from close by gets a stroke back. The Ram Crew is gone with its blow, and an Engineer knows how
        if (p.isLive && !f.flies && a.flight === 0 && a.reach <= Rules.fenceReach && f.troop !== "ram" && f.troop !== "engineer") {
            this.events.push({ is: "hit", kind: "spark", x: f.x, y: f.y, flies: false })
            this.hurtFighter(n, Rules.grown(Rules.fenceHarm, p.level))
        }
        switch (f.troop) {
            case "ram": {
                // Everything for walls, a tenth for buildings
                f.health = 0
                this.events.push({ is: "burst", kind: undefined, x: f.x, y: f.y }, { is: "beaten", n })
                const x = Math.min(Math.max(f.x, p.at.x * 1000), (p.at.x + p.size) * 1000), y = Math.min(Math.max(f.y, p.at.y * 1000), (p.at.y + p.size) * 1000)
                for (let i = 0; i < this.pieces.length; i++) if (this.pieces[i].isUp && this.far(x, y, i) <= a.splash * a.splash) this.hurtPiece(i, this.isWall[i] ? harm : div(harm, 10))
                break
            }
            case "magpie": this.hurtPiece(t, Kind.isStore(p.kind) ? harm * 3 : harm); break
            case "engineer": this.hurtPiece(t, p.kind === "wall" ? harm * Rules.tools : harm); break
            case "owl": this.strike(f.x, f.y, a.splash, harm, t); this.hurtPiece(t, harm); break
            default:
                // The shots of a burst come one after another
                if (a.flight > 0) for (let k = 0; k < a.salvo; k++) this.shots.push({ kind: attackOf[f.troop] ?? "bullet", fromX: f.x, fromY: f.y, start: this.step, end: this.step + a.flight + k * 3, toX: p.midX, toY: p.midY, target: t, harm, splash: a.splash, isAttack: true })
                else this.hurtPiece(t, harm)
        }
    }
    /** Moves straight to a place. True on arrival. */
    private go(f: Fighter, x: number, y: number): boolean {
        let v = f.arms.pace
        if (this.wet && !f.flies && this.wet[this.grid.indexOfPlace(f.x, f.y)]) v = div(v * Rules.wading, 100)
        if (f.slowed > this.step) v = div(v * 3, 5)
        const dx = x - f.x, dy = y - f.y, d = root(dx * dx + dy * dy)
        f.lookX = x
        f.lookY = y
        f.isMoving = true
        if (d <= v) { f.x = x; f.y = y; return true }
        f.x += div(dx * v, d)
        f.y += div(dy * v, d)
        return false
    }
    /** One step on the way to a piece. Gives back what stands in the way, or -1. */
    private walk(f: Fighter, t: number): number {
        if (!f.isBound) {
            const isRam = f.troop === "ram", isToWalls = this.isWall[t] === 1, key = isToWalls ? -1 : isRam ? t + 100_000 : t
            let next = this.ways.get(key)
            if (!next) {
                // One way for all Engineers: to whatever wall is nearest on foot
                const to = isToWalls ? this.pieces.filter(p => p.kind === "wall" && p.isUp).map(p => p.at) : Building.spots(this.pieces[t].kind, this.pieces[t].at)
                next = way(to, this.grid, this.solid, this.wet, isToWalls ? -1 : t, isRam && !isToWalls ? 0 : Rules.wallCost, this.isWall)
                this.ways.set(key, next)
            }
            const to = next[this.grid.indexOfPlace(f.x, f.y)]
            if (to < 0) return -1
            const s = this.solid[to]
            if (s >= 0 && s !== t) return s
            f.goalX = (to % this.grid.side + this.grid.low) * 1000 + 500 + f.offX
            f.goalY = (div(to, this.grid.side) + this.grid.low) * 1000 + 500 + f.offY
            f.isBound = true
        }
        if (this.go(f, f.goalX, f.goalY)) f.isBound = false
        return -1
    }
    /** The Herbalist and the Ambulance: each stays near a friend and heals everybody around. */
    private tend(n: number): void {
        const me = this.fighters[n], a = me.arms, fighters = this.fighters
        if (me.friend < 0 || !fighters[me.friend].isUp) {
            let best = Infinity, found = -1
            for (let i = 0; i < fighters.length; i++) {
                const f = fighters[i]
                if (!f.isUp || f.heals || f.troop === "ram") continue
                const d = square(f.x - me.x, f.y - me.y)
                if (d < best) { best = d; found = i }
            }
            me.friend = found
            if (found < 0) return
        }
        const friend = fighters[me.friend]
        if (me.wait === 0) for (let i = 0; i < fighters.length; i++) {
            const f = fighters[i]
            if (i === n || !f.isUp || f.health >= f.most || square(f.x - me.x, f.y - me.y) > a.reach * a.reach) continue
            me.wait = a.every
            me.struck = this.step
            this.heal(i, div(Rules.grown(a.harm, me.rank) * this.setup.might, 100))
        }
        // On the friend's own way; where something blocks it, it waits until the others have opened it
        if (square(friend.x - me.x, friend.y - me.y) > 1600 * 1600 && friend.target >= 0 && this.pieces[friend.target].isUp && this.far(me.x, me.y, friend.target) > 1500 * 1500) this.walk(me, friend.target)
    }

    /** A fingerprint of everything that matters, the same as on the Mac. Two battles that agree here are the same. For tests: it is slow. */
    get print(): bigint {
        let h = 0xCBF2_9CE4_8422_2325n
        const add = (n: number) => { h = BigInt.asUintN(64, (h ^ BigInt.asUintN(64, BigInt(n))) * 0x100_0000_01B3n); h ^= h >> 29n }
        const o = this.outcome
        add(this.step); add(this.isOver ? 1 : 0); add(o.share); add(o.stars); add(o.loot.stone); add(o.loot.honey)
        for (const p of this.pieces) { add(p.health); add(p.target); add(p.wait); add(p.heat) }
        for (const f of this.fighters) { add(f.x); add(f.y); add(f.health); add(f.target); add(f.wait) }
        for (const s of this.shots) { add(s.end); add(s.target); add(s.toX) }
        for (const c of this.circles) { add(c.x); add(c.end) }
        // Only where there are some of the later troops, so that battles without them keep their fingerprint
        const old = Troop.number("copter")
        this.left.troops.slice(0, old).forEach(add)
        this.left.helps.forEach(add)
        if (this.setup.army.troops.slice(old).some(n => n > 0)) this.left.troops.slice(old).forEach(add)
        return h
    }
    /** What goes home: all that did not land or still stand. Helps that were not used, too. */
    get home(): Army {
        const a = this.left.copy()
        for (const f of this.fighters) if (f.isUp) a.add(f.troop, 1)
        return a
    }
}

// Used again for each way: the cost of each square, and the buckets as chains, the last one put in comes out first
const ring = 128, heads = new Int32Array(ring)
let cost = new Int32Array(0), cells = new Int32Array(0), after = new Int32Array(0)
/**
 * The shortest way to a target from every square, worked out from the target outwards: for each square the next one, or -1 at the target.
 * Buckets by cost: no step costs more than 10 + 100 + 8, since nothing solid stands in water.
 */
function way(target: readonly Spot[], grid: Grid, solid: Int16Array, wet: Uint8Array | undefined, t: number, wall: number, isWall: Uint8Array): Int16Array {
    const side = grid.side, all = side * side, next = new Int16Array(all).fill(-1), room = all * 8 + target.length
    if (cost.length < all) cost = new Int32Array(all)
    if (cells.length < room) { cells = new Int32Array(room); after = new Int32Array(room) }
    cost.fill(0x7FFF_FFFF)
    heads.fill(-1)
    let used = 0, waiting = target.length
    const put = (bucket: number, cell: number) => { cells[used] = cell; after[used] = heads[bucket]; heads[bucket] = used++ }
    for (const s of target) { const c = grid.index(s); cost[c] = 0; put(0, c) }
    for (let now = 0; waiting > 0; now++) {
        for (let e = heads[now % ring]; e >= 0; e = heads[now % ring]) {
            heads[now % ring] = after[e]
            waiting--
            const c = cells[e]
            if (cost[c] !== now) continue
            const x = c % side, y = (c - x) / side, on = solid[c], isSolid = on >= 0 && on !== t, extra = !isSolid ? 0 : isWall[on] ? wall : Rules.blockCost
            for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) {
                const nx = x + dx, ny = y + dy
                if ((dx === 0 && dy === 0) || nx < 0 || ny < 0 || nx >= side || ny >= side) continue
                const m = ny * side + nx, isSlanted = dx !== 0 && dy !== 0
                if (isSlanted) {
                    // Not into or out of something solid, and not between two corners
                    const a = solid[y * side + nx], b = solid[ny * side + x]
                    if (isSolid || solid[m] >= 0 || (a >= 0 && a !== t) || (b >= 0 && b !== t)) continue
                }
                // Entering `c` from `m` costs what stands on `c`
                let k = now + (isSlanted ? 14 : 10) + extra
                // Half of the step is on each square, and in water it takes two and a half times as long
                if (wet) { if (wet[c]) k += isSlanted ? 11 : 8; if (wet[m]) k += isSlanted ? 10 : 7 }
                if (k < cost[m]) { cost[m] = k; next[m] = c; put(k % ring, m); waiting++ }
            }
        }
    }
    return next
}

export type ReplayJSON = { rules: number, setup: SetupJSON, orders: OrderJSON[], step: number }
/** A battle that can be seen again. */
export class Replay {
    rules: number
    setup: Setup
    orders: Order[]
    /** Where it stands, for a raid that is going on; where it ended, for one that is over. */
    step: number
    constructor(rules: number, setup: Setup, orders: Order[], step: number) { this.rules = rules; this.setup = setup; this.orders = orders; this.step = step }
    static of(b: Battle): Replay { return new Replay(Rules.version, b.setup.copy(), [...b.orders], b.step) }
    static from(j: ReplayJSON): Replay { return new Replay(j.rules, Setup.from(j.setup), j.orders.map(Order.from), j.step) }
    toJSON(): ReplayJSON { return { rules: this.rules, setup: this.setup.toJSON(), orders: this.orders.map(Order.json), step: this.step } }
    get isCurrent(): boolean { return this.rules === Rules.version }
    get isSound(): boolean { return this.setup.isSound && Number.isInteger(this.step) && this.step >= 0 && this.step <= Rules.longest && this.orders.length <= 2000 && this.orders.every((o, n) => o.step >= (n > 0 ? this.orders[n - 1].step : 0) && o.step <= this.step) }
    /** The battle at a step, worked out from the start. */
    battle(step: number): Battle { const p = new Player(this); p.go(step); return p.battle }
}
/** Plays the orders of a replay at their steps. */
export class Player {
    readonly battle: Battle
    private readonly orders: readonly Order[]
    private readonly end: number
    private given = 0
    constructor(r: Replay) { this.battle = new Battle(r.setup); this.orders = [...r.orders]; this.end = r.step; this.give() }
    get isAtEnd(): boolean { return this.battle.isOver || this.battle.step >= this.end }
    private give(): void { while (this.given < this.orders.length && this.orders[this.given].step <= this.battle.step) { const o = this.orders[this.given++]; this.battle.give(o.what, o.x, o.y) } }
    advance(): void { if (!this.isAtEnd) { this.battle.advance(); this.give() } }
    go(step: number): void { while (!this.isAtEnd && this.battle.step < step) this.advance() }
}
