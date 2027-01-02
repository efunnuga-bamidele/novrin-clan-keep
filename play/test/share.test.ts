import assert from 'node:assert/strict'
import { test } from 'node:test'
import { share } from '../src/view/Art.ts'

/** Seconds until so many pictures are there, when drawing alone takes so long and each picture takes its time. */
function seconds(pictures: number, drawing: number, each: number, budget = share): number {
    let t = 0, before = 0, last = 0
    while (pictures > 0) {
        const ms = budget(Math.min(last, before)); before = last
        let used = 0
        while (pictures > 0 && used < ms) { used += each; pictures-- }
        last = Math.min(0.25, drawing + used / 1000); t += drawing + used / 1000
    }
    return t
}

test('a machine whose frames take half a second has its pictures after some of them, not after one frame for each', () => {
    assert.ok(seconds(150, 0.5, 5, () => 3) > 70)
    assert.ok(seconds(150, 0.5, 5) < 10)
})
test('where frames are quick nothing changes, and one slow frame alone changes nothing either', () => {
    assert.equal(share(1 / 60), 3)
    assert.equal(share(Math.min(0.25, 1 / 60)), 3)
    assert.ok(share(0.25) <= 100)
})
