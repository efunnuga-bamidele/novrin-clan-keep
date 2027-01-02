import assert from 'node:assert/strict'
import { mkdirSync, readFileSync } from 'node:fs'
import { join } from 'node:path'
import { test } from 'node:test'
import { build } from 'esbuild'

// Node cannot read `.tsx`: the pages are bundled, and drawn into the few things of a document that Preact asks for.
const root = join(import.meta.dirname, '..'), out = join(root, '.build/pages-test')
class Piece extends EventTarget {
    childNodes: Piece[] = []; parentNode: Piece | null = null; style = { setProperty() {} }; attributes: Record<string, unknown> = {}; data = ''
    readonly nodeType: number; readonly localName: string; readonly ownerDocument: unknown
    constructor(type: number, name: string) { super(); this.nodeType = type; this.localName = name; this.ownerDocument = page }
    get parentElement() { return this.parentNode }
    get firstChild() { return this.childNodes[0] ?? null }
    get nextSibling(): Piece | null { const all = this.parentNode?.childNodes ?? []; return all[all.indexOf(this) + 1] ?? null }
    insertBefore(c: Piece, before: Piece | null) { c.remove(); const n = before ? this.childNodes.indexOf(before) : -1; this.childNodes.splice(n < 0 ? this.childNodes.length : n, 0, c); c.parentNode = this; return c }
    appendChild(c: Piece) { return this.insertBefore(c, null) }
    removeChild(c: Piece) { this.childNodes = this.childNodes.filter(x => x !== c); c.parentNode = null; return c }
    remove() { this.parentNode?.removeChild(this) }
    setAttribute(k: string, v: unknown) { this.attributes[k] = v }
    removeAttribute(k: string) { delete this.attributes[k] }
    getContext() { return { fillRect() {}, drawImage() {} } }
    toggleAttribute() {}
    showModal() {}
    close() {}
    focus() {}
    get text(): string { return this.nodeType === 3 ? this.data : this.childNodes.map(c => c.text).join('') }
    all(): Piece[] { return [this, ...this.childNodes.flatMap(c => c.all())] }
}
const page = { createElementNS: (_: string, n: string) => new Piece(1, n), createElement: (n: string) => new Piece(1, n), createTextNode: (t: string) => Object.assign(new Piece(3, '#text'), { data: t }) }
// What `SteadyScroll` and the small pictures ask a browser for; nothing is measured or painted here
const view = new EventTarget()
class Unseen { observe() {} disconnect() {} }
Object.assign(globalThis, { HTMLElement: Piece, addEventListener: view.addEventListener.bind(view), removeEventListener: view.removeEventListener.bind(view), document: page, ResizeObserver: Unseen, location: { href: 'http://x/' }, devicePixelRatio: 2, matchMedia: () => ({ addEventListener() {} }) })

mkdirSync(out, { recursive: true })
await build({ stdin: { resolveDir: root, loader: 'tsx', contents: `import { render } from 'preact'; import { ModelContext } from './src/ui/observe.ts'; export * from './src/ui/OtherPages.tsx'; export * from './src/ui/FestivalPage.tsx'; export * from './src/ui/WorldPages.tsx'; export { standInModel, tradingRealm } from './tools/standin/model.ts'; export { Thumbs } from './src/ui/Thumbs.tsx'; export { ArtNames, artSets } from './src/view/Art.ts'
    export const draw = (Page, model, into) => render(<ModelContext.Provider value={model}><Page /></ModelContext.Provider>, into)` }, outfile: join(out, 'pages.mjs'), bundle: true, format: 'esm', platform: 'node', jsx: 'automatic', jsxImportSource: 'preact', logLevel: 'error', loader: { '.css': 'empty' } })
const pages = await import(join(out, 'pages.mjs')) as typeof import('../src/ui/OtherPages.tsx') & typeof import('../src/ui/FestivalPage.tsx') & typeof import('../src/ui/WorldPages.tsx') & typeof import('../tools/standin/model.ts') & typeof import('../src/ui/Thumbs.tsx') & typeof import('../src/view/Art.ts') & { draw(page: unknown, model: unknown, into: Piece): void }
pages.Thumbs.begin(new pages.ArtNames(Object.fromEntries(pages.artSets.map(s => [s, JSON.parse(readFileSync(join(root, `assets/art/${s}.json`), 'utf8'))])) as never), { postMessage() {} } as unknown as Worker, 'assets/art/')
async function open(Page: unknown, change?: (m: Awaited<ReturnType<typeof pages.standInModel>>) => void, hasFought = true) {
    const calls: string[] = [], m = await pages.standInModel(calls, hasFought), body = new Piece(1, 'body')
    change?.(m)
    pages.draw(Page, m, body)
    const press = (name: string) => { const b = body.all().find(e => e.localName === 'button' && (e.attributes['aria-label'] ?? e.text) === name); assert.ok(b, `no button ${name}`); b.dispatchEvent(new Event('click')) }
    return { m, body, press, calls }
}

