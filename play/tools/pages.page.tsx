// One page beside the village, for `tools/pages.ts`: `#settings`, with `-touch` for fingers.
import { render } from 'preact'
import { CountryPage } from '../src/ui/CountryPage.tsx'
import { FestivalPage } from '../src/ui/FestivalPage.tsx'
import { ModelContext } from '../src/ui/observe.ts'
import { BattlesPage, LearnPage, SettingsPage } from '../src/ui/OtherPages.tsx'
import { Thumbs } from '../src/ui/Thumbs.tsx'
import { LifePanel, LifeStrip, TradePage } from '../src/ui/WorldPages.tsx'
import { Art } from '../src/view/Art.ts'
import { countryRealm } from './standin/country.ts'
import { standInModel, tradingRealm } from './standin/model.ts'
/** The strip over its panel, as the village shows them. */
const Life = () => <div class="page" style={{ display: 'flex', flexDirection: 'column', gap: '8px', alignItems: 'center', padding: '6px' }}><LifeStrip /><LifePanel /></div>
const pages = { country: CountryPage, trade: TradePage, life: Life, festivals: FestivalPage, battles: BattlesPage, nothing: BattlesPage, learn: LearnPage, settings: SettingsPage }, [name, touch] = location.hash.slice(1).split('-'), Page = pages[name as keyof typeof pages], m = await standInModel([], name !== 'nothing')
Thumbs.begin(await Art.load('/assets/art/'), new Worker('/.build/pages/thumbs.worker.js', { type: 'module' }), '/assets/art/')
m.isTouch = touch !== undefined
if (name === 'trade' || name === 'life') m.setRealm(tradingRealm(await (await fetch('/test/golden/realms.json')).json()))
if (name === 'country') m.setRealm(countryRealm(await (await fetch('/test/golden/realms.json')).json()))
render(<ModelContext.Provider value={m}><div style={{ position: 'fixed', inset: 0, background: '#47210f' }}><Page /></div></ModelContext.Provider>, document.body)
/** When no new picture has come for 0.8 s: a picture on its way shows only the colour of its ground. */
const eye = new OffscreenCanvas(1, 1).getContext('2d', { willReadFrequently: true })!, middle = (c: HTMLCanvasElement) => { eye.clearRect(0, 0, 1, 1); eye.drawImage(c, c.width >> 1, c.height >> 1, 1, 1, 0, 0, 1, 1); return eye.getImageData(0, 0, 1, 1).data }
const settled = async () => { let last = '', same = 0; for (let n = 0; n < 100 && same < 16; n++) { await new Promise(go => setTimeout(go, 50)); const now = [...document.querySelectorAll<HTMLCanvasElement>('canvas.thumb')].map(c => `${c.width} ${middle(c)}`).join(); same = now === last && !/ 0,0,0,0/.test(now) ? same + 1 : 0; last = now } }
Object.assign(window, { settled, cut: () => {
    const out: string[] = [], box = document.querySelector('.scroll-box')
    if (box && box.scrollWidth > box.clientWidth) out.push(`page ${box.scrollWidth} > ${box.clientWidth}`)
    const column = document.querySelector<HTMLElement>('.pg-column'), most = { festivals: 900, learn: 1120, settings: 820 }[name!]
    if (column && most && column.offsetWidth > most) out.push(`wide ${column.offsetWidth} > ${most}`)
    for (const e of document.querySelectorAll<HTMLElement>('.page *')) {
        if (e.closest('svg, .cloth, .near')) continue
        const r = e.getBoundingClientRect(), t = `${e.tagName}.${e.className} "${e.textContent.slice(0, 30)}"`
        if (r.right > innerWidth + 0.5 || r.left < -0.5) out.push(`outside ${t}`)
        if (getComputedStyle(e).display !== 'inline' && e.scrollWidth > e.clientWidth + 1 && e.clientWidth > 0 && !e.matches('.pg-banner')) out.push(`cut ${t} ${e.scrollWidth} > ${e.clientWidth}`)
        if (innerWidth < 900 && e.matches('button, .pg-choice label, .pg-pick, input') && (r.width < 43.5 || r.height < 43.5)) out.push(`small ${t} ${r.width} x ${r.height}`)
    }
    return out
} })
