// When the field needs frames. Needs no PixiJS and no page, so it can be tested.

/** What was asked for gets its frame, however late that comes: where the processor draws, one may take seconds, and the moment it was wanted for is long over then. */
export class Awake {
    #until = 0; #isOwed = false
    /** For this moment, in seconds, and for one frame at least. */
    wake(now: number, seconds: number): void { this.#until = Math.max(this.#until, now + seconds); this.#isOwed = true }
    /** Asked once for every frame: whether it is to be drawn. */
    takes(now: number): boolean { const is = this.#isOwed || now < this.#until; this.#isOwed = false; return is }
}
