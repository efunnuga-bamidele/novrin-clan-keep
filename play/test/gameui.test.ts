import assert from 'node:assert/strict'
import { test } from 'node:test'
import { ems, isWorthAPulse, marksOf, tokenOf, tokens } from '../src/ui/Tokens.ts'

test('every token is drawn, with whole numbers and inside its square', () => {
    for (const t of tokens) {
        const all = marksOf(t)
        assert.ok(all.length > 0, t)
        for (const m of all) {
            assert.match(m.d, /^M[-\d. MLQCAZ]+$/, t)
            for (const n of m.d.match(/-?\d+(\.\d+)?/g)!) assert.ok(Number(n) > -12 && Number(n) < 112, `${t}: ${n}`)
        }
    }
    assert.equal(tokenOf('festivals'), 'festival'); assert.equal(tokenOf('village'), 'village'); assert.equal(tokenOf('learn'), 'learn')
})
test('a coin jumps for what was won, not for what flows in', () => {
    assert.ok(isWorthAPulse(100, 104, 0)); assert.ok(!isWorthAPulse(100, 103, 0)); assert.ok(!isWorthAPulse(100, 140, 1000)); assert.ok(!isWorthAPulse(100, 40, 0))
})
test('wide letters are counted wider than narrow ones', () => { assert.ok(ems('Mill') < ems('Mmmm')); assert.ok(ems('How to Play') > 5 && ems('How to Play') < 8) })
