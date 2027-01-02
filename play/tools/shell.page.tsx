// The frame with a still picture as the field, for `tools/shell.ts`. The model is a stand-in, but Escape, back and letting go are the model's own.
import { render } from 'preact'
import './blocks.page.css'
import './shell.page.css'
import { Base } from '../src/core/Base.ts'
import { Kind } from '../src/core/Rules.ts'
import { AppModel } from '../src/ui/AppModel.ts'
import { ActionStyle, Board, GameButton, GameDialog, GamePage, GamePanel, NamePlaque, PicturePlate, ResourceBar, TokenArt } from '../src/ui/GameUI.tsx'
import { ModelContext, Observed, useModel, watch } from '../src/ui/observe.ts'
import type { FieldView } from '../src/ui/Ports.ts'
import { Corner, FieldCompass, GameShell, SteadyScroll, ZoomButtons } from '../src/ui/Shell.tsx'
import type { Token } from '../src/ui/Tokens.ts'
import { Turn } from '../src/view/View.ts'

const log: string[] = [], does = (what: string) => () => { log.push(what) }
class Stand extends Observed {
    page = 'village'; panel: string | undefined = undefined; hand: unknown = undefined; picked = undefined; question: string | undefined = undefined; notice: string | undefined = undefined; troubles: string[] = []; showsMore = false
    plan = undefined; shownBattle = undefined; isDragging = false; spot = undefined; cursor = undefined; shell = { on: {} as { back?: () => boolean } }
    letGo = AppModel.prototype.letGo; back = AppModel.prototype.back
    constructor() { super(); watch(this, ['page', 'panel', 'hand', 'question', 'notice', 'troubles', 'showsMore']) }
    refresh() {} closeNotice() { this.notice = undefined } closeTrouble() { this.troubles = this.troubles.slice(1) }
}
const stand = new Stand(), field = { zoom: does('zoom'), fit: does('fit'), onTurn: does('turn') } as unknown as FieldView
const base = new Base([[12, 12, 'keep'], [20, 9, 'quarry'], [8, 20, 'hive']].map(([x, y, kind], id) => ({ id, kind: kind as Kind, level: 1, at: { x, y } })) as unknown as ConstructorParameters<typeof Base>[0])
const does6: [Token, string][] = [['build', 'Build'], ['troops', 'Troops'], ['smithy', 'Smithy'], ['land', 'Land'], ['plan', 'Plan'], ['defence', 'Defence']]
const cards = (n: number) => Array.from({ length: n }, (_, k) => <div class="card" key={k} data-card={k}><PicturePlate stuff={(['clay', 'teal', 'honey', 'slate'] as const)[k % 4]!}><TokenArt token={does6[k % 6]![0]} /></PicturePlate><strong>{['Arrow Nest', 'Stone Thrower', 'Bramble Ring', 'Machine Gun', 'Searchlight'][k % 5]}</strong><GameButton work={does('card')}>{100 + k * 5}</GameButton></div>)
function Look() {
    const m = useModel() as unknown as Stand, isHome = m.page === 'village'
    return <GameShell
        top={<><ResourceBar token="crews" have={2} room={2} colors={['#6fdccb', '#178a7d']} label="Free crews" /><ResourceBar token="stone" have={26820} room={26820} colors={['#e4dccb', '#9c8f78']} label="Stone" /><ResourceBar token="honey" have={20730} room={26820} colors={['#ffcf55', '#e08a12']} label="Honey" /></>}
        actions={isHome && does6.map(([t, n]) => <ActionStyle key={t} token={t} title={n} isOn={m.panel === t} {...(t === 'troops' ? { count: '0/24' } : {})} work={() => { m.panel = m.panel === t ? undefined : t }} />)}
        field={<><img src="/.build/shell/field.jpg" alt="" /><Corner at="upper-left"><NamePlaque land="HOME" name="Birch Vale" line="Clan village · Keep level 8" level={8} /></Corner><Corner at="upper-right"><FieldCompass base={base} view={{ x: -600, y: 200, width: 1200, height: 700 }} turn={new Turn()} go={(x, y) => log.push(`go ${x.toFixed(1)} ${y.toFixed(1)}`)} /></Corner><Corner at="lower-left"><ZoomButtons field={field} /></Corner></>}
        panel={isHome && m.panel && <GamePanel title="Build" close={() => { m.panel = undefined }}><SteadyScroll name="Buildings"><div class="cards">{cards(24)}</div></SteadyScroll></GamePanel>}
        page={!isHome && <GamePage title="Trade" note="Caravans come by every morning. What you sell goes along the road."><SteadyScroll name="Offers"><div class="cards">{cards(40)}</div></SteadyScroll></GamePage>}
        foot={isHome && (m.hand ? <Board class="hint">Tap a free place for the Arrow Nest.<GameButton rank="primary" work={does('place')}>Place</GameButton><GameButton work={() => m.letGo()}>Cancel</GameButton></Board> : !m.panel && <Board class="hint">Train some troops at the Muster Green. A raid brings more than any quarry.<GameButton rank="primary" work={() => { m.question = 'land' }}>Show me</GameButton></Board>)} />
}
function Asked() { const m = useModel() as unknown as Stand; return <>{m.question && <GameDialog title="Enlarge the land?" text="The land grows by two squares on every side." token="land" escape={() => m.letGo()}><GameButton rank="primary" work={does('yes')}>Enlarge</GameButton><GameButton work={() => m.letGo()}>Not now</GameButton></GameDialog>}</> }
render(<ModelContext.Provider value={stand as unknown as AppModel}><Look /><Asked /></ModelContext.Provider>, document.getElementById('page')!)
const seen = (e: Element) => { const r = e.getBoundingClientRect(); return r.width > 2 && r.height > 2 && getComputedStyle(e).visibility !== 'hidden' }
Object.assign(window, { stand, log, faults: () => {
    const out: string[] = [], hand = parseFloat(getComputedStyle(document.querySelector('.shell')!).getPropertyValue('--hand'))
    if (document.documentElement.scrollWidth > innerWidth) out.push('the page is too wide')
    const all = [...document.querySelectorAll<HTMLElement>('.shell button')].filter(seen), inScroll = (e: Element) => !!e.closest('.scroll')
    for (const b of all) {
        const r = b.getBoundingClientRect(), n = b.textContent || b.ariaLabel
        if (r.width < hand - 0.5 || r.height < hand - 0.5) out.push(`small ${n} ${r.width}x${r.height}`)
        if (inScroll(b)) continue
        if (r.left < 0 || r.top < 0 || r.right > innerWidth || r.bottom > innerHeight) out.push(`outside ${n}`)
        // Its middle must be its own, unless a sheet or a veil lies over it
        const top = document.elementFromPoint(r.left + r.width / 2, r.top + r.height / 2)
        if (top && !b.contains(top) && !top.closest('.shell-panel, .shell-veil, .shell-more')) out.push(`covered ${n} by ${top.className}`)
    }
    for (const e of document.querySelectorAll<HTMLElement>('.shell h2, .shell .numbers, .shell .board, .shell .words')) if (seen(e) && e.scrollWidth > e.clientWidth + 1) out.push(`cut ${e.textContent}`)
    // The foot and the corner must not touch
    const a = document.querySelector('.shell-foot')?.getBoundingClientRect(), z = [...document.querySelectorAll('.zoom button')].filter(seen).map(b => b.getBoundingClientRect())
    if (a && z.some(r => r.right > a.left && r.left < a.right && r.bottom > a.top && r.top < a.bottom)) out.push('the foot lies on the zoom buttons')
    return out
} })
