// Raids and battles with the real model and a still picture as the field, for `tools/raids.ts`.
import { render } from 'preact'
import '../src/core/Base.ts'
import { Help, Troop } from '../src/core/Rules.ts'
import { Realm } from '../src/core/Realm.ts'
import { AppModel } from '../src/ui/AppModel.ts'
import { Fight } from '../src/ui/Fight.ts'
import { fightSlots } from '../src/ui/FightPage.tsx'
import { ModelContext, useModel } from '../src/ui/observe.ts'
import { RaidsPage } from '../src/ui/RaidsPage.tsx'
import { GameShell } from '../src/ui/Shell.tsx'
import { Thumbs } from '../src/ui/Thumbs.tsx'
import { Art } from '../src/view/Art.ts'
import './blocks.page.css'

const files = new Map<string, string>(), nothing = () => {}
const shell = { kind: 'desktop', version: '1', insets: { top: 0, right: 0, bottom: 0, left: 0 }, inFront: true, on: {}, read: async (n: string) => files.get(n) ?? null, write: async (n: string, t: string) => { files.set(n, t) }, list: async () => [...files.keys()], setAside: async () => null, exportFile: async () => true, importFile: async () => null, leaveFullScreen: async () => false }
let isFighting = false
const field = { field: { get isFighting() { return isFighting }, begin: () => { isFighting = true }, end: () => { isFighting = false }, draw: nothing, happen: nothing, showBorder: nothing, isCalm: () => false }, show: nothing, fit: nothing, zoom: nothing, look: nothing, reveal: nothing, give: nothing, viewPoint: () => ({ x: 0, y: 0 }), drawAhead: nothing, check: nothing, rest: nothing, takeKeys: nothing, places: () => [], title: () => '' }
// Two battles of one moment with the same number count as one
let time = 1_800_000_000
const [m, book] = await Promise.all([AppModel.open({ shell, field, fights: { live: Fight.live, replayed: Fight.again }, player: { touched: nothing, front: nothing, prepare: async () => {}, play: nothing }, now: () => time++, beat: () => performance.now(), start: () => 7n } as unknown as Parameters<typeof AppModel.open>[0]),
    fetch('/test/golden/realms.json').then(r => r.json()), Art.load('/assets/art/').then(a => Thumbs.begin(a, new Worker('/.build/raids/thumbs.worker.js', { type: 'module' }), '/assets/art/'))])
