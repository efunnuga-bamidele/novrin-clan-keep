import CoreGraphics
import KeepCore

/// The five lands: their ground, what lies round the field, and what grows there.
enum GroundArt {
    enum Thing: Int { case birch, oak, fir, reed, rock, heather, stone, tuft, flower, salt, snowRock, lily, meadow, bush, log, stump }
    struct Look { let ground, spot, field, around, wave: RGB; let big: [Thing], small: [Thing]; let isWater: Bool }
    static func look(_ l: Land) -> Look {
        switch l {
        case .shore: Look(ground: rgb(0xD9CB9A), spot: rgb(0xCDBB82), field: rgb(0xB9C27C), around: rgb(0x5FA9B5), wave: rgb(0x7FC3CB), big: [.reed, .reed, .lily, .rock], small: [.tuft, .tuft, .rock], isWater: true)
        case .vale: Look(ground: rgb(0x93BE5C), spot: rgb(0x86B252), field: rgb(0xA2CB69), around: rgb(0x46702E), wave: rgb(0x5C8838), big: [.birch, .birch, .oak, .rock], small: [.tuft, .flower, .flower, .tuft], isWater: false)
        case .moor: Look(ground: rgb(0xB98C68), spot: rgb(0xA97D64), field: rgb(0xC69E76), around: rgb(0x8A5E5C), wave: rgb(0x9A6B66), big: [.heather, .heather, .stone, .heather, .oak], small: [.tuft, .heather, .rock], isWater: false)
        case .cliffs: Look(ground: rgb(0xD8D6C4), spot: rgb(0xC8CCB4), field: rgb(0xC3D0A2), around: rgb(0x4B86A8), wave: rgb(0x6FA6C2), big: [.salt, .salt, .rock], small: [.tuft, .rock, .flower], isWater: true)
        case .fells: Look(ground: rgb(0xE6ECF2), spot: rgb(0xD6E0EA), field: rgb(0xDCE4DC), around: rgb(0xB7C8D8), wave: rgb(0xC8D6E3), big: [.fir, .fir, .snowRock, .fir], small: [.tuft, .snowRock], isWater: false)
        }
    }
    static let box = CGRect(x: -1500, y: -1420, width: 3000, height: 1820)

