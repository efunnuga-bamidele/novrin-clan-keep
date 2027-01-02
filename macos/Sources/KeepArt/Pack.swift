import Foundation
import ImageIO
import KeepView
import UniformTypeIdentifiers

/// Cuts away empty edges, lays the pictures on sheets and writes them with their list.
struct Pack {
    private struct Cut { var name: String, w: Int, h: Int, ax: Int, ay: Int, size: Int, pixels: [UInt8] }
    private var cuts: [Cut] = [], glows: [Cut] = []
    static let side = 2048, glowShare = 3

    private static func cut(_ name: String, _ size: Int, _ px: [UInt8], _ w: Int, _ h: Int, _ ax: Int, _ ay: Int, seen: (Int) -> Bool) -> Cut? {
        var x0 = w, x1 = -1, y0 = h, y1 = -1
        for y in 0..<h { for x in 0..<w where seen((y * w + x) * 4) { x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y) } }
        guard x1 >= x0 else { return nil }
        let cw = x1 - x0 + 1, ch = y1 - y0 + 1
        var out = [UInt8](); out.reserveCapacity(cw * ch * 4)
        for y in y0...y1 { out += px[((y * w + x0) * 4)..<((y * w + x1 + 1) * 4)] }
        return Cut(name: name, w: cw, h: ch, ax: ax - x0, ay: ay - (h - 1 - y1), size: size, pixels: out)
    }
    mutating func add(_ name: String, size: Int, _ s: Shot) {
        if let c = Self.cut(name, size, s.color, s.w, s.h, s.ax, s.ay, seen: { s.color[$0 + 3] > 2 }) { cuts.append(c) }
        // Light is soft, so a third of the pixels is enough
        let k = Self.glowShare, w = s.w / k, h = s.h / k
        var g = [UInt8](repeating: 255, count: w * h * 4)
        for y in 0..<h { for x in 0..<w { for j in 0..<3 { var n = 0; for b in 0..<k { for a in 0..<k { n += Int(s.glow[((y * k + b) * s.w + x * k + a) * 4 + j]) } }; g[(y * w + x) * 4 + j] = UInt8(n / (k * k)) }
            // No background: as much cover as there is light
            let i = (y * w + x) * 4; g[i + 3] = max(g[i], g[i + 1], g[i + 2]) } }
        if let c = Self.cut(name, size, g, w, h, s.ax / k, s.ay / k, seen: { g[$0] > 3 }) { glows.append(c) }
    }
    private static func lay(_ cuts: [Cut], first: Int, _ name: String, _ folder: URL, type: UTType = .heic) throws -> ([String], [String: ArtIndex.Sprite]) {
        var sheets: [[UInt8]] = [], tall: [Int] = [], out: [String: ArtIndex.Sprite] = [:], x = 0, y = 0, row = 0
        for c in cuts.sorted(by: { $0.h == $1.h ? $0.name < $1.name : $0.h > $1.h }) {
            if x + c.w > side { x = 0; y += row + 2; row = 0 }
            if sheets.isEmpty || y + c.h > side { sheets.append([UInt8](repeating: 0, count: side * side * 4)); tall.append(0); x = 0; y = 0; row = 0 }
            for r in 0..<c.h { let to = ((y + r) * side + x) * 4; sheets[sheets.count - 1].replaceSubrange(to..<(to + c.w * 4), with: c.pixels[(r * c.w * 4)..<((r + 1) * c.w * 4)]) }
            out[c.name] = .init(sheet: first + sheets.count - 1, x: x, y: y, w: c.w, h: c.h, ax: c.ax, ay: c.ay, size: c.size)
            row = max(row, c.h); tall[tall.count - 1] = max(tall.last!, y + c.h); x += c.w + 2
        }
        var names: [String] = []
        for (i, px) in sheets.enumerated() {
            let file = "\(name)\(i).\(type.preferredFilenameExtension!)", image = image(px, side, tall[i])
            let to = CGImageDestinationCreateWithURL(folder.appendingPathComponent(file) as CFURL, type.identifier as CFString, 1, nil)!
            // People and beasts are many and small: a little less is not seen
            CGImageDestinationAddImage(to, image, [kCGImageDestinationLossyCompressionQuality: (["troops", "riders", "halls"] + Beasts.names).contains(where: name.hasPrefix) ? 0.84 : name.hasPrefix("heroes") && !name.contains("glow") ? 0.6 : 0.9] as CFDictionary)
            guard CGImageDestinationFinalize(to) else { throw CocoaError(.fileWriteUnknown) }
            names.append(file)
        }
        return (names, out)
    }
    /// Writes one set: its list and its sheets, and nothing that belongs to another. Sheets it no longer needs go away.
    func write(_ set: String, to folder: URL) throws {
        let list = folder.appendingPathComponent("\(set).json"), a = try Self.lay(cuts, first: 0, set, folder), b = try Self.lay(glows, first: a.0.count, "\(set)-glow", folder), e = JSONEncoder(), files = FileManager.default
        for (name, used) in [(set, a.0.count), ("\(set)-glow", b.0.count)] {
            var n = used
            while case let old = folder.appendingPathComponent("\(name)\(n).heic"), files.fileExists(atPath: old.path) { try files.removeItem(at: old); n += 1 }
        }
        guard !cuts.isEmpty else { if files.fileExists(atPath: list.path) { try files.removeItem(at: list) }; return }
        e.outputFormatting = [.sortedKeys, .prettyPrinted]
        try e.encode(ArtIndex(scale: Light.scale, sheets: a.0 + b.0, sprites: a.1, glows: b.1)).write(to: list)
    }
    /// Renders what other lands change in the pictures of a set, and adds it to its list. The pictures themselves stay as they are.
    static func turf(_ set: String, _ all: [Look], to folder: URL) throws {
        let list = folder.appendingPathComponent("\(set).json"), files = FileManager.default
        guard let d = try? Data(contentsOf: list) else { return }
        var index = try JSONDecoder().decode(ArtIndex.self, from: d), cuts: [Cut] = [], n = 0
        // The other clan's cloth changes no ground
        for one in all where !one.name.hasSuffix(".foe") && index.sprites[one.name] != nil {
            if let s = Light.turf(one.model(), one.box), let c = cut(one.name, one.size, s.color, s.w, s.h, s.ax, s.ay, seen: { s.color[$0] > 5 || s.color[$0 + 1] > 5 || s.color[$0 + 2] > 5 }) { cuts.append(c) }
        }
        index.sheets.removeAll { $0.hasPrefix("\(set)-turf") }
        while case let old = folder.appendingPathComponent("\(set)-turf\(n).png"), files.fileExists(atPath: old.path) { try files.removeItem(at: old); n += 1 }
        // Without loss: soft colours would spread the marks over their edges
        let (names, turfs) = try lay(cuts, first: index.sheets.count, "\(set)-turf", folder, type: .png), e = JSONEncoder()
        index.sheets += names; index.turfs = turfs.isEmpty ? nil : turfs
        e.outputFormatting = [.sortedKeys, .prettyPrinted]
        try e.encode(index).write(to: list)
    }
    /// A single picture to look at.
    static func save(_ s: Shot, to file: URL) throws {
        let image = Self.image(s.color, s.w, s.h), to = CGImageDestinationCreateWithURL(file as CFURL, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(to, image, nil)
        guard CGImageDestinationFinalize(to) else { throw CocoaError(.fileWriteUnknown) }
    }
    private static func image(_ px: [UInt8], _ w: Int, _ h: Int) -> CGImage {
        CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: CGDataProvider(data: Data(px.prefix(w * h * 4)) as CFData)!, decode: nil, shouldInterpolate: true, intent: .defaultIntent)!
    }
}
