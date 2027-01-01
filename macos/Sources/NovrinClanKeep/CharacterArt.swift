import CoreGraphics
import KeepCore

/// Painted characters with layered cloth, faces and readable silhouettes.
enum CharacterArt {
    static func owl(_ g: Pen, _ pose: TroopArt.Pose, _ clan: RGB) {
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
        let dark = rgb(0x493A35), feather = rgb(0xA88462), cream = rgb(0xE8D5AE)
        g.oval(p(2, -4), 16, 4.5, rgb(0x26313D), 0.25, lit: true)
        let down = pose == .step
        let tip = down ? 5.0 : 37.0
        g.fill([p(0, 20), p(-15, 27), p(-33, tip), p(-26, tip - 8),
                p(-13, 13), p(1, 12)], dark)
        for i in 0..<5 {
            let x = -30.0 + Double(i) * 4.1, y = tip - Double(i) * (tip > 20 ? 3.2 : -1.2)
            g.fill([p(x, y), p(x + 3, y - 5), p(-7 + Double(i) * 1.5, 17),
                    p(-10, 22)], feather * (0.83 + Double(i) * 0.06))
            g.line([p(x + 1, y - 1), p(-9, 20)], cream, 0.8, 0.65)
        }
        g.oval(p(0, 19), 13, 10, dark)
        g.oval(p(1, 20), 12, 9, feather)
        g.oval(p(5, 16), 7, 6, cream)
        for x in [-4.0, 0, 4] {
            g.line([p(x - 1, 17), p(x, 15), p(x + 1, 17)], feather, 0.9)
        }
        g.oval(p(12, 26), 8.2, 8, dark)
        g.fill([p(5, 29), p(5, 36), p(11, 32)], feather)
        g.fill([p(14, 32), p(20, 35), p(19, 28)], feather)
        g.oval(p(12, 26), 7.4, 6.8, cream)
        for x in [10.0, 16] {
            g.oval(p(x, 27), 3, 3.3, rgb(0xE4A93C))
            g.oval(p(x + 0.5, 27), 1.4, 2.1, dark)
            g.oval(p(x - 0.4, 28.1), 0.7, 0.7, rgb(0xFFF1C9))
        }
        g.fill([p(12, 23), p(15, 23), p(14, 20)], rgb(0xBF863E))
        // Saddle cloth and rider.
        g.fill([p(-10, 24), p(3, 25), p(5, 19), p(-9, 17)], clan)
        g.line([p(-9, 18), p(3, 20)], rgb(0xE8B85E), 1.3)
        g.fill([p(-7, 24), p(-1, 24), p(1, 30), p(-6, 31)], clan * 0.85)
        g.oval(p(-3, 34), 4.5, 4.8, dark)
        g.oval(p(-2, 34), 3.7, 4, rgb(0xE7B38A))
        g.fill([p(-8, 34), p(-7, 39), p(-2, 41), p(2, 37), p(-4, 37)], feather)
    }

