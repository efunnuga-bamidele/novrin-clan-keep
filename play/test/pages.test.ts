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
    get text(): string { return this.nodeType === 3 ? this.data : this.childNodes.map(c => c.text).join('') }
    all(): Piece[] { return [this, ...this.childNodes.flatMap(c => c.all())] }
}
const page = { createElementNS: (_: string, n: string) => new Piece(1, n), createElement: (n: string) => new Piece(1, n), createTextNode: (t: string) => Object.assign(new Piece(3, '#text'), { data: t }) }
// What `SteadyScroll` and the small pictures ask a browser for; nothing is measured or painted here
class Unseen { observe() {} disconnect() {} }
Object.assign(globalThis, { document: page, ResizeObserver: Unseen, location: { href: 'http://x/' }, devicePixelRatio: 2, matchMedia: () => ({ addEventListener() {} }) })

mkdirSync(out, { recursive: true })
await build({ stdin: { resolveDir: root, loader: 'tsx', contents: `import { render } from 'preact'; import { ModelContext } from './src/ui/observe.ts'; export * from './src/ui/OtherPages.tsx'; export * from './src/ui/FestivalPage.tsx'; export { standInModel } from './tools/standin/model.ts'; export { Thumbs } from './src/ui/Thumbs.tsx'; export { ArtNames, artSets } from './src/view/Art.ts'
    export const draw = (Page, model, into) => render(<ModelContext.Provider value={model}><Page /></ModelContext.Provider>, into)` }, outfile: join(out, 'pages.mjs'), bundle: true, format: 'esm', platform: 'node', jsx: 'automatic', jsxImportSource: 'preact', logLevel: 'error', loader: { '.css': 'empty' } })
const pages = await import(join(out, 'pages.mjs')) as typeof import('../src/ui/OtherPages.tsx') & typeof import('../src/ui/FestivalPage.tsx') & typeof import('../tools/standin/model.ts') & typeof import('../src/ui/Thumbs.tsx') & typeof import('../src/view/Art.ts') & { draw(page: unknown, model: unknown, into: Piece): void }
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
