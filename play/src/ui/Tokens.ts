// The drawings of `TokenArt` (`GameUI.swift`) as paths, a hundred units wide and high, and the measures of letters. No page is needed, so tests can read them.
export const tokens = ['stone', 'honey', 'crews', 'time', 'build', 'troops', 'smithy', 'land', 'plan', 'defence', 'village', 'raids', 'battles', 'learn', 'festival', 'settings', 'star', 'trade', 'country', 'people', 'joy', 'speed', 'power', 'coin', 'more'] as const
export type Token = typeof tokens[number]
/** The emblem of a page. */
export const tokenOf = (page: string): Token => page === 'festivals' ? 'festival' : (['trade', 'country', 'raids', 'battles', 'learn', 'settings'] as const).find(t => t === page) ?? 'village'

/** One stroke of the pen: a piece (`fill` from above to below, with a dark line round it), a flat colour, or only a line. */
export interface Mark { d: string; fill?: readonly [string, string]; flat?: string; line?: string; width?: number | 'pen'; alpha?: number }
type Spot = readonly [number, number]
/** A path's letter with its points, or the radius of a quarter round before its point. */
type Step = readonly [string, ...Spot[]] | readonly ['A', number, Spot]
type Path = Step[]

const hex = (n: number) => `#${n.toString(16).padStart(6, '0')}`, ink = '#24140b', r2 = (n: number) => Math.round(n * 100) / 100
const text = (p: Path) => p.map(s => s[0] === 'A' ? `A${r2(s[1] as number)} ${r2(s[1] as number)} 0 0 1 ${(s[2] as Spot).map(r2).join(' ')}` : s[0] + (s.slice(1) as Spot[]).map(q => `${r2(q[0])} ${r2(q[1])}`).join(' ')).join('')
const poly = (v: Spot[]): Path => [...v.map((p, n): Step => [n ? 'L' : 'M', p]), ['Z']]
function round(x: number, y: number, w: number, h: number, corner: number): Path {
    const r = Math.min(corner, w / 2, h / 2), a = x + w, b = y + h
    return [['M', [x + r, y]], ['L', [a - r, y]], ['A', r, [a, y + r]], ['L', [a, b - r]], ['A', r, [a - r, b]], ['L', [x + r, b]], ['A', r, [x, b - r]], ['L', [x, y + r]], ['A', r, [x + r, y]], ['Z']]
}
const disc = (x: number, y: number, r: number): Path => [['M', [x, y - r]], ['A', r, [x, y + r]], ['A', r, [x, y - r]], ['Z']]
/** The points themselves are turned, so the light still comes from above. */
function turned(p: Path, degrees: number, x: number, y: number): Path {
    const a = degrees * Math.PI / 180, c = Math.cos(a), s = Math.sin(a), at = ([u, v]: Spot): Spot => [x + (u - x) * c - (v - y) * s, y + (u - x) * s + (v - y) * c]
    return p.map(q => q[0] === 'A' ? ['A', q[1] as number, at(q[2] as Spot)] : [q[0], ...(q.slice(1) as Spot[]).map(at)] as Step)
}
const shieldPath = (x: number, y: number, w: number, h: number, isHalf = false): Path => {
    const at = (a: number, b: number): Spot => [x + w * a, y + h * b], right: Path = [['M', at(0.5, 0)], ['Q', at(0.74, 0.13), at(1, 0.12)], ['C', at(1.02, 0.6), at(0.86, 0.85), at(0.5, 1)]]
    return isHalf ? [...right, ['Z']] : [...right, ['C', at(0.14, 0.85), at(-0.02, 0.6), at(0, 0.12)], ['Q', at(0.26, 0.13), at(0.5, 0)], ['Z']]
}
export const ShieldShape = (x: number, y: number, w: number, h: number): string => text(shieldPath(x, y, w, h))
const ring = (n: number, r: (k: number) => number, shift: number, x = 50, y = 50): Path => poly(Array.from({ length: n }, (_, k): Spot => { const a = (k + shift) * 2 * Math.PI / n; return [x + r(k) * Math.cos(a), y + r(k) * Math.sin(a)] }))
const star = (x: number, y: number, r: number) => ring(10, k => k % 2 === 0 ? r : r * 0.5, -2.5, x, y)
const wood: [number, number] = [0xD5924F, 0x8C5226], gold: [number, number] = [0xFFDB73, 0xCB8418], teal: [number, number] = [0x3ED0BE, 0x0D7A70], clay: [number, number] = [0xFF9A72, 0xC7452A]

