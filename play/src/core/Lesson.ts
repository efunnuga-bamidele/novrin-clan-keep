import { Setup } from "./Battle.ts"
import { drawing } from "./Campaign.ts"
import { Army, Help, Troop } from "./Rules.ts"

/** A short battle that shows one thing. */
export type Lesson = { readonly id: number, readonly title: string, readonly words: readonly string[], readonly done: string, readonly setup: Setup }

function army(troops: Partial<Record<Troop, number>>, helps: Partial<Record<Help, number>> = {}): Army {
    const a = new Army()
    for (const t of Troop.allCases) a.troops[Troop.number(t)] = troops[t] ?? 0
    for (const h of Help.allCases) a.helps[Help.number(h)] = helps[h] ?? 0
    return a
}
const make = (id: number, title: string, words: string[], done: string, map: string, level: number, a: Army): Lesson =>
    ({ id, title, words, done, setup: new Setup(drawing(map, level, 1, level), a, Troop.allCases.map(() => level), 1) })

/** Whoever fights one takes a `copy()` of its setup. */
const all: readonly Lesson[] = [
    make(1, "Land your troops", ["Choose Spearfolk below, then click on the grass outside the village. Each click lands one; hold the button down for more.", "They walk to the nearest building by themselves. Bring down the Keep, the large house in the middle, to win a star."],
        "The Keep has fallen. That is one star. A second one is for all defences, a third for everything.",
        "K 14 14; N 20 15; q 10 11; h 10 18", 1, army({ spear: 12, slinger: 4 })),
    make(2, "Open the wall", ["This Keep stands behind a closed wall. Walkers would hack at it for a long time.", "Land some Spearfolk first, so that the nest shoots at them. Then send a Ram Crew: it bursts at the first wall in its way. Everybody else goes through the hole."],
        "One blow, and the way is open. Slingers and Owl Riders do not need a hole at all.",
        "K 14 14; r 11 11 20 20; N 12 12; N 18 18; q 7 14; h 23 16", 1, army({ spear: 16, ram: 3 })),
    make(3, "Do not stand together", ["Stone Throwers hit everything in a circle. A heap of troops falls at one stone.", "Land your Slingers far apart, on several sides of the village."],
        "Spread out, a stone hits one or two. Look at a village before you land: every defence has its weak side.",
        "K 14 14; T 11 11; T 19 19; q 21 11; h 9 19", 1, army({ slinger: 24 })),
    make(4, "Strong in front, helps in time", ["Land the Bullhides first: they go for the defences and draw the fire. Then the Herbalist, then the Slingers behind them.", "When the Bullhides are badly hurt, choose Balm and click on them. A Ward would take away most of the harm for a while."],
        "That is all you need to know. Your own village is waiting.",
        "K 14 14; r 12 12 19 19; - 15 19; - 16 19; T 15 9; 2N 9 13; N 15 22; S 22 20; q 7 20", 2, army({ bull: 2, slinger: 14, herb: 1 }, { balm: 1, ward: 1 })),
]
export const Lesson = { all }
