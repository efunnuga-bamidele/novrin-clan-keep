// The village page with a real model and a picture as its field, for `tools/village.ts`.
import * as Frame from 'novrin-frame'
import { render } from 'preact'
import { Spot } from '../src/core/Base.ts'
import { Campaign } from '../src/core/Campaign.ts'
import { Realm } from '../src/core/Realm.ts'
import type { Shell } from '../src/shell.ts'
import { AppModel, type Parts } from '../src/ui/AppModel.ts'
import { ModelContext, useModel } from '../src/ui/observe.ts'
import type { Fights } from '../src/ui/Ports.ts'
import { Thumbs } from '../src/ui/Thumbs.tsx'
import { villageSlots } from '../src/ui/VillagePage.tsx'
import { Art } from '../src/view/Art.ts'

const files = new Map<string, string>(), none = () => {}
const shell = { kind: 'desktop', version: '1', insets: { top: 0, right: 0, bottom: 0, left: 0 }, inFront: true, on: {}, read: async (n: string) => files.get(n) ?? null, write: async (n: string, t: string) => { files.set(n, t) }, list: async () => [...files.keys()], setAside: async () => null, exportFile: async () => true, importFile: async () => null, leaveFullScreen: async () => false } as unknown as Shell
const field = { field: { isFighting: false, begin: none, end: none, draw: none, happen: none, showBorder: none, isCalm: () => true }, show: none, fit: none, zoom: none, look: none, reveal: none, give: none, viewPoint: (x: number, y: number) => ({ x, y }), drawAhead: none, check: none, rest: none, takeKeys: none, takesRows: () => false, places: () => [] } as unknown as Parts['field']
const r = new Realm(), big = Campaign.villages[17]!.base.copy()
/** A grown village with an army, half its stores and no time to wait. */
if (!location.hash.includes('new')) {
    r.base = big; r.battles = 1
    for (const k of ['smithy', 'hut', 'green', 'drill'] as const) { const s = r.base.places(k)[0]; if (s && r.base.count(k) === 0) { r.stone = 1e6; r.honey = 1e6; if (!r.whyNotBuild(k)) r.build(k, s) } }
    for (const b of r.base.buildings) if (b.kind !== 'keep') b.level = Math.max(b.level, 3)
    r.stone = Math.trunc(r.stoneRoom * 0.9); r.honey = Math.trunc(r.honeyRoom * 0.9)
    for (const t of ['spear', 'bow'] as never[]) for (let n = 0; n < 4 && !r.whyNotTrain(t); n++) r.train(t)
}
const model = await AppModel.open({ shell, field, fights: {} as Fights, player: { touched: none, front: none, prepare: async () => {}, play: none } as unknown as Parts['player'] })
model.setRealm(r); model.isTouch = innerWidth < 900; model.hidesWelcome = !location.hash.includes('new')
addEventListener('pointerdown', e => model.touched((e as PointerEvent).pointerType), true)
function Page() {
    const m = useModel(), s = villageSlots(m, Frame)
    return <Frame.GameShell {...s} {...(s.actions ? {} : { actions: undefined })} field={<><img src="/.build/village/field.png" alt="" />{s.field}</>} />
}
Thumbs.begin(await Art.load('/assets/art/'), new Worker('/.build/village/thumbs.worker.js', { type: 'module' }), '/assets/art/')
render(<ModelContext.Provider value={model}><Page /></ModelContext.Provider>, document.getElementById('page')!)

