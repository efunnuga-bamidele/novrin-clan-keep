import assert from 'node:assert/strict'
import { test } from 'node:test'
import { barOf, hasRail, layoutOf, lettersOf } from '../src/ui/Layout.ts'

test('every window gets its shape', () => {
    for (const [w, h, want, rail] of [[1280, 800, 'wide', true], [900, 480, 'wide', true], [900, 700, 'wide', true], [1100, 1000, 'wide', true], [899, 500, 'lying', true], [1000, 479, 'lying', true], [780, 360, 'lying', true],
        [360, 780, 'narrow', false], [360, 740, 'narrow', false], [599, 900, 'narrow', false], [840, 932, 'open', false], [932, 840, 'open', true], [932, 790, 'open', true], [600, 600, 'open', false]] as const) {
        assert.equal(layoutOf(w, h), want, `${w}x${h}`); assert.equal(hasRail(want, w, h), rail, `${w}x${h}`)
    }
})
test('the bar fits its edge, with large buttons and at most five on a phone', () => {
    assert.deepEqual(barOf('wide', 780, 8), { side: 66, shown: 8 })
    assert.equal(barOf('open', 840, 8).shown, 8)
    for (const l of ['wide', 'open', 'lying', 'narrow'] as const) for (let length = 300; length < 1000; length += 7) {
        const b = barOf(l, length, 8), n = b.shown === 8 ? 8 : b.shown + 1
        assert.ok(b.side >= 44 && b.side * n + 6 * (n - 1) <= length, `${l} ${length}: ${n} of ${b.side}`)
        if (l === 'narrow' || l === 'lying') assert.equal(n, 5)
    }
})
test('letters grow with the system, within bounds', () => { assert.equal(lettersOf(1), 1); assert.equal(lettersOf(1.15), 1.15); assert.equal(lettersOf(2), 1.3); assert.equal(lettersOf(0.5), 0.9); assert.equal(lettersOf(NaN), 1) })
