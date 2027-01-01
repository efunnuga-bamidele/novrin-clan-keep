import CoreGraphics
import KeepCore

/// The five lands: their ground, what lies round the field, and what grows there.
enum GroundArt {
    enum Thing: Int { case birch, oak, fir, reed, rock, heather, stone, tuft, flower, salt, snowRock, lily, meadow, bush, log, stump, palm, pine, pebble, shell, drift, boat, rack, wreck, thorn, rowan, dolmen, peat, post, arch, stack, bridge, nest, cairn, sledge }
    struct Look { let ground, spot, field, around, wave: RGB; let big: [Thing], small: [Thing]; let isWater: Bool }
    static func look(_ l: Land) -> Look {
        switch l {
        case .shore: Look(ground: rgb(0xD9CB9A), spot: rgb(0xCDBB82), field: rgb(0xC3C878), around: rgb(0x2C8CA6), wave: rgb(0x7FC3CB), big: [], small: [], isWater: true)
        case .vale: Look(ground: rgb(0x93BE5C), spot: rgb(0x86B252), field: rgb(0xA2CB69), around: rgb(0x46702E), wave: rgb(0x5C8838), big: [.birch, .birch, .oak, .rock], small: [.tuft, .flower, .flower, .tuft], isWater: false)
        case .moor: Look(ground: rgb(0xB98C68), spot: rgb(0xA97D64), field: rgb(0xB3B874), around: rgb(0x6E5A50), wave: rgb(0x9A6B66), big: [], small: [], isWater: false)
        case .cliffs: Look(ground: rgb(0xD8D6C4), spot: rgb(0xC8CCB4), field: rgb(0xC3D0A2), around: rgb(0x4B86A8), wave: rgb(0x6FA6C2), big: [.salt, .salt, .rock], small: [.tuft, .rock, .flower], isWater: true)
        case .fells: Look(ground: rgb(0xE6ECF2), spot: rgb(0xD6E0EA), field: rgb(0xDCE4DC), around: rgb(0xB7C8D8), wave: rgb(0xC8D6E3), big: [.fir, .fir, .snowRock, .fir], small: [.tuft, .snowRock], isWater: false)
        }
    }
    /// Grass that a building brings along, in the middle of the field's two colours.
    static func turf(_ l: Land) -> RGB { LandGround.paints[l].map { (rgb($0.field.0) + rgb($0.field.1)) * 0.5 } ?? look(l).field }
    static let box = CGRect(x: -1500, y: -1420, width: 3000, height: 1820)