class TokenPen {
    readonly marks: Mark[] = []
    /** A piece with a dark line round it, light above and shade below. */
    put(p: Path, [light, shade]: readonly [number, number]): void { this.marks.push({ d: text(p), fill: [hex(light), hex(shade)], line: ink, width: 'pen' }) }
    flat(p: Path, k: number, alpha = 1): void { this.marks.push({ d: text(p), flat: hex(k), alpha }) }
    stroke(p: Path, line: string, width: number | 'pen', alpha = 1): void { this.marks.push({ d: text(p), line, width, alpha }) }
    block(x: number, y: number, a: number, h: number): void {
        const d = a * 0.52
        this.put(poly([[x - a, y], [x, y - d], [x + a, y], [x + a, y + h], [x, y + h + d], [x - a, y + h]]), [0xB9AD96, 0xB9AD96])
        this.flat(poly([[x - a, y], [x, y + d], [x, y + h + d], [x - a, y + h]]), 0xDCCFB4); this.flat(poly([[x + a, y], [x, y + d], [x, y + h + d], [x + a, y + h]]), 0xA39376)
        this.flat(poly([[x - a, y], [x, y - d], [x + a, y], [x, y + d]]), 0xFFF8E8)
    }
    hammer(x: number, y: number, k: number, turn: number): void {
        this.put(turned(round(x - 5 * k, y, 10 * k, 52 * k, 4 * k), turn, x, y), wood)
        this.put(turned(round(x - 23 * k, y - 13 * k, 46 * k, 25 * k, 6 * k), turn, x, y), [0xF6EEDD, 0xA99C86])
        this.flat(turned(round(x - 7 * k, y - 13 * k, 14 * k, 25 * k, 1), turn, x, y), 0xF0B53D)
    }
    spear(x: number, y: number, turn: number): void {
        this.put(turned(round(x - 3.5, y, 7, 84, 3), turn, x, y), wood)
        this.put(turned(poly([[x, y - 14], [x + 9, y + 4], [x, y + 13], [x - 9, y + 4]]), turn, x, y), [0xFFFFFF, 0xA9B9BC])
    }
    sword(turn: number): void {
        const t = (p: Path) => turned(p, turn, 50, 52)
        this.put(t(round(45.5, 72, 9, 24, 4)), wood)
        this.put(t(poly([[50, -6], [58, 8], [57, 68], [43, 68], [42, 8]])), [0xFFFFFF, 0xA9B9BC])
        this.flat(t(poly([[50, 2], [53, 9], [52, 66], [50, 66]])), 0x7F9298, 0.6)
        this.put(t(round(33, 66, 34, 9, 4)), gold)
    }
    draw(t: Token): void {
        const put = this.put.bind(this), flat = this.flat.bind(this), stroke = this.stroke.bind(this)
        switch (t) {
            case 'village':
                put(poly([[50, 1], [76, 8], [50, 16]]), clay); put(round(47, 1, 6, 22, 2), wood)
                put(poly([[5, 62], [5, 52], [17, 52], [17, 60], [83, 60], [83, 52], [95, 52], [95, 62], [95, 93], [5, 93]]), [0xF3E5C6, 0xB7A57F])
                put(round(28, 42, 44, 51, 2), [0xFFF8E6, 0xD3BF96]); put(poly([[50, 17], [80, 44], [76, 51], [24, 51], [20, 44]]), teal)
                put(round(41, 64, 18, 29, 9), [0x9C6133, 0x5E3417])
                for (const x of [11, 79]) flat(round(x, 72, 10, 5, 2), 0x8D7A57)
                break
            case 'raids': put(shieldPath(19, 12, 62, 76), [0xF58B62, 0xA83820]); this.sword(-45); this.sword(45); break
            case 'battles':
                put(disc(50, 50, 45), gold); put(disc(50, 50, 34), [0x35BFB0, 0x0A5B55])
                put(poly([[41, 31], [41, 69], [71, 50]]), [0xFFFFFF, 0xE2D3B0]); put(poly([[2, 30], [30, 34], [14, 56]]), clay); break
            case 'learn':
                put(poly([[4, 22], [96, 22], [96, 88], [4, 88]]), [0xF58B62, 0xA83820])
                for (const m of [1, -1]) {
                    put([['M', [50, 24]], ['C', [50 + 10 * m, 12], [50 + 26 * m, 10], [50 + 40 * m, 15]], ['L', [50 + 40 * m, 77]], ['C', [50 + 26 * m, 72], [50 + 10 * m, 74], [50, 86]], ['Z']], [0xFFFBEF, 0xDCC595])
                    for (const y of [34, 47, 60]) flat(round(m > 0 ? 59 : 19, y, 22, 5, 2), 0x8C5A2B, 0.75)
                }
                break
            case 'festival':
                put(star(50, 64, 33), [0xFFE58A, 0xE8911A]); stroke([['M', [2, 10]], ['Q', [50, 34], [98, 10]]], ink, 'pen')
                for (const [x, y, k] of [[6, 11, teal], [38, 20, clay], [70, 11, teal]] as const) put(poly([[x, y], [x + 24, y], [x + 12, y + 27]]), k)
                break
            case 'settings': put(ring(32, n => n % 4 < 2 ? 46 : 34, -0.5), [0xDCE6E8, 0x6F828B]); put(disc(50, 50, 16), gold); flat(disc(50, 50, 7), 0x24140B); break
            case 'trade':
                put(poly([[6, 48], [40, 34], [74, 48], [74, 82], [40, 96], [6, 82]]), wood); flat(poly([[6, 48], [40, 34], [74, 48], [40, 62]]), 0xF0C078); flat(round(37, 60, 6, 35, 1), 0x5E3417, 0.6)
                put(disc(70, 30, 27), [0xFFE58A, 0xD98A17]); put(disc(70, 30, 17), [0xFFD04F, 0xE8A42A]); flat(round(67, 20, 6, 20, 3), 0x9A5A0C); break
            case 'country':
                put(poly([[4, 22], [34, 12], [66, 22], [96, 12], [96, 80], [66, 90], [34, 80], [4, 90]]), [0xC6E07C, 0x7FAE43]); flat(poly([[34, 12], [66, 22], [66, 90], [34, 80]]), 0x5E9431, 0.35)
                stroke([['M', [12, 74]], ['C', [34, 40], [58, 92], [88, 60]]], '#2f93b5', 9)
                put([['M', [62, 62]], ['C', [28, 30], [38, 6], [62, 6]], ['C', [86, 6], [96, 30], [62, 62]], ['Z']], clay); flat(disc(62, 26, 9), 0xFFF8E8); break
            case 'people':
                for (const [x, y, k, c] of [[67, 30, 0.85, [0xFFB98A, 0xC7452A]], [36, 36, 1, teal]] as [number, number, number, [number, number]][]) {
                    put([['M', [x - 30 * k, 96]], ['C', [x - 30 * k, y + 14 * k], [x + 30 * k, y + 14 * k], [x + 30 * k, 96]], ['Z']], c); put(disc(x, y, 19 * k), [0xFFE0BD, 0xDFA070])
                }
                break
            case 'joy': put(disc(50, 50, 45), [0xFFE58A, 0xF0A62A]); flat(disc(35, 42, 6), 0x24140B); flat(disc(65, 42, 6), 0x24140B); stroke([['M', [27, 58]], ['Q', [50, 88], [73, 58]]], ink, 8); break
            case 'speed': put(ring(32, n => n % 4 < 2 ? 46 : 35, -0.5), [0xB7E3DC, 0x4F8F88]); put(disc(50, 50, 21), [0xFFF8E8, 0xD3BF96]); flat(poly([[46, 50], [50, 30], [54, 50]]), 0xC7452A); break
            case 'power': put(poly([[58, 2], [16, 56], [44, 56], [36, 98], [84, 38], [54, 38]]), [0xFFF08A, 0xF0A01C]); break
            case 'coin': put(disc(50, 50, 45), [0xFFE58A, 0xD98A17]); put(disc(50, 50, 31), [0xFFD04F, 0xE8A42A]); flat(round(45, 32, 10, 36, 4), 0x9A5A0C); break
            case 'more': for (const x of [18, 50, 82]) put(disc(x, 52, 14), gold); break
            case 'star': put(star(50, 53, 47), [0xFFE58A, 0xE8911A]); flat(star(50, 50, 22), 0xFFFFFF, 0.35); break
            case 'stone': this.block(29, 50, 22, 23); this.block(71, 50, 22, 23); this.block(50, 25, 22, 21); break
            case 'honey':
                put([['M', [50, 5]], ['C', [56, 26], [84, 40], [84, 62]], ['C', [84, 106], [16, 106], [16, 62]], ['C', [16, 40], [44, 26], [50, 5]], ['Z']], [0xFFDC6E, 0xE78A12])
                flat(ring(6, () => 19, 0.5, 50, 62), 0xB65F08, 0.55); stroke([['M', [28, 62]], ['Q', [27, 46], [42, 30]]], '#fff', 7, 0.85); break
            case 'land':
                put(poly([[50, 26], [96, 50], [50, 74], [4, 50]]), [0xB4DC62, 0x5E9431]); flat(poly([[50, 36], [77, 50], [50, 64], [23, 50]]), 0xF6E7B4, 0.55)
                for (const [y, n] of [[1, 1], [99, -1]] as const) put(poly([[50, y], [65, y + 17 * n], [55, y + 17 * n], [55, y + 30 * n], [45, y + 30 * n], [45, y + 17 * n], [35, y + 17 * n]]), gold)
                break
            case 'crews': this.hammer(62, 32, 1.12, 42); break
            case 'time':
                put(poly([[24, 14], [76, 14], [72, 32], [55, 50], [72, 68], [76, 86], [24, 86], [28, 68], [45, 50], [28, 32]]), [0xE9FBF6, 0x9CCFC8])
                flat(poly([[32, 30], [68, 30], [50, 48]]), 0xEFA528); flat(poly([[50, 62], [70, 84], [30, 84]]), 0xEFA528); put(round(16, 6, 68, 12, 5), wood); put(round(16, 82, 68, 12, 5), wood); break
            case 'build':
                put(poly([[18, 46], [68, 46], [68, 90], [18, 90]]), [0xFFF4DC, 0xCDB88F]); put(round(33, 62, 20, 28, 9), [0x9C6133, 0x5E3417]); put(poly([[43, 8], [82, 46], [76, 56], [10, 56], [4, 46]]), teal)
                stroke([['M', [22, 42]], ['L', [43, 21]], ['L', [64, 42]]], '#fff', 5, 0.4); this.hammer(82, 54, 0.66, 32); break
            case 'troops':
                this.spear(16, 18, -38); this.spear(84, 18, 38)
                put([['M', [50, 26]], ['C', [50, 8], [62, 0], [74, 2]], ['C', [80, 14], [70, 26], [62, 30]], ['Z']], [0x45D6C4, 0x0D7A70])
                put([['M', [22, 60]], ['C', [22, 12], [78, 12], [78, 60]], ['L', [76, 90]], ['L', [58, 94]], ['L', [58, 66]], ['L', [42, 66]], ['L', [42, 94]], ['L', [24, 90]], ['Z']], [0xFBF7EC, 0x9DA6A4])
                put(round(18, 53, 64, 13, 5), gold); flat(round(43, 67, 14, 20, 2), 0x24140B); put(round(46, 53, 8, 30, 3), gold); break
            case 'smithy':
                put(poly([[4, 50], [26, 46], [92, 46], [92, 58], [70, 70], [66, 78], [80, 92], [24, 92], [38, 78], [34, 68], [16, 62]]), [0x8FA3AC, 0x3D4B55]); flat(poly([[30, 48], [90, 48], [90, 53], [30, 53]]), 0xFFFFFF, 0.55)
                this.hammer(42, 24, 0.86, -62)
                for (const [x, y] of [[14, 30], [24, 12], [8, 12]] as const) put(poly([[x, y - 7], [x + 6, y], [x, y + 7], [x - 6, y]]), [0xFFE58A, 0xF08A1C])
                break
            case 'plan':
                put(round(13, 16, 74, 68, 4), [0xFFF4DA, 0xDCC595])
                for (const [x, y, k] of [[24, 30, 0x1FA294], [58, 30, 0xE06A3A], [24, 56, 0xE06A3A], [58, 56, 0x1FA294]] as const) flat(round(x, y, 18, 15, 3), k)
                stroke(round(44, 42, 12, 16, 2), '#8c5a2b', 4); put(round(6, 7, 88, 15, 7), [0xFFFBEF, 0xC9AE78]); put(round(6, 78, 88, 15, 7), [0xFFFBEF, 0xC9AE78]); break
            case 'defence':
                put(poly([[4, 30], [4, 12], [20, 12], [20, 22], [34, 22], [34, 12], [66, 12], [66, 22], [80, 22], [80, 12], [96, 12], [96, 30], [96, 74], [4, 74]]), [0xFFF4DC, 0xB7A57F])
                for (const [x, y] of [[8, 40], [82, 50], [8, 60]] as const) flat(round(x, y, 12, 5, 2), 0x8D7A57)
                put(shieldPath(20, 24, 60, 72), [0xFFDF83, 0xC07C14]); flat(shieldPath(28, 33, 44, 54), 0x139285); flat(shieldPath(28, 33, 44, 54, true), 0xF5EAD3); put(disc(50, 56, 8), [0xFFE591, 0xD08D1E])
        }
    }
}
const drawn = new Map<Token, readonly Mark[]>()
export function marksOf(t: Token): readonly Mark[] {
    let m = drawn.get(t)
    if (!m) { const pen = new TokenPen(); pen.draw(t); drawn.set(t, m = pen.marks) }
    return m
}

/** How wide heavy letters are, in their own size, with 8 % to spare for other systems' letters. */
export function ems(words: string): number {
    let n = 0
    for (const c of words) n += /[iljI.,:;'| !]/.test(c) ? 0.34 : /[mwMW%]/.test(c) ? 0.95 : /[ftr/()-]/.test(c) ? 0.46 : /[A-Z]/.test(c) ? 0.74 : 0.63
    return n * 1.08
}
/** The larger of the coins' jumps: what comes in by itself does not count. */
export const isWorthAPulse = (from: number, to: number, flow: number): boolean => to - from > Math.max(3, flow / 20)
