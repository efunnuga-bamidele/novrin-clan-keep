// `KeepView.swift` and `Turn.swift`. One difference: y of a screen place goes DOWN here, as in PixiJS and Canvas; on the Mac it goes up.
export interface Point { x: number; y: number }

/** The field seen at an angle: x goes to the lower right, y to the lower left, z up. One square is 64 wide and 32 high. */
export const Iso = {
    half: 32, quarter: 16,
    point(x: number, y: number, z = 0): Point { return { x: (x - y) * 32, y: (x + y) * 16 - z * 32 } },
    /** The place on the ground, in squares. */
    ground(p: Point): Point { const a = p.x / 32, b = p.y / 16; return { x: (a + b) / 2, y: (b - a) / 2 } },
    /** Half the width of a circle on the ground; it is half as high. */
    round(r: number): number { return r * 32 * Math.SQRT2 },
}

/** How far the view is turned: 0 to 3 quarters clockwise round the middle of the land. Rules and saved villages never know of it. */
export class Turn {
    /** The land grows by the same on all sides, so this stays its middle. */
    static readonly middle = 16
    /** Which neighbours there are: bit n for the n-th of these. */
    static readonly beside: readonly (readonly [number, number])[] = [[-1, 0], [1, 0], [0, -1], [0, 1]]
    static readonly around: readonly (readonly [number, number])[] = [[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1]]
    readonly n: number
    constructor(n = 0) { this.n = ((n % 4) + 4) % 4 }
    /** Undoes this one. */
    get back(): Turn { return new Turn(-this.n) }
    adding(quarters: number): Turn { return new Turn(this.n + quarters) }
    /** What ran along x runs along y. */
    get swaps(): boolean { return this.n % 2 === 1 }

    direction(x: number, y: number): [number, number] { return this.#turned(x, y, 0) }
    point(x: number, y: number): [number, number] { return this.#turned(x, y, 2 * Turn.middle) }
    /** The corner of a footprint that is the furthest away, from its first square. */
    corner(x: number, y: number, size = 1): [number, number] { return this.#turned(x, y, 2 * Turn.middle - size) }
    /** Where a place of the land is seen. */
    screen(x: number, y: number, z = 0): Point { const p = this.point(x, y); return Iso.point(p[0], p[1], z) }
    four(m: number): number { return this.#mask(m, Turn.beside) }
    eight(m: number): number { return this.#mask(m, Turn.around) }

    #turned(x: number, y: number, all: number): [number, number] {
        switch (this.n) { case 1: return [all - y, x]; case 2: return [all - x, all - y]; case 3: return [y, all - x]; default: return [x, y] }
    }
    #mask(m: number, all: readonly (readonly [number, number])[]): number {
        if (this.n === 0) return m
        let out = 0
        for (let i = 0; i < all.length; i++) {
            if ((m & 1 << i) === 0) continue
            const [x, y] = this.direction(all[i]![0], all[i]![1])
            out |= 1 << all.findIndex(a => a[0] === x && a[1] === y)
        }
        return out
    }
}

/** The dashed line of a ring on the ground, `w` wide to each side and half as high: 14 drawn and 10 left out. As on the Mac it begins at the right and goes up the screen. */
export function dashedRing(w: number, moveTo: (x: number, y: number) => void, lineTo: (x: number, y: number) => void): void {
    const steps = Math.ceil(w * 2)
    let way = 0, x = w, y = 0
    moveTo(x, y)
    for (let n = 1; n <= steps; n++) {
        const a = n / steps * 2 * Math.PI, toX = Math.cos(a) * w, toY = -Math.sin(a) * w / 2, far = Math.hypot(toX - x, toY - y)
        // A dash begins and ends where it must, not at the next step
        for (let at = 0; at < far;) {
            const along = (way + at) % 24, isOn = along < 14, go = Math.min((isOn ? 14 : 24) - along, far - at)
            at = go < 1e-9 ? at + 1e-9 : at + go
            const u = Math.min(1, at / far)
            if (isOn) lineTo(x + (toX - x) * u, y + (toY - y) * u); else moveTo(x + (toX - x) * u, y + (toY - y) * u)
        }
        way += far; x = toX; y = toY
    }
}
