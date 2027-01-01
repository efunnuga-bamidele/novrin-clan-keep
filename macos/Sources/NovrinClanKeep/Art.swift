import CoreGraphics
import Foundation
import ImageIO
import KeepCore
import KeepView

/// The pictures that `KeepArt` rendered. What is not among them is still drawn in code.
enum Art {
    /// A file of pictures, opened when one of them is first needed. Whoever comes while it is being opened waits for it.
    private final class Sheet: @unchecked Sendable {
        private let file: URL, lock = NSLock()
        private var image: CGImage?, isOpened = false
        init(_ file: URL) { self.file = file }
        func open() -> CGImage? {
            lock.withLock {
                if isOpened { return image }
                isOpened = true
                // Decoded at once, so that no picture waits for it later
                if let s = CGImageSourceCreateWithURL(file as CFURL, nil) { image = CGImageSourceCreateImageAtIndex(s, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary) }
                return image
            }
        }
    }
    private struct Set: Sendable { let index: ArtIndex, sheets: [Sheet] }
    private static let sets: [String: Set] = {
        guard let folder else { return [:] }
        return Dictionary(uniqueKeysWithValues: ArtIndex.sets.compactMap { name in
            guard let d = try? Data(contentsOf: folder.appendingPathComponent("\(name).json")), let index = try? JSONDecoder().decode(ArtIndex.self, from: d) else { return nil }
            return (name, Set(index: index, sheets: index.sheets.map { Sheet(folder.appendingPathComponent($0)) }))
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
    static var indexes: [String: ArtIndex] { sets.mapValues(\.index) }
    /// Opens the sheets of these sets beside the main thread, before they are asked for.
    static func prepare(_ names: [String], isNight: Bool) {
        DispatchQueue.global(qos: .userInitiated).async {
            let wanted = names.compactMap { sets[$0] }.flatMap { s in Swift.Set((s.index.sprites.values.map(\.sheet)) + (isNight ? s.index.glows.values.map(\.sheet) : [])).map { s.sheets[$0] } }
            DispatchQueue.concurrentPerform(iterations: wanted.count) { _ = wanted[$0].open() }
        }
    }

    static func building(_ k: Kind, level: Int, isFoe: Bool) -> String? { named("\(k.rawValue)\(BuildingArt.tier(level))", isFoe) }
    static func wall(_ level: Int, _ mask: Int) -> String? { named("wall\(BuildingArt.tier(level)).\(mask)", false) }
    /// Every moment of these is rendered.
    static let troops = Swift.Set(Troop.allCases.filter { troop($0, "stand", isAway: false, isFoe: false) != nil })
    static func troop(_ t: Troop, _ frame: String, isAway: Bool, isFoe: Bool) -> String? { let n = "\(t.rawValue)-\(isAway ? "back" : "front")-\(frame)\(isFoe ? "-foe" : "")"; return home[n] == nil ? nil : n }
    private static func named(_ n: String, _ isFoe: Bool) -> String? { (isFoe ? [n + ".foe", n] : [n]).first { home[$0] != nil } }

    /// As sharp as asked for; in the evening darker and bluer, with the light of its lamps laid over it.
    static func picture(_ name: String, scale: Double, isNight: Bool) -> Picture? {
        guard let set = home[name], let s = set.index.sprites[name] else { return nil }
        func rect(_ s: ArtIndex.Sprite, _ share: Double) -> CGRect { let k = share / Double(set.index.scale); return CGRect(x: -Double(s.ax) * k, y: -Double(s.ay) * k, width: Double(s.w) * k, height: Double(s.h) * k) }
        func part(_ s: ArtIndex.Sprite) -> CGImage? { set.sheets[s.sheet].open()?.cropping(to: CGRect(x: s.x, y: s.y, width: s.w, height: s.h)) }
        guard let image = part(s) else { return nil }
        let box = rect(s, 1), glow = isNight ? set.index.glows[name] : nil
        return Picture.draw(glow.map { box.union(rect($0, 3)) } ?? box, scale: scale, isNight: isNight) { g in
            g.c.interpolationQuality = .high
            g.c.draw(image, in: box)
            guard isNight else { return }
            g.c.setBlendMode(.sourceAtop); g.c.setFillColor(CGColor(srgbRed: 0.06, green: 0.09, blue: 0.24, alpha: 0.56)); g.c.fill(box)
            if let glow, let light = part(glow) { g.c.setBlendMode(.plusLighter); g.c.draw(light, in: rect(glow, 3)) }
        }
    }
}
