// A weekly gathering with rewards for playing at your own pace (`FestivalPage.swift`).
import { Festival } from '../core/Realm.ts'
import { Coin, Craft, GameButton, GamePage, WorkBar } from './GameUI.tsx'
import { useModel } from './observe.ts'
import './pages.css'
import { SteadyScroll } from './Shell.tsx'
import { GoodsLine } from './Thumbs.tsx'
import type { Token } from './Tokens.ts'

const tokens: readonly Token[] = ['raids', 'star', 'defence']
export function FestivalPage() {
    const m = useModel(), f = m.realm.festival
    if (!f) return <GamePage title="Festival" note="The next gathering is being prepared."><div class="pg-middle"><Coin token="festival" size={190} /></div></GamePage>
    return <GamePage title="Festival" note="Weekly clan challenges and gifts."><SteadyScroll name="Festival"><div class="pg-column" style={{ maxWidth: '900px' }}>
        <div class="pg-banner"><Garland /><Coin token="festival" size={96} /><div>
            <p style={Craft.font(11)} class="pg-over">CLAN GATHERING</p><h3 class="inked" style={Craft.font(30)}>{Festival.name(f)}</h3><p style={Craft.font(13, 'semibold')}>A fresh set of goals arrives every Monday (UTC).</p></div></div>
        {Festival.goals.map((goal, i) => {
            const progress = m.realm.festivalProgress(i), isClaimed = f.claimed.has(i), isReady = !isClaimed && progress >= goal, gift = Festival.rewards[i], title = Festival.titles[i]
            return <div key={i} class="niche pg-goal" role="group" aria-label={title}><Coin token={tokens[i]} size={64} />
                <div class="pg-grow"><strong class="inked" style={Craft.font(17)}>{title}</strong><div class="pg-progress"><WorkBar part={progress / goal} name={title} /><span style={Craft.font(14)}>{progress} / {goal}</span></div></div>
                <div class="pg-end"><GoodsLine stone={gift.stone} honey={gift.honey} size={15} /><GameButton class="pg-collect" rank={isReady ? 'primary' : 'secondary'} size={14} isDisabled={!isReady} label={`${isClaimed ? 'Collected' : 'Collect'}: ${title}`} work={() => m.claimFestival(i)}>{isClaimed ? 'Collected' : 'Collect'}</GameButton></div>
            </div>
        })}
    </div></SteadyScroll></GamePage>
}
/** Pennants in teal, clay and honey on two cords. Always as wide as on the Mac's page: a narrow banner shows the left part. */
function Garland() {
    const tones = [['#2fb9aa', '#0f8479'], ['#ec8362', '#be4529'], ['#ffd56b', '#ef9f22']]
    return <svg class="pg-garland" width="900" height="60" viewBox="0 0 900 60" aria-hidden="true">{[true, false].flatMap((far, n) => {
        const most = far ? 6 : 4, span = 900 / most, top = far ? -4 : 4, sag = far ? 30 : 26
        return Array.from({ length: most }, (_, k) => <g key={`${n} ${k}`}><path d={`M${k * span} ${top}q${span / 2} ${sag} ${span} 0`} fill="none" stroke="#24140b" stroke-opacity={far ? 0.35 : 1} stroke-width="2.5" />
            {[0, 1, 2, 3, 4].map(j => { const u = (j + 0.5) / 5, w = far ? 8 : 12, t = tones[(j + k * 5 + n) % 3]; return <path key={j} d={`M${k * span + u * span - w} ${top + 2 * u * (1 - u) * sag}h${w * 2}l${-w} ${far ? 15 : 24}Z`} fill={t[far ? 1 : 0]} fill-opacity={far ? 0.35 : 1} stroke={far ? 'none' : '#24140b'} stroke-width="2" stroke-linejoin="round" /> })}</g>)
    })}</svg>
}
