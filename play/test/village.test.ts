import assert from 'node:assert/strict'
import { mkdirSync, readFileSync } from 'node:fs'
import { join } from 'node:path'
import { afterEach, test } from 'node:test'
import { build } from 'esbuild'

// The village, the raids and the battles by their buttons and keys. As in `pages.test.ts`: bundled, and drawn into the few things of a document that Preact and the pages ask for.
const root = join(import.meta.dirname, '..'), out = join(root, '.build/village-test')
class Piece extends EventTarget {
    childNodes: Piece[] = []; parentNode: Piece | null = null; style = { setProperty() {} }; attributes: Record<string, unknown> = {}; dataset = {}; data = ''; offsetHeight = 160; scrollTop = 0
    readonly nodeType: number; readonly localName: string; readonly ownerDocument: unknown
    constructor(type: number, name: string) { super(); this.nodeType = type; this.localName = name; this.ownerDocument = page }
    get parentElement() { return this.parentNode }
    get firstChild() { return this.childNodes[0] ?? null }
    get nextSibling(): Piece | null { const all = this.parentNode?.childNodes ?? []; return all[all.indexOf(this) + 1] ?? null }
    insertBefore(c: Piece, before: Piece | null) { c.remove(); const n = before ? this.childNodes.indexOf(before) : -1; this.childNodes.splice(n < 0 ? this.childNodes.length : n, 0, c); c.parentNode = this; return c }
    appendChild(c: Piece) { return this.insertBefore(c, null) }
    append(c: Piece) { this.insertBefore(c, null) }
    removeChild(c: Piece) { this.childNodes = this.childNodes.filter(x => x !== c); c.parentNode = null; return c }
    remove() { this.parentNode?.removeChild(this) }
    setAttribute(k: string, v: unknown) { this.attributes[k] = v }
    removeAttribute(k: string) { delete this.attributes[k] }
    hasAttribute(k: string) { return k in this.attributes }
    toggleAttribute() {}
    getContext() { return { fillRect() {}, drawImage() {} } }
    getBoundingClientRect() { return { left: 0, top: 0, right: 1280, bottom: 800, width: 1280, height: 800 } }
    closest(): null { return null }
    contains() { return false }
    querySelector(): Piece { return this }
    querySelectorAll(): Piece[] { return [] }
    focus() {} blur() {} scrollIntoView() {} showModal() {} close() {} animate() {}
    get text(): string { return this.nodeType === 3 ? this.data : this.childNodes.map(c => c.text).join('') }
    all(): Piece[] { return [this, ...this.childNodes.flatMap(c => c.all())] }
}
const page = { createElementNS: (_: string, n: string) => new Piece(1, n), createElement: (n: string) => new Piece(1, n), createTextNode: (t: string) => Object.assign(new Piece(3, '#text'), { data: t }), activeElement: null }
Object.assign(page, { documentElement: new Piece(1, 'html'), body: new Piece(1, 'body') })
const view = new EventTarget()
class Unseen { observe() {} disconnect() {} }
Object.assign(globalThis, { HTMLElement: Piece, addEventListener: view.addEventListener.bind(view), removeEventListener: view.removeEventListener.bind(view), document: page, ResizeObserver: Unseen, innerWidth: 1280, innerHeight: 800, location: { href: 'http://x/' }, devicePixelRatio: 2, matchMedia: () => ({ matches: false, addEventListener() {}, removeEventListener() {} }) })
Object.assign(globalThis, { requestAnimationFrame: (w: () => void) => setTimeout(w, 1), cancelAnimationFrame: clearTimeout })

