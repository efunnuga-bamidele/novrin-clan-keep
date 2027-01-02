import { Base, Building, Spot } from "./Base.ts"
import { Dice } from "./Dice.ts"
import { Kind, Rules, div } from "./Rules.ts"

/** Villages without end: a number and a strength always give the same one. A saved battle carries its own village, so new kinds may come. */
export const Endless = {
    most: 999_999,
    isNumber: (n: number): boolean => Number.isInteger(n) && n >= 1 && n <= Endless.most,
    base(number: number, strength: number): Base {
        const level = Math.min(Math.max(strength, 1), Rules.top), dice = new Dice(BigInt(Math.max(number, 0)) * 8n + BigInt(level)), b = new Base([], new Set(), level), land = Base.land()
        const put = (k: Kind, at: Spot) => { b.buildings.push(new Building(b.buildings.length + 1, k, Math.min(level, Kind.top(k, level)), at)); for (const s of Building.spots(k, at)) b.walls.delete(Spot.key(s)) }
        const kx = 13 + dice.below(3), ky = 13 + dice.below(3)
        put("keep", Spot.at(kx, ky))
        const wall = (x: number, y: number) => b.walls.add(Spot.keyAt(x, y))
        // Rings of walls, some with courts
        const ring = (gap: number) => {
            const x0 = Math.max(4, kx - gap), y0 = Math.max(4, ky - gap), x1 = Math.min(27, kx + 3 + gap), y1 = Math.min(27, ky + 3 + gap)
            for (let x = x0; x <= x1; x++) for (let y = y0; y <= y1; y++) if (x === x0 || x === x1 || y === y0 || y === y1) wall(x, y)
        }
        const inner = 1 + dice.below(2), outer = inner + 4 + dice.below(2), style = dice.below(4)
        if (level > 1) ring(inner)
        if (level > 2) ring(outer)
        if (level > 3 && style > 0) for (let n = inner; n <= outer; n++) {
            if (style !== 2) { wall(kx + 1, ky - n); wall(kx + 2, ky + 3 + n) }
            if (style !== 1) { wall(kx - n, ky + 2); wall(kx + 3 + n, ky + 1) }
        }
        // An open gate now and then
        if (dice.below(3) === 0 && level > 2) { const gate = 1 + dice.below(2); for (let n = 0; n < gate; n++) b.walls.delete(Spot.keyAt(kx + 1 + n, Math.min(27, ky + 3 + outer))) }
        for (const k of [...b.walls]) if (!b.isLand(Spot.of(k))) b.walls.delete(k)

        /** Free, and with a path of one square to every other building. */
        const isOpen = (kind: Kind, at: Spot): boolean => {
            if (!b.fits(kind, at)) return false
            const n = Kind.size(kind)
            for (let x = at.x - 1; x <= at.x + n; x++) for (let y = at.y - 1; y <= at.y + n; y++) if (b.buildingAt({ x, y })) return false
            return true
        }
        /** The first free place among many tries, not further from the Keep than wanted at first. */
        const place = (kind: Kind, near: number, far: number) => {
            const n = Kind.size(kind), wide = land.high - land.low
            for (let tries = 0; tries < 400; tries++) {
                const more = div(tries, 40), x = land.low + dice.below(wide), y = land.low + dice.below(wide)
                const d = Math.max(kx - (x + n - 1), x - (kx + 3), ky - (y + n - 1), y - (ky + 3))
                if (d >= near - more && d <= far + more && isOpen(kind, { x, y })) { put(kind, { x, y }); return }
            }
        }
        const some = (kinds: Kind[], most: number, near: number, far: number) => { for (const k of kinds) for (let n = Math.min(most, Kind.count(k, level)); n > 0; n--) place(k, near, far) }
        some(["sunglass", "bramble", "thrower", "kite", "rockets", "shock", "gunpost", "nest"], Infinity, 1, outer - 1)
        some(["stoneyard", "cellar", "green"], 2, inner + 1, outer + 4)
        some(["quarry", "hive"], 3, outer, outer + 6)
        if (level < 4 || dice.below(4) === 0) return b

        // The clan has gone with the times: some defences give way to newer ones on the same squares, and people live there
        let radar = false
        const newer: Partial<Record<Kind, Kind[]>> = { kite: ["flak", "missiles"], thrower: ["mortar"], sunglass: ["searchlight"], rockets: ["missiles", "laser"], shock: ["laser"] }
        for (const x of b.buildings) {
            const swap = x.kind === "nest" ? radar || level < 6 ? undefined : ["radar" as Kind] : newer[x.kind]
            if (swap && dice.below(2) === 0) { const k = swap[dice.below(swap.length)]; x.kind = k; x.level = Math.min(level, Kind.top(k, level)); if (k === "radar") radar = true }
        }
        for (const k of (["house", "house", "farm", "park"] as Kind[]).slice(0, level - 3)) place(k, outer, outer + 6)
        for (let n = dice.below(level - 2); n > 0; n--) place("mine", 1, outer + 3)
        // Power on the inner ring, or on all
        if (level >= 6 && dice.below(2) === 0) {
            const isAll = dice.below(2) === 0
            for (const k of b.walls) { const s = Spot.of(k); if (isAll || Math.max(kx - s.x, s.x - kx - 3, ky - s.y, s.y - ky - 3) <= inner) b.live.add(k) }
        }
        return b
    },
}
