// Writes test/demo/demo/village.json, the village of `window.demo`: node tools/demo.ts
// It is kept in git, since Windows and Android are packed without this tool. Only their test builds take it along.
import { mkdirSync, readFileSync, writeFileSync } from "node:fs"
import { Chronicle, Settings } from "../src/core/Settings.ts"
import { Realm, Refused, type RealmJSON } from "../src/core/Realm.ts"
import { Troop } from "../src/core/Rules.ts"
import { Saved } from "../src/core/Saved.ts"

const at = (f: string) => new URL(`../test/${f}`, import.meta.url), book: { name: string, start: Record<string, unknown> }[] = JSON.parse(readFileSync(at("golden/realms.json"), "utf8"))
// Without `seen`, time begins when it is opened
const start: Record<string, unknown> = {}, base: Record<string, unknown> = {}
for (const [k, v] of Object.entries(book.find(b => b.name === "country")!.start)) if (k.startsWith("base.")) base[k.slice(5)] = v; else if (k !== "seen") start[k] = v
const realm = Realm.from({ ...start, base } as unknown as RealmJSON), settings = new Settings()
realm.stars = [7, 7, 3, 7, 1]
realm.battles = 7
for (let isFull = false; !isFull;) { isFull = true; for (const t of Troop.allCases) try { realm.train(t); isFull = false } catch (e) { if (!(e instanceof Refused)) throw e } }
settings.hasSeenLesson = true
const nowhere = { read: async () => undefined, write: async () => {}, list: async () => [], setAside: async () => {} }
mkdirSync(at("demo/demo/"), { recursive: true })
writeFileSync(at("demo/demo/village.json"), new Saved(nowhere, () => 0).exported(realm, new Chronicle(), settings) + "\n")
console.log(`test/demo/demo/village.json: ${realm.base.buildings.length} buildings, ${realm.army.count} troops, ${realm.allStars} stars, next village ${realm.nextVillage}`)
