import KeepCore
import KeepView
import SpriteKit
import os

/// What a season makes of the pictures that are there: fresh grass and blossom, golden leaves, or snow by the light from above. Summer is as they were drawn.
/// Every picture of the field passes `painted` where it is made, which in the window is never the main thread, and is kept as it comes out.
enum Seasons {
    /// Only the vale has seasons. Other lands keep their own look.
    static func seen(_ l: Land, _ s: Season) -> Season { l == .vale ? s : .summer }
    enum Part: Equatable { case ground, tile, path, leaves(Int), low, house, field, wall }
    private static let kinds = Set(Kind.allCases.map { "\($0)" })
    /// What a picture shows; nil for whatever has no season, such as people and smoke.
    static func part(_ key: String) -> Part? {
        let w = key.split(separator: " "), first = w.first.map(String.init) ?? ""
        switch first {
        case "land": return .ground
        case "paths": return .path
        case "ground": return .tile
        case "wall", "fence": return .wall
        case "scaffold": return .house
        case "thing":
            let n = w.count > 2 ? Int(w[2]) ?? 0 : 0
            switch w[1] { case "oak": return .leaves(n); case "birch": return .leaves(3 + n); case "bush": return .leaves(6); default: return .low }
        default:
            if first.hasPrefix("farm") { return .field }
            if first.hasPrefix("bridge") || first.hasPrefix("railbridge") { return .wall }
            return kinds.contains(first) ? .house : nil
        }
    }

