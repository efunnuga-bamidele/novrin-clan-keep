import CoreGraphics
import KeepCore

/// The village's buildings. Their pictures are rendered, every second level with better walls and roofs. From level 9 the finest of them is dressed (`Dress`).
enum BuildingArt {
    static let clan = rgb(0x1FA59A)
    /// Which of the four rendered pictures, and from level 9 what it is dressed with: `3+1`, from 13 `3+2`, from 17 `3+3`. Part of a picture's name.
    static func tier(_ level: Int) -> String { level < 9 ? "\(max(0, (level - 1) / 2))" : "3+\(min(3, (level - 5) / 4))" }

    static func picture(_ kind: Kind, level: Int, isFoe: Bool = false, land: Land = .vale, scale: Double, isNight: Bool) -> Picture {
        Art.building(kind, level: level, isFoe: isFoe).flatMap { Art.picture($0, land: land, scale: scale, isNight: isNight) } ?? .missing
    }
    static func wall(_ level: Int, _ mask: Int, isLive: Bool = false, isFoe: Bool = false, scale: Double, isNight: Bool) -> Picture { Art.wall(level, mask, isLive: isLive, isFoe: isFoe).flatMap { Art.picture($0, scale: scale, isNight: isNight) } ?? .missing }
    /// What is left until everybody rebuilds it.
    static func rubble(_ size: Int, scale: Double, isNight: Bool) -> Picture { Art.picture("rubble\(size)", scale: scale, isNight: isNight) ?? .missing }
    /// Boards and poles round a building that is being raised.
    static func scaffold(_ size: Int, scale: Double, isNight: Bool) -> Picture { Art.picture("scaffold\(size)", scale: scale, isNight: isNight) ?? .missing }
}

/// What the highest levels wear over the finest picture: the clan's banners, then gilded edges, then a crest in a sun. All of it is part of the one picture, so it costs nothing to show.
struct Dress {
    /// 1 from level 9, 2 from 13, 3 from 17.
    let step: Int
    let isWall: Bool, isFoe: Bool
    /// Of a wall: on which sides it goes on.
    var mask = 0
    private static let gold = rgb(0xFFC83C), pale = rgb(0xFFF0B4), dark = rgb(0x9A6412), wood = rgb(0x4A2F1A)
    private var cloth: RGB { isFoe ? rgb(0xC8402E) : BuildingArt.clan }

    /// `keep3+2.foe` is `keep3.foe` in the second dress.
    static func of(_ name: String) -> (plain: String, dress: Dress?) {
        guard let at = name.firstIndex(of: "+"), let step = name[name.index(after: at)...].first?.wholeNumberValue else { return (name, nil) }
        var plain = name; plain.removeSubrange(at...name.index(after: at))
        return (plain, Dress(step: step, isWall: name.hasPrefix("wall") || name.hasPrefix("fence"), isFoe: name.hasSuffix(".foe"), mask: name.split(separator: ".").compactMap { Int($0) }.last ?? 0))
    }
    /// Room over the rendered picture, in points: by day for what stands on the roof, in the evening for the ray of light as well.
    func room(isNight: Bool) -> Double { isWall ? 20 : isNight && step == 3 ? 74 : 30 }

    /// Where things are fastened, in points round the zero point.
    struct Places { var tops: [CGPoint] = [] }
    /// Colours the upper edges of everything that was built, and finds its highest points. `marks` tells grass and soil from buildings.
    func edged(_ image: CGImage, _ s: ArtIndex.Sprite, _ marks: CGImage?, _ t: ArtIndex.Sprite?, _ scale: Double) -> (image: CGImage, places: Places) {
        func canvas() -> CGContext { CGContext(data: nil, width: s.w, height: s.h, bitsPerComponent: 8, bytesPerRow: s.w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)! }
        let to = canvas(), of = canvas(), w = s.w, h = s.h
        to.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        if let marks, let t { of.interpolationQuality = .none; of.draw(marks, in: CGRect(x: s.ax - t.ax, y: s.ay - t.ay, width: t.w, height: t.h)) }
        let c = to.data!.assumingMemoryBound(to: UInt8.self), m = of.data!.assumingMemoryBound(to: UInt8.self)
        var built = [Bool](repeating: false, count: w * h), places = Places()
        for n in 0..<w * h {
            let i = n * 4, r = Int(c[i]), g = Int(c[i + 1]), b = Int(c[i + 2])
            // Leaves are not gilded
            built[n] = c[i + 3] > 200 && m[i] < 60 && m[i + 1] < 60 && !(g > r + 8 && g * 4 > b * 5)
        }
        let middle = Iso.point(0.5, 0.5).x
        for y in 0..<h where places.tops.isEmpty {
            let xs = (0..<w).filter { built[y * w + $0] && (!isWall || abs((Double($0 - s.ax)) / scale - middle) < 1) }
            guard xs.count > 2 else { continue }
            // Two towers of one height get one each
            let far = xs.last! - xs.first! > Int(25 * scale), half = (xs.first! + xs.last!) / 2, groups = far ? [xs.filter { $0 <= half }, xs.filter { $0 > half }] : [xs]
            places.tops = groups.map { CGPoint(x: Double($0[$0.count / 2] - s.ax) / scale, y: Double(h - y - s.ay) / scale) }
        }
        // How far below the edge each colour reaches, in pixels of the picture
        let gilt = step == 1 ? 0 : Int((step == 2 ? 2 : 2.8) * scale)
        guard gilt > 0 else { return (image, places) }
        for x in 0..<w {
            var since = gilt
            for y in 0..<h {
                let n = y * w + x
                guard built[n] else { since = 0; continue }
                if since < gilt {
                    let i = n * 4, light = (Double(c[i]) * 0.3 + Double(c[i + 1]) * 0.6 + Double(c[i + 2]) * 0.1) / 255, k = Self.gold * (0.62 + 0.6 * light), a = Double(c[i + 3])
                    for j in 0..<3 { c[i + j] = UInt8(min(a, max(0, k[j] * a * 0.9 + Double(c[i + j]) * 0.1))) }
                }
                since += 1
            }
        }
        return (to.makeImage() ?? image, places)
    }

