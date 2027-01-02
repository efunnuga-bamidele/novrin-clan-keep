// The five lands: their ground, what lies round the field, and what grows there.
import { Dice } from '../../core/Dice.ts'
import { Turn } from '../View.ts'
import type { Land } from '../types.ts'
import { bridgeFoot, isDry } from './LandGround.ts'

export type Thing = 'birch' | 'oak' | 'fir' | 'reed' | 'rock' | 'heather' | 'stone' | 'tuft' | 'flower' | 'salt' | 'snowRock' | 'lily' | 'meadow' | 'bush' | 'log' | 'stump' | 'palm' | 'pine' | 'pebble' | 'shell' | 'drift' | 'boat' | 'rack' | 'wreck' | 'thorn' | 'rowan' | 'dolmen' | 'peat' | 'post' | 'arch' | 'stack' | 'bridge' | 'nest' | 'cairn' | 'sledge'
export interface Place { thing: Thing; kind: number; x: number; y: number; size: number }
export interface Places { outside: Place[]; inside: Place[] }

/** What grows on a land. A group is mostly one of `trees`, now and then `guest`, with `foot` and one of `extra` beside it; `strewn` lies between the groups, `low` inside the field. */
interface Growth {
    trees: Thing[]; guest: Thing; foot: Thing; extra: Thing[]; strewn: [Thing, Thing]; strewnKinds: number; low: [Thing, Thing]; kinds: Partial<Record<Thing, number>>
    /** How many groups, how far apart, how many trees at least in one and how close */
    groups: number; apart: number; trunks: number; room: number
    /** Pieces with a place of their own */
    set: [Thing, number, number, number][]
}
const grow = (g: Omit<Growth, 'groups' | 'apart' | 'trunks' | 'room' | 'set'> & Partial<Growth>): Growth => ({ groups: 30, apart: 4.6, trunks: 3, room: 1.35, set: [], ...g })
/** A piece that stands at a place of the picture, such as in the sea below. */
const onScreen = (t: Thing, kind: number, x: number, y: number): [Thing, number, number, number] => [t, kind, (x / 32 - y / 16) / 2, (-y / 16 - x / 32) / 2]
const high = new Set<Thing>(['oak', 'birch', 'palm', 'pine', 'thorn', 'rowan', 'fir']), wide = new Set<Thing>(['boat', 'rack', 'wreck', 'dolmen', 'peat', 'arch', 'sledge', 'cairn'])
const growth: Record<Land, Growth> = {
vale: grow({ trees: ['oak', 'oak', 'oak', 'birch', 'birch'], guest: 'birch', foot: 'bush', extra: ['rock', 'log', 'stump', 'rock'], strewn: ['flower', 'tuft'], strewnKinds: 1, low: ['flower', 'tuft'], kinds: { oak: 3, birch: 3, rock: 2, flower: 2 } }),
shore: grow({ trees: ['pine', 'palm', 'pine', 'palm', 'pine'], guest: 'palm', foot: 'bush', extra: ['rock', 'drift', 'pebble', 'rock'], strewn: ['pebble', 'tuft'], strewnKinds: 2, low: ['flower', 'shell'], kinds: { palm: 3, pine: 3, bush: 2, rock: 2, pebble: 2, tuft: 2, flower: 2, shell: 2 }, set: [
    ['boat', 0, 12.5, 35.2], ['rack', 0, -3.6, 19], ['wreck', 0, 36, 20.5], ['boat', 0, 15, -4], ['drift', 0, 35.2, 12], ['drift', 0, 21, 35],
    ['palm', 0, 13.2, 41], ['palm', 1, 12, 42.2], ['rock', 1, 14.6, 41.8], ['bush', 0, 12, 40.6], ['palm', 2, 41.8, 14], ['palm', 0, 40.6, 13.2], ['rock', 0, 42.2, 15.4], ['bush', 1, 41.6, 12.2], ['rock', 1, 39.6, 24.2], ['rock', 0, 22, 40.4],
    ['reed', 0, -6.4, 22.6], ['reed', 1, -7.4, 21.4], ['reed', 0, -5.6, 24.2], ['reed', 1, 18.2, -6.9], ['reed', 0, 19.4, -6.2], ['reed', 1, 23.2, -7.2], ['reed', 0, 17.4, -8.4]] }),
moor: grow({ trees: ['thorn', 'rowan', 'thorn', 'fir', 'rowan'], guest: 'fir', foot: 'heather', extra: ['rock', 'stone', 'log', 'stone'], strewn: ['heather', 'tuft'], strewnKinds: 2, low: ['flower', 'tuft'], kinds: { thorn: 3, rowan: 2, fir: 2, heather: 3, rock: 2, stone: 3, tuft: 2, flower: 2 }, set: [
    ['dolmen', 0, 36.2, 15], ['dolmen', 0, 14.5, -4.4], ['peat', 0, 11, 35.6], ['peat', 0, -4.2, 12], ['post', 0, 15, 35.4], ['post', 0, -4, 20.5], ['stone', 0, 36.4, 18.4], ['stone', 1, 37.6, 19.8], ['stone', 2, 36, 21], ['post', 0, 22, -3.6],
    ['reed', 0, 11, 38.2], ['reed', 1, 15.4, 39.4], ['reed', 0, 14.2, 42.2], ['reed', 1, 38.2, 9], ['reed', 0, 41.6, 11.6], ['reed', 1, 39.8, 6.2], ['reed', 0, -5.6, 17.4], ['reed', 1, -8, 13.6], ['reed', 0, 17, -8.6], ['reed', 1, 21.6, -7.4]] }),
cliffs: grow({ trees: ['pine', 'pine', 'pine', 'stone', 'pine'], guest: 'pine', foot: 'bush', extra: ['rock', 'stone', 'rock', 'nest'], strewn: ['bush', 'tuft'], strewnKinds: 2, low: ['flower', 'tuft'], kinds: { pine: 3, bush: 2, rock: 2, stone: 2, tuft: 2, flower: 2 }, set: [
    onScreen('bridge', 0, -880, bridgeFoot), onScreen('arch', 0, 850, -935), onScreen('stack', 0, -1010, -880), onScreen('stack', 0, 1030, -850), onScreen('stack', 0, 470, -1130), onScreen('rock', 1, -770, -1035), onScreen('rock', 1, 960, -1015), onScreen('arch', 1, -760, -130),
    ['nest', 0, 7.5, 35.1], ['nest', 0, 35, 6.5], ['arch', 0, 14.5, -5], ['stone', 0, -4.4, 18], ['rock', 0, 35, 19], ['rock', 1, 18, 35.1], ['pine', 0, -4.4, 31.6], ['pine', 1, 31.4, -4.6]] }),
fells: grow({ trees: ['fir', 'fir', 'fir', 'fir', 'fir'], guest: 'birch', foot: 'bush', extra: ['rock', 'drift', 'log', 'rock'], strewn: ['drift', 'tuft'], strewnKinds: 2, low: ['flower', 'tuft'], kinds: { fir: 3, birch: 2, bush: 2, rock: 2, drift: 2, tuft: 2, flower: 2 }, groups: 46, apart: 3.5, trunks: 5, room: 1.05, set: [
    ['sledge', 0, 14.6, 35.9], ['cairn', 0, 36.4, 17], ['cairn', 0, -4.2, 11], ['sledge', 0, 22.5, -4.6], ['rock', 0, 7.6, 37.6], ['rock', 0, 36.6, 7.4], ['log', 0, -4.4, 24], ['birch', 0, 17.5, 39.6], ['birch', 1, 39.4, 16.4], ['rock', 0, 13, -4.6]] })
}
const off = (x: number, y: number): number => Math.max(-x, x - 32, -y, y - 32)
const chance = (d: Dice) => (a: number, b: number): number => a + (b - a) * d.below(10_000) / 10_000
const hypot = (x: number, y: number): number => Math.sqrt(x * x + y * y)