    typealias F3 = SIMD3<Float>
    private static let dark = F3(0.06, 0.09, 0.24)
    private static func smooth(_ a: Float, _ b: Float, _ x: Float) -> Float { let t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t) }
    private static func mix(_ a: F3, _ b: F3, _ t: Float) -> F3 { a + (b - a) * t }
    private static func hash(_ x: Int32, _ y: Int32) -> Float { var v = UInt32(bitPattern: x &* 374761393 &+ y &* 668265263); v = (v ^ (v >> 13)) &* 1274126177; return Float((v ^ (v >> 16)) & 0xFFFFFF) / 16777216 }
    private static func noise(_ x: Float, _ y: Float) -> Float {
        let a = x.rounded(.down), b = y.rounded(.down), f = x - a, g = y - b, u = f * f * (3 - 2 * f), v = g * g * (3 - 2 * g), i = Int32(a), j = Int32(b)
        let p = hash(i, j), q = hash(i &+ 1, j), r = hash(i, j &+ 1), s = hash(i &+ 1, j &+ 1)
        let top = p + (q - p) * u, low = r + (s - r) * u
        return top + (low - top) * v
    }
    /// Leaves in autumn, two colours each: three oaks, three birches, the bush.
    private static let golden: [(F3, F3)] = [(F3(0.86, 0.36, 0.1), F3(0.98, 0.6, 0.16)), (F3(0.9, 0.52, 0.1), F3(1, 0.76, 0.2)), (F3(0.7, 0.17, 0.1), F3(0.93, 0.4, 0.14)), (F3(0.95, 0.66, 0.14), F3(1, 0.86, 0.3)), (F3(0.9, 0.55, 0.12), F3(1, 0.78, 0.22)), (F3(0.96, 0.72, 0.18), F3(1, 0.88, 0.36)), (F3(0.74, 0.25, 0.12), F3(0.92, 0.5, 0.18))]
    private static let blossom: [F3] = [F3(1, 0.72, 0.82), F3(1, 0.93, 0.94), F3(0.98, 0.64, 0.77), F3(0.97, 0.98, 0.86), F3(1, 0.9, 0.93), F3(0.95, 0.97, 0.84), F3(1, 0.76, 0.86)]
    private static let flowers: [F3] = [F3(1, 1, 0.97), F3(1, 0.86, 0.26), F3(1, 0.66, 0.8), F3(0.74, 0.62, 0.96)]

    private static let tops = OSAllocatedUnfairLock(initialState: [String: CGPoint]())
    /// The highest point of a building, where its smoke rises.
    static func top(_ key: String) -> CGPoint? { tops.withLock { $0[key] } }

    static func painted(_ p: Picture, _ key: String, _ season: Season, isNight: Bool) -> Picture {
        guard season != .summer, let part = part(key), p.size.width > 2, let i = painted(p.image, part, season, isNight: isNight, scale: Float(p.image.width) / Float(p.size.width), key: key, anchor: p.anchor, size: p.size) else { return p }
        return Picture(image: i, size: p.size, anchor: p.anchor)
    }
    /// The plain colour of the land until its ground is there.
    static func plain(_ k: RGB, _ season: Season) -> RGB { season == .winter ? k * 0.1 + RGB(0.8, 0.86, 0.94) * 0.9 : k }
    static func painted(_ image: CGImage?, paths season: Season, isNight: Bool) -> CGImage? {
        guard let image, season != .summer else { return image }
        return painted(image, .path, season, isNight: isNight, scale: 1, key: "", anchor: .zero, size: .zero) ?? image
    }
    private static func painted(_ image: CGImage, _ part: Part, _ season: Season, isNight: Bool, scale: Float, key: String, anchor: CGPoint, size: CGSize) -> CGImage? {
        let w = image.width, h = image.height, row = w * 4
        guard let to = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: row, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue), let data = to.data else { return nil }
        to.setBlendMode(.copy); to.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        nonisolated(unsafe) let c = data.assumingMemoryBound(to: UInt8.self)
        /// The colour by day, without what the night laid over it.
        @Sendable func day(_ i: Int) -> F3 {
            let k = F3(Float(c[i]), Float(c[i + 1]), Float(c[i + 2])) / Float(max(1, c[i + 3]))
            return isNight ? (k - dark * 0.56) / 0.44 : k
        }
        @Sendable func light(_ k: F3) -> Float { k.x * 0.3 + k.y * 0.6 + k.z * 0.1 }
        let isWinter = season == .winter, isLand = part == .ground || part == .tile

        // How far snow lies down from the upper edge of every column: to where the eaves throw their shade
        var depth = [Float](), first = [Int]()
        if isWinter, !isLand, part != .path {
            let most = switch part { case .house: 46 * scale; case .wall: 5 * scale; case .field: 9 * scale; case .leaves: 7 * scale; default: 4 * scale }
            let step = max(1, Int(1.5 * scale))
            first = [Int](repeating: h, count: w); var runs = [Float](repeating: 0, count: w)
            for x in 0..<w {
                guard let y = (0..<h).first(where: { c[($0 * w + x) * 4 + 3] > 225 }) else { continue }
                first[x] = y
                var near = light(day((y * w + x) * 4)), n = y + step
                while n < h, Float(n - y) < most {
                    let i = (n * w + x) * 4, l = light(day(i))
                    if c[i + 3] < 200 { break }
                    // The first shade may be that of a finial or a ridge, the next one is that of the eaves
                    if near - l > 0.14 || l < 0.13 { if part != .house || Float(n - y) > 15 * scale { break }; near = l }
                    near = near * 0.8 + l * 0.2; n += step
                }
                runs[x] = Float(n - y)
            }
            let r = max(1, Int(3 * scale))
            depth = (0..<w).map { x in var s: Float = 0, n: Float = 0; for j in max(0, x - r)...min(w - 1, x + r) where abs(first[j] - first[x]) < 5 * r { s += runs[j]; n += 1 }; return n > 0 ? s / n : 0 }
            if part == .house, let y = first.min(), y < h, let x = first.firstIndex(of: y) {
                let at = CGPoint(x: (CGFloat(x) / CGFloat(w) - anchor.x) * size.width, y: (1 - CGFloat(y) / CGFloat(h) - anchor.y) * size.height)
                tops.withLock { $0[key] = at }
            }
        }
        // How much water is near, in a coarse net: the shore freezes first. What is not in the picture counts as water, so that tiles fit together
        let cell = max(1, Int(2.5 * scale)), cw = (w + cell - 1) / cell, ch = (h + cell - 1) / cell
        var wet = [Float]()
        if isWinter, isLand {
            let one = (0..<cw * ch).map { n -> Float in
                let i = (min(h - 1, n / cw * cell + cell / 2) * w + min(w - 1, n % cw * cell + cell / 2)) * 4
                if c[i + 3] < 128 { return 1 }
                let k = day(i); return smooth(0.02, 0.1, k.z - k.x)
            }
            func blur(_ a: [Float], _ dx: Int, _ dy: Int) -> [Float] {
                (0..<cw * ch).map { n in let x = n % cw, y = n / cw; var s: Float = 0; for j in -3...3 { let p = x + j * dx, q = y + j * dy; s += p < 0 || q < 0 || p >= cw || q >= ch ? 1 : a[q * cw + p] }; return s / 7 }
            }
            wet = blur(blur(one, 1, 0), 0, 1)
        }

        let depths = depth, firsts = first, wets = wet
        @Sendable func line(_ y: Int) {
            for x in 0..<w {
                let i = (y * w + x) * 4, a = c[i + 3]
                guard a > 8 else { continue }
                var k = day(i)
                // Lamps and lit windows stay as they are
                if isNight, k.max() > 1.06 { continue }
                let px = Float(x) / scale, py = Float(y) / scale, l = light(k), green = smooth(0.03, 0.16, min(k.y - k.z * 1.1, (k.y - k.x * 0.86) * 1.6))
                // Shadows of the pictures are see-through and dark
                let solid = smooth(0.35, 0.8, Float(a) / 255)
                /// A small round dot in every cell of a net.
                func dot(_ net: Float, _ share: Float) -> (Float, Float)? {
                    let u = px / net, v = py / net * 1.5, p = Int32(u.rounded(.down)), q = Int32(v.rounded(.down)), chance = hash(p, q)
                    guard chance < share else { return nil }
                    let mx = Float(p) + 0.3 + 0.4 * hash(q &+ 91, p), my = Float(q) + 0.3 + 0.4 * hash(p &+ 17, q &+ 5), d = ((u - mx) * (u - mx) + (v - my) * (v - my)).squareRoot()
                    return d < 0.3 ? (1 - smooth(0.16, 0.3, d), hash(p &+ 7, q &+ 33)) : nil
                }
                switch season {
                case .summer: break
                case .spring:
                    if case .leaves(let n) = part {
                        let clump = noise(px / 4.5 + Float(n) * 9, py / 4.5) * 0.65 + noise(px / 1.9, py / 1.9 + 40) * 0.35
                        k *= F3(1, 1.04, 0.88)
                        k = mix(k, blossom[n] * min(1.02, 0.5 + l * 0.9), green * smooth(n < 3 || n == 6 ? 0.36 : 0.55, n < 3 || n == 6 ? 0.52 : 0.68, clump))
                    } else {
                        k = mix(k, k * F3(0.93, 1.01, 0.86), green)
                        if part == .ground, green > 0.4, let (d, which) = dot(7.5, 0.3 * smooth(0.45, 0.72, noise(px / 75, py / 50))) { k = mix(k, flowers[min(3, Int((which * 0.5 + noise(px / 120 + 50, py / 80) * 0.6) * 4))] * 0.97, d * 0.92) }
                    }
                case .autumn:
                    if case .leaves(let n) = part {
                        let t = noise(px / 6, py / 6 + Float(n) * 13), g = golden[n]
                        k = mix(k, mix(g.0, g.1, smooth(0.3, 0.7, t)) * min(1.25, 0.3 + l * 1.75), smooth(0.02, 0.3, green))
                    } else {
                        let dry = noise(px / 90 + 7, py / 60)
                        k = mix(k, k * mix(F3(1.14, 0.96, 0.72), F3(1.3, 0.95, 0.62), dry), green * 0.9)
                        if part == .ground, green > 0.25, let (d, which) = dot(5.5, 0.1 + 0.6 * smooth(0.48, 0.74, noise(px / 60 + 31, py / 40))) { let g = golden[min(5, Int(which * 6))]; k = mix(k, mix(g.0, g.1, which * 6 - (which * 6).rounded(.down)) * 0.93, d * 0.9) }
                    }
                case .winter:
                    let fine = noise(px / 3.1, py / 2.3)
                    /// Snow with the light and shade of what it lies on.
                    func snow(_ normal: Float) -> F3 { let s = min(1, max(0, 0.66 + (l / normal - 1) * 0.85)); return mix(F3(0.58, 0.69, 0.88), F3(0.97, 0.985, 1), s) }
                    if isLand {
                        let water = smooth(0.02, 0.1, k.z - k.x) * (1 - green), far = wets[min(ch - 1, y / cell) * cw + min(cw - 1, x / cell)]
                        let ice = 1 - smooth(0.8, 0.97, far + (noise(px / 7, py / 4.5) - 0.5) * 0.3)
                        let frozen = mix(mix(k, F3(0.66, 0.84, 0.94), ice * 0.82), F3(0.93, 0.98, 1), smooth(0.35, 0.5, ice) * (1 - smooth(0.5, 0.75, ice)) * 0.55)
                        let drift = noise(px / 85, py / 46) * 0.65 + noise(px / 26, py / 15 + 70) * 0.35
                        var lie: Float = part == .ground ? 0.97 - 0.34 * smooth(0.6, 0.78, drift) * smooth(0.45, 0.65, fine) : 0.94
                        if part == .tile { lie *= smooth(0, 0.5, green + (fine - 0.5) * 0.3) * 0.72 + 0.26 }
                        let white = snow(part == .ground ? 0.5 : 0.52) * (0.93 + 0.1 * smooth(0.25, 0.7, drift))
                        k = mix(mix(k, white, lie), frozen, water)
                    } else if part == .path { k = mix(k, snow(0.5), 0.34) } else {
                        let down = Float(y - firsts[x]), cap = y >= firsts[x] ? 1 - smooth(0.72, 1, down / max(1, depths[x] * (0.85 + 0.3 * fine))) : 0
                        var lie = cap * (part == .house ? 0.82 : 0.9)
                        if case .leaves = part {
                            k = mix(k, F3(l, l, l) * F3(0.82, 0.8, 0.78) + k * 0.15, green * 0.75)
                            lie = max(lie, smooth(0.4, 0.58, l * 0.75 + fine * 0.32) * 0.95)
                        } else { lie = max(lie, green * (part == .field ? 0.6 : 0.93)); if part == .field { lie = max(lie, 0.3 * smooth(0.3, 0.6, fine)) } }
                        k = mix(k, snow(part == .house || part == .wall ? 0.48 : 0.5), lie * solid)
                    }
                }
                if isNight { k = k * 0.44 + dark * 0.56 }
                let f = Float(a)
                for j in 0..<3 { c[i + j] = UInt8(min(f, max(0, k[j] * f + 0.5))) }
            }
        }
        if h * w > 400_000 { DispatchQueue.concurrentPerform(iterations: h, execute: line) } else { for y in 0..<h { line(y) } }
        return to.makeImage()
    }
}

