// Which buildings a trodden path joins. `ValeGround.paths` paints it.
import { Turn, type Point } from '../View.ts'

/** What the paths need of a building: plain data, so this knows nothing of the core. */
export interface Standing { id: number; kind: string; at: { x: number; y: number }; size: number }
export interface Link { from: Point; control: Point; to: Point; length: number }

const middle = (b: Standing): Point => ({ x: b.at.x + b.size / 2, y: b.at.y + b.size / 2 }), key = (p: Point): string => `${p.x} ${p.y}`

export const VillagePaths = {
    /** The middle of the Keep, then of all others. Walls lie across the paths, and a building in the hand has none. */
    centers(buildings: readonly Standing[], without?: number): Point[] {
        const keep = buildings.find(b => b.kind === 'keep')
        return keep ? [keep, ...buildings.filter(b => b.id !== keep.id && b.id !== without)].map(middle) : []
    },
    /** The middles of the buildings that stand on a street. Between two of them nobody treads a path of their own. */
    served(buildings: readonly Standing[], isRoad: (x: number, y: number) => boolean): Point[] {
        return buildings.filter(({ at, size }) => { for (let i = 0; i < size; i++) if (isRoad(at.x + i, at.y - 1) || isRoad(at.x + i, at.y + size) || isRoad(at.x - 1, at.y + i) || isRoad(at.x + size, at.y + i)) return true; return false }).map(middle)
    },
    /** Each building is joined to the nearest one that is joined already. Every step looks at each place once. */
    links(centers: readonly Point[]): Link[] {
        const keep = centers[0], out: Link[] = []
        if (!keep) return out
        const far = (a: Point, b: Point) => Math.abs(a.x - b.x) + Math.abs(a.y - b.y), rest = centers.slice(1).map(to => ({ to, from: keep, far: far(to, keep) }))
        while (rest.length > 0) {
            let n = 0
            for (let i = 1; i < rest.length; i++) if (rest[i]!.far < rest[n]!.far) n = i
            const { to, from } = rest.splice(n, 1)[0]!
            for (const r of rest) { const d = far(r.to, to); if (d < r.far) { r.from = to; r.far = d } }
            const dx = to.x - from.x, dy = to.y - from.y, length = Math.sqrt(dx * dx + dy * dy)
            // The side of the bend belongs to the place, so moving one building leaves the other paths alone
            const bend = Math.min(1.1, length * 0.17) * (Math.trunc(to.x * 2 + to.y * 2) % 2 === 0 ? 1 : -1)
            out.push({ from, control: { x: (from.x + to.x) / 2 - dy / Math.max(1, length) * bend, y: (from.y + to.y) / 2 + dx / Math.max(1, length) * bend }, to, length })
        }
        return out
    },
    /** The links somebody treads: between two buildings on a street there is no path. */
    trodden(centers: readonly Point[], served: readonly Point[]): Link[] {
        const on = new Set(served.map(key))
        return VillagePaths.links(centers).filter(l => !(on.has(key(l.from)) && on.has(key(l.to))))
    },
    curves(links: readonly Link[], turn: Turn): [Point, Point, Point][] { return links.map(l => [turn.screen(l.from.x, l.from.y), turn.screen(l.control.x, l.control.y), turn.screen(l.to.x, l.to.y)]) },
}