    static func ground(_ l: Land, scale: Double, isNight: Bool) -> Picture {
        let k = look(l)
        let paint = LandGround.paints[l]
        if l == .vale || paint != nil {
            let image = paint.map { LandGround.picture(box, $0, l, scale: scale, isNight: isNight) } ?? ValeGround.picture(box, scale: scale, isNight: isNight, around: k.around), stones = paint == nil ? ValeGround.stones() : LandGround.stones(l)
            return Picture.draw(box, scale: scale, isNight: isNight) { g in
                g.c.draw(image, in: CGRect(x: box.minX, y: box.minY, width: Double(image.width) / scale, height: Double(image.height) / scale))
                let kinds = (0..<4).compactMap { Art.picture("\(l.rawValue).bank\($0)", scale: scale, isNight: isNight) }
                if l == .fells { for (path, wide) in LandGround.cracks() { g.line(path, rgb(0xEAF6FC), wide, 0.75) } }
                guard kinds.count == 4 else { return }
                for s in stones { let p = kinds[s.kind], w = p.size.width * s.size, h = p.size.height * s.size; g.c.draw(p.image, in: CGRect(x: s.at.x - p.anchor.x * w, y: s.at.y - p.anchor.y * h, width: w, height: h)) }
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
        case .bush, .log, .stump, .palm, .pine, .pebble, .shell, .drift, .boat, .rack, .wreck, .thorn, .rowan, .dolmen, .peat, .post, .arch, .stack, .bridge, .nest, .cairn, .sledge: break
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
        if let g = growth[l] { return grown(l, g, seed) }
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
    /// What grows on a land. A group is mostly one of `trees`, now and then `guest`, with `foot` and one of `extra` beside it; `strewn` lies between the groups, `low` inside the field.
    private struct Growth {
        let trees: [Thing], guest: Thing, foot: Thing, extra: [Thing], strewn: (Thing, Thing), strewnKinds: Int, low: (Thing, Thing), kinds: [Thing: Int]
        /// How many groups, how far apart, how many trees at least in one and how close
        var groups = 30, apart = 4.6, trunks = 3, room = 1.35
        /// Pieces with a place of their own
        var set: [(thing: Thing, kind: Int, x: Double, y: Double)] = []
    }
    private static let high: Set<Thing> = [.oak, .birch, .palm, .pine, .thorn, .rowan, .fir]
    private static let growth: [Land: Growth] = [
        .vale: Growth(trees: [.oak, .oak, .oak, .birch, .birch], guest: .birch, foot: .bush, extra: [.rock, .log, .stump, .rock], strewn: (.flower, .tuft), strewnKinds: 1, low: (.flower, .tuft), kinds: [.oak: 3, .birch: 3, .rock: 2, .flower: 2]),
        .shore: Growth(trees: [.pine, .palm, .pine, .palm, .pine], guest: .palm, foot: .bush, extra: [.rock, .drift, .pebble, .rock], strewn: (.pebble, .tuft), strewnKinds: 2, low: (.flower, .shell), kinds: [.palm: 3, .pine: 3, .bush: 2, .rock: 2, .pebble: 2, .tuft: 2, .flower: 2, .shell: 2], set: [
            (.boat, 0, 12.5, 35.2), (.rack, 0, -3.6, 19), (.wreck, 0, 36, 20.5), (.boat, 0, 15, -4), (.drift, 0, 35.2, 12), (.drift, 0, 21, 35),
            (.palm, 0, 13.2, 41), (.palm, 1, 12, 42.2), (.rock, 1, 14.6, 41.8), (.bush, 0, 12, 40.6), (.palm, 2, 41.8, 14), (.palm, 0, 40.6, 13.2), (.rock, 0, 42.2, 15.4), (.bush, 1, 41.6, 12.2), (.rock, 1, 39.6, 24.2), (.rock, 0, 22, 40.4),
            (.reed, 0, -6.4, 22.6), (.reed, 1, -7.4, 21.4), (.reed, 0, -5.6, 24.2), (.reed, 1, 18.2, -6.9), (.reed, 0, 19.4, -6.2), (.reed, 1, 23.2, -7.2), (.reed, 0, 17.4, -8.4)]),
        .moor: Growth(trees: [.thorn, .rowan, .thorn, .fir, .rowan], guest: .fir, foot: .heather, extra: [.rock, .stone, .log, .stone], strewn: (.heather, .tuft), strewnKinds: 2, low: (.flower, .tuft), kinds: [.thorn: 3, .rowan: 2, .fir: 2, .heather: 3, .rock: 2, .stone: 3, .tuft: 2, .flower: 2], set: [
            (.dolmen, 0, 36.2, 15), (.dolmen, 0, 14.5, -4.4), (.peat, 0, 11, 35.6), (.peat, 0, -4.2, 12), (.post, 0, 15, 35.4), (.post, 0, -4, 20.5), (.stone, 0, 36.4, 18.4), (.stone, 1, 37.6, 19.8), (.stone, 2, 36, 21), (.post, 0, 22, -3.6),
            (.reed, 0, 11, 38.2), (.reed, 1, 15.4, 39.4), (.reed, 0, 14.2, 42.2), (.reed, 1, 38.2, 9), (.reed, 0, 41.6, 11.6), (.reed, 1, 39.8, 6.2), (.reed, 0, -5.6, 17.4), (.reed, 1, -8, 13.6), (.reed, 0, 17, -8.6), (.reed, 1, 21.6, -7.4)]),
        .cliffs: Growth(trees: [.pine, .pine, .pine, .stone, .pine], guest: .pine, foot: .bush, extra: [.rock, .stone, .rock, .nest], strewn: (.bush, .tuft), strewnKinds: 2, low: (.flower, .tuft), kinds: [.pine: 3, .bush: 2, .rock: 2, .stone: 2, .tuft: 2, .flower: 2], set: [
            onScreen(.bridge, 0, -880, LandGround.bridgeFoot), onScreen(.arch, 0, 850, -935), onScreen(.stack, 0, -1010, -880), onScreen(.stack, 0, 1030, -850), onScreen(.stack, 0, 470, -1130), onScreen(.rock, 1, -770, -1035), onScreen(.rock, 1, 960, -1015), onScreen(.arch, 1, -760, -130),
            (.nest, 0, 7.5, 35.1), (.nest, 0, 35, 6.5), (.arch, 0, 14.5, -5), (.stone, 0, -4.4, 18), (.rock, 0, 35, 19), (.rock, 1, 18, 35.1), (.pine, 0, -4.4, 31.6), (.pine, 1, 31.4, -4.6)]),
        .fells: Growth(trees: [.fir, .fir, .fir, .fir, .fir], guest: .birch, foot: .bush, extra: [.rock, .drift, .log, .rock], strewn: (.drift, .tuft), strewnKinds: 2, low: (.flower, .tuft), kinds: [.fir: 3, .birch: 2, .bush: 2, .rock: 2, .drift: 2, .tuft: 2, .flower: 2], groups: 46, apart: 3.5, trunks: 5, room: 1.05, set: [
            (.sledge, 0, 14.6, 35.9), (.cairn, 0, 36.4, 17), (.cairn, 0, -4.2, 11), (.sledge, 0, 22.5, -4.6), (.rock, 0, 7.6, 37.6), (.rock, 0, 36.6, 7.4), (.log, 0, -4.4, 24), (.birch, 0, 17.5, 39.6), (.birch, 1, 39.4, 16.4), (.rock, 0, 13, -4.6)])]
    /// A piece that stands at a place of the picture, such as in the sea below.
    private static func onScreen(_ t: Thing, _ kind: Int = 0, _ x: Double, _ y: Double) -> (thing: Thing, kind: Int, x: Double, y: Double) { (t, kind, (x / 32 - y / 16) / 2, (-y / 16 - x / 32) / 2) }
    private static func grown(_ l: Land, _ g: Growth, _ seed: Int) -> (outside: [Place], inside: [Place]) {
        var d = Dice(UInt64(seed &* 97 &+ 29)), out: [Place] = g.set.map { Place(thing: $0.thing, kind: $0.kind, x: $0.x, y: $0.y, size: 1) }, within: [Place] = [], groups: [(x: Double, y: Double)] = []
        func f(_ a: Double, _ b: Double) -> Double { a + (b - a) * Double(d.below(10_000)) / 10_000 }
        func off(_ x: Double, _ y: Double) -> Double { max(max(-x, x - 32), max(-y, y - 32)) }
        // High things in front of the field stand further away, so that they hide nothing of it
        func add(_ t: Thing, _ kinds: Int, _ x: Double, _ y: Double, room: Double) {
            let isHigh = high.contains(t), near = isHigh ? (max(x, y) > 32 ? 4.2 : 3) : 2.3
            if off(x, y) > near, LandGround.isDry(l, x, y), !out.contains(where: { hypot($0.x - x, $0.y - y) < room + ($0.thing == .arch && $0.kind == 1 ? 2.6 : [.boat, .rack, .wreck, .dolmen, .peat, .arch, .sledge, .cairn].contains($0.thing) ? 0.9 : 0) }) {
                let kind = d.below(kinds), size = f(0.88, 1.12)
                // Old firs behind the field, where they hide nothing of it
                out.append(Place(thing: t, kind: kind, x: x, y: y, size: l == .fells && t == .fir && kind == 0 && min(x, y) < 0 ? size * 1.25 : size))
            }
        }
        func kinds(_ t: Thing) -> Int { g.kinds[t] ?? 1 }
        for _ in 0..<4000 where groups.count < g.groups {
            let x = f(-11, 43), y = f(-11, 43)
            guard off(x, y) > 4, off(x, y) < 11, !groups.contains(where: { hypot($0.x - x, $0.y - y) < g.apart }), LandGround.isDry(l, x, y) else { continue }
            groups.append((x, y))
            let t = g.trees[d.below(5)]
            for _ in 0..<(g.trunks + d.below(4)) { let now = d.below(6) == 0 ? g.guest : t; add(now, kinds(now), x + f(-2.3, 2.3), y + f(-2.3, 2.3), room: g.room) }
            for _ in 0..<2 { add(g.foot, kinds(g.foot), x + f(-2.8, 2.8), y + f(-2.8, 2.8), room: 1.1) }
            let extra = g.extra[d.below(4)]
            add(extra, kinds(extra), x + f(-3.2, 3.2), y + f(-3.2, 3.2), room: 1.2)
        }
        for _ in 0..<60 { let x = f(-9, 41), y = f(-9, 41); add(d.below(3) == 0 ? g.strewn.0 : g.strewn.1, g.strewnKinds, x, y, room: 0.9) }
        for _ in 0..<26 {
            let x = f(0.8, 31.2), y = f(0.8, 31.2), t = d.below(5) < 2 ? g.low.0 : g.low.1, kind = d.below(2) % kinds(t)
            for _ in 0..<(1 + d.below(3)) { within.append(Place(thing: t, kind: kind, x: min(31.4, max(0.6, x + f(-0.8, 0.8))), y: min(31.4, max(0.6, y + f(-0.8, 0.8))), size: f(0.6, 0.85))) }
        }
        return (out, within)
    }
}

/// The painted ground of the lands with water: field, bank, wild ground, and a sea or dark pools. One row of `paints` for each land.
enum LandGround {
    private typealias F3 = SIMD3<Float>
    struct Paint: Sendable {
        let field: (UInt32, UInt32), wild: (UInt32, UInt32), patches: (UInt32, UInt32), soil: UInt32
        /// Bare earth and shadow on the bank, blades of grass and ripples on the ground outside
        let bare: Float, bank: Float, blades: Float, ripples: Float
        /// Water from the edge to the deep, and how wide that is; the wet ground beside it; lines of foam: where, how wide, how strong
        let shallow: UInt32, middle: UInt32, deep: UInt32, depth: Float, clear: Float, wet: Float, wetWide: Float, foam: UInt32, lines: [SIMD3<Float>], waves: Float
        /// Blades of grass on the field
        var lawn: Float = 0.115
    }
    static let paints: [Land: Paint] = [
        .shore: Paint(field: (0xB2BD66, 0xCFD184), wild: (0xE6C98C, 0xF3DFAE), patches: (0xB9BC6C, 0xDDB678), soil: 0xDDB878, bare: 0.5, bank: 0.55, blades: 0.045, ripples: 0.05, shallow: 0x8FDCCB, middle: 0x45B4BE, deep: 0x2C8CA6, depth: 6, clear: 0.9, wet: 0.24, wetWide: 0.9, foam: 0xFFFDF2, lines: [SIMD3(0.06, 0.2, 0.95), SIMD3(0.85, 0.13, 0.5), SIMD3(1.8, 0.1, 0.25)], waves: 0.11),
        .moor: Paint(field: (0xA0A85F, 0xC7C98C), wild: (0x857B48, 0xA89E62), patches: (0x8A5A80, 0xA8683C), soil: 0x4E3628, bare: 0.9, bank: 1, blades: 0.13, ripples: 0, shallow: 0x5B4838, middle: 0x36343F, deep: 0x2B303E, depth: 2.2, clear: 0.35, wet: 0.5, wetWide: 0.7, foam: 0xA9B6CC, lines: [SIMD3(0.3, 0.1, 0.3)], waves: 0.16),
        .cliffs: Paint(field: (0x93AE6A, 0xB6C988), wild: (0xCFA661, 0xE8C988), patches: (0xA5AC5C, 0xC08A56), soil: 0xC98A58, bare: 0.75, bank: 0.85, blades: 0.1, ripples: 0, shallow: 0xA8E4E2, middle: 0x5CB6D2, deep: 0x4B86A8, depth: 5, clear: 0.6, wet: 0.2, wetWide: 0.6, foam: 0xFFFFFF, lines: [SIMD3(0.06, 0.22, 0.95), SIMD3(0.8, 0.13, 0.5), SIMD3(1.7, 0.1, 0.25)], waves: 0.1),
        .fells: Paint(field: (0x9CC1EA, 0xBBD8F5), wild: (0xB6CAE1, 0xDAE5F1), patches: (0x9BB4D3, 0xE6EDF5), soil: 0x86A6D0, bare: 0.55, bank: 0.7, blades: 0.02, ripples: 0.04, shallow: 0xD3EBF6, middle: 0x8CC4DF, deep: 0x5B9FC8, depth: 1.9, clear: 0.3, wet: 0.1, wetWide: 0.6, foam: 0xF4FAFF, lines: [SIMD3(0.08, 0.2, 0.85)], waves: 0.025, lawn: 0.05)]

    private static func hash(_ x: Int32, _ y: Int32) -> Float { var v = UInt32(bitPattern: x &* 374761393 &+ y &* 668265263); v = (v ^ (v >> 13)) &* 1274126177; return Float((v ^ (v >> 16)) & 0xFFFFFF) / 16777216 }
    private static func noise(_ x: Float, _ y: Float) -> Float {
        let a = x.rounded(.down), b = y.rounded(.down), i = Int32(a), j = Int32(b), f = x - a, g = y - b, u = f * f * (3 - 2 * f), v = g * g * (3 - 2 * g), p = hash(i, j), q = hash(i &+ 1, j), r = hash(i, j &+ 1), s = hash(i &+ 1, j &+ 1)
        return (p + (q - p) * u) * (1 - v) + (r + (s - r) * u) * v
    }
    private static func smooth(_ a: Float, _ b: Float, _ x: Float) -> Float { let t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t) }
    private static func bump(_ a: Float, _ b: Float, _ x: Float) -> Float { let t = (x - a) / (b - a); return t <= 0 || t >= 1 ? 0 : sin(t * .pi) }
    private static func tint(_ h: UInt32) -> F3 { F3(Float(h >> 16 & 255), Float(h >> 8 & 255), Float(h & 255)) / 255 }
    private static func blend(_ a: F3, _ b: F3, _ t: Float) -> F3 { a + (b - a) * t }

    /// Squares beyond the crest of the bank, less than 0 on the field, and the way out from it.
    private static func edge(_ l: Land, _ gx: Float, _ gy: Float) -> (Float, F3) {
        let s: Float = l == .shore ? 210 : l == .moor ? 340 : l == .cliffs ? 470 : 610, r: Float = 6, half: Float = 17.5, x = abs(gx - 16) - half + r, y = abs(gy - 16) - half + r, a = max(x, 0), b = max(y, 0), n = (a * a + b * b).squareRoot()
        let wild = (noise(gx * 0.33 + s, gy * 0.33 + s) - 0.5) * 1.5 + (noise(gx * 1.1 + s, gy * 1.1 + 90) - 0.5) * 0.35
        return (n + min(0, max(x, y)) - r + wild, n > 0.001 ? F3(a / n * (gx < 16 ? -1 : 1), b / n * (gy < 16 ? -1 : 1), 0) : (x > y ? F3(gx < 16 ? -1 : 1, 0, 0) : F3(0, gy < 16 ? -1 : 1, 0)))
    }
    private static let islets: [F3] = [F3(13, 41.2, 2.9), F3(41.4, 13.8, 3), F3(39.6, 24.4, 1.5), F3(22, 40.4, 1.3)], lagoons: [F3] = [F3(20.6, -8.2, 2.7), F3(-7.6, 23.6, 2.3)]
    private static let pools: [F3] = [F3(13, 40.4, 2.5), F3(40, 9, 2.6), F3(-7.4, 16, 2.3), F3(19, -7.6, 2.4), F3(26.5, 38.4, 1.5), F3(39.6, 25.5, 1.8), F3(-8, 28, 1.8), F3(3, -9, 2)]
    private static let tarns: [F3] = [F3(fallAt / 64 + 24.05, 24.05 - fallAt / 64, 1.25), F3(9, -6.6, 1.9), F3(-7.6, 21, 1.7)]
    private static let frozen: [F3] = [F3(11.6, 40, 3), F3(40.4, 11, 2.8), F3(-7.8, 18, 2.6), F3(20, -7.9, 2.5), F3(27.4, 38.6, 1.6), F3(38.8, 26.4, 1.7), F3(3, -8.6, 1.8)]
    /// The cliffs end in front: how high on the picture the brink is at x, and how deep the wall falls. At `fallAt` a stream goes over it.
    private static let fallAt: Float = 704
    private static func brink(_ x: Float) -> Float { (x * x + 25600).squareRoot() * 0.5 - 1166 + (noise(x / 150 + 30, 7.5) - 0.5) * 66 + (noise(x / 46 + 80, 3.5) - 0.5) * 28 + (noise(x / 13 + 210, 1.5) - 0.5) * 8 }
    private static func depth(_ x: Float) -> Float { 166 + noise(x / 120 + 60, 9.5) * 44 }
    /// The bridge to the pillar at x = -880 begins at the brink, 3.6 squares back and 4.4 up.
    static var bridgeFoot: Double { Double(brink(-765)) - 212 }
    private static let pillars: [F3] = [F3(-880, Float(bridgeFoot), 1.15), F3(789, -935, 0.85), F3(911, -935, 0.8), F3(-1010, -880, 0.95), F3(1030, -850, 0.95), F3(470, -1130, 0.95), F3(-770, -1035, 0.75), F3(960, -1015, 0.75)]
    private struct Column { var brink: Float = 0, deep: Float = 0, face: Float = 0, bend: Float = 0, fall: Float = 0, lip: Float = 0, mist: Float = 0 }
    /// The same as `noise`, for places side by side: it keeps the corners of the last cell.
    private struct Cell {
        var i = Int32.min, j = Int32.min, p: Float = 0, q: Float = 0, r: Float = 0, s: Float = 0
        mutating func noise(_ x: Float, _ y: Float) -> Float {
            let a = x.rounded(.down), b = y.rounded(.down), i = Int32(a), j = Int32(b), f = x - a, g = y - b, u = f * f * (3 - 2 * f), v = g * g * (3 - 2 * g)
            if i != self.i || j != self.j { self.i = i; self.j = j; p = hash(i, j); q = hash(i &+ 1, j); r = hash(i, j &+ 1); s = hash(i &+ 1, j &+ 1) }
            return (p + (q - p) * u) * (1 - v) + (r + (s - r) * u) * v
        }
    }
    private static let haze = tint(0xA4C6DC), turf = tint(0xC2B05A), stream = tint(0x9ED8EC), seabed = tint(0x8A5C48)
    private static let layers = [0xE2A86A, 0xC26F45, 0xF0CB94, 0xB85F3E, 0xD9965A].map { tint($0) }
    /// The striped wall `f` points below the brink.
    private static func wall(_ k: Column, _ x: Float, _ f: Float, _ cell: inout Cell) -> F3 {
        var c: F3
        if f < k.lip { c = turf * (1.06 - f / k.lip * 0.34) } else {
            let s = f * 0.036 + k.bend, n = s.rounded(.down), t = s - n
            c = layers[Int(n) % 5] * (1 + 0.045 * sin(s * 21))
            // Each layer stands out a little above the next
            var light = k.face + 0.13 * (1 - smooth(0.06, 0.26, t)) - 0.2 * smooth(0.74, 0.98, t)
            light *= 1 - 0.34 * smooth(0.3, 0.14, cell.noise(x / 8 + n * 17, f / 70 + 40)); light *= 0.66 + 0.34 * smooth(6, 34, f)
            c = blend(c * light, haze, 0.5 * (f / k.deep) * (f / k.deep))
        }
        if k.fall > 0 { c = blend(c, blend(stream, F3(1, 1, 1), smooth(0.3, 0.7, noise(x / 3.4 + 90, f / 46 + 20))), k.fall) }
        return c
    }
    /// Squares into the water, less than 0 on dry ground.
    private static func water(_ l: Land, _ gx: Float, _ gy: Float, _ d: Float) -> Float {
        let wild = (noise(gx * 0.42 + 400, gy * 0.42 + 400) - 0.5) * 1.5 + (noise(gx * 1.2 + 430, gy * 1.2 + 430) - 0.5) * 0.3
        func round(_ c: F3) -> Float { ((gx - c.x) * (gx - c.x) + (gy - c.y) * (gy - c.y)).squareRoot() - c.z + wild * 0.55 }
        if l == .cliffs {
            let x = (gx - gy) * 32, y = -(gx + gy) * 16
            return max(tarns.reduce(-9) { max($0, -round($1)) }, y < -770 && y > -984 ? (26 - abs(x - fallAt)) / 40 : -9)
        }
        guard l == .shore else { return (l == .fells ? frozen : pools).reduce(-9) { max($0, -round($1)) } }
        // Dunes behind the field, an island all in all
        let x = (gx - gy) * 32, y = -(gx + gy) * 32 + 120, a = x / 1280, b = y / 640, r = (a * a + b * b).squareRoot(), slope = max(0.0004, ((a / 1280) * (a / 1280) + (b / 640) * (b / 640)).squareRoot())
        let dunes = (r - 1) * r / slope / 45 + wild, beach = d - 3.1 - wild * 0.8
        return lagoons.reduce(islets.reduce(min(dunes, beach)) { min($0, round($1)) }) { max($0, min(-round($1), d - 1.6)) }
    }
    /// Whether something may grow here.
    static func isDry(_ l: Land, _ x: Double, _ y: Double) -> Bool { if l == .cliffs, Float(-(x + y) * 16) < brink(Float(x - y) * 32) + 34 { return false }; return paints[l] == nil || water(l, Float(x), Float(y), edge(l, Float(x), Float(y)).0) < -0.55 }

    /// Two squares that repeat without a seam, from about -1 to 1: blades of grass, and the crests of small waves.
    private static func textures(_ scale: Double) -> [SIMD2<Float>] {
        let side = 512, n = 512.0, c = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
        c.setFillColor(gray: 0.5, alpha: 1); c.fill(CGRect(x: 0, y: 0, width: n, height: n)); c.setLineCap(.round)
        var d = Dice(815)
        func f(_ a: Double, _ b: Double) -> Double { a + (b - a) * Double(d.below(1000)) / 1000 }
        for tone in [0.2, 0.84, 0.34, 0.72, 0.26, 0.92] {
            let path = CGMutablePath()
            for _ in 0..<1700 {
                let x = f(0, n), y = f(0, n), h = f(2.5, 6) * scale, lean = f(-1, 3.4) * scale
                for a in [0, -n] where a == 0 || x > n - 12 { for b in [0, -n] where b == 0 || y > n - 12 { path.move(to: CGPoint(x: x + a, y: y + b)); path.addLine(to: CGPoint(x: x + a + lean, y: y + b + h)) } }
            }
            c.addPath(path); c.setStrokeColor(gray: tone, alpha: 0.55); c.setLineWidth(1.15 * scale); c.strokePath()
        }
        let p = c.data!.assumingMemoryBound(to: UInt8.self), tau = Float.pi / 256
        let wave = (0..<7).map { _ in SIMD3<Float>(Float(d.below(13)) - 6, Float(11 + d.below(18)), Float(d.below(628)) / 100) }
        var out = [SIMD2<Float>](repeating: .zero, count: side * side)
        out.withUnsafeMutableBufferPointer { o in
            nonisolated(unsafe) let o = o.baseAddress!, p = p
            DispatchQueue.concurrentPerform(iterations: side) { y in for x in 0..<side {
                let bend = sin(Float(x) * tau * 3 + Float(y) * tau * 2) * 1.3
                let v = wave.reduce(Float(0)) { $0 + sin(Float(x) * tau * $1.x + Float(y) * tau * $1.y + $1.z + bend) } / 3.2
                o[y * side + x] = SIMD2((Float(p[y * side + x]) - 128) / 100, max(-1, min(1.4, v)))
            } }
        }
        return out
    }
    static func picture(_ box: CGRect, _ k: Paint, _ l: Land, scale: Double, isNight: Bool) -> CGImage {
        let w = Int((box.width * scale).rounded(.up)), h = Int((box.height * scale).rounded(.up)), cell: Float = 8, left = Float(box.minX), top = Float(box.maxY), cols = Int(Float(box.width) / cell) + 2, rows = Int(Float(box.height) / cell) + 2
        // The coarse net: colour, distance to the crest, light on the slope, share of mown grass, water, blades of grass
        var net = [SIMD8<Float>](repeating: .zero, count: cols * rows)
        let field = (tint(k.field.0), tint(k.field.1)), wild = (tint(k.wild.0), tint(k.wild.1)), patch = (tint(k.patches.0), tint(k.patches.1)), isSea = l == .shore, far = GroundArt.look(l).around, around = F3(Float(far.x), Float(far.y), Float(far.z))
        net.withUnsafeMutableBufferPointer { b in
            nonisolated(unsafe) let n = b.baseAddress!
            DispatchQueue.concurrentPerform(iterations: rows) { j in for i in 0..<cols {
                let x = left + Float(i) * cell, y = top - Float(j) * cell, a = x / 32, b = -y / 16, gx = (a + b) / 2, gy = (b - a) / 2, (d, out) = edge(l, gx, gy), wet = water(l, gx, gy, d)
                let t = smooth(0.28, 0.74, noise(gx * 0.13 + 220, gy * 0.13 + 220) * 0.65 + noise(gx * 0.31 + 270, gy * 0.31 + 270) * 0.35)
                let inside = max(abs(gx - 16), abs(gy - 16)) + (noise(gx * 0.9 + 11, gy * 0.9 + 11) - 0.5) * 0.5, mown = 1 - smooth(12.9, 13.5, inside)
                var c = blend(field.0, field.1, t) * (1 + (noise(gx * 0.8 + 30, gy * 0.8 + 30) - 0.5) * 0.1)
                c = blend(c * 0.95, c * 1.04, mown) * (1.05 - 0.1 * smooth(-700, 800, x - (y + 512) * 0.6))
                let one = smooth(0.5, 0.74, noise(gx * 0.4 + 530, gy * 0.4 + 530)), two = smooth(0.54, 0.78, noise(gx * 0.5 + 630, gy * 0.5 + 630))
                var o = blend(wild.0, wild.1, noise(gx * 0.24 + 170, gy * 0.24 + 170))
                // On the shore grass keeps away from the water
                let green = one * (isSea ? 0.75 * smooth(-0.9, -2.2, wet) : 0.62)
                o = blend(blend(o, patch.0, green), patch.1, two * 0.5) * (1 + (noise(gx * 1.6 + 30, gy * 1.6 + 30) - 0.5) * 0.08)
                if l == .fells {
                    // Drifts: one side in blue shadow, the other in the light
                    func heap(_ x: Float, _ y: Float) -> Float { noise(x * 0.36 + 820, y * 0.36 + 820) + noise(x * 0.85 + 850, y * 0.85 + 850) * 0.3 }
                    let tilt = heap(gx - 0.3, gy + 0.3) - heap(gx + 0.3, gy - 0.3)
                    o = blend(o, tilt < 0 ? tint(0xF0F5FA) : tint(0x6389C6), min(0.82, abs(tilt) * 2)); c *= 1 - tilt * 0.1
                }
                let outside = isSea ? smooth(-1.3, 0.5, d + (noise(gx * 0.7 + 730, gy * 0.7 + 730) - 0.5) * 2.2) : smooth(0.35, 1.3, d)
                c = blend(c, o, outside)
                if !isSea { c = blend(c, around, smooth(0.78, 1, max(abs(x) / 1500, abs(y + 510) / 910))) }
                n[j * cols + i] = SIMD8(c.x, c.y, c.z, d, out.x * -0.5 + out.y * 0.866, mown, wet, k.lawn + (k.blades + (isSea ? green * 0.1 : 0) - k.lawn) * outside - k.lawn * 0.35 * mown)
            } }
        }
        let steps = 1024, shallow = tint(k.shallow), middle = tint(k.middle), deep = tint(k.deep)
        let cross = (0..<steps).map { i -> SIMD4<Float> in let d = Float(i) / Float(steps) * 5 - 2; return SIMD4(1 + k.bank * (0.1 * bump(-0.55, 0.35, d) - 0.4 * bump(0.55, 1.5, d)), k.bare * bump(0.1, 1.15, d), bump(-1.1, 0.05, d) * 0.15 * k.bank, bump(0.1, 1.1, d) * 0.27 * k.bank) }
        // Across the edge of the water, from 2 squares before it to 8 within: its colour and how much it hides; wet ground and foam
        let sea = (0..<steps).map { i -> SIMD4<Float> in let w = Float(i) / Float(steps) * 10 - 2, c = blend(blend(shallow, middle, smooth(0, k.depth * 0.45, w)), deep, smooth(k.depth * 0.3, k.depth, w)); return SIMD4(c, smooth(-0.04, k.clear, w) * 0.45 + smooth(-0.04, 0.1, w) * 0.55) }
        let shoreline = (0..<steps).map { i -> SIMD2<Float> in let w = Float(i) / Float(steps) * 10 - 2; return SIMD2(1 - k.wet * smooth(-k.wetWide, -k.wetWide * 0.25, w), k.lines.reduce(0) { max($0, $1.z * smooth($1.y, 0, abs(w - $1.x))) }) }
        let square = (0..<256).map { i -> Float in max(-1, min(1, sin(Float(i) / 128 * .pi) * 3.2)) }
        let texture = textures(scale), points = net, soil = tint(k.soil), foam = tint(k.foam), px = 1 / Float(scale)
        let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let columns = l != .cliffs ? [] : (0..<w).map { i -> Column in
            let x = left + (Float(i) + 0.5) * px, slope = brink(x + 7) - brink(x - 7)
            return Column(brink: brink(x), deep: depth(x), face: 0.93 - max(-0.26, min(0.26, slope * 0.016)), bend: 3 + noise(x / 260 + 20, 5.5) * 2.4 + noise(x / 70 + 50, 6.5) * 0.5, fall: smooth(30, 22, abs(x - fallAt)), lip: 8 + noise(x / 5 + 300, 2.5) * 9, mist: (x - fallAt) / 78)
        }
        nonisolated(unsafe) let pixels = c.data!.assumingMemoryBound(to: UInt8.self)
        DispatchQueue.concurrentPerform(iterations: h) { j in
            let to = pixels + j * w * 4
            points.withUnsafeBufferPointer { net in texture.withUnsafeBufferPointer { texture in cross.withUnsafeBufferPointer { cross in square.withUnsafeBufferPointer { square in sea.withUnsafeBufferPointer { sea in shoreline.withUnsafeBufferPointer { shoreline in
                let y = top - (Float(j) + 0.5) * px, v = (top - y) / cell, r = Int(v), fv = v - Float(r), b = -y / 16, line = (j & 511) * 512, other = ((j * 3 / 4 + 211) & 511) * 512
                var last = -1, p = SIMD8<Float>.zero, q = p, corners = Cell()
                let near = columns.isEmpty ? [] : pillars.filter { abs((y - $0.y) / 22.6) < 4 }
                for i in 0..<w {
                    if !columns.isEmpty, y < columns[i].brink {
                        let k0 = columns[i], x = left + (Float(i) + 0.5) * px, f = k0.brink - y, grain = texture[line + (i & 511)], wave = (grain.y + texture[other + ((i * 5 / 8 + 97) & 511)].y) * 0.5
                        var c: F3
                        if f < k0.deep { c = wall(k0, x, f, &corners) } else {
                            var at = (f - k0.deep) / 42
                            if !near.isEmpty { for p in near { let a = (x - p.x) / 45, b = (y - p.y) / 22.6; if abs(a) < 4, abs(b) < 4 { at = min(at, (a * a + b * b).squareRoot() - p.z) } } }
                            let n = max(0, min(1023, Int((at + wave * 0.12 + 2) * 102.4))), t = sea[n], crest = max(0, wave - 0.35)
                            c = blend(seabed, F3(t.x, t.y, t.z) * (1 + wave * k.waves) + crest * crest * k.waves * 2.2, t.w)
                            c += (foam - c) * min(1, shoreline[n].y * (0.85 + wave * 0.5))
                        }
                        // Spray where the stream meets the sea
                        let b = (f - k0.deep - 4) / 40, mist = k0.mist * k0.mist + b * b
                        if mist < 1 { c += (F3(0.96, 0.99, 1) - c) * (1 - mist) * 0.8 }
                        if isNight { c = c * 0.44 + F3(0.034, 0.05, 0.134) }
                        c = (c * 255).clamped(lowerBound: .zero, upperBound: F3(repeating: 255))
                        to[i * 4] = UInt8(c.x); to[i * 4 + 1] = UInt8(c.y); to[i * 4 + 2] = UInt8(c.z); to[i * 4 + 3] = 255
                        continue
                    }
                    let u = (Float(i) + 0.5) * px / cell, n = Int(u)
                    if n != last { last = n; let o = r * cols + n; p = net[o] + (net[o + cols] - net[o]) * fv; q = net[o + 1] + (net[o + cols + 1] - net[o + 1]) * fv }
                    let m = p + (q - p) * (u - Float(n)), grain = texture[line + (i & 511)], blade = grain.x, mown = m[5]
                    // Far out there is only water
                    if m[6] > 2.3 {
                        let wave = (grain.y + texture[other + ((i * 5 / 8 + 97) & 511)].y) * 0.5, crest = max(0, wave - 0.35), t = sea[min(1023, Int((m[6] + wave * 0.1 + blade * 0.03 + 2) * 102.4))]
                        var c = F3(t.x, t.y, t.z) * (1 + wave * k.waves) + crest * crest * k.waves * 2.2
                        if isNight { c = c * 0.44 + F3(0.034, 0.05, 0.134) }
                        c = (c * 255).clamped(lowerBound: .zero, upperBound: F3(repeating: 255))
                        to[i * 4] = UInt8(c.x); to[i * 4 + 1] = UInt8(c.y); to[i * 4 + 2] = UInt8(c.z); to[i * 4 + 3] = 255
                        continue
                    }
                    let s = cross[max(0, min(1023, Int((m[3] + blade * 0.13 + 2) * 204.8)))]
                    var c = F3(m[0], m[1], m[2])
                    // Two nets of waves of different width, so that none is seen to repeat
                    let wave = m[6] > -2 ? (grain.y + texture[other + ((i * 5 / 8 + 97) & 511)].y) * 0.5 : grain.y * 0.5
                    var light = 1 + blade * m[7] + wave * k.ripples * max(0, min(1, m[3] + 1))
                    if mown > 0 { let a = (left + (Float(i) + 0.5) * px) / 32; light += 0.027 * mown * square[Int((a + b) * 64) & 255] * square[Int((b - a) * 64) & 255] }
                    c = (c + (soil - c) * s.y) * (light * s.x + (s.w - s.z) * m[4])
                    if m[6] > -1.9 {
                        let at = max(0, min(1023, Int((m[6] + wave * 0.1 + blade * 0.03 + 2) * 102.4))), e = shoreline[at], t = sea[at]
                        c *= e.x
                        let crest = max(0, wave - 0.35)
                        c += (F3(t.x, t.y, t.z) * (1 + wave * k.waves) + crest * crest * k.waves * 2.2 - c) * t.w
                        c += (foam - c) * min(1, e.y * (0.85 + wave * 0.5))
                    }
                    if isNight { c = c * 0.44 + F3(0.034, 0.05, 0.134) }
                    c = (c * 255).clamped(lowerBound: .zero, upperBound: F3(repeating: 255))
                    to[i * 4] = UInt8(c.x); to[i * 4 + 1] = UInt8(c.y); to[i * 4 + 2] = UInt8(c.z); to[i * 4 + 3] = 255
                }
            } } } } } }
        }
        return c.makeImage()!
    }
    /// Cracks in the frozen ponds: from one place a few crooked lines outwards, each with a branch.
    static func cracks() -> [([CGPoint], Double)] {
        var d = Dice(977), out: [([CGPoint], Double)] = []
        func f(_ a: Double, _ b: Double) -> Double { a + (b - a) * Double(d.below(1000)) / 1000 }
        func run(_ x: Double, _ y: Double, _ turn: Double, _ long: Double, _ wide: Double) {
            var x = x, y = y, turn = turn, line = [Iso.point(x, y)]
            for k in 0..<5 { turn += f(-0.5, 0.5); x += cos(turn) * long / 5; y += sin(turn) * long / 5; line.append(Iso.point(x, y)); if k == 2, wide > 1.5 { run(x, y, turn + (d.below(2) == 0 ? 0.9 : -0.9), long * 0.4, wide * 0.6) } }
            out.append((line, wide))
        }
        for p in frozen { let x = Double(p.x) + f(-0.4, 0.4), y = Double(p.y) + f(-0.4, 0.4), first = f(0, 6.2), n = p.z > 2 ? 5 : 3; for k in 0..<n { run(x, y, first + Double(k) * 6.28 / Double(n) + f(-0.3, 0.3), Double(p.z) * f(0.5, 0.78), 2.2) } }
        return out
    }
    /// Where stones lie along the bank, the furthest first: two or three close together, then a gap.
    static func stones(_ l: Land) -> [(at: CGPoint, kind: Int, size: Double)] {
        let isCalm = l == .cliffs || l == .fells
        var d = Dice(l == .shore ? 131 : l == .moor ? 177 : l == .cliffs ? 211 : 263), out: [(at: CGPoint, kind: Int, size: Double)] = [], turn = 0.0
        while turn < 2 * .pi {
            var near = 8.0, away = 30.0
            for _ in 0..<14 { let m = (near + away) / 2; if edge(l, Float(16 + cos(turn) * m), Float(16 + sin(turn) * m)).0 < 0.3 { near = m } else { away = m } }
            out.append((at: Iso.point(16 + cos(turn) * near, 16 + sin(turn) * near), kind: d.below(4), size: isCalm ? 0.85 + Double(d.below(40)) / 100 : d.below(4) == 0 ? 1.15 : 0.55 + Double(d.below(35)) / 100))
            turn += isCalm ? 0.13 + Double(d.below(26)) / 100 : d.below(5) < 3 ? 0.06 : 0.2 + Double(d.below(14)) / 100
        }
        return out.sorted { $0.at.y > $1.at.y }
    }
}
