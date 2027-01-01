import CoreGraphics
import KeepCore

/// The little people of the clans. Told apart by their shape: what they carry, how they stand, how large they are.
enum TroopArt {
    enum Pose: Int, CaseIterable { case stand, step, strike }
    static func box(_ troop: Troop) -> CGRect { let t = standIn(troop); return t == .owl ? CGRect(x: -34, y: -10, width: 68, height: 62) : t == .bull ? CGRect(x: -28, y: -8, width: 58, height: 66) : t == .ram ? CGRect(x: -32, y: -12, width: 66, height: 54) : CGRect(x: -22, y: -7, width: 48, height: 58) }
    /// The modern troops have no drawings of their own yet.
    private static func standIn(_ t: Troop) -> Troop { switch t { case .gunner: .slinger; case .robot: .bull; case .drone: .owl; case .tank: .ram; default: t } }
    /// Steps between two blows of the rendered troops, as in the rules.
    static func beat(_ t: Troop) -> Int { t.beat }
    /// The moment of a blow, `since` steps after the last one: the hit right away, and the wind-up (0, 1) before the next, which comes first for those who strike fast. Nil: no blow.
    static func strikeFrame(since n: Int, beat: Int) -> Int? {
        if n >= beat - 4, n < beat { return n < beat - 2 ? 0 : 1 }
        let after = max(1, min(6, beat - 4))
        return n >= 0 && n < after ? 2 + n * 3 / after : nil
    }
    /// `frame`: of 8 steps or of the 5 moments of a blow. `isAway`: seen from behind. Only rendered troops know these two.
    static func picture(_ t: Troop, _ pose: Pose, frame: Int = 0, isAway: Bool = false, isFoe: Bool, scale: Double, isNight: Bool) -> Picture {
        let moment = pose == .stand ? "stand" : "\(pose == .step ? "walk" : "strike")\(frame)"
        if let n = Art.troop(t, moment, isAway: isAway, isFoe: isFoe), let p = Art.picture(n, scale: scale, isNight: isNight) { return p }
        let t = standIn(t)
        return Picture.draw(box(t), scale: scale, isNight: isNight) { g in
            let clan = isFoe ? BuildingArt.foe : BuildingArt.clan
            switch t {
            case .owl: CharacterArt.owl(g, pose, clan)
            case .ram: draw(g, t, pose, clan)
            default: CharacterArt.draw(g, t, pose, clan)
            }
        }
    }