/** What is cut off, too small to touch, or lies over something else. */
function faults(): string[] {
    const found: string[] = [], box = document.querySelector('dialog[open]') ?? document.querySelector('.shell')!, isHand = document.querySelector<HTMLElement>('.shell')!.dataset['layout'] !== 'wide', name = (e: Element) => `${e.className} "${(e.ariaLabel ?? e.textContent ?? '').slice(0, 34)}"`
    const isSeen = (e: Element) => e.checkVisibility({ visibilityProperty: true }) && !e.closest('.by-fingers, .unseen, .shell-safe')
    for (const b of box.querySelectorAll('button')) if (isSeen(b)) {
        const q = b.getBoundingClientRect()
        if (isHand && (q.width < 43.5 || q.height < 43.5)) found.push(`small ${Math.round(q.width)}x${Math.round(q.height)} ${name(b)}`)
        if (!b.closest('.scroll-box, .tabs, dialog') && (q.left < -0.5 || q.top < -0.5 || q.right > innerWidth + 0.5 || q.bottom > innerHeight + 0.5)) found.push(`outside ${name(b)}`)
    }
    const holders = '.card-words, .game-button, .tabs button, .detail, .board, .anvil, .plan-bar, .asked, .picked, .strip, .resource .numbers, .cloth-header', walk = document.createTreeWalker(box, NodeFilter.SHOW_TEXT), range = document.createRange()
    for (let t = walk.nextNode(); t; t = walk.nextNode()) {
        const e = t.parentElement!, h = e.closest(holders)
        if (!h || !t.textContent!.trim() || !isSeen(e)) continue
        // Two lines, the rest behind "i"
        if (h.matches('.detail') && h.querySelector('.detail-more')?.checkVisibility()) continue
        range.selectNodeContents(t)
        const a = range.getBoundingClientRect(), q = h.getBoundingClientRect()
        if (a.left < q.left - 1 || a.right > q.right + 1 || a.top < q.top - 2 || a.bottom > q.bottom + 2) found.push(`cut ${name(h)}`)
    }
    for (const c of box.querySelectorAll('.cell')) { const w = c.querySelector('.card-words')!.getBoundingClientRect(), p = c.querySelector('.card-picture')!.getBoundingClientRect(), f = c.getBoundingClientRect(); if (p.height < 34 || w.bottom > f.bottom + 1) found.push(`picture ${Math.round(p.height)} ${name(c)}`) }
    const top = [...box.querySelectorAll('.shell-top > *, .shell-actions > *, .hand-bar, .picked, .elder, .zoom, .plaque .words')].filter(isSeen)
    for (const [n, a] of top.entries()) for (const b of top.slice(n + 1)) { const p = a.getBoundingClientRect(), q = b.getBoundingClientRect(); if (Math.min(p.right, q.right) - Math.max(p.left, q.left) > 1 && Math.min(p.bottom, q.bottom) - Math.max(p.top, q.top) > 1) found.push(`over each other ${name(a)} and ${name(b)}`) }
    return [...new Set(found)]
}
/** The part of the window where the field is seen. */
function share(): number { let n = 0, all = 0; for (let x = 5; x < innerWidth; x += 20) for (let y = 5; y < innerHeight; y += 20) { all++; if (document.elementFromPoint(x, y)?.closest('.shell-field') && !document.elementFromPoint(x, y)!.closest('.carved')) n++ } return n / all }
const findWall = () => { for (let x = 0; x < 64; x++) for (let y = 0; y < 64; y++) if (model.realm.base.walls.has(Spot.key(Spot.at(x, y)))) return Spot.at(x, y); return undefined }
/** Every picture is there. What did not come is a fault. */
const pictures = async () => { for (let n = 0; n < 100 && !Thumbs.store.isIdle; n++) await new Promise(go => setTimeout(go, 50)); await new Promise(requestAnimationFrame); return [...!Thumbs.store.isIdle ? ['pictures do not come'] : [], ...Thumbs.store.failed ? [`${Thumbs.store.failed} pictures failed`] : [], ...[...document.querySelectorAll<HTMLCanvasElement>('canvas.thumb')].filter(c => c.width > 0 && c.getBoundingClientRect().width > 0 && !c.getContext('2d')!.getImageData(0, 0, c.width, c.height).data.some((v, i) => i % 4 === 3 && v > 0)).map(() => 'an empty picture')] }
Object.assign(window, { pictures, model, faults, share, findWall })
