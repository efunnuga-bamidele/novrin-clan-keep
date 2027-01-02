import { Spot, type Base } from "./Base.ts"
import { price, type Price } from "./Rules.ts"
import { Ground } from "./Traits.ts"

// Water, roads and rails: drawn by the player, square by square. Paying for them belongs to `Realm`.

/** What the player lays. Bridges come by themselves where a way meets water. */
export const laid: readonly Ground[] = ["road", "rail", "water"]
/** Of one square. A bridge is paid for as what it is made of: water, and the way over it. */
export function groundPrice(g: Ground): Price {
    switch (g) {
        case "water": return price(4)
        case "road": return price(3)
        case "rail": return price(6, 0, 0, { steel: 1 })
        case "bridge": return price(7)
        case "railBridge": return price(10, 0, 0, { steel: 1 })
    }
}
/** What becomes of a square when `g` is laid on what lies there. Undefined: it cannot be. */
export function laidOn(g: Ground, old: Ground | undefined): Ground | undefined {
    if (old === undefined) return laid.includes(g) ? g : undefined
    if ((g === "road" && old === "water") || (g === "water" && old === "road")) return "bridge"
    if ((g === "rail" && old === "water") || (g === "water" && old === "rail")) return "railBridge"
    return undefined
}
/** What would be taken up here: from a bridge first the way, then the water. */
export function topOf(base: Base, s: Spot): Ground | undefined {
    const g = base.ground.get(Spot.key(s))
    return g === "bridge" ? "road" : g === "railBridge" ? "rail" : g
}