    /// Looks to the right; the other way round it is mirrored.
    static func draw(_ g: Pen, _ t: Troop, _ pose: Pose, _ k: RGB) {
        let skin = rgb(0xF0C29A), dark = rgb(0x3A2C26), wood = rgb(0x8A5E38), steel = rgb(0xDDE3E8)
        func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
        func shade(_ r: Double) { g.oval(at(2, -1), r, r * 0.42, rgb(0x0A1420), 0.28, lit: true) }
        func legs(_ x: Double = 0, _ up: Double = 9, _ w: Double = 3.6, _ c: RGB = rgb(0x5A4636)) {
            let s = pose == .step ? 4.0 : 1.4
            g.line([at(x - 2.4, up), at(x - 2.4 - s, 0)], c, w); g.line([at(x + 2.4, up), at(x + 2.4 + s, pose == .step ? 1.5 : 0)], c, w)
        }
        func head(_ x: Double, _ y: Double, _ r: Double = 5.4) { g.oval(at(x, y), r, r, skin); g.oval(at(x + r * 0.5, y + 0.4), 0.9, 1.1, dark) }
        func body(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ c: RGB) { g.fill([at(x - w * 0.62, y), at(x + w * 0.62, y), at(x + w * 0.45, y + h), at(x - w * 0.45, y + h)], c); g.fill([at(x + w * 0.1, y), at(x + w * 0.62, y), at(x + w * 0.45, y + h), at(x + w * 0.1, y + h)], c * 0.82) }

        switch t {
        case .gunner, .robot, .drone, .tank: break
        case .spear:
            shade(10); legs(); body(0, 8, 13, 14, k); head(1, 27)
            g.fill([at(-6, 27), at(-4, 34), at(3, 35.5), at(7.5, 29), at(-1, 30)], rgb(0x8A8F96)); g.line([at(-6, 28), at(7.5, 29)], rgb(0x6A7078), 1.6)
            let r = pose == .strike ? 9.0 : 0
            if pose == .strike { g.line([at(-8 + r, 15), at(24, 19)], wood, 2.4); g.fill([at(22, 22.5), at(29, 20), at(23, 16)], steel) } else { g.line([at(9, 2), at(11.5, 40)], wood, 2.4); g.fill([at(8.7, 39), at(12, 49), at(14.6, 38.6)], steel) }
            // The round shield
            g.oval(at(-4, 15), 7.6, 8.4, rgb(0x6A4A2C)); g.oval(at(-4, 15), 6, 6.8, rgb(0xE8DCC0)); g.oval(at(-4, 15), 2.2, 2.4, k)
        case .slinger:
            shade(8); legs(0, 8, 3, rgb(0x6A7A4A)); body(0, 7, 11, 13, rgb(0x9A7A4C)); g.line([at(-5, 19), at(6, 9)], k, 2.6); head(1, 25, 5)
            g.fill([at(-6.4, 21), at(-5, 31), at(2, 33), at(5.6, 29), at(0.5, 27.5), at(-2, 21)], k)
            if pose == .strike { g.line([at(4, 18), at(12, 24)], skin, 3); g.line([at(12, 24), at(22, 21)], dark, 1.3); g.oval(at(22, 21), 2.6, 2.4, rgb(0xAFA99C)) } else { g.line([at(4, 18), at(9, 27)], skin, 3); g.line([at(9, 27), at(3, 40), at(10, 41)], dark, 1.3); g.oval(at(10.5, 41), 2.8, 2.6, rgb(0xAFA99C)) }
        case .magpie:
            // Black and white cloak, a sack, always in a hurry
            shade(9); let s = pose == .stand ? 2.0 : 6.5
            g.line([at(-1, 9), at(-1 - s, 1)], rgb(0x2E3440), 3); g.line([at(2, 9), at(3 + s, 2)], rgb(0x2E3440), 3)
            g.oval(at(-9, 16), 7, 8, rgb(0xC09A60)); g.line([at(-7, 23), at(-3, 21)], wood, 2)
            g.fill([at(-6, 7), at(7, 9), at(6, 21), at(-1, 22)], rgb(0x232A38)); g.fill([at(1, 8), at(7, 9), at(6, 21), at(2, 21)], rgb(0xF4F4F0))
            head(5, 26, 4.8); g.fill([at(-1, 24), at(0, 32), at(6, 32.5), at(10, 28), at(4, 28)], rgb(0x232A38)); g.fill([at(9, 27.5), at(15.5, 25.5), at(9, 24.5)], rgb(0xE9A030)); g.line([at(2, 32), at(-3, 38)], k, 2.6)
        case .ram:
            // Two carry a tree trunk with an iron head
            shade(20); legs(-11, 8); legs(9, 8); body(-11, 7, 11, 13, rgb(0x7A5A40)); body(9, 7, 11, 13, k)
            head(-10, 25, 5); head(10, 25, 5); g.oval(at(-10.6, 28), 5, 3.4, k); g.oval(at(9.4, 28), 5, 3.4, rgb(0x7A5A40))
            let x = pose == .strike ? 5.0 : 0
            g.line([at(-24 + x, 13), at(20 + x, 17)], wood * 0.75, 9); g.line([at(-24 + x, 14.6), at(20 + x, 18.6)], wood * 1.15, 3); g.oval(at(-24.5 + x, 13), 3, 4.6, rgb(0xD9B27C))
            g.line([at(18 + x, 17), at(26 + x, 17.8)], rgb(0x5A626A), 10.5); g.line([at(-6 + x, 9.8), at(-6 + x, 19.6)], k, 2.4)
        case .bull:
            // Large, in a hide with horns
            shade(17); legs(0, 11, 7, rgb(0x4A3A30)); body(0, 9, 26, 24, rgb(0x8A5A3C)); g.fill([at(-15, 22), at(-11, 36), at(12, 36), at(16, 22), at(8, 27), at(0, 23), at(-8, 27)], rgb(0x5C3C2A))
            g.line([at(-9, 12), at(12, 12)], k, 4); head(3, 39, 7); g.fill([at(-5, 38), at(-4, 47), at(5, 49), at(11, 43), at(3, 43)], rgb(0x5C3C2A))
            for s in [-1.0, 1] { let c = CGMutablePath(); c.move(to: at(3 + s * 6, 45)); c.addQuadCurve(to: at(3 + s * 14, 55), control: at(3 + s * 15, 45)); g.c.addPath(c); g.c.setStrokeColor(g.color(rgb(0xF2EAD6))); g.c.setLineWidth(3.6); g.c.strokePath() }
            if pose == .strike { g.line([at(12, 26), at(23, 19)], rgb(0xE0A880), 7); g.oval(at(24, 18), 5.4, 5.4, skin) } else { g.line([at(13, 28), at(17, 15)], rgb(0xE0A880), 7); g.oval(at(17.4, 13.5), 5, 5, skin); g.line([at(-13, 28), at(-17, 16)], rgb(0xC89068), 7) }
        case .herb:
            shade(10); body(0, 1, 15, 21, rgb(0xEDE6D2)); g.fill([at(-3, 1), at(3, 1), at(2, 21), at(-2, 21)], k); head(1, 27, 5.2)
            g.fill([at(-7, 21), at(-6, 32), at(0, 35), at(6, 32), at(3, 30), at(-2, 30), at(-3.4, 22)], rgb(0x5D9A3C))
            g.oval(at(-9, 10), 6, 5, rgb(0xB98A4E)); for (x, y) in [(-12.0, 14.0), (-8, 16), (-5.5, 14)] { g.oval(at(x, y), 2.8, 2.8, rgb(0x74B84E)) }
            g.line([at(11, 0), at(12, 34)], wood, 2.4); let up = pose == .strike ? 3.0 : 0
            for (x, y) in [(12.0, 42.0), (7.5, 38), (16.5, 38), (9, 33), (15, 33)] { g.oval(at(x, y + up), 4, 3.6, rgb(0x6FBF4A)) }; if pose == .strike { g.oval(at(12, 41), 11, 11, rgb(0xC8FF9A), 0.4, lit: true) }
        case .owl:
            // A great owl with a rider; it hovers over its shadow
            g.oval(at(2, -4), 15, 5, rgb(0x0A1420), 0.25, lit: true)
            let down = pose == .step, y = 16.0, wing = rgb(0xA98A66)
            g.fill(down ? [at(-4, y + 9), at(-30, y - 6), at(-22, y - 9), at(-12, y - 8), at(-2, y - 2)] : [at(-4, y + 6), at(-31, y + 22), at(-26, y + 9), at(-14, y), at(-2, y - 3)], wing * 0.85)
            g.oval(at(0, y + 3), 13, 11, rgb(0xC9AE88)); g.oval(at(4, y - 1), 7, 6, rgb(0xEFE2C8)); g.oval(at(11, y + 9), 8, 7.4, rgb(0xD8C09C))
            g.oval(at(10, y + 10), 3, 3, rgb(0xFFE07A), lit: true); g.oval(at(16, y + 10), 2.5, 3, rgb(0xFFE07A), lit: true); g.oval(at(10.6, y + 10), 1.3, 1.5, dark); g.oval(at(16.3, y + 10), 1.2, 1.5, dark); g.fill([at(12, y + 7.5), at(15, y + 7.5), at(13.6, y + 3.6)], rgb(0xE9A030))
            g.fill([at(5, y + 14), at(4, y + 20), at(9, y + 16)], wing); g.fill([at(14, y + 16), at(18, y + 20), at(17, y + 14)], wing)
            body(-3, y + 11, 9, 11, k); head(-2, y + 26, 4.6); g.fill([at(-7, y + 26), at(-5, y + 32), at(1, y + 32), at(2.6, y + 28), at(-3, y + 28)], rgb(0x6A4A34))
            g.fill(down ? [at(2, y + 8), at(-14, y - 14), at(-4, y - 12), at(6, y - 6), at(9, y + 2)] : [at(0, y + 4), at(-10, y + 27), at(2, y + 21), at(9, y + 11), at(9, y + 1)], wing)
            if pose == .strike { g.line([at(3, y - 6), at(8, y - 14)], rgb(0xE9A030), 3); g.line([at(8, y - 5), at(14, y - 13)], rgb(0xE9A030), 3) }
        case .storm:
            // A tall cloak and a staff with a cloud on it
            shade(10); g.fill([at(-10, 0), at(9, 0), at(5, 26), at(-4, 26)], rgb(0x3E4C86)); g.fill([at(1, 0), at(9, 0), at(5, 26), at(2, 26)], rgb(0x2E3A6A)); g.line([at(-8, 6), at(8, 6)], k, 3)
            head(1, 30, 5); g.fill([at(-6, 26), at(-7, 34), at(-1, 40), at(6, 35), at(2, 33), at(-2, 27)], rgb(0x3E4C86))
            let r = pose == .strike ? 6.0 : 0
            g.line([at(9 + r / 2, 3), at(13 + r, 37)], wood, 2.4); for (x, y, s) in [(9.0, 41.0, 5.0), (16, 42, 5.5), (12.5, 45, 5.5)] { g.oval(at(x + r, y), s, s * 0.78, rgb(0xD5DCEE)) }
            if pose == .strike { g.line([at(17 + r, 38), at(13.5 + r, 32), at(18 + r, 32), at(14 + r, 24)], rgb(0xFFF08A), 2.2, lit: true) } else { g.line([at(14 + r, 38), at(12 + r, 34), at(15.5 + r, 34), at(13 + r, 29)], rgb(0xFFF08A), 1.6, 0.9, lit: true) }
        }
        embroidery(g, t, k)
    }

