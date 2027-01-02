// One page beside the village, for `tools/pages.ts`: `#settings`, with `-touch` for fingers.
import { render } from 'preact'
import { FestivalPage } from '../src/ui/FestivalPage.tsx'
import { ModelContext } from '../src/ui/observe.ts'
import { BattlesPage, LearnPage, SettingsPage } from '../src/ui/OtherPages.tsx'
import { standInModel } from './standin/model.ts'
const pages = { festivals: FestivalPage, battles: BattlesPage, nothing: BattlesPage, learn: LearnPage, settings: SettingsPage }, [name, touch] = location.hash.slice(1).split('-'), Page = pages[name as keyof typeof pages], m = await standInModel([], name !== 'nothing')
m.isTouch = touch !== undefined
render(<ModelContext.Provider value={m}><div style={{ position: 'fixed', inset: 0, background: '#47210f' }}><Page /></div></ModelContext.Provider>, document.body)
Object.assign(window, { cut: () => {
    const out: string[] = [], box = document.querySelector('[role=region]')
    if (box && box.scrollWidth > box.clientWidth) out.push(`page ${box.scrollWidth} > ${box.clientWidth}`)
    const column = document.querySelector<HTMLElement>('.pg-column'), most = { festivals: 900, learn: 1120, settings: 820 }[name!]
    if (column && most && column.offsetWidth > most) out.push(`wide ${column.offsetWidth} > ${most}`)
    for (const e of document.querySelectorAll<HTMLElement>('.page *')) {
        if (e.closest('svg, .cloth, .near')) continue
        const r = e.getBoundingClientRect(), t = `${e.tagName}.${e.className} "${e.textContent.slice(0, 30)}"`
        if (r.right > innerWidth + 0.5 || r.left < -0.5) out.push(`outside ${t}`)
        if (getComputedStyle(e).display !== 'inline' && e.scrollWidth > e.clientWidth + 1 && e.clientWidth > 0 && !e.matches('.pg-banner')) out.push(`cut ${t} ${e.scrollWidth} > ${e.clientWidth}`)
        if (innerWidth < 900 && e.matches('button, .pg-choice label, input[type=range]') && (r.width < 43.5 || r.height < 43.5)) out.push(`small ${t} ${r.width} x ${r.height}`)
    }
    return out
} })
