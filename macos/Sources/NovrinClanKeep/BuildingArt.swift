import CoreGraphics
import KeepCore

/// The village's buildings. Each has a shape of its own, so it is known without its colour; every second level brings better walls and roofs.
enum BuildingArt {
    /// Timber, field stone, light stone with copper, white stone with gold.
    private static let walls = [rgb(0xB08050), rgb(0xA3A096), rgb(0xCDBF9F), rgb(0xE4E0D6)]
    private static let plinths = [rgb(0x8E8578), rgb(0x85857E), rgb(0x9C917C), rgb(0xB5B0A4)]
    private static let roofs = [rgb(0x7DAA4C), rgb(0x5E9A58), rgb(0x3F9483), rgb(0x4A74B0)]
    private static let trims = [rgb(0x7A5230), rgb(0x6B4A32), rgb(0xC07840), rgb(0xE9BC48)]
    static let timber = rgb(0x8A5E38), honey = rgb(0xF0A830), clan = rgb(0x1FA59A), foe = rgb(0xC8443C)
    static func tier(_ level: Int) -> Int { min(3, max(0, (level - 1) / 2)) }

    static func box(_ kind: Kind) -> CGRect {
        let n = Double(kind.size), up: Double = switch kind { case .keep: 150; case .nest, .kite, .sunglass: 84; case .wall: 34; default: 70 }
        return CGRect(x: -n * 32 - 8, y: -n * 32 - 10, width: n * 64 + 28, height: n * 32 + 10 + up)
    }
    static func picture(_ kind: Kind, level: Int, isFoe: Bool = false, land: Land = .vale, scale: Double, isNight: Bool) -> Picture {
        if let n = Art.building(kind, level: level, isFoe: isFoe), let p = Art.picture(n, land: land, scale: scale, isNight: isNight) { return p }
        return Picture.draw(box(kind), scale: scale, isNight: isNight) { draw($0, kind, level, isFoe ? foe : clan, land) }
    }

