import { Kind, Rules, div } from "./Rules.ts"
import { Ground } from "./Traits.ts"

/** A square of the field. x goes to the lower right on the screen, y to the lower left. Never changed in place: make a new one. */
export type Spot = { readonly x: number, readonly y: number }
/**
 * A `Spot` as one number, for every `Set` and `Map` of squares. It does not depend on how far the land was enlarged, and sorting the
 * numbers sorts the squares as on the Mac: by y, then by x. Good for places from -512 to 511.
 */
export type SpotKey = number
export const Spot = {
    at: (x: number, y: number): Spot => ({ x, y }),
    key: (s: Spot): SpotKey => (s.y + 512) * 1024 + s.x + 512,
    keyAt: (x: number, y: number): SpotKey => (y + 512) * 1024 + x + 512,
    of: (k: SpotKey): Spot => ({ x: (k & 1023) - 512, y: (k >> 10) - 512 }),
    sorted: (keys: Iterable<SpotKey>): Spot[] => [...keys].sort((a, b) => a - b).map(Spot.of),
}
/** From `low` up to, but without, `high`. */
export type Span = { readonly low: number, readonly high: number }

/** All squares of a field. Each time the land of a village is enlarged, the field grows by two squares on every side; its middle stays where it was, so places before the old edge are negative. */
export class Grid {
    readonly low: number
    readonly side: number
    constructor(grown = 0) { this.low = -2 * grown; this.side = Rules.side + 4 * grown }
    get squares(): Span { return { low: this.low, high: this.low + this.side } }
    contains(s: Spot): boolean { return s.x >= this.low && s.y >= this.low && s.x < this.low + this.side && s.y < this.low + this.side }
    index(s: Spot): number { return (s.y - this.low) * this.side + s.x - this.low }
    spot(n: number): Spot { return { x: n % this.side + this.low, y: div(n, this.side) + this.low } }
    /** The same for places in thousandths of a square. */
    containsPlace(x: number, y: number): boolean { const a = this.low * 1000, b = (this.low + this.side) * 1000; return x >= a && y >= a && x < b && y < b }
    indexOfPlace(x: number, y: number): number { return div(y - this.low * 1000, 1000) * this.side + div(x - this.low * 1000, 1000) }
}

export type BuildingJSON = { id: number, kind: Kind, level: number, at: Spot }
export class Building {
    id: number
    kind: Kind
    level: number
    at: Spot
    constructor(id: number, kind: Kind, level: number, at: Spot) { this.id = id; this.kind = kind; this.level = level; this.at = at }
    static from(j: BuildingJSON): Building {
        if (!Kind.allCases.includes(j.kind) || ![j.id, j.level, j.at.x, j.at.y].every(Number.isSafeInteger)) throw new Error("No such building")
        return new Building(j.id, j.kind, j.level, Spot.at(j.at.x, j.at.y))
    }
    copy(): Building { return new Building(this.id, this.kind, this.level, this.at) }
    get spots(): Spot[] { return Building.spots(this.kind, this.at) }
    static spots(kind: Kind, at: Spot): Spot[] {
        const n = Kind.size(kind), out: Spot[] = []
        for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) out.push({ x: at.x + x, y: at.y + y })
        return out
    }
    covers(s: Spot): boolean { const n = Kind.size(this.kind), a = this.at; return s.x >= a.x && s.y >= a.y && s.x < a.x + n && s.y < a.y + n }
}

export type BaseJSON = { buildings: BuildingJSON[], walls: number[], wallLevel: number, grown?: number, ground?: number[], live?: number[] }
/** Where everything stands: the player's village, or one to raid. Changes in place: whoever needs it as it was makes a `copy()`. */
export class Base {
    static readonly mostGrown = 4
    static readonly mostBuildings = 600
    static readonly mostWalls = 800
    buildings: Building[]
    walls: Set<SpotKey>
    wallLevel: number
    /** How often the land was enlarged. */
    grown: number
    /** Water, roads and rails. */
    ground = new Map<SpotKey, Ground>()
    /** The walls that are electric fences. */
    live = new Set<SpotKey>()
    constructor(buildings: Building[] = [], walls: Set<SpotKey> = new Set(), wallLevel = 1, grown = 0) { this.buildings = buildings; this.walls = walls; this.wallLevel = wallLevel; this.grown = grown }
    /** Everything for itself: no change to one reaches the other. */
    copy(): Base {
        const b = new Base(this.buildings.map(x => x.copy()), new Set(this.walls), this.wallLevel, this.grown)
        b.ground = new Map(this.ground)
        b.live = new Set(this.live)
        return b
    }

