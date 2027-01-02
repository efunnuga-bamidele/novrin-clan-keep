import KeepCore
import SpriteKit

/// The powers of heroes as they are seen. What lasts follows from `Battle.spells` at every moment, what strikes at once is a `Cast`; both from the battle's step alone.
enum Powers {
    struct Place: Equatable { var x: Double, y: Double, isHigh = false }
    /// One power at work. `friends` and `foes`: whom it reaches now; for the Rogue, the Mage and the Smith `foes` are the places that are struck.
    struct Cast {
        let troop: Troop, isGuard: Bool
        var at: Place, friends: [Place] = [], foes: [Place] = []
        let born: Double, lasts: Double
        func seen(_ t: Turn) -> Cast {
            func to(_ p: Place) -> Place { let q = t.point(p.x, p.y); return Place(x: q.0, y: q.1, isHigh: p.isHigh) }
            var c = self
            c.at = to(at); c.friends = friends.map(to); c.foes = foes.map(to)
            return c
        }
    }
    /// So many at most are marked one by one, and so many pictures at most are for powers.
    static let mostMarked = 12, most = 170

    // MARK: Which are at work

    private static func places(_ all: [Battle.Fighter], from first: Int, _ before: [CGPoint], _ part: Double, near p: Place, _ reach: Double, _ isWanted: (Battle.Fighter) -> Bool) -> [Place] {
        var out: [Place] = []
        for n in all.indices where all[n].isUp && isWanted(all[n]) {
            let q = place(all[n], first + n, before, part)
            if hypot(q.x - p.x, q.y - p.y) <= reach { out.append(q); if out.count == mostMarked { break } }
        }
        return out
    }
    private static func place(_ f: Battle.Fighter, _ n: Int, _ before: [CGPoint], _ part: Double) -> Place {
        let x = Double(f.x) / 1000, y = Double(f.y) / 1000
        guard n < before.count else { return Place(x: x, y: y, isHigh: f.troop.flies) }
        return Place(x: before[n].x + (x - before[n].x) * part, y: before[n].y + (y - before[n].y) * part, isHigh: f.troop.flies)
    }
    /// Those that last, where their heroes are now.
    static func lasting(_ b: Battle, before: [CGPoint], part: Double) -> [Cast] {
        let posts = b.guards.count
        return b.spells.compactMap { s in
            let f = s.isGuard ? b.guards[s.who] : b.fighters[s.who], reach = Double(s.troop.powerReach) / 1000
            guard f.isUp else { return nil }
            let me = place(f, s.isGuard ? s.who : posts + s.who, before, part)
            func side(_ isGuard: Bool, _ isWanted: (Battle.Fighter) -> Bool = { _ in true }) -> [Place] { places(isGuard ? b.guards : b.fighters, from: isGuard ? 0 : posts, before, part, near: me, reach, isWanted) }
            var c = Cast(troop: s.troop, isGuard: s.isGuard, at: me, born: Double(s.start), lasts: Double(s.end - s.start))
            switch s.troop {
            case .knight, .bard: c.friends = side(s.isGuard)
            case .tamer: c.friends = side(s.isGuard) { $0.troop == .wolf }
            case .necromancer: c.friends = side(s.isGuard) { $0.troop == .shade }
            case .druid: c.friends = side(s.isGuard); c.foes = side(!s.isGuard) { !$0.troop.flies }
            case .witch, .frost: c.foes = side(!s.isGuard)
            case .hunter:
                if s.isPiece { let p = b.pieces[s.target]; if p.isUp { c.foes = [middle(p, isHigh: true)] } } else if s.target >= 0 {
                    let all = s.isGuard ? b.fighters : b.guards
                    if all[s.target].isUp { c.foes = [place(all[s.target], s.isGuard ? posts + s.target : s.target, before, part)] }
                }
            case .smith: c.foes = built(b, me, reach)
            default: break
            }
            return c
        }
    }
    private static func middle(_ p: Battle.Piece, isHigh: Bool = false) -> Place { let h = Double(p.kind.size) / 2; return Place(x: Double(p.at.x) + h, y: Double(p.at.y) + h, isHigh: isHigh) }
    private static func built(_ b: Battle, _ me: Place, _ reach: Double) -> [Place] {
        Array(b.pieces.lazy.filter { $0.isUp && $0.kind != .mine && $0.kind != .wall }.map { middle($0) }.filter { hypot($0.x - me.x, $0.y - me.y) <= reach }.prefix(mostMarked))
    }
    /// What strikes at once. `next`: what happened right after the power began.
    static func cast(_ n: Int, isGuard: Bool, next: ArraySlice<Battle.Event>, _ b: Battle) -> Cast? {
        let f = isGuard ? b.guards[n] : b.fighters[n], me = place(f, n, [], 1), reach = Double(f.troop.powerReach) / 1000
        func make(_ lasts: Double, _ at: Place? = nil, friends: [Place] = [], foes: [Place] = []) -> Cast { Cast(troop: f.troop, isGuard: isGuard, at: at ?? me, friends: friends, foes: foes, born: Double(b.step), lasts: lasts) }
        switch f.troop {
        case .mage:
            guard case .burst(_, let x, let y)? = next.first else { return nil }
            return make(46, Place(x: Double(x) / 1000, y: Double(y) / 1000))
        case .paladin: return make(44, friends: places(isGuard ? b.guards : b.fighters, from: 0, [], 1, near: me, reach) { _ in true })
        case .rogue:
            if isGuard {
                // Whoever was hurt the most
                let hurt = b.fighters.filter { $0.most > $0.health && hypot(Double($0.x) / 1000 - me.x, Double($0.y) / 1000 - me.y) <= reach }.max { $0.most - $0.health < $1.most - $1.health }
                return make(34, foes: hurt.map { [place($0, 0, [], 1)] } ?? [])
            }
            var walls: [Place] = []
            for case .fell(let p) in next where b.pieces[p].kind == .wall && walls.count < 3 && hypot(middle(b.pieces[p]).x - me.x, middle(b.pieces[p]).y - me.y) <= reach + 1 { walls.append(middle(b.pieces[p])) }
            return make(34, foes: walls)
        case .smith where !isGuard: return make(34, foes: built(b, me, reach))
        default: return nil
        }
    }

