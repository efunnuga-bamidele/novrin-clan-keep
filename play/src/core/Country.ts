import { Kind, Rules, div, price, type Price } from "./Rules.ts"
import { Duty } from "./Living.ts"
import { Lane } from "./Trade.ts"
import type { Goods } from "./Traits.ts"
import { want } from "./World.ts"

// Other settlements of one's own. Each has a kind, grows by itself when it is paid for, and sends home what it makes once a way leads there.

export type Site = "woodham" | "millbrook" | "saltmere" | "irondale" | "kilnford" | "goldacre"
/** Stone, honey and goods, and coins. */
export type Cost = { price: Price, coins: number }
const sites: Record<Site, { name: string, about: string, makes: readonly Goods[], place: { x: number, y: number } }> = {
    woodham: { name: "Woodham", about: "A hamlet in the deep wood", makes: ["wood", "clay", "fruit"], place: { x: 0.2, y: 0.25 } },
    millbrook: { name: "Millbrook", about: "Fields as far as you can see", makes: ["grain", "flour", "bread"], place: { x: 0.3, y: 0.76 } },
    saltmere: { name: "Saltmere", about: "A harbour town by the sea", makes: ["fish", "cloth"], place: { x: 0.87, y: 0.7 } },
    irondale: { name: "Irondale", about: "Miners under the high hills", makes: ["iron", "coal"], place: { x: 0.53, y: 0.14 } },
    kilnford: { name: "Kilnford", about: "A town of chimneys", makes: ["bricks", "steel", "tools"], place: { x: 0.83, y: 0.28 } },
    goldacre: { name: "Goldacre", about: "Meadows, herds and weavers", makes: ["milk", "meat", "wool", "eggs"], place: { x: 0.62, y: 0.84 } },
}
const allSites = Object.keys(sites) as Site[]
export const Site = {
    allCases: allSites,
    number: (s: Site): number => allSites.indexOf(s),
    name: (s: Site): string => sites[s].name,
    about: (s: Site): string => sites[s].about,
    makes: (s: Site): readonly Goods[] => sites[s].makes,
    /** Where it lies on the map of the country, from 0 to 1, home being in the middle. */
    place: (s: Site): { x: number, y: number } => sites[s].place,
    /** For founding it, and for each level beyond. */
    price(s: Site, level: number): Cost {
        const n = Kind.steps[Math.min(Math.max(level, 1), Rules.top) - 1], far = Site.number(s) + 2
        return { price: price(n * 20 * far, n * 8 * far, 0, { wood: n * 2, bricks: n }), coins: n * 5 * far }
    },
    /** What a way to this place costs. */
    wayPrice(s: Site, w: Lane): Cost {
        const far = Site.number(s) + 2
        switch (w) {
            case "road": return { price: price(150 * far), coins: 30 * far }
            case "water": return { price: price(60 * far, 0, 0, { wood: 10 * far }), coins: 60 * far }
            case "rail": return { price: price(200 * far, 0, 0, { steel: 10 * far }), coins: 100 * far }
            case "air": return { price: price(0, 200 * far), coins: 300 * far }
        }
    },
}
export type Town = { readonly site: Site, level: number, way: Lane | undefined }
export type TownJSON = { site: number, level: number, way?: number }
export const Town = {
    from: (j: TownJSON): Town => ({ site: want.one(allSites, j.site), level: want.int(j.level), way: j.way == null ? undefined : want.one(Lane.allCases, j.way) }),
    json(t: Town): TownJSON { const j: TownJSON = { site: Site.number(t.site), level: t.level }; if (t.way !== undefined) j.way = Lane.number(t.way); return j },
    people: (t: Town): number => div(12 * Duty.homes("house", t.level), 2),
}