    /// A banner on a pole. `wide` < 0: it blows to the left.
    private func banner(_ g: Pen, _ foot: CGPoint, high: Double, wide: Double, long: Double) {
        func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: foot.x + x, y: foot.y + y) }
        g.line([foot, at(0, high)], Self.wood, 2.6)
        let cloth = [at(0, high - 1), at(wide * 0.5, high + 0.5), at(wide, high - 2), at(wide, high - long), at(wide * 0.5, high - long + 4), at(0, high - long - 1)]
        g.fill(cloth, self.cloth)
        g.fill([cloth[0], cloth[1], cloth[4], cloth[5]], self.cloth * 1.18)
        g.line(cloth + [cloth[0]], step == 1 ? self.cloth * 0.55 : Self.gold, step == 1 ? 0.8 : 1.4)
        ball(g, at(0, high + 1), 2.3)
    }
    private func ball(_ g: Pen, _ p: CGPoint, _ r: Double) {
        g.c.setFillColor(Self.color(Self.dark)); g.c.fillEllipse(in: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r))
        g.c.setFillColor(Self.color(Self.gold)); g.c.fillEllipse(in: CGRect(x: p.x - r * 0.8, y: p.y - r * 0.7, width: 1.6 * r, height: 1.6 * r))
        g.c.setFillColor(Self.color(Self.pale)); g.c.fillEllipse(in: CGRect(x: p.x - r * 0.5, y: p.y, width: 0.7 * r, height: 0.7 * r))
    }
    private static func color(_ c: RGB, _ a: Double = 1) -> CGColor { CGColor(srgbRed: min(1, c.x), green: min(1, c.y), blue: min(1, c.z), alpha: a) }

    /// The corners of the plot at which banners stand.
    private func corners(_ size: Int) -> [CGPoint] { let n = Double(size); return [Iso.point(0.16, n - 0.16), Iso.point(n - 0.16, 0.16)] }
    private func height(_ size: Int) -> Double { 25 + 5 * Double(size) + (step > 1 ? 7 : 0) }
    /// The middle of the crest.
    private func crest(_ top: CGPoint) -> CGPoint { CGPoint(x: top.x, y: top.y + 13) }

    /// Before the building: the sun behind its crest.
    func behind(_ g: Pen, _ p: Places) {
        guard step == 3, !isWall else { return }
        for m in p.tops.map(crest) { for n in 0..<12 {
            let a = Double(n) * .pi / 6, r = n.isMultiple(of: 2) ? 16.0 : 12.5
            g.fill([CGPoint(x: m.x + cos(a - 0.16) * 7, y: m.y + sin(a - 0.16) * 7), CGPoint(x: m.x + cos(a) * r, y: m.y + sin(a) * r), CGPoint(x: m.x + cos(a + 0.16) * 7, y: m.y + sin(a + 0.16) * 7)], Self.gold)
        } }
    }
    /// After the building: banners and crest.
    func before(_ g: Pen, _ p: Places, size: Int) {
        if isWall { p.tops.forEach { hang(g, $0) }; return }
        if step > 1 {
            // A golden kerb along the front of the plot
            let n = Double(size), kerb = [Iso.point(0.1, n - 0.1), Iso.point(n - 0.1, n - 0.1), Iso.point(n - 0.1, 0.1)]
            g.line(kerb, Self.dark, step == 2 ? 3.2 : 4.6); g.line(kerb, Self.gold, step == 2 ? 1.8 : 3)
        }
        for (n, c) in corners(size).enumerated() { banner(g, c, high: height(size), wide: (n == 0 ? -1 : 1) * [11, 14, 16][step - 1], long: [15, 22, 27][step - 1]) }
        for top in p.tops { if step < 3 { banner(g, CGPoint(x: top.x, y: top.y - 2), high: step == 1 ? 18 : 25, wide: step == 1 ? 13 : 19, long: step == 1 ? 9 : 14) } else { arms(g, top) } }
    }
    /// Cloth on the side of a wall, a pennon on its posts.
    private func hang(_ g: Pen, _ top: CGPoint) {
        if mask == 3 || mask == 12 {
            // It hangs on the side that is seen, and leans as the wall runs
            let lean = mask == 3 ? -0.5 : 0.5, half = 4.0 + Double(step), x = top.x + (mask == 3 ? -3 : 3), y = top.y - 12, long = 9 + 2 * Double(step)
            func at(_ dx: Double, _ dy: Double) -> CGPoint { CGPoint(x: x + dx, y: y + dx * lean - dy) }
            let cloth = [at(-half, 0), at(half, 0), at(half, long - 3), at(0, long), at(-half, long - 3)]
            g.fill(cloth, self.cloth); g.line(cloth + [cloth[0]], step == 1 ? self.cloth * 0.55 : Self.gold, step == 1 ? 0.8 : 1.4)
            if step > 1 { ball(g, at(0, long * 0.45), 1.6 + 0.4 * Double(step)) }
        } else { banner(g, CGPoint(x: top.x, y: top.y - 1), high: [13, 16, 16][step - 1], wide: [10, 13, 15][step - 1], long: [7, 9, 11][step - 1]) }
        if step == 3, mask == 3 || mask == 12 { ball(g, CGPoint(x: top.x, y: top.y + 1.5), 3.6) }
    }
    private func arms(_ g: Pen, _ top: CGPoint) {
        let m = crest(top)
        g.line([CGPoint(x: m.x, y: top.y - 2), m], Self.wood, 2.8)
        func shield(_ r: Double) -> [CGPoint] { [(-1, 0.9), (0, 1.15), (1, 0.9), (0.92, -0.2), (0.5, -0.85), (0, -1.2), (-0.5, -0.85), (-0.92, -0.2)].map { CGPoint(x: m.x + $0.0 * r, y: m.y + $0.1 * r) } }
        g.fill(shield(9), Self.dark); g.fill(shield(8.2), Self.gold); g.fill(shield(6), cloth)
        g.fill((0..<10).map { n in let a = Double.pi / 2 + Double(n) * .pi / 5, r = n.isMultiple(of: 2) ? 4.2 : 1.8; return CGPoint(x: m.x + cos(a) * r, y: m.y + sin(a) * r) }, Self.pale)
    }
    /// In the evening: lanterns on the poles, and at last a ray of light over the crest. Laid over as light.
    func shine(_ g: Pen, _ p: Places, size: Int) {
        func lamp(_ q: CGPoint, _ r: Double, _ a: Double) {
            let all = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: [Self.color(Self.pale, a), Self.color(Self.gold, a * 0.35), Self.color(Self.gold, 0)] as CFArray, locations: [0, 0.3, 1])!
            g.c.drawRadialGradient(all, startCenter: q, startRadius: 0, endCenter: q, endRadius: r, options: [])
        }
        if isWall { if step == 3 { for t in p.tops { lamp(CGPoint(x: t.x, y: t.y + (mask == 3 || mask == 12 ? 1.5 : 16)), 8, 0.9) } }; return }
        for c in corners(size) { lamp(CGPoint(x: c.x, y: c.y + height(size) + 1), 7 + 2 * Double(step), 0.5 + 0.15 * Double(step)) }
        guard step == 3 else { return }
        for top in p.tops { ray(g, crest(top)) }
        func ray(_ g: Pen, _ m: CGPoint) {
            lamp(m, 26, 0.4)
            g.c.saveGState()
            let ray = CGMutablePath(); ray.addLines(between: [CGPoint(x: m.x - 5, y: m.y + 9), CGPoint(x: m.x - 15, y: m.y + 58), CGPoint(x: m.x + 15, y: m.y + 58), CGPoint(x: m.x + 5, y: m.y + 9)]); ray.closeSubpath()
            g.c.addPath(ray); g.c.clip()
            g.c.drawLinearGradient(CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: [Self.color(Self.pale, 0.6), Self.color(Self.gold, 0)] as CFArray, locations: [0, 1])!, start: CGPoint(x: m.x, y: m.y + 9), end: CGPoint(x: m.x, y: m.y + 58), options: [])
            g.c.restoreGState()
        }
    }
}