mkdirSync(out, { recursive: true })
await build({ stdin: { resolveDir: root, loader: 'tsx', contents: `import { render } from 'preact'; import './src/core/Base.ts'; import { ModelContext, useModel } from './src/ui/observe.ts'; import { fightSlots } from './src/ui/FightPage.tsx'; import { RaidsPage } from './src/ui/RaidsPage.tsx'; import { villageSlots } from './src/ui/VillagePage.tsx'; import * as Frame from './src/ui/Shell.tsx'
    export { AppModel } from './src/ui/AppModel.ts'; export { Troop } from './src/core/Rules.ts'; export { keyLines } from './src/ui/Keys.ts'; export { waysToPlay } from './src/ui/OtherPages.tsx'; export { Fight } from './src/ui/Fight.ts'; export { Realm } from './src/core/Realm.ts'; export { Campaign } from './src/core/Campaign.ts'; export { Thumbs } from './src/ui/Thumbs.tsx'; export { ArtNames, artSets } from './src/view/Art.ts'
    function Window() { const m = useModel(), f = m.shownBattle, v = villageSlots(m, Frame); return <Frame.GameShell {...(f ? fightSlots(m, f, null) : m.page === 'raids' ? { page: <RaidsPage /> } : v)} /> }
    export const close = into => render(null, into)
    export const draw = (model, into) => render(<ModelContext.Provider value={model}><Window /></ModelContext.Provider>, into)` }, outfile: join(out, 'pages.mjs'), bundle: true, format: 'esm', platform: 'node', jsx: 'automatic', jsxImportSource: 'preact', logLevel: 'error', loader: { '.css': 'empty' } })
type Model = import('../src/ui/AppModel.ts').AppModel
const ui = await import(join(out, 'pages.mjs')) as typeof import('../src/ui/AppModel.ts') & typeof import('../src/ui/Keys.ts') & Pick<typeof import('../src/core/Rules.ts'), 'Troop'> & { waysToPlay: typeof import('../src/ui/OtherPages.tsx').waysToPlay } & typeof import('../src/ui/Fight.ts') & typeof import('../src/core/Realm.ts') & typeof import('../src/core/Campaign.ts') & typeof import('../src/ui/Thumbs.tsx') & typeof import('../src/view/Art.ts') & { draw(model: unknown, into: Piece): void; close(into: Piece): void }
ui.Thumbs.begin(new ui.ArtNames(Object.fromEntries(ui.artSets.map(s => [s, JSON.parse(readFileSync(join(root, `assets/art/${s}.json`), 'utf8'))])) as never), { postMessage() {} } as unknown as Worker, 'assets/art/')

// Rounds, not one long wait: a picture, what follows from it and the next picture each need a turn of their own, however slow the computer is
const drawn = async () => { for (let n = 0; n < 15; n++) await new Promise(go => setTimeout(go, 3)) }, no = () => {}
/** Its clock runs and it hears keys until it is closed. */
let end = no
afterEach(() => end())
/** A grown village with full stores, in its window. */
async function open() {
    let time = 1_800_000_000
    const files = new Map<string, string>()
    const shell = { kind: 'desktop', version: '1', insets: { top: 0, right: 0, bottom: 0, left: 0 }, inFront: true, on: {}, read: async (n: string) => files.get(n) ?? null, write: async (n: string, t: string) => { files.set(n, t) }, list: async () => [...files.keys()], setAside: async () => null }
    const field = { field: { isFighting: false, begin: no, end: no, draw: no, happen: no, showBorder: no, isCalm: () => true }, show: no, fit: no, zoom: no, look: no, reveal: no, give: () => {}, viewPoint: (x: number, y: number) => ({ x, y }), drawAhead: no, check: no, rest: no, takeKeys: no, takesRows: () => false, places: () => [] }
    const m: Model = await ui.AppModel.open({ shell, field, fights: { live: ui.Fight.live, replayed: ui.Fight.again }, player: { touched: no, front: no, prepare: async () => {}, play: no }, now: () => time++, beat: () => performance.now(), start: () => 7n } as never)
    const r = new ui.Realm(); r.base = ui.Campaign.villages[17]!.base.copy(); r.battles = 1
    for (const k of ['smithy', 'hut', 'green', 'drill'] as const) { const s = r.base.places(k)[0]; if (s && r.base.count(k) === 0) { r.stone = 1e6; r.honey = 1e6; if (!r.whyNotBuild(k)) r.build(k, s) } }
    for (const b of r.base.buildings) if (b.kind !== 'keep') b.level = Math.max(b.level, 3)
    r.stone = r.stoneRoom; r.honey = r.honeyRoom
    for (let n = 0; n < 4; n++) r.train('spear')
    m.setRealm(r); m.hidesWelcome = true; m.closeNotice()
    const body = new Piece(1, 'body'), name = (e: Piece) => String(e.attributes['aria-label'] ?? e.text)
    ui.draw(m, body); await drawn()
    end = () => { ui.close(body); m.isWatched = false }
    const press = async (q: string) => { const b = body.all().find(e => e.localName === 'button' && name(e).startsWith(q)); assert.ok(b, `no button ${q} in ${body.all().filter(e => e.localName === 'button').map(name).join(' | ').slice(0, 900)}`); b.dispatchEvent(new Event('click')); await drawn() }
    const key = async (k: string, more = {}) => { const e = Object.assign(new Event('keydown', { cancelable: true }), { key: k, ...more }); view.dispatchEvent(e); await drawn(); return e.defaultPrevented }
    return { m, r, body, press, key }
}