    static func draw(_ g: Pen, _ kind: Kind, _ level: Int, _ banner: RGB, _ land: Land = .vale) {
        // The ground a building brings along belongs to its land
        let field = GroundArt.look(land).field
        let t = tier(level), wall = walls[t], plinth = plinths[t], roof = roofs[t], trim = trims[t]
        switch kind {
        // No drawings of their own yet
        case .works: draw(g, .smithy, level, banner, land)
        case .gunpost: draw(g, .nest, level, banner, land)
        case .rockets: draw(g, .thrower, level, banner, land)
        case .shock: draw(g, .sunglass, level, banner, land)
        case .keep: keep(g, level, t, wall, plinth, roof, trim, banner)
        case .quarry:
            g.plate(0.08, 0.08, 1.84, 1.84, rgb(0xB9A98C)); g.plate(0.3, 0.3, 1.3, 1.3, rgb(0x8F8370)); g.plate(0.5, 0.5, 0.95, 0.95, rgb(0x6E6557))
            // Steps down on the far sides, blocks in front, a crane
            g.box(0.25, 0.2, 0, 1.4, 0.24, 0.34, rgb(0xC2B79F)); g.box(0.2, 0.42, 0, 0.24, 1.1, 0.28, rgb(0xB5AA92))
            g.box(1.2, 0.55, 0, 0.42, 0.42, 0.34, rgb(0xD2CBBB)); if t > 0 { g.box(1.26, 0.6, 0.34, 0.34, 0.34, 0.28, rgb(0xDCD6C8)) }
            if t > 1 { g.box(0.62, 1.32, 0, 0.44, 0.36, 0.3, rgb(0xD2CBBB)) }
            g.post(0.62, 0.72, 0, 1.75, 4, trim); g.beam((0.62, 0.72, 1.7), (1.4, 1.1, 1.5), 3.4, trim); g.beam((0.62, 0.72, 1.1), (1.0, 0.9, 1.6), 2, trim)
            g.line([g.p(1.38, 1.09, 1.5), g.p(1.38, 1.09, 0.72)], rgb(0x3A3028), 1.2)
            g.box(1.22, 0.95, 0.44, 0.3, 0.28, 0.28, rgb(0xDAD4C6))
        case .hive:
            g.shadow(0.2, 0.2, 1.5, 1.5, 0.2); g.plate(0.08, 0.08, 1.84, 1.84, rgb(0x83B256)); g.box(0.2, 0.2, 0, 1.6, 1.6, 0.16, trim)
            func skep(_ x: Double, _ y: Double, _ r: Double, _ h: Double) {
                g.dome(x, y, 0.16, r, h, honey)
                let m = g.p(x, y, 0.16), w = Iso.round(r)
                for n in 1...3 { let f = Double(n) / 4.2, s = (1 - f * f * 0.9).squareRoot(); g.c.saveGState(); g.c.clip(to: CGRect(x: m.x - w, y: m.y + f * h * 32 - w / 2 * s, width: 2 * w, height: w / 2 * s)); g.ring(CGPoint(x: m.x, y: m.y + f * h * 32), w * s * 0.98, w / 2 * s, rgb(0x9A5B12), 1.6, 0.75); g.c.restoreGState() }
                g.halo(CGPoint(x: m.x, y: m.y - w * 0.26), 13); g.oval(CGPoint(x: m.x, y: m.y - w * 0.26), 3.6, 3, g.isNight ? rgb(0xFFD27A) : rgb(0x4A2A08), lit: g.isNight)
            }
            skep(0.62, 0.62, 0.36, 0.98); if t > 0 { skep(1.38, 0.62, 0.3, 0.8) }; skep(0.62, 1.38, 0.3, 0.8); skep(1.34, 1.34, 0.34, t > 1 ? 1.05 : 0.86)
        case .stoneyard:
            g.shadow(0.1, 0.1, 2.8, 2.8, 0.2); g.plate(0.08, 0.08, 2.84, 2.84, rgb(0xBFB296))
            g.box(0.1, 0.1, 0, 2.8, 0.14, 0.42, trim); g.box(0.1, 0.24, 0, 0.14, 2.66, 0.42, trim)
            let stone = [rgb(0xBDB6A6), rgb(0xCBC5B7), rgb(0xD8D2C4), rgb(0xE8E4DA)][t]
            func pile(_ x: Double, _ y: Double, _ n: Int) { for i in 0..<n { let s = Double(i) * 0.09; g.box(x + s, y + s, Double(i) * 0.34, 0.86 - 2 * s, 0.86 - 2 * s, 0.34, stone * (i % 2 == 0 ? 1 : 0.94)); g.line([g.p(x + s + (0.86 - 2 * s) / 2, y + 0.86 - s, Double(i) * 0.34), g.p(x + s + (0.86 - 2 * s) / 2, y + 0.86 - s, Double(i + 1) * 0.34)], rgb(0x4A443A), 0.8, 0.4) } }
            pile(0.42, 0.42, 2 + min(2, t)); pile(1.6, 0.42, 1 + min(2, t)); pile(0.42, 1.6, 1 + min(2, t)); pile(1.6, 1.6, 1 + t / 2)
            g.box(2.76, 0.24, 0, 0.14, 0.5, 0.42, trim); g.box(0.24, 2.76, 0, 0.5, 0.14, 0.42, trim)
        case .cellar:
            // A turf mound with a round door
            g.shadow(0.2, 0.2, 2.6, 2.6, 0.3); g.plate(0.08, 0.08, 2.84, 2.84, land == .vale ? rgb(0x86AC5A) : field * 0.9)
            g.dome(1.4, 1.4, 0, 1.12, 1.55, roof)
            for (x, y, z) in [(0.9, 1.0, 1.1), (1.5, 0.9, 1.25), (1.2, 1.6, 1.05), (0.7, 1.6, 0.8)] { let m = g.p(x, y, z); g.line([m, CGPoint(x: m.x - 2, y: m.y + 5)], roof * 1.35, 1.4); g.line([m, CGPoint(x: m.x + 2, y: m.y + 5)], roof * 1.35, 1.4) }
            let d = g.p(1.75, 2.35, 0.42); g.oval(d, 17, 18, plinth); g.oval(d, 13, 14, trim * 0.9); g.line([CGPoint(x: d.x, y: d.y - 14), CGPoint(x: d.x, y: d.y + 14)], trim * 0.55, 1.2); g.oval(CGPoint(x: d.x + 5, y: d.y), 1.8, 1.8, honey)
            func barrel(_ x: Double, _ y: Double) { g.drum(x, y, 0, 0.23, 0.5, rgb(0xA66A34), top: honey); let m = g.p(x, y, 0.24), r = Iso.round(0.23); g.line([CGPoint(x: m.x - r, y: m.y - 2), CGPoint(x: m.x, y: m.y - r / 2 - 1), CGPoint(x: m.x + r, y: m.y - 2)], rgb(0x4A3526), 1.8) }
            barrel(2.5, 1.5); if t > 0 { barrel(2.5, 2.05) }; if t > 1 { barrel(0.6, 2.6) }; if t > 2 { barrel(2.55, 0.85) }
            let l = g.p(1.75, 2.35, 1.08); g.halo(l, 26); g.oval(l, 2.6, 3.2, honey, lit: true)
        case .green:
            g.plate(0.06, 0.06, 2.88, 2.88, land == .vale ? rgb(0x8FC05A) : field * 0.95); g.plate(0.5, 0.5, 2, 2, rgb(0xC4AC7E), 0.55)
            for (x, y) in [(0.2, 0.2), (1.5, 0.14), (0.14, 1.5)] { g.box(x, y, 0, 0.22, 0.22, 0.2, plinth) }
            func tent(_ x: Double, _ y: Double, _ k: RGB) { g.shadow(x, y, 0.95, 0.85, 0.12); g.gable(x, y, 0.02, 0.95, 0.85, 0.72, k, end: k * 0.7, over: 0.02, isCloth: true); let a = g.p(x + 0.95, y + 0.3, 0.02), b = g.p(x + 0.95, y + 0.55, 0.02), c = g.p(x + 0.95, y + 0.425, 0.5); g.fill([a, b, c], rgb(0x3A2A20)) }
            tent(0.3, 0.45, banner); if t > 0 { tent(1.75, 0.35, rgb(0xE8DCC0)) }; if t > 1 { tent(0.35, 1.95, rgb(0xE8DCC0)) }
            // The fire everybody sits round
            let m = g.p(1.55, 1.6)
            for a in stride(from: 0.0, to: 6.2, by: 0.79) { g.oval(CGPoint(x: m.x + 14 * cos(a), y: m.y + 7 * sin(a)), 3, 2.4, plinth) }
            g.halo(CGPoint(x: m.x, y: m.y + 8), 58, rgb(0xFF9A3C), 0.6)
            g.fill([CGPoint(x: m.x - 7, y: m.y), CGPoint(x: m.x - 5, y: m.y + 10), CGPoint(x: m.x - 1, y: m.y + 7), CGPoint(x: m.x + 2, y: m.y + 19), CGPoint(x: m.x + 7, y: m.y + 6), CGPoint(x: m.x + 7, y: m.y)], rgb(0xF2762E), lit: true)
            g.fill([CGPoint(x: m.x - 3, y: m.y), CGPoint(x: m.x, y: m.y + 10), CGPoint(x: m.x + 4, y: m.y)], rgb(0xFFD75E), lit: true)
            g.beam((2.2, 1.1, 0.1), (2.2, 1.9, 0.1), 6, timber); g.beam((1.1, 2.3, 0.1), (1.9, 2.3, 0.1), 6, timber)
            g.flag(2.7, 0.3, 0, 1.6, banner)
        case .drill:
            g.shadow(0.1, 0.1, 2.8, 2.8, 0.15); g.plate(0.08, 0.08, 2.84, 2.84, rgb(0xDCC48E)); g.plate(0.35, 0.35, 2.3, 2.3, rgb(0xE8D3A2))
            for (a, b) in [((0.1, 0.1), (2.9, 0.1)), ((0.1, 0.1), (0.1, 2.9))] { for z in [0.25, 0.48] { g.beam((a.0, a.1, z), (b.0, b.1, z), 2.6, trim) }; for n in 0...4 { let f = Double(n) / 4; g.post(a.0 + (b.0 - a.0) * f, a.1 + (b.1 - a.1) * f, 0, 0.6, 3.4, trim) } }
            // Straw men, a rack of spears, a round target
            func straw(_ x: Double, _ y: Double) { g.post(x, y, 0, 0.55, 3, timber); let m = g.p(x, y, 0.8); g.line([CGPoint(x: m.x - 12, y: m.y + 3), CGPoint(x: m.x + 12, y: m.y + 3)], timber, 3); g.oval(m, 7, 10, rgb(0xE6BE5A)); g.line([CGPoint(x: m.x - 7, y: m.y - 1), CGPoint(x: m.x + 7, y: m.y - 1)], rgb(0x9A6B20), 1.6); g.oval(CGPoint(x: m.x, y: m.y + 14), 5, 5, rgb(0xEDCB70)) }
            straw(0.95, 0.9); straw(1.9, 0.8); if t > 0 { straw(0.8, 1.9) }
            g.post(2.35, 2.2, 0, 0.7, 3, timber); g.post(2.35, 1.5, 0, 0.7, 3, timber); g.beam((2.35, 1.5, 0.6), (2.35, 2.2, 0.6), 3, timber)
            for n in 0..<3 { let y = 1.62 + Double(n) * 0.23; g.line([g.p(2.5, y, 0), g.p(2.3, y, 1.25)], rgb(0x9A7448), 1.8); let q = g.p(2.3, y, 1.25); g.fill([CGPoint(x: q.x - 2.4, y: q.y), CGPoint(x: q.x, y: q.y + 7), CGPoint(x: q.x + 2.4, y: q.y)], rgb(0xD9DEE2)) }
            let m = g.p(1.5, 2.3, 0.62); g.line([CGPoint(x: m.x - 5, y: m.y - 18), m, CGPoint(x: m.x + 6, y: m.y - 18)], timber, 2.6)
            for (r, k) in [(12.0, rgb(0xF4EDDC)), (8.6, banner), (5.0, rgb(0xF4EDDC)), (2.2, banner)] { g.oval(m, r, r, k) }
            if t > 1 { g.flag(0.2, 0.2, 0, 1.7, banner) }
        case .smithy:
            g.shadow(0.3, 0.3, 2.3, 2.3, 0.5); g.plate(0.08, 0.08, 2.84, 2.84, rgb(0xA79C88))
            g.box(0.3, 0.3, 0, 1.7, 1.9, 0.95, wall); if t > 0 { g.courses(0.3, 0.3, 0, 1.7, 1.9, 0.95, 3) }
            // The forge opens to the right
            let f = [g.p(2.0, 0.75, 0), g.p(2.0, 1.65, 0), g.p(2.0, 1.65, 0.62), g.p(2.0, 1.2, 0.76), g.p(2.0, 0.75, 0.62)]
            g.fill(f, rgb(0x2A1A14)); g.halo(g.p(2.1, 1.2, 0.3), 48, rgb(0xFF7A2C), 0.75); g.fill([g.p(2.0, 0.9, 0.02), g.p(2.0, 1.5, 0.02), g.p(2.0, 1.4, 0.32), g.p(2.0, 1.0, 0.36)], rgb(0xFF7A2C), lit: true); g.fill([g.p(2.0, 1.05, 0.02), g.p(2.0, 1.35, 0.02), g.p(2.0, 1.2, 0.22)], rgb(0xFFD25E), lit: true)
            g.gable(0.3, 0.3, 0.95, 1.7, 1.9, 0.8, roof, end: wall)
            g.box(0.55, 0.55, 1.1, 0.42, 0.42, 1.0, plinth); g.courses(0.55, 0.55, 1.1, 0.42, 0.42, 1.0, 4)
            g.pane(leftX: 0.75, y: 2.2, z: 0.32, w: 0.34, h: 0.34)
            // Anvil on a block
            g.drum(2.5, 1.9, 0, 0.17, 0.28, timber); let a = g.p(2.5, 1.9, 0.34); g.fill([CGPoint(x: a.x - 11, y: a.y + 5), CGPoint(x: a.x + 9, y: a.y + 5), CGPoint(x: a.x + 5, y: a.y - 1), CGPoint(x: a.x + 6, y: a.y - 6), CGPoint(x: a.x - 5, y: a.y - 6), CGPoint(x: a.x - 4, y: a.y - 1)], rgb(0x4E565E))
            if t > 1 { g.box(2.35, 0.5, 0, 0.4, 0.5, 0.3, rgb(0x3A3A40)) }
        case .hut:
            g.shadow(0.4, 0.4, 2, 2, 0.5); g.plate(0.08, 0.08, 2.84, 2.84, rgb(0x86B058))
            g.drum(1.3, 1.3, 0, 0.86, 0.72, wall); g.cone(1.3, 1.3, 0.62, 1.12, 1.55, t < 2 ? rgb(0xD0A656) : roof)
            for r in [0.4, 0.75] { let m = g.p(1.3, 1.3, 0.62 + 1.55 * r), w = Iso.round(1.12 * (1 - r)); g.c.saveGState(); g.c.clip(to: CGRect(x: m.x - w, y: m.y - w, width: 2 * w, height: w)); g.ring(m, w, w / 2, rgb(0x6E4E1C), 1.2, 0.4); g.c.restoreGState() }
            let d = g.p(1.9, 1.9, 0.02); g.fill([CGPoint(x: d.x - 8, y: d.y), CGPoint(x: d.x + 8, y: d.y), CGPoint(x: d.x + 8, y: d.y + 17), CGPoint(x: d.x, y: d.y + 22), CGPoint(x: d.x - 8, y: d.y + 17)], rgb(0x4A3020))
            let l = g.p(1.05, 2.05, 0.5); g.halo(l, 18); g.oval(l, 4, 5, g.isNight ? rgb(0xFFC65C) : rgb(0x31404C), lit: true)
            // Herbs drying on a line, a bed of plants
            g.post(2.72, 0.5, 0, 0.9, 2.6, timber); g.post(2.72, 1.7, 0, 0.9, 2.6, timber); g.beam((2.72, 0.5, 0.86), (2.72, 1.7, 0.86), 1.4, timber)
            for n in 0..<4 { let q = g.p(2.72, 0.68 + Double(n) * 0.27, 0.84); g.fill([CGPoint(x: q.x - 1, y: q.y), CGPoint(x: q.x + 1, y: q.y), CGPoint(x: q.x + 4, y: q.y - 11), CGPoint(x: q.x - 4, y: q.y - 11)], n % 2 == 0 ? rgb(0x5D9A3C) : rgb(0x9B7BC8)) }
            g.plate(0.4, 2.35, 1.5, 0.45, rgb(0x6E4E32)); for n in 0..<5 { let q = g.p(0.55 + Double(n) * 0.29, 2.56, 0); g.oval(CGPoint(x: q.x, y: q.y + 4), 4, 5, n % 2 == 0 ? rgb(0x4F9A4A) : rgb(0x74B84E)); if t > 0 { g.oval(CGPoint(x: q.x, y: q.y + 8), 1.8, 1.8, n % 2 == 0 ? rgb(0xF2E25C) : rgb(0xD98BD6)) } }
        case .nest:
            // A tower on four legs with a basket and a pointed roof
            g.shadow(0.3, 0.3, 1.3, 1.3, 0.55); g.plate(0.12, 0.12, 1.76, 1.76, rgb(0x9FAF76)); g.box(0.25, 0.25, 0, 1.5, 1.5, 0.2, plinth)
            if t < 2 {
                for (x, y) in [(0.45, 0.45), (1.55, 0.45), (0.45, 1.55), (1.55, 1.55)] { g.beam((x, y, 0.2), (1 + (x - 1) * 0.72, 1 + (y - 1) * 0.72, 1.35), 5, t == 0 ? timber : trim) }
                g.beam((0.45, 1.55, 0.3), (1.4, 1.42, 1.2), 2.4, timber); g.beam((1.55, 1.55, 0.3), (1.42, 0.6, 1.2), 2.4, timber)
            } else { g.box(0.5, 0.5, 0.2, 1, 1, 1.15, wall); g.courses(0.5, 0.5, 0.2, 1, 1, 1.15, 4); g.pane(leftX: 0.86, y: 1.5, z: 0.7, w: 0.26, h: 0.36) }
            g.drum(1, 1, 1.35, 0.62, 0.36, t < 2 ? rgb(0xA87A48) : wall, top: rgb(0x5A4028))
            let m = g.p(1, 1, 1.7); g.halo(CGPoint(x: m.x, y: m.y + 5), 26); if g.isNight { g.oval(CGPoint(x: m.x, y: m.y + 4), 12, 5, rgb(0xFFC65C), 0.8, lit: true) }
            for (x, y) in [(0.62, 0.62), (1.38, 0.62), (0.62, 1.38), (1.38, 1.38)] { g.post(x, y, 1.65, 0.5, 2.4, trim) }
            g.cone(1, 1, 2.12, 0.74, 0.86, roof)
            let a = g.p(1.35, 1.5, 1.86); g.line([CGPoint(x: a.x - 7, y: a.y + 5), CGPoint(x: a.x + 11, y: a.y - 5)], rgb(0x4A3320), 1.8); g.fill([CGPoint(x: a.x + 15, y: a.y - 7), CGPoint(x: a.x + 8, y: a.y - 6.5), CGPoint(x: a.x + 11, y: a.y - 1.5)], rgb(0xE2E6EA))
        case .thrower:
            g.shadow(0.2, 0.2, 1.6, 1.6, 0.25); g.plate(0.1, 0.1, 1.8, 1.8, rgb(0xA79C88)); g.drum(1, 1, 0, 0.82, 0.36, plinth)
            // The frame, the arm with its spoon and a stone in it
            g.beam((0.55, 0.65, 0.36), (1.0, 0.75, 1.3), 5, trim); g.beam((1.45, 0.65, 0.36), (1.0, 0.75, 1.3), 5, trim)
            g.beam((0.55, 1.35, 0.36), (1.0, 1.2, 1.3), 5, trim); g.beam((1.45, 1.35, 0.36), (1.0, 1.2, 1.3), 5, trim); g.beam((1.0, 0.65, 1.28), (1.0, 1.32, 1.28), 5, rgb(0x5A4028))
            g.beam((1.65, 1.45, 0.62), (0.35, 0.5, 2.0), 6, t < 2 ? timber : trim)
            g.box(1.4, 1.25, 0.36, 0.45, 0.42, 0.42, rgb(0x6E655A))
            let s = g.p(0.33, 0.48, 2.06); g.oval(s, 10, 7, rgb(0x6A4A2C)); g.oval(CGPoint(x: s.x, y: s.y + 6), 8.5, 8, rgb(0xB9B4A8)); g.oval(CGPoint(x: s.x - 2.5, y: s.y + 8.5), 3.4, 2.8, rgb(0xDCD8CE))
            for (x, y) in [(0.5, 1.75), (0.75, 1.82)] { let q = g.p(x, y, 0.12); g.oval(q, 6, 5.4, rgb(0xAFA99C)); g.oval(CGPoint(x: q.x - 1.6, y: q.y + 1.6), 2.2, 1.8, rgb(0xD5D0C4)) }
        case .bramble:
            g.plate(0.1, 0.1, 1.8, 1.8, rgb(0x6F8A46))
            let k = [rgb(0x5C8C3A), rgb(0x4A7F4A), rgb(0x3E7A66), rgb(0x5A5F9E)][t], m = g.p(1, 1)
            g.oval(CGPoint(x: m.x + 5, y: m.y - 3), 56, 28, rgb(0x0A1420), 0.16)
            func thorns(_ from: Double, _ to: Double, _ r: Double, _ up: Double) {
                for i in 0..<14 {
                    let a = from + (to - from) * Double(i) / 13, x = m.x + r * cos(a), y = m.y + r / 2 * sin(a), lean = cos(a) * 9, tall = up * (i % 2 == 0 ? 1 : 0.74)
                    g.fill([CGPoint(x: x - 5, y: y - 2), CGPoint(x: x + 5, y: y - 2), CGPoint(x: x + lean, y: y + tall)], k * (0.8 + 0.4 * (0.5 - cos(a) * 0.5)))
                }
            }
            thorns(0.15, .pi - 0.15, 42, 27)
            g.oval(CGPoint(x: m.x, y: m.y + 9), 20, 17, k * 0.9); g.oval(CGPoint(x: m.x - 5, y: m.y + 14), 11, 9, k * 1.2)
            for (x, y) in [(-9.0, 13.0), (4, 19), (9, 8), (-2, 6)] { g.oval(CGPoint(x: m.x + x, y: m.y + y), 2.8, 2.8, t == 3 ? rgb(0xFFD75E) : rgb(0xE0486E)) }
            thorns(.pi + 0.1, 2 * .pi - 0.1, 46, 24)
            g.c.setStrokeColor(g.color(k * 0.6)); g.c.setLineWidth(3); g.c.addArc(center: .zero, radius: 1, startAngle: .pi, endAngle: 2 * .pi, clockwise: false)
            g.c.beginPath(); for i in 0...20 { let a = Double.pi + Double.pi * Double(i) / 20, q = CGPoint(x: m.x + 46 * cos(a), y: m.y + 23 * sin(a) + 5 + 2 * sin(a * 9)); if i == 0 { g.c.move(to: q) } else { g.c.addLine(to: q) } }; g.c.strokePath()
        case .sunglass:
            g.shadow(0.35, 0.35, 1.2, 1.2, 0.45); g.plate(0.1, 0.1, 1.8, 1.8, rgb(0xC9BC9C)); g.drum(1, 1, 0, 0.72, 0.24, plinth); g.drum(1, 1, 0.24, 0.42, 0.7, wall)
            g.drum(1, 1, 0.94, 0.5, 0.12, trim)
            // The lens in its ring, tilted to the light
            let m = g.p(1, 1, 1.86)
            g.beam((0.7, 1.3, 1.05), (0.72, 1.28, 1.9), 4, trim); g.beam((1.3, 0.7, 1.05), (1.28, 0.72, 1.9), 4, trim)
            g.halo(m, 46, rgb(0xFFD75E), 0.6)
            g.oval(m, 23, 25, rgb(0x8A5E1C)); g.oval(m, 20.5, 22.5, rgb(0xE9BC48)); g.oval(m, 16.5, 18.5, rgb(0xFFE58A), lit: true); g.oval(CGPoint(x: m.x - 4, y: m.y + 6), 8, 8, rgb(0xFFF8DC), lit: true)
            for n in 0..<8 { let a = Double(n) * .pi / 4 + 0.2; g.line([CGPoint(x: m.x + 24 * cos(a), y: m.y + 26 * sin(a)), CGPoint(x: m.x + 30 * cos(a), y: m.y + 32 * sin(a))], rgb(0xE9BC48), 3) }
        case .kite:
            g.shadow(0.3, 0.3, 1.3, 1.3, 0.4); g.plate(0.1, 0.1, 1.8, 1.8, rgb(0xA9B0B4)); g.box(0.3, 0.3, 0, 1.4, 1.4, 0.34, plinth); g.box(0.55, 0.55, 0.34, 0.9, 0.9, 0.3, wall)
            g.post(1, 1, 0.6, 0.65, 7, trim)
            // A great bow with its bolt pointing up, and a kite above that shows the wind
            let m = g.p(1, 1, 1.35), path = CGMutablePath()
            path.move(to: CGPoint(x: m.x - 34, y: m.y - 4)); path.addQuadCurve(to: CGPoint(x: m.x + 30, y: m.y + 17), control: CGPoint(x: m.x - 9, y: m.y + 30))
            g.c.addPath(path); g.c.setStrokeColor(g.color(timber)); g.c.setLineWidth(5); g.c.strokePath(); g.line([CGPoint(x: m.x - 34, y: m.y - 4), CGPoint(x: m.x + 7, y: m.y - 12), CGPoint(x: m.x + 30, y: m.y + 17)], rgb(0xE8E0CC), 1.2)
            g.line([CGPoint(x: m.x + 9, y: m.y - 16), CGPoint(x: m.x - 15, y: m.y + 32)], rgb(0x5A4028), 3.4); g.fill([CGPoint(x: m.x - 20, y: m.y + 42), CGPoint(x: m.x - 20, y: m.y + 29), CGPoint(x: m.x - 9, y: m.y + 34)], rgb(0xE6EAEE))
            let q = CGPoint(x: m.x + 27, y: m.y + 40)
            g.line([m, q], rgb(0xF2EBD8), 0.9, 0.8); g.fill([CGPoint(x: q.x, y: q.y + 13), CGPoint(x: q.x + 9, y: q.y + 1), CGPoint(x: q.x, y: q.y - 14), CGPoint(x: q.x - 9, y: q.y + 1)], banner); g.fill([CGPoint(x: q.x, y: q.y + 13), CGPoint(x: q.x, y: q.y - 14), CGPoint(x: q.x - 9, y: q.y + 1)], rgb(0xF4EDDC)); g.line([CGPoint(x: q.x, y: q.y - 14), CGPoint(x: q.x + 4, y: q.y - 20), CGPoint(x: q.x, y: q.y - 25)], banner, 1.8)
        case .wall: wallPiece(g, level, [true, true, true, true])
        }
    }