    static func draw(_ g: Pen, _ troop: Troop, _ pose: TroopArt.Pose, _ clan: RGB) {
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
        let ink = rgb(0x26313D), leather = rgb(0x674537), gold = rgb(0xE8B85E)
        let skin = rgb(0xD99B72), light = rgb(0xF8C99D)
        let cloth: RGB = switch troop {
        case .spear: rgb(0x3E827D)
        case .slinger: rgb(0x788D49)
        case .magpie: rgb(0x394562)
        case .bull: rgb(0x98573C)
        case .herb: rgb(0xE1D5AE)
        default: rgb(0x565898)
        }
        func polygon(_ points: [CGPoint], _ color: RGB) {
            g.fill(points, color)
        }
        func paint(_ points: [CGPoint], _ color: RGB) {
            let path = CGMutablePath()
            path.addLines(between: points); path.closeSubpath()
            g.c.saveGState()
            g.c.addPath(path); g.c.clip()
            if let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                colors: [g.color(color * 1.25), g.color(color), g.color(color * 0.61)] as CFArray,
                locations: [0, 0.48, 1]) {
                let box = path.boundingBox
                g.c.drawLinearGradient(gradient, start: p(box.minX, box.maxY),
                    end: p(box.maxX, box.minY), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            g.c.restoreGState()
            g.line(points + [points[0]], ink, 0.8, 0.8)
        }
        let big = troop == .bull, robe = troop == .herb || troop == .storm
        let w = big ? 1.45 : 1.0, top = big ? 34.0 : 23.0
        let stride = pose == .step ? 5.0 : pose == .strike ? 3.0 : 1.6
        g.oval(p(2, -1.5), 11 * w, 4.2 * w, ink, 0.26, lit: true)
        g.oval(p(1, -0.8), 7 * w, 2.4 * w, ink, 0.24, lit: true)
        for (side, x) in [(-1.0, -2.5), (1.0, 2.5)] {
            let foot = x + side * stride
            g.line([p(x * w, 12 * w), p(foot * 0.8, 5 * w), p(foot, 2)], ink, 4.5 * w)
            g.line([p(x * w, 12 * w), p(foot * 0.8, 5 * w)], cloth * 0.7, 3.1 * w)
            paint([p(foot - 2.2 * w, 1), p(foot + 4 * w, 1), p(foot + 3 * w, 3.8 * w),
                   p(foot - 1.8 * w, 5 * w)], leather)
            g.line([p(foot - 2 * w, 1), p(foot + 4 * w, 1)], gold * 0.7, 1)
        }
        if troop == .magpie { sack(g, pose) }
        // Wind lifts the cape behind the body.
        paint([p(-4 * w, top), p(4 * w, top - 1), p(5 * w, 10),
               p(-2 * w, 8), p(-12 * w, 7 + stride / 2), p(-8 * w, top - 3)], cloth * 0.73)
        g.line([p(-10 * w, 9 + stride / 2), p(-5 * w, 10), p(-3 * w, top - 3)], gold, 1.2, 0.8)
        paint([p(-5 * w, 10), p(5 * w, 10), p(5.7 * w, top - 3),
               p(2 * w, top + 1), p(-4.5 * w, top)], cloth)
        if robe {
            paint([p(-5.5, 16), p(5.5, 16), p(8, 5), p(0, 4), p(-8, 6)], cloth)
            g.line([p(-6.5, 7), p(0, 6), p(6.5, 7)], gold, 1.4)
            g.line([p(-2, 15), p(-3, 7)], cloth * 0.7, 1.2)
        }
        g.line([p(-5 * w, 13), p(5 * w, 13)], leather, 2.8 * w)
        polygon([p(0, 14.8), p(2.1, 13), p(0, 11.4), p(-2, 13)], gold)
        // Sleeves, hands and shoulder folds.
        let arm = pose == .strike ? 5.0 : pose == .step ? 2.0 : 0
        g.line([p(4.4 * w, top - 3), p(7 * w + arm, top - 8)], cloth * 0.7, 5 * w)
        g.line([p(7 * w + arm, top - 8), p(8 * w + arm, top - 12)], skin, 3.3 * w)
        g.oval(p(8 * w + arm, top - 12), 2.1 * w, 2.4 * w, light)
        g.line([p(-4 * w, top - 3), p(-6 * w, top - 10)], cloth * 0.9, 5 * w)
        g.oval(p(-6 * w, top - 11), 2.1 * w, 2.4 * w, skin)
        g.line([p(-4 * w, top - 1), p(0, top - 4), p(4 * w, top - 1)], gold, 1.6)
        polygon([p(0, top - 3), p(2, top - 5), p(0, top - 7), p(-2, top - 5)], clan)
        // Face, hair, cheek light and the rim of the hood or cap.
        let hy = top + (big ? 7 : 6), r = big ? 7.0 : 5.8
        g.oval(p(0, hy), r + 1, r + 1, ink)
        g.oval(p(1, hy), r, r, skin)
        g.oval(p(2, hy + 1.3), r * 0.7, r * 0.74, light)
        g.oval(p(4, hy + 1), 1.05, 1.25, ink)
        g.line([p(2.5, hy - 2.7), p(5, hy - 2)], leather, 0.9)
        let cap = troop == .herb ? rgb(0x5A8849) : troop == .storm ? cloth : leather
        if troop == .magpie || troop == .storm || troop == .herb {
            paint([p(-r - 2, hy - 4), p(-r - 2, hy + 2), p(-r, hy + r + 3),
                   p(1, hy + r + 4), p(r + 1, hy + 3), p(1, hy + r - 1), p(-3, hy - 3)], cap)
        } else {
            paint([p(-r - 1, hy + 1), p(-r, hy + r), p(-1, hy + r + 2),
                   p(r, hy + r - 1), p(r + 2, hy + 1), p(0, hy + 2)], cap)
            g.line([p(-r, hy + 1), p(0, hy + 2), p(r + 2, hy + 1)], gold, 1.5)
        }
        gear(g, troop, pose, clan, skin: skin)
    }

    private static let wood = rgb(0x8A5E38), steel = rgb(0xDDE3E8), line = rgb(0x3A2C26), bone = rgb(0xF2EAD6)
    private static func sack(_ g: Pen, _ pose: TroopArt.Pose) {
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
        let y = pose == .strike ? 20.0 : 16.0
        g.oval(p(-12, y), 9, 10, line); g.oval(p(-12, y), 8, 9, rgb(0xC09A60)); g.oval(p(-14, y + 2), 4, 5, rgb(0xD9B77C))
        g.line([p(-9, y + 9), p(-3, 23)], wood, 2.6)
    }
    /// What each one carries and wears. Troops are told apart by it, and a blow is seen by it.
    private static func gear(_ g: Pen, _ troop: Troop, _ pose: TroopArt.Pose, _ clan: RGB, skin: RGB) {
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
        let hits = pose == .strike
        switch troop {
        case .spear:
            if hits { g.line([p(-5, 12), p(19, 17)], line, 3.8); g.line([p(-5, 12), p(19, 17)], wood, 2.4); g.fill([p(17, 21), p(26, 18.5), p(18, 13)], steel) } else {
                g.line([p(10, 1), p(12, 39)], line, 3.8); g.line([p(10, 1), p(12, 39)], wood, 2.4); g.fill([p(8.4, 38), p(12.4, 49.5), p(15.6, 37.6)], steel)
            }
            g.oval(p(-6, 14), 8.6, 9.4, line); g.oval(p(-6, 14), 7.6, 8.4, rgb(0xE8DCC0)); g.oval(p(-6, 14), 4.4, 5, clan); g.oval(p(-6, 14), 1.8, 2, steel)
        case .slinger:
            let hand = hits ? p(14, 17) : p(10, 29), stone = hits ? p(22, 13) : p(12, 43)
            g.line([p(5, 20), hand], skin, 3.4); g.oval(hand, 2.2, 2.2, skin)
            g.line([hand, hits ? p(19, 20) : p(3, 39), stone], line, 1.6)
            g.oval(stone, 3.8, 3.6, line); g.oval(stone, 2.9, 2.7, rgb(0xC9C3B6))
        case .magpie:
            // A white breast, a dark mask and a beak
            g.fill([p(1, 12), p(5.4, 13), p(5, 21), p(1, 22)], rgb(0xF4F4F0))
            g.fill([p(-3, 27.5), p(-3, 32), p(6.4, 32), p(6.8, 28.5)], rgb(0x232A38)); g.oval(p(4, 30.2), 1.3, 1.3, bone)
            g.fill([p(5.6, 30), p(15.5, 26.5), p(5.6, 25.5)], rgb(0xE9A030))
        case .bull:
            for s in [-1.0, 1] {
                for (color, width) in [(line, 5.6), (bone, 3.8)] {
                    let c = CGMutablePath(); c.move(to: p(s * 6, 46)); c.addQuadCurve(to: p(s * 13.5, 54.5), control: p(s * 15, 45))
                    g.c.addPath(c); g.c.setLineCap(.round); g.c.setStrokeColor(g.color(color)); g.c.setLineWidth(width); g.c.strokePath()
                }
            }
            let fist = hits ? p(23.5, 22) : p(16.5, 15)
            if hits { g.line([p(8, 29), fist], skin, 7) }
            g.oval(fist, 6.2, 6.2, line); g.oval(fist, 5.2, 5.2, skin)
        case .herb:
            let up = hits ? 3.0 : 0
            g.line([p(10, 0), p(12, 35 + up)], line, 3.8); g.line([p(10, 0), p(12, 35 + up)], wood, 2.4)
            if hits { g.oval(p(12, 40), 12, 11, rgb(0xC8FF9A), 0.45, lit: true) }
            for (x, y) in [(12.0, 42.0), (7.5, 38), (16.5, 38), (9, 33), (15, 33)] { g.oval(p(x, y + up), 4.2, 3.8, rgb(0x4E9437)); g.oval(p(x - 0.6, y + up + 0.8), 2.9, 2.5, rgb(0x86CF5C)) }
        case .storm:
            let r = hits ? 3.5 : 0
            g.line([p(10, 1), p(12 + r, 37)], line, 3.8); g.line([p(10, 1), p(12 + r, 37)], wood, 2.4)
            for (x, y, s) in [(8.0, 41.0, 5.0), (15, 42, 5.5), (11.5, 45, 5.5)] { g.oval(p(x + r, y), s, s * 0.8, rgb(0xD5DCEE)) }
            g.line(hits ? [p(19, 38), p(16, 31), p(21, 31), p(17, 20)] : [p(13, 38), p(11, 34), p(15, 34), p(12.5, 28)], rgb(0xFFF08A), hits ? 3 : 1.8, lit: true)
        default: break
        }
    }
}
