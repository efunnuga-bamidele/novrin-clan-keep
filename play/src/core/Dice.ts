const all = 0xFFFF_FFFF_FFFF_FFFFn

/** SplitMix64. The same start number gives the same numbers everywhere, which the villages without end need: never change it. */
export class Dice {
    private state: bigint
    constructor(start: bigint | number) { this.state = BigInt.asUintN(64, BigInt(start)) }
    copy(): Dice { return new Dice(this.state) }

    next(): bigint {
        this.state = (this.state + 0x9E37_79B9_7F4A_7C15n) & all
        let z = this.state
        z = ((z ^ (z >> 30n)) * 0xBF58_476D_1CE4_E5B9n) & all
        z = ((z ^ (z >> 27n)) * 0x94D0_49BB_1331_11EBn) & all
        return z ^ (z >> 31n)
    }
    /** 0 ..< count */
    below(count: number): number { return Number((this.next() * BigInt(count)) >> 64n) }
    shuffle<T>(list: T[]): void {
        for (let i = list.length - 1; i > 0; i--) { const j = this.below(i + 1), t = list[i]; list[i] = list[j]; list[j] = t }
    }
}
