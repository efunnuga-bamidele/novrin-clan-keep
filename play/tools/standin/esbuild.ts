import { existsSync } from 'node:fs'
import { join } from 'node:path'
import type { Plugin } from 'esbuild'
const root = join(import.meta.dirname, '../..')
/** The real file if it is there, else its stand-in. */
export const standIns: Plugin = { name: 'stand-ins', setup(b) { b.onResolve({ filter: /^\.\/(Thumbs|Shell)\.tsx$/ }, a => { const real = join(root, 'src/ui', a.path); return { path: existsSync(real) ? real : join(root, 'tools/standin', a.path) } }) } }
