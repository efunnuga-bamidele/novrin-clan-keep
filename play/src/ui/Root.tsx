import { useEffect, useLayoutEffect, useRef } from "preact/hooks"
import type { AppModel } from "./AppModel.ts"
import { ModelContext, useModel } from "./observe.ts"
import { Pages } from "./Pages.tsx"

/** `field` exists before the page: it is only put in its place. */
function Window({ field }: { field: HTMLElement }) {
    const m = useModel(), place = useRef<HTMLDivElement>(null)
    useLayoutEffect(() => { place.current!.append(field) }, [field])
    useEffect(() => { document.documentElement.dataset.light = m.isLight ? "day" : "evening" }, [m.isLight])
    return <>
        <div class="place" ref={place} />
        <Pages />
        <p class="spoken" aria-live="polite" key={m.spoken.n}>{m.spoken.text}</p>
        {m.troubles[0] && <div class="trouble" role="alert"><p>{m.troubles[0]}</p><button onClick={() => m.closeTrouble()}>Close</button></div>}
    </>
}
export const Root = ({ model, field }: { model: AppModel, field: HTMLElement }) => <ModelContext.Provider value={model}><Window field={field} /></ModelContext.Provider>
export const Fault = ({ text }: { text: string }) => <main class="fault"><h1>Novrin Clan Keep cannot start</h1><p>{text}</p></main>
