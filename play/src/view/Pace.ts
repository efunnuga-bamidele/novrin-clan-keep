// Whether what draws is too weak for the sharpness it was given. Needs no PixiJS and no page, so it can be tested.

/** Six frames one after another that each took longer than a fifth of a second. Loading alone makes one or two of them on a phone, never six. */
export class Pace {
    #slow = 0
    /** Asked once for every frame that was wanted at once. True a single time: when it is found out. */
    isTooSlow(gap: number): boolean { this.#slow = gap > 0.2 ? this.#slow + 1 : 0; return this.#slow === 6 }
}
