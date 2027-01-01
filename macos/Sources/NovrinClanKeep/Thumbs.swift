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
    static func building(_ k: Kind, _ level: Int) -> CGImage { keep("b \(k) \(level)") { k == .wall ? walls(level) : BuildingArt.picture(k, level: level, scale: k == .keep ? 1.4 : 2, isNight: false).image } }
    private static func walls(_ level: Int) -> CGImage {
        Picture.draw(CGRect(x: -44, y: -62, width: 100, height: 96), scale: 2, isNight: false) { g in
            for (x, y, m) in [(0.0, 0.0, 2 | 8), (1, 0, 1), (0, 1, 4)] { let q = Iso.point(x, y); g.c.saveGState(); g.c.translateBy(x: q.x, y: q.y); BuildingArt.wallPiece(g, level, (0..<4).map { m >> $0 & 1 == 1 }); g.c.restoreGState() }
        }.image
    }
    static func troop(_ t: Troop) -> CGImage { keep("t \(t)") { TroopArt.picture(t, .stand, isFoe: false, scale: 3, isNight: false).image } }
    static func help(_ h: Help) -> CGImage { keep("h \(h)") { Picture.draw(CGRect(x: -20, y: -4, width: 40, height: 42), scale: 3, isNight: false) { TroopArt.draw($0, h) }.image } }
    /// A whole village from above.
    static func village(_ b: Base, _ land: Land, isLight: Bool, key: String, width: Double = 520) -> CGImage {
        keep("v \(key) \(land) \(isLight) \(width)") {
            let s = width / 1900
            return Picture.draw(CGRect(x: -950, y: -1010, width: 1900, height: 1100), scale: s, isNight: !isLight) { g in
                let ground = GroundArt.ground(land, scale: s, isNight: !isLight)
                g.c.interpolationQuality = .high
                func put(_ p: Picture, _ x: Double, _ y: Double) { let q = Iso.point(x, y); g.c.draw(p.image, in: CGRect(x: q.x - p.anchor.x * p.size.width, y: q.y - p.anchor.y * p.size.height, width: p.size.width, height: p.size.height)) }
                put(ground, 0, 0)
                let things = GroundArt.places(land, 1).outside.map { t in (z: t.x + t.y, draw: { put(GroundArt.picture(t.thing, t.kind, scale: s * 1.5, isNight: !isLight), t.x, t.y) }) }
                let houses = b.buildings.map { h in (z: Double(h.at.x + h.at.y + h.kind.size), draw: { put(BuildingArt.picture(h.kind, level: h.level, isFoe: true, land: land, scale: s * 1.5, isNight: !isLight), Double(h.at.x), Double(h.at.y)) }) }
                let walls = b.walls.map { w in (z: Double(w.x + w.y + 1), draw: { put(BuildingArt.wall(b.wallLevel, FieldScene.mask(w, b.walls.contains), scale: s * 1.5, isNight: !isLight), Double(w.x), Double(w.y)) }) }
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
struct Goods: View {
    var stone: Int?, honey: Int?, time: Int?
    var isShort: (stone: Bool, honey: Bool) = (false, false)
    var size = 13.0
    var body: some View {
        HStack(spacing: size * 0.8) {
            if let stone { one("cube.fill", stone, Color(hex: 0xD8D2C4), isShort.stone).accessibilityLabel("\(stone) stone") }
            if let honey { one("drop.fill", honey, Color(hex: 0xF7B23C), isShort.honey).accessibilityLabel("\(honey) honey") }
            if let time, time > 0 { one("hourglass", Self.time(time), Color.white.opacity(0.75), false).accessibilityLabel("\(time) seconds") }
        }
    }
    static func time(_ s: Int) -> String { s < 60 ? "\(s) s" : s % 60 == 0 ? "\(s / 60) min" : "\(s / 60):\(String(format: "%02d", s % 60))" }
    private func one(_ icon: String, _ n: Int, _ k: Color, _ isShort: Bool) -> some View { one(icon, n.formatted(), k, isShort) }
    private func one(_ icon: String, _ text: String, _ k: Color, _ isShort: Bool) -> some View {
        HStack(spacing: size * 0.3) {
            Image(systemName: icon).font(.system(size: size * 0.86)).foregroundStyle(k)
            Text(text).font(.system(size: size, weight: .semibold)).monospacedDigit().foregroundStyle(isShort ? Tone.warning : .white).underline(isShort)
        }
        .fixedSize().accessibilityElement(children: .ignore)
    }
}
extension Kind.Price { @MainActor func view(_ r: Realm, hasTimes: Bool = true, size: Double = 13) -> Goods { Goods(stone: stone > 0 ? stone : nil, honey: honey > 0 ? honey : nil, time: hasTimes ? time : nil, isShort: (r.stone < stone, r.honey < honey), size: size) } }
