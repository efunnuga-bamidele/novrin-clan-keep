import CoreGraphics
import Foundation
import ImageIO
import KeepCore

/// The pictures that `KeepArt` rendered. What is not among them is still drawn in code.
enum Art {
    private struct Store: @unchecked Sendable { let index: ArtIndex, sheets: [CGImage] }
    private static let store: Store? = {
        guard let folder, let d = try? Data(contentsOf: folder.appendingPathComponent("index.json")), let index = try? JSONDecoder().decode(ArtIndex.self, from: d) else { return nil }
        // Decoded side by side and at once, so that no picture waits for it later
        nonisolated(unsafe) var found = [CGImage?](repeating: nil, count: index.sheets.count)
        let lock = NSLock()
        DispatchQueue.concurrentPerform(iterations: index.sheets.count) { n in
            guard let s = CGImageSourceCreateWithURL(folder.appendingPathComponent(index.sheets[n]) as CFURL, nil), let i = CGImageSourceCreateImageAtIndex(s, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary) else { return }
            lock.withLock { found[n] = i }
        }
        let sheets = found.compactMap { $0 }
        return sheets.count == index.sheets.count ? Store(index: index, sheets: sheets) : nil
    }()
    /// In the app its Resources, in a build the bundle beside the program. Not `Bundle.module`, which would put a path of this computer into the program.
    private static let folder: URL? = {
        let name = "novrin-clan-keep_NovrinClanKeep.bundle", beside = [Bundle(for: Pen.self).bundleURL.deletingLastPathComponent()]
        let places = [Bundle.main.resourceURL, Bundle.main.bundleURL].compactMap { $0 } + beside
        return places.flatMap { [Bundle(url: $0.appendingPathComponent(name))?.resourceURL ?? $0, $0].map { $0.appendingPathComponent("Art") } }.first { FileManager.default.fileExists(atPath: $0.path + "/index.json") }
    }()
    static var index: ArtIndex? { store?.index }

    static func building(_ k: Kind, level: Int, isFoe: Bool) -> String? { named("\(k.rawValue)\(BuildingArt.tier(level))", isFoe) }
    static func wall(_ level: Int, _ mask: Int) -> String? { named("wall\(BuildingArt.tier(level)).\(mask)", false) }
    private static func named(_ n: String, _ isFoe: Bool) -> String? { (isFoe ? [n + ".foe", n] : [n]).first { index?.sprites[$0] != nil } }

    /// As sharp as asked for; in the evening darker and bluer, with the light of its lamps laid over it.
    static func picture(_ name: String, scale: Double, isNight: Bool) -> Picture? {
        guard let store, let s = store.index.sprites[name] else { return nil }
        func rect(_ s: ArtIndex.Sprite, _ share: Double) -> CGRect { let k = share / Double(store.index.scale); return CGRect(x: -Double(s.ax) * k, y: -Double(s.ay) * k, width: Double(s.w) * k, height: Double(s.h) * k) }
        func part(_ s: ArtIndex.Sprite) -> CGImage? { store.sheets[s.sheet].cropping(to: CGRect(x: s.x, y: s.y, width: s.w, height: s.h)) }
        guard let image = part(s) else { return nil }
        let box = rect(s, 1), glow = isNight ? store.index.glows[name] : nil
        return Picture.draw(glow.map { box.union(rect($0, 3)) } ?? box, scale: scale, isNight: isNight) { g in
            g.c.interpolationQuality = .high
            g.c.draw(image, in: box)
            guard isNight else { return }
            g.c.setBlendMode(.sourceAtop); g.c.setFillColor(CGColor(srgbRed: 0.06, green: 0.09, blue: 0.24, alpha: 0.56)); g.c.fill(box)
            if let glow, let light = part(glow) { g.c.setBlendMode(.plusLighter); g.c.draw(light, in: rect(glow, 3)) }
        }
    }
}
