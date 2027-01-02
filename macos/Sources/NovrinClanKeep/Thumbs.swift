import KeepCore
import NovrinUI
import SwiftUI

/// A small picture that is wanted: what it shows, how large it is, and how it is drawn.
struct Wish: Sendable {
    let key: String
    /// In pixels, known before it is drawn, so that nothing moves when it comes.
    let width: Int, height: Int
    /// Stands there until the picture comes. Nil: what lies behind it.
    var ground: RGB?
    let draw: @Sendable () -> CGImage
    /// `box` in points, drawn as sharp as `scale` allows, but not larger than any place shows it.
    fileprivate init(_ key: String, _ box: CGRect, scale: Double, ground: RGB? = nil, _ draw: @escaping @Sendable (Double) -> CGImage) {
        let p = Picture.pixels(box, scale: scale)
        self.key = key; width = p.width; height = p.height; self.ground = ground
        self.draw = { draw(scale) }
    }
}

/// Draws small pictures beside the main thread and keeps them.
@MainActor final class ThumbStore {
    /// The place of one picture. Whoever shows it sees it come.
    @MainActor @Observable final class Slot {
        fileprivate(set) var image: CGImage?
        @ObservationIgnored fileprivate var askers = 0
        @ObservationIgnored fileprivate var number = 0
        @ObservationIgnored fileprivate var isBegun = false
        @ObservationIgnored fileprivate var isAhead = false
        @ObservationIgnored fileprivate let wish: Wish
        fileprivate init(_ w: Wish) { wish = w }
    }
    /// At most this many pictures and bytes are kept beyond those that are on the screen just now.
    let most: Int, mostBytes: Int
    /// Only in the real window: pictures come when they are ready. Everybody else gets them at once.
    var isPatient = false
    /// How many were drawn on the main thread and beside it.
    private(set) var drawn = (here: 0, beside: 0)
    private(set) var bytes = 0
    var count: Int { order.count }
    var isIdle: Bool { running == 0 && waiting.isEmpty }
    /// Gives back every picture that is not on the screen.
    func forget() { for k in order where slots[k]?.askers == 0 { slots[k] = nil }; order.removeAll { slots[$0] == nil }; bytes = order.reduce(0) { $0 + (slots[$1]?.image).map { $0.bytesPerRow * $0.height }! } }
    private var slots: [String: Slot] = [:], waiting: [String: Slot] = [:], order: [String] = []
    private var running = 0, last = 0, isCalled = false
    nonisolated static let atOnce = 4
    init(most: Int = 200, mostBytes: Int = 32_000_000) { self.most = most; self.mostBytes = mostBytes }

    func slot(_ w: Wish) -> Slot {
        let s = slots[w.key] ?? Slot(w)
        slots[w.key] = s
        if s.image == nil, !isPatient { drawn.here += 1; keep(s, w.draw()) }
        // The order on the page is the order of drawing
        if s.image == nil, s.askers == 0 { last += 1; s.number = last }
        return s
    }
    /// It is on the screen now.
    func want(_ w: Wish) {
        let s = slot(w)
        s.askers += 1
        if s.image != nil { if let n = order.firstIndex(of: w.key) { order.append(order.remove(at: n)) } } else if !s.isBegun { s.isAhead = false; waiting[w.key] = s; call() }
    }
    /// It is no longer on the screen: what has not been begun is not drawn.
    func drop(_ key: String) {
        guard let s = slots[key] else { return }
        s.askers = max(0, s.askers - 1)
        guard s.askers == 0 else { return }
        // The place itself stays: a view that comes back may still be looking at it
        if s.image == nil, !s.isBegun { waiting[key] = nil } else { tidy() }
    }
    /// Draws these when there is nothing else to do, one after the other.
    func prepare(_ all: [Wish]) {
        for w in all { let s = slot(w); if s.image == nil, !s.isBegun, waiting[w.key] == nil { s.isAhead = true; waiting[w.key] = s } }
        call()
    }
    /// After everything of this moment has been asked for.
    private func call() {
        guard !isCalled else { return }
        isCalled = true
        DispatchQueue.main.async { MainActor.assumeIsolated { self.isCalled = false; self.begin() } }
    }
    private func begin() {
        while running < Self.atOnce, let s = waiting.values.min(by: { ($0.isAhead ? 1 : 0, $0.number) < ($1.isAhead ? 1 : 0, $1.number) }), !s.isAhead || running == 0 {
            waiting[s.wish.key] = nil; s.isBegun = true; running += 1
            let draw = s.wish.draw
            DispatchQueue.global(qos: s.isAhead ? .utility : .userInitiated).async {
                let i = Art.briefly(draw)
                DispatchQueue.main.async { MainActor.assumeIsolated { self.running -= 1; self.drawn.beside += 1; s.isBegun = false; self.keep(s, i); self.begin() } }
            }
        }
    }
    private func keep(_ s: Slot, _ i: CGImage) {
        guard s.image == nil else { return }
        s.image = i; order.append(s.wish.key); bytes += i.bytesPerRow * i.height
        tidy()
    }
    /// The oldest go first; what is being looked at stays.
    private func tidy() {
        while order.count > most || bytes > mostBytes, let n = order.firstIndex(where: { slots[$0]?.askers == 0 }) {
            if let i = slots.removeValue(forKey: order.remove(at: n))?.image { bytes -= i.bytesPerRow * i.height }
        }
    }
}