    static func ground(_ l: Land, scale: Double, isNight: Bool) -> Picture {
        let k = look(l)
        if l == .vale {
            let image = ValeGround.picture(box, scale: scale, isNight: isNight, around: k.around)
            return Picture.draw(box, scale: scale, isNight: isNight) { g in
                g.c.draw(image, in: CGRect(x: box.minX, y: box.minY, width: Double(image.width) / scale, height: Double(image.height) / scale))
                let kinds = (0..<4).compactMap { Art.picture("vale.bank\($0)", scale: scale, isNight: isNight) }
                guard kinds.count == 4 else { return }
                for s in ValeGround.stones() { let p = kinds[s.kind], w = p.size.width * s.size, h = p.size.height * s.size; g.c.draw(p.image, in: CGRect(x: s.at.x - p.anchor.x * w, y: s.at.y - p.anchor.y * h, width: w, height: h)) }
            }
        }
        return Picture.draw(box, scale: scale, isNight: isNight) { g in
            var d = Dice(UInt64(l.rawValue.utf8.reduce(7) { Int($0) &* 31 &+ Int($1) } & 0xFFFF))
            func any(_ a: Double, _ b: Double) -> Double { a + (b - a) * Double(d.below(10_000)) / 10_000 }
            g.c.setFillColor(g.color(k.around)); g.c.fill(box)
            for _ in 0..<420 { let w = any(20, 90); g.oval(CGPoint(x: any(-1500, 1500), y: any(-1420, 400)), w, k.isWater ? w * 0.06 : w * 0.3, k.wave, k.isWater ? 0.5 : 0.22) }
            if k.isWater {
                for _ in 0..<220 {
                    let x = any(-1500, 1500), y = any(-1420, 400), w = any(9, 40)
                    g.line([CGPoint(x: x - w, y: y), CGPoint(x: x, y: y + 2),
                            CGPoint(x: x + w, y: y + 0.8)], k.wave * 1.22, 1.4, 0.5)
                }
            }
            // The field with an uneven edge, and lighter bands where the water meets it
            func edge(_ grow: Double, _ wild: Double, _ seed: UInt64) -> CGPath {
                var e = Dice(seed), pts: [CGPoint] = []
                let a = -grow, b = 32 + grow, n = 28
                for (from, to) in [((a, a), (b, a)), ((b, a), (b, b)), ((b, b), (a, b)), ((a, b), (a, a))] {
                    for i in 0..<n { let f = Double(i) / Double(n), r = (Double(e.below(1000)) / 1000 - 0.3) * wild, cut = i == 0 ? -grow * 0.6 : 0
                        let x = from.0 + (to.0 - from.0) * f, y = from.1 + (to.1 - from.1) * f, ox = x - 16, oy = y - 16, s = 1 + (r + cut) / 16
                        pts.append(Iso.point(16 + ox * s, 16 + oy * s)) }
                }
                let path = CGMutablePath()
                path.move(to: CGPoint(x: (pts[0].x + pts.last!.x) / 2, y: (pts[0].y + pts.last!.y) / 2))
                for i in pts.indices { let q = pts[(i + 1) % pts.count]; path.addQuadCurve(to: CGPoint(x: (pts[i].x + q.x) / 2, y: (pts[i].y + q.y) / 2), control: pts[i]) }
                path.closeSubpath()
                return path
            }
            if k.isWater { for (grow, a) in [(3.4, 0.25), (2.6, 0.35)] { g.c.addPath(edge(grow, 0.8, 3)); g.c.setFillColor(g.color(k.wave * 1.12, a)); g.c.fillPath() } }
            if l == .cliffs {
                // The land stands high above the sea
                for n in stride(from: 34, through: 2, by: -4) { g.c.saveGState(); g.c.translateBy(x: 0, y: -Double(n)); g.c.addPath(edge(1.6, 0.7, 5)); g.c.setFillColor(g.color(rgb(0xEDEAE0) * (0.72 + 0.2 * Double(n % 8) / 8))); g.c.fillPath(); g.c.restoreGState() }
            }
            g.c.saveGState(); g.c.addPath(edge(1.6, 0.7, 5)); g.c.setFillColor(g.color(k.ground)); g.c.fillPath(); g.c.restoreGState()
            g.c.saveGState(); g.c.addPath(edge(1.6, 0.7, 5)); g.c.clip()
            for _ in 0..<520 { let x = any(0, 32), y = any(0, 32), w = any(10, 56); g.oval(Iso.point(x, y), w, w * 0.42, d.below(2) == 0 ? k.spot : k.ground * 1.05, 0.28) }
            // Where buildings may stand
            let path = CGMutablePath(); path.addLines(between: [Iso.point(3, 3), Iso.point(29, 3), Iso.point(29, 29), Iso.point(3, 29)]); path.closeSubpath()
            g.c.addPath(path); g.c.setFillColor(g.color(k.field, 0.75)); g.c.setStrokeColor(g.color(k.field, 0.75)); g.c.setLineWidth(26); g.c.setLineJoin(.round); g.c.drawPath(using: .fillStroke)
            g.c.saveGState()
            g.c.addPath(path); g.c.clip()
            let seed = l.rawValue.utf8.reduce(7) { $0 &* 31 &+ Int($1) } & 0xffff
            if let texture = TerrainPaint.image(k.field, seed: seed, night: isNight) {
                g.c.setAlpha(0.62)
                g.c.interpolationQuality = .high
                g.c.draw(texture, in: box)
            }
            g.c.restoreGState()
            g.c.saveGState()
            g.c.addPath(path); g.c.clip()
            if let glaze = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                colors: [g.color(k.field * 1.15, 0.55), g.color(k.ground, 0.06),
                         g.color(k.spot * 0.70, 0.38)] as CFArray, locations: [0, 0.47, 1]) {
                g.c.drawLinearGradient(glaze, start: CGPoint(x: -650, y: 100),
                    end: CGPoint(x: 700, y: -1100), options: [])
            }
            g.c.restoreGState()
            for _ in 0..<420 { let x = any(3, 29), y = any(3, 29), w = any(8, 44); g.oval(Iso.point(x, y), w, w * 0.42, d.below(2) == 0 ? k.spot : k.field * 1.06, 0.2) }
            // Small paired strokes give the meadow a finer surface at high zoom.
            let shade = k.spot * 0.78, shine = k.field * 1.13
            for _ in 0..<650 {
                let x = any(3, 29), y = any(3, 29), s = any(0.035, 0.095)
                g.line([Iso.point(x, y), Iso.point(x + s, y)], shade, 1.3, 0.38)
                g.line([Iso.point(x + 0.02, y + 0.05), Iso.point(x + s, y + 0.05)], shine, 1.1, 0.36)
            }
            // A broken line of pale stones marks the edge of the settled land.
            for n in 0..<104 {
                let t = Double(n % 26) + 3.5
                let x = n / 26 == 0 ? t : n / 26 == 1 ? 28.8 : n / 26 == 2 ? t : 3.2
                let y = n / 26 == 0 ? 3.2 : n / 26 == 1 ? t : n / 26 == 2 ? 28.8 : t
                let p = Iso.point(x, y)
                g.oval(CGPoint(x: p.x + 1, y: p.y - 1), 5, 2.3, shade, 0.36)
                g.oval(p, 4, 1.8, shine, 0.45)
            }
            g.c.restoreGState()
        }
    }
    static func box(_ t: Thing) -> CGRect { switch t { case .birch, .oak, .fir: CGRect(x: -34, y: -12, width: 72, height: 104); case .reed: CGRect(x: -26, y: -10, width: 52, height: 66); default: CGRect(x: -30, y: -14, width: 62, height: 54) } }
    /// Rendered where the land has such pictures, else drawn.
    static func picture(_ t: Thing, _ kind: Int, in land: Land, scale: Double, isNight: Bool) -> Picture { Art.picture("\(land.rawValue).\(t)\(kind)", scale: scale, isNight: isNight) ?? Picture.draw(box(t), scale: scale, isNight: isNight) { draw($0, t, kind) } }
    private static func draw(_ g: Pen, _ t: Thing, _ n: Int) {
        func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
        func shade(_ r: Double) { g.oval(at(6, -2), r, r * 0.4, rgb(0x0A1420), 0.2, lit: true) }
        let m = Double(n)
        switch t {
        case .birch:
            shade(22); g.line([at(0, 0), at(1 + m, 46)], rgb(0xEFEDE4), 5); g.line([at(0.6, 20), at(9, 36)], rgb(0xEFEDE4), 2.6)
            for y in [6.0, 15, 24, 33] { g.line([at(-2, y), at(1.4, y + 0.6)], rgb(0x4A4640), 1.5) }
            for (x, y, r) in [(0.0, 52.0, 17.0), (-11, 44, 12), (12, 45, 12), (2, 66, 13)] {
                crown(g, at(x + m, y), r, rgb(0x84AD46))
            }
        case .oak:
            shade(24); g.line([at(0, 0), at(0, 30)], rgb(0x6A4A30), 8); g.line([at(1, 18), at(10, 32)], rgb(0x6A4A30), 4)
            for (x, y, r) in [(-13.0, 38.0, 16.0), (13, 38, 16), (0, 48, 20), (-7, 60, 13), (9, 59, 12)] {
                crown(g, at(x, y), r, rgb(0x527F39))
            }
        case .fir:
            shade(18); g.line([at(0, 0), at(0, 14)], rgb(0x5A4030), 6)
            for i in 0..<4 { let y = 9 + Double(i) * 17, w = 25 - Double(i) * 5.4; g.fill([at(-w, y), at(w, y), at(0, y + 31)], rgb(0x3D7060) * (0.86 + Double(i) * 0.06)); g.fill([at(w * 0.15, y), at(w, y), at(0, y + 31)], rgb(0x2A5450)); g.fill([at(-w * 0.62, y + 11.6), at(-w * 0.1, y + 13), at(w * 0.2, y + 10.6), at(0, y + 31)], rgb(0xF2F6FA)) }
        case .reed:
            for i in 0..<9 { let x = Double(i) * 5 - 20, h = 26 + Double((i * 7 + n * 5) % 13) * 1.8; g.line([at(x * 0.6, 0), at(x, h)], rgb(0x6F9A4A) * (i % 2 == 0 ? 1 : 0.84), 2); if i % 2 == n % 2 { g.line([at(x, h - 1), at(x + 0.6, h + 9)], rgb(0x7A4E2C), 4.4) } }
        case .lily:
            for (x, y, r) in [(-12.0, 4.0, 11.0), (9, -1, 9), (4, 12, 8)] { g.oval(at(x, y), r, r * 0.45, rgb(0x5E9A54)); g.line([at(x, y), at(x + r * 0.8, y + r * 0.2)], rgb(0x4A8A92), 1.6) }; g.oval(at(-10, 7), 4, 3, rgb(0xF6DCE6)); g.oval(at(-10, 8), 1.6, 1.4, rgb(0xF2C64A))
        case .rock: shade(15); rock(g, 13 + m * 2, 13 + m, rgb(0x9C9A94))
        case .snowRock: shade(15); rock(g, 14 + m * 2, 15, rgb(0x8E99A6)); g.fill([at(-10, 11), at(-3, 17 + m), at(6, 15), at(9, 10), at(2, 12), at(-3, 9)], rgb(0xFBFDFF))
        case .salt: shade(17); rock(g, 17, 24 + m * 4, rgb(0xF0EEE6)); g.line([at(-9, 8), at(8, 5)], rgb(0xBDB7A4), 1.4, 0.7); g.line([at(-8, 15), at(6, 12)], rgb(0xBDB7A4), 1.4, 0.7)
        case .stone: shade(12); g.fill([at(-8, 0), at(6, 0), at(5, 34), at(-3, 39), at(-7, 33)], rgb(0x8C8478)); g.fill([at(1, 0), at(6, 0), at(5, 34), at(0, 37)], rgb(0x6A6258)); g.line([at(-5, 14), at(-1, 18), at(-4, 23)], rgb(0xC9A25E), 1.4)
        case .heather: g.oval(at(4, -1), 17, 6, rgb(0x0A1420), 0.16, lit: true); for i in 0..<8 { let x = Double(i) * 4.4 - 15, y = 6 + Double((i * 5 + n) % 4) * 2; g.oval(at(x, y - 2), 5.4, 5, rgb(0x6A6A4A)); g.oval(at(x, y + 3), 4.6, 4.2, [rgb(0xB05A94), rgb(0x9A4C8C), rgb(0xC878A8)][(i + n) % 3]) }
        case .tuft: for (x, h) in [(-6.0, 8.0), (-3, 12), (0, 9), (3, 13), (6, 7)] { g.line([at(x * 0.5, 0), at(x, h * 0.8)], rgb(0x5F8A3E), 1.7, 0.8) }
        case .flower: for (i, (x, y)) in [(-7.0, 3.0), (0, 7), (6, 2), (-1, 0)].enumerated() { g.line([at(x, y - 4), at(x, y)], rgb(0x5F8A3E), 1.2); g.oval(at(x, y + 1), 2.6, 2.3, [rgb(0xFFF3B0), rgb(0xF6B6C8), rgb(0xFFFFFF)][(i + n) % 3]); g.oval(at(x, y + 1), 0.9, 0.9, rgb(0xE59A2A)) }
        case .bush, .log, .stump: break
        case .meadow:
            g.oval(at(1, 0), 23, 6, rgb(0x3E622E), 0.22)
            for i in 0..<21 {
                let x = Double((i * 17 + n * 7) % 41) - 20
                let y = Double((i * 11 + n * 3) % 11) - 4
                let h = 4 + Double((i * 3 + n) % 6)
                let k = [rgb(0x668D36), rgb(0x8BAC49), rgb(0xABC35F)][i % 3]
                g.fill([at(x - 1, y), at(x + 1.2, y), at(x + 3, y + h)], k)
                if i % 5 == 0 {
                    g.oval(at(x + 3, y + h), 2.3, 1.8, n == 1 ? rgb(0xEBA6B4) : rgb(0xF5D574))
                    g.oval(at(x + 3, y + h), 0.8, 0.8, rgb(0xB97732))
                }
            }
        }
    }
    private static func crown(_ g: Pen, _ m: CGPoint, _ r: Double, _ k: RGB) {
        g.oval(CGPoint(x: m.x + 2, y: m.y - 2), r, r * 0.86, k * 0.58)
        for i in 0..<9 {
            let a = Double(i) * 2.4, spread = r * (0.25 + Double(i % 4) * 0.15)
            let x = m.x + cos(a) * spread, y = m.y + sin(a) * spread * 0.8
            let s = r * (0.36 + Double(i % 3) * 0.045)
            g.oval(CGPoint(x: x, y: y), s, s * 0.8, k * (0.87 + Double(i % 4) * 0.09))
            g.oval(CGPoint(x: x - s * 0.3, y: y + s * 0.32), s * 0.47, s * 0.27, k * 1.35, 0.72)
        }
    }
    private static func rock(_ g: Pen, _ w: Double, _ h: Double, _ k: RGB) {
        func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
        g.fill([at(-w, 0), at(w * 0.9, -2), at(w, h * 0.45), at(w * 0.4, h), at(-w * 0.4, h * 0.95), at(-w * 0.95, h * 0.5)], k)
        g.fill([at(w * 0.15, -2), at(w * 0.9, -2), at(w, h * 0.45), at(w * 0.4, h), at(w * 0.1, h * 0.5)], k * 0.74); g.fill([at(-w * 0.95, h * 0.5), at(-w * 0.4, h * 0.95), at(w * 0.4, h), at(w * 0.1, h * 0.55)], k * 1.08)
    }

    struct Place { let thing: Thing, kind: Int, x: Double, y: Double, size: Double }
    /// What grows there: large things only outside the field, small ones flat inside. Always the same for a land and number.
    static func places(_ l: Land, _ seed: Int) -> (outside: [Place], inside: [Place]) {
        if l == .vale { return vale(seed) }
        let k = look(l)
        var d = Dice(UInt64(seed &* 97 &+ 13)), out: [Place] = [], within: [Place] = []
        func f(_ a: Double, _ b: Double) -> Double { a + (b - a) * Double(d.below(10_000)) / 10_000 }
        while out.count < 100 {
            let x = f(-9, 41), y = f(-9, 41)
            let off = max(max(-x, x - 32), max(-y, y - 32))
            // Water plants near the shore, trees everywhere round
            guard off > (k.isWater ? 1.9 : 1.3), off < (k.isWater ? 5 : 9), !out.contains(where: { abs($0.x - x) + abs($0.y - y) < 1.05 }) else { continue }
            var t = k.big[d.below(k.big.count)]
            if l == .cliffs, off < 2.4 { t = .rock }
            let kind = d.below(3)
            out.append(Place(thing: t, kind: kind, x: x, y: y, size: 0.86 + Double(kind) * 0.14))
        }
        for _ in 0..<112 {
within.append(Place(thing: k.small[d.below(k.small.count)], kind: d.below(3), x: f(0.5, 31.5), y: f(0.5, 31.5), size: 0.8))
        }
        return (out, within)
    }
    /// Groups of one kind of tree with bushes at their feet and open ground between them; inside only low flowers and grass.
    private static func vale(_ seed: Int) -> (outside: [Place], inside: [Place]) {
        var d = Dice(UInt64(seed &* 97 &+ 29)), out: [Place] = [], within: [Place] = [], groups: [(x: Double, y: Double)] = []
        func f(_ a: Double, _ b: Double) -> Double { a + (b - a) * Double(d.below(10_000)) / 10_000 }
        func off(_ x: Double, _ y: Double) -> Double { max(max(-x, x - 32), max(-y, y - 32)) }
        // High things in front of the field stand further away, so that they hide nothing of it
        func add(_ t: Thing, _ kinds: Int, _ x: Double, _ y: Double, room: Double) {
            let isHigh = t == .oak || t == .birch, near = isHigh ? (max(x, y) > 32 ? 4.2 : 3) : 2.3
            if off(x, y) > near, !out.contains(where: { hypot($0.x - x, $0.y - y) < room }) { out.append(Place(thing: t, kind: d.below(kinds), x: x, y: y, size: f(0.88, 1.12))) }
        }
        for _ in 0..<4000 where groups.count < 30 {
            let x = f(-11, 43), y = f(-11, 43)
            guard off(x, y) > 4, off(x, y) < 11, !groups.contains(where: { hypot($0.x - x, $0.y - y) < 4.6 }) else { continue }
            groups.append((x, y))
            let t: Thing = d.below(5) < 3 ? .oak : .birch
            for _ in 0..<(3 + d.below(4)) { add(d.below(6) == 0 ? .birch : t, 3, x + f(-2.3, 2.3), y + f(-2.3, 2.3), room: 1.35) }
            for _ in 0..<2 { add(.bush, 1, x + f(-2.8, 2.8), y + f(-2.8, 2.8), room: 1.1) }
            let extra = [Thing.rock, .log, .stump, .rock][d.below(4)]
            add(extra, extra == .rock ? 2 : 1, x + f(-3.2, 3.2), y + f(-3.2, 3.2), room: 1.2)
        }
        for _ in 0..<60 { let x = f(-9, 41), y = f(-9, 41); add(d.below(3) == 0 ? .flower : .tuft, 1, x, y, room: 0.9) }
        for _ in 0..<26 {
            let x = f(0.8, 31.2), y = f(0.8, 31.2), isFlower = d.below(5) < 2, kind = d.below(2)
            for _ in 0..<(1 + d.below(3)) { within.append(Place(thing: isFlower ? .flower : .tuft, kind: isFlower ? kind : 0, x: min(31.4, max(0.6, x + f(-0.8, 0.8))), y: min(31.4, max(0.6, y + f(-0.8, 0.8))), size: f(0.6, 0.85))) }
        }
        return (out, within)
    }
}