    // MARK: How they look

    /// The same number between 0 and 1 for the same power and bit.
    private static func luck(_ c: Cast, _ n: Int) -> Double { let v = sin(c.born * 3.7 + Double(n) * 37.72 + 5) * 43758.55; return v - v.rounded(.down) }
    /// `age` steps after it began. With `isCalm` everything stands still and only comes and goes softly.
    static func bits(_ c: Cast, age: Double, isCalm: Bool) -> [Blasts.Bit] {
        guard age >= 0, age < c.lasts else { return [] }
        let t = age / c.lasts, reach = Double(c.troop.powerReach) / 1000, clock = isCalm ? 0 : age
        // Comes softly and goes softly
        let soft = min(1, age / 8, (c.lasts - age) / 12), p = Iso.point(c.at.x, c.at.y)
        var all: [Blasts.Bit] = []
        func put(_ name: String, _ x: Double, _ y: Double, _ z: Double, _ size: Double, _ alpha: Double, _ tint: UInt32? = nil, wide: Double = 1, turn: Double = 0) {
            all.append(Blasts.Bit(name: name, at: CGPoint(x: x, y: y), z: z, size: size, wide: wide, turn: turn, alpha: max(0, min(1, alpha)), tint: tint))
        }
        func ground(_ q: Place) -> CGPoint { Iso.point(q.x, q.y, q.isHigh ? 0.7 : 0) }
        func depth(_ x: Double, _ y: Double) -> Double { (x + y) * 10 }
        func ring(_ r: Double, _ alpha: Double, _ tint: UInt32, at q: CGPoint? = nil) { let m = q ?? p; put("pw.ring", m.x, m.y, -808, r / 5, alpha, tint) }
        func disc(_ r: Double, _ alpha: Double, _ tint: UInt32, at q: CGPoint? = nil) { let m = q ?? p; put("pw.disc", m.x, m.y, -812, r / 2, alpha, tint) }
        /// A place on the circle round the hero.
        func round(_ a: Double, _ r: Double) -> (CGPoint, Double) { let x = c.at.x + cos(a) * r, y = c.at.y + sin(a) * r; return (Iso.point(x, y), depth(x, y)) }
        func cycle(_ n: Int, _ long: Double) -> Double { if isCalm { return 0.5 }; let u = age / long + luck(c, n); return u - u.rounded(.down) }
        switch c.troop {
        case .knight:
            let breath = 0.85 + 0.15 * sin(clock * 0.16)
            disc(reach, 0.3 * soft, 0x9FDCFF); ring(reach, soft * breath, 0xFFF2C0); ring(reach * 0.94, 0.7 * soft, 0x7CC8FF)
            for n in 0..<10 { let (q, z) = round(Double(n) / 10 * 2 * .pi + clock * 0.012, reach); put("pw.shield", q.x, q.y + 12, z + 6, isCalm ? 0.9 : 0.9 * (0.6 + 0.4 * soft), soft * 0.95) }
            for (n, f) in c.friends.enumerated() { let q = ground(f), u = cycle(n, 34); put("pw.spark", q.x + (isCalm ? 0 : (u - 0.5) * 16), q.y + 22 + (isCalm ? 0 : u * 20), 5345, 0.34, sin(u * .pi) * soft, 0xE6F6FF) }
        case .mage:
            disc(reach, 0.75 * min(1, age / 5) * (1 - t), 0xFF7A2A); ring(reach, 0.8 * (1 - t), 0xFFB04A)
            if isCalm { for n in 0..<7 { let (q, _) = round(Double(n) * 0.9, n == 0 ? 0 : reach * 0.65); put("pw.flame", q.x, q.y, 5350, 0.9, 0.9 * (1 - t)) }; break }
            for n in 0..<14 {
                // Each has its own moment and its own place
                let start = Double(n) * 2, (q, _) = round(Double(n) * 2.4, (Double(n) / 13).squareRoot() * reach * 0.92), own = age - start
                if own >= 0, own < 7 { let u = own / 7, far = (1 - u) * 210; put("pw.fire", q.x + far * 0.42, q.y + 6 + far, 5372 + Double(n) * 0.01, 1, min(1, u * 4), turn: -1.97) }
                let after = (own - 7) / 13
                guard after >= 0, after < 1 else { continue }
                put("fx.ring", q.x, q.y, 5345, 0.35 + after * 0.75, (1 - after) * 0.8, 0xFFC36B)
                for k in 0..<3 { let a = Double(k) * 2.1 + Double(n); put("fx.puff\(k % 2)", q.x + cos(a) * 15 * after, q.y + 8 + sin(a) * 7 * after + 18 * after, 5350 + Double(k) * 0.01, 0.4 + 0.35 * after, (1 - after) * 1.4, after < 0.35 ? 0xFFC04A : after < 0.6 ? 0xFF7A33 : 0x8F7F74, turn: a) }
                put("pw.flame", q.x, q.y, 5356, 0.5 + 0.5 * sin(after * .pi), (1 - after) * 1.5)
            }
        case .hunter:
            guard let f = c.foes.first else { ring(1.2, soft * 0.8, 0xFF5A3C); break }
            let q = ground(f), close = isCalm ? 1 : 1 + 1.3 * pow(max(0, 1 - age / 10), 2), bob = sin(clock * 0.18) * 3, high = f.isHigh ? 78.0 : 74
            disc(0.9, 0.5 * soft, 0xFF4A30, at: q); ring(0.95 * close, soft, 0xFF6A48, at: q); ring(0.7 * close, soft * 0.8, 0xFFD27A, at: q)
            put("pw.mark", q.x, q.y + high + bob, 5460, 1.15 * close, soft)
        case .tamer:
            disc(1.6, 0.35 * soft, 0xE8A04A)
            for (n, f) in c.friends.enumerated() {
                let q = ground(f), a = Double(n) * 2.4, spread = 12.0
                put("pw.ring", q.x + cos(a) * spread, q.y + sin(a) * spread / 2, -807, 0.09, 0.8 * soft, 0xFFC46B)
            }
            // They come out of a puff, and their trail leads away from the Tamer
            for n in 0..<8 { let (q, _) = round(Double(n) / 8 * 2 * .pi, 1.5), u = min(1, max(0, (age - Double(n) * 2) / 5)); put("pw.paw", q.x, q.y, -806, 0.95, u * soft * 0.95, turn: atan2(q.y - p.y, q.x - p.x) - .pi / 2) }
            if age < 26 { let u = age / 26; for n in 0..<10 { let a = Double(n) / 10 * 2 * .pi, out = isCalm ? 26 : 14 + 34 * (1 - pow(1 - u, 3)); put("fx.puff\(n % 2)", p.x + cos(a) * out, p.y + sin(a) * out / 2 + 10 + 14 * (isCalm ? 0 : u), 5340 + Double(n) * 0.01, isCalm ? 0.7 : 0.55 + 0.35 * u, (1 - u) * 1.5, n % 3 == 0 ? 0xD9B37C : 0xF6E7CB, turn: a) } }
        case .witch:
            disc(reach * 0.95, 0.42 * soft, 0x4FA83A)
            ring(reach, 0.5 * soft, 0xB6F27A)
            // Low banks of mist, soft at the edge, that drift round each other, and bubbles that rise out of them
            for n in 0..<18 {
                let a = Double(n) * 2.4 + clock * (n % 2 == 0 ? 0.007 : -0.005), (q, _) = round(a, (0.25 + 0.7 * (Double(n) / 17).squareRoot()) * reach)
                put("pw.disc", q.x, q.y + 12 + sin(clock * 0.05 + Double(n)) * 5, 5290 + Double(n) * 0.01, 0.62 + 0.3 * luck(c, n + 60), 0.6 * soft, n % 4 == 0 ? 0x8A4FC0 : n % 2 == 0 ? 0x8FE85A : 0x4FB545)
            }
            for n in 0..<12 { let (q, _) = round(luck(c, n) * 2 * .pi, (0.15 + 0.75 * luck(c, n + 30)) * reach), u = cycle(n + 90, 50); put("pw.bubble", q.x, q.y + 8 + 44 * u, 5292, 0.6 + 0.5 * luck(c, n + 20), sin(u * .pi) * soft * 1.3) }
            for (n, f) in c.foes.enumerated() { let q = ground(f); put("pw.hex", q.x, q.y + 54 + (isCalm ? 0 : sin(clock * 0.12 + Double(n)) * 3), 5410, 0.8, soft) }
        case .druid:
            let grown = isCalm ? 1 : min(1, age / 10), up = isCalm ? 1 : min(grown, (c.lasts - age) / 10), seen = isCalm ? soft : 1
            disc(reach, 0.38 * soft, 0x4E9A3A); ring(reach, 0.75 * soft, 0xB9F27C)
            for n in 0..<14 { let (q, z) = round(Double(n) / 14 * 2 * .pi + luck(c, n) * 0.3, reach * (n % 2 == 0 ? 0.88 : 0.5)), s = max(0, up) * (0.85 + 0.35 * luck(c, n + 20)); if s > 0.02 { put("pw.root\(n % 2)", q.x, q.y, z + 3, s, seen, turn: isCalm ? 0 : sin(clock * 0.1 + Double(n)) * 0.05) } }
            // Round the feet of whoever is held
            for f in c.foes { let q = ground(f); if up > 0.02 { put("pw.root0", q.x - 9, q.y - 4, depth(f.x, f.y) + 12, 0.75 * up, seen); put("pw.root1", q.x + 9, q.y - 4, depth(f.x, f.y) + 12, 0.75 * up, seen) } }
            for (n, f) in c.friends.enumerated() { let q = ground(f), u = cycle(n, 28); put("pw.leaf", q.x + sin(u * 6) * 8, q.y + 14 + u * 34, 5345, 0.8, sin(u * .pi) * soft, turn: isCalm ? 0 : u * 4) }
        case .rogue:
            ring(0.9, 0.9 * (1 - t), 0xC9A2FF)
            for (k, f) in c.foes.enumerated() {
                let q = ground(f)
                if c.isGuard { put("pw.slash", q.x, q.y + 22, 5390, isCalm ? 1.1 : 0.7 + 0.6 * min(1, age / 5), (1 - t) * 1.4) } else { put("pw.key", q.x, q.y + 46 + (isCalm ? 0 : 14 * t), 5392, 1, min(1, age / 4) * (1 - t) * 1.8) }
                for n in 0..<(isCalm ? 3 : 9) {
                    let a = Double(n) / 9 * 2 * .pi + luck(c, n + k * 10), out = isCalm ? 12 : (12 + 30 * luck(c, n + 40)) * (1 - pow(1 - t, 3))
                    put("fx.puff\(n % 2)", q.x + cos(a) * out, q.y + sin(a) * out * 0.5 + 6 + (isCalm ? 0 : 26 * t * luck(c, n + 70)), 5352 + Double(n) * 0.01, isCalm ? 0.8 : 0.5 + 0.55 * t, (1 - t) * 1.5, c.isGuard ? 0x8E77B8 : n % 3 == 0 ? 0xB79F7E : 0xE9DABD, turn: a)
                    if !isCalm, !c.isGuard, n < 6, age < 20 { let u = age / 20; put("fx.stone", q.x + cos(a) * 46 * u, q.y + sin(a) * 23 * u + sin(u * .pi) * 40, 5362, 0.9, (1 - u) * 4, turn: u * 6 + a) }
                }
            }
        case .paladin:
            let open = isCalm ? 1 : 1 - pow(1 - min(1, age / 16), 3), fade = min(1, age / 5) * min(1, (1 - t) * 2.2)
            disc(reach * open, 0.6 * fade, 0xFFD765); ring(reach * open, fade, 0xFFF0B0); ring(reach * 0.72 * open, 0.6 * fade, 0xFFD45A)
            put("pw.beam", p.x, p.y, 5330, 1.25, fade * 0.9)
            for (n, f) in c.friends.enumerated() {
                let q = ground(f)
                if hypot(q.x - p.x, q.y - p.y) > 20 { put("pw.beam", q.x, q.y, 5329, 0.62, fade * 0.75) }
                for k in 0..<2 { let u = isCalm ? 0.5 : min(1, max(0, (age - Double(k * 7)) / 26)); put("pw.spark", q.x + (luck(c, n * 2 + k) - 0.5) * 26, q.y + 10 + 62 * u, 5346, 0.3, sin(u * .pi) * 1.2, 0xFFE58A) }
            }
            for n in 0..<14 { let (q, _) = round(Double(n) * 2.4, reach * (0.25 + 0.6 * luck(c, n + 50))), u = isCalm ? 0.5 : min(1, max(0, (age - luck(c, n + 80) * 14) / 28)); put("pw.spark", q.x, q.y + 70 * u, 5344, 0.24, sin(u * .pi), 0xFFDF73) }
        case .frost:
            put("pw.frost", p.x, p.y, -811, reach / 5, 0.95 * soft); disc(reach, 0.55 * soft, 0x8FD6FF); ring(reach, 0.8 * soft, 0xE4F7FF)
            for n in 0..<16 { let (q, _) = round(luck(c, n) * 2 * .pi, luck(c, n + 20).squareRoot() * reach), u = cycle(n, 46); put("pw.flake", q.x + sin(u * 5 + Double(n)) * 8, q.y + 78 * (1 - u), 5346, 0.75 + 0.4 * luck(c, n + 40), sin(u * .pi) * soft * 1.3, turn: clock * 0.03 + Double(n)) }
            for f in c.foes { let q = ground(f); put("pw.glow", q.x, q.y + 20, depth(f.x, f.y) + 14, 0.95, 0.62 * soft, 0x5FB8FF); put("pw.ice", q.x, q.y - 3, depth(f.x, f.y) + 15, 0.9, soft) }
        case .smith:
            // At home a hammer over each building, in time; on a raid one great blow
            let warm: UInt32 = 0xFF9A3C
            if c.lasts > 60 {
                disc(reach, 0.25 * soft, warm); ring(reach, 0.7 * soft, 0xFFB45C)
                let beat = isCalm ? 0.3 : (age / 20).truncatingRemainder(dividingBy: 1)
                for (n, f) in c.foes.enumerated() {
                    let q = ground(f), swing = isCalm ? 0.3 : beat < 0.7 ? 0.9 * beat / 0.7 : 0.9 - 1.4 * (beat - 0.7) / 0.3, y = q.y + 58
                    put("pw.hammer", q.x + 16, y, 5420, 1, soft, turn: swing)
                    if !isCalm, beat < 0.35 { for k in 0..<3 { let a = 0.5 + Double(k) * 1.05, u = beat / 0.35; put("pw.spark", q.x - 8 + cos(a) * 24 * u, y + 4 + sin(a) * 20 * u - 14 * u * u, 5421, 0.2, (1 - u) * 1.5, n % 2 == 0 ? 0xFFD27A : warm) } }
                }
            } else {
                let fall = isCalm ? 1 : min(1, age / 6), after = max(0, (age - 6) / (c.lasts - 6)), fade = 1 - after
                if fall >= 1 { disc(reach, 0.65 * fade, warm); ring(reach * (isCalm ? 1 : 0.25 + 0.75 * (1 - pow(1 - after, 3))), fade, 0xFFC878); ring(reach * (isCalm ? 0.7 : 0.15 + 0.5 * after), fade * 0.8, 0xFF8A3A) }
                put("pw.hammer", p.x + 30, p.y + 46, 5422, 2.3, min(1, age / 3) * min(1, fade * 2), turn: isCalm ? 0.2 : 1.1 - 1.5 * fall * fall)
                for (n, f) in c.foes.enumerated() where fall >= 1 { let q = ground(f); for k in 0..<(isCalm ? 1 : 4) { let a = Double(k) * 1.57 + Double(n), u = isCalm ? 0 : after; put(k % 2 == 0 ? "fx.stone" : "pw.spark", q.x + cos(a) * 30 * u, q.y + 22 + sin(a) * 15 * u + sin(u * .pi) * 30, 5361, k % 2 == 0 ? 0.9 : 0.35, fade * 1.4, k % 2 == 0 ? nil : 0xFFC45A, turn: u * 5) } }
            }
        case .bard:
            disc(reach, 0.25 * soft, 0xFF8AC2); ring(reach, 0.55 * soft, 0xFFC2E0)
            // The beat goes out from the Bard
            if !isCalm { for k in 0..<2 { let u = (age / 24 + Double(k) / 2).truncatingRemainder(dividingBy: 1); ring(reach * (0.1 + 0.9 * u), (1 - u) * soft, k == 0 ? 0xFFE08A : 0xFF9ACB) } }
            for n in 0..<8 { let u = cycle(n, 44), a = Double(n) / 8 * 2 * .pi + clock * 0.02, r = 16 + 46 * u; put("pw.note\(n % 2)", p.x + cos(a) * r, p.y + sin(a) * r / 2 + 30 + 66 * (isCalm ? 0.4 : u), 5412, 0.9 + 0.35 * u, sin(u * .pi) * soft * 1.5, [0xFFE08A, 0xFF9ACB, 0xB7A4FF][n % 3], turn: sin(clock * 0.15 + Double(n)) * 0.2) }
            for (n, f) in c.friends.enumerated() { let q = ground(f), hop = isCalm ? 0 : abs(sin(age * .pi / 12)) * 7; put("pw.note\(n % 2)", q.x + 9, q.y + 46 + hop, 5411, 0.62, soft * 0.95, n % 2 == 0 ? 0xFFE08A : 0xFF9ACB) }
        case .necromancer:
            disc(2.2, 0.85 * soft, 0x2A1546); ring(2.1, 0.8 * soft, 0xA070FF)
            if age < 30 { let u = age / 30; for n in 0..<6 { let (q, z) = round(Double(n) / 6 * 2 * .pi, 1.35); put("pw.shadow", q.x, q.y - (isCalm ? 0 : 20 * (1 - min(1, u * 2))), z + 8, 0.95 + (isCalm ? 0 : 0.3 * u), sin(u * .pi) * 1.3) } }
            for (n, f) in c.friends.enumerated() { let q = ground(f); for k in 0..<3 { let u = cycle(n * 3 + k, 30), a = Double(n * 3 + k) * 2.4; put("fx.puff\(k % 2)", q.x + cos(a) * 11, q.y + 4 + 30 * u, depth(f.x, f.y) + 4, 0.3 + 0.2 * u, sin(u * .pi) * 0.6 * soft, k == 0 ? 0x9C6BFF : 0x3A2160, turn: a) } }
        default: break
        }
        return all
    }