test('a building is chosen and put down', async () => {
    const { m, r, press } = await open(), had = r.base.buildings.length, card = 'Arrow Nest'
    await press('Build'); assert.equal(m.panel, 'build')
    await press('Defence'); await press(card)
    assert.equal(m.hand?.is, 'placing'); assert.equal(m.panel, undefined)
    await press('Put here'); assert.equal(r.base.buildings.length, had + 1); assert.equal(r.base.buildings.at(-1)!.kind, 'nest'); assert.equal(m.hand, undefined)
    await press('Build'); await press(card); await press('Put away'); assert.equal(m.hand, undefined); assert.equal(r.base.buildings.length, had + 1)
})
test('a building is raised, and sold only after the question', async () => {
    const { m, r, press } = await open(), a = r.base.buildings.find(b => b.kind !== 'keep' && !r.whyNotRaise(b.id))!
    m.pick({ is: 'building', id: a.id }); await drawn()
    await press('Raise to level'); assert.ok(r.job(a.id))
    const b = r.base.buildings.find(b => b.kind !== 'keep' && !r.whyNotSell(b.id))!
    m.pick({ is: 'building', id: b.id }); await drawn()
    await press('Sell'); assert.deepEqual(m.question, { is: 'sell', id: b.id }); await press('Keep it'); assert.ok(r.base.building(b.id)); assert.equal(m.question, undefined)
    await press('Sell'); await press('Sell it'); assert.equal(r.base.building(b.id), undefined)
})
test('a troop is trained', async () => {
    const { r, press } = await open(), had = r.army.get('spear')
    await press('Troops'); await press('Train Spear')
    assert.equal(r.army.get('spear'), had + 1)
})
test('a raid begins, waits, is called home after the question, and closes; its replay moves', async () => {
    const { m, body, press } = await open()
    m.page = 'raids'; await drawn(); await press('Go there')
    const f = m.shownBattle!; assert.equal(f.kind.is, 'raid'); assert.equal(f.isBegun, false)
    m.order(1, 1); for (let n = 0; n < 20; n++) m.frame(0.1); await drawn(); assert.ok(f.isBegun)
    await press('Pause'); assert.ok(f.isPaused); await press('Go on'); assert.ok(!f.isPaused)
    await press('Call home'); assert.deepEqual(m.question, { is: 'callHome' }); await press('Go on fighting'); assert.equal(m.question, undefined); assert.ok(!f.isPaused)
    await press('Call home'); await press('End the raid'); assert.ok(f.isDone)
    await press('Watch it again'); const p = m.shownBattle!; assert.equal(p.kind.is, 'replay')
    const line = body.all().find(e => e.attributes['aria-label'] === 'Time in the battle')!
    for (const to of [12, 3]) { Object.assign(line, { value: String(to) }); line.dispatchEvent(new Event('input')); await drawn(); assert.equal(p.battle.step, to) }
    await press('Leave'); assert.equal(m.shownBattle, undefined)
})
test('the keys that the hints name do what the hints say', async () => {
    const { m, r, body, key } = await open()
    for (const [k, panel] of [['b', 'build'], ['t', 'army'], ...r.levelOf('smithy') > 0 ? [['s', 'smithy']] : []] as const) { assert.ok(await key(k)); assert.equal(m.panel, panel); await key(k); assert.equal(m.panel, undefined) }
    assert.ok(await key('n')); assert.equal(m.question?.is, 'land'); assert.ok(!await key('b')); m.question = undefined
    const b = r.base.buildings.find(b => b.kind !== 'keep' && !r.whyNotRaise(b.id))!
    m.pick({ is: 'building', id: b.id }); await key('r'); assert.ok(r.job(b.id))
    await key('m'); assert.deepEqual(m.hand, { is: 'moving', id: b.id }); m.letGo()
    const c = r.base.buildings.find(b => b.kind !== 'keep' && !r.whyNotSell(b.id))!
    m.pick({ is: 'building', id: c.id }); await key('Delete'); assert.deepEqual(m.question, { is: 'sell', id: c.id }); m.question = undefined; m.picked = undefined
    const typing = Object.assign(new Event('keydown', { cancelable: true }), { key: 'b' }); Object.defineProperty(typing, 'target', { value: { closest: () => body } }); view.dispatchEvent(typing); assert.equal(m.panel, undefined)
})
test('Ctrl+Z and ⌘Z take a step of the plan back, with Shift forth again', async () => {
    const { m, key } = await open()
    assert.ok(!await key('z', { ctrlKey: true }))
    await key('l'); const walls = m.plan!.base.walls.size; assert.ok(walls > 0)
    await key('k'); assert.equal(m.plan!.base.walls.size, 0)
    assert.ok(await key('z', { ctrlKey: true })); assert.equal(m.plan!.base.walls.size, walls)
    assert.ok(await key('Z', { ctrlKey: true, shiftKey: true })); assert.equal(m.plan!.base.walls.size, 0)
    assert.ok(await key('z', { metaKey: true })); assert.equal(m.plan!.base.walls.size, walls)
    assert.ok(!await key('z', { ctrlKey: true }))
})