function grown(l: Land, seed: number): Places {
    const g = growth[l], d = new Dice(seed * 97 + 29), f = chance(d), outside: Place[] = g.set.map(([thing, kind, x, y]) => ({ thing, kind, x, y, size: 1 })), inside: Place[] = [], groups: [number, number][] = []
    const kinds = (t: Thing) => g.kinds[t] ?? 1
    // High things in front of the field stand further away, so that they hide nothing of it
    const add = (thing: Thing, kinds: number, x: number, y: number, room: number) => {
        const near = high.has(thing) ? Math.max(x, y) > 32 ? 4.2 : 3 : 2.3
        if (off(x, y) <= near || !isDry(l, x, y) || outside.some(p => hypot(p.x - x, p.y - y) < room + (p.thing === 'arch' && p.kind === 1 ? 2.6 : wide.has(p.thing) ? 0.9 : 0))) return
        const kind = d.below(kinds), size = f(0.88, 1.12)
        // Old firs behind the field, where they hide nothing of it
        outside.push({ thing, kind, x, y, size: l === 'fells' && thing === 'fir' && kind === 0 && Math.min(x, y) < 0 ? size * 1.25 : size })
    }
    for (let n = 0; n < 4000 && groups.length < g.groups; n++) {
        const x = f(-11, 43), y = f(-11, 43)
        if (off(x, y) <= 4 || off(x, y) >= 11 || groups.some(p => hypot(p[0] - x, p[1] - y) < g.apart) || !isDry(l, x, y)) continue
        groups.push([x, y])
        const t = g.trees[d.below(5)]!
        for (let k = g.trunks + d.below(4); k > 0; k--) { const now = d.below(6) === 0 ? g.guest : t, a = x + f(-2.3, 2.3), b = y + f(-2.3, 2.3); add(now, kinds(now), a, b, g.room) }
        for (let k = 0; k < 2; k++) { const a = x + f(-2.8, 2.8), b = y + f(-2.8, 2.8); add(g.foot, kinds(g.foot), a, b, 1.1) }
        const extra = g.extra[d.below(4)]!, a = x + f(-3.2, 3.2), b = y + f(-3.2, 3.2)
        add(extra, kinds(extra), a, b, 1.2)
    }
    for (let n = 0; n < 60; n++) { const x = f(-9, 41), y = f(-9, 41); add(d.below(3) === 0 ? g.strewn[0] : g.strewn[1], g.strewnKinds, x, y, 0.9) }
    for (let n = 0; n < 26; n++) {
        const x = f(0.8, 31.2), y = f(0.8, 31.2), thing = d.below(5) < 2 ? g.low[0] : g.low[1], kind = d.below(2) % kinds(thing), edge = (v: number) => Math.min(31.4, Math.max(0.6, v))
        for (let k = 1 + d.below(3); k > 0; k--) { const a = edge(x + f(-0.8, 0.8)), b = edge(y + f(-0.8, 0.8)); inside.push({ thing, kind, x: a, y: b, size: f(0.6, 0.85) }) }
    }
    return { outside, inside }
}
/** What grows there: large things only outside the field, small ones flat inside. Always the same for a land and number. */
export function places(l: Land, seed: number, times = 0): Places {
    const all = grown(l, seed)
    if (times === 0 || l !== 'vale') return all
    // What stood round the field moves out with its edge, and what stood beside it spreads along it
    const more = 2 * times, far = (v: number) => v < 0 ? v - more : v > 32 ? v + more : 16 + (v - 16) * (16 + more) / 16, moved = (p: Place): Place => ({ ...p, x: far(p.x), y: far(p.y) })
    return { outside: all.outside.map(moved), inside: all.inside.map(moved) }
}
let woods: Place[] | undefined
/** The woods far round the village, seen when the view goes out. They begin where the near ones end. */
export function country(): readonly Place[] {
    if (woods) return woods
    const g = growth.vale, d = new Dice(4711), f = chance(d), out: Place[] = []
    for (let n = 0; n < 330; n++) {
        // Along the slanted view: wide to both sides, less far up and down
        const a = f(-130, 130), b = f(-96, 160), x = (a + b) / 2, y = (b - a) / 2
        if (off(x, y) <= 13) continue
        const t = g.trees[d.below(5)]!
        for (let k = 3 + d.below(7); k > 0; k--) out.push({ thing: t, kind: d.below(g.kinds[t] ?? 1), x: x + f(-3, 3), y: y + f(-3, 3), size: f(0.9, 1.25) })
        out.push({ thing: g.foot, kind: d.below(g.kinds[g.foot] ?? 1), x: x + f(-3.4, 3.4), y: y + f(-3.4, 3.4), size: 1 })
    }
    return woods = out
}
/** The cliffs end in front in a wall that is only painted from there, so their ground stays; all others turn with the view. */
export const groundTurn = (l: Land, t: Turn): Turn => l === 'cliffs' ? new Turn() : t
/** The name for `Art`. All things are in its sheets, so nothing of them is painted here. */
export const picture = (thing: Thing, kind: number, land: Land): string => `${land}.${thing}${kind}`