/// What falls from the sky and drifts over the field. A few emitters before the camera, rings on the water, smoke over the houses.
@MainActor final class FieldWeather {
    enum Fall: String, CaseIterable, Sendable { case petals, leaves, rain, snow }
    struct State: Equatable { var season = Season.summer, weather = Weather.clear, moves = false, size = CGSize.zero, turn = Turn(), houses = 0, smoke: [CGPoint] = [], isReady = false }
    /// In front of the camera, and on the land.
    let air = SKNode(), land = SKNode()
    private(set) var state = State()
    private(set) var fall: Fall?
    private var falling = SKNode(), over = SKNode()
    private var pictures: [String: SKTexture] = [:], isAsked = false
    /// The pictures have come.
    var onReady: (() -> Void)?
    var isReady: Bool { !pictures.isEmpty }
    init() { air.zPosition = 4800; air.addChild(over); air.addChild(falling) }

    static func fall(_ w: Weather, _ s: Season) -> Fall? {
        switch w { case .rain, .storm: .rain; case .snow: .snow; case .mist: nil; case .clear: s == .spring ? .petals : s == .autumn ? .leaves : nil }
    }
    private nonisolated static func made() -> [String: SKTexture] {
        func blob(_ w: Double, _ h: Double, _ stops: [(CGFloat, CGFloat)]) -> SKTexture {
            SKTexture(cgImage: Picture.draw(CGRect(x: -w / 2, y: -h / 2, width: w, height: h), scale: 2, isNight: false) { g in
                g.c.scaleBy(x: w / 2, y: h / 2)
                let k = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: stops.map { CGColor(srgbRed: 1, green: 1, blue: 1, alpha: $0.1) } as CFArray, locations: stops.map(\.0))!
                g.c.drawRadialGradient(k, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 1, options: [])
            }.image)
        }
        func leaf(_ w: Double, _ h: Double) -> SKTexture {
            SKTexture(cgImage: Picture.draw(CGRect(x: -w / 2, y: -h / 2, width: w, height: h), scale: 3, isNight: false) { g in
                let p = CGMutablePath(); p.move(to: CGPoint(x: -w / 2, y: 0)); p.addQuadCurve(to: CGPoint(x: w / 2, y: 0), control: CGPoint(x: 0, y: h * 0.95)); p.addQuadCurve(to: CGPoint(x: -w / 2, y: 0), control: CGPoint(x: 0, y: -h * 0.95))
                g.c.addPath(p); g.c.setFillColor(CGColor(gray: 1, alpha: 1)); g.c.fillPath()
                g.c.setStrokeColor(CGColor(gray: 0.72, alpha: 1)); g.c.setLineWidth(0.6); g.c.move(to: CGPoint(x: -w / 2, y: 0)); g.c.addLine(to: CGPoint(x: w / 2, y: 0)); g.c.strokePath()
            }.image)
        }
        return ["snow": blob(14, 14, [(0, 1), (0.45, 0.85), (1, 0)]), "rain": blob(3, 34, [(0, 1), (1, 0)]), "ring": blob(40, 20, [(0, 0), (0.7, 0), (0.86, 1), (1, 0)]),
                "petals": leaf(8, 6), "leaves": leaf(12, 7), "soft": blob(256, 128, [(0, 0.9), (0.4, 0.5), (0.75, 0.12), (1, 0)])]
    }
    private func need(_ isPatient: Bool) {
        guard pictures.isEmpty, !isAsked else { return }
        if !isPatient { pictures = Self.made(); return }
        isAsked = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            nonisolated(unsafe) let p = Self.made()
            DispatchQueue.main.async { self?.pictures = p; self?.onReady?() }
        }
    }

    /// `moves`: without Reduce Motion and while the village lives. Otherwise only the look of the weather is there.
    func show(_ sky: FieldSky, moves: Bool, size: CGSize, look: FieldLook, isVillage: Bool, isPatient: Bool, screen: (Double, Double) -> CGPoint, houses: () -> [(CGPoint, Double)]) {
        let weather = isVillage ? sky.weather : .clear, season = Seasons.seen(look.land, look.season)
        var new = State(season: season, weather: weather, moves: moves && isVillage, size: size, turn: look.turn, houses: look.base.buildings.count)
        if new.moves || weather != .clear { need(isPatient) }
        new.isReady = isReady
        // Their highest points are known as soon as they are painted
        let chimneys = new.moves && season == .winter ? Array(houses().prefix(14)) : []
        new.smoke = chimneys.map(\.0)
        guard new != state else { return }
        let isSame = state.weather == new.weather && state.season == new.season && state.size == new.size && state.moves == new.moves && state.isReady == new.isReady
        state = new
        land.removeAllChildren()
        if !isSame {
            for n in [over, falling] { let l = n; if isPatient, new.moves { l.run(.sequence([.fadeOut(withDuration: 1.5), .removeFromParent()])) } else { l.removeFromParent() } }
            over = SKNode(); falling = SKNode(); air.addChild(over); air.addChild(falling)
            fall = new.moves && isReady ? Self.fall(weather, season) : nil
            veil(size, isPatient)
            if let fall { drop(fall, size, isPatient) }
        }
        guard new.moves, isReady else { return }
        if weather == .rain || weather == .storm { rings(look, screen) }
        for (p, z) in chimneys { smoke(p, z) }
    }
    /// The air itself: grey under rain, white in mist.
    private func veil(_ s: CGSize, _ isPatient: Bool) {
        func sheet(_ c: NSColor, _ a: CGFloat) { let n = SKSpriteNode(color: c, size: CGSize(width: 9000, height: 9000)); n.alpha = a; over.addChild(n) }
        switch state.weather {
        case .clear: break
        case .snow: sheet(NSColor(srgbRed: 0.8, green: 0.87, blue: 0.96, alpha: 1), 0.1)
        case .rain: sheet(NSColor(srgbRed: 0.2, green: 0.29, blue: 0.4, alpha: 1), 0.2)
        case .storm: sheet(NSColor(srgbRed: 0.09, green: 0.12, blue: 0.25, alpha: 1), 0.42)
        case .mist: sheet(NSColor(srgbRed: 0.87, green: 0.91, blue: 0.94, alpha: 1), 0.2)
        }
        guard isReady else { return }
        if state.weather == .mist {
            for n in 0..<6 {
                let c = SKSpriteNode(texture: pictures["soft"], size: CGSize(width: s.width * 1.1, height: s.height * 0.42)), x = (Double(n % 3) - 1) * s.width * 0.5, y = (Double(n) - 2.5) * s.height * 0.17
                c.position = CGPoint(x: x, y: y); c.alpha = 0.38; c.color = NSColor(srgbRed: 0.93, green: 0.96, blue: 0.98, alpha: 1); c.colorBlendFactor = 1
                if state.moves { let far = s.width * 0.22 * (n % 2 == 0 ? 1 : -1), a = SKAction.moveBy(x: far, y: 0, duration: 26 + Double(n) * 4); a.timingMode = .easeInEaseOut; c.run(.repeatForever(.sequence([a, a.reversed()]))) }
                over.addChild(c)
            }
        }
        // Far away and soft: it takes a third of a second to come and more than one to go
        if state.weather == .storm, state.moves {
            let f = SKSpriteNode(texture: pictures["soft"], size: CGSize(width: s.width * 1.5, height: s.height * 1.3))
            f.position = CGPoint(x: -s.width * 0.28, y: s.height * 0.55); f.blendMode = .add; f.color = NSColor(srgbRed: 0.72, green: 0.78, blue: 1, alpha: 1); f.colorBlendFactor = 1; f.name = "lightning"
            f.alpha = isPatient ? 0 : Self.brightest
            f.run(.repeatForever(.sequence([.wait(forDuration: 14, withRange: 12), .run { [weak f] in f?.position.x = .random(in: -0.45...0.45) * s.width }, .fadeAlpha(to: Self.brightest, duration: 0.35), .fadeAlpha(to: 0.1, duration: 0.5), .fadeAlpha(to: 0.22, duration: 0.35), .fadeAlpha(to: 0, duration: 1.3)])))
            over.addChild(f)
        }
        if isPatient, state.moves { over.alpha = 0; over.run(.fadeIn(withDuration: 2)) }
    }
    static let brightest: CGFloat = 0.3
    private func drop(_ f: Fall, _ s: CGSize, _ isPatient: Bool) {
        func add(_ name: String, rate: CGFloat, speed: CGFloat, angle: CGFloat, size: CGFloat, alpha: CGFloat, _ more: (SKEmitterNode) -> Void = { _ in }) {
            let e = SKEmitterNode(), share = max(0.5, s.width / 1280)
            e.particleTexture = pictures[name]
            e.particleBirthRate = rate * share; e.particleSpeed = speed; e.particleSpeedRange = speed * 0.4; e.emissionAngle = angle; e.emissionAngleRange = f == .rain ? 0.03 : 0.5
            e.particleLifetime = (s.height + 120) / (speed * 0.8); e.particleScale = size; e.particleScaleRange = size * 0.5; e.particleAlpha = alpha; e.particleAlphaRange = alpha * 0.3
            e.position = CGPoint(x: -cos(angle) * s.height * 0.5, y: s.height / 2 + 30); e.particlePositionRange = CGVector(dx: s.width * 1.35, dy: 20)
            more(e)
            if isPatient { e.advanceSimulationTime(0.1) } else { e.advanceSimulationTime(Double(e.particleLifetime)) }
            falling.addChild(e)
        }
        func colors(_ e: SKEmitterNode, _ c: NSColor, _ r: CGFloat, _ g: CGFloat, _ b: CGFloat) { e.particleColor = c; e.particleColorBlendFactor = 1; e.particleColorRedRange = r; e.particleColorGreenRange = g; e.particleColorBlueRange = b }
        switch f {
        case .rain:
            let angle = -CGFloat.pi / 2 - 0.14
            for (rate, speed, size, alpha) in [(210.0, 760.0, 0.8, 0.6), (120, 1050, 1.35, 0.72)] { add("rain", rate: rate, speed: speed, angle: angle, size: size, alpha: alpha) { $0.particleRotation = -0.14; colors($0, NSColor(srgbRed: 0.84, green: 0.91, blue: 1, alpha: 1), 0, 0, 0) } }
        case .snow:
            add("snow", rate: 34, speed: 62, angle: -.pi / 2 + 0.12, size: 0.3, alpha: 0.85); add("snow", rate: 11, speed: 96, angle: -.pi / 2 + 0.16, size: 0.62, alpha: 0.9)
        case .petals: add("petals", rate: 2.6, speed: 60, angle: -.pi / 2 + 0.5, size: 0.95, alpha: 0.95) { colors($0, NSColor(srgbRed: 1, green: 0.8, blue: 0.88, alpha: 1), 0, 0.2, 0.1); $0.particleRotationRange = 6; $0.particleRotationSpeed = 1.3 }
        case .leaves: add("leaves", rate: 2.4, speed: 66, angle: -.pi / 2 + 0.45, size: 1, alpha: 1) { colors($0, NSColor(srgbRed: 0.93, green: 0.5, blue: 0.13, alpha: 1), 0.2, 0.45, 0.1); $0.particleRotationRange = 6; $0.particleRotationSpeed = 1.7 }
        }
    }
    /// Small rings where drops fall on rivers and ponds.
    private func rings(_ look: FieldLook, _ screen: (Double, Double) -> CGPoint) {
        var spots = look.base.ground.filter { $0.value.isWater }.keys.sorted { ($0.x, $0.y) < ($1.x, $1.y) }.map { screen(Double($0.x) + 0.5, Double($0.y) + 0.5) }
        if look.base.grown == 0 { for x in -12..<44 { for y in -12..<44 where LandGround.isDeep(.vale, Double(x), Double(y)) { spots.append(screen(Double(x), Double(y))) } } }
        guard !spots.isEmpty else { return }
        for n in 0..<min(30, spots.count * 3) {
            let r = SKSpriteNode(texture: pictures["ring"], size: CGSize(width: 22, height: 11)), long = 0.9
            func move() { let p = spots.randomElement()!; r.position = CGPoint(x: p.x + .random(in: -13...13), y: p.y + .random(in: -6...6)) }
            move(); r.zPosition = -880; r.setScale(0.3 + 0.7 * CGFloat(n % 5) / 5); r.alpha = 0.7
            r.run(.repeatForever(.sequence([.group([.scale(to: 1, duration: long), .fadeOut(withDuration: long)]), .run(move), .group([.scale(to: 0.15, duration: 0), .fadeAlpha(to: 0.75, duration: 0)]), .wait(forDuration: 0.3, withRange: 0.5)])))
            land.addChild(r)
        }
    }
    private func smoke(_ p: CGPoint, _ z: Double) {
        let e = SKEmitterNode()
        e.particleTexture = pictures["snow"]; e.particleBirthRate = 1.5; e.particleLifetime = 5; e.particleSpeed = 11; e.emissionAngle = 1.3; e.emissionAngleRange = 0.25; e.xAcceleration = 1.5
        e.particleScale = 0.4; e.particleScaleSpeed = 0.34; e.particleAlpha = 0.5; e.particleAlphaSpeed = -0.1; e.particleColor = NSColor(srgbRed: 0.8, green: 0.83, blue: 0.9, alpha: 1); e.particleColorBlendFactor = 1
        e.position = p; e.zPosition = z; e.advanceSimulationTime(5)
        land.addChild(e)
    }
    /// For tests.
    var emitters: Int { (falling.children + land.children).count { $0 is SKEmitterNode } }
}
