// Turns the Mac app's rendered pictures into WebP: `node tools/art.ts [set …]` writes `assets/art`.
// The Mac's HEIC is opened with `sips`, so this runs on a Mac only; its results are in git.
import { execFile } from 'node:child_process'
import { mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { promisify } from 'node:util'
import sharp from 'sharp'
import type { ArtIndex } from '../src/view/types.ts'

const from = join(import.meta.dirname, '../../macos/Sources/NovrinClanKeep/Art'), to = join(import.meta.dirname, '../assets/art')
/** At 80 no fault is visible at three times the size; the edges and the soft shadows keep their alpha to the last step. */
const picture = { quality: 80, alphaQuality: 100, smartSubsample: true, effort: 5 } as const
/** Marks are numbers, not a picture: every one must stay. */
const marks = { lossless: true, exact: true, effort: 4 } as const

const only = process.argv.slice(2)
const sets = readdirSync(from).filter(f => f.endsWith('.json')).map(f => f.slice(0, -5)).filter(s => only.length === 0 || only.includes(s))
const scratch = join(import.meta.dirname, '../.build')
mkdirSync(scratch, { recursive: true }); mkdirSync(to, { recursive: true })
const work = mkdtempSync(join(scratch, 'art-'))
let bytes = 0
try {
    const one = async (sheet: string) => {
        const name = sheet.replace(/\.(heic|png)$/, ''), out = join(to, `${name}.webp`)
        let file = join(from, sheet)
        if (sheet.endsWith('.heic')) { file = join(work, `${name}.png`); await promisify(execFile)('sips', ['-s', 'format', 'png', join(from, sheet), '--out', file]) }
        await sharp(file).webp(name.includes('-turf') ? marks : picture).toFile(out)
        bytes += statSync(out).size
    }
    await Promise.all(sets.map(async set => {
        const index = JSON.parse(readFileSync(join(from, `${set}.json`), 'utf8')) as ArtIndex
        await Promise.all(index.sheets.map(one))
        index.sheets = index.sheets.map(s => s.replace(/\.(heic|png)$/, '.webp'))
        writeFileSync(join(to, `${set}.json`), JSON.stringify(index))
    }))
    if (only.length === 0) await sharp(join(from, 'icon.png')).webp({ quality: 92, alphaQuality: 100 }).toFile(join(to, 'icon.webp'))
} finally { rmSync(work, { recursive: true, force: true }) }
console.log(`${sets.length} sets, ${(bytes / 1e6).toFixed(1)} MB`)
