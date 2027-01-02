// The whole window: the one field, and the page or the battle that the model is at.
import type { FunctionComponent } from "preact"
import { useEffect, useLayoutEffect, useRef } from "preact/hooks"
import type { AppModel } from "./AppModel.ts"
import { FestivalPage } from "./FestivalPage.tsx"
import { fightSlots } from "./FightPage.tsx"
import { GamePage } from "./GameUI.tsx"
import { ModelContext, useModel } from "./observe.ts"
import { BattlesPage, LearnPage, SettingsPage } from "./OtherPages.tsx"
import type { Page } from "./Ports.ts"
import { RaidsPage } from "./RaidsPage.tsx"
import { Corner, FieldCompass, GameShell, SteadyScroll, ZoomButtons } from "./Shell.tsx"
import { villageSlots } from "./VillagePage.tsx"
import { LifePanel, LifeStrip, TradePage } from "./WorldPages.tsx"

// Until the real one is here: import { CountryPage } from "./CountryPage.tsx"
const CountryPage = () => <GamePage title="Country">{null}</GamePage>
const pages: Record<Exclude<Page, "village">, FunctionComponent> = { trade: TradePage, country: CountryPage, raids: RaidsPage, battles: BattlesPage, festivals: FestivalPage, learn: LearnPage, settings: SettingsPage }

/** `field` exists before the page: it is only put in its place, and stays there while pages come and go over it. */
function Place({ field }: { field: HTMLElement }) {
    const place = useRef<HTMLDivElement>(null)
    useLayoutEffect(() => { place.current!.append(field) }, [field])
    return <div class="place" ref={place} />
}
function Window({ field }: { field: HTMLElement }) {
    const m = useModel(), f = m.shownBattle, place = <Place field={field} />
    useEffect(() => { document.documentElement.dataset.light = m.isLight ? "day" : "evening" }, [m.isLight])
    const slots = () => {
        if (f) return fightSlots(m, f, place)
        if (m.page !== "village") { const Page = pages[m.page]; return { field: <>{place}</>, page: <Page /> } }
        const compass = <FieldCompass base={m.plan?.base ?? m.realm.base} view={m.sight} turn={m.turn} go={(x, y) => m.field.look(x, y)} />
        const v = villageSlots(m, { SteadyScroll, Corner, ZoomButtons, life: () => <LifePanel />, strip: <LifeStrip />, compass })
        return { ...v, field: <>{place}{v.field}</> }
    }
    return <><GameShell {...slots()} /><p class="spoken" aria-live="polite" key={m.spoken.n}>{m.spoken.text}</p></>
}
export const Root = ({ model, field }: { model: AppModel, field: HTMLElement }) => <ModelContext.Provider value={model}><Window field={field} /></ModelContext.Provider>
export const Fault = ({ text }: { text: string }) => <main class="fault"><h1>Novrin Clan Keep cannot start</h1><p>{text}</p></main>
