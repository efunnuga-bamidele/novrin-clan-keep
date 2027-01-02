import type { Files } from "./Files.ts"
import { isObject } from "./Settings.ts"

/** Why a saved file was not taken. */
export type Trouble =
    /** Renamed to `kept`; empty: it was gone. `older`: the copy that was taken instead. */
    | { is: "damaged", kept: string, older?: string }
    | { is: "newer" }
    | { is: "unreadable", why: string }
    /** The file stays where it is, and this copy was taken instead. */
    | { is: "older", name: string }

/** How a value comes out of its JSON. `from` throws on what cannot be, `isSound` says whether the rules allow it, `time` when it was played last. */
export type Form<Value> = { from(json: any): Value, isSound?(value: Value): boolean, time?(value: Value): number }

const version = 1
const stem = (file: string): string => file.replace(/\.json$/, "")
export const why = (fault: unknown): string => fault instanceof Error ? fault.message : String(fault)

/** What lies in a saved file, `{ version, content }`, after every check. */
export function opened<Value>(json: unknown, form: Form<Value>): { value: Value } | "newer" | "damaged" {
    if (!isObject(json) || !Number.isSafeInteger(json.version)) return "damaged"
    if (json.version as number > version) return "newer"
    if (json.version !== version) return "damaged"
    try {
        const value = form.from(json.content)
        return form.isSound?.(value) === false ? "damaged" : { value }
    } catch { return "damaged" }
}
export function parsed(text: string): unknown { try { return JSON.parse(text) } catch { return undefined } }

type Got<Value> = { value?: Value, trouble?: Trouble, isFree: boolean }

/** One saved file. It never overwrites what it could not read: a damaged file is renamed, one of a newer version stays and gets a neighbour. */
export class Shelf<Value> {
    static readonly version = version
    readonly name: string
    private readonly files: Files
    private readonly form: Form<Value>
    /** Seconds since 1970. */
    private readonly now: () => number
    /** How many older copies are kept. */
    private readonly copies: number
    private place: string | undefined
    private lastCopy: number | undefined
    /** A newer file beside the one that was loaded. It gets a name of its own before the first save, so that nothing ever takes its place. */
    private newer: string | undefined
    constructor(files: Files, name: string, form: Form<Value>, now: () => number, copies = 0) { this.files = files; this.name = name; this.form = form; this.now = now; this.copies = copies }
    /** Where this version saves. Undefined: nothing can be saved safely. */
    get file(): string | undefined { return this.place }
    /** Copies belong to one file: `village.json`, or what this version keeps beside a file that is not its own. */
    private older(n: number, file: string): string { return `${stem(file)} older ${n}.json` }
    private copiesOf(files: string[]): string[] { return files.flatMap(f => Array.from({ length: this.copies }, (_, n) => this.older(n + 1, f))) }

