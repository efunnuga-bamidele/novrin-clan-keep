// The village "country" of `test/golden/realms.json` with three places founded as in the Mac's picture (`Demo.swift`): for `tools/pages.ts` and `test/country.test.ts`.
import { Realm, type RealmJSON } from '../../src/core/Realm.ts'

type State = Record<string, unknown>
/** As it stands in the book, before anything was done. */
export function plainRealm(book: { name: string; start: State }[]): Realm {
    const j: State = {}, base: State = {}, { start } = book.find(e => e.name === 'country')!
    for (const k in start) if (k.startsWith('base.')) base[k.slice(5)] = start[k]; else j[k] = start[k]
    return Realm.from(structuredClone({ ...j, base }) as unknown as RealmJSON)
}
export function countryRealm(book: { name: string; start: State }[]): Realm {
    const r = plainRealm(book)
    r.found('woodham'); r.found('saltmere'); r.found('irondale'); r.raiseTown('woodham')
    r.join('woodham', 'air'); r.join('saltmere', 'air')
    return r
}