// The book keeps the land's fields beside the others
const whole = (s: Record<string, unknown>) => { const base: Record<string, unknown> = {}, j: Record<string, unknown> = { base }; for (const k in s) if (k.startsWith('base.')) base[k.slice(5)] = s[k]; else j[k] = s[k]; return j }
const start = (book as { start: Record<string, unknown> }[]).map(b => JSON.stringify(whole(b.start))).sort((a, b) => b.length - a.length)[0]!
const fresh = (each: number, kinds = 12) => {
    const r = Realm.from(JSON.parse(start))
    Troop.allCases.forEach((t, n) => { r.army.troops[Troop.number(t)] = n < kinds ? each : 0 }); Help.allCases.forEach(h => { r.army.helps[Help.number(h)] = kinds > 4 ? 2 : 0 })
    for (let n = 0; n < 7; n++) r.stars[n] = 7
    m.setRealm(r); m.hidesWelcome = true; m.closeNotice()
}
const run = (seconds: number) => { for (let n = 0; n < seconds * 10; n++) m.frame(0.1) }
const land = (far = 1) => { const f = m.shownBattle!; for (const t of Troop.allCases) { let n = f.battle.left.get(t); if (!n) continue; m.chooseFighter({ is: 'troop', troop: t }); for (let i = 0; n-- > 0; i++) m.order(far + i % 25, far) } }
const raid = (each: number, n: number, kinds?: number) => { fresh(each, kinds); m.page = 'raids'; m.target = { is: 'village', n }; m.scout(m.target) }
const scenes: Record<string, () => void> = {
    raids: () => { fresh(3); m.page = 'raids'; m.target = { is: 'village', n: 8 } }, endless: () => { scenes['raids']!(); m.target = { is: 'endless', number: 482911, strength: 5 } },
    scout: () => raid(3, 8, 4), clash: () => { raid(2, 8); m.order(1, 1); m.order(2, 1); run(4) }, paused: () => { scenes['clash']!(); m.pause() }, ask: () => { scenes['clash']!(); m.callHome() },
    won: () => { raid(12, 1); land(); run(190) }, lost: () => { raid(1, 7, 1); land(); run(190) },
    replay: () => { scenes['won']!(); m.watchAgain(); m.seek(200) }, lesson: () => { fresh(3); m.startLesson(2) },
}
const picture = <img src="/.build/raids/field.png" alt="" onPointerDown={e => { const r = e.currentTarget.getBoundingClientRect(); m.order((e.clientX - r.left) / r.width * 32, (e.clientY - r.top) / r.height * 32) }} />
function Window() { const m = useModel(), f = m.shownBattle; return <GameShell {...(f ? fightSlots(m, f, picture) : { field: picture, page: m.page === 'raids' && <RaidsPage /> })} /> }
render(<ModelContext.Provider value={m}><Window /></ModelContext.Provider>, document.getElementById('page')!)
let last = performance.now()
const beat = (t: number) => { if ((window as unknown as { runs: boolean }).runs) m.frame(Math.min(0.1, (t - last) / 1000)); last = t; requestAnimationFrame(beat) }
requestAnimationFrame(beat)
/** Every picture is there. What did not come is a fault. */
const pictures = async () => { for (let n = 0; n < 100 && !Thumbs.store.isIdle; n++) await new Promise(go => setTimeout(go, 50)); await new Promise(requestAnimationFrame); return [...!Thumbs.store.isIdle ? ['pictures do not come'] : [], ...Thumbs.store.failed ? [`${Thumbs.store.failed} pictures failed`] : [], ...[...document.querySelectorAll<HTMLCanvasElement>('canvas.thumb')].filter(c => c.width > 0 && c.getBoundingClientRect().width > 0 && !c.getContext('2d')!.getImageData(0, 0, c.width, c.height).data.some((v, i) => i % 4 === 3 && v > 0)).map(() => 'an empty picture')] }
const scrolls = (e: Element) => { const s = getComputedStyle(e); return /auto|scroll/.test(s.overflowY + s.overflowX) }
Object.assign(window, { m, pictures, isReady: true, scene: (n: string) => { if (m.shownBattle) { m.question = undefined; if (!m.shownBattle.isDone) m.callHome(true); m.close() } m.page = 'village'; scenes[n]!() }, faults: () => {
    const out: string[] = [], hand = parseFloat(getComputedStyle(document.querySelector('.shell')!).getPropertyValue('--hand'))
    if (document.documentElement.scrollWidth > innerWidth) out.push('the page is too wide')
    for (const b of document.querySelectorAll<HTMLElement>('.shell button, .shell input')) {
        const r = b.getBoundingClientRect(), n = b.ariaLabel || b.textContent, least = b.matches('.slot') ? 51.5 : hand
        if (r.width < 3 || getComputedStyle(b).visibility === 'hidden') continue
        if (r.width < least - 0.5 || r.height < least - 0.5) out.push(`small ${n} ${r.width.toFixed()}x${r.height.toFixed()}`)
        if (b.closest('.scroll, .battle-bar, .end-body')) continue
        if (r.left < 0 || r.top < 0 || r.right > innerWidth + 0.5 || r.bottom > innerHeight + 0.5) out.push(`outside ${n}`)
        const top = document.elementFromPoint(r.left + r.width / 2, r.top + r.height / 2)
        if (top && !b.contains(top) && !top.closest('.over, dialog')) out.push(`covered ${n} by ${top.className}`)
    }
    const walk = document.createTreeWalker(document.getElementById('page')!, NodeFilter.SHOW_TEXT)
    for (let t = walk.nextNode(); t; t = walk.nextNode()) {
        const own = t.parentElement!, style = getComputedStyle(own)
        if (!t.textContent!.trim() || style.visibility === 'hidden' || own.closest('.unseen')) continue
        const range = document.createRange(); range.selectNodeContents(t); const r = range.getBoundingClientRect()
        if (r.width < 1) continue
        let isIn = false
        for (let e: Element | null = own; e && e.id !== 'page'; e = e.parentElement) {
            if (scrolls(e)) { if (r.right > e.getBoundingClientRect().right + 1 && !e.matches('.battle-bar')) out.push(`wide ${t.textContent}`); isIn = true; break }
            const q = e.getBoundingClientRect()
            if (getComputedStyle(e).overflowX === 'hidden' && (r.left < q.left - 1.5 || r.right > q.right + 1.5 || r.top < q.top - 3 || r.bottom > q.bottom + 3)) out.push(`cut ${t.textContent}`)
        }
        if (!isIn && (r.left < -1 || r.right > innerWidth + 1 || r.top < -1 || r.bottom > innerHeight + 1)) out.push(`off ${t.textContent}`)
    }
    const bar = document.querySelector('.fight-bar'); if (bar) { const all = [...bar.querySelectorAll('.fight-title strong, .fight-marks, .share, .fight-time, .speeds, .speed-one, .fight-tools')].map(e => [e.className || 'title', e.getBoundingClientRect()] as const).filter(([, r]) => r.width > 0); for (const [a, r] of all) for (const [b, q] of all) if (a < b && r.right > q.left + 1 && q.right > r.left + 1 && r.bottom > q.top + 1 && q.bottom > r.top + 1) out.push(`${a} lies on ${b}`) }
    return [...new Set(out)]
} })
