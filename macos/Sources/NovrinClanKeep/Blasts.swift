import KeepCore
import KeepView
import SpriteKit

/// Flashes, smoke, dust and flying stones of a battle. Each picture follows from the battle's step alone, so pause, speed and replays need nothing of their own.
@MainActor final class Blasts {
    enum What: Equatable { case hit, beaten, blast(Battle.Shot.Kind?), fall(Kind), muzzle, bolt, thorns(Double), healed, home, frost, breath(isFire: Bool) }
    struct Effect { let what: What, x: Double, y: Double, z: Double, toX: Double, toY: Double, toZ: Double, born: Double, lasts: Double, flashes: Bool
        func seen(_ t: Turn) -> Effect { let a = t.point(x, y), b = t.point(toX, toY); return Effect(what: what, x: a.0, y: a.1, z: z, toX: b.0, toY: b.1, toZ: toZ, born: born, lasts: lasts, flashes: flashes) }
    }
    var turn = Turn()
    /// One small picture at a moment. `tint`: nil leaves its own colours.
    struct Bit { var name: String, at: CGPoint, z: Double, size = 1.0, wide = 1.0, turn = 0.0, alpha = 1.0, tint: UInt32? }
    /// Never more pictures than this, and never more effects waiting for one.
    static let most = 260, mostEffects = 160
    let layer = SKNode()
    private(set) var effects: [Effect] = []
    /// Powers of heroes that strike at once. Those that last are read from the battle.
    private(set) var casts: [Powers.Cast] = []
    private var nodes: [SKSpriteNode] = [], tints: [UInt32: NSColor] = [:]
    /// A picture by its name, as the field keeps it.
    private let picture: (String) -> (SKTexture, CGSize, CGPoint)
    init(picture: @escaping (String) -> (SKTexture, CGSize, CGPoint)) { self.picture = picture }

    /// How many of the pictures belong to powers.
    private(set) var ofPowers = 0
    var shown: Int { nodes.count { !$0.isHidden } }
    func clear() { effects = []; casts = []; ofPowers = 0; strip() }
    /// The pictures are made anew, the effects go on.
    func strip() { layer.removeAllChildren(); nodes = [] }

    // MARK: What happens

