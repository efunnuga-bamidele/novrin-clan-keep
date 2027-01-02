import assert from 'node:assert/strict'
import { test } from 'node:test'
import { Awake } from '../src/view/Awake.ts'

test('a frame that comes after its moment is drawn all the same, and only that one', () => {
    const a = new Awake()
    a.wake(10, 0.25)
    assert.equal(a.takes(22.5), true)
    assert.equal(a.takes(22.6), false)
})
test('quick frames go on until the moment is over, and a shorter wish does not end it', () => {
    const a = new Awake()
    assert.equal(a.takes(0.1), false)
    a.wake(1, 0.25); a.wake(1, 0.1)
    assert.deepEqual([1.01, 1.1, 1.24, 1.26].map(t => a.takes(t)), [true, true, true, false])
})
