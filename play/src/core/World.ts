import type { Kind } from "./Rules.ts"
import { Kind as Kinds, Rules } from "./Rules.ts"
import { Town, type TownJSON } from "./Country.ts"
import { Age, Law } from "./Living.ts"
import { Goods } from "./Traits.ts"
import { Market, Route, type RouteJSON } from "./Trade.ts"

// What is made, and out of what, and what a village has of it. The stores themselves are asked of `Realm`.

/** The most of anything that is counted: `Realm.most` on the Mac. */
export const most = 1_000_000_000
/** What a saved file must hold. As on the Mac, anything else in its place makes the whole file unreadable. */
export const want = {
    int(x: unknown): number { if (!Number.isSafeInteger(x)) throw new Error("No whole number"); return x as number },
    ints: (x: unknown): number[] => want.list(x).map(want.int),
    number(x: unknown): number { if (typeof x !== "number") throw new Error("No number"); return x },
    flag(x: unknown): boolean { if (typeof x !== "boolean") throw new Error("Neither true nor false"); return x },
    list(x: unknown): unknown[] { if (!Array.isArray(x)) throw new Error("No list"); return x },
    /** One of `all`, by its number. */
    one<T>(all: readonly T[], x: unknown): T { const v = all[want.int(x)]; if (v === undefined) throw new Error("Not known"); return v },
}
export const isIn = (n: number, low: number, high: number): boolean => n >= low && n <= high

export type LifeJSON = { goods: number[], parts: number[], coins: number, people: number, hunger: number, pennies: number, rest: number, isFed: boolean, age: number, moods: number[], laws: number[], routes: RouteJSON[], lastRoute: number, towns: TownJSON[] }
/** Everything of the world beside stone, honey and the land. Undefined in a `Realm` that has none of it, so that such a village is written as before. */
export class Life {
    /** By the number of each `Goods`, without zeros at the end. `parts`: thousandths of what is being made. `moods`: how much more or less than usual the Market pays, in hundredths. */
    private goods: number[] = []
    private parts: number[] = []
    private moods: number[] = []
    coins = 0
    /** People beyond those who live in the Keep. */
    people = 0
    /** Thousandths of a meal, of a coin, and seconds that did not fill a step yet. */
    hunger = 0
    pennies = 0
    rest = 0
    isFed = false
    age: Age = "fortress"
    laws = new Set<Law>()
    routes: Route[] = []
    lastRoute = 0
    towns: Town[] = []

    private static put(a: number[], g: Goods, n: number): void {
        const i = Goods.number(g)
        while (a.length <= i) a.push(0)
        a[i] = n
        while (a[a.length - 1] === 0) a.pop()
    }
    get(g: Goods): number { return this.goods[Goods.number(g)] ?? 0 }
    set(g: Goods, n: number): void { Life.put(this.goods, g, n) }
    add(g: Goods, n: number): void { this.set(g, this.get(g) + n) }
    part(g: Goods): number { return this.parts[Goods.number(g)] ?? 0 }
    setPart(g: Goods, n: number): void { Life.put(this.parts, g, n) }
    mood(g: Goods): number { return this.moods[Goods.number(g)] ?? 0 }
    setMood(g: Goods, n: number): void { Life.put(this.moods, g, n) }

    static from(j: LifeJSON): Life {
        const l = new Life()
        l.goods = want.ints(j.goods); l.parts = want.ints(j.parts); l.moods = want.ints(j.moods)
        l.coins = want.int(j.coins); l.people = want.int(j.people); l.hunger = want.int(j.hunger); l.pennies = want.int(j.pennies); l.rest = want.number(j.rest); l.isFed = want.flag(j.isFed)
        l.age = want.one(Age.allCases, j.age); l.laws = new Set(want.list(j.laws).map(n => want.one(Law.allCases, n)))
        l.routes = want.list(j.routes).map(r => Route.from(r as RouteJSON)); l.lastRoute = want.int(j.lastRoute); l.towns = want.list(j.towns).map(t => Town.from(t as TownJSON))
        return l
    }
    /** Laws by their number. The Mac writes them in any order. */
    toJSON(): LifeJSON {
        return {
            goods: [...this.goods], parts: [...this.parts], coins: this.coins, people: this.people, hunger: this.hunger, pennies: this.pennies, rest: this.rest, isFed: this.isFed, age: Age.number(this.age), moods: [...this.moods],
            laws: [...this.laws].map(Law.number).sort((a, b) => a - b), routes: this.routes.map(Route.json), lastRoute: this.lastRoute, towns: this.towns.map(Town.json),
        }
    }
    copy(): Life { return Life.from(this.toJSON()) }
    get isEmpty(): boolean {
        return this.goods.length + this.parts.length + this.moods.length + this.laws.size + this.routes.length + this.towns.length === 0
            && this.coins === 0 && this.people === 0 && this.hunger === 0 && this.pennies === 0 && this.rest === 0 && this.lastRoute === 0 && !this.isFed && this.age === "fortress"
    }
    get isSound(): boolean {
        return [this.goods, this.parts, this.moods].every(a => a.length <= Goods.allCases.length && a[a.length - 1] !== 0) && [...this.goods, this.coins, this.people, this.lastRoute].every(n => isIn(n, 0, most))
            && [...this.parts, this.hunger, this.pennies].every(n => isIn(n, 0, 999)) && this.rest >= 0 && this.rest < beat && this.moods.every(n => isIn(n, -Market.mood, Market.mood))
            && new Set(this.routes.map(r => r.id)).size === this.routes.length && this.routes.every(r => Route.isSound(r) && r.id <= this.lastRoute) && new Set(this.towns.map(t => t.site)).size === this.towns.length && this.towns.every(t => isIn(t.level, 1, Rules.top))
    }
}
/** Seconds of one step of the village's life. */
export const beat = 10

/** What a building makes, and out of what. */
export type Recipe = { readonly kind: Kind, readonly makes: Goods, readonly uses: readonly Goods[] }
const recipe = (kind: Kind, makes: Goods, uses: Goods[] = []): Recipe => ({ kind, makes, uses })
const recipes: readonly Recipe[] = [
    recipe("woodcutter", "wood"), recipe("claypit", "clay"), recipe("ironmine", "iron"), recipe("coalmine", "coal"),
    recipe("brickworks", "bricks", ["clay"]), recipe("foundry", "steel", ["iron", "coal"]), recipe("toolsmith", "tools", ["wood", "steel"]),
    recipe("sheepfold", "wool"), recipe("weaver", "cloth", ["wool"]),
    recipe("farm", "grain"), recipe("mill", "flour", ["grain"]), recipe("bakery", "bread", ["flour"]),
    recipe("orchard", "fruit"), recipe("henhouse", "eggs"), recipe("cowshed", "milk"), recipe("pigsty", "meat"), recipe("fishery", "fish"),
]
export const Recipe = {
    all: recipes,
    of: (k: Kind): Recipe | undefined => recipes.find(r => r.kind === k),
    /** Every kind of goods has one place it comes from. */
    making: (g: Goods): Recipe => recipes.find(r => r.makes === g)!,
    /** How to get some, in one sentence. */
    from(g: Goods): string {
        const it = g === "bricks" || g === "tools" || g === "eggs" ? "them" : "it", r = Recipe.making(g), name = Kinds.name(r.kind)
        return r.uses.length === 0 ? `The ${name} brings ${it}.` : `The ${name} makes ${it} out of ${r.uses.map(u => Goods.name(u).toLowerCase()).join(" and ")}.`
    },
}