    private func add(_ what: What, _ x: Double, _ y: Double, _ z: Double = 0, to: (Double, Double, Double)? = nil, at step: Double, lasts: Double) {
        // At most three full flashes a second in one place
        let canFlash: Bool = switch what { case .blast, .muzzle, .bolt: true; default: false }
        let flashes = canFlash && effects.count { $0.flashes && step - $0.born < Double(Rules.second) && hypot($0.x - x, $0.y - y) < 2 } < 3
        if effects.count >= Self.mostEffects { effects.remove(at: effects.firstIndex { $0.what == .hit } ?? 0) }
        effects.append(Effect(what: what, x: x, y: y, z: z, toX: to?.0 ?? x, toY: to?.1 ?? y, toZ: to?.2 ?? z, born: step, lasts: lasts, flashes: flashes))
    }
    func happen(_ events: [Battle.Event], _ b: Battle, isCalm: Bool) {
        let now = Double(b.step)
        func squares(_ n: Int) -> Double { Double(n) / 1000 }
        func hit(_ x: Double, _ y: Double, _ z: Double) { if !effects.contains(where: { $0.what == .hit && now - $0.born < 4 && hypot($0.x - x, $0.y - y) < 0.4 }) { add(.hit, x, y, z, at: now, lasts: 9) } }
        var hasJumped = false
        if b.step % 8 == 0 { for f in b.fighters where f.troop == .wyrm && f.isUp { add(.frost, squares(f.x), squares(f.y), at: now, lasts: 32) } }
        for (n, e) in events.enumerated() {
            switch e {
            case .power(let who, let isGuard): if let c = Powers.cast(who, isGuard: isGuard, next: events[(n + 1)...], b) { casts.append(c) }
            // Rain of Fire has bursts of its own
            case .burst(.bomb, _, _) where n > 0 && { if case .power = events[n - 1] { true } else { false } }(): break
            case .burst(let k, let x, let y): add(.blast(k), squares(x), squares(y), k == .lance ? 0.9 : k == .flak ? 1.1 : k == .missile ? 0.6 : 0.1, at: now, lasts: 30)
            case .hit(_, let x, let y, let flies): hit(squares(x), squares(y), flies ? 1.1 : 0.5)
            case .blow(let n), .guardBlow(let n):
                let f = if case .blow = e { b.fighters[n] } else { b.guards[n] }
                guard ![.ram, .slinger, .storm, .gunner, .drone, .tank, .copter, .jet].contains(f.troop) else { break }
                let x = squares(f.x), y = squares(f.y), dx = squares(f.lookX) - x, dy = squares(f.lookY) - y, far = max(0.01, hypot(dx, dy)), part = min(1, 0.75 / far)
                // The great ones strike from afar, with what comes out of their mouths
                if f.troop == .wyrm || f.troop == .dragon { let m = min(1, 1.3 / far); add(.breath(isFire: f.troop == .dragon), x + dx * m, y + dy * m, 1.5, to: (x + dx, y + dy, 0.3), at: now, lasts: 26); break }
                hit(x + dx * part, y + dy * part, 0.6)
            case .beaten(let n), .guardBeaten(let n): let f = if case .beaten = e { b.fighters[n] } else { b.guards[n] }; add(.beaten, squares(f.x), squares(f.y), f.troop.flies ? 1 : 0.2, at: now, lasts: 14)
            // One mark for a guard at a time, however many medics are near
            case .guardHeal(let n):
                let f = b.guards[n], x = squares(f.x), y = squares(f.y)
                if !effects.contains(where: { $0.what == .healed && hypot($0.x - x, $0.y - y) < 0.8 }) { add(.healed, x, y, f.troop.flies ? 2 : 1.3, at: now, lasts: 16) }
            case .guardHome(let n): let f = b.guards[n]; add(.home, squares(f.x), squares(f.y), at: now, lasts: 14)
            case .fell(let n):
                let p = b.pieces[n], half = Double(p.kind.size) / 2
                add(.fall(p.kind), Double(p.at.x) + half, Double(p.at.y) + half, at: now, lasts: p.kind == .wall ? 18 : Double(Rules.second) * 6)
            case .shot(.gunpost, let n):
                guard let t = b.pieces[n].aims else { break }
                let p = b.pieces[n], x = Double(p.at.x) + 1, y = Double(p.at.y) + 1, dx = squares(b.fighters[t].x) - x, dy = squares(b.fighters[t].y) - y, far = max(0.01, hypot(dx, dy))
                add(.muzzle, x + dx / far * 0.8, y + dy / far * 0.8, 1.05, to: (x + dx / far * 1.8, y + dy / far * 1.8, 1.05), at: now, lasts: 7)
            case .shot(.shock, _) where !hasJumped:
                hasJumped = true
                var order = 0.0
                for s in b.shots where s.kind == .spark && s.start == b.step {
                    func high(_ x: Int, _ y: Int) -> Double { b.fighters.contains { $0.troop.flies && $0.x == x && $0.y == y } ? 1.1 : 0.45 }
                    let isFirst = b.pieces.contains { $0.kind == .shock && ($0.at.x + 1) * 1000 == s.fromX && ($0.at.y + 1) * 1000 == s.fromY }
                    order = isFirst ? 0 : order + 2
                    add(.bolt, squares(s.fromX), squares(s.fromY), isFirst ? 2.3 : high(s.fromX, s.fromY), to: (squares(s.toX), squares(s.toY), high(s.toX, s.toY)), at: now + order, lasts: 7)
                }
            case .shot(.bramble, let n): if !isCalm { let p = b.pieces[n]; add(.thorns(p.kind.reach ?? 1), Double(p.at.x) + 1, Double(p.at.y) + 1, at: now, lasts: 9) }
            default: break
            }
        }
    }

