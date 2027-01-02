import type { Kind } from "./Rules.ts"
import { Kind as Kinds } from "./Rules.ts"
import { Goods } from "./Traits.ts"

// What is made, and out of what. `Life` and the stores of a `Realm` come with Realm.ts.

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