test('the plan says which of its two tools is in use', async () => {
    const { m, body, press } = await open(), pressed = (q: string) => String(body.all().find(e => e.localName === 'button' && e.text.startsWith(q))!.attributes['aria-pressed'])
    m.startPlan(); await drawn()
    assert.deepEqual([pressed('Move'), pressed('Walls,')], ['true', 'false'])
    await press('Walls,')
    assert.deepEqual([pressed('Move'), pressed('Walls,')], ['false', 'true'])
})

test('after a lesson Enter leads on only when it was won, as on the Mac', async () => {
    const { m, body } = await open(), first = () => body.all().filter(e => e.attributes.class === 'first').map(e => e.text)
    for (const isWin of [false, true]) {
        m.startLesson(1)
        const f = m.fight!, outcome = Object.create(f.battle.outcome)
        Object.defineProperty(outcome, 'isWin', { value: isWin }); Object.defineProperty(f.battle, 'outcome', { get: () => outcome }); Object.defineProperty(f, 'isDone', { get: () => true })
        m.refresh(); await drawn()
        assert.ok(body.all().some(e => e.localName === 'button' && e.text === 'Next lesson'))
        assert.deepEqual(first(), isWin ? ['Next lesson'] : [])
    }
})

type Open = Awaited<ReturnType<typeof open>>
/** What each cap of How to Play does, told apart from the table: a line without a check here fails. */
const does: Record<string, (w: Open) => Promise<void>> = {
    'Arrows': async ({ m }) => { m.field.onKey!({ is: 'tab', by: 1 }); const was = m.cursor; m.field.onKey!({ is: 'arrow', x: 1, y: 0 }); assert.notDeepEqual(m.cursor, was) },
    'Enter': async ({ m }) => { m.field.onKey!({ is: 'tab', by: 1 }); m.field.onKey!({ is: 'enter' }); assert.ok(m.picked) },
    'Tab': async ({ m }) => { m.field.onKey!({ is: 'tab', by: 1 }); assert.ok(m.cursor) },
    '1 to 9': async w => { const f = await raid(w); f.choice = undefined; assert.ok(await w.key('1')); assert.deepEqual(f.choice, { is: 'troop', troop: 'spear' }); assert.ok(!await w.key('9')) },
    '0': async w => { const f = await raid(w, true); assert.ok(await w.key('0')); assert.equal(f.choice?.is, 'troop') },
    '-': async w => { const f = await raid(w, true); await w.key('0'); const was = f.choice; assert.ok(await w.key('-')); assert.notDeepEqual(f.choice, was) },
    'D': w => helps(w, 'd', 'balm'), 'F': w => helps(w, 'f', 'ward'), 'G': w => helps(w, 'g', 'roots'),
    'Space': async w => { const f = await raid(w); assert.ok(!await w.key(' ')); begin(w.m); for (const k of [' ', 'p']) { assert.ok(await w.key(k)); assert.ok(f.isPaused); await w.key(k); assert.ok(!f.isPaused) } },
    'X': async w => { const f = await raid(w); for (const n of [2, 4, 1]) { await w.key('x'); assert.equal(f.speed, n) } },
    'H': async w => { assert.ok(!await w.key('h')); await raid(w); begin(w.m); assert.ok(await w.key('h')); assert.deepEqual(w.m.question, { is: 'callHome' }) },
    'B': w => lists(w, 'b', 'build'), 'T': w => lists(w, 't', 'army'), 'S': w => lists(w, 's', 'smithy'), 'V': w => lists(w, 'v', 'life'),
    'L': async ({ m, key }) => { assert.ok(await key('l')); assert.ok(m.plan) },
    'R': async ({ m, r, key }) => { assert.ok(!await key('r')); const b = r.base.buildings.find(b => b.kind !== 'keep' && !r.whyNotRaise(b.id))!; m.pick({ is: 'building', id: b.id }); await key('r'); assert.ok(r.job(b.id)) },
    'M': async ({ m, r, key }) => { const b = r.base.buildings[1]!; m.pick({ is: 'building', id: b.id }); await key('m'); assert.deepEqual(m.hand, { is: 'moving', id: b.id }) },
    'Delete': async ({ m, r, key }) => { const b = r.base.buildings.find(b => b.kind !== 'keep' && !r.whyNotSell(b.id))!; for (const k of ['Delete', 'Backspace']) { m.question = undefined; m.picked = { is: 'building', id: b.id }; await key(k); assert.deepEqual(m.question, { is: 'sell', id: b.id }) } },
    'N': async ({ m, key }) => { await key('n'); assert.equal(m.question?.is, 'land') },
    'E': async ({ m, r, key }) => { const all: unknown[] = []; m.follow = w => { all.push(w) }; const a = r.advice.what; assert.equal(await key('e'), a.is !== 'wait'); assert.deepEqual(all, a.is === 'wait' ? [] : [a]) },
    '+': w => zooms(w, [['+', {}], ['=', {}]], true), '_': w => zooms(w, [['_', { shiftKey: true }]], false),
    'Ctrl++': w => zooms(w, [['+', { ctrlKey: true, shiftKey: true }], ['=', { ctrlKey: true }]], true), 'Ctrl+-': w => zooms(w, [['-', { ctrlKey: true }]], false),
    'Ctrl+0': async ({ m, key }) => { let n = 0; m.field.fit = () => { n++ }; await key('0', { ctrlKey: true }); assert.equal(n, 1) },
    ',': async ({ m, key }) => { await key(','); assert.equal(m.turn.n, 3) }, '.': async ({ m, key }) => { await key('.'); assert.equal(m.turn.n, 1) },
    'Esc': async ({ m, key }) => { m.panel = 'build'; await key('Escape'); assert.equal(m.panel, undefined) },
    'A': async ({ m, r, key }) => { assert.ok(!await key('a')); r.last = r.army.copy(); r.army = new (r.army.constructor as new () => typeof r.army)(); m.setRealm(r); assert.ok(await key('a')); assert.ok(r.army.get('spear') > 0) },
    'W': async ({ m, key }) => { assert.ok(!await key('w')); m.startPlan(); await key('w'); assert.ok(m.plan!.isWalls); await key('w'); assert.ok(!m.plan!.isWalls) },
    'K': async ({ m, key }) => { m.startPlan(); await key('k'); assert.equal(m.plan!.base.walls.size, 0); assert.ok(!await key('k')) },
    'U': async ({ m, r, key }) => { m.startPlan(); assert.ok(!await key('u')); await key('k'); assert.ok(await key('u')); assert.equal(m.plan, undefined); assert.equal(r.base.walls.size, 0) },
    'Ctrl+Z': async ({ m, key }) => { m.startPlan(); await key('k'); assert.ok(await key('z', { ctrlKey: true })); assert.ok(m.plan!.base.walls.size > 0) },
    'Ctrl+Shift+Z': async ({ m, key }) => { m.startPlan(); await key('k'); await key('z', { ctrlKey: true }); assert.ok(await key('Z', { ctrlKey: true, shiftKey: true })); assert.equal(m.plan!.base.walls.size, 0) },
    'O': async ({ m, key }) => { assert.ok(!await key('o')); m.addTrouble('One'); m.addTrouble('Two'); await key('o'); assert.deepEqual([...m.troubles], ['Two']) },
    'Ctrl+1 to 7': async ({ m, key }) => { for (const [n, p] of ['village', 'trade', 'country', 'raids', 'battles', 'learn', 'festivals'].entries()) { assert.ok(await key(String(n + 1), { ctrlKey: true })); assert.equal(m.page, p) } },
    'Ctrl+,': async ({ m, key }) => { await key(',', { ctrlKey: true }); assert.equal(m.page, 'settings'); assert.equal(m.turn.n, 0); assert.ok(!await key('.')) },
    'Ctrl+Left': async ({ m, key }) => { const all: number[] = []; m.nextTarget = n => { all.push(n) }; assert.ok(!await key('ArrowLeft', { ctrlKey: true })); m.page = 'raids'; await key('ArrowLeft', { ctrlKey: true }); assert.deepEqual(all, [-1]) },
    'Ctrl+Right': async ({ m, key }) => { const all: number[] = []; m.nextTarget = n => { all.push(n) }; m.page = 'raids'; await key('ArrowRight', { ctrlKey: true }); assert.deepEqual(all, [1]) },
    'F11': async () => { assert.match(readFileSync(join(root, 'desktop/src/main.js'), 'utf8'), /key\.key === "F11"[^\n]*setFullScreen/) },
}
async function raid({ m, r }: Open, isGreat = false) { if (isGreat) for (const t of ui.Troop.allCases) r.army.set(t, 1); m.page = 'raids'; m.scout(m.target); await drawn(); return m.shownBattle! }
function begin(m: Model) { m.order(1, 1); m.frame(0.1) }
async function helps(w: Open, k: string, help: string) { w.r.army.set(help as never, 1); const f = await raid(w); assert.ok(await w.key(k)); assert.deepEqual(f.choice, { is: 'help', help }) }
async function lists({ m, key }: Open, k: string, panel: string) { assert.ok(await key(k)); assert.equal(m.panel, panel); await key(k); assert.equal(m.panel, undefined) }
async function zooms({ m, key }: Open, all: [string, object][], isLarger: boolean) { const by: number[] = []; m.field.zoom = n => { by.push(n) }; for (const [k, more] of all) { await key(k, more); await key(k, { ...more, repeat: true }) } assert.equal(by.length, all.length * 2); assert.ok(by.every(n => n > 1 === isLarger)) }
for (const c of ui.keyLines.flatMap(l => l.caps)) test(`the key ${c.cap} does what How to Play says`, async () => { assert.ok(does[c.cap], 'no check'); await does[c.cap]!(await open()) })

