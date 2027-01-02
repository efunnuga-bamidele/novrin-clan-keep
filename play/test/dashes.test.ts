import assert from 'node:assert/strict'
import { test } from 'node:test'
import { dashedRing } from '../src/view/View.ts'

test('A dashed ring has its dashes where the Mac has them', () => {
    const dashes: [number, number][][] = []
    dashedRing(200, (x, y) => void dashes.push([[x, y]]), (x, y) => void dashes.at(-1)!.push([x, y]))
    const lines = dashes.filter(d => d.length > 1)
    // `CGPath(ellipseIn:)` of 400 by 200, `copy(dashingWithPhase: 0, lengths: [14, 10])`; there y goes up
    const mac = [[200, 0, 198.108, 13.81], [194.612, 23.153, 187.351, 35.076], [180.9, 42.703, 170.626, 52.197]]
    for (const [n, [x, y, toX, toY]] of mac.entries()) for (const [is, wants] of [[lines[n]![0]!, [x, -y!]], [lines[n]!.at(-1)!, [toX, -toY!]]] as const) assert.ok(Math.hypot(is[0] - wants[0]!, is[1] - wants[1]!) < 0.2, `dash ${n}: ${is} is not ${wants}`)
})
