import AppKit
import KeepCore
import KeepView
import SpriteKit
import os

/// What the field shows apart from a battle.
struct FieldLook: Equatable {
    struct Ghost: Equatable { var kind: Kind, level: Int, at: Spot, isGood: Bool, id: Int? }
    enum Pick: Equatable { case building(Int), wall(Spot) }
    var land = Land.vale, isLight = true, isFoe = false, season = Season.summer
    var turn = Turn()
    var base = Base()
    /// How modern its roads are, 0 to 2.
    var roads = 0
    /// How many people live here, and from which buildings something is on the way.
    var people = 0, busy: Set<Int> = []
    /// What tales left behind, see `KeepsakeArt`.
    var keepsakes: [Keepsake] = []
    var picked: Pick?
    /// Shares of the work that is done, by building.
    var work: [Int: Double] = [:]
    var hasGrid = false, showsReach = false
    var ghost: Ghost?
    /// Where roads would lie.
    var plan: [Spot] = []
    var cursor: Spot?
}

/// Brings pictures to the graphics processor and goes on, on the main thread. If it never answers (a screen that went away), it goes on without.
typealias Preload = @Sendable ([SKTexture], @escaping @Sendable () -> Void) -> Void
private func bring(_ all: [SKTexture], _ preload: Preload, _ then: @escaping @MainActor @Sendable () -> Void) {
    let isDone = OSAllocatedUnfairLock(initialState: false)
    let go: @Sendable () -> Void = {
        guard isDone.withLock({ defer { $0 = true }; return !$0 }) else { return }
        DispatchQueue.main.async { then() }
    }
    preload(all, go)
    DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + 0.5, execute: go)
}

/// The grounds of the last lands. A missing one is drawn beside the main thread, one at a time.
@MainActor final class Grounds {
    struct Key: Hashable, Sendable {
        let land: Land, scale: Double, isNight: Bool, grown: Int, turn: Turn, season: Season
        /// A larger field is seen from further away, so its picture need not have more points.
        init(_ land: Land, grown: Int = 0, turn: Turn = Turn(), sharpness: Double, isNight: Bool, season: Season = .summer) { self.land = land; self.season = Seasons.seen(land, season); self.turn = GroundArt.turn(land, turn); self.grown = land == .vale ? grown : 0; scale = min(1.25 * 3000 / (3000 + 256 * Double(self.grown)), max(0.6, sharpness)); self.isNight = isNight }
    }
    /// One takes up to 34 MB.
    static let most = 3
    private let draw: @Sendable (Key) -> Picture
    private let queue = DispatchQueue(label: "ground", qos: .userInitiated)
    private var all: [Key: (SKTexture, CGSize, CGPoint)] = [:]
    /// The one used longest ago comes first.
    private(set) var kept: [Key] = []
    private var now: Key?, turned: Key?, ahead: Key?, busy: Key?, isAsked = false
    var onDrawn: (() -> Void)?
    var preload: Preload = { SKTexture.preload($0, withCompletionHandler: $1) }

    init(draw: @escaping @Sendable (Key) -> Picture = { Seasons.painted(GroundArt.ground($0.land, grown: $0.grown, turn: $0.turn, scale: $0.scale, isNight: $0.isNight), "land", $0.season, isNight: $0.isNight) }) { self.draw = draw }

    /// The ground that is shown from now on. If it is missing it is drawn, and until then the same land in another sharpness will do, but never one that is turned another way: its roads and shores would lie beside everything that stands on them.
    func show(_ key: Key) -> (key: Key, picture: (SKTexture, CGSize, CGPoint))? {
        now = key
        if all[key] == nil { start() }
        if turned == key { turned = nil }
        guard let k = all[key] != nil ? key : kept.last(where: { $0.land == key.land && $0.isNight == key.isNight && $0.grown == key.grown && $0.turn == key.turn && $0.season == key.season }) else { return nil }
        use(k)
        return (k, all[k]!)
    }
    /// One that will soon be shown.
    func drawAhead(_ key: Key) { ahead = key; if all[key] == nil { start() } else { use(key) } }

    /// Whether the ground for a turn of the view is there. If not it is drawn.
    func isReady(_ key: Key) -> Bool { turned = key; if all[key] == nil { start(); return false }; use(key); return true }

    private func use(_ key: Key) { kept.removeAll { $0 == key }; kept.append(key) }
    /// Waits for the end of this step of the main thread: land and sharpness often change together, and only the last counts.
    private func start() {
        guard !isAsked else { return }
        isAsked = true
        DispatchQueue.main.async { [weak self] in self?.isAsked = false; self?.next() }
    }
    private func next() {
        guard busy == nil, let key = [now, turned, ahead].compactMap({ $0 }).first(where: { all[$0] == nil }) else { return }
        busy = key
        queue.async { [weak self, draw, preload] in
            // Nobody waits for it any more
            guard self != nil else { return }
            let p = draw(key)
            nonisolated(unsafe) let t = SKTexture(cgImage: p.image)
            // Its way to the graphics processor is not the main thread's work
            bring([t], preload) { self?.finish(key, (t, p.size, p.anchor)) }
        }
    }
    private func finish(_ key: Key, _ p: (SKTexture, CGSize, CGPoint)) {
        busy = nil
        all[key] = p
        use(key)
        if let now, all[now] != nil { use(now) }
        while kept.count > Self.most { all[kept.removeFirst()] = nil }
        onDrawn?()
        next()
    }
}

