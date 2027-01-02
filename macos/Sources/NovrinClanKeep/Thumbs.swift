import KeepCore
import NovrinUI
import SwiftUI

/// Small pictures for buttons, cards and lists, drawn once each.
@MainActor enum Thumbs {
    private static var kept: [String: CGImage] = [:], order: [String] = []
    private static func keep(_ key: String, _ make: () -> CGImage) -> CGImage {
        if let k = kept[key] { return k }
        let i = make()
        kept[key] = i; order.append(key)
        if order.count > 160 { kept[order.removeFirst()] = nil }
        return i
    }
    static func building(_ k: Kind, _ level: Int) -> CGImage { keep("b \(k) \(level)") { k.isWall ? walls(level, isLive: k == .fence) : BuildingArt.picture(k, level: level, scale: k == .keep ? 1.4 : 2, isNight: false).image } }
    static func goods(_ g: Goods) -> CGImage? { Art.has("goods-\(g)") ? keep("g \(g)") { Art.picture("goods-\(g)", scale: 3, isNight: false)!.image } : nil }
    /// A piece of river, road or rails; nothing but grass for taking up.
    static func ground(_ g: Ground?) -> CGImage {
        keep("ground \(g.map { "\($0)" } ?? "none")") {
            Picture.draw(CGRect(x: -78, y: -84, width: 156, height: 92), scale: 2, isNight: false) { p in
                p.c.interpolationQuality = .high
                let turf = CGMutablePath(); turf.addLines(between: [Iso.point(0, 0), Iso.point(2.4, 0), Iso.point(2.4, 2.4), Iso.point(0, 2.4)]); turf.closeSubpath()
                p.c.addPath(turf); p.c.setFillColor(CGColor(srgbRed: 0.56, green: 0.75, blue: 0.3, alpha: 1)); p.c.fillPath()
                guard let g else { return }
                let all = Set((0..<3).map { Spot($0, 1) } + (g == .water ? [Spot(1, 0), Spot(2, 0)] : g == .road ? [Spot(1, 2)] : []))
                for s in all.sorted() {
                    let k = Waterways.Key(g, s, mask: Waterways.mask(s, all.contains), land: .vale, tier: 1, isNight: false), i = Waterways.picture(k, scale: 3), q = Iso.point(Double(s.x) * 0.8, Double(s.y) * 0.8)
                    p.c.draw(i.image, in: CGRect(x: q.x - i.anchor.x * i.size.width * 0.8, y: q.y - i.anchor.y * i.size.height * 0.8, width: i.size.width * 0.8, height: i.size.height * 0.8))
                }
            }.image
        }
    }
    private static func walls(_ level: Int, isLive: Bool) -> CGImage {
        Picture.draw(CGRect(x: -44, y: -62, width: 100, height: 96), scale: 2, isNight: false) { g in
            g.c.interpolationQuality = .high
            for (x, y, m) in [(0.0, 0.0, 2 | 8), (1, 0, 1), (0, 1, 4)] { let q = Iso.point(x, y), p = BuildingArt.wall(level, m, isLive: isLive, scale: 2, isNight: false); g.c.draw(p.image, in: CGRect(x: q.x - p.anchor.x * p.size.width, y: q.y - p.anchor.y * p.size.height, width: p.size.width, height: p.size.height)) }
        }.image
    }
    static func troop(_ t: Troop) -> CGImage { keep("t \(t)") { TroopArt.picture(t, .stand, isFoe: false, scale: 3, isNight: false).image } }
    static func help(_ h: Help) -> CGImage { keep("h \(h)") { TroopArt.picture(h, scale: 3, isNight: false).image } }
    /// A whole village from above.
    static func village(_ b: Base, _ land: Land, isLight: Bool, key: String, width: Double = 520) -> CGImage {
        keep("v \(key) \(land) \(isLight) \(width)") {
            let s = width / 1900
            return Picture.draw(CGRect(x: -950, y: -1010, width: 1900, height: 1100), scale: s, isNight: !isLight) { g in
                let ground = GroundArt.ground(land, scale: s, isNight: !isLight)
                g.c.interpolationQuality = .high
                func put(_ p: Picture, _ x: Double, _ y: Double) { let q = Iso.point(x, y); g.c.draw(p.image, in: CGRect(x: q.x - p.anchor.x * p.size.width, y: q.y - p.anchor.y * p.size.height, width: p.size.width, height: p.size.height)) }
                put(ground, 0, 0)
                let things = GroundArt.places(land, 1).outside.map { t in (z: t.x + t.y, draw: { put(GroundArt.picture(t.thing, t.kind, in: land, scale: s * 1.5, isNight: !isLight), t.x, t.y) }) }
                for (at, g) in b.ground.sorted(by: { ($0.value.isWater ? 0 : 1, $0.key) < ($1.value.isWater ? 0 : 1, $1.key) }) where g.isWater || g == .road || g == .rail {
                    let k = g.isWater ? Ground.water : g, m = Waterways.mask(at) { n in b.ground[n].map { k == .water ? $0.isWater : k == .road ? $0.isRoad : $0.isRail } ?? false }
                    put(Waterways.picture(.init(k, at, mask: m, land: land, tier: 0, isNight: !isLight), scale: s * 1.5), Double(at.x), Double(at.y))
                }
                let houses = b.buildings.filter { $0.kind != .mine }.map { h in (z: Double(h.at.x + h.at.y + h.kind.size), draw: { put(BuildingArt.picture(h.kind, level: h.level, isFoe: true, land: land, scale: s * 1.5, isNight: !isLight), Double(h.at.x), Double(h.at.y)) }) }
                let walls = b.walls.map { w in (z: Double(w.x + w.y + 1), draw: { put(BuildingArt.wall(b.wallLevel, FieldScene.mask(w, b.walls.contains), isLive: b.live.contains(w), scale: s * 1.5, isNight: !isLight), Double(w.x), Double(w.y)) }) }
                for t in (things + houses + walls).sorted(by: { $0.z < $1.z }) { t.draw() }
            }.image
        }
    }
}
struct Thumb: View { let image: CGImage; var body: some View { Image(decorative: image, scale: 2).resizable().interpolation(.high).scaledToFit() } }

