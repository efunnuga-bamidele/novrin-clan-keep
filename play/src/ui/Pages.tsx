import { useModel } from "./observe.ts"

/** For now a plain list of buttons, until the pages of the Mac app are here. */
export function Pages() {
    const m = useModel(), f = m.shownBattle, r = m.realm
    return <nav class="pages">
        <p>{r.stone} stone, {r.honey} honey, {r.coins} coins{f ? `. ${f.title}: ${f.status.seconds} s, ${f.status.outcome.share}%` : ""}</p>
        {m.question && <p role="alert">{"text" in m.question ? m.question.text : m.question.is}</p>}
        <p role="status">{m.notice}</p>
        {f ? <>
            <button onClick={() => m.pause()} disabled={!m.canPause}>{f.isPaused ? "Go On" : "Pause"}</button>
            <button onClick={() => f.isDone ? m.close() : m.callHome()}>{f.isDone ? "Close" : "Call Home"}</button>
        </> : <>
            <button onClick={() => { m.panel = m.panel ? undefined : "build" }}>{m.panel ? "Close" : "Open Panel"}</button>
            <button onClick={() => { m.panel = undefined; m.choose("hive") }}>Place a Hive</button>
            <button onClick={() => m.train("spear")}>Train</button>
            <button onClick={() => m.scout(m.target)}>Raid</button>
            {m.areRaidersNear && <button onClick={() => m.meetRaiders()}>Meet the Raiders</button>}
        </>}
        <button onClick={() => m.turnView(1)}>Turn</button>
    </nav>
}
