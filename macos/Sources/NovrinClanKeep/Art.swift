import CoreGraphics
import Foundation
import ImageIO
import KeepCore
import KeepView

/// The pictures that `KeepArt` rendered: all buildings, walls, rubble, troops, helps and plants. The ground and the paths are drawn in code.
enum Art {
    /// A file of pictures, opened when one of them is first needed. Whoever comes while it is being opened waits for it.
    /// Nobody has asked for it for a minute: its memory is given back, and it is opened again when needed.
    final class Sheet: @unchecked Sendable {
        private let file: URL, rest: Double, lock = NSLock()
        private var image: CGImage?, isBroken = false, until = DispatchTime.now(), isWatched = false
        /// How often it was unpacked.
        private(set) var openings = 0
        var isOpen: Bool { lock.withLock { image != nil } }
        init(_ file: URL, rest: Double = 60) { self.file = file; self.rest = rest }
        func open() -> CGImage? {
            lock.withLock {
                let stays = Art.isBrief ? min(1, rest) : rest
                until = max(until, .now() + stays)
                if image == nil, !isBroken { image = unpacked(); isBroken = image == nil; openings += 1 }
                if image != nil, !isWatched { isWatched = true; watch(stays) }
                return image
            }
        }
        /// In plain memory: a picture cut out of a file's image would unpack the whole file again, every time.
        private func unpacked() -> CGImage? {
            guard let s = CGImageSourceCreateWithURL(file as CFURL, nil), let i = CGImageSourceCreateImageAtIndex(s, 0, [kCGImageSourceShouldCache: false] as CFDictionary),
                  let c = CGContext(data: nil, width: i.width, height: i.height, bitsPerComponent: 8, bytesPerRow: i.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
            c.setBlendMode(.copy); c.interpolationQuality = .none
            c.draw(i, in: CGRect(x: 0, y: 0, width: i.width, height: i.height))
            return c.makeImage()
        }
        private func watch(_ seconds: Double) {
            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + seconds) { [weak self] in
                guard let self else { return }
                lock.withLock {
                    let now = DispatchTime.now()
                    if now >= until { image = nil; isWatched = false } else { watch(max(0.05, Double(until.uptimeNanoseconds - now.uptimeNanoseconds) / 1e9)) }
                }
            }
        }
    }
    /// For a small picture that is drawn once and kept: the sheets opened for it are given back after a second, unless the field needs them too.
    @TaskLocal static var isBrief = false
    static func briefly<T>(_ work: () -> T) -> T { $isBrief.withValue(true, operation: work) }
    /// How long a sheet stays open after its last use. `NOVRIN_REST` shortens it for measuring.
    private static let rest: Double = {
        #if DEBUG
        if let r = ProcessInfo.processInfo.environment["NOVRIN_REST"].flatMap(Double.init) { return r }
        #endif
        return 60
    }()
    private struct Set: Sendable { let index: ArtIndex, sheets: [Sheet] }
    private static let sets: [String: Set] = {
        guard let folder else { return [:] }
        return Dictionary(uniqueKeysWithValues: ArtIndex.sets.compactMap { name in
            guard let d = try? Data(contentsOf: folder.appendingPathComponent("\(name).json")), let index = try? JSONDecoder().decode(ArtIndex.self, from: d) else { return nil }
            return (name, Set(index: index, sheets: index.sheets.map { Sheet(folder.appendingPathComponent($0), rest: rest) }))
        })
    }()
    /// The set of every picture.
    private static let home: [String: Set] = sets.values.reduce(into: [:]) { all, s in for n in s.index.sprites.keys { all[n] = s } }
    /// In the app its Resources, in a build the bundle beside the program. Not `Bundle.module`, which would put a path of this computer into the program.
    private static let folder: URL? = {
        let name = "novrin-clan-keep_NovrinClanKeep.bundle", beside = [Bundle(for: Pen.self).bundleURL.deletingLastPathComponent()]
        let places = [Bundle.main.resourceURL, Bundle.main.bundleURL].compactMap { $0 } + beside
        return places.flatMap { [Bundle(url: $0.appendingPathComponent(name))?.resourceURL ?? $0, $0].map { $0.appendingPathComponent("Art") } }.first { FileManager.default.fileExists(atPath: $0.path + "/\(ArtIndex.sets[0]).json") }
    }()
    static func icon() -> CGImage? {
        folder.flatMap { CGImageSourceCreateWithURL($0.appendingPathComponent("icon.png") as CFURL, nil) }.flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }
    }
    static var indexes: [String: ArtIndex] { sets.mapValues(\.index) }
    /// Opens the sheets of these sets beside the main thread, before they are asked for.
    static func prepare(_ names: [String], isNight: Bool) {
        DispatchQueue.global(qos: .userInitiated).async {
            let wanted = names.compactMap { sets[$0] }.flatMap { s in Swift.Set((s.index.sprites.values.map(\.sheet)) + (isNight ? s.index.glows.values.map(\.sheet) : [])).map { s.sheets[$0] } }
            DispatchQueue.concurrentPerform(iterations: wanted.count) { _ = wanted[$0].open() }
        }
    }

    /// The same for single pictures: of the big sets only the sheets this village really shows.
    static func prepare(pictures: Swift.Set<String>, isNight: Bool) {
        DispatchQueue.global(qos: .userInitiated).async {
            var wanted: [ObjectIdentifier: Sheet] = [:]
            for n in pictures.map({ dressed($0).plain }) { guard let s = home[n] else { continue }; for at in [s.index.sprites[n]?.sheet, isNight ? s.index.glows[n]?.sheet : nil].compactMap({ $0 }) { wanted[ObjectIdentifier(s.sheets[at])] = s.sheets[at] } }
            let all = Array(wanted.values)
            DispatchQueue.concurrentPerform(iterations: all.count) { _ = all[$0].open() }
        }
    }

    /// The rendered picture and what is laid over it. Where a clan has no picture of its own, it still has its own banners.
    private static func dressed(_ name: String) -> (plain: String, dress: Dress?) {
        let d = Dress.of(name)
        return d.dress != nil && home[d.plain] == nil ? (d.plain.replacingOccurrences(of: ".foe", with: ""), d.dress) : d
    }
    static func has(_ name: String) -> Bool { home[dressed(name).plain] != nil }
    static func building(_ k: Kind, level: Int, isFoe: Bool) -> String? { named("\((k == .guildhall ? .townhall : k == .beastyard ? .stable : k).rawValue)\(BuildingArt.tier(level))", isFoe) }
    static func wall(_ level: Int, _ mask: Int, isLive: Bool = false, isFoe: Bool = false) -> String? { (isLive ? named("fence\(BuildingArt.tier(level)).\(mask)", isFoe) : nil) ?? named("wall\(BuildingArt.tier(level)).\(mask)", isFoe) }
    /// `isAlong`: it runs along x.
    static func bridge(_ tier: Int, isRail: Bool, isAlong: Bool) -> String? { named("\(isRail ? "railbridge" : "bridge\(tier)").\(isAlong ? "x" : "y")", false) }
    /// Every moment of these is rendered.
    static let troops = Swift.Set((Troop.allCases + [.car]).filter { troop($0, "stand", isAway: false, isFoe: false) != nil })
    /// Beasts whose sheets are there.
    static let beasts = Swift.Set(Troop.beasts.filter { troop($0, "stand", isAway: false, isFoe: false) != nil })
    static func isRendered(_ t: Troop) -> Bool { troops.contains(t) || beasts.contains(t) || HeroArt.onField.contains(t) }
    /// Until the newest troops have pictures of their own, they borrow the nearest ones.
    static func troop(_ t: Troop, _ frame: String, isAway: Bool, isFoe: Bool) -> String? { let n = "\(t.rawValue)-\(isAway ? "back" : "front")-\(frame)\(isFoe && !t.isBeast ? "-foe" : "")"; return home[n] == nil ? nil : n }
    private static func named(_ n: String, _ isFoe: Bool) -> String? { (isFoe ? [n + ".foe", n] : [n]).first(where: has) }

    /// The picture in another land: its grass takes the colour of the field there, and its plot ends softly, so that the land shows.
    private static func settled(_ image: CGImage, _ s: ArtIndex.Sprite, _ marks: CGImage, _ t: ArtIndex.Sprite, _ land: Land, _ scale: Double) -> CGImage? {
        func canvas() -> CGContext? { CGContext(data: nil, width: s.w, height: s.h, bitsPerComponent: 8, bytesPerRow: s.w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) }
        guard let to = canvas(), let of = canvas(), let c = to.data?.assumingMemoryBound(to: UInt8.self), let m = of.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        to.draw(image, in: CGRect(x: 0, y: 0, width: s.w, height: s.h))
        of.interpolationQuality = .none
        of.draw(marks, in: CGRect(x: s.ax - t.ax, y: s.ay - t.ay, width: t.w, height: t.h))
        func light(_ i: Int) -> Double { (Double(c[i]) * 0.3 + Double(c[i + 1]) * 0.6 + Double(c[i + 2]) * 0.1) / 255 }
        /// How bright a surface is in the sun: most of it is no brighter.
        func sunny(_ isIt: (Int) -> Bool) -> Double {
            var steps = [Int](repeating: 0, count: 256), n = 0, sum = 0
            for i in stride(from: 0, to: s.w * s.h * 4, by: 4) where c[i + 3] > 250 && isIt(i) { steps[min(255, Int(light(i) * 255))] += 1; n += 1 }
            guard n > 200 else { return 0.62 }
            return Double(steps.firstIndex { sum += $0; return sum * 10 >= n * 7 } ?? 158) / 255
        }
        let grass = sunny { m[$0] > 230 }, soil = sunny { m[$0 + 1] > 230 && m[$0] < 25 }, field = GroundArt.turf(land), side = Double(s.size)
        for y in 0..<s.h { for x in 0..<s.w {
            let i = (y * s.w + x) * 4, green = Double(m[i]) / 255, plot = Double(m[i + 1]) / 255, dark = m[i + 2] > 5 ? Double(m[i + 2]) / 255 : 0
            guard green > 0 || plot > 0 || dark > 0, c[i + 3] > 0 else { continue }
            var a = Double(c[i + 3]) / 255, k = SIMD3(Double(c[i]), Double(c[i + 1]), Double(c[i + 2])) / 255
            let shine = light(i) / a / (green > 0.5 ? grass : soil)
            // A little more light and shade than on the field, or the mound of a cellar could not be told from it
            if green > 0 { k += (field * min(1.26, 1.05 * pow(shine, 1.4)) - k / a) * green * a }
            if plot > 0 {
                // The plot is a little higher than the field
                let g = Iso.ground(CGPoint(x: (Double(x) + 0.5 - Double(s.ax)) / scale, y: (Double(s.h - y) - 0.5 - Double(s.ay)) / scale - 2)), f = min(1, max(0, (min(g.x, g.y, side - g.x, side - g.y) - 0.08) / 0.36)), gone = (1 - f * f * (3 - 2 * f)) * plot
                // What is taken away leaves the shadow that lay on it
                let shade = gone * 0.7 * max(0, 1 - shine)
                k = k * (1 - gone) + night * shade; a = a * (1 - gone) + shade
            }
            if dark > 0 { a = max(0, a - dark); k -= night * dark }
            a = min(1, a)
            for j in 0..<3 { c[i + j] = UInt8(min(a, max(0, k[j])) * 255 + 0.5) }
            c[i + 3] = UInt8(a * 255 + 0.5)
        } }
        return to.makeImage()
    }
    /// The colour of shadows in the rendered pictures.
    private static let night = SIMD3(0.05, 0.085, 0.16)

    /// How large the picture is, in points round its zero point; known without opening a sheet.
    static func box(_ name: String) -> CGRect? {
        let (name, dress) = dressed(name)
        guard let set = home[name], let s = set.index.sprites[name] else { return nil }
        let k = 1 / Double(set.index.scale)
        return CGRect(x: -Double(s.ax) * k, y: -Double(s.ay) * k, width: Double(s.w) * k, height: Double(s.h) * k + (dress?.room(isNight: false) ?? 0))
    }
    /// As sharp as asked for; in the evening darker and bluer, with the light of its lamps laid over it. What the highest levels wear is drawn into it.
    static func picture(_ name: String, land: Land = .vale, scale: Double, isNight: Bool) -> Picture? {
        let (name, dress) = dressed(name)
        guard let set = home[name], let s = set.index.sprites[name] else { return nil }
        func rect(_ s: ArtIndex.Sprite, _ share: Double) -> CGRect { let k = share / Double(set.index.scale); return CGRect(x: -Double(s.ax) * k, y: -Double(s.ay) * k, width: Double(s.w) * k, height: Double(s.h) * k) }
        func part(_ s: ArtIndex.Sprite) -> CGImage? { set.sheets[s.sheet].open()?.cropping(to: CGRect(x: s.x, y: s.y, width: s.w, height: s.h)) }
        guard var image = part(s) else { return nil }
        let turf = land != .vale || dress != nil ? set.index.turfs?[name] ?? set.index.turfs?[name.replacingOccurrences(of: ".foe", with: "")] : nil, marks = turf.flatMap(part)
        if land != .vale, let turf, let marks { image = settled(image, s, marks, turf, land, Double(set.index.scale)) ?? image }
        var places = Dress.Places()
        if let dress { (image, places) = dress.edged(image, s, marks, turf, Double(set.index.scale)) }
        let plain = rect(s, 1), box = CGRect(x: plain.minX, y: plain.minY, width: plain.width, height: plain.height + (dress?.room(isNight: isNight) ?? 0)), glow = isNight ? set.index.glows[name] : nil
        return Picture.draw(glow.map { box.union(rect($0, 3)) } ?? box, scale: scale, isNight: isNight) { g in
            g.c.interpolationQuality = .high
            dress?.behind(g, places)
            g.c.draw(image, in: plain)
            guard isNight else { dress?.before(g, places, size: s.size); return }
            g.c.setBlendMode(.sourceAtop); g.c.setFillColor(CGColor(srgbRed: 0.06, green: 0.09, blue: 0.24, alpha: 0.56)); g.c.fill(box)
            // The pen darkens its own colours
            g.c.setBlendMode(.normal); dress?.before(g, places, size: s.size)
            g.c.setBlendMode(.plusLighter)
            if let glow, let light = part(glow) {
                g.c.draw(light, in: rect(glow, 3))
                // The higher, the brighter the windows
                if let dress { g.c.setAlpha(0.3 * Double(dress.step)); g.c.draw(light, in: rect(glow, 3)); g.c.setAlpha(1) }
            }
            dress?.shine(g, places, size: s.size)
        }
    }
}
