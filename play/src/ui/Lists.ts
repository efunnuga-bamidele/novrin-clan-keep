import { groundPrice } from "../core/Ground.ts"
import type { Realm, Refusal } from "../core/Realm.ts"
import { Help, Kind, Troop, type Army } from "../core/Rules.ts"
import { Group, type Ground } from "../core/Traits.ts"
import type { Choice } from "./Ports.ts"

// The lists that keys and pages go through in the same order.

/** What can be taken in hand out of the build list. Ground without `ground` takes up what lies there. */
export type BuildItem = { is: "kind", kind: Kind } | { is: "ground", ground: Ground | undefined }
export const BuildItem = {
    name: (i: BuildItem): string => i.is === "kind" ? Kind.name(i.kind) : i.ground === "water" ? "Water" : i.ground === "road" ? "Road" : i.ground === "rail" ? "Rails" : "Take up",
    about: (i: BuildItem): string => i.is === "kind" ? Kind.about(i.kind)
        : i.ground === "water" ? "Draw a river, a canal or a pond. Raiders on foot wade through it slowly. Fishing Huts and Harbours stand beside it."
        : i.ground === "road" ? "Draw a road. Over water it becomes a bridge. Carts and lorries need a road from the Depot to the edge of the land."
        : i.ground === "rail" ? "Draw a railway from the Station to the edge of the land. Over water it becomes a bridge."
        : "Takes up water, roads and rails again, for their full price.",
    /** Undefined when it can be taken in hand. */
    refusal: (i: BuildItem, r: Realm): Refusal | undefined => i.is === "kind" ? r.whyNotBuild(i.kind) : i.ground && r.whyNotPay(groundPrice(i.ground)),
}
export type BuildGroup = { readonly name: string, readonly items: readonly BuildItem[] }
const old: Partial<Record<Group, readonly Kind[]>> = {
    defence: ["nest", "thrower", "bramble", "gunpost", "sunglass", "kite", "rockets", "shock", "wall"],
    army: ["green", "drill", "works", "smithy", "hut"],
    works: ["quarry", "hive", "stoneyard", "cellar"],
}
const ground = (g: Ground | undefined): BuildItem => ({ is: "ground", ground: g })
/** One tab each. No more than two rows, so that every card is seen at once. */
export const buildGroups: readonly BuildGroup[] = [
    ...Group.allCases.map(g => ({ name: Group.name(g), items: [...old[g] ?? [], ...Kind.allCases.filter(k => Kind.isWorld(k) && Kind.group(k) === g)].map((kind): BuildItem => ({ is: "kind", kind })) })),
    { name: "Water and roads", items: [ground("water"), ground("road"), ground("rail"), ground(undefined)] },
]

const first: readonly Kind[] = ["drill", "hospital", "toolsmith"], second: readonly Kind[] = ["works", "hangar"]
const of = (k: Kind): Troop[] => Troop.allCases.filter(t => Troop.school(t) === k)
/** `all` is in the order of the cards, which is not that of the rules. */
export const TroopRows = { first, second, of, all: [...first, ...second].flatMap(of) as readonly Troop[], columns: 10 }

export type Slot = { readonly choice: Choice, readonly name: string, readonly key: string | undefined }
const troopKeys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-"], helpKeys: Record<Help, string> = { balm: "D", ward: "F", roots: "G" }
/** Everybody who came along, each with the key that chooses it. Goes by the army at the start, so that no key changes during a battle. */
export const Slots = {
    of: (a: Army): Slot[] => [
        ...Troop.allCases.filter(t => a.get(t) > 0).map((troop, n) => ({ choice: { is: "troop", troop } as const, name: Troop.name(troop), key: troopKeys[n] as string | undefined })),
        ...Help.allCases.filter(h => a.get(h) > 0).map(help => ({ choice: { is: "help", help } as const, name: Help.name(help), key: helpKeys[help] })),
    ],
    /** What a number key chooses: 1 to 9, 10 for 0 and 11 for the minus. */
    choice(number: number, a: Army): Choice | undefined { const k = troopKeys[number - 1]; return k === undefined ? undefined : Slots.of(a).find(s => s.key === k)?.choice },
}