    /** From what the Mac writes, or this. Throws on what cannot be. */
    static from(j: BaseJSON): Base {
        // Missing in villages from before 0.5.0
        const grown = j.grown ?? 0
        if (!Number.isInteger(grown) || grown < 0 || grown > Base.mostGrown) throw new Error("No such land")
        const g = new Grid(grown), keys = (list: number[]) => new Set(list.map(n => {
            if (!Number.isInteger(n) || n < 0 || n >= g.side * g.side) throw new Error("No such square")
            return Spot.key(g.spot(n))
        }))
        if (!Number.isInteger(j.wallLevel)) throw new Error("No such level")
        const b = new Base(j.buildings.map(Building.from), keys(j.walls), j.wallLevel, grown)
        // Missing in villages from before 1.0.0. Each square as its number times eight, and what lies there
        for (const n of j.ground ?? []) {
            const what = Ground.allCases[n % 8]
            if (!Number.isInteger(n) || n < 0 || div(n, 8) >= g.side * g.side || what === undefined) throw new Error("No such ground")
            b.ground.set(Spot.key(g.spot(div(n, 8))), what)
        }
        b.live = keys(j.live ?? [])
        return b
    }
    toJSON(): BaseJSON {
        const g = this.grid, numbers = (s: Iterable<SpotKey>) => [...s].map(k => g.index(Spot.of(k))).sort((a, b) => a - b)
        const j: BaseJSON = { buildings: this.buildings.map(b => ({ id: b.id, kind: b.kind, level: b.level, at: b.at })), walls: numbers(this.walls), wallLevel: this.wallLevel }
        if (this.grown > 0) j.grown = this.grown
        if (this.ground.size > 0) j.ground = [...this.ground].map(([k, what]) => g.index(Spot.of(k)) * 8 + Ground.number(what)).sort((a, b) => a - b)
        if (this.live.size > 0) j.live = numbers(this.live)
        return j
    }

    get grid(): Grid { return new Grid(this.grown) }
    /** The land of a village that was enlarged so often. */
    static land(grown = 0): Span { return { low: Rules.rim - 2 * grown, high: Rules.side - Rules.rim + 2 * grown } }
    /** Where something may stand, along each side. */
    get land(): Span { return Base.land(this.grown) }
    isLand(s: Spot): boolean { const l = this.land; return s.x >= l.low && s.x < l.high && s.y >= l.low && s.y < l.high }
    /** The building that covers a square. */
    buildingAt(s: Spot): Building | undefined { return this.buildings.find(b => b.covers(s)) }
    building(id: number): Building | undefined { return this.buildings.find(b => b.id === id) }
    groundAt(s: Spot): Ground | undefined { return this.ground.get(Spot.key(s)) }
    get keepLevel(): number { return this.buildings.find(b => b.kind === "keep")?.level ?? 1 }
    count(k: Kind): number { return k === "wall" ? this.walls.size - this.live.size : k === "fence" ? this.live.size : this.buildings.reduce((n, b) => b.kind === k ? n + 1 : n, 0) }