    // MARK: How it looks

    /// A number between 0 and 1 that is always the same for the same effect and bit.
    private static func luck(_ e: Effect, _ n: Int) -> Double { let v = sin(e.x * 12.99 + e.y * 78.23 + e.born * 3.7 + Double(n) * 37.72) * 43758.55; return v - v.rounded(.down) }
    static func size(_ k: Battle.Shot.Kind?) -> Double { switch k { case .boulder: 1.2; case .bomb: 1.25; case .shell: 1; case .rocket, .missile: 0.9; case .storm, .flak: 0.8; case .lance: 0.65; default: 1 } }

    /// The flash of a small shot is nearly as large as that of a great one, or nobody sees it in the crowd.
    static func flash(_ k: Battle.Shot.Kind?) -> Double { 0.5 + size(k) / 2 }

    /// The bits of an effect, `age` steps after it began. With `isCalm` nothing moves: a still flash and a puff that fades.
    static func bits(_ e: Effect, age: Double, isCalm: Bool) -> [Bit] {
        guard age >= 0, age < e.lasts else { return [] }
        let p = Iso.point(e.x, e.y, e.z), t = age / e.lasts, depth = (e.x + e.y) * 10
        var all: [Bit] = []
        func puff(_ n: Int, _ dx: Double, _ dy: Double, _ size: Double, _ alpha: Double, _ tint: UInt32, _ z: Double) {
            all.append(Bit(name: "fx.puff\(n % 2)", at: CGPoint(x: p.x + dx, y: p.y + dy), z: z + Double(n) * 0.01, size: size, turn: isCalm ? 0 : luck(e, n + 50) * 6 + age * 0.02, alpha: max(0, min(1, alpha)), tint: tint))
        }
        /// Thrown up, comes down, hops once and fades
        func thrown(_ n: Int, _ name: String, _ reach: Double, _ high: Double, _ size: Double, _ over: Double) {
            let u = age / over
            guard u < 1 else { return }
            let a = luck(e, n) * 2 * .pi, far = (0.45 + luck(e, n + 9) * 0.55) * reach * min(1, u * 1.15), up = u < 0.62 ? sin(u / 0.62 * .pi) * high * (0.7 + luck(e, n + 17) * 0.5) : sin((u - 0.62) / 0.38 * .pi) * high * 0.18
            all.append(Bit(name: name, at: CGPoint(x: p.x + cos(a) * far, y: p.y + sin(a) * far / 2 + up), z: 5360 + Double(n) * 0.01, size: size * (0.75 + luck(e, n + 25) * 0.5), wide: name == "fx.coin" ? max(0.25, abs(cos(age * 0.45 + Double(n)))) : 1, turn: name == "fx.coin" ? 0 : age * 0.25 * (n % 2 == 0 ? 1 : -1), alpha: min(1, (1 - u) * 5), tint: nil))
        }
        switch e.what {
        case .hit: puff(0, 0, isCalm ? 0 : 4 * t, isCalm ? 0.36 : 0.22 + 0.24 * t, 0.9 * (1 - t), 0xFFF3DA, 5340)
        case .beaten: for n in 0..<(isCalm ? 1 : 3) { puff(n, isCalm ? 0 : Double(n - 1) * (5 + 9 * t), isCalm ? 6 : 4 + Double(n % 2) * 6 + 12 * t, isCalm ? 0.6 : 0.34 + 0.3 * t, 0.95 * (1 - t), 0xFFFFFF, 5330) }
        case .blast(let k):
            let s = size(k), isStorm = k == .storm
            if e.flashes, age < 5 { all.append(Bit(name: "fx.flash", at: CGPoint(x: p.x, y: p.y + 8 * s), z: 5380, size: flash(k) * (isCalm ? 1 : 0.76 + age * 0.12), turn: luck(e, 3), alpha: isCalm ? 1 : min(1, (5 - age) / 2), tint: nil)) }
            if isCalm { puff(0, 0, 10 * s, s * 1.1, 0.85 * (1 - t), isStorm ? 0xF2EDDD : 0xB9AC9C, 5350); break }
            if k != .lance, k != .flak, age < 10 { all.append(Bit(name: "fx.ring", at: p, z: 5345, size: s * (0.5 + age * 0.14), alpha: (1 - age / 10) * 0.9, tint: nil)) }
            // Warm at first, then smoke
            let warm = age < 4, count = k == .lance ? 5 : 7
            for n in 0..<count {
                let a = (Double(n) + luck(e, n) * 0.7) / Double(count) * 2 * .pi, out = (1 - pow(1 - t, 3)) * (17 + luck(e, n + 9) * 13) * s, rise = (n % 3 == 0 ? 34 : 17) * t * s
                let tone: UInt32 = warm && !isStorm ? (n % 2 == 0 ? 0xFFB347 : 0xFF8F3C) : isStorm ? 0xFFF4CF : k == .lance ? 0xF3E6CC : n % 2 == 0 ? 0xD8C9B4 : 0xA89A8C
                puff(n, cos(a) * out, sin(a) * out * 0.55 + 7 * s + rise, s * (0.42 + 0.5 * min(1, t * 2.2)), min(1, (1 - t) * 1.7), tone, 5350)
            }
            if !isStorm, k != .lance, k != .flak, k != .missile { for n in 0..<(k == .rocket ? 3 : 5) { thrown(n, "fx.stone", 46 * s, 42 * s, 0.9, 20) } }
        case .fall(let k):
            let wide = Double(k.size) * 32, isWall = k == .wall, dust = isWall ? 18.0 : 26
            if age < dust {
                let d = age / dust
                if isCalm { puff(0, 0, wide * 0.3, wide / 30, 0.8 * (1 - d), 0xEADCC2, 5300) } else {
                    for n in 0..<(isWall ? 4 : 5 + k.size * 2) {
                        let a = (Double(n) + luck(e, n) * 0.6) / Double(isWall ? 4 : 5 + k.size * 2) * 2 * .pi, out = wide * (n % 2 == 0 ? 0.15 + 0.35 * d : 0.35 + 0.4 * (1 - pow(1 - d, 2)))
                        puff(n, cos(a) * out, sin(a) * out * 0.5 + wide * 0.22 + 14 * d, (isWall ? 0.5 : 0.75 + Double(k.size) * 0.14) * (0.7 + 0.6 * d), min(1, (1 - d) * 1.6), n % 3 == 0 ? 0xCDBB9E : 0xEADCC2, 5300)
                    }
                }
            }
            guard !isCalm else { break }
            if isWall { for n in 0..<3 { thrown(n, "fx.stone", 34, 26, 0.9, 16) }; break }
            if k.isStore || k == .keep || k == .works {
                let isCoin = k == .hive || k == .cellar
                for n in 0..<(k == .keep ? 10 : 7) { thrown(n, isCoin || (k == .keep && n % 2 == 0) ? "fx.coin" : "fx.block", wide * 1.05, 62, 1, 28) }
            }
            // Thin smoke over the rubble: each wisp rises, is gone, and the next one follows
            for n in 0..<(k.size + 1) {
                let u = (age - 14) / 34 + Double(n) / Double(k.size + 1), w = u - u.rounded(.down)
                guard age > 14 else { break }
                puff(n + 20, (luck(e, n + 70) - 0.5) * wide * 0.7 + sin(u * 3) * 5, wide * 0.1 + w * 62, 0.35 + w * 0.6, sin(w * .pi) * 0.7 * min(1, (1 - t) * 3) * min(1, (age - 14) / 10), 0x9C938A, depth + 5)
            }
        case .muzzle:
            let q = Iso.point(e.toX, e.toY, e.toZ), turn = atan2(q.y - p.y, q.x - p.x)
            if e.flashes, age < 3 { all.append(Bit(name: "fx.muzzle", at: p, z: 5320, size: isCalm ? 0.9 : 0.8 + age * 0.15, turn: turn, alpha: isCalm ? 1 : min(1, 3 - age), tint: nil)) }
            if !isCalm || e.flashes { puff(0, isCalm ? 0 : cos(turn) * 14 * t, isCalm ? 0 : sin(turn) * 14 * t + 5 * t, 0.18 + (isCalm ? 0.1 : 0.2 * t), 0.7 * (1 - t), 0xF4EEE2, 5319) }
        case .bolt:
            let q = Iso.point(e.toX, e.toY, e.toZ), far = hypot(q.x - p.x, q.y - p.y), count = max(1, min(8, Int((far / 42).rounded()))), turn = atan2(q.y - p.y, q.x - p.x), long = far / Double(count) / 45
            for n in 0..<count {
                let u = (Double(n) + 0.5) / Double(count)
                all.append(Bit(name: "shot.spark", at: CGPoint(x: p.x + (q.x - p.x) * u, y: p.y + (q.y - p.y) * u), z: 5310 + Double(n) * 0.01, size: 1.35, wide: long / 1.35, turn: turn, alpha: min(1, (1 - t) * 3), tint: nil))
            }
            if e.flashes, age < 5 { all.append(Bit(name: "fx.spark", at: q, z: 5315, size: isCalm ? 0.6 : 0.45 + age * 0.07, turn: luck(e, 1), alpha: isCalm ? 1 : min(1, (5 - age) / 2), tint: nil)) }
        case .frost:
            // Cold air and ice crystals as far as its frost reaches
            for n in 0..<7 {
                let a = (Double(n) + luck(e, n)) / 7 * 2 * .pi, far = (0.3 + 0.7 * luck(e, n + 9)) * 5, q = Iso.point(e.x + cos(a) * far, e.y + sin(a) * far), x = q.x - p.x, y = q.y - p.y + (isCalm ? 0 : 10 * t), fade = sin(t * .pi)
                puff(n, x, y, 0.8 + 0.3 * luck(e, n + 17), 0.42 * fade, 0xBFE8FF, 5290)
                all.append(Bit(name: "fx.spark", at: CGPoint(x: q.x, y: y + p.y + 8), z: 5291, size: 0.2 + 0.1 * luck(e, n + 25), turn: luck(e, n) * 3, alpha: 0.8 * fade, tint: 0xE8F8FF))
            }
        case .breath(let isFire):
            let q = Iso.point(e.toX, e.toY, e.toZ)
            func tone(_ n: Int) -> UInt32 { isFire ? [0xFFD24A, 0xFF8F2E, 0xFF5E24][n % 3] : [0xFFFFFF, 0xBFE8FF, 0x8FD0FF][n % 3] }
            // Out of the mouth, wider towards the target
            for n in 0..<9 {
                let u = (Double(n) + 0.5) / 9, own = isCalm ? 0.5 : (age - u * 7) / 12
                guard own > 0, own < 1 else { continue }
                puff(n, (q.x - p.x) * u, (q.y - p.y) * u + (isCalm ? 0 : own * 5), 0.24 + u * 0.55 + own * 0.15, sin(own * .pi) * 0.95, tone(n), 5352)
            }
            // Where it strikes: the fire goes out into smoke, the frost into glitter
            let after = (age - 6) / (e.lasts - 6)
            guard after > 0 else { break }
            if after < 0.5 { all.append(Bit(name: "fx.ring", at: q, z: 5345, size: isCalm ? 1.2 : 0.7 + after * 2, alpha: (1 - after * 2) * 0.9, tint: isFire ? nil : 0xBFE8FF)) }
            for n in 0..<8 {
                let a = (Double(n) + luck(e, n) * 0.7) / 8 * 2 * .pi, out = isCalm ? 24 : (1 - pow(1 - after, 3)) * (26 + 16 * luck(e, n + 9))
                puff(n + 20, q.x - p.x + cos(a) * out, q.y - p.y + sin(a) * out * 0.55 + 20 * after, 0.5 + 0.4 * after, min(1, (1 - after) * 1.6), isFire && after > 0.55 ? 0x8F8378 : tone(n), 5350)
            }
        case .healed:
            // The medic's cross, which rises and fades
            for n in 0..<2 { all.append(Bit(name: "fx.puff0", at: CGPoint(x: p.x, y: p.y + (isCalm ? 4 : 10 * t)), z: 5335 + Double(n) * 0.01, size: 0.14, wide: 3.2, turn: n == 0 ? 0 : .pi / 2, alpha: min(1, (1 - t) * 2), tint: 0x58D66B)) }
        case .home:
            all.append(Bit(name: "fx.ring", at: p, z: 5300, size: isCalm ? 0.6 : 0.35 + 0.4 * t, alpha: 0.7 * (1 - t), tint: 0xBFFF8C))
            for n in 0..<(isCalm ? 1 : 2) { puff(n, isCalm ? 0 : Double(n * 2 - 1) * (6 + 8 * t), 2, 0.2 + 0.16 * t, 0.7 * (1 - t), 0xEADCC2, 5301) }
        case .thorns(let reach): all.append(Bit(name: "fx.ring", at: p, z: -810, size: reach / 0.7, alpha: 0.55 * (1 - t), tint: 0xBFFF8C))
        }
        return all
    }
    /// Everything at a moment of the battle. The great ones come first when there are too many.
    func draw(_ b: Battle, before: [CGPoint] = [], part: Double, isCalm: Bool) {
        if b.isOver { clear(); return }
        let now = Double(b.step) + part
        effects.removeAll { now - $0.born >= $0.lasts }
        var used = 0
        func lay(_ e: Effect) { let e = e.seen(turn); lay(Self.bits(e, age: now - e.born, isCalm: isCalm), most: Self.most) }
        func lay(_ bits: [Bit], most: Int) {
            for bit in bits where bit.alpha > 0.01 {
                guard used < most else { return }
                if used == nodes.count { let n = SKSpriteNode(); layer.addChild(n); nodes.append(n) }
                let n = nodes[used], p = picture(bit.name)
                used += 1
                n.isHidden = false
                // `size` counts the scale in, so what this node showed before must not stay in it
                n.setScale(1)
                n.texture = p.0; n.size = p.1; n.anchorPoint = p.2
                n.position = bit.at; n.zPosition = bit.z; n.zRotation = bit.turn; n.alpha = bit.alpha
                n.xScale = bit.size * bit.wide; n.yScale = bit.size
                if let k = bit.tint {
                    if tints[k] == nil { let c = rgb(k); tints[k] = NSColor(srgbRed: c.x, green: c.y, blue: c.z, alpha: 1) }
                    n.color = tints[k]!; n.colorBlendFactor = 1
                } else { n.colorBlendFactor = 0 }
            }
        }
        casts.removeAll { now - $0.born >= $0.lasts }
        for c in casts + (b.spells.isEmpty ? [] : Powers.lasting(b, before: before, part: part)) { lay(Powers.bits(c.seen(turn), age: now - c.born, isCalm: isCalm), most: Powers.most) }
        ofPowers = used
        for e in effects.reversed() where e.what != .hit { lay(e) }
        for e in effects.reversed() where e.what == .hit { lay(e) }
        for n in used..<max(used, nodes.count) { nodes[n].isHidden = true }
    }
}