    /// Cloth seams and insignia stay readable in silhouette at the field's scale.
    private static func embroidery(_ g: Pen, _ t: Troop, _ k: RGB) {
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
        let gold = rgb(0xE8BC65), shade = rgb(0x332C31), linen = rgb(0xF2E4C7)
        func stitch(_ x: Double, _ y: Double, _ color: RGB) {
            g.fill([p(x, y + 2.3), p(x + 2, y), p(x, y - 2.3), p(x - 2, y)], color)
        }
        switch t {
        case .gunner, .robot, .drone, .tank: break
        case .spear:
            g.line([p(-4, 22), p(0, 19), p(4, 22)], linen, 1.5)
            g.line([p(0, 32.5), p(2, 35)], gold, 1.5)
            for x in [-8.0, -4, 0] { g.oval(p(x, 20), 0.9, 0.9, gold) }
            stitch(0, 19, k)
        case .slinger:
            g.line([p(-5, 30), p(0, 32), p(4, 30)], linen, 1.2)
            g.line([p(-4, 19), p(-1, 16), p(4, 18)], gold, 1.5)
            g.line([p(-5, 9), p(4, 9)], shade, 1.4)
            stitch(0, 19, gold)
        case .magpie:
            g.line([p(-13, 19), p(-9, 21), p(-5, 19)], linen, 1.5)
            g.line([p(-10, 15), p(-8, 11)], shade, 1.2)
            g.line([p(-2, 30), p(2, 32), p(6, 31)], linen, 1.2)
            stitch(1, 19, gold)
        case .ram:
            for x in [-11.0, 9] {
                g.line([p(x - 3, 30), p(x, 32), p(x + 4, 29)], gold, 1.4)
                g.line([p(x - 3, 20), p(x, 18), p(x + 3, 20)], linen, 1.5)
            }
        case .bull:
            g.line([p(-11, 33), p(-6, 29), p(0, 27), p(8, 30)], gold, 2)
            for x in [-8.0, -3, 2, 7] { g.oval(p(x, 14), 1.1, 1.1, gold) }
            g.line([p(-11, 35), p(-9, 30)], linen, 1.5)
            stitch(2, 27, gold)
        case .herb:
            g.line([p(-6, 21), p(0, 18), p(5, 21)], gold, 1.5)
            g.line([p(-5, 4), p(-3, 15)], shade, 1, 0.55)
            g.line([p(-5, 3), p(5, 3)], gold, 1.4)
            stitch(0, 18, linen)
        case .owl:
            g.line([p(-7, 41), p(-3, 44), p(1, 42)], gold, 1.3)
            for i in 0..<3 {
                let x = -20.0 + Double(i) * 4
                g.line([p(x, 30), p(x + 3, 27), p(x + 6, 28)], linen, 1.1, 0.7)
            }
            g.line([p(-5, 36), p(0, 33)], gold, 1.6)
        case .storm:
            g.line([p(-5, 35), p(-1, 38), p(3, 36)], gold, 1.4)
            g.line([p(-6, 24), p(-3, 21), p(1, 19), p(5, 23)], gold, 1.7)
            g.line([p(-8, 3), p(7, 3)], gold, 1.5)
            for x in [-5.0, 0, 5] { stitch(x, 8, gold) }
            stitch(0, 19, linen)
        }
    }