    // MARK: Pictures

    static let names = ["ring", "disc", "glow", "beam", "shield", "fire", "flame", "mark", "paw", "hex", "spark", "bubble", "root0", "root1", "leaf", "key", "slash", "flake", "frost", "ice", "hammer", "note0", "note1", "shadow"].map { "pw." + $0 }
    private static func box(_ name: String) -> CGRect {
        switch name {
        case "ring", "frost": CGRect(x: -232, y: -118, width: 464, height: 236)
        case "disc": CGRect(x: -92, y: -46, width: 184, height: 92)
        case "beam": CGRect(x: -34, y: -16, width: 68, height: 176)
        case "root0", "root1", "shadow", "flame", "ice": CGRect(x: -24, y: -8, width: 48, height: 64)
        default: CGRect(x: -26, y: -26, width: 52, height: 52)
        }
    }
    /// Drawn once for each sharpness. They shine by themselves, so the night does not darken them. White ones take the colour of their bit.
    static func picture(_ full: String, scale: Double) -> Picture? {
        guard names.contains(full) else { return nil }
        let name = String(full.dropFirst(3)), box = box(name), white = RGB(1, 1, 1), ink = rgb(0x2B1C14)
        // The great ones are soft and need no more
        return Picture.draw(box, scale: name == "disc" || name == "glow" ? min(1, scale) : scale, isNight: false) { g in
            func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
            func loop(_ rx: Double, _ ry: Double, _ width: Double, _ alpha: Double) { g.line((0...96).map { let a = Double($0) / 96 * 2 * .pi; return at(cos(a) * rx, sin(a) * ry) }, white, width, alpha) }
            func star(_ r: Double, _ k: RGB, _ width: Double) { for n in 0..<6 { let a = Double(n) * .pi / 3; g.line([at(0, 0), at(cos(a) * r, sin(a) * r)], k, width); for s in [-0.5, 0.5] { g.line([at(cos(a) * r * 0.55, sin(a) * r * 0.55), at(cos(a) * r * 0.55 + cos(a + s * 1.7) * r * 0.32, sin(a) * r * 0.55 + sin(a + s * 1.7) * r * 0.32)], k, width * 0.8) } } }
            // Round things under the warm light from above left: the shade first, then lighter and smaller towards the light
            func mix(_ a: RGB, _ b: RGB, _ u: Double) -> RGB { a + (b - a) * max(0, min(1, u)) }
            func ball(_ c: CGPoint, _ w: Double, _ h: Double, _ dark: RGB, _ light: RGB) { for n in 0..<7 { let u = Double(n) / 6, s = 1 - u * 0.78; g.oval(at(c.x - w * 0.34 * u, c.y + h * 0.36 * u), w * s, h * s, mix(dark, light, u)) } }
            func tube(_ path: [CGPoint], _ wide: Double) { for n in 0..<7 { let u = Double(n) / 6; g.line(path.map { at($0.x - wide * 0.24 * u, $0.y + wide * 0.16 * u) }, mix(rgb(0x4A2C18), rgb(0xE9BE86), u), wide * (1 - u * 0.84)) } }
            switch name {
            // Five squares wide in the slanted view
            case "ring": let w = Iso.point(5, -5).x / 2.0.squareRoot(), h = w / 2; for (width, alpha) in [(11.0, 0.12), (7, 0.22), (3.4, 1)] { loop(w, h, width, alpha) }
            case "disc": for n in 0..<24 { let s = 1 - Double(n) / 26; g.oval(at(0, 0), 90 * s, 45 * s, white, 0.075) }
            case "glow": for n in 0..<16 { let s = 1 - Double(n) / 17; g.oval(at(0, 0), 19 * s, 25 * s, white, 0.085) }
            case "beam": for n in 0..<9 { let w = 30.0 - Double(n) * 3; for k in 0..<8 { let high = 150 - Double(k) * 17; g.fill([at(-w * 0.62, 0), at(-w, high), at(w, high), at(w * 0.62, 0)], rgb(0xFFE48A), 0.034) }; g.oval(at(0, 0), w, w / 2.2, rgb(0xFFF3C4), 0.07) }
            case "shield":
                let edge = [at(-11, 13), at(0, 16), at(11, 13), at(10, -2), at(0, -15), at(-10, -2)]
                g.fill(edge, rgb(0xFFF0B8)); g.fill(edge.map { at($0.x * 0.78, $0.y * 0.78) }, rgb(0x4E9FE0)); g.fill([at(-8.5, 10), at(0, 12.5), at(0, -11.5), at(-7.8, -1.5)], rgb(0x8CCBFA)); g.line([at(0, 9), at(0, -7)], white, 2.2); g.line([at(-5, 3.5), at(5, 3.5)], white, 2.2)
            case "fire": for (s, k) in [(1.0, 0xFF5A1E), (0.72, 0xFF9A2E), (0.44, 0xFFE07A)] as [(Double, UInt32)] { g.fill([at(-25, 0), at(-4, 8 * s), at(10, 9 * s), at(18 * s + 4, 0), at(10, -9 * s), at(-4, -8 * s)].map { at(s == 1 ? $0.x : $0.x * s + 5, $0.y) }, rgb(k)) ; g.oval(at(11, 0), 10 * s, 9 * s, rgb(k)) }
            case "flame": for (s, k) in [(1.0, 0xFF5A1E), (0.7, 0xFF9A2E), (0.4, 0xFFE58A)] as [(Double, UInt32)] { g.fill([at(-13, 4), at(-15, 18), at(-7, 30), at(-5, 22), at(1, 48), at(7, 26), at(11, 33), at(15, 16), at(12, 3), at(0, -3)].map { at($0.x * s, $0.y * s) }, rgb(k)) }
            case "mark":
                for (k, w) in [(ink, 7.0), (rgb(0xFF4A30), 4)] {
                    g.line((0...40).map { let a = Double($0) / 40 * 2 * .pi; return at(cos(a) * 15, sin(a) * 15) }, k, w)
                    for n in 0..<4 { let a = Double(n) * .pi / 2; g.line([at(cos(a) * 9, sin(a) * 9), at(cos(a) * 22, sin(a) * 22)], k, w) }
                }
                g.oval(at(0, 0), 4, 4, rgb(0xFFE08A))
            case "paw": let k = rgb(0x8A5522); g.oval(at(0, -4), 7, 5.5, k); for (x, y) in [(-8.0, 3.0), (-3, 8), (3, 8), (8, 3)] { g.oval(at(x, y), 2.9, 3.7, k) }
            case "hex":
                // An eye that weeps green
                g.fill([at(-17, 2), at(-8, 11), at(8, 11), at(17, 2), at(8, -6), at(-8, -6)], ink); g.fill([at(-13, 2), at(-6, 8), at(6, 8), at(13, 2), at(6, -3), at(-6, -3)], rgb(0xC6F58A)); g.oval(at(0, 2.5), 4.6, 5, rgb(0x7B3FA8)); g.oval(at(0, 2.5), 1.6, 4, ink)
                for (x, y) in [(-6.0, -11.0), (0, -15), (6, -11)] { g.oval(at(x, y), 2.4, 3.6, rgb(0x7ED957)) }
            // The blue one of the lightning would turn gold into green
            case "spark": for (r, a) in [(24.0, 0.35), (19, 1)] { g.fill((0..<8).map { let b = Double($0) * .pi / 4, q = $0 % 2 == 0 ? r : r * 0.3; return at(cos(b) * q, sin(b) * q) }, white, a) }
            case "bubble": g.oval(at(0, 0), 7, 7, rgb(0x3E8F34)); g.oval(at(0, 0), 5.6, 5.6, rgb(0xA6F06A)); g.oval(at(-2, 2.2), 1.7, 1.4, white)
            case "root0", "root1":
                let s = name == "root0" ? 1.0 : -1, path = [(0.0, -4.0), (5, 8), (1, 20), (-7, 29), (-6, 40), (3, 43), (8, 37), (4, 33)].map { at($0.0 * s, $0.1) }, side = [(2.0, 15.0), (11, 22), (15, 31), (10, 34)].map { at($0.0 * s, $0.1) }
                tube(side, 5.4); tube(path, 8)
                for (x, y) in [(-9.0, 34.0), (15, 35), (9, 42)] { ball(at(x * s, y), 4.8, 3.2, rgb(0x2F6B28), rgb(0xB4EE78)) }
                ball(at(0, -4), 12, 4, rgb(0x4A2F1A), rgb(0x9A6E44))
            case "leaf": g.fill([at(-8, 0), at(-2, 5), at(8, 0), at(-2, -5)], rgb(0x8FE05A)); g.line([at(-10, 0), at(6, 0)], rgb(0x3F7E2C), 1.4)
            case "key":
                for (k, w) in [(ink, 7.0), (rgb(0xFFD75E), 3.8)] { g.line((0...24).map { let a = Double($0) / 24 * 2 * .pi; return at(cos(a) * 7, 12 + sin(a) * 7) }, k, w); g.line([at(0, 5), at(0, -18)], k, w); g.line([at(0, -16), at(8, -16)], k, w); g.line([at(0, -9), at(6, -9)], k, w) }
            case "slash": for (x, k) in [(0.0, rgb(0x6E45A8)), (1.5, white)] { g.fill([at(-20, 20), at(4 + x, 4 + x), at(20, -20), at(-4 + x, -4 + x)], k, x == 0 ? 1 : 0.9); g.fill([at(20, 20), at(3 + x, -4), at(-20, -20), at(-3 + x, 4)], k, x == 0 ? 1 : 0.9) }
            case "flake": star(10, rgb(0x4F9FD8), 3.4); star(10, white, 1.6)
            case "frost":
                // Ferns of ice from the middle to the edge, lying on the ground
                for n in 0..<18 {
                    let a = Double(n) / 18 * 2 * .pi, far = n % 2 == 0 ? 205.0 : 150
                    func on(_ r: Double, _ b: Double) -> CGPoint { at(cos(b) * r, sin(b) * r / 2) }
                    g.line([on(26, a), on(far, a)], white, 2.4, 0.9)
                    for k in 1..<(n % 2 == 0 ? 7 : 5) { let r = 26 + Double(k) * 27, long = 24 - Double(k) * 1.6; for s in [-1.0, 1] { let q = on(r, a), e = a + s * 0.75; g.line([q, at(q.x + cos(e) * long, q.y + sin(e) * long / 2)], rgb(0xDDF4FF), 1.7, 0.85) } }
                }
            case "ice": for (x, h, w) in [(-10.0, 17.0, 5.0), (9, 20, 5.5), (0, 13, 6)] { g.fill([at(x - w, 0), at(x - w * 0.3, h), at(x + w, 0), at(x, -4)], rgb(0x5AAFE6)); g.fill([at(x - w, 0), at(x - w * 0.3, h), at(x, -4)], rgb(0xDDF5FF)) }
            case "hammer":
                tube([at(0, -22), at(0, 6)], 6)
                // The head from a little above: its top in the light, its front round, its far end in the shade
                let steel = rgb(0x4E5A6B), light = rgb(0xF2F4F6)
                g.fill([at(-17, 3), at(-17, 15), at(-12, 20), at(17, 20), at(21, 15), at(21, 7), at(15, 3)], rgb(0x3C4656))
                for n in 0..<8 { let u = Double(n) / 7, y = 3 + u * 10.5; g.fill([at(-17, y), at(-17, y + 1.8), at(15, y + 1.8), at(15, y)], mix(steel, light, 0.12 + 0.6 * sin(u * 2.2))) }
                g.fill([at(-17, 15), at(-12, 20), at(18, 20), at(15, 15)], mix(steel, light, 0.92))
                g.fill([at(15, 3), at(15, 15), at(18, 20), at(21, 15), at(21, 7)], mix(steel, light, 0.14))
                g.line([at(-16, 14.6), at(14, 14.6)], rgb(0xFFF6DE), 1.1, 0.9)
            case "note0", "note1":
                let two = name == "note1"
                for (k, d) in [(ink, 2.2), (white, 0)] { g.oval(at(-6, -9), 5.4 + d, 4.2 + d, k); g.line([at(-1.6, -9), at(-1.6, 13)], k, 2.4 + d * 1.6); if two { g.oval(at(9, -6), 5.4 + d, 4.2 + d, k); g.line([at(13.4, -6), at(13.4, 16)], k, 2.4 + d * 1.6); g.line([at(-1.6, 12), at(13.4, 15)], k, 5 + d * 1.6) } else { g.line([at(-1.6, 13), at(5, 9), at(7, 2)], k, 3.2 + d * 1.6) } }
            case "shadow":
                // Somebody in a hood, without feet: round, with the light on its left shoulder and a pale glow about it
                let hood = [at(-13, 2), at(-15, 22), at(-9, 38), at(0, 50), at(9, 38), at(15, 22), at(13, 2), at(8, 8), at(4, -2), at(0, 7), at(-5, -3), at(-8, 7)]
                for n in 0..<4 { let s = 1.08 - Double(n) * 0.05; g.fill(hood.map { at($0.x * s, 22 + ($0.y - 22) * s) }, rgb(0x9C6BFF), 0.13) }
                for n in 0..<9 { let u = Double(n) / 8, s = 0.9 - u * 0.62; g.fill(hood.map { at($0.x * s - 4.2 * u, 22 + ($0.y - 22) * s + 5 * u) }, mix(rgb(0x2C1A4A), rgb(0x9A80CC), u * 0.8), 0.9) }
                ball(at(0.5, 33), 7.2, 8, rgb(0x150A26), rgb(0x2E1C4C))
                for x in [-2.6, 3.6] { g.oval(at(x, 33), 2.6, 3.2, rgb(0xB98CFF), 0.45); g.oval(at(x, 33), 1.7, 2.2, rgb(0xF3E4FF)) }
            default: break
            }
        }
    }
}
