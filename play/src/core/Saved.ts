import type { Files } from "./Files.ts"
import { Realm } from "./Realm.ts"
import { Desk, Scribe } from "./Scribe.ts"
import { Chronicle, isObject, isWhole, Settings } from "./Settings.ts"
import { opened, parsed, Shelf, type Form, type Trouble } from "./Shelf.ts"

const forms = {
    village: { from: Realm.from, isSound: r => r.isSound && (!r.raid || isWhole(r.raid.replay)), time: r => r.playedLast } as Form<Realm>,
    replays: { from: Chronicle.from, isSound: c => c.isSound } as Form<Chronicle>,
    settings: { from: Settings.from } as Form<Settings>,
}
const app = "Novrin Clan Keep", carry = 1

/** What came in one file from another device. Undefined: the file did not hold it, and what is here stays. */
export type Carried = { readonly realm: Realm, readonly chronicle?: Chronicle, readonly settings?: Settings }
/** Why a file cannot be imported. The message is for the player. */
export class NotCarried extends Error {
    readonly is: "large" | "damaged" | "newer"
    constructor(is: NotCarried["is"]) {
        super({ large: "This file is too large to be a village.", damaged: "This file holds no village, or it is damaged.", newer: "This village was saved by a newer version of the app." }[is])
        this.is = is
    }
}

/** The three files of the player, as on the Mac: `village.json`, `replays.json`, `settings.json`. */
export class Saved {
    /** Characters of a file that is imported; the shells write no more than that either. */
    static readonly most = 20 * 1024 * 1024
    private readonly desk = new Desk()
    private readonly villages: Shelf<Realm>
    private readonly chronicles: Shelf<Chronicle>
    private readonly choices: Shelf<Settings>
    readonly village: Scribe<Realm>
    readonly replays: Scribe<Chronicle>
    readonly settings: Scribe<Settings>
    /** `now`: seconds since 1970. */
    constructor(files: Files, now: () => number) {
        this.villages = new Shelf(files, "village", forms.village, now, 3)
        this.chronicles = new Shelf(files, "replays", forms.replays, now)
        this.choices = new Shelf(files, "settings", forms.settings, now)
        this.village = new Scribe(this.villages, this.desk); this.replays = new Scribe(this.chronicles, this.desk); this.settings = new Scribe(this.choices, this.desk)
    }
    /** Once at the start, before anything is saved. A value that is undefined begins anew. */
    load(): Promise<{ village: { value?: Realm, troubles: Trouble[], newer?: Realm }, replays: { value?: Chronicle, troubles: Trouble[] }, settings: { value?: Settings, troubles: Trouble[] } }> {
        return this.desk.run(async () => ({ village: await this.villages.load(), replays: await this.chronicles.load(), settings: await this.choices.load() }))
    }
    /** Everything that was given before is on the disk, or its fault is told. */
    finish(): Promise<void> { return this.desk.finish() }

    // MARK: From one device to another

    /** One file that holds the three by their names, each as it is saved. */
    exported(realm: Realm, chronicle: Chronicle, settings: Settings): string {
        const whole = (content: unknown) => ({ version: Shelf.version, content })
        return JSON.stringify({ app, carry, files: { "village.json": whole(realm), "replays.json": whole(chronicle), "settings.json": whole(settings) } })
    }
    /** Checks everything and changes nothing. Takes what `exported` makes, and a `village.json` by itself, from the Mac. Throws `NotCarried`. */
    static carried(text: string): Carried {
        if (text.length > Saved.most) throw new NotCarried("large")
        const json = parsed(text)
        if (!isObject(json)) throw new NotCarried("damaged")
        let files: Record<string, unknown> = { "village.json": json }
        if (Object.hasOwn(json, "files")) {
            if (json.app !== app || !Number.isSafeInteger(json.carry) || json.carry as number < carry) throw new NotCarried("damaged")
            if (json.carry as number > carry) throw new NotCarried("newer")
            if (!isObject(json.files)) throw new NotCarried("damaged")
            files = json.files
        }
        const take = <Value>(name: string, form: Form<Value>): Value | undefined => {
            if (!Object.hasOwn(files, name)) return undefined
            const got = opened(files[name], form)
            if (typeof got === "string") throw new NotCarried(got)
            return got.value
        }
        const realm = take("village.json", forms.village), chronicle = take("replays.json", forms.replays), settings = take("settings.json", forms.settings)
        if (!realm) throw new NotCarried("damaged")
        return { realm, chronicle, settings }
    }
    /**
     * Puts what was carried in the place of what is here. What is here is first brought to the disk and kept as “village before import 1.json”.
     * If this fails, the old village stays. Until it is done, the page goes on with the old one and may save it; right after, it must take the new.
     */
    replace(c: Carried): Promise<void> {
        const text = this.villages.text(c.realm)
        return this.desk.run(async () => {
            const fault = await this.village.flush() ?? (c.chronicle && await this.replays.flush())
            if (fault) throw fault
            await this.villages.keepOld()
            if (c.chronicle) await this.chronicles.keepOld()
            await this.villages.write(text)
            // From here on the new village counts: what was given of the old one meanwhile is not written any more
            this.village.drop()
            if (c.chronicle) this.replays.save(c.chronicle)
            if (c.settings) this.settings.save(c.settings)
        })
    }
}
