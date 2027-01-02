import assert from 'node:assert/strict'
import { test } from 'node:test'
import { Pace } from '../src/view/Pace.ts'

const run = (gaps: number[]) => { const p = new Pace(); return gaps.map(g => p.isTooSlow(g)).filter(x => x).length }
test('six slow frames in a row are too slow, and it is said once', () => { assert.equal(run(Array(40).fill(1.4)), 1); assert.equal(run(Array(6).fill(0.21)), 1) })
test('a phone that loads is not too slow', () => { assert.equal(run([0.26, 0.24, 0.03, 0.22, 0.22, 0.22, 0.22, 0.22, 0.016]), 0) })
