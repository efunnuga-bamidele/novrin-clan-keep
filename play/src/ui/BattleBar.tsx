// `BattleBar.swift`: everybody who came along, each with the key that chooses it. Below the field, or at the right edge of a phone that lies.
import { useEffect, useRef } from 'preact/hooks'
import { Help, Troop } from '../core/Rules.ts'
import { Craft, type Stuff } from './GameUI.tsx'
import { Slots, type Slot } from './Lists.ts'
import { useModel } from './observe.ts'
import type { Fight } from './Ports.ts'
import { Thumb, Thumbs } from './Thumbs.tsx'
import './raids.css'

const numberKeys = '1234567890-', helpKeys: Record<string, Help> = { d: 'balm', f: 'ward', g: 'roots' }

export function BattleBar({ fight }: { fight: Fight }) {
    const m = useModel(), all = fight.battle.setup.army, slots = Slots.of(all), box = useRef<HTMLDivElement>(null), first = slots.findIndex(s => s.choice.is === 'help')
    // On Windows the keys work wherever the focus is; the field takes its own first and keeps them
    useEffect(() => {
        const key = (e: KeyboardEvent) => {
            const on = e.target as Element
            if (e.defaultPrevented || e.ctrlKey || e.metaKey || e.altKey || m.question || fight.isDone || on.closest?.('input, dialog')) return
            const n = numberKeys.indexOf(e.key) + 1, help = helpKeys[e.key.toLowerCase()], choice = n > 0 ? Slots.choice(n, all) : help && all.get(help) > 0 ? { is: 'help' as const, help } : undefined
            if (choice) { e.preventDefault(); m.chooseFighter(choice) }
        }
        addEventListener('keydown', key)
        return () => removeEventListener('keydown', key)
    }, [m, fight])
    const chosen = fight.choice && (fight.choice.is === 'troop' ? fight.choice.troop : fight.choice.help)
    useEffect(() => { box.current?.querySelector('[aria-pressed="true"]')?.scrollIntoView({ block: 'nearest', inline: 'nearest' }) }, [chosen])
    const slot = ({ choice, name, key }: Slot) => {
        const what = choice.is === 'troop' ? choice.troop : choice.help, n = fight.status.left.get(what), isOn = chosen === what
        const stuff: Stuff = n === 0 ? 'slate' : choice.is === 'help' ? 'honey' : Craft.ofTroop(choice.troop), hint = m.isTouch ? undefined : key
        const about = choice.is === 'troop' ? `${Troop.goesFor(choice.troop)}. ${Troop.strong(choice.troop)}` : Help.about(choice.help)
        return <button type="button" class={`slot ${stuff}${choice.is === 'help' ? ' help' : ''}`} aria-pressed={isOn} disabled={n === 0 || fight.isDone} aria-label={`${name}, ${n} left`} aria-keyshortcuts={hint} title={`${name}${hint ? ` (${hint})` : ''}: ${about}`} onClick={() => m.chooseFighter(choice)}>
            <span class="slot-picture"><Thumb image={choice.is === 'troop' ? Thumbs.troop(choice.troop) : Thumbs.help(choice.help)} width="100%" height="100%" /></span>
            <span class="slot-name" style={Craft.fitting(name, 11.5, '100cqw - 6px', 'bold')}>{name}</span>
            {hint && <kbd aria-hidden="true">{hint}</kbd>}<span class="slot-left" aria-hidden="true">{n}</span>
        </button>
    }
    return <div ref={box} class="battle-bar" role="group" aria-label="Troops" data-many={slots.length > 5 || undefined}>
        {slots.map((s, n) => <>{n === first && n > 0 && <i class="split" aria-hidden="true" />}{slot(s)}</>)}
        {slots.length === 0 && <p>No troops. Train some in your village.</p>}
    </div>
}
