/// Villages without end: a number and a strength always give the same one. A saved battle carries its own village, so new kinds may come.
public enum Endless {
    public static let numbers = 1...999_999
    public static func base(_ number: Int, strength: Int) -> Base {
        let level = min(max(strength, 1), Rules.top)
        var dice = Dice(UInt64(max(number, 0)) &* 8 &+ UInt64(level) &+ (level > 8 ? UInt64(level) &* 8_000_000 : 0))
        // Up to 8 each village stays as it always was; beyond, its land grows too
        var b = Base(wallLevel: level, grown: level > 8 ? min(4, (level - 6) / 3) : 0), id = 1
        func put(_ k: Kind, _ at: Spot) { b.buildings.append(Building(id: id, k, min(level, k.top(keep: level)), at: at)); b.walls.subtract(Building.spots(k, at)); id += 1 }
        put(.keep, Spot(13 + dice.below(3), 13 + dice.below(3)))
        let k = b.buildings[0].at
        // Rings of walls, some with courts
        func ring(_ gap: Int) {
            let low = b.land.lowerBound + 1, high = b.land.upperBound - 2
            let x0 = max(low, k.x - gap), y0 = max(low, k.y - gap), x1 = min(high, k.x + 3 + gap), y1 = min(high, k.y + 3 + gap)
            for x in x0...x1 { for y in y0...y1 where x == x0 || x == x1 || y == y0 || y == y1 { b.walls.insert(Spot(x, y)) } }
        }
        let inner = 1 + dice.below(2), outer = inner + 4 + dice.below(2), style = dice.below(4), edge = level > 12 ? outer + 5 : level > 8 ? outer + 2 : outer
        if level > 1 { ring(inner) }
        if level > 2 { ring(outer) }
        if level > 12 { ring(edge) }
        if level > 3, style > 0 {
            for n in inner...outer {
                if style != 2 { b.walls.insert(Spot(k.x + 1, k.y - n)); b.walls.insert(Spot(k.x + 2, k.y + 3 + n)) }
                if style != 1 { b.walls.insert(Spot(k.x - n, k.y + 2)); b.walls.insert(Spot(k.x + 3 + n, k.y + 1)) }
            }
        }
        // An open gate now and then
        if dice.below(3) == 0, level > 2 { let gate = 1 + dice.below(2); for n in 0..<gate { b.walls.remove(Spot(k.x + 1 + n, min(27, k.y + 3 + outer))) } }
        b.walls = b.walls.filter(b.isLand)

        /// Free, and with a path of one square to every other building.
        func isOpen(_ kind: Kind, _ at: Spot) -> Bool {
            guard b.fits(kind, at: at) else { return false }
            for x in at.x - 1...at.x + kind.size { for y in at.y - 1...at.y + kind.size where b.building(at: Spot(x, y)) != nil { return false } }
            return true
        }
        /// The first free place among many tries, not further from the Keep than wanted at first.
        func place(_ kind: Kind, from near: Int, to far: Int) {
            for tries in 0..<400 {
                let more = tries / 40, at = Spot(b.land.lowerBound + dice.below(b.land.count), b.land.lowerBound + dice.below(b.land.count))
                let d = max(max(k.x - (at.x + kind.size - 1), at.x - (k.x + 3)), max(k.y - (at.y + kind.size - 1), at.y - (k.y + 3)))
                if d >= near - more, d <= far + more, isOpen(kind, at) { put(kind, at); return }
            }
        }
        for kind in [Kind.sunglass, .bramble, .thrower, .kite, .rockets, .shock, .gunpost, .nest] { for _ in 0..<kind.count(keep: level) { place(kind, from: 1, to: edge - 1) } }
        for kind in [Kind.stoneyard, .cellar, .green] { for _ in 0..<min(level > 8 ? 4 : 2, kind.count(keep: level)) { place(kind, from: inner + 1, to: edge + 4) } }
        for kind in [Kind.quarry, .hive] { for _ in 0..<min(3, kind.count(keep: level)) { place(kind, from: edge, to: edge + 6) } }
        if level >= 4, dice.below(4) > 0 { modern(level) }
        return b

        /// The clan has gone with the times: some defences give way to newer ones on the same squares, and people live there.
        func modern(_ level: Int) {
            func set(_ n: Int, _ k: Kind) { b.buildings[n] = Building(id: b.buildings[n].id, k, min(level, k.top(keep: level)), at: b.buildings[n].at) }
            var radar = false
            for n in b.buildings.indices {
                let swap: [Kind] = switch b.buildings[n].kind {
                case .kite: [.flak, .missiles]
                case .thrower: [.mortar]
                case .sunglass: [.searchlight]
                case .rockets: [.missiles, .laser]
                case .shock: [.laser]
                case .nest: radar || level < 6 ? [] : [.radar]
                default: []
                }
                if !swap.isEmpty, dice.below(2) == 0 { let k = swap[dice.below(swap.count)]; set(n, k); if k == .radar { radar = true } }
            }
            for kind in [Kind.house, .house, .farm, .park].prefix(level - 3) { place(kind, from: edge, to: edge + 6) }
            for _ in 0..<dice.below(min(level - 2, 8)) { place(.mine, from: 1, to: outer + 3) }
            // Power on the inner ring, or on all
            if level >= 6, dice.below(2) == 0 {
                let isAll = dice.below(2) == 0
                b.live = b.walls.filter { isAll || max(max(k.x - $0.x, $0.x - k.x - 3), max(k.y - $0.y, $0.y - k.y - 3)) <= inner }
            }
        }
    }
}
