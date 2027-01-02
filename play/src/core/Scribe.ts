import type { Shelf } from "./Shelf.ts"

/** Work on the files, one after the other. */
export class Desk {
    private last: Promise<unknown> = Promise.resolve()
    run<T>(work: () => Promise<T>): Promise<T> {
        const mine = this.last.then(work)
        this.last = mine.catch(() => {})
        return mine
    }
    /** Nothing waits any more, also not what came while this waited. */
    async finish(): Promise<void> { for (let l; l !== this.last;) { l = this.last; await l } }
}

/** Writes a file without holding up the page. Scribes with the same desk write one after the other; of several states that wait only the newest is written. */
export class Scribe<Value> {
    private readonly shelf: Shelf<Value>
    private readonly desk: Desk
    private next: { text: string, isSecond: boolean } | undefined
    /** Undefined: it is on the disk. After a fault the same state is tried once more, and told again. */
    onWritten: ((fault: Error | undefined) => void) | undefined
    constructor(shelf: Shelf<Value>, desk: Desk) { this.shelf = shelf; this.desk = desk }

    /** The value as it is now, whatever happens to it afterwards. */
    save(value: Value): void { this.put(this.shelf.text(value), false) }
    private put(text: string, isSecond: boolean): void {
        this.next = { text, isSecond }
        void this.desk.run(() => this.flush())
    }
    /** Only at the desk: writes what waits now. The answer is the fault. */
    async flush(): Promise<Error | undefined> {
        const mine = this.next
        if (!mine) return undefined
        this.next = undefined
        let fault: Error | undefined
        try { await this.shelf.write(mine.text) } catch (e) { fault = e instanceof Error ? e : new Error(String(e)) }
        this.onWritten?.(fault)
        // Whatever is newer has its own turn
        if (fault && !mine.isSecond && !this.next) this.put(mine.text, true)
        return fault
    }
    /** Something else took the place of what waits. */
    drop(): void { this.next = undefined }
}