test('How to Play names every key of the table, and fingers on a touch screen', () => {
    const all = ui.waysToPlay(false).map(([k]) => k)
    for (const l of ui.keyLines) { const line = all.find(k => l.caps.every(c => k.includes(c.cap))); assert.ok(line, l.what) }
    assert.ok(!ui.waysToPlay(false, 'android').some(([k]) => k === 'F11'))
    assert.deepEqual(ui.waysToPlay(true).map(([k]) => k), ['One finger', 'Two fingers', 'Tap'])
})
test('no key works while a question is open, while somebody types, or with Alt', async () => {
    const { m, key } = await open(), all = ui.keyLines.flatMap(l => l.caps).filter(c => c.work).flatMap(c => c.keys), was = m.page
    const press = (k: string, more = {}) => key(k.replace(/^ctrl\+(shift\+)?/, ''), { ctrlKey: k.startsWith('ctrl+'), shiftKey: k.includes('shift+'), ...more })
    m.question = { is: 'land' }; for (const k of all) assert.ok(!await press(k), k)
    m.question = undefined
    for (const k of ['b', 'ctrl+2', ',']) {
        assert.ok(!await press(k, { altKey: true }))
        const e = Object.assign(new Event('keydown', { cancelable: true }), { key: k.replace('ctrl+', ''), ctrlKey: k.startsWith('ctrl+') }); Object.defineProperty(e, 'target', { value: { closest: () => ({}) } }); view.dispatchEvent(e); assert.ok(!e.defaultPrevented)
    }
    assert.deepEqual([m.page, m.panel, m.turn.n], [was, undefined, 0])
})
