import assert from 'node:assert/strict'
import { existsSync, readFileSync, readdirSync } from 'node:fs'
import { join } from 'node:path'
import { test } from 'node:test'
import sharp from 'sharp'
import type { ArtIndex } from '../src/view/types.ts'

const mac = join(import.meta.dirname, '../../macos/Sources/NovrinClanKeep/Art'), here = join(import.meta.dirname, '../assets/art')
const read = (folder: string, set: string) => JSON.parse(readFileSync(join(folder, set), 'utf8')) as ArtIndex

/** The Mac goes ahead: its pictures are compared with those here only while both are the same version. */
const versions = [JSON.parse(readFileSync(join(import.meta.dirname, '../package.json'), 'utf8')).version as string, readFileSync(join(import.meta.dirname, '../../macos/VERSION'), 'utf8').trim()]

test('every picture, light and mark lies on a sheet that is there', async () => {
    const sets = readdirSync(here).filter(f => f.endsWith('.json'))
    assert.ok(sets.length >= 18)
    for (const set of sets) {
        const b = read(here, set), all = [b.sprites, b.glows, b.turfs ?? {}].flatMap(l => Object.values(l))
        assert.ok(all.length > 0 && all.every(s => s.sheet < b.sheets.length), set)
        for (const [at, sheet] of b.sheets.entries()) {
            assert.ok(existsSync(join(here, sheet)), sheet)
            const m = await sharp(join(here, sheet)).metadata()
            assert.ok(m.hasAlpha, sheet)
            for (const s of all) if (s.sheet === at) assert.ok(s.x + s.w <= m.width && s.y + s.h <= m.height, sheet)
        }
    }
})
test('all of the Mac is here, at the same place of a sheet', { skip: versions[0] !== versions[1] && `this is ${versions[0]}, the Mac is at ${versions[1]}` }, () => {
    const sets = readdirSync(mac).filter(f => f.endsWith('.json'))
    assert.ok(sets.length >= 18)
    for (const set of sets) {
        const a = read(mac, set), b = read(here, set)
        assert.deepEqual([b.sprites, b.glows, b.turfs, b.scale], [a.sprites, a.glows, a.turfs, a.scale], set)
        assert.equal(b.sheets.length, a.sheets.length, set)
    }
})
