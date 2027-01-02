import { Spot, type Base, type Building } from "./Base.ts"
import { Campaign } from "./Campaign.ts"
import { Kind } from "./Rules.ts"
import { Goods, Ground } from "./Traits.ts"
import { isIn, want } from "./World.ts"

// The Market, and what drives, sails and flies to other places. Selling, buying and sending are asked of `Realm`.

/** How far the Market's prices go up and down, in hundredths. */
export const Market = { mood: 50 }

/** What a vehicle moves on. */
export type Lane = "road" | "water" | "rail" | "air"
const lanes: Record<Lane, { name: string, kind: Kind, share: number, missing: string }> = {
    road: { name: "Road", kind: "depot", share: 60, missing: "This needs a Depot, and a road from it to the edge of the land." },
    water: { name: "Water", kind: "harbour", share: 80, missing: "This needs a Harbour, and water from it to the edge of the land." },
    rail: { name: "Railway", kind: "station", share: 100, missing: "This needs a Railway Station, and rails from it to the edge of the land." },
    air: { name: "Air", kind: "airfield", share: 120, missing: "This needs an Airport." },
}
const allLanes = Object.keys(lanes) as Lane[]
export const Lane = {
    allCases: allLanes,
    number: (w: Lane): number => allLanes.indexOf(w),
    name: (w: Lane): string => lanes[w].name,
    kind: (w: Lane): Kind => lanes[w].kind,
    missing: (w: Lane): string => lanes[w].missing,
    /** How much of what a settlement makes comes home, in hundredths. */
    share: (w: Lane): number => lanes[w].share,
    /** `Kind.way` on the Mac. */
    of: (k: Kind): Lane | undefined => allLanes.find(w => lanes[w].kind === k),
}

export type Vehicle = "cart" | "wagon" | "lorry" | "boat" | "ship" | "train" | "plane"
const vehicles: Record<Vehicle, { name: string, cargo: number, speed: number }> = {
    cart: { name: "Cart", cargo: 10, speed: 100 }, wagon: { name: "Wagon", cargo: 20, speed: 140 }, lorry: { name: "Lorry", cargo: 36, speed: 260 }, boat: { name: "Boat", cargo: 26, speed: 110 },
    ship: { name: "Ship", cargo: 70, speed: 160 }, train: { name: "Train", cargo: 90, speed: 300 }, plane: { name: "Aircraft", cargo: 30, speed: 600 },
}
export const Vehicle = {
    allCases: Object.keys(vehicles) as Vehicle[],
    of(k: Kind, level: number): Vehicle | undefined {
        switch (k) {
            case "depot": return level < 3 ? "cart" : level < 6 ? "wagon" : "lorry"
            case "harbour": return level < 5 ? "boat" : "ship"
            case "station": return "train"
            case "airfield": return "plane"
            default: return undefined
        }
    },
    name: (v: Vehicle): string => vehicles[v].name,
    cargo: (v: Vehicle): number => vehicles[v].cargo,
    /** In hundredths of a cart. */
    speed: (v: Vehicle): number => vehicles[v].speed,
}

/** A vehicle that goes back and forth to a village that was beaten once, as long as there is something to carry. */
export type Route = {
    readonly id: number, readonly from: number, readonly village: number, readonly gives: Goods
    /** What it brings home. Undefined: coins. */
    readonly wants: Goods | undefined
    /** Steps until it is back, of how many, and what it carries. 0: it waits at home. */
    left: number, whole: number, load: number
}
export type RouteJSON = { id: number, from: number, village: number, gives: number, wants?: number, left: number, whole: number, load: number }
export const Route = {
    from: (j: RouteJSON): Route => ({ id: want.int(j.id), from: want.int(j.from), village: want.int(j.village), gives: want.one(Goods.allCases, j.gives), wants: j.wants == null ? undefined : want.one(Goods.allCases, j.wants), left: want.int(j.left), whole: want.int(j.whole), load: want.int(j.load) }),
    json(r: Route): RouteJSON {
        const j: RouteJSON = { id: r.id, from: r.from, village: r.village, gives: Goods.number(r.gives), left: r.left, whole: r.whole, load: r.load }
        if (r.wants !== undefined) j.wants = Goods.number(r.wants)
        return j
    },
    /** From leaving (0) over the other place (0.5) to being back (1). */
    part: (r: Route): number => r.whole > 0 ? 1 - r.left / r.whole : 0,
    isAway: (r: Route): boolean => r.left > 0,
    isSound: (r: Route): boolean => r.id > 0 && isIn(r.village, 1, Campaign.villages.length) && r.gives !== r.wants && isIn(r.whole, 0, 1000) && isIn(r.left, 0, r.whole) && isIn(r.load, 0, 1000),
}

/** A way leads from this building to the edge of the land. */
export function leads(base: Base, b: Building, w: Lane): boolean {
    if (w === "air") return true
    const is = w === "road" ? Ground.isRoad : w === "rail" ? Ground.isRail : Ground.isWater, n = Kind.size(b.kind), open: Spot[] = [], seen = new Set<number>()
    const go = (x: number, y: number) => { const k = Spot.keyAt(x, y); if (is(base.ground.get(k)) && !seen.has(k)) { seen.add(k); open.push({ x, y }) } }
    for (let i = 0; i < n; i++) { go(b.at.x + i, b.at.y - 1); go(b.at.x + i, b.at.y + n); go(b.at.x - 1, b.at.y + i); go(b.at.x + n, b.at.y + i) }
    const { low, high } = base.land, last = high - 1
    for (let s = open.pop(); s; s = open.pop()) {
        // All ground is land, so what lies on the outermost squares touches the edge
        if (s.x <= low || s.x >= last || s.y <= low || s.y >= last) return true
        go(s.x - 1, s.y); go(s.x + 1, s.y); go(s.x, s.y - 1); go(s.x, s.y + 1)
    }
    return false
}