    /** Everything inside the land, nothing on top of something else. */
    fits(kind: Kind, at: Spot, without?: number): boolean {
        const s = Building.spots(kind, at)
        return s.every(p => this.isLand(p) && !this.walls.has(Spot.key(p)) && !this.ground.has(Spot.key(p))) && (!Kind.needsWater(kind) || this.isByWater(kind, at))
            && !this.buildings.some(b => b.id !== without && s.some(p => b.covers(p)))
    }
    /** Water touches one of its sides. */
    isByWater(kind: Kind, at: Spot): boolean {
        const n = Kind.size(kind), wet = (x: number, y: number) => Ground.isWater(this.ground.get(Spot.keyAt(x, y)))
        for (let i = 0; i < n; i++) if (wet(at.x + i, at.y - 1) || wet(at.x + i, at.y + n) || wet(at.x - 1, at.y + i) || wet(at.x + n, at.y + i)) return true
        return false
    }
    /** Everything that needs water stands beside some. */
    get isWatered(): boolean { return this.buildings.every(b => !Kind.needsWater(b.kind) || this.isByWater(b.kind, b.at)) }
    /** All places where something of this kind fits, row by row. */
    places(kind: Kind, without?: number): Spot[] {
        const g = this.grid, n = Kind.size(kind), l = this.land, taken = new Uint8Array(g.side * g.side), out: Spot[] = []
        for (const k of this.walls) taken[g.index(Spot.of(k))] = 1
        for (const k of this.ground.keys()) taken[g.index(Spot.of(k))] = 1
        for (const b of this.buildings) if (b.id !== without) for (const s of b.spots) taken[g.index(s)] = 1
        for (let y = l.low; y <= l.high - n; y++) next: for (let x = l.low; x <= l.high - n; x++) {
            for (let dy = 0; dy < n; dy++) for (let dx = 0; dx < n; dx++) if (taken[(y + dy - g.low) * g.side + x + dx - g.low]) continue next
            if (!Kind.needsWater(kind) || this.isByWater(kind, { x, y })) out.push({ x, y })
        }
        return out
    }
    get isSound(): boolean {
        const on = (k: SpotKey) => this.isLand(Spot.of(k)), level = (n: number) => n >= 1 && n <= Rules.top
        if (this.grown < 0 || this.grown > Base.mostGrown || ![...this.walls].every(on) || ![...this.ground.keys()].every(on) || ![...this.live].every(k => this.walls.has(k)) || [...this.walls].some(k => this.ground.has(k))
            || !level(this.wallLevel) || this.walls.size > Base.mostWalls || this.buildings.length > Base.mostBuildings || new Set(this.buildings.map(b => b.id)).size !== this.buildings.length || this.count("keep") !== 1) return false
        const taken = new Set([...this.walls, ...this.ground.keys()])
        for (const b of this.buildings) {
            if (Kind.isWall(b.kind) || !level(b.level)) return false
            for (const s of b.spots) { const k = Spot.key(s); if (!this.isLand(s) || taken.has(k)) return false; taken.add(k) }
        }
        return true
    }
    /** Nothing is raised higher than a Keep of this level lets it. */
    isLevel(keep: number): boolean { return this.buildings.every(b => b.level <= Kind.top(b.kind, keep)) && this.wallLevel <= keep }
    /** What a Keep of this level provides for, and no more. Other clans keep to it; the player may pay for more. */
    isAllowed(keep: number): boolean { return Kind.allCases.every(k => this.count(k) <= Kind.count(k, keep)) && this.isLevel(keep) }

    /** Squares where attackers may land (1): free, not next to a building or wall, and not in water. Nobody sees a mine, so it gives nothing away. */
    get landing(): Uint8Array {
        const g = this.grid, free = new Uint8Array(g.side * g.side).fill(1), last = g.low + g.side - 1
        const shut = (s: Spot) => { for (let y = Math.max(g.low, s.y - 1); y <= Math.min(last, s.y + 1); y++) for (let x = Math.max(g.low, s.x - 1); x <= Math.min(last, s.x + 1); x++) free[(y - g.low) * g.side + x - g.low] = 0 }
        for (const b of this.buildings) if (b.kind !== "mine") b.spots.forEach(shut)
        for (const k of this.walls) shut(Spot.of(k))
        for (const [k, what] of this.ground) if (Ground.isWet(what)) free[g.index(Spot.of(k))] = 0
        return free
    }
    /** For looking at a village in text. */
    get text(): string {
        const letters: Partial<Record<Kind, string>> = { keep: "K", quarry: "q", hive: "h", stoneyard: "S", cellar: "C", green: "G", drill: "D", smithy: "Y", hut: "U", nest: "N", thrower: "T", bramble: "B", sunglass: "L", kite: "A", works: "I", gunpost: "M", rockets: "R", shock: "Z" }
        const l = this.land, rows: string[] = []
        for (let y = l.low; y < l.high; y++) {
            let row = ""
            for (let x = l.low; x < l.high; x++) { const s = { x, y }, b = this.buildingAt(s), g = this.groundAt(s); row += this.walls.has(Spot.key(s)) ? "#" : b ? letters[b.kind] ?? "x" : Ground.isWater(g) ? "~" : g ? "=" : "." }
            rows.push(row)
        }
        return rows.join("\n")
    }
}
