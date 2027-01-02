import assert from 'node:assert/strict'
import { readdirSync, readFileSync } from 'node:fs'
import { join } from 'node:path'
import { test } from 'node:test'

const ui = join(import.meta.dirname, '../src/ui')

/** Every rule that begins with a plain class of its own, as `.land { … }`. All style files are in force on every page. */
function owned(css: string): Set<string> {
    const all = new Set<string>()
    for (const [, head] of css.replace(/\/\*[\s\S]*?\*\//g, '').matchAll(/([^{}]+)\{/g)) for (const s of head!.split(',')) { const m = /^\s*\.([a-z][\w-]*)\s*$/.exec(s); if (m) all.add(m[1]!) }
    return all
}
test('no page gives a style to a class of another one', () => {
    const files = readdirSync(ui).filter(f => f.endsWith('.css')), text = Object.fromEntries(files.map(f => [f, readFileSync(join(ui, f), 'utf8')]))
    const faults: string[] = []
    for (const f of files.filter(f => f !== 'game.css')) for (const c of owned(text[f]!)) for (const other of files) if (other !== f && owned(text[other]!).has(c)) faults.push(`.${c} in ${f} and ${other}`)
    // The building blocks name some parts only below their own block, as `.plaque .land`
    const parts = new Set([...text['game.css']!.matchAll(/\.[a-z][\w-]* \.([a-z][\w-]*)/g)].map(m => m[1]!))
    for (const f of files.filter(f => f !== 'game.css')) for (const c of owned(text[f]!)) if (parts.has(c)) faults.push(`.${c} in ${f}, a part of a block`)
    assert.deepEqual(faults, [])
})