/// Where SpriteKit draws. Every picture is made in code for the size it is seen at.
@MainActor final class FieldScene: SKScene {
    private let grounds: Grounds
    /// The ground that lies there; nil while there is only its plain colour.
    private(set) var laid: Grounds.Key?
    /// The finished ground has come and wants to be seen.
    var onGround: (() -> Void)?
    /// For which land, light and sharpness a picture was drawn.
    private struct Dress: Equatable, Sendable { var land = Land.vale, isLight = true, sharpness = 2.0, season = Season.summer }
    private typealias Shape = (SKTexture, CGSize, CGPoint)
    private var textures: [String: (shape: Shape, dress: Dress?)] = [:]
    private var worn = Dress()
    /// In the window: new pictures are drawn beside the main thread, and until they are ready the old ones are shown. Otherwise everything is finished at once.
    var isPatient = false
    /// The pictures that are being drawn, and those that will be after this step of the main thread.
    private var pending = Set<String>(), asked: [(key: String, make: @Sendable () -> Picture)] = []
    private let newest = OSAllocatedUnfairLock(initialState: Dress())
    var preload: Preload = { SKTexture.preload($0, withCompletionHandler: $1) }
    private let easel = DispatchQueue(label: "pictures", qos: .userInitiated)
    /// For tests: pictures drawn on the main thread, those drawn beside it, and how often the paths were drawn in each way.
    private(set) var drawn = (here: 0, beside: 0), pathsDrawn = (here: 0, beside: 0)
    var isFinished: Bool { pending.isEmpty && !isPaving && !isLightComing }
    /// Pixels to a point of the drawings.
    private(set) var sharpness = 2.0
    private(set) var look = FieldLook()
    private let lens = SKCameraNode()
    private let ground = SKNode(), plants = SKNode(), houses = SKNode(), marks = SKNode(), action = SKNode()
    private(set) var paths = SKNode()
    /// Lies over all that stands on the field, below bars, numbers and marks.
    private let veil = SKSpriteNode(color: .white, size: CGSize(width: 9000, height: 9000)), glow = SKSpriteNode(color: .black, size: CGSize(width: 9000, height: 9000))
    private var trails: [VillagePaths.Link] = [], isPaving = false, pathTurn = 0
    /// The middles of the buildings the paths lead to.
    private var paved: [CGPoint] = [], streets: [CGPoint] = []
    private var shown: [String: (key: String, node: SKSpriteNode)] = [:]
    /// The pictures of the buildings that stand, without walls and paths.
    var wallWidths: [Double] { shown.filter { $0.key.hasPrefix("w") }.values.map { Double($0.node.size.width) } }
    var houseTextures: [SKTexture] { look.base.buildings.filter { $0.kind != .wall }.compactMap { shown["b\($0.id)"]?.node.texture } }
    private var works: [Int: (SKSpriteNode, SKSpriteNode)] = [:]
    private(set) lazy var crowd = Crowd(isReady: { [unowned self] name in let s = sharpness, night = isNight; return isReady(name) { Art.picture(name, scale: s, isNight: night) ?? .missing } }) { [unowned self] node, name in let s = sharpness, night = isNight; dress(node, name) { Art.picture(name, scale: s, isNight: night) ?? .missing } }
    /// The people move. Otherwise nobody is to be seen.
    var isAlive = false { didSet { if isAlive != oldValue { crowd.hide(!isAlive); if !isAlive { ripen() }; showWeather() } } }
    /// Where a place of the land is drawn.
    private func seen(_ x: Double, _ y: Double, _ z: Double = 0) -> CGPoint { look.turn.screen(x, y, z) }
    private func corner(_ s: Spot) -> CGPoint { Iso.point(Double(s.x), Double(s.y)) }
    var onFrame: ((Double) -> Void)?
    /// All battle pictures are new, so troops and bars must be put in their places, even when the battle rests.
    var onDressed: (() -> Void)?
    var isCalm: () -> Bool = { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
    private var last: TimeInterval?
    private(set) lazy var blasts = Blasts { [unowned self] name in let s = sharpness, night = isNight; return texture(name) { Art.picture(name, scale: s, isNight: night) ?? Powers.picture(name, scale: s) ?? Picture.draw(CGRect(x: -1, y: -1, width: 2, height: 2), scale: 1, isNight: false) { _ in } } }

    override convenience init() { self.init(grounds: Grounds()) }
    init(grounds: Grounds) {
        self.grounds = grounds
        super.init(size: CGSize(width: 800, height: 500))
        scaleMode = .resizeFill
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        camera = lens
        addChild(lens)
        veil.blendMode = .multiply; veil.zPosition = 4900; veil.isHidden = true; lens.addChild(veil)
        glow.blendMode = .add; glow.zPosition = 4901; glow.isHidden = true; lens.addChild(glow)
        for (n, z) in [(ground, -9000.0), (plants, 0), (houses, 0), (action, 0), (marks, 0)] { n.zPosition = z; addChild(n) }
        addChild(blasts.layer)
        addChild(crowd.layer); crowd.hide(true)
        lens.addChild(weather.air); addChild(weather.land)
        weather.onReady = { [weak self] in self?.showWeather(); self?.onGround?() }
        grounds.onDrawn = { [weak self] in if let self { if self.isLightComing { self.changeLight() } else if !self.isGrounded { self.lay(); self.onGround?() }; self.onTurnable?() } }
    }
    required init?(coder: NSCoder) { fatalError() }
    override func update(_ now: TimeInterval) {
        let t = last.map { min(0.25, max(0, now - $0)) } ?? 0
        last = now
        tint(t)
        if isAlive, fight == nil { let old = Int(crowd.clock); crowd.move(t); if Int(crowd.clock) != old { ripen() } }
        onFrame?(t)
    }
    func forgetTime() { last = nil }
    private(set) var old: SKNode?
    var isCovered: Bool { old?.parent != nil }
    /// Lays a picture over everything and lets it go.
    func cover(_ n: SKNode) {
        old?.removeFromParent(); old = n
        lens.addChild(n)
        n.run(.sequence([.fadeOut(withDuration: coverTime), .removeFromParent()]))
    }

    // MARK: The sky

    /// Light, season and weather. Whoever draws snow, leaves or rain begins in `showSky`.
    var sky = FieldSky() { didSet { if sky != oldValue { showSky(old: oldValue) } } }
    private func showSky(old: FieldSky) { if !isPatient { tint() }; showWeather() }
    let weather = FieldWeather()
    private func showWeather() {
        weather.show(sky, moves: isAlive && !isCalm(), size: size, look: look, isVillage: fight == nil, isPatient: isPatient, screen: { seen($0, $1) }) {
            look.base.buildings.filter { [.townhall, .house, .bakery, .smithy].contains($0.kind) }.compactMap { b in
                guard let n = shown["b\(b.id)"], let t = Seasons.top(n.key) else { return nil }
                return (CGPoint(x: n.node.position.x + t.x, y: n.node.position.y + t.y), n.node.zPosition + 0.5)
            }
        }
    }
    override func didChangeSize(_ old: CGSize) { super.didChangeSize(old); if lens.parent != nil { showWeather() } }
    /// Whether the pictures that are seen are those of the day.
    private(set) var isSeenLight = true, seenSeason = Season.summer
    /// How long the old picture takes to go: a season comes more slowly than a light.
    private(set) var coverTime = 0.2
    /// The colours that lie over the field now.
    private(set) var tone = RGB(1, 1, 1), haze = RGB.zero
    /// Goes towards the colours that are wanted, in `t` seconds of its way; without `t` at once.
    private func tint(_ t: Double? = nil) {
        let light = sky.light
        func go(_ c: RGB, _ goal: RGB) -> RGB { guard let t, abs(goal - c).max() >= 0.002 else { return goal }; return c + (goal - c) * min(1, t * 3) }
        let new = (go(tone, light.tint(on: isSeenLight)), go(haze, light.haze(on: isSeenLight)))
        guard new != (tone, haze) else { return }
        (tone, haze) = new
        for (n, c, none) in [(veil, tone, RGB(1, 1, 1)), (glow, haze, .zero)] { n.color = NSColor(srgbRed: c.x, green: c.y, blue: c.z, alpha: 1); n.isHidden = c == none }
    }
    /// The pictures for the other light are being drawn. They are all seen at once when the last is there, and with them the ground and the paths.
    private var isLightComing = false
    private var held: [String: Shape] = [:], heldPaths: SKTexture??
    /// Just before they are seen.
    var onLight: (() -> Void)?
    private func changeLight() {
        guard isLightComing, pending.isEmpty, !isPaving, grounds.kept.contains(key(look.land, sharpness)) else { return }
        coverTime = seenSeason == look.season ? 0.2 : 0.8
        onLight?()
        coverTime = 0.2
        isLightComing = false; isSeenLight = look.isLight; seenSeason = look.season
        put(held); held = [:]
        textures = textures.filter { $0.value.dress == worn }
        if let p = heldPaths { lay(paths: p) }
        backgroundColor = plain(GroundArt.look(look.land).around)
        lay(); tint()
        if fight != nil { onDressed?() }
        showWeather(); onGround?()
    }

    // MARK: Camera

    var zoom: Double { get { 1 / Double(lens.xScale) } set { lens.setScale(1 / newValue) } }
    var middle: CGPoint { get { lens.position } set { lens.position = newValue } }

    // MARK: Pictures

    /// In the window one that is missing is never drawn here: until it is ready the first of `old` that there is stands for it, or there is nothing to see.
    private func texture(_ key: String, old: [String] = [], _ make: @escaping @Sendable () -> Picture) -> Shape {
        if let t = textures[key] {
            if t.dress == worn { return t.shape }
            if isPatient { ask(key, make); return t.shape }
        } else if isPatient {
            // A texture of its own, so that the finished picture takes only its place
            let like = old.lazy.compactMap { k in self.textures[k].flatMap { $0.dress == nil ? nil : $0.shape } }.first
            let none = like.map { (SKTexture(rect: CGRect(x: 0, y: 0, width: 1, height: 1), in: $0.0), $0.1, $0.2) } ?? Self.shape(.missing)
            textures[key] = (none, nil); ask(key, make)
            return none
        }
        drawn.here += 1
        let r = Self.shape(make(), key, worn)
        textures[key] = (r, worn)
        return r
    }
    private nonisolated static func shape(_ p: Picture) -> Shape { (SKTexture(cgImage: p.image), p.size, p.anchor) }
    private nonisolated static func shape(_ p: Picture, _ key: String, _ d: Dress) -> Shape { shape(Seasons.painted(p, key, d.season, isNight: !d.isLight)) }
    /// Whether there is something to show. If not it is drawn beside the main thread.
    private func isReady(_ key: String, _ make: @escaping @Sendable () -> Picture) -> Bool {
        if !isPatient || textures[key] != nil { return true }
        ask(key, make)
        return false
    }
    private func ask(_ key: String, _ make: @escaping @Sendable () -> Picture) {
        guard held[key] == nil, pending.insert(key).inserted else { return }
        asked.append((key, make))
        if asked.count == 1 { DispatchQueue.main.async { [weak self] in self?.send() } }
    }
    private func send() {
        let whole = asked
        asked = []
        // A few at a time: what was asked for first is seen first
        for n in stride(from: 0, to: whole.count, by: 24) { send(Array(whole[n..<min(whole.count, n + 24)])) }
    }
    private func send(_ all: [(key: String, make: @Sendable () -> Picture)]) {
        let dress = worn, newest = newest, preload = preload
        easel.async { [weak self] in
            let done = OSAllocatedUnfairLock(uncheckedState: [String: Shape]())
            DispatchQueue.concurrentPerform(iterations: all.count) { n in
                // Nobody waits for it any more
                guard newest.withLock({ $0 }) == dress else { return }
                let r = autoreleasepool { Self.shape(all[n].make(), all[n].key, dress) }
                done.withLockUnchecked { $0[all[n].key] = r }
            }
            nonisolated(unsafe) let made = done.withLockUnchecked { $0 }
            // Also their way to the graphics processor is not the main thread's work
            bring(made.values.map { $0.0 }, preload) { self?.finish(made, dress) }
        }
    }
    private func finish(_ made: [String: Shape], _ dress: Dress) {
        // A late one never takes the place of a newer one
        guard dress == worn else { return }
        drawn.beside += made.count
        pending.subtract(made.keys)
        if isLightComing { held.merge(made) { $1 }; changeLight(); return }
        put(made)
        if pending.isEmpty { textures = textures.filter { $0.value.dress == worn } }
        // Who had no picture yet gets it now, also while the battle rests
        if fight != nil { onDressed?() }
        showWeather(); onGround?()
    }
    /// From now on these are the pictures, also for whoever shows an older one.
    private func put(_ made: [String: Shape]) {
        var new: [ObjectIdentifier: (old: Shape, new: Shape)] = [:]
        for (key, t) in made {
            if let old = textures[key] { new[ObjectIdentifier(old.shape.0)] = (old.shape, t) }
            textures[key] = (t, worn)
        }
        func change(_ n: SKNode) {
            if let n = n as? SKSpriteNode, let t = n.texture, let (old, new) = new[ObjectIdentifier(t)] {
                // What is drawn out to another length keeps it
                Self.unscaled(n) { n.texture = new.0; if abs(n.size.width - old.1.width) < 0.01, abs(n.size.height - old.1.height) < 0.01 { n.size = new.1; n.anchorPoint = new.2 } }
            }
            for c in n.children { change(c) }
        }
        if !new.isEmpty { for n in [plants, houses, marks, action, crowd.layer, blasts.layer] { change(n) } }
    }
    private func sprite(_ key: String, old: [String] = [], _ make: @escaping @Sendable () -> Picture) -> SKSpriteNode { let n = SKSpriteNode(); dress(n, key, old: old, make); return n }
    private func dress(_ n: SKSpriteNode, _ key: String, old: [String] = [], _ make: @escaping @Sendable () -> Picture) {
        let t = texture(key, old: old, make)
        Self.unscaled(n) { n.texture = t.0; n.size = t.1; n.anchorPoint = t.2 }
    }
    /// The size of a sprite goes with its scale: what is set while it is scaled would be made smaller by as much.
    private static func unscaled(_ n: SKSpriteNode, _ change: () -> Void) {
        let x = n.xScale, y = n.yScale
        if x == 1, y == 1 { change(); return }
        n.xScale = 1; n.yScale = 1
        change()
        n.xScale = x; n.yScale = y
    }
    private var isNight: Bool { !look.isLight }

    // MARK: The village

    /// Draws what changed. `isWhole`: everything anew, for another size, land or light.
    func show(_ new: FieldLook, sharpness s: Double) {
        let route = VillagePaths.centers(new.base, without: new.ghost?.id), served = VillagePaths.served(new.base)
        let isOther = new.land != look.land || new.base.grown != look.base.grown || new.isLight != look.isLight || new.season != look.season || paths.parent == nil, isTurned = new.turn != look.turn
        // A street changes the paths only where it makes one needless
        let links = route != paved || served != streets ? VillagePaths.trodden(route, served: served) : trails, pathsChanged = isOther || isTurned || links != trails
        let isOlder = new.keepsakes != look.keepsakes
        let isWhole = new.land != look.land || new.base.grown != look.base.grown || new.isLight != look.isLight || new.season != look.season || s != sharpness || ground.children.isEmpty, wasFoe = look.isFoe
        // Those of another land or clan are not shown any longer
        if new.land != look.land || new.isFoe != look.isFoe || paths.parent == nil { put(nil) }
        if isWhole {
            held = [:]
            isLightComing = isPatient && !ground.children.isEmpty && new.land == look.land && new.base.grown == look.base.grown && new.isFoe == look.isFoe && new.turn == look.turn && (new.isLight != isSeenLight || new.season != seenSeason)
        }
        look = new
        sharpness = s
        paved = route; streets = served; trails = links
        if pathsChanged {
            if let p = ahead, p.way == way(new) { pathTurn += 1; lay(paths: p.picture); ahead = nil } else { if isTurned { put(nil) }; pave() }
        }
        // Those for a turn that is still to come are kept as long as they fit
        if let w = ahead?.way, w.links != links || w.land != new.land || w.grown != new.base.grown || w.isLight != new.isLight || w.season != new.season { ahead = nil }
        if isWhole {
            worn = Dress(land: new.land, isLight: new.isLight, sharpness: s, season: Seasons.seen(new.land, new.season))
            newest.withLock { [worn] in $0 = worn }
            pending = []; asked = []
            if !isPatient { textures.removeAll() }
            shown.values.forEach { $0.node.removeFromParent() }
            shown = [:]
            works.values.forEach { $0.0.removeFromParent() }
            works = [:]
            plant()
            blasts.strip()
            dressFight()
            if fight != nil { onDressed?() }
        }
        if isTurned {
            crowd.turn = new.turn; blasts.turn = new.turn
            if !isWhole { plant(); dressFight(); if fight != nil { onDressed?() } }
            if !isPatient { let all = missing(new); put(Self.drawn(all, worn)); drawn.here += all.count }
        }
        if isWhole || isTurned || isOlder { standKeepsakes() }
        if isWhole, !isLightComing { seenSeason = new.season }
        if isWhole, !isLightComing, isSeenLight != new.isLight { isSeenLight = new.isLight; tint() }
        if wasFoe != new.isFoe { shown.values.forEach { $0.node.removeFromParent() }; shown = [:] }
        build()
        if fight == nil { crowd.show(look.base, people: look.people, busy: look.busy, roads: look.roads, isNew: isWhole); ripen() }
        crowd.hide(!isAlive || fight != nil)
        mark()
        changeLight()
        showWeather()
    }
    private func put(_ picture: CGImage?) { lay(paths: picture.map { SKTexture(cgImage: $0) }) }
    private func lay(paths picture: SKTexture?) {
        heldPaths = nil
        paths.removeFromParent()
        paths = VillagePaths.node(picture, grown: look.base.grown)
        addChild(paths)
    }
    /// The picture of all paths, for the whole land. Of several changes while one is being drawn only the last is drawn.
    private func pave() {
        pathTurn += 1
        let links = trails, land = look.land, grown = look.base.grown, light = look.isLight, view = look.turn, season = Seasons.seen(look.land, look.season)
        guard isPatient else { pathsDrawn.here += 1; put(Seasons.painted(VillagePaths.picture(links, land: land, grown: grown, light: light, turn: view), paths: season, isNight: !light)); return }
        guard !isPaving else { return }
        isPaving = true
        let turn = pathTurn
        easel.async { [weak self] in
            let p = Seasons.painted(VillagePaths.picture(links, land: land, grown: grown, light: light, turn: view), paths: season, isNight: !light)
            DispatchQueue.main.async { self?.finishPaving(p, turn) }
        }
    }
    private func finishPaving(_ picture: CGImage?, _ turn: Int) {
        isPaving = false
        pathsDrawn.beside += 1
        guard turn == pathTurn else { pave(); return }
        if isLightComing { heldPaths = .some(picture.map { SKTexture(cgImage: $0) }); changeLight(); return }
        put(picture); onGround?()
    }
    private func plain(_ k: RGB) -> NSColor { NSColor(cgColor: Pen(CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!, isNight: isNight).color(Seasons.plain(k, Seasons.seen(look.land, look.season))))! }
    private func key(_ land: Land, _ s: Double) -> Grounds.Key { .init(land, grown: look.base.grown, turn: look.turn, sharpness: s, isNight: isNight, season: look.season) }
    /// The finished ground of this land, sharpness and light lies there.
    var isGrounded: Bool { laid == key(look.land, sharpness) }
    func hasGround(_ land: Land) -> Bool { grounds.kept.contains { $0.land == land && $0.isNight == isNight } }
    func drawAhead(_ land: Land, sharpness s: Double) { grounds.drawAhead(.init(land, turn: look.turn, sharpness: s, isNight: isNight, season: look.season)) }
    /// Puts down the ground, or the plain colour of the land until it is drawn.
    private func lay() {
        let found = grounds.show(key(look.land, sharpness))
        if isLightComing { laid = nil; return }
        laid = found?.key
        ground.removeAllChildren()
        if let t = found?.picture {
            let n = SKSpriteNode(texture: t.0, size: t.1)
            n.anchorPoint = t.2
            ground.addChild(n)
        } else {
            let n = SKShapeNode(path: square(look.base.grid.squares))
            n.fillColor = plain(GroundArt.look(look.land).ground); n.strokeColor = n.fillColor
            ground.addChild(n)
        }
    }
    private(set) var keepsakeNodes: [SKSpriteNode] = []
    private func standKeepsakes() {
        keepsakeNodes.forEach { $0.removeFromParent() }
        let s = sharpness, night = isNight, land = look.land, field = look.base.grid.squares
        keepsakeNodes = look.keepsakes.map { k in
            let name = KeepsakeArt.name(k), p = KeepsakeArt.place(k, field), at = look.turn.point(p.x, p.y)
            let n = sprite(name) { Art.picture(name, land: land, scale: s, isNight: night) ?? GroundArt.picture(.tuft, 0, in: land, scale: s, isNight: night) }
            n.position = Iso.point(at.0, at.1); n.zPosition = (at.0 + at.1) * 10
            houses.addChild(n)
            return n
        }
        // Trees and bushes make room
        for n in plantNodes { n.isHidden = keepsakeNodes.contains { k in abs(n.position.x - k.position.x) < 62 && (-120...50).contains(n.position.y - k.position.y) } }
    }
    /// What stands on the land now: for another sharpness or light it only gets other pictures.
    private struct Planted: Equatable { let land: Land, grown: Int, turn: Turn }
    private var planted: (way: Planted, keys: [(SKSpriteNode, String, GroundArt.Thing, Int)])?
    /// For tests.
    var plantNodes: [SKSpriteNode] { plants.children.compactMap { $0 as? SKSpriteNode } }
    private func plant() {
        if !isLightComing { backgroundColor = plain(GroundArt.look(look.land).around) }
        lay()
        let land = look.land, night = isNight, s = sharpness, way = Planted(land: land, grown: look.base.grown, turn: look.turn)
        if let p = planted, p.way == way {
            for (n, key, thing, kind) in p.keys { dress(n, key) { GroundArt.picture(thing, kind, in: land, scale: s, isNight: night) } }
            return
        }
        plants.removeAllChildren()
        var keys: [(SKSpriteNode, String, GroundArt.Thing, Int)] = []
        let all = GroundArt.places(land, 1, grown: look.base.grown), field = look.base.grid.squares, low = Double(field.lowerBound), high = Double(field.upperBound)
        let more = Double(2 * look.base.grown)
        let far = land == .vale ? GroundArt.country.map { p in GroundArt.Place(thing: p.thing, kind: p.kind, x: p.x < 0 ? p.x - more : p.x > 32 ? p.x + more : p.x, y: p.y < 0 ? p.y - more : p.y > 32 ? p.y + more : p.y, size: p.size) } : []
        let turn = GroundArt.turn(land, look.turn)
        for p in all.inside + all.outside + far {
            let (x, y) = turn.point(p.x, p.y)
            let key = "thing \(p.thing) \(p.kind)", n = sprite(key) { GroundArt.picture(p.thing, p.kind, in: land, scale: s, isNight: night) }
            n.position = Iso.point(x, y)
            let isInside = x > low && y > low && x < high && y < high
            n.setScale(p.size)
            if isInside { n.zPosition = -850 + (x + y) * 0.1; n.alpha = land == .vale ? 1 : 0.85 } else {
                n.zPosition = (x + y) * 10
            }
            plants.addChild(n)
            keys.append((n, key, p.thing, p.kind))
        }
        planted = (way, keys)
    }
    /// `at`: as the view is turned, here and for bridges.
    static func z(_ kind: Kind, _ at: Spot) -> Double { Double(at.x + at.y + kind.size) * 10 }
    /// Below whoever is on it.
    static func bridge(_ at: Spot) -> Double { Double(at.x + at.y) * 10 + 5 }
    private func house(_ k: Kind, _ level: Int) -> SKSpriteNode { let s = sharpness, night = isNight, foe = look.isFoe, land = look.land; return sprite("\(k) \(level)\(foe ? " foe" : "")", old: stride(from: level - 1, to: 0, by: -1).map { "\(k) \($0)\(foe ? " foe" : "")" } + ["scaffold \(k.size)"]) { BuildingArt.picture(k, level: level, isFoe: foe, land: land, scale: s, isNight: night) } }
    private func wall(_ level: Int, _ mask: Int, isLive: Bool) -> SKSpriteNode { let s = sharpness, night = isNight, foe = look.isFoe; return sprite("\(isLive ? "fence" : "wall") \(level) \(mask)\(foe ? " foe" : "")") { BuildingArt.wall(level, mask, isLive: isLive, isFoe: foe, scale: s, isNight: night) } }
    /// Fields are sown, grow and are ripe, each in its own time. While nobody moves they are ripe.
    private func ripen() {
        guard fight == nil else { return }
        for b in look.base.buildings where b.kind == .farm {
            guard let n = shown["b\(b.id)"]?.node else { continue }
            let t = (Int(crowd.clock) + b.id * 37) % 120, name = "farm\(BuildingArt.tier(b.level))" + (!isAlive || t >= 70 ? "" : t < 35 ? ".young" : ".half"), s = sharpness, night = isNight, land = look.land
            if Art.has(name), isReady(name, { Art.picture(name, land: land, scale: s, isNight: night) ?? .missing }) { dress(n, name) { Art.picture(name, land: land, scale: s, isNight: night) ?? .missing } }
        }
    }

    // MARK: Turning

    /// Asks again whether a turn can be shown.
    var onTurnable: (() -> Void)?
    private struct Way: Equatable, Sendable { let links: [VillagePaths.Link], land: Land, grown: Int, isLight: Bool, turn: Turn, season: Season }
    private func way(_ l: FieldLook) -> Way {
        let route = VillagePaths.centers(l.base, without: l.ghost?.id), served = VillagePaths.served(l.base)
        return Way(links: route != paved || served != streets ? VillagePaths.trodden(route, served: served) : trails, land: l.land, grown: l.base.grown, isLight: l.isLight, turn: l.turn, season: Seasons.seen(l.land, l.season))
    }
    /// The paths for a turn that is not shown yet.
    private var ahead: (way: Way, picture: SKTexture?)?, isTurning = false
    /// Whether everything for this turn of the view is there. If not it is drawn beside the main thread, and until then the old turn stays: ground, paths, water, roads and all that stands change at once.
    func canTurn(_ new: FieldLook, sharpness s: Double) -> Bool {
        guard isPatient, !ground.children.isEmpty, new.land == look.land, new.base.grown == look.base.grown, new.isLight == look.isLight, new.season == look.season, new.isFoe == look.isFoe, s == sharpness else { return true }
        let hasGround = grounds.isReady(.init(new.land, grown: new.base.grown, turn: new.turn, sharpness: s, isNight: isNight, season: new.season))
        let way = way(new), all = missing(new), hasPaths = ahead?.way == way
        if hasGround, hasPaths, all.isEmpty { return true }
        guard !isTurning, !hasPaths || !all.isEmpty else { return false }
        isTurning = true
        let dress = worn, preload = preload
        easel.async { [weak self] in
            let p = Seasons.painted(VillagePaths.picture(way.links, land: way.land, grown: way.grown, light: way.isLight, turn: way.turn), paths: way.season, isNight: !way.isLight).map { SKTexture(cgImage: $0) }
            nonisolated(unsafe) let made = Self.drawn(all, dress), paths = p
            bring(made.values.map { $0.0 } + [paths].compactMap { $0 }, preload) {
                guard let self else { return }
                self.isTurning = false
                self.ahead = (way, paths); self.pathsDrawn.beside += 1
                // Another light or sharpness came meanwhile
                if dress == self.worn { self.put(made); self.drawn.beside += made.count }
                self.onTurnable?()
            }
        }
        return false
    }
    private nonisolated static func drawn(_ all: [(name: String, make: @Sendable () -> Picture)], _ dress: Dress) -> [String: Shape] {
        let done = OSAllocatedUnfairLock(uncheckedState: [String: Shape]())
        DispatchQueue.concurrentPerform(iterations: all.count) { i in let p = autoreleasepool { shape(all[i].make(), all[i].name, dress) }; done.withLockUnchecked { $0[all[i].name] = p } }
        return done.withLockUnchecked { $0 }
    }
    /// The pictures that look different from another side and are not there yet: water, roads, rails, bridges, walls and fences.
    private func missing(_ l: FieldLook) -> [(name: String, make: @Sendable () -> Picture)] {
        let laid = l.base.ground, turn = l.turn, s = sharpness, fine = min(s, Waterways.sharpest), night = !l.isLight, level = l.base.wallLevel
        var all: [String: @Sendable () -> Picture] = [:]
        func need(_ name: String, _ make: @escaping @Sendable () -> Picture) { if textures[name]?.dress != worn || textures[name] == nil { all[name] = make } }
        for (at, g) in laid {
            func lay(_ of: Ground, _ isIt: (Ground) -> Bool) {
                let k = Waterways.Key(of, turn.spot(at), mask: turn.eight(Waterways.mask(at) { laid[$0].map(isIt) ?? false }), land: l.land, tier: of.isRoad ? l.roads : 0, isNight: night)
                need(k.name) { Waterways.picture(k, scale: fine) }
            }
            if g.isWater { lay(.water, \.isWater) }
            if g.isRoad { lay(.road, \.isRoad) } else if g.isRail { lay(.rail, \.isRail) }
        }
        for isRail in [false, true] { for isAlong in [false, true] { if let name = Art.bridge(l.roads, isRail: isRail, isAlong: isAlong), laid.values.contains(where: { $0.isWater && (isRail ? $0.isRail : $0.isRoad) }) { need(name) { Art.picture(name, scale: s, isNight: night) ?? .missing } } } }
        if fight == nil { let walls = l.base.walls; for w in walls { let m = turn.four(Self.mask(w, walls.contains)), isLive = l.base.live.contains(w); need("\(isLive ? "fence" : "wall") \(level) \(m)\(l.isFoe ? " foe" : "")") { BuildingArt.wall(level, m, isLive: isLive, isFoe: l.isFoe, scale: s, isNight: night) } } }
        return all.map { ($0.key, $0.value) }
    }
    static func mask(_ s: Spot, _ isWall: (Spot) -> Bool) -> Int { (isWall(Spot(s.x - 1, s.y)) ? 1 : 0) | (isWall(Spot(s.x + 1, s.y)) ? 2 : 0) | (isWall(Spot(s.x, s.y - 1)) ? 4 : 0) | (isWall(Spot(s.x, s.y + 1)) ? 8 : 0) }

    private func build() {
        var wanted = Set<String>()
        func want(_ id: String, _ key: String, _ at: Spot, _ z: Double, _ make: () -> SKSpriteNode) {
            wanted.insert(id)
            if let n = shown[id] {
                if n.key == key { n.node.position = corner(at); n.node.zPosition = z; return }
                n.node.removeFromParent()
            }
            let n = make()
            n.position = corner(at)
            n.zPosition = z
            houses.addChild(n)
            shown[id] = (key, n)
        }
        let isVillage = fight == nil, turn = look.turn
        if isVillage { for b in look.base.buildings where look.ghost?.id != b.id { let at = turn.spot(b.at, size: b.kind.size); want("b\(b.id)", "\(b.kind) \(b.level)", at, Self.z(b.kind, at)) { house(b.kind, b.level) } } }
        let laid = look.base.ground, land = look.land, night = isNight, s = sharpness
        for (at, g) in laid {
            let seen = turn.spot(at)
            // A road goes on over its bridges, and water goes on below them
            func ground(_ of: Ground, _ isIt: (Ground) -> Bool, _ id: String, _ z: Double) {
                let m = turn.eight(Waterways.mask(at) { laid[$0].map(isIt) ?? false }), k = Waterways.Key(of, seen, mask: m, land: land, tier: of.isRoad ? look.roads : 0, isNight: night)
                want("\(id)\(at.x).\(at.y)", k.name, seen, z) { sprite(k.name) { Waterways.picture(k, scale: min(s, Waterways.sharpest)) } }
            }
            if g == .bridge || g == .railBridge {
                let isRail = g == .railBridge, isAlong = [Spot(at.x - 1, at.y), Spot(at.x + 1, at.y)].contains { laid[$0].map { isRail ? $0.isRail : $0.isRoad } ?? false }
                if let name = Art.bridge(look.roads, isRail: isRail, isAlong: isAlong != turn.swaps) { want("h\(at.x).\(at.y)", name, seen, Self.bridge(seen)) { sprite(name) { Art.picture(name, scale: s, isNight: night) ?? .missing } } }
            }
            if g.isWater { ground(.water, \.isWater, "g", -900) } else if g.isRoad { ground(.road, \.isRoad, "g", -899) } else { ground(.rail, \.isRail, "g", -898) }
        }
        let walls = look.base.walls
        if isVillage { for s in walls { let m = turn.four(Self.mask(s, walls.contains)), isLive = look.base.live.contains(s), at = turn.spot(s); want("w\(s.x).\(s.y)", "\(look.base.wallLevel) \(m) \(isLive)", at, Self.z(.wall, at)) { wall(look.base.wallLevel, m, isLive: isLive) } } }
        for (id, n) in shown where !wanted.contains(id) { n.node.removeFromParent(); shown[id] = nil }
        for (id, w) in works where !isVillage || look.work[id] == nil || look.ghost?.id == id { w.0.removeFromParent(); works[id] = nil }
        if isVillage { for (id, part) in look.work {
            guard let b = look.base.building(id), look.ghost?.id != id else { continue }
            if works[id] == nil {
                let s = sharpness, night = isNight, n = sprite("scaffold \(b.kind.size)") { BuildingArt.scaffold(b.kind.size, scale: s, isNight: night) }
                let back = SKSpriteNode(color: NSColor(white: 0.05, alpha: 0.8), size: CGSize(width: 58, height: 9)), bar = SKSpriteNode(color: NSColor(srgbRed: 1, green: 0.8, blue: 0.3, alpha: 1), size: CGSize(width: 54, height: 5))
                back.position = CGPoint(x: 0, y: Double(-b.kind.size) * 16 + 58); back.zPosition = 5000
                bar.anchorPoint = CGPoint(x: 0, y: 0.5); bar.position = CGPoint(x: -27, y: 0); bar.zPosition = 1
                back.addChild(bar); n.addChild(back); houses.addChild(n)
                works[id] = (n, bar)
            }
            let at = turn.spot(b.at, size: b.kind.size)
            works[id]!.0.position = corner(at)
            works[id]!.0.zPosition = Self.z(b.kind, at) + 1
            works[id]!.1.xScale = max(0.02, part)
        } }
    }

    // MARK: Marks

    private func diamond(_ x: Double, _ y: Double, _ w: Double, _ d: Double) -> CGPath {
        let p = CGMutablePath(); p.addLines(between: [seen(x, y), seen(x + w, y), seen(x + w, y + d), seen(x, y + d)]); p.closeSubpath(); return p
    }
    private func square(_ r: Range<Int>) -> CGPath { diamond(Double(r.lowerBound), Double(r.lowerBound), Double(r.count), Double(r.count)) }
    private func outline(_ path: CGPath, _ k: NSColor, _ width: Double, fill: NSColor = .clear, z: Double) -> SKShapeNode {
        let n = SKShapeNode(path: path)
        n.strokeColor = k; n.lineWidth = width / min(1, zoom); n.fillColor = fill; n.zPosition = z; n.isAntialiased = true; n.lineJoin = .round
        return n
    }
    private func circle(_ x: Double, _ y: Double, _ r: Double, isDashed: Bool = false) -> CGPath {
        let m = seen(x, y), w = Iso.round(r), p = CGPath(ellipseIn: CGRect(x: m.x - w, y: m.y - w / 2, width: 2 * w, height: w), transform: nil)
        return isDashed ? p.copy(dashingWithPhase: 0, lengths: [14, 10]) : p
    }
    private func reach(_ k: Kind, _ at: Spot, strong: Bool) {
        guard let r = k.reach else { return }
        let x = Double(at.x) + Double(k.size) / 2, y = Double(at.y) + Double(k.size) / 2
        let color = k == .kite ? NSColor(srgbRed: 0.55, green: 0.8, blue: 1, alpha: strong ? 0.95 : 0.6) : NSColor(srgbRed: 1, green: 0.86, blue: 0.45, alpha: strong ? 0.95 : 0.55)
        marks.addChild(outline(circle(x, y, r, isDashed: k == .kite), color, strong ? 2.4 : 1.5, fill: strong ? color.withAlphaComponent(0.08) : .clear, z: 6000))
        if k.blind > 0 { marks.addChild(outline(circle(x, y, k.blind, isDashed: true), color, 1.5, z: 6000)) }
    }
    /// The line troops may not land behind.
    private func border(_ landing: [Bool], _ grid: Grid) -> CGPath {
        let p = CGMutablePath()
        func free(_ x: Int, _ y: Int) -> Bool { let s = Spot(x, y); return !grid.contains(s) || landing[grid.index(s)] }
        for y in grid.squares { for x in grid.squares where !free(x, y) {
            let (a, b) = (Double(x), Double(y))
            for (dx, dy, from, to) in [(-1, 0, (a, b), (a, b + 1)), (1, 0, (a + 1, b), (a + 1, b + 1)), (0, -1, (a, b), (a + 1, b)), (0, 1, (a, b + 1), (a + 1, b + 1))] where free(x + dx, y + dy) { p.move(to: seen(from.0, from.1)); p.addLine(to: seen(to.0, to.1)) }
        } }
        return p
    }
    private func mark() {
        marks.removeAllChildren()
        if look.hasGrid {
            let p = CGMutablePath()
            let land = look.base.land
            for n in land.lowerBound...land.upperBound { let v = Double(n), a = Double(land.lowerBound), b = Double(land.upperBound); p.move(to: seen(v, a)); p.addLine(to: seen(v, b)); p.move(to: seen(a, v)); p.addLine(to: seen(b, v)) }
            marks.addChild(outline(p, NSColor(white: look.isLight ? 0.1 : 1, alpha: look.isLight ? 0.16 : 0.13), 1, z: -840))
            marks.addChild(outline(square(land), NSColor(white: 1, alpha: 0.6), 2, z: -839))
        }
        if let f = fight {
            if f.showsBorder { marks.addChild(outline(border(f.landing, f.grid), NSColor(srgbRed: 0.08, green: 0.12, blue: 0.2, alpha: 0.4), 5, z: -838.5)); marks.addChild(outline(border(f.landing, f.grid), NSColor(srgbRed: 1, green: 0.95, blue: 0.85, alpha: 0.85), 2, z: -838)) }
            if look.showsReach { for (n, b) in f.pieces.enumerated() where b.kind.isDefence && f.up[n] { reach(b.kind, b.at, strong: false) } }
        } else if look.showsReach { for b in look.base.buildings { reach(b.kind, b.at, strong: false) } }
        switch look.picked {
        case .building(let id):
            if let b = look.base.building(id), look.ghost?.id != id {
                marks.addChild(outline(diamond(Double(b.at.x), Double(b.at.y), Double(b.kind.size), Double(b.kind.size)), .white, 3, fill: NSColor(white: 1, alpha: 0.18), z: -830))
                reach(b.kind, b.at, strong: true)
            }
        case .wall(let s): marks.addChild(outline(diamond(Double(s.x), Double(s.y), 1, 1), .white, 3, fill: NSColor(white: 1, alpha: 0.25), z: 6001))
        case nil: break
        }
        if !look.plan.isEmpty {
            let all = CGMutablePath()
            for s in look.plan { all.addPath(diamond(Double(s.x) + 0.06, Double(s.y) + 0.06, 0.88, 0.88)) }
            marks.addChild(outline(all, NSColor(srgbRed: 1, green: 0.93, blue: 0.55, alpha: 1), 2, fill: NSColor(srgbRed: 1, green: 0.85, blue: 0.35, alpha: 0.6), z: 4))
        }
        if let g = look.ghost {
            let k = g.isGood ? NSColor(srgbRed: 0.45, green: 0.95, blue: 0.6, alpha: 1) : NSColor(srgbRed: 1, green: 0.4, blue: 0.35, alpha: 1), size = Double(g.kind.size)
            marks.addChild(outline(diamond(Double(g.at.x), Double(g.at.y), size, size), k, 3, fill: k.withAlphaComponent(0.35), z: 6990))
            let n = g.kind.isWall ? wall(g.level, look.turn.four(Self.mask(g.at, look.base.walls.contains)), isLive: g.kind == .fence) : house(g.kind, g.level)
            let front = look.turn.spot(g.at, size: g.kind.size)
            n.position = corner(front); n.zPosition = 7000; n.alpha = 0.85
            marks.addChild(n)
            reach(g.kind, g.at, strong: true)
            // Not by colour alone
            let m = Iso.point(Double(front.x) + size, Double(front.y) + size), p = CGMutablePath()
            if g.isGood { p.move(to: CGPoint(x: m.x - 9, y: m.y - 14)); p.addLine(to: CGPoint(x: m.x - 2, y: m.y - 21)); p.addLine(to: CGPoint(x: m.x + 10, y: m.y - 7)) } else { p.move(to: CGPoint(x: m.x - 8, y: m.y - 22)); p.addLine(to: CGPoint(x: m.x + 8, y: m.y - 6)); p.move(to: CGPoint(x: m.x + 8, y: m.y - 22)); p.addLine(to: CGPoint(x: m.x - 8, y: m.y - 6)) }
            marks.addChild(outline(CGPath(ellipseIn: CGRect(x: m.x - 17, y: m.y - 31, width: 34, height: 34), transform: nil), k, 2, fill: NSColor(white: 0.08, alpha: 0.85), z: 7001)); marks.addChild(outline(p, k, 4, z: 7002))
        }
        if let c = look.cursor { marks.addChild(outline(diamond(Double(c.x) + 0.04, Double(c.y) + 0.04, 0.92, 0.92), NSColor(srgbRed: 1, green: 0.9, blue: 0.4, alpha: 1), 3.5, z: 7100)) }
    }

    // MARK: A battle

    private struct Fighter { let node: SKSpriteNode, bar: SKSpriteNode, back: SKSpriteNode; var pose = -1, isGone = false, isAway = false, walked = 0.0, seen: CGPoint? }
    private struct Drawn {
        var pieces: [(kind: Kind, level: Int, at: Spot, isLive: Bool)], landing: [Bool], grid: Grid, up: [Bool], health: [Int], isFoe: Bool
        var showsBorder = false
        /// Where a wall stands.
        var walls: Set<Spot> = []
        var houses: [SKSpriteNode?] = [], bars: [SKSpriteNode?] = [], fighters: [Fighter] = [], shots: [SKSpriteNode] = [], rays: [Int: SKSpriteNode] = [:], circles: [SKShapeNode] = []
    }
    private var fight: Drawn?
    var isFighting: Bool { fight != nil }
    var fighterNodes: Int { action.children.count }

    /// `isFoe`: the attackers are raiders, not the player's.
    func begin(_ b: Battle, isFoe: Bool) {
        end()
        fight = Drawn(pieces: b.pieces.map { ($0.kind, $0.level, $0.at, $0.isLive) }, landing: b.landing, grid: b.grid, up: b.pieces.map(\.isUp), health: b.pieces.map(\.most), isFoe: isFoe)
        fight!.walls = Set(b.pieces.filter { $0.kind == .wall && $0.isUp }.map(\.at))
        shown.values.forEach { $0.node.removeFromParent() }; shown = [:]
        works.values.forEach { $0.0.removeFromParent() }; works = [:]
        Art.prepare(["troops", "machines", "riders", "crowd", "weapons", "effects"] + (HeroArt.cast(b).isEmpty ? [] : ["heroes1", "heroes2"]) + Troop.beasts.filter { t in b.fighters.contains { $0.troop == t } || HeroArt.cast(b).contains { $0.troop == t } }.map(\.rawValue), isNight: isNight)
        build()
        crowd.hide(true)
        dressFight()
        mark()
        drawAhead(b)
    }
    /// Everything this battle may show, beside the main thread, before it is needed.
    private func drawAhead(_ b: Battle) {
        guard isPatient, let f = fight else { return }
        let s = sharpness, night = isNight
        func want(_ key: String, _ make: @escaping @Sendable () -> Picture) { if textures[key] == nil { ask(key, make) } }
        let sides = (Troop.allCases + Troop.beasts).filter { t in b.setup.army[t] > 0 || b.left[t] > 0 || b.fighters.contains { $0.troop == t } }.map { ($0, f.isFoe) } + (Troop.allCases + [.car]).filter { t in b.guards.contains { $0.troop == t } }.map { ($0, !f.isFoe) } + HeroArt.cast(b).map { ($0.troop, f.isFoe != $0.isGuard) }
        for (t, foe) in sides {
            let isRendered = Art.isRendered(t), blows = isRendered ? Set((0..<max(1, TroopArt.beat(t) + 8)).compactMap { TroopArt.strikeFrame(since: $0, beat: TroopArt.beat(t)) } + [2]).sorted() : [0]
            for isAway in isRendered ? [false, true] : [false] { for (pose, frames) in [(TroopArt.Pose.stand, [0]), (.step, isRendered ? Array(0..<8) : [0]), (.strike, blows)] { for frame in frames { let p = posture(t, pose, frame, isAway, foe); want(p.key, p.make) } } }
        }
        for size in Set(f.pieces.map(\.kind.size)).sorted() { want("rubble \(size)") { BuildingArt.rubble(size, scale: s, isNight: night) } }
        for k in [Battle.Shot.Kind.arrow, .boulder, .lance, .stone, .storm, .bullet, .rocket, .spark, .shell, .flak, .missile, .bomb, .ray, .mine] { want("shot \(k)") { Self.shot(k, scale: s, isNight: night) } }
        for name in ["fx.puff0", "fx.puff1", "fx.block", "fx.coin", "fx.flash", "fx.muzzle", "fx.ring", "fx.spark", "fx.stone", "shot.spark"] where Art.has(name) { want(name) { Art.picture(name, scale: s, isNight: night) ?? .missing } }
        if !HeroArt.cast(b).isEmpty { for name in Powers.names { want(name) { Powers.picture(name, scale: s) ?? .missing } } }
    }
    static let crownHigh = 82.0
    /// How much higher each crown hangs, so that none covers another where heroes stand close. The first keeps its place.
    static func lifts(_ feet: [CGPoint]) -> [Double] {
        var placed: [CGPoint] = []
        return feet.map { p in
            var y = p.y
            while let under = placed.filter({ abs($0.x - p.x) < 30 && abs($0.y - y) < 20 }).map(\.y).max() { y = under + 20 }
            placed.append(CGPoint(x: p.x, y: y))
            return y - p.y
        }
    }
    /// A ring at the feet and a crown over the head, so that a hero is found at once in a crowd.
    private static func crown(_ node: SKSpriteNode, isFoe: Bool) {
        let gold = isFoe ? NSColor(srgbRed: 1, green: 0.42, blue: 0.32, alpha: 1) : NSColor(srgbRed: 1, green: 0.82, blue: 0.3, alpha: 1), ink = NSColor(white: 0.08, alpha: 0.9)
        for (w, c, line) in [(44.0, ink, 5.0), (44, gold, 2.5)] {
            let ring = SKShapeNode(ellipseOf: CGSize(width: w, height: w / 2))
            ring.strokeColor = c; ring.fillColor = line < 3 ? gold.withAlphaComponent(0.22) : .clear; ring.lineWidth = line; ring.zPosition = line < 3 ? -0.5 : -0.6
            node.addChild(ring)
        }
        let p = CGMutablePath()
        p.addLines(between: [(-8, 0), (-9, 9), (-4, 5), (0, 11), (4, 5), (9, 9), (8, 0)].map { CGPoint(x: $0.0, y: $0.1) }); p.closeSubpath()
        let top = SKShapeNode(path: p)
        top.fillColor = gold; top.strokeColor = ink; top.lineWidth = 1.5; top.lineJoin = .round; top.position = CGPoint(x: 0, y: crownHigh); top.setScale(1.5); top.name = "crown"
        // Seen over walls and houses, as the bars are
        top.zPosition = 5400
        node.addChild(top)
    }
    private func resting(_ name: String) -> (key: String, make: @Sendable () -> Picture) {
        let s = sharpness, night = isNight
        return ("rest \(name)", { Art.picture(name, scale: s, isNight: night) ?? .missing })
    }
    private func posture(_ t: Troop, _ pose: TroopArt.Pose, _ frame: Int, _ isAway: Bool, _ foe: Bool) -> (key: String, make: @Sendable () -> Picture) {
        let s = sharpness, night = isNight
        return ("troop \(t) \(pose) \(frame) \(isAway) \(foe)", { TroopArt.picture(t, pose, frame: frame, isAway: isAway, isFoe: foe, scale: s, isNight: night) })
    }
    func end() {
        action.removeAllChildren()
        blasts.clear()
        fight = nil
        crowd.hide(!isAlive)
    }
    func showBorder(_ on: Bool) { guard fight != nil, fight!.showsBorder != on else { return }; fight!.showsBorder = on; mark() }
    private func dressFight() {
        guard var f = fight else { return }
        action.removeAllChildren()
        f.houses = []; f.health = f.pieces.map { _ in -1 }; f.bars = f.pieces.map { _ in nil }; f.fighters = []; f.shots = []; f.rays = [:]; f.circles = []
        fight = f
        for n in f.pieces.indices { fight!.houses.append(nil); setPiece(n) }
    }
    private func setPiece(_ n: Int) {
        guard let f = fight else { return }
        f.houses[n]?.removeFromParent()
        let p = f.pieces[n], node: SKSpriteNode
        if p.kind == .wall {
            guard f.up[n] else { fight!.houses[n] = nil; return }
            node = wall(p.level, look.turn.four(Self.mask(p.at, f.walls.contains)), isLive: p.isLive)
        } else if p.kind == .mine, !f.up[n] || look.isFoe {
            // The other clan's mines are not to be seen, and one that went off is gone
            fight!.houses[n] = nil; return
        } else if f.up[n] { node = house(p.kind, p.level) } else { let s = sharpness, night = isNight; node = sprite("rubble \(p.kind.size)") { BuildingArt.rubble(p.kind.size, scale: s, isNight: night) } }
        let at = look.turn.spot(p.at, size: p.kind.size)
        node.position = corner(at)
        node.zPosition = f.up[n] ? Self.z(p.kind, at) : -820
        action.addChild(node)
        fight!.houses[n] = node
    }
    func happen(_ events: [Battle.Event], _ b: Battle) {
        guard fight != nil else { return }
        blasts.happen(events, b, isCalm: isCalm())
        var isChanged = false
        for e in events {
            switch e {
            case .fell(let n):
                fight!.up[n] = false
                fight!.bars[n]?.removeFromParent(); fight!.bars[n] = nil
                fight!.rays[n]?.removeFromParent(); fight!.rays[n] = nil
                let p = fight!.pieces[n]
                if p.kind == .wall { fight!.walls.remove(p.at) }
                setPiece(n)
                if p.kind == .wall { for m in fight!.pieces.indices where fight!.pieces[m].kind == .wall && fight!.up[m] && abs(fight!.pieces[m].at.x - p.at.x) + abs(fight!.pieces[m].at.y - p.at.y) == 1 { setPiece(m) } } else { isChanged = true }
            default: break
            }
        }
        if isChanged, look.showsReach { mark() }
    }
    /// Everything at its place between two steps. `before`: where the fighters stood one step ago.
    func draw(_ b: Battle, before: [CGPoint], part: Double) {
        guard fight != nil else { return }
        for n in b.pieces.indices where b.pieces[n].health != fight!.health[n] {
            fight!.health[n] = b.pieces[n].health
            let p = b.pieces[n]
            guard p.isUp, p.health < p.most else { continue }
            if fight!.bars[n] == nil {
                let w = p.kind == .wall ? 24.0 : 20 + Double(p.kind.size) * 14, back = SKSpriteNode(color: NSColor(white: 0.05, alpha: 0.85), size: CGSize(width: w + 3, height: 7)), bar = SKSpriteNode(color: NSColor(srgbRed: 1, green: 0.78, blue: 0.3, alpha: 1), size: CGSize(width: w, height: 4))
                back.position = seen(Double(p.at.x) + Double(p.kind.size) / 2, Double(p.at.y) + Double(p.kind.size) / 2, p.kind == .wall ? 0.9 : p.kind == .keep ? 4 : 2.3); back.zPosition = 5500
                bar.anchorPoint = CGPoint(x: 0, y: 0.5); bar.position = CGPoint(x: -w / 2, y: 0); bar.zPosition = 1
                back.addChild(bar); action.addChild(back); fight!.bars[n] = back
            }
            fight!.bars[n]!.children[0].xScale = max(0.02, Double(p.health) / Double(p.most))
        }
        let s = sharpness, night = isNight, isStill = isCalm(), turn = look.turn, posts = b.guards.count
        // The guard first, as its number never changes, then whoever landed
        for n in 0..<(posts + b.fighters.count) {
            let isGuard = n < posts, f = isGuard ? b.guards[n] : b.fighters[n - posts], foe = fight!.isFoe != isGuard
            if n >= fight!.fighters.count {
                let node = SKSpriteNode(), back = SKSpriteNode(color: NSColor(white: 0.05, alpha: 0.85), size: CGSize(width: 24, height: 5)), bar = SKSpriteNode(color: foe ? NSColor(srgbRed: 1, green: 0.45, blue: 0.36, alpha: 1) : NSColor(srgbRed: 0.5, green: 0.95, blue: 0.6, alpha: 1), size: CGSize(width: 22, height: 3))
                bar.anchorPoint = CGPoint(x: 0, y: 0.5); bar.position = CGPoint(x: -11, y: 0); bar.zPosition = 1; back.addChild(bar); back.isHidden = true
                back.setScale(1); back.xScale = TroopArt.bar(f.troop).wide
                if f.troop.isHero { Self.crown(node, isFoe: foe) }
                action.addChild(node); action.addChild(back)
                fight!.fighters.append(Fighter(node: node, bar: bar, back: back))
            }
            guard f.isUp || TroopArt.rest(f, in: b, isAway: fight!.fighters[n].isAway, isFoe: foe) != nil else { if !fight!.fighters[n].isGone { fight!.fighters[n].isGone = true; fight!.fighters[n].node.removeFromParent(); fight!.fighters[n].back.removeFromParent() }; continue }
            var d = fight!.fighters[n]
            if d.isGone { continue }
            let now = CGPoint(x: Double(f.x) / 1000, y: Double(f.y) / 1000), old = n < before.count ? before[n] : now
            let x = old.x + (now.x - old.x) * part, y = old.y + (now.y - old.y) * part, ground = seen(x, y, f.troop.flies ? 0.7 : 0), around = Double(n) * 2.4, wide = 5 + Double(n % 5) * 3.5, at = CGPoint(x: ground.x + cos(around) * wide, y: ground.y + sin(around) * wide / 2)
            // Many stand on the same spot in the rules; drawn a little apart, each can be seen
            let (lookX, lookY) = turn.direction(Double(f.lookX - f.x), Double(f.lookY - f.y)), (seenX, seenY) = turn.point(x, y)
            let isRendered = Art.isRendered(f.troop), right = lookX - lookY, down = lookX + lookY
            if isRendered, f.isUp, abs(down) > 60 { d.isAway = down < 0 }
            if let old = d.seen { d.walked += hypot(x - old.x, y - old.y) }
            d.seen = CGPoint(x: x, y: y)
            let isStep = isRendered ? f.isMoving : f.isMoving && (b.step + n) / (f.troop == .owl ? 4 : 3) % 2 == 0 || f.troop == .owl && (b.step + n) / 5 % 2 == 0
            let since = b.step - f.struck, blow = isRendered ? TroopArt.strikeFrame(since: since, beat: TroopArt.beat(f.troop)) : nil
            let pose: TroopArt.Pose = isStill ? .stand : since < 6 ? .strike : isStep ? .step : blow != nil ? .strike : .stand
            // Two steps of the feet for 0.72 squares, so that they do not slide
            let frame = !isRendered || pose == .stand ? 0 : pose == .strike ? blow ?? 2 : (Int(d.walked / 0.72 * 8) + n) % 8, isAway = d.isAway, rest = TroopArt.rest(f, in: b, isAway: isAway, isFoe: foe), key = rest == nil ? (pose.rawValue * 8 + frame) * 2 + (isAway ? 1 : 0) : (f.isUp ? 900 : 902) + (isAway ? 1 : 0)
            if d.pose != key { let p = rest.map(resting) ?? posture(f.troop, pose, frame, isAway, foe); if isReady(p.key, p.make) { dress(d.node, p.key, p.make); d.pose = key } }
            if f.troop.isHero, !f.isUp { d.node.removeAllChildren() }
            d.node.position = at
            d.node.zPosition = (f.troop.flies && f.isUp ? 4000 : f.isUp ? 5 : 1) + (seenX + seenY) * 10 - sin(around) * wide / 32 * 10
            // Stone has no knees: it rocks from one foot to the other
            d.node.zRotation = rest != nil && f.isUp && f.isMoving && !isStill ? sin(d.walked / 0.72 * 2 * .pi) * 0.06 : 0
            if abs(right) > 60 { d.node.xScale = right < 0 ? -1 : 1 }
            d.back.isHidden = f.health == f.most || !f.isUp
            if f.health != f.most { d.back.position = CGPoint(x: at.x, y: at.y + TroopArt.bar(f.troop).high); d.back.zPosition = 5400; d.bar.xScale = max(0.02, Double(f.health) / Double(f.most)) }
            fight!.fighters[n] = d
        }
        let crowned = fight!.fighters.compactMap { d in d.isGone ? nil : d.node.childNode(withName: "crown").map { (d.node.position, $0) } }
        for ((_, top), lift) in zip(crowned, Self.lifts(crowned.map(\.0))) { top.position.y += (Self.crownHigh + lift - top.position.y) * (isStill ? 1 : 0.5) }
        blasts.draw(b, before: before, part: part, isCalm: isStill)
        // What flies through the air
        for n in b.shots.indices {
            if n >= fight!.shots.count { let node = SKSpriteNode(); action.addChild(node); fight!.shots.append(node) }
            let h = b.shots[n], node = fight!.shots[n], t = min(1, max(0, (Double(b.step - h.start) + part) / Double(max(1, h.end - h.start))))
            let from = seen(Double(h.fromX) / 1000, Double(h.fromY) / 1000, h.isAttack || h.isFight ? 0.7 : Self.mouth(h.kind)), ground = seen(Double(h.toX) / 1000, Double(h.toY) / 1000, h.kind == .lance || h.kind == .stone || h.kind == .storm ? 0.9 : 0.3)
            // What is made for flyers meets them where they are seen
            let to = h.target >= 0 && (h.isFight || (h.kind == .flak || h.kind == .missile) && !h.isAttack) ? fight!.fighters[h.isAttack ? h.target : posts + h.target].node.position : ground
            let high = Self.arc(h.kind), flat = CGPoint(x: from.x + (to.x - from.x) * t, y: from.y + (to.y - from.y) * t), at = CGPoint(x: flat.x, y: flat.y + sin(t * .pi) * high)
            dress(node, "shot \(h.kind)") { Self.shot(h.kind, scale: s, isNight: night) }
            node.isHidden = false; node.xScale = 1; node.alpha = 1
            if h.kind == .ray {
                // All of it at once, and gone in a moment
                node.position = CGPoint(x: (from.x + to.x) / 2, y: (from.y + to.y) / 2); node.zPosition = 5250; node.zRotation = atan2(to.y - from.y, to.x - from.x)
                node.size.width = hypot(to.x - from.x, to.y - from.y); node.yScale = 1 - t * 0.6; node.alpha = 1 - t * 0.5
                continue
            }
            node.position = at; node.zPosition = 5300
            node.zRotation = h.kind == .boulder || h.kind == .stone ? t * 7 : atan2(to.y - from.y + cos(t * .pi) * high * .pi, to.x - from.x)
            // Its lit side stays above, also on the way to the left
            node.yScale = h.kind != .boulder && h.kind != .stone && to.x < from.x ? -1 : 1
        }
        for n in b.shots.count..<max(b.shots.count, fight!.shots.count) { fight!.shots[n].isHidden = true }
        // Rays
        for n in b.pieces.indices where b.pieces[n].kind == .sunglass {
            let p = b.pieces[n]
            guard p.isUp, let t = p.aims, b.fighters[t].isUp else { fight!.rays[n]?.isHidden = true; continue }
            if fight!.rays[n] == nil { let r = SKSpriteNode(color: NSColor(srgbRed: 1, green: 0.9, blue: 0.5, alpha: 1), size: CGSize(width: 1, height: 1)); r.anchorPoint = CGPoint(x: 0, y: 0.5); r.zPosition = 5250; action.addChild(r); fight!.rays[n] = r }
            let r = fight!.rays[n]!, a = seen(Double(p.at.x) + 1, Double(p.at.y) + 1, 1.86), at = fight!.fighters[posts + t].node.position, to = CGPoint(x: at.x, y: at.y + 14)
            r.isHidden = false; r.position = a; r.zRotation = atan2(to.y - a.y, to.x - a.x); r.size = CGSize(width: hypot(to.x - a.x, to.y - a.y), height: 1.5 + p.glow * 6); r.alpha = 0.55 + p.glow * 0.4
        }
        // Helps on the ground
        while fight!.circles.count > b.circles.count { fight!.circles.removeLast().removeFromParent() }
        for (n, c) in b.circles.enumerated() {
            if n >= fight!.circles.count { let node = SKShapeNode(); node.lineWidth = 3; action.addChild(node); fight!.circles.append(node) }
            let k = c.help == .balm ? NSColor(srgbRed: 0.55, green: 0.95, blue: 0.45, alpha: 1) : c.help == .ward ? NSColor(srgbRed: 0.45, green: 0.75, blue: 1, alpha: 1) : NSColor(srgbRed: 0.8, green: 0.6, blue: 0.35, alpha: 1), node = fight!.circles[n]
            node.path = circle(Double(c.x) / 1000, Double(c.y) / 1000, c.help.radius, isDashed: c.help == .ward); node.strokeColor = k; node.fillColor = k.withAlphaComponent(0.22); node.zPosition = -815
        }
    }
    private static func arc(_ k: Battle.Shot.Kind) -> Double { switch k { case .boulder: 110; case .bomb: 150; case .stone: 26; case .arrow: 14; default: 0 } }
    /// How high a defence lets it go.
    private static func mouth(_ k: Battle.Shot.Kind) -> Double { switch k { case .arrow: 1.8; case .boulder: 2; case .lance, .bomb: 1.5; case .flak, .missile: 1.3; case .ray: 1; default: 0.7 } }
    private nonisolated static func shot(_ k: Battle.Shot.Kind, scale: Double, isNight: Bool) -> Picture {
        let name = switch k { case .flak, .bomb, .mine: "shell"; case .missile: "rocket"; default: "\(k)" }
        return Art.picture("shot.\(name)", scale: scale, isNight: isNight) ?? Picture.draw(CGRect(x: -22, y: -11, width: 44, height: 22), scale: scale, isNight: isNight) { g in
            func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
            switch k {
            case .arrow, .bullet: g.line([at(-9, 0), at(8, 0)], rgb(0x5A4028), 1.8); g.fill([at(7, 2.6), at(13, 0), at(7, -2.6)], rgb(0xE8ECF0)); g.fill([at(-11, 2.6), at(-6, 0), at(-11, -2.6)], rgb(0xF4EDDC))
            case .boulder, .shell, .flak, .bomb, .mine: g.oval(at(0, 0), 9, 8.6, rgb(0xAFA99C)); g.oval(at(-2.6, 2.6), 4, 3.2, rgb(0xDCD8CE))
            case .lance, .rocket, .missile: g.line([at(-19, 0), at(12, 0)], rgb(0x5A4028), 3.4); g.fill([at(10, 5), at(21, 0), at(10, -5)], rgb(0xE8ECF0)); g.fill([at(-21, 5), at(-13, 0), at(-21, -5)], BuildingArt.clan)
            case .stone: g.oval(at(0, 0), 3.4, 3.2, rgb(0x8A857A))
            // Its ends go to the edges of the picture, which is drawn out to the whole length
            case .ray: g.line([at(-22, 0), at(22, 0)], RGB(0.75, 0.35, 1), 7, lit: true); g.line([at(-22, 0), at(22, 0)], RGB(1, 0.92, 1), 3, lit: true)
            case .storm, .spark: g.line([at(-16, 2), at(-5, -4), at(0, 4), at(15, -2)], rgb(0xFFF5A8), 3.2, lit: true); g.line([at(-16, 2), at(-5, -4), at(0, 4), at(15, -2)], RGB(1, 1, 1), 1.2, lit: true)
            }
        }
    }
}

/// A place VoiceOver can go to and press.
struct FieldPlace: Equatable { let id: String, words: String, x: Double, y: Double, size: Double; var isOn = true }

/// The field in the window: camera, mouse, trackpad, keys and VoiceOver. What a click means is the model's business.
@MainActor final class FieldView: SKView {
    let field = FieldScene()
    enum Press { case pan, hold }
    enum Key { case arrow(Int, Int), enter, tab(Int), number(Int), space, escape, delete }
    var onPress: ((Double, Double) -> Press)?, onDrag: ((Double, Double) -> Void)?, onRelease: ((Double, Double, Bool) -> Void)?, onHover: ((Double, Double) -> Void)?
    var onKey: ((Key) -> Bool)?
    /// Arrows move through cards or time just now, not over the field.
    var takesRows: () -> Bool = { false }
    var places: () -> [FieldPlace] = { [] }, onPlace: ((String) -> Void)?, title: () -> String = { "Field" }
    private var hasOwnView = false, from: NSPoint?, isPan = false, hasMoved = false, elements: [String: FieldElement] = [:]
    private var awakeUntil = 0.0, held: NSPoint?, following: Timer?
    /// Something moves, so frames are needed all the time.
    var isBusy = false { didSet { if isBusy { wake() } } }
    /// People walk about: frames all the time, but only half as many.
    var isAlive = false { didSet { field.isAlive = isAlive; if isAlive { wake() } } }

