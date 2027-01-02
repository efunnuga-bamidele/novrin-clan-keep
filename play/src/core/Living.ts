import type { Base } from "./Base.ts"
import { Kind, div } from "./Rules.ts"
import type { Lane } from "./Trade.ts"
import { Goods } from "./Traits.ts"
import { Recipe } from "./World.ts"

// People live in houses, eat, work and are glad or not. Nobody starves and nobody leaves: whatever is missing only means less of a gain. How it goes on is in `Realm`.

/** What a village has become. Never lost again. */
export type Age = "fortress" | "village" | "town" | "city" | "country"
const allAges: readonly Age[] = ["fortress", "village", "town", "city", "country"]
export const Age = {
    allCases: allAges,
    number: (a: Age): number => allAges.indexOf(a),
    name: (a: Age): string => a[0].toUpperCase() + a.slice(1),
    next: (a: Age): Age | undefined => allAges[allAges.indexOf(a) + 1],
    /** Coins that come with it. */
    gift: (a: Age): number => [0, 100, 400, 1500, 6000][allAges.indexOf(a)],
}

/** The Town Hall keeps some of these at a time. */
export type Law = "longDays" | "freeBread" | "openGates" | "marketDays" | "buildersPay" | "feasts" | "craft" | "peace"
export type Effect = { work: number, joy: number, hunger: number, coins: number, haste: number, guests: number }
const laws: Record<Law, { name: string, about: string, effect: Partial<Effect> }> = {
    longDays: { name: "Long Days", about: "Everybody works 20% more. Joy falls by 10.", effect: { work: 20, joy: -10 } },
    freeBread: { name: "Free Bread", about: "Joy rises by 10. People eat half as much again.", effect: { joy: 10, hunger: 50 } },
    openGates: { name: "Open Gates", about: "New people come twice as fast.", effect: { guests: 100 } },
    marketDays: { name: "Market Days", about: "The Market earns 30% more coins.", effect: { coins: 30 } },
    buildersPay: { name: "Builders’ Pay", about: "Raising takes 15% less time. The Market earns 15% less.", effect: { coins: -15, haste: 15 } },
    feasts: { name: "Feasts", about: "Joy rises by 15. The Market earns 25% less.", effect: { joy: 15, coins: -25 } },
    craft: { name: "Guilds", about: "Everybody works 10% more.", effect: { work: 10 } },
    peace: { name: "Quiet Evenings", about: "Joy rises by 5.", effect: { joy: 5 } },
}
const allLaws = Object.keys(laws) as Law[]
export const Law = {
    allCases: allLaws,
    number: (l: Law): number => allLaws.indexOf(l),
    name: (l: Law): string => laws[l].name,
    about: (l: Law): string => laws[l].about,
    effect: (l: Law, what: keyof Effect): number => laws[l].effect[what] ?? 0,
}

const at = (a: readonly number[], level: number): number => a[Math.min(Math.max(level, 1), a.length) - 1]
const staffed: ReadonlySet<Kind> = new Set(["market", "depot", "harbour", "station", "airfield", "school", "hospital", "powerhouse"]), watched: ReadonlySet<Kind> = new Set(["firehouse", "townhall", "warehouse"]), wired: ReadonlySet<Kind> = new Set(["hospital", "school", "market", "station", "airfield"])
/** What buildings do for the people: asked of `Kind` on the Mac. */
export const Duty = {
    /** Of each kind of goods in a minute, with everybody at work and nothing else to help. */
    makes: (level: number): number => at([4, 6, 8, 11, 14, 18, 23, 30], level),
    /** How many people live here. */
    homes: (k: Kind, level: number): number => k === "house" ? at([5, 9, 14, 22, 32, 45, 60, 80], level) : k === "keep" ? 6 : 0,
    /** How many people have work here. */
    places: (k: Kind, level: number): number => Recipe.of(k) ? 2 + div(level, 2) : staffed.has(k) ? 2 + level : watched.has(k) ? 1 + div(level, 2) : 0,
    /** How many people it is enough for. */
    serves: (k: Kind, level: number): number => k === "well" || k === "park" ? 30 * level : k === "school" ? 60 * level : k === "hospital" ? 90 * level : 0,
    power: (k: Kind, level: number): number => k === "turbine" ? 6 * level : k === "solar" ? 9 * level : k === "powerhouse" ? 30 * level : 0,
    /** Power that would be used well here. */
    draws: (k: Kind, level: number): number => Recipe.of(k) ? 2 + level : wired.has(k) ? 3 + level : 0,
}

/** Everything of a village that only changes when something is built, added up once. */
export class Census {
    homes = 0; places = 0; wells = 0; parks = 0; schools = 0; hospitals = 0; monument = 0; clean = 0; steam = 0; draws = 0; market = 0; room = 0
    /** By the number of each `Goods`: how much all buildings that make it bring in a minute. */
    readonly makes: number[] = Goods.allCases.map(() => 0)
    constructor(base: Base) {
        for (const b of base.buildings) {
            const k = b.kind, l = b.level
            this.homes += Duty.homes(k, l); this.room += Kind.holdsGoods(k, l)
            if (!Kind.isWorld(k)) continue
            this.places += Duty.places(k, l); this.draws += Duty.draws(k, l)
            const r = Recipe.of(k)
            if (r) this.makes[Goods.number(r.makes)] += div(Duty.makes(l) * (k === "mill" && base.isByWater(k, b.at) ? 3 : 2), 2)
            switch (k) {
                case "well": this.wells += Duty.serves(k, l); break
                case "park": this.parks += Duty.serves(k, l); break
                case "school": this.schools += Duty.serves(k, l); break
                case "hospital": this.hospitals += Duty.serves(k, l); break
                case "monument": this.monument = Math.max(this.monument, l); break
                case "market": this.market = Math.max(this.market, l); break
                case "turbine": case "solar": this.clean += Duty.power(k, l); break
                case "powerhouse": this.steam += Duty.power(k, l)
            }
        }
    }
}
/** One thing that makes people glad, or work better. */
export type Cause = { readonly name: string, readonly has: number, readonly most: number, readonly help: string }
/** One thing an age needs. Met when `has` reaches `of`. */
export type Need = { readonly text: string, readonly has: number, readonly of: number }
/** What a building does just now. */
export type Work = { is: "makes", goods: Goods, n: number } | { is: "lacks" | "full", goods: Goods } | { is: "serves" | "power" | "homes", n: number } | { is: "cut", way: Lane } | { is: "noCoal" | "ready" | "none" }