    private static func keep(_ g: Pen, _ level: Int, _ t: Int, _ wall: RGB, _ plinth: RGB, _ roof: RGB, _ trim: RGB, _ banner: RGB) {
        g.shadow(0.3, 0.3, 3.3, 3.3, 0.9); g.plate(0.06, 0.06, 3.88, 3.88, rgb(0xB9AE94)); g.plate(0.25, 0.25, 3.5, 3.5, rgb(0xC8BDA2))
        g.box(0.4, 0.4, 0, 3.2, 3.2, 0.42, plinth); g.courses(0.4, 0.4, 0, 3.2, 3.2, 0.42, 2)
        func tower(_ x: Double, _ y: Double) { g.box(x, y, 0.1, 0.72, 0.72, 1.62, wall * 0.97); g.courses(x, y, 0.1, 0.72, 0.72, 1.62, 6); g.pane(leftX: x + 0.25, y: y + 0.72, z: 1.0, w: 0.2, h: 0.34); g.hip(x - 0.12, y - 0.12, 1.72, 0.96, 0.96, 0.85, roof) }
        if level >= 5 { tower(0.3, 0.3) }
        if level >= 3 { tower(2.98, 0.3); tower(0.3, 2.98) }
        g.box(0.75, 0.75, 0.42, 2.5, 2.5, 1.15, wall); if t > 0 { g.courses(0.75, 0.75, 0.42, 2.5, 2.5, 1.15, 4) } else { for n in 0...4 { let x = 0.75 + Double(n) * 0.625; g.line([g.p(x, 3.25, 0.42), g.p(x, 3.25, 1.57)], trim, 3); g.line([g.p(3.25, x, 0.42), g.p(3.25, x, 1.57)], trim * 0.75, 3) } }
        // The door with steps on the left side, windows
        g.box(1.55, 3.25, 0, 0.9, 0.42, 0.22, plinth * 1.05); g.pane(leftX: 1.68, y: 3.25, z: 0.42, w: 0.64, h: 0.78, isDoor: true)
        let a = g.p(1.68, 3.25, 1.2), b = g.p(2.32, 3.25, 1.2); g.fill([a, b, CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2 + 9)], rgb(0x4A3020))
        for x in [1.0, 2.72] { g.pane(leftX: x, y: 3.25, z: 0.82, w: 0.3, h: 0.42) }
        for y in [1.05, 1.85, 2.65] { g.pane(rightX: 3.25, y: y, z: 0.82, w: 0.3, h: 0.42) }
        g.hip(0.5, 0.5, 1.57, 3, 3, 0.95, roof, ridge: 0)
        // The upper storey, higher with every other level
        let z = 2.02, h = 0.5 + Double(t) * 0.14
        g.box(1.35, 1.35, z, 1.3, 1.3, h, wall * 1.03); g.pane(leftX: 1.86, y: 2.65, z: z + 0.16, w: 0.3, h: 0.3); g.pane(rightX: 2.65, y: 1.86, z: z + 0.16, w: 0.3, h: 0.3)
        g.hip(1.14, 1.14, z + h, 1.72, 1.72, 1.0, roof)
        let top = z + h + 1.0
        g.oval(g.p(2, 2, top), 3.4, 3.4, trim); g.flag(2, 2, top, 0.72, banner, size: 1.5)
        if level >= 7 { for (x, y) in [(3.62, 0.9), (0.9, 3.62)] { g.flag(x, y, 0, 1.9, banner, size: 1.3) } }
        if level >= 3 { g.box(3.08, 3.08, 0, 0.42, 0.42, 0.62, plinth); let l = g.p(3.29, 3.29, 0.8); g.halo(l, 30); g.oval(l, 4, 5, honey, lit: true) }
        // Carved corner pillars, a stone arch and woven pennants.
        for (x, y) in [(0.76, 3.25), (3.25, 0.76), (3.25, 3.25)] {
            g.box(x - 0.06, y - 0.06, 0.42, 0.14, 0.14, 1.12, plinth)
            g.box(x - 0.1, y - 0.1, 1.43, 0.22, 0.22, 0.13, trim)
        }
        let arch = [g.p(1.6, 3.27, 0.43), g.p(1.6, 3.27, 1.08),
                    g.p(1.79, 3.27, 1.32), g.p(2.21, 3.27, 1.32),
                    g.p(2.4, 3.27, 1.08), g.p(2.4, 3.27, 0.43)]
        g.line(arch, plinth * 0.7, 5)
        g.line(arch, plinth * 1.2, 2.4)
        for y in [1.12, 2.22] {
            let q = [g.p(3.27, y, 1.48), g.p(3.27, y + 0.38, 1.48),
                     g.p(3.27, y + 0.38, 0.68), g.p(3.27, y + 0.19, 0.49),
                     g.p(3.27, y, 0.68)]
            g.fill(q, banner * 0.85)
            g.line([g.p(3.28, y, 1.4), g.p(3.28, y + 0.38, 1.4)], honey, 1.8)
            let m = g.p(3.29, y + 0.19, 0.99)
            g.fill([CGPoint(x: m.x, y: m.y + 4), CGPoint(x: m.x + 3, y: m.y),
                    CGPoint(x: m.x, y: m.y - 4), CGPoint(x: m.x - 3, y: m.y)], honey)
        }
        for x in [1.05, 2.72] {
            let l = g.p(x, 3.34, 0.68)
            g.halo(l, 22)
            g.oval(l, 3.2, 4.2, rgb(0x4D4032))
            g.oval(l, 1.9, 2.7, rgb(0xFFD37A), lit: true)
        }
    }

    /// Joined to its neighbours at -x, +x, -y, +y.
    static func wallPiece(_ g: Pen, _ level: Int, _ joined: [Bool]) {
        let t = tier(level), h = 0.46 + Double(t) * 0.08 + (level % 2 == 0 ? 0.05 : 0)
        if t == 0 {
            // A fence of stakes
            let k = rgb(0x9A6C40)
            func stakes(_ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double, _ n: Int) { g.beam((x0, y0, 0.3), (x1, y1, 0.3), 3, k * 0.85); for i in 0...n { let f = Double(i) / Double(n), x = x0 + (x1 - x0) * f, y = y0 + (y1 - y0) * f; g.line([g.p(x, y, 0), g.p(x, y, h)], k * (i % 2 == 0 ? 0.92 : 1.05), 5.4); let q = g.p(x, y, h); g.fill([CGPoint(x: q.x - 2.7, y: q.y), CGPoint(x: q.x + 2.7, y: q.y), CGPoint(x: q.x, y: q.y + 5)], k * 1.2) } }
            if joined[0] { stakes(0, 0.5, 0.5, 0.5, 2) }
            if joined[2] { stakes(0.5, 0, 0.5, 0.5, 2) }
            g.box(0.36, 0.36, 0, 0.28, 0.28, h + 0.14, level == 2 ? rgb(0x8C8678) : k * 1.05)
            if joined[1] { stakes(0.72, 0.5, 1, 0.5, 1) }
            if joined[3] { stakes(0.5, 0.72, 0.5, 1, 1) }
            return
        }
        let k = [walls[1], rgb(0xC9BCA0), rgb(0xDEDAD2)][t - 1], cap = [plinths[1], rgb(0xB77848), rgb(0xE9BC48)][t - 1], a = 0.24, w = 0.52
        func part(_ x: Double, _ y: Double, _ pw: Double, _ d: Double, _ h: Double) { g.box(x, y, 0, pw, d, h, k); g.box(x, y, h, pw, d, 0.07, cap) }
        if joined[0] { part(0, a, a, w, h) }
        if joined[2] { part(a, 0, w, a, h) }
        part(a - 0.04, a - 0.04, w + 0.08, w + 0.08, h + 0.12)
        g.line([g.p(a, a + w + 0.04, h / 2), g.p(a + w + 0.04, a + w + 0.04, h / 2), g.p(a + w + 0.04, a, h / 2)], rgb(0x2A2622), 0.8, 0.3)
        if joined[1] { part(a + w + 0.04, a, a - 0.04, w, h) }
        if joined[3] { part(a, a + w + 0.04, w, a - 0.04, h) }
    }
    static func wall(_ level: Int, _ mask: Int, scale: Double, isNight: Bool) -> Picture { Art.wall(level, mask).flatMap { Art.picture($0, scale: scale, isNight: isNight) } ?? Picture.draw(box(.wall), scale: scale, isNight: isNight) { wallPiece($0, level, (0..<4).map { mask >> $0 & 1 == 1 }) } }

    /// What is left until everybody rebuilds it.
    static func rubble(_ size: Int, scale: Double, isNight: Bool) -> Picture {
        if let p = Art.picture("rubble\(size)", scale: scale, isNight: isNight) { return p }
        let n = Double(size)
        return Picture.draw(CGRect(x: -n * 32 - 4, y: -n * 32 - 4, width: n * 64 + 8, height: n * 32 + 24), scale: scale, isNight: isNight) { g in
            g.plate(0.15, 0.15, n - 0.3, n - 0.3, rgb(0x5E5346), 0.6)
            var d = Dice(UInt64(size))
            for _ in 0..<size * size * 3 {
                let x = 0.2 + Double(d.below(1000)) / 1000 * (n - 0.6), y = 0.2 + Double(d.below(1000)) / 1000 * (n - 0.6), s = 0.12 + Double(d.below(100)) / 500
                g.box(x, y, 0, s, s, s * 0.7, [rgb(0x9A9286), rgb(0x7A7064), rgb(0x8A6240)][d.below(3)])
            }
        }
    }
    /// Boards and poles round a building that is being raised.
    static func scaffold(_ size: Int, scale: Double, isNight: Bool) -> Picture {
        let n = Double(size), h = 1.3
        return Picture.draw(CGRect(x: -n * 32 - 6, y: -n * 32 - 6, width: n * 64 + 12, height: n * 32 + 62), scale: scale, isNight: isNight) { g in
            let k = rgb(0xD0A060)
            for i in 0...size { let f = Double(i); g.post(f * 0.96 + 0.02 * n, n * 0.97, 0, h, 3, k); g.post(n * 0.97, f * 0.96 + 0.02 * n, 0, h, 3, k) }
            for z in [0.55, 1.15] { g.beam((0, n, z), (n, n, z), 4, k * 1.05); g.beam((n, 0, z), (n, n, z), 4, k * 0.8) }
            g.beam((0, n, 0), (1, n, 0.55), 2, k); g.beam((n, n - 1, 0.55), (n, n, 1.15), 2, k * 0.8)
        }
    }
}