    static func picture(_ h: Help, scale: Double, isNight: Bool) -> Picture { Art.picture("help.\(h)", scale: scale, isNight: isNight) ?? Picture.draw(CGRect(x: -20, y: -4, width: 40, height: 42), scale: scale, isNight: isNight) { draw($0, h) } }
    /// The three helps, for buttons.
    static func draw(_ g: Pen, _ h: Help) {
        switch h {
        case .balm:
            g.fill([CGPoint(x: -11, y: 4), CGPoint(x: 11, y: 4), CGPoint(x: 9, y: 26), CGPoint(x: -9, y: 26)], rgb(0xDDEBD2)); g.fill([CGPoint(x: -10.4, y: 5), CGPoint(x: 10.4, y: 5), CGPoint(x: 9.4, y: 19), CGPoint(x: -9.4, y: 19)], rgb(0x6FBF4A)); g.fill([CGPoint(x: -10, y: 26), CGPoint(x: 10, y: 26), CGPoint(x: 10, y: 31), CGPoint(x: -10, y: 31)], rgb(0xB98A4E)); g.line([CGPoint(x: 0, y: 8), CGPoint(x: 0, y: 17)], RGB(1, 1, 1), 3); g.line([CGPoint(x: -4.5, y: 12.5), CGPoint(x: 4.5, y: 12.5)], RGB(1, 1, 1), 3)
        case .ward:
            let s = [CGPoint(x: 0, y: 0), CGPoint(x: 13, y: 10), CGPoint(x: 13, y: 29), CGPoint(x: 0, y: 34), CGPoint(x: -13, y: 29), CGPoint(x: -13, y: 10)]
            g.fill(s, rgb(0xE9BC48)); g.fill(s.map { CGPoint(x: $0.x * 0.78, y: 17.5 + ($0.y - 17.5) * 0.78) }, rgb(0x3C7FD0)); g.line([CGPoint(x: -6, y: 18), CGPoint(x: -1, y: 12), CGPoint(x: 7, y: 23)], RGB(1, 1, 1), 3)
        case .roots:
            for (x, b) in [(-11.0, -5.0), (0, 3), (11, 6)] { let c = CGMutablePath(); c.move(to: CGPoint(x: 0, y: 2)); c.addQuadCurve(to: CGPoint(x: x, y: 32), control: CGPoint(x: x * 1.4 + b, y: 12)); g.c.addPath(c); g.c.setStrokeColor(g.color(rgb(0x7A5230))); g.c.setLineWidth(5); g.c.strokePath(); g.oval(CGPoint(x: x, y: 32), 3.4, 3.4, rgb(0x74B84E)) }
            g.line([CGPoint(x: -14, y: 9), CGPoint(x: -6, y: 9)], rgb(0xA3A096), 7); g.line([CGPoint(x: 6, y: 9), CGPoint(x: 14, y: 9)], rgb(0xA3A096), 7)
        }
    }
}