    /** Reads the file, and decides where to save from now on. `newer`: what was played beside it while it could not be read. Until something is saved, the next start finds both again. */
    async load(): Promise<{ value?: Value, troubles: Trouble[], newer?: Value }> {
        const own = `${this.name}.json`, beside = `${this.name} v${version}.json`, first = await this.read(own)
        if (first.value !== undefined) {
            this.place = own
            const time = this.form.time, other = time && await this.peek(beside)
            if (!time || other === undefined || time(other) <= time(first.value)) return { value: first.value, troubles: [] }
            this.newer = beside
            return { value: first.value, troubles: [], newer: other }
        }
        if (first.trouble && !first.isFree) {
            // It stays as it is; this version has a file of its own beside it
            const second = await this.read(beside), t = first.trouble
            this.place = second.isFree ? beside : undefined
            if (second.value === undefined && second.isFree) {
                for (const name of this.copiesOf([beside, own])) {
                    const value = await this.peek(name)
                    if (value !== undefined) return { value, troubles: [t, second.trouble?.is === "damaged" ? { is: "damaged", kept: second.trouble.kept, older: name } : { is: "older", name }] }
                }
            }
            return { value: second.value, troubles: second.trouble ? [t, second.trouble] : [t] }
        }
        this.place = own
        // Gone or damaged. What this version kept beside a newer file, or an older copy, is better than nothing
        for (const name of [beside, ...this.copiesOf([own, beside])]) {
            const value = await this.peek(name)
            if (value !== undefined) return { value, troubles: [{ is: "damaged", kept: first.trouble?.is === "damaged" ? first.trouble.kept : "", older: name }] }
        }
        return { troubles: first.trouble ? [first.trouble] : [] }
    }
    /** Reads without touching anything. */
    private async peek(name: string): Promise<Value | undefined> {
        const text = await this.files.read(name).catch(() => undefined), got = text === undefined ? "damaged" : opened(parsed(text), this.form)
        return typeof got === "object" ? got.value : undefined
    }
    /** `isFree`: the place may be written to. */
    private async read(name: string): Promise<Got<Value>> {
        let text: string | undefined
        try { text = await this.files.read(name) } catch (e) { return { trouble: { is: "unreadable", why: why(e) }, isFree: false } }
        if (text === undefined) return { isFree: true }
        const got = opened(parsed(text), this.form)
        if (got === "newer") return { trouble: { is: "newer" }, isFree: false }
        if (got !== "damaged") return { value: got.value, isFree: true }
        try {
            // The new name is the shell's choice: it is the one that was not there before
            const before = new Set(await this.files.list())
            await this.files.setAside(name)
            const after = await this.files.list()
            if (!after.includes(name)) return { trouble: { is: "damaged", kept: after.find(n => !before.has(n)) ?? name }, isFree: true }
        } catch { /* The same as if it still lay there */ }
        return { trouble: { is: "unreadable", why: "It is damaged and cannot be renamed." }, isFree: false }
    }

    /** The file as it will be. What changes in the value later does not reach it. */
    text(value: Value): string { return JSON.stringify({ version, content: value }) }
    async save(value: Value): Promise<void> { await this.write(this.text(value)) }
    /** Writes what `text` made. */
    async write(text: string): Promise<void> {
        const file = this.safe()
        // If it cannot be renamed, nothing is saved yet: the next failed read would write over it
        if (this.newer !== undefined) { await this.files.setAside(this.newer); this.newer = undefined }
        await this.keepCopy(file)
        await this.files.write(file, text)
    }
    private safe(): string { if (this.place === undefined) throw new Error("There is no place where it can be saved safely."); return this.place }
    /**
     * Before the first change after a start, and then at most every ten minutes, the file as it was moves one place back. Copies younger than ten minutes are left alone.
     * The shells tell no dates of files, so each copy says when it was made: `kept`, which the Mac does not mind.
     */
    private async keepCopy(file: string): Promise<void> {
        const now = this.now()
        if (this.copies === 0 || (this.lastCopy !== undefined && Math.abs(now - this.lastCopy) <= 600)) return
        this.lastCopy = now
        try {
            const text = await this.files.read(file)
            if (!text?.startsWith("{")) return
            const made = /^\{"kept":(\d+),/.exec(await this.files.read(this.older(1, file)) ?? "")
            if (made && Math.abs(now - Number(made[1])) < 600) return
            // From the oldest on: whenever this stops, no copy is lost but the last
            for (let n = this.copies; n > 1; n--) {
                const old = await this.files.read(this.older(n - 1, file))
                if (old !== undefined) await this.files.write(this.older(n, file), old)
            }
            await this.files.write(this.older(1, file), `{"kept":${Math.trunc(now)},${text.slice(1)}`)
        } catch { /* The file itself matters more than its copies */ }
    }
    /** Another village comes in its place: the file as it is stays under another name, which is the answer. Undefined: there is none yet. */
    async keepOld(): Promise<string | undefined> {
        const file = this.safe(), text = await this.files.read(file)
        if (text === undefined) return undefined
        const names = new Set(await this.files.list())
        let n = 1
        while (names.has(`${stem(file)} before import ${n}.json`)) n++
        const kept = `${stem(file)} before import ${n}.json`
        await this.files.write(kept, text)
        return kept
    }
}