test('a gift of the festival is collected', async () => {
    const { m, press } = await open(pages.FestivalPage), stone = m.realm.stone
    press('Collect: Bring buildings down in raids')
    assert.ok(m.realm.festival!.claimed.has(0)); assert.ok(m.realm.stone > stone)
})
test('a battle is seen again, and without any the page leads to the raids', async () => {
    const a = await open(pages.BattlesPage)
    a.press('Watch Raiders at home'); assert.equal(a.m.fight?.kind.is, 'replay')
    const b = await open(pages.BattlesPage, undefined, false)
    b.press('To the raids'); assert.equal(b.m.page, 'raids')
})
test('a lesson begins, and the words are true for the device', async () => {
    const a = await open(pages.LearnPage, m => { m.isTouch = false })
    assert.match(a.body.text, /Wheel/); assert.doesNotMatch(a.body.text, /⌘|One finger/)
    a.press('Lesson 2: Open the wall'); assert.equal(a.m.fight?.title, 'Open the wall')
    const b = await open(pages.LearnPage, m => { m.isTouch = true })
    assert.match(b.body.text, /One finger/); assert.doesNotMatch(b.body.text, /Wheel|the mouse|Esc/)
})
test('settings change, and a village goes out and comes in', async () => {
    const { m, press, calls } = await open(pages.SettingsPage), had = m.settings.hasTimes
    press('Building takes time'); assert.equal(m.settings.hasTimes, !had)
    press('Export village'); await new Promise(go => setTimeout(go, 5)); press('Import village'); await new Promise(go => setTimeout(go, 5))
    assert.deepEqual(calls, ['export', 'import'])
})
test('which of two villages it shall be is asked where it can be answered', async () => {
    for (const [is, yes, no] of [['import', 'Import it', 'Cancel'], ['newer', 'Take the newer one', 'Keep this one']] as const) {
        const taken: string[] = [], ask = (m: Awaited<ReturnType<typeof pages.standInModel>>) => { m.question = { is, text: 'The other one' }; m.takeImported = async () => { taken.push(is) } }
        const a = await open(pages.SettingsPage, ask)
        assert.match(a.body.text, /The other one/); a.press(yes); assert.deepEqual(taken, [is])
        const b = await open(pages.SettingsPage, ask)
        b.press(no); assert.equal(b.m.question, undefined); assert.deepEqual(taken, [is])
    }
})
/** The village that trades; `change` comes before it is drawn. */
const world = (page: 'TradePage' | 'LifeStrip' | 'LifePanel', change?: (m: Awaited<ReturnType<typeof pages.standInModel>>) => void) => open(pages[page], m => { m.setRealm(pages.tradingRealm(JSON.parse(readFileSync(join(root, 'test/golden/realms.json'), 'utf8')))); change?.(m) })
test('goods are sold and bought by the buttons of the market, as many as the amount says', async () => {
    const { m, body, press } = await world('TradePage'), r = m.realm, wood = r.have('wood'), coins = r.coins, pays = r.pays('wood', 10)
    press(`Sell 10 wood for ${pays} coins`)
    assert.equal(r.have('wood'), wood - 10); assert.equal(r.coins, coins + pays)
    press('More'); await new Promise(go => setTimeout(go, 30))
    const asks = r.asks('fish', 11), fish = r.have('fish'), had = r.coins
    press(`Buy 11 fish for ${asks} coins`)
    assert.equal(r.have('fish'), fish + 11); assert.equal(r.coins, had - asks)
    const field = body.all().find(e => e.localName === 'input')!
    Object.assign(field, { value: '25' }); field.dispatchEvent(new Event('input')); await new Promise(go => setTimeout(go, 30))
    const clay = r.have('clay')
    press(`Sell 25 clay for ${r.pays('clay', 25)} coins`)
    assert.equal(r.have('clay'), clay - 25)
})
test('− and + go on while they are held, and end with the hand', async () => {
    const { body } = await world('TradePage'), plus = body.all().find(e => e.attributes['aria-label'] === 'More')!, amount = () => Number(body.all().find(e => e.localName === 'input')!.attributes['value'])
    plus.parentNode!.dispatchEvent(Object.assign(new Event('pointerdown'), { button: 0 })); await new Promise(go => setTimeout(go, 700))
    view.dispatchEvent(new Event('pointerup')); plus.dispatchEvent(new Event('click')); await new Promise(go => setTimeout(go, 30))
    const held = amount(); assert.ok(held > 11, `${held}`)
    await new Promise(go => setTimeout(go, 250)); assert.equal(amount(), held)
    plus.dispatchEvent(new Event('click')); await new Promise(go => setTimeout(go, 30)); assert.equal(amount(), held + 1)
})
test('what cannot be bought says why in words', async () => {
    const { m, body } = await world('TradePage', m => { m.realm.buyGoods('wood', 10); const r = m.realm; r.grant(-r.coins) }), have = m.realm.have('wood')
    const b = body.all().find(e => e.localName === 'button' && /^Buy 10 wood/.test(String(e.attributes['aria-label'])))!, said = /You need \d+ more coins/
    assert.match(String(b.attributes['aria-label']), said); b.dispatchEvent(new Event('click'))
    assert.equal(m.realm.have('wood'), have); assert.match(JSON.stringify(m.notice), said)
})
test('the strip leads to the panel about life, which closes again', async () => {
    const { m, body } = await world('LifeStrip')
    body.all().find(e => e.localName === 'button')!.dispatchEvent(new Event('click')); assert.equal(m.panel, 'life')
    const panel = await world('LifePanel', m => { m.panel = 'life' })
    assert.match(panel.body.text, /Joy.*How fast work is done.*People.*On the way to a.*Laws.*Goods in store/)
    panel.press('Close'); assert.equal(panel.m.panel, undefined)
})
