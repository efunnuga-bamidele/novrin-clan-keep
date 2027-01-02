import assert from 'node:assert/strict'
import { mkdirSync, readFileSync } from 'node:fs'
import { join } from 'node:path'
import { test } from 'node:test'
import { build } from 'esbuild'

// The Country page, used by its buttons. Drawn as in `pages.test.ts` into the few things of a document that Preact asks for.
const root = join(import.meta.dirname, '..'), out = join(root, '.build/country-test')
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
    get text(): string { return this.nodeType === 3 ? this.data : this.childNodes.map(c => c.text).join('') }
    all(): Piece[] { return [this, ...this.childNodes.flatMap(c => c.all())] }
}
const page = { createElementNS: (_: string, n: string) => new Piece(1, n), createElement: (n: string) => new Piece(1, n), createTextNode: (t: string) => Object.assign(new Piece(3, '#text'), { data: t }) }
class Unseen { observe() {} disconnect() {} }
Object.assign(globalThis, { document: page, ResizeObserver: Unseen, location: { href: 'http://x/' }, devicePixelRatio: 2, matchMedia: () => ({ addEventListener() {} }) })

mkdirSync(out, { recursive: true })
await build({ stdin: { resolveDir: root, loader: 'tsx', contents: `import { render } from 'preact'; import { ModelContext } from './src/ui/observe.ts'; export * from './src/ui/CountryPage.tsx'; export { standInModel } from './tools/standin/model.ts'; export * from './tools/standin/country.ts'; export { Refusal } from './src/core/Realm.ts'; export { Thumbs } from './src/ui/Thumbs.tsx'; export { ArtNames, artSets } from './src/view/Art.ts'
    export const draw = (Page, model, into) => render(<ModelContext.Provider value={model}><Page /></ModelContext.Provider>, into)` }, outfile: join(out, 'pages.mjs'), bundle: true, format: 'esm', platform: 'node', jsx: 'automatic', jsxImportSource: 'preact', loader: { '.css': 'empty' }, logLevel: 'error' })
const pages = await import(join(out, 'pages.mjs')) as typeof import('../src/ui/CountryPage.tsx') & typeof import('../tools/standin/model.ts') & typeof import('../tools/standin/country.ts') & typeof import('../src/core/Realm.ts') & typeof import('../src/ui/Thumbs.tsx') & typeof import('../src/view/Art.ts') & { draw(p: unknown, m: unknown, into: unknown): void }
pages.Thumbs.begin(new pages.ArtNames(Object.fromEntries(pages.artSets.map(s => [s, JSON.parse(readFileSync(join(root, `assets/art/${s}.json`), 'utf8'))])) as never), { postMessage() {} } as unknown as Worker, 'assets/art/')
const book = JSON.parse(readFileSync(join(root, 'test/golden/realms.json'), 'utf8'))

/** `press` answers only for a button that is there and not grey, and waits until the page is drawn again. */
async function open(isGrown = false) {
    const m = await pages.standInModel(), body = new Piece(1, 'body')
    m.setRealm(isGrown ? pages.countryRealm(book) : pages.plainRealm(book))
    pages.draw(pages.CountryPage, m, body)
    const button = (name: string) => { const b = body.all().find(e => e.localName === 'button' && (e.attributes['aria-label'] ?? e.text) === name); assert.ok(b, `no button ${name}`); return b }
    const isGrey = (name: string) => { const b = button(name) as Piece & { disabled?: boolean }; return (b.disabled ?? b.attributes['disabled'] ?? false) !== false }
    const drawn = async () => { for (let n = 0; n < 15; n++) await new Promise(go => setTimeout(go, 3)) }
    const press = async (name: string) => { assert.ok(!isGrey(name), `${name} is grey`); button(name).dispatchEvent(new Event('click')); await drawn() }
    return { m, body, press, isGrey, drawn }
}

test('a town is founded, raised and joined, and each is paid for', async () => {
    const { m, body, press } = await open()
    assert.match(body.text, /people in 1 place(?!s)/)
    await press('Millbrook, not founded')
    const coins = m.realm.coins
    await press('Found Millbrook')
    assert.equal(m.realm.town('millbrook')?.level, 1); assert.ok(m.realm.coins < coins)
    assert.match(body.text, /people in 2 places/); assert.match(body.text, /No way leads there yet, so nothing comes home\./)
    await press('Raise to level 2')
    assert.equal(m.realm.town('millbrook')?.level, 2); assert.match(body.text, /Millbrook, level 2/)
    await press('Join by Air')
    assert.equal(m.realm.town('millbrook')?.way, 'air'); assert.match(body.text, /Air brings home \d+ of each in a minute\./); assert.match(body.text, /In use/)
})
test('what cannot be done is grey and says why', async () => {
    const { m, body, isGrey, press, drawn } = await open(true), poor = pages.countryRealm(book)
    poor.base.buildings = poor.base.buildings.filter(b => b.kind !== 'harbour'); poor.stone = 0
    m.setRealm(poor); await drawn()
    assert.ok(isGrey('Join by Water')); assert.match(body.text, /This needs a Harbour, and water from it to the edge of the land\./)
    await press('Goldacre, not founded')
    assert.ok(isGrey('Found Goldacre')); assert.ok(body.text.includes(pages.Refusal.text(poor.whyNotFound('goldacre')!)))
})
test('the page begins with the place it was opened for', async () => {
    const m = await pages.standInModel(), body = new Piece(1, 'body')
    m.setRealm(pages.countryRealm(book)); m.site = 'saltmere'; pages.draw(pages.CountryPage, m, body)
    assert.match(body.text, /Saltmere, level 1/)
    const chosen = body.all().filter(e => e.localName === 'button' && e.attributes['aria-pressed'] === true || e.attributes['aria-pressed'] === 'true')
    assert.deepEqual(chosen.map(e => e.attributes['aria-label']), ['Saltmere, level 1'])
})
