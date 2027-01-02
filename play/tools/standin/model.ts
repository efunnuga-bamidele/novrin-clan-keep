// A real model on a device that is not there, with a village that has fought and holds a festival: for `tools/pages.ts` and `test/pages.test.ts`.
import { Battle, Replay } from '../../src/core/Battle.ts'
import { Campaign } from '../../src/core/Campaign.ts'
import { Lesson } from '../../src/core/Lesson.ts'
import { Realm, type Report } from '../../src/core/Realm.ts'
import { Rules } from '../../src/core/Rules.ts'
import { Goods } from '../../src/core/Traits.ts'
import { Chronicle, type Entry } from '../../src/core/Settings.ts'
import { AppModel } from '../../src/ui/AppModel.ts'

/** Answers every question with itself and does nothing. */
const silent = (known: object): never => new Proxy(known, { get: (o, k) => k in o ? Reflect.get(o, k) : () => undefined }) as never
/** The village that trades, out of `test/golden/realms.json`, with three villages beaten, two laws, a cargo on its way and one that waits. */
export function tradingRealm(all: { name: string; start: Record<string, unknown> }[]): Realm {
    const j: Record<string, unknown> = {}, base: Record<string, unknown> = {}
    for (const [k, v] of Object.entries(all.find(x => x.name === 'trade')!.start)) if (k.startsWith('base.')) base[k.slice(5)] = v; else j[k] = v
    const goods = Goods.allCases.map((_, n) => n === 7 ? 0 : n === 16 ? 4 : 90 + n * 13)
    const r = Realm.from(structuredClone({ ...j, base, stars: [7, 3, 1], life: { ...j['life'] as object, goods } }) as never), air = r.base.buildings.find(b => b.kind === 'airfield')!
    r.toggle('craft'); r.toggle('marketDays'); r.sellGoods('tools', 60); r.buyGoods('fish', 20)
    r.send(air.id, 2, 'wood', undefined); r.send(air.id, 3, 'wool', 'eggs')
    r.pass(1_800_000_000); r.pass(1_800_000_020)
    return r
}
export async function standInModel(calls: string[] = [], hasFought = true): Promise<AppModel> {
    const note = (what: string) => async () => { calls.push(what); return null }
    const m = await AppModel.open({
        shell: silent({ kind: 'desktop', version: '1', inFront: false, insets: { top: 0, right: 0, bottom: 0, left: 0 }, on: {}, read: async () => null, write: async () => {}, list: async () => [], exportFile: note('export'), importFile: note('import') }),
        field: silent({ field: silent({ isFighting: false }), places: () => [] }),
        fights: { live: (kind: unknown, page: string, title: string, battle: Battle) => silent({ kind, page, title, battle, isBegun: false, isDone: false, status: {} }), replayed: (kind: unknown, page: string, title: string) => silent({ kind, page, title, isBegun: true, isDone: false, battle: new Battle(Lesson.all[0].setup.copy()), status: {} }) } as never,
        player: silent({ prepare: async () => {} }), now: () => 1_800_000_000, beat: () => 0, start: () => 7n,
    })
    const r = new Realm()
    r.festival = { week: 2976, startingStars: 0, startingHolds: 0, raids: 3, claimed: new Set([2]) }
    m.setRealm(r)
    const chronicle = new Chronicle(), setup = Lesson.all[0].setup, end = new Battle(setup.copy())
    for (let n = 0; n < Rules.longest && !end.isOver; n++) end.advance()
    const replay = new Replay(Rules.version, setup.copy(), [], end.step)
    const fought = (id: number, target: Entry['target'], keep: boolean, share: number) => { const outcome = end.outcome.copy(); Object.assign(outcome, { keep, share }); chronicle.add({ id, target, outcome } as Report, replay, 1_799_990_000 + id * 9000) }
    if (hasFought) { fought(1, { is: 'endless', number: 1234567, strength: 14 }, true, 100); fought(2, { is: 'home' }, false, 31); fought(3, { is: 'village', n: Campaign.villages.length }, true, 74) }
    m.setChronicle(chronicle)
    return m
}