/// Small pictures for buttons, cards and lists, drawn once each.
enum Thumbs {
    @MainActor static let store = ThumbStore()
    /// `place`: the largest that shows it, in pixels: a card of a list, at two pixels to a point.
    private static func art(_ key: String, _ name: String?, _ most: Double, in place: CGSize) -> Wish {
        let b = name.flatMap { Art.box($0) } ?? CGRect(x: -1, y: -1, width: 2, height: 2)
        return Wish(key, b, scale: name == nil ? 0.5 : min(most, place.width / b.width, place.height / b.height)) { s in (name.flatMap { Art.picture($0, scale: s, isNight: false) } ?? .missing).image }
    }
    static func building(_ k: Kind, _ level: Int) -> Wish { k.isWall ? walls(k, level) : art("b \(k) \(level)", Art.building(k, level: level, isFoe: false), 2, in: CGSize(width: 240, height: 264)) }
    static func goods(_ g: Goods) -> Wish? { Art.has("goods-\(g)") ? art("g \(g)", "goods-\(g)", 3, in: CGSize(width: 320, height: 320)) : nil }
    /// A piece of river, road or rails; nothing but grass for taking up.
    static func ground(_ g: Ground?) -> Wish {
        let box = CGRect(x: -78, y: -84, width: 156, height: 92)
        return Wish("ground \(g.map { "\($0)" } ?? "none")", box, scale: 1.5) { s in
            Picture.draw(box, scale: s, isNight: false) { p in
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
    private static func walls(_ k: Kind, _ level: Int) -> Wish {
        let box = CGRect(x: -44, y: -62, width: 100, height: 96), isLive = k == .fence
        return Wish("b \(k) \(level)", box, scale: 2) { s in Picture.draw(box, scale: s, isNight: false) { g in
            g.c.interpolationQuality = .high
            for (x, y, m) in [(0.0, 0.0, 2 | 8), (1, 0, 1), (0, 1, 4)] { let q = Iso.point(x, y), p = BuildingArt.wall(level, m, isLive: isLive, scale: 2, isNight: false); g.c.draw(p.image, in: CGRect(x: q.x - p.anchor.x * p.size.width, y: q.y - p.anchor.y * p.size.height, width: p.size.width, height: p.size.height)) }
        }.image }
    }
    static func troop(_ t: Troop) -> Wish { art("t \(t)", Art.troop(t, "stand", isAway: false, isFoe: false), 3, in: CGSize(width: 320, height: 320)) }
    static func hero(_ t: Troop) -> Wish { art("p \(t)", HeroArt.portrait(t), 3, in: CGSize(width: 440, height: 440)) }
    static func help(_ h: Help) -> Wish { art("h \(h)", "help.\(h)", 3, in: CGSize(width: 320, height: 320)) }
    /// What the Build, Troops and Smithy lists show.
    @MainActor static func lists(_ r: Realm) -> [Wish] {
        AppModel.buildGroups.flatMap(\.items).map { item($0, r) } + Troop.allCases.map(troop) + Help.allCases.map(help) + Goods.allCases.compactMap(goods)
    }
    static func item(_ i: AppModel.BuildItem, _ r: Realm) -> Wish { switch i { case .roads: ground(.road); case .kind(let k): building(k, k.isWall ? r.base.wallLevel : 1); case .ground(let g): ground(g) } }
    /// Everything of a village that its picture shows, and nothing else: the same village has the same picture, whoever fought there and when.
    private static func content(_ b: Base) -> Int {
        var h = Hasher()
        for x in b.buildings where x.kind != .mine { h.combine(x.kind); h.combine(x.level); h.combine(x.at) }
        h.combine(b.walls); h.combine(b.wallLevel); h.combine(b.live); h.combine(b.ground)
        return h.finalize()
    }
    /// The sides on which a wall goes on, as `FieldScene.mask` counts them.
    private static func joined(_ s: Spot, _ all: Set<Spot>) -> Int { [Spot(s.x - 1, s.y), Spot(s.x + 1, s.y), Spot(s.x, s.y - 1), Spot(s.x, s.y + 1)].enumerated().reduce(0) { all.contains($1.element) ? $0 | 1 << $1.offset : $0 } }
    /// A whole village from above.
    static func village(_ b: Base, _ land: Land, isLight: Bool, width: Double = 520) -> Wish {
        let box = CGRect(x: -950, y: -1010, width: 1900, height: 1100), plain = GroundArt.look(land).ground
        return Wish("v \(content(b)) \(land) \(isLight) \(width)", box, scale: width / 1900, ground: isLight ? plain : plain * 0.5) { s in
            Picture.draw(box, scale: s, isNight: !isLight) { g in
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
                let walls = b.walls.map { w in (z: Double(w.x + w.y + 1), draw: { put(BuildingArt.wall(b.wallLevel, joined(w, b.walls), isLive: b.live.contains(w), isFoe: true, scale: s * 1.5, isNight: !isLight), Double(w.x), Double(w.y)) }) }
                for t in (things + houses + walls).sorted(by: { $0.z < $1.z }) { t.draw() }
            }.image
        }
    }
}
/// The place of a small picture, as large before it comes as after.
struct Thumb: View {
    let image: Wish
    var body: some View {
        let s = Thumbs.store.slot(image), size = CGSize(width: Double(image.width) / 2, height: Double(image.height) / 2)
        Color.clear.frame(idealWidth: size.width, idealHeight: size.height)
            .overlay {
                if let i = s.image { Image(decorative: i, scale: 2).resizable().interpolation(.high) } else if let k = image.ground { Color(.sRGB, red: k.x, green: k.y, blue: k.z) }
            }
            .aspectRatio(size, contentMode: .fit)
            .onAppear { Thumbs.store.want(image) }.onDisappear { Thumbs.store.drop(image.key) }
            .onChange(of: image.key) { old, _ in Thumbs.store.drop(old); Thumbs.store.want(image) }
    }
}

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
    /// Dear things have long prices: they get smaller before they leave their card.
    var body: some View { ViewThatFits(in: .horizontal) { row(size); row(size * 0.84); row(size * 0.7) } }
    private func row(_ size: Double) -> some View {
        HStack(spacing: size * 0.8) {
            if let stone { one(.stone, stone.formatted(), isShort.stone, size).accessibilityLabel("\(stone) stone") }
            if let honey { one(.honey, honey.formatted(), isShort.honey, size).accessibilityLabel("\(honey) honey") }
            if let time, time > 0 { one(.time, Self.time(time), false, size).accessibilityLabel("\(time) seconds") }
        }
    }
    static func time(_ s: Int) -> String { s < 60 ? "\(s) s" : s % 60 == 0 ? "\(s / 60) min" : "\(s / 60):\(String(format: "%02d", s % 60))" }
    private func one(_ token: Token, _ text: String, _ isShort: Bool, _ size: Double) -> some View {
        HStack(spacing: size * 0.3) {
            TokenArt(token: token).frame(width: size * 1.3, height: size * 1.3)
            Text(text).font(Craft.font(size)).monospacedDigit().foregroundStyle(isShort ? Tone.warning : .white).underline(isShort)
        }
        .fixedSize().accessibilityElement(children: .ignore)
    }
}
extension Kind.Price { @MainActor func view(_ r: Realm, hasTimes: Bool = true, size: Double = 13) -> GoodsLine { GoodsLine(stone: stone > 0 ? stone : nil, honey: honey > 0 ? honey : nil, time: hasTimes ? time : nil, isShort: (r.stone < stone, r.honey < honey), size: size) } }