    override init(frame: NSRect) {
        super.init(frame: frame)
        ignoresSiblingOrder = true
        preferredFramesPerSecond = 60
        presentScene(field)
        field.onGround = { [weak self] in self?.wake() }
        field.onLight = { [weak self] in if let self, self.window != nil, !self.field.isCalm() { self.fade() } }
        field.onTurnable = { [weak self] in if let self, let l = self.awaited { self.show(l) } }
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .activeInKeyWindow, .inVisibleRect], owner: self))
        isPaused = true
    }
    required init?(coder: NSCoder) { fatalError() }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    // MARK: Rest

    /// Draws for a moment. After that nothing is drawn until the next change.
    func wake(_ seconds: Double = 0.25) {
        awakeUntil = max(awakeUntil, CACurrentMediaTime() + seconds)
        if field.isPaused { field.isPaused = false }
        if isPaused { field.forgetTime(); isPaused = false }
    }
    /// Asked every second: whatever stopped the frames, they go on while something moves.
    func check() { if isBusy || isAlive, isPaused || field.isPaused { wake() } }
    #if DEBUG
    /// How many frames were drawn, for the self-test.
    private(set) var frames = 0
    #endif
    /// Asked in every frame.
    func rest() {
        #if DEBUG
        frames += 1
        #endif
        let rate = isBusy || CACurrentMediaTime() < awakeUntil ? 60 : 30
        if preferredFramesPerSecond != rate { preferredFramesPerSecond = rate }
        if !isBusy, !isAlive, CACurrentMediaTime() > awakeUntil, !isPaused { DispatchQueue.main.async { [weak self] in guard let self, !self.isBusy, !self.isAlive, CACurrentMediaTime() > self.awakeUntil else { return }; self.isPaused = true } }
    }

    func show(_ s: FieldSky) { if s != field.sky { field.sky = s; wake(1.5) } }

    // MARK: Size and sharpness

    private var pixel: Double { Double(window?.backingScaleFactor ?? 2) }
    /// The step of sharpness that is enough for this size.
    private var wanted: Double { sharpness(field.zoom) }
    private func sharpness(_ zoom: Double) -> Double { let need = zoom * pixel; return [0.7, 1, 1.4, 2, 2.8, 4, 6].first { $0 >= need * 0.98 } ?? 6 }
    /// Draws the ground of a battle that may come next, as sharp as the whole field needs it.
    func drawAhead(_ land: Land) { field.drawAhead(land, sharpness: sharpness(fitZoom(isWide: true, grown: 0))) }
    /// The whole field of a battle, or a village without the meadow round it.
    var isWide = true { didSet { if isWide != oldValue { fit() } } }
    var fitZoom: Double { fitZoom(isWide: isWide, grown: field.look.base.grown) }
    private func fitZoom(isWide: Bool, grown: Int) -> Double { let w = 256 * Double(grown), h = 128 * Double(grown); return max(0.1, isWide ? min(bounds.width / (2120 + w), bounds.height / (1130 + h)) : min(bounds.width / (1780 + w), bounds.height / (980 + h))) }
    /// The look with another turn whose pictures are still being drawn.
    private var awaited: FieldLook?
    /// The old turn already lies over the field as a picture.
    private var isCovered = false
    func show(_ look: FieldLook) {
        var look = look
        awaited = nil
        if look.turn == field.look.turn { isCovered = false } else if !field.canTurn(look, sharpness: wanted) { awaited = look; look.turn = field.look.turn } else if !isCovered, window != nil, field.laid != nil, !field.isCalm() {
            fade()
            // The picture of the old turn and the new turn are each a step of the main thread, so that neither is a long one
            if field.isPatient { isCovered = true; awaited = look; look.turn = field.look.turn; DispatchQueue.main.async { [weak self] in if let self, let l = self.awaited { self.show(l) } } }
        }
        let old = field.look.base.grown, isTurned = look.turn != field.look.turn, middle = land(field.middle)
        field.show(look, sharpness: wanted)
        if isTurned { isCovered = false }
        // The same place stays in the middle
        if isTurned, hasOwnView { field.middle = look.turn.screen(middle.0, middle.1); settle() }
        if look.base.grown != old { fit() }
        wake(); tell()
    }
    /// What was seen before lies over the field for a moment and goes.
    private func fade() {
        guard let t = texture(from: field) else { return }
        let n = SKSpriteNode(texture: t, size: bounds.size)
        n.zPosition = 20_000
        field.cover(n)
        let long = field.coverTime + 0.2
        wake(long)
        // By the clock too: without frames the fade would never end, and the old turn would stay there
        DispatchQueue.main.asyncAfter(deadline: .now() + long) { [weak self] in if n.parent != nil { n.removeFromParent(); self?.wake() } }
    }
    func tell() { NSAccessibility.post(element: self, notification: .layoutChanged) }
    /// Far enough out to see the country round the village.
    private var leastZoom: Double { fitZoom * (0.4 + 0.02 * Double(max(0, field.look.base.grown - 4))) }
    var onSight: ((CGRect) -> Void)?
    /// What can be seen, in the scene.
    private var sight: CGRect { let w = bounds.width / field.zoom, h = bounds.height / field.zoom; return CGRect(x: field.middle.x - w / 2, y: field.middle.y - h / 2, width: w, height: h) }
    private func settle() {
        field.zoom = min(max(field.zoom, leastZoom), 2.6)
        // Every corner of the land can be brought to the middle, so that nothing stays below a card or at the edge
        let more = Double(field.look.base.grown), w = 1060 + 128 * more, h = 560 + 64 * more, m = field.middle
        field.middle = CGPoint(x: min(max(m.x, -w), w), y: min(max(m.y, -500 - h), -500 + h))
        if wanted != field.sharpness { field.show(field.look, sharpness: wanted) }
        onSight?(sight)
        wake()
    }
    func fit() { hasOwnView = false; field.zoom = fitZoom; field.middle = CGPoint(x: 0, y: -500); settle() }
    func zoom(by f: Double, at p: NSPoint? = nil) {
        hasOwnView = true
        let q = p ?? NSPoint(x: bounds.midX, y: bounds.midY), before = scenePoint(q)
        field.zoom = min(max(field.zoom * f, leastZoom), 2.6)
        let after = scenePoint(q)
        field.middle = CGPoint(x: field.middle.x + before.x - after.x, y: field.middle.y + before.y - after.y)
        settle()
    }
    /// Brings a place of the field to the middle.
    func look(at x: Double, _ y: Double) { hasOwnView = true; field.middle = field.look.turn.screen(x, y); settle() }
    private func pan(_ dx: Double, _ dy: Double) { hasOwnView = true; field.middle = CGPoint(x: field.middle.x - dx / field.zoom, y: field.middle.y - dy / field.zoom); settle() }
    /// Moves the view just enough that a square can be seen.
    func reveal(_ s: Spot) {
        let p = field.look.turn.screen(Double(s.x) + 0.5, Double(s.y) + 0.5), w = bounds.width / 2 / field.zoom - 90, h = bounds.height / 2 / field.zoom - 90, m = field.middle
        guard w > 0, h > 0 else { return }
        let n = CGPoint(x: min(max(m.x, p.x - w), p.x + w), y: min(max(m.y, p.y - h), p.y + h))
        if n != m { field.middle = n; settle() }
    }
    override func setFrameSize(_ s: NSSize) { super.setFrameSize(s); if !hasOwnView { field.zoom = fitZoom; field.middle = CGPoint(x: 0, y: -500) }; settle() }
    override func viewDidMoveToWindow() { super.viewDidMoveToWindow(); watchCalm(window != nil); if window != nil { settle() } }
    /// Reduce Motion was switched on or off.
    var onCalm: (() -> Void)?
    private(set) var calmWatch: NSObjectProtocol?
    var calmNews = NSWorkspace.shared.notificationCenter
    private func watchCalm(_ on: Bool) {
        let c = calmNews
        if let w = calmWatch { c.removeObserver(w); calmWatch = nil }
        guard on else { return }
        calmWatch = c.addObserver(forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated {
            guard let self else { return }
            if self.isAlive, self.field.isCalm() { self.isAlive = false; self.wake() }
            self.onCalm?()
        } }
    }
    override func viewDidChangeBackingProperties() { super.viewDidChangeBackingProperties(); settle() }

    private func scenePoint(_ p: NSPoint) -> CGPoint { CGPoint(x: field.middle.x + (p.x - bounds.midX) / field.zoom, y: field.middle.y + (p.y - bounds.midY) / field.zoom) }
    private func land(_ p: CGPoint) -> (Double, Double) { let g = Iso.ground(p); return field.look.turn.back.point(g.x, g.y) }
    func ground(_ p: NSPoint) -> (Double, Double) { land(scenePoint(p)) }
    func viewPoint(_ x: Double, _ y: Double, _ z: Double = 0) -> NSPoint { let p = field.look.turn.screen(x, y, z); return NSPoint(x: bounds.midX + (p.x - field.middle.x) * field.zoom, y: bounds.midY + (p.y - field.middle.y) * field.zoom) }

    // MARK: Mouse and trackpad

    private func place(_ e: NSEvent) -> NSPoint { convert(e.locationInWindow, from: nil) }
    override func mouseDown(with e: NSEvent) {
        window?.makeFirstResponder(self)
        let p = place(e), g = ground(p)
        from = p; hasMoved = false
        isPan = onPress?(g.0, g.1) ?? .pan == .pan
    }
    override func mouseDragged(with e: NSEvent) {
        guard let f = from else { return }
        let p = place(e)
        if !hasMoved, hypot(p.x - f.x, p.y - f.y) < 4 { return }
        hasMoved = true
        if isPan { pan(p.x - f.x, p.y - f.y); from = p } else { let g = ground(p); onDrag?(g.0, g.1); follow(p) }
    }
    /// While something is dragged near the edge, the view goes on that way.
    private func follow(_ p: NSPoint) {
        held = p
        guard edge(p) != .zero else { stopFollowing(); return }
        guard following == nil else { return }
        let t = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] _ in MainActor.assumeIsolated {
            guard let self, self.from != nil, let p = self.held, self.window != nil else { self?.stopFollowing(); return }
            let d = self.edge(p)
            guard d != .zero else { self.stopFollowing(); return }
            self.pan(-d.width * 9, -d.height * 9)
            let g = self.ground(p); self.onDrag?(g.0, g.1)
        } }
        RunLoop.main.add(t, forMode: .common)
        following = t
    }
    private func stopFollowing() { following?.invalidate(); following = nil }
    /// How far into the strip along the edge, from -1 to 1 each way.
    func edge(_ p: NSPoint) -> CGSize {
        let wide = 42.0
        func part(_ v: Double, _ all: Double) -> Double { v < wide ? max(-1, (v - wide) / wide) : v > all - wide ? min(1, (v - all + wide) / wide) : 0 }
        return CGSize(width: part(p.x, bounds.width), height: part(p.y, bounds.height))
    }
    override func otherMouseDown(with e: NSEvent) { from = place(e) }
    override func otherMouseDragged(with e: NSEvent) { guard let f = from else { return }; let p = place(e); pan(p.x - f.x, p.y - f.y); from = p }
    override func otherMouseUp(with e: NSEvent) { from = nil }
    override func mouseUp(with e: NSEvent) { stopFollowing(); guard from != nil else { return }; let g = ground(place(e)); from = nil; onRelease?(g.0, g.1, !hasMoved) }
    override func rightMouseDown(with e: NSEvent) { from = place(e) }
    override func rightMouseDragged(with e: NSEvent) { guard let f = from else { return }; let p = place(e); pan(p.x - f.x, p.y - f.y); from = p }
    override func rightMouseUp(with e: NSEvent) { from = nil }
    override func mouseMoved(with e: NSEvent) { let g = ground(place(e)); onHover?(g.0, g.1) }
    override func scrollWheel(with e: NSEvent) {
        if e.hasPreciseScrollingDeltas, !e.modifierFlags.contains(.command) { pan(e.scrollingDeltaX, -e.scrollingDeltaY) } else { zoom(by: exp(max(-4, min(4, e.scrollingDeltaY)) * (e.hasPreciseScrollingDeltas ? 0.02 : 0.08)), at: place(e)) }
    }
    override func magnify(with e: NSEvent) { zoom(by: 1 + e.magnification, at: place(e)) }
    /// A quarter turn is wanted: 1 clockwise, -1 the other way.
    var onTurn: ((Int) -> Void)?
    private var twist = 0.0, hasTurned = false
    override func rotate(with e: NSEvent) { twist(e.rotation, isNew: e.phase == .began) }
    /// One quarter for each gesture, and only when it is clearly meant. Degrees count against the clock.
    func twist(_ degrees: Float, isNew: Bool) {
        if isNew { twist = 0; hasTurned = false }
        twist += Double(degrees)
        guard !hasTurned, abs(twist) > 20 else { return }
        hasTurned = true
        onTurn?(twist > 0 ? -1 : 1)
    }

    // MARK: Keys

    override func keyDown(with e: NSEvent) {
        guard e.modifierFlags.intersection([.command, .control, .option]).isEmpty else { super.keyDown(with: e); return }
        let key: Key? = switch e.keyCode {
        case 123: .arrow(-1, 0); case 124: .arrow(1, 0); case 125: .arrow(0, 1); case 126: .arrow(0, -1)
        case 36, 76: .enter; case 48: .tab(e.modifierFlags.contains(.shift) ? -1 : 1); case 49: .space; case 53: .escape; case 51, 117: .delete
        default: switch e.charactersIgnoringModifiers ?? "" {
        case let c where c.count == 1 && "123456789".contains(c): .number(Int(c)!)
        case "0": .number(10); case "-": .number(11)
        case "+", "=": { zoom(by: 1.25); return nil }(); case "_": { zoom(by: 0.8); return nil }()
        default: nil
        } }
        // Arrows go over the screen
        if case .arrow(let x, let y)? = key { let d = field.look.turn.back.direction(x, y), isList = takesRows(); if onKey?(isList ? .arrow(x, y) : .arrow(d.0, d.1)) == true { return } } else if let key, onKey?(key) == true { return }
        if key == nil, ["+", "=", "_"].contains(e.charactersIgnoringModifiers ?? "") { return }
        super.keyDown(with: e)
    }

    // MARK: VoiceOver

    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .group }
    override func accessibilityLabel() -> String? { title() }
    override func accessibilityChildren() -> [Any]? {
        places().map { p in
            let e = elements[p.id] ?? FieldElement(self, p.id)
            elements[p.id] = e
            e.setAccessibilityLabel(p.words)
            e.setAccessibilityEnabled(p.isOn)
            return e
        }
    }
    fileprivate func frame(_ id: String) -> NSRect {
        guard let window, let p = places().first(where: { $0.id == id }) else { return .zero }
        let m = viewPoint(p.x, p.y), w = p.size * 64 * field.zoom, r = NSRect(x: m.x - w / 2, y: m.y - w / 4, width: w, height: w / 2 + 20 * field.zoom)
        return window.convertToScreen(convert(r, to: nil))
    }
    fileprivate func press(_ id: String) -> Bool { guard places().contains(where: { $0.id == id && $0.isOn }) else { return false }; onPlace?(id); return true }
}

final class FieldElement: NSAccessibilityElement {
    private weak var field: FieldView?
    let id: String
    init(_ f: FieldView, _ id: String) { field = f; self.id = id; super.init(); setAccessibilityRole(.button); setAccessibilityParent(f) }
    /// AppKit asks on the main thread.
    override func accessibilityFrame() -> NSRect { let f = field, id = id; return MainActor.assumeIsolated { f?.frame(id) ?? .zero } }
    override func accessibilityPerformPress() -> Bool { let f = field, id = id; return MainActor.assumeIsolated { f?.press(id) ?? false } }
}