/// Stars that were won and those that were not: filled or only drawn round.
struct Stars: View {
    let count: Int
    var size = 13.0
    var body: some View {
        HStack(spacing: size * 0.18) { ForEach(0..<3, id: \.self) { Image(systemName: $0 < count ? "star.fill" : "star").font(.system(size: size, weight: .semibold)).foregroundStyle($0 < count ? Tone.warning : .white.opacity(0.55)) } }
            .accessibilityElement(children: .ignore).accessibilityLabel("\(count) of 3 stars")
    }
}
/// Stone or honey with its sign.
struct GoodsLine: View {
    var stone: Int?, honey: Int?, time: Int?
    var isShort: (stone: Bool, honey: Bool) = (false, false)
    var size = 13.0
    var body: some View {
        HStack(spacing: size * 0.8) {
            if let stone { one(.stone, stone, isShort.stone).accessibilityLabel("\(stone) stone") }
            if let honey { one(.honey, honey, isShort.honey).accessibilityLabel("\(honey) honey") }
            if let time, time > 0 { one(.time, Self.time(time), false).accessibilityLabel("\(time) seconds") }
        }
    }
    static func time(_ s: Int) -> String { s < 60 ? "\(s) s" : s % 60 == 0 ? "\(s / 60) min" : "\(s / 60):\(String(format: "%02d", s % 60))" }
    private func one(_ token: Token, _ n: Int, _ isShort: Bool) -> some View { one(token, n.formatted(), isShort) }
    private func one(_ token: Token, _ text: String, _ isShort: Bool) -> some View {
        HStack(spacing: size * 0.3) {
            TokenArt(token: token).frame(width: size * 1.3, height: size * 1.3)
            Text(text).font(Craft.font(size)).monospacedDigit().foregroundStyle(isShort ? Tone.warning : .white).underline(isShort)
        }
        .fixedSize().accessibilityElement(children: .ignore)
    }
}
extension Kind.Price { @MainActor func view(_ r: Realm, hasTimes: Bool = true, size: Double = 13) -> GoodsLine { GoodsLine(stone: stone > 0 ? stone : nil, honey: honey > 0 ? honey : nil, time: hasTimes ? time : nil, isShort: (r.stone < stone, r.honey < honey), size: size) } }
