import CoreGraphics
import Foundation
@testable import KeepCore
import KeepView
import Testing
@testable import KeepArt
@testable import NovrinClanKeep

/// The rendered pictures stand on the same squares as the drawn ones.
struct ArtTests {
    @Test func picturesStandOnTheirSquares() throws {
        #expect(Art.indexes.values.reduce(0) { $0 + $1.sprites.count } >= 19)
        let sizes = Dictionary(uniqueKeysWithValues: Kind.allCases.map { ($0.rawValue, $0.size) })
        for index in Art.indexes.values { for (name, s) in index.sprites where s.size > 0 && !name.contains("bridge") {
            let kind = String(name.prefix { !$0.isNumber }), n = Double(s.size), k = Double(index.scale)
            #expect(sizes[kind] == s.size, "\(name)")
            let p = try #require(Art.picture(name, scale: k, isNight: false)), w = p.image.width, h = p.image.height
            #expect(w == s.w && h == s.h && abs(p.anchor.x * Double(w) - Double(s.ax)) < 0.01 && abs(p.anchor.y * Double(h) - Double(s.ay)) < 0.01, "\(name)")
            let px = try #require(p.image.dataProvider?.data) as Data, row = p.image.bytesPerRow
            var onSquares = 0, squares = 0, outside = 0, lowest = Double.infinity
            for y in 0..<h { for x in 0..<w {
                // Only the lower half: higher up it may hide what is behind it
                let q = CGPoint(x: (Double(x) + 0.5 - Double(s.ax)) / k, y: (Double(h - 1 - y) + 0.5 - Double(s.ay)) / k), g = Iso.ground(q)
                guard q.y < -n * Iso.quarter else { continue }
                let isSolid = px[y * row + x * 4 + 3] > 240, isIn = g.x <= n && g.y <= n
                if isIn { squares += 1; if isSolid { onSquares += 1 } } else if isSolid, max(g.x, g.y) > n + 0.06 { outside += 1 }
                if isSolid { lowest = min(lowest, q.y) }
            } }
            #expect(outside == 0, "\(name) stands beyond its squares")
            // A wall fills the front only where it goes on to both of its front neighbours
            let isWall = kind == "wall" || kind == "fence", mask = isWall ? Int(name.split(separator: ".").last!)! : 15
            if mask & 10 == 10 { #expect(Double(onSquares) > Double(squares) * (kind == "wall" ? 0.3 : kind == "fence" ? 0.1 : 0.6), "\(name) does not fill its squares: \(Double(onSquares) / Double(squares))") }
            // Its foremost corner lies at the front of its squares
            // Without a neighbour in front of it, a fence is a post in the middle of its square
            let front = kind == "fence" && mask & 10 == 0 ? Iso.point(n / 2, n / 2).y - 2 : Iso.point(n, n).y + 10
            #expect(lowest < front, "\(name): \(lowest), \(front)")
        } }
    }
    /// The Guild Hall and the Beast Yard look like nothing else, at every level, in every land and in the evening.
    @Test func hallsWearTheirOwnPictures() throws {
        let index = try #require(Art.indexes["halls"])
        for k in [Kind.guildhall, .beastyard] {
            for level in 1...20 { #expect(Art.building(k, level: level, isFoe: false)?.hasPrefix(k.rawValue) == true, "\(k) \(level)") }
            for t in 0..<4 { #expect(index.sprites["\(k.rawValue)\(t)"] != nil && index.glows["\(k.rawValue)\(t)"] != nil && index.turfs?["\(k.rawValue)\(t)"] != nil, "\(k) \(t)") }
        }
    }
    /// A bridge is no building: it lies over the water from edge to edge, and its pillars may reach over the corner in front, but not further.
    @Test func bridgesReachFromEdgeToEdge() throws {
        let all = Art.indexes.values.flatMap { i in i.sprites.filter { $0.key.contains("bridge") && $0.value.size > 0 }.map { ($0.key, $0.value, Double(i.scale)) } }
        #expect(all.count == 8)
        for (name, s, k) in all {
            let p = try #require(Art.picture(name, scale: k, isNight: false)), px = try #require(p.image.dataProvider?.data) as Data
            var x0 = 9.0, x1 = -9.0, y0 = 9.0, y1 = -9.0
            for y in 0..<s.h { for x in 0..<s.w where px[y * p.image.bytesPerRow + x * 4 + 3] > 240 {
                let g = Iso.ground(CGPoint(x: (Double(x) + 0.5 - Double(s.ax)) / k, y: (Double(s.h - 1 - y) + 0.5 - Double(s.ay)) / k))
                x0 = min(x0, g.x); x1 = max(x1, g.x); y0 = min(y0, g.y); y1 = max(y1, g.y)
            } }
            let reach = "\(name): x \(x0)...\(x1), y \(y0)...\(y1)", along = name.hasSuffix("x") ? (x0, x1) : (y0, y1)
            #expect(along.0 < 0.06 && along.1 > 0.94, "\(reach)")
            #expect(max(x1, y1) < 1.5, "\(reach)")
        }
    }
    /// All that grows in the vale is rendered, high trees leave the field free, and no land borrows the plants of another.
    @Test func valeIsRendered() {
        let all = GroundArt.places(.vale, 1)
        #expect(all.outside.count > 80 && !all.inside.isEmpty)
        for p in all.outside + all.inside { #expect(Art.indexes["lands"]?.sprites["vale.\(p.thing)\(p.kind)"] != nil, "\(p.thing) \(p.kind)") }
        #expect(!all.outside.contains { ($0.thing == .oak || $0.thing == .birch) && $0.x > -3 && $0.y > -3 && $0.x < 35 && $0.y < 35 })
        #expect(Art.picture("moor.oak0", scale: 1, isNight: false) == nil)
    }
    /// Every land has rendered pieces, a painted ground and a layout of its own; none falls back to the old drawing.
    @Test func everyLandIsRendered() throws {
        let sprites = try #require(Art.indexes["lands"]).sprites
        var layouts = Set<String>()
        for l in Land.allCases {
            #expect(l == .vale || LandGround.paints[l] != nil, "\(l)")
            for n in 0..<4 { #expect(sprites["\(l.rawValue).bank\(n)"] != nil, "\(l) bank \(n)") }
            let all = GroundArt.places(l, 1), names = Set((all.outside + all.inside).map { "\($0.thing)\($0.kind)" })
            #expect(all.outside.count > 80 && !all.inside.isEmpty && names.count >= 10, "\(l)")
            for n in names { #expect(sprites["\(l.rawValue).\(n)"] != nil, "\(l) \(n)") }
            layouts.insert(all.outside.prefix(60).map { "\($0.thing) \($0.x) \($0.y)" }.joined())
        }
        #expect(layouts.count == Land.allCases.count)
    }
    /// The landmarks of the cliffs are seen whole in a window of 1200 x 740.
    @Test func cliffsLandmarksAreWhole() throws {
        let index = try #require(Art.indexes["lands"]), k = Double(index.scale), view = CGRect(x: -1125, y: -1073, width: 2250, height: 1132)
        let marks = GroundArt.places(.cliffs, 1).outside.filter { $0.thing == .bridge || $0.thing == .arch }
        #expect(Set(marks.map { "\($0.thing)\($0.kind)" }) == ["bridge0", "arch0", "arch1"])
        for p in marks {
            let s = try #require(index.sprites["cliffs.\(p.thing)\(p.kind)"]), at = Iso.point(p.x, p.y)
            #expect(view.contains(CGRect(x: at.x - Double(s.ax) / k, y: at.y - Double(s.ay) / k, width: Double(s.w) / k, height: Double(s.h) / k)), "\(p.thing)\(p.kind)")
        }
    }
    /// Rubble stays on its squares and has no meadow colour, so that it can lie in every land.
    @Test func rubbleFitsEveryLand() throws {
        var filled: [Int: Double] = [:]
        for size in Set(Kind.buildings.map(\.size)) {
            let p = try #require(Art.picture("rubble\(size)", scale: 3, isNight: false), "\(size)"), px = try #require(p.image.dataProvider?.data) as Data, w = p.image.width, h = p.image.height
            var solid = 0, outside = 0, green = 0
            for y in 0..<h { for x in 0..<w {
                let i = y * p.image.bytesPerRow + x * 4
                guard px[i + 3] > 240 else { continue }
                let g = Iso.ground(CGPoint(x: (Double(x) + 0.5 - p.anchor.x * Double(w)) / 3, y: (Double(h - 1 - y) + 0.5 - p.anchor.y * Double(h)) / 3))
                solid += 1
                if max(g.x, g.y) > Double(size) + 0.06 { outside += 1 }
                if Int(px[i + 1]) > max(Int(px[i]), Int(px[i + 2])) + 12 { green += 1 }
            } }
            filled[size] = Double(solid) / Double(size * size)
            #expect(solid > size * size * 2000 && outside == 0 && green == 0, "\(size): \(solid) \(outside) \(green)")
        }
        // The small one fills about as much of its plot as the middle one
        #expect(filled[2]! > filled[3]! * 0.93, "\(filled)")
    }
    /// What flies lies round its middle, so that it turns on the spot.
    @Test func allThatFliesIsRendered() throws {
        for k in [Battle.Shot.Kind.arrow, .boulder, .lance, .stone, .storm, .bullet, .rocket, .spark, .shell] {
            let p = try #require(Art.picture("shot.\(k)", scale: 1, isNight: false), "\(k)")
            #expect(abs(p.anchor.x - 0.5) < 0.25 && abs(p.anchor.y - 0.5) < 0.1, "\(k) \(p.anchor)")
        }
    }
    @Test func helpsAreRendered() { for h in Help.allCases { #expect(Art.picture("help.\(h)", scale: 1, isNight: false) != nil, "\(h)") } }
    /// What the game asks for is there: a missing picture would be an empty one, and nobody would see the hole.
    @Test func nothingIsMissing() {
        func isThere(_ p: NovrinClanKeep.Picture) -> Bool { p.image.width > 1 && p.image.height > 1 }
        let s = 0.25
        #expect(!isThere(.missing))
        for k in Kind.buildings { for level in 1...Rules.top { for isFoe in [false, true] { #expect(isThere(BuildingArt.picture(k, level: level, isFoe: isFoe, scale: s, isNight: false)), "\(k) \(level) \(isFoe)") } } }
        for level in 1...Rules.top { for mask in 0..<16 { #expect(isThere(BuildingArt.wall(level, mask, scale: s, isNight: false)), "wall \(level) \(mask)") } }
        for size in Set(Kind.buildings.map(\.size)) { #expect(isThere(BuildingArt.rubble(size, scale: s, isNight: false)), "rubble \(size)"); #expect(isThere(BuildingArt.scaffold(size, scale: s, isNight: false)), "scaffold \(size)") }
        for t in Troop.allCases + [.car] { for pose in TroopArt.Pose.allCases { for frame in 0..<(pose == .stand ? 1 : pose == .step ? 8 : 5) { for isAway in [false, true] { for isFoe in [false, true] {
            #expect(isThere(TroopArt.picture(t, pose, frame: frame, isAway: isAway, isFoe: isFoe, scale: s, isNight: false)), "\(t) \(pose) \(frame) \(isAway) \(isFoe)")
        } } } } }
        for h in Help.allCases { #expect(isThere(TroopArt.picture(h, scale: s, isNight: false)), "\(h)") }
        for l in Land.allCases { let all = GroundArt.places(l, 1); for p in all.outside + all.inside { #expect(isThere(GroundArt.picture(p.thing, p.kind, in: l, scale: s, isNight: false)), "\(l) \(p.thing) \(p.kind)") } }
    }
    /// One set can be rendered anew without a change to another: no file and no name belongs to two.
    @Test func setsAreIndependent() throws {
        let all = Art.indexes, names = all.values.flatMap(\.sprites.keys), sheets = all.values.flatMap(\.sheets)
        #expect(all["defences"]?.sprites["nest3"] != nil && all["economy"]?.sprites["hive3"] != nil)
        #expect(Set(names).count == names.count && Set(sheets).count == sheets.count)
        for (set, index) in all {
            #expect(index.sheets.allSatisfy { $0.hasPrefix(set) }, "\(set)")
            #expect((Array(index.sprites.values) + index.glows.values).allSatisfy { index.sheets.indices.contains($0.sheet) } && Set(index.glows.keys).isSubset(of: index.sprites.keys), "\(set)")
        }
        // Nothing is left over from an earlier time
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../Sources/NovrinClanKeep/Art")
        #expect(Set(try FileManager.default.contentsOfDirectory(atPath: folder.path)) == Set(sheets + all.keys.map { "\($0).json" } + ["icon.png"]))
    }
}

/// The rendered people: every moment is there, stands on its ground point and has a shape of its own.
struct TroopArtTests {
    /// Where a picture is solid, in points round its ground point, 3 to a point; its shadow is not.
    fileprivate func solid(_ name: String) throws -> Set<SIMD2<Int>> {
        let p = try #require(Art.picture(name, scale: 3, isNight: false), "\(name)"), px = try #require(p.image.dataProvider?.data) as Data, w = p.image.width, h = p.image.height
        let ax = Int((p.anchor.x * Double(w)).rounded()), ay = Int((p.anchor.y * Double(h)).rounded())
        var all = Set<SIMD2<Int>>()
        for y in 0..<h { for x in 0..<w where px[y * p.image.bytesPerRow + x * 4 + 3] > 235 { all.insert(SIMD2(x - ax, h - 1 - y - ay)) } }
        return all
    }
    private func name(_ f: Folk, _ side: Side, _ frame: Frame, _ isFoe: Bool) -> String { "\(f.name)-\(side.rawValue)-\(frame.name)\(isFoe ? "-foe" : "")" }

    /// Cutting pictures out must not unpack the file again, or every new page and raid stands still for seconds.
    @Test func aSheetIsUnpackedOnceAndGivenBack() async throws {
        let sheet = Art.Sheet(URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../Sources/NovrinClanKeep/Art/troops0.heic"), rest: 0.3)
        let first = try #require(sheet.open()), clock = ContinuousClock()
        let c = try #require(CGContext(data: nil, width: 64, height: 64, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        let took = clock.measure { for n in 0..<100 { c.draw(sheet.open()!.cropping(to: CGRect(x: n * 8, y: n * 8, width: 200, height: 200))!, in: CGRect(x: 0, y: 0, width: 64, height: 64)) } }
        #expect(sheet.openings == 1 && first === sheet.open())
        #expect(took < .milliseconds(500), "a hundred pictures took \(took)")
        for _ in 0..<400 where sheet.isOpen { try await Task.sleep(for: .milliseconds(20)) }
        #expect(!sheet.isOpen)
        #expect(sheet.open() != nil && sheet.openings == 2)
    }
    @Test func feetStandOnTheGroundPoint() throws {
        #expect(Art.troops == Set(Troops.folk.compactMap { Troop(rawValue: $0.name) }) && Art.troops.count == Troops.folk.count)
        for f in Troops.folk where !f.flies || !f.tips.isEmpty { for side in Side.allCases { for frame in Frame.all {
            let feet = Troops.feet(f, side, frame), middle = CGPoint(x: (feet[0].at.x + feet[1].at.x) / 2, y: (feet[0].at.y + feet[1].at.y) / 2)
            #expect(hypot(middle.x, middle.y) <= 1, "\(f.name) \(side) \(frame.name): its feet are not round the ground point")
            let low = try #require(feet.compactMap(\.lowest).min { $0.y < $1.y }, "\(f.name) \(frame.name) flies")
            for isFoe in [false, true] {
                let n = name(f, side, frame, isFoe), x = Int((low.x * 3).rounded())
                let sole = try #require(solid(n).filter { abs($0.x - x) <= 4 }.map(\.y).min(), "\(n)")
                #expect(abs(Double(sole) / 3 - low.y) <= 1, "\(n): the shoe ends at \(Double(sole) / 3), the ground is at \(low.y)")
            }
        } } }
    }
    /// A flyer has no feet: the field lifts its picture, so its shadow lies as much lower, and the flyer stays well above it.
    @Test func flyersHoverOverTheirShadow() throws {
        #expect(Troops.folk.filter(\.flies).map(\.name) == Troops.folk.map(\.name).filter { Troop(rawValue: $0)?.flies == true } && Troops.folk.contains(where: \.flies))
        let ground = Double(Iso.point(0, 0, -0.7).y)
        for f in Troops.folk where f.flies { for side in Side.allCases { for frame in Frame.all { for isFoe in [false, true] {
            let n = name(f, side, frame, isFoe), low = try Double(#require(solid(n).map(\.y).min())) / 3
            // One with claws strikes by swooping down, but never into the ground; its claws then lie over its shadow
            let swoops = !f.tips.isEmpty && ["strike2", "strike3", "strike4"].contains(frame.name)
            #expect(low > ground + (swoops ? 0 : 10), "\(n) ends at \(low), its ground is at \(ground)")
            if swoops { continue }
            let p = try #require(Art.picture(n, scale: 3, isNight: false)), px = try #require(p.image.dataProvider?.data) as Data, w = p.image.width, h = p.image.height
            var all = 0.0, x0 = 0.0, y0 = 0.0
            for y in 0..<h { for x in 0..<w {
                let a = Double(px[y * p.image.bytesPerRow + x * 4 + 3]), at = Double(h - 1 - y) / 3 - p.anchor.y * Double(h) / 3
                if at < low - 1 { all += a; x0 += a * (Double(x) / 3 - p.anchor.x * Double(w) / 3); y0 += a * at }
            } }
            #expect(all > 0 && abs(x0 / all) < 8 && abs(y0 / all - ground) < 8, "\(n): its shadow is round \(x0 / all), \(y0 / all)")
        } } } }
    }
    /// The hit is seen right at the blow, the wind-up before the next one.
    @Test func blowsHitWhenTheyStrike() {
        #expect(Set(Troops.folk.map(\.name)) == ["spear", "bull", "slinger", "magpie", "herb", "gunner", "robot", "drone", "tank", "ram", "owl", "storm", "copter", "jet", "medic", "engineer", "car"])
        // The Ram Crew is spent in its one blow, so nothing of it is seen afterwards
        for t in Art.troops where t != .ram {
            let beat = TroopArt.beat(t), all = (0..<beat).map { TroopArt.strikeFrame(since: $0, beat: beat) }
            #expect(beat == t.arms.every, "\(t)")
            #expect(all.first == 2 && all.suffix(4) == [0, 0, 1, 1] && Set(all.compactMap { $0 }) == Set(0..<5), "\(t)")
            #expect(TroopArt.strikeFrame(since: beat, beat: beat) == nil, "\(t)")
        }
    }
    @Test func shapesDiffer() throws {
        for side in Side.allCases { for frame in Frame.all {
            let all = try Troops.folk.map { try solid(name($0, side, frame, false)) }
            for a in all.indices { for b in all.indices where a < b {
                let same = Double(all[a].intersection(all[b]).count) / Double(all[a].union(all[b]).count)
                #expect(same < 0.6, "\(Troops.folk[a].name) and \(Troops.folk[b].name), \(side) \(frame.name): \(same)")
            } }
        } }
    }
    /// The colours of `solid`, by place.
    private func painted(_ name: String) throws -> [SIMD2<Int>: SIMD3<Int>] {
        let p = try #require(Art.picture(name, scale: 3, isNight: false), "\(name)"), px = try #require(p.image.dataProvider?.data) as Data, w = p.image.width, h = p.image.height
        let ax = Int((p.anchor.x * Double(w)).rounded()), ay = Int((p.anchor.y * Double(h)).rounded())
        var all: [SIMD2<Int>: SIMD3<Int>] = [:]
        for y in 0..<h { for x in 0..<w { let i = y * p.image.bytesPerRow + x * 4; if px[i + 3] > 235 { all[SIMD2(x - ax, h - 1 - y - ay)] = SIMD3(Int(px[i]), Int(px[i + 1]), Int(px[i + 2])) } } }
        return all
    }
    /// Heroes are told apart by outline and colour together: a place counts as the same only if its colour is too. Their outlines alone
    /// share more than those of the troops (up to 0.73 upright, 0.78 fallen), as most of them are tall people.
    /// The heroes: every moment and the card are there, each stands on its ground point, and none looks like another.
    @Test func heroesAreWholeAndDiffer() throws {
        let all = Heroes.first + Heroes.second, moments = Frame.all.map(\.name) + ["fallen"]
        #expect(all.map(\.folk.name) == ["knight", "mage", "frost", "witch", "hunter", "tamer", "druid", "paladin", "rogue", "necromancer", "bard", "smith"] && all.filter(\.hasFoe).map(\.folk.name) == ["knight", "mage", "witch"])
        for (set, heroes) in [("heroes1", Heroes.first), ("heroes2", Heroes.second)] {
            let names = heroes.flatMap { h in (h.hasFoe ? ["", "-foe"] : [""]).flatMap { foe in ["\(h.folk.name)-portrait\(foe)"] + Side.allCases.flatMap { side in moments.map { "\(h.folk.name)-\(side.rawValue)-\($0)\(foe)" } } } }
            #expect(Set(try #require(Art.indexes[set]).sprites.keys) == Set(names))
        }
        for side in Side.allCases { for moment in moments {
            let shapes = try all.map { try painted("\($0.folk.name)-\(side.rawValue)-\(moment)") }
            for a in all.indices { for b in all.indices where a < b {
                let both = shapes[a].filter { shapes[b][$0.key] != nil }, alike = both.filter { { let d = $0 &- $1; return max(abs(d.x), abs(d.y), abs(d.z)) < 48 }($0.value, shapes[b][$0.key]!) }
                let same = Double(alike.count) / Double(shapes[a].count + shapes[b].count - both.count)
                #expect(same < 0.6, "\(all[a].folk.name) and \(all[b].folk.name), \(side) \(moment): \(same)")
            } }
        } }
        for h in all { for side in Side.allCases { for frame in Frame.all {
            let feet = Troops.feet(h.folk, side, frame).map(\.at)
            #expect(hypot(feet[0].x + feet[1].x, feet[0].y + feet[1].y) <= 2, "\(h.folk.name) \(side) \(frame.name): its feet are not round the ground point")
        } } }
    }
}

/// In the evening only light is added: where there is neither building nor light, the field shows through.
@Test func eveningLightHasNoBackground() throws {
    for name in Art.indexes.values.flatMap(\.glows.keys) {
        let p = try #require(Art.picture(name, scale: 1, isNight: true)), px = try #require(p.image.dataProvider?.data) as Data, w = p.image.width, h = p.image.height
        // Night itself is blue, so black that covers the field can only be the background of a lamp's light
        var black = 0
        for y in 0..<h { for x in 0..<w { let i = y * p.image.bytesPerRow + x * 4; if px[i + 3] > 200, px[i + 2] < 20, px[i] < 20 { black += 1 } } }
        #expect(black < 20, "\(name)")
    }
}

/// Levels 9, 13 and 17 each bring a new look to everything that goes that high, for both clans, by day and in the evening.
@Test(arguments: Kind.buildings + [.wall, .fence]) func theHighestLevelsAreDressed(_ k: Kind) throws {
    func data(_ level: Int, _ isFoe: Bool, _ isNight: Bool) throws -> Data {
        let p = k.isWall ? BuildingArt.wall(level, isFoe ? 3 : 1, isLive: k == .fence, scale: 1, isNight: isNight) : BuildingArt.picture(k, level: level, isFoe: isFoe, scale: 1, isNight: isNight)
        #expect(p.image.width > 2); return try #require(p.image.dataProvider?.data) as Data
    }
    let top = k.top(keep: Rules.top)
    for (isFoe, isNight) in [(false, false), (true, true)] {
        let steps = try [8, 9, 13, 17].filter { $0 <= top }.map { try data($0, isFoe, isNight) }
        #expect(Set(steps).count == steps.count)
        if top >= 12 { for l in 10...12 { #expect(try data(l, isFoe, isNight) == steps[1]) } }
    }
    #expect(top < 9 || k.isWall || Art.building(k, level: 9, isFoe: true) != Art.building(k, level: 9, isFoe: false))
}

/// The beasts wear one colouring each, and some are far longer than people: where they stand is told by their shadow.
struct BeastArtTests {
    private static let names = ["wolf", "boar", "bear", "bat", "spider", "troll", "wyrm", "dragon"], flyers = ["bat", "wyrm", "dragon"]
    private func moments(_ beast: String) -> [String] { Moment.all.map(\.name) + (beast == "troll" ? ["stone"] : []) }
    private func solid(_ name: String) throws -> Set<SIMD2<Int>> { try TroopArtTests().solid(name) }

    /// The middle of what is seen of its shadow, in points from its ground point.
    private func shadow(_ name: String) throws -> CGPoint {
        let p = try #require(Art.picture(name, scale: 3, isNight: false), "\(name)"), px = try #require(p.image.dataProvider?.data) as Data, w = p.image.width, h = p.image.height
        var all = 0.0, x0 = 0.0, y0 = 0.0
        for y in 0..<h { for x in 0..<w { let a = Double(px[y * p.image.bytesPerRow + x * 4 + 3]); if a > 20, a < 200 { all += a; x0 += a * Double(x); y0 += a * Double(h - 1 - y) } } }
        return CGPoint(x: (x0 / all - p.anchor.x * Double(w)) / 3, y: (y0 / all - p.anchor.y * Double(h)) / 3)
    }

    @Test func everyMomentIsThere() {
        #expect(Set(Beasts.sets.keys) == Set(Self.names) && Moment.all.count == 15)
        for beast in Self.names {
            let all = Side.allCases.flatMap { side in moments(beast).map { "\(beast)-\(side.rawValue)-\($0)" } }
            #expect(Set(Art.indexes[beast]?.sprites.keys.map { $0 } ?? []) == Set(all), "\(beast)")
        }
    }
    @Test func theyStandOnTheirSquare() throws {
        for beast in Self.names { for side in Side.allCases { for moment in moments(beast) {
            let n = "\(beast)-\(side.rawValue)-\(moment)", flies = Self.flyers.contains(beast), shade = try shadow(n)
            // The field lifts a flyer, so its ground lies as much lower, asleep too
            let lift = flies ? Double(Iso.point(0, 0, -0.7).y) : 0, at = Iso.ground(CGPoint(x: shade.x, y: shade.y - lift))
            // A blow reaches out, and a dragon lies along more than one square
            let far = moment.hasPrefix("strike") || (moment == "fallen" && beast != "bat" && flies) ? 1 : 0.5
            #expect(max(abs(at.x), abs(at.y)) < far, "\(n): its shadow is round \(at)")
            if flies, moment != "fallen" {
                let all = try solid(n), middle = Double(all.map(\.y).reduce(0, +)) / Double(all.count) / 3
                #expect(middle > shade.y + 20, "\(n) is at \(middle), its shadow at \(shade.y)")
            }
        } } }
    }
    /// Neither two beasts in the same moment, nor two moments of a beast.
    @Test func noTwoLookTheSame() throws {
        for side in Side.allCases {
            let all = try Self.names.map { beast in try moments(beast).map { try solid("\(beast)-\(side.rawValue)-\($0)").filter { $0.x % 2 == 0 && $0.y % 2 == 0 } } }
            func same(_ a: Set<SIMD2<Int>>, _ b: Set<SIMD2<Int>>) -> Double { Double(a.intersection(b).count) / Double(a.union(b).count) }
            for a in all.indices { for b in all.indices where a < b { for k in Moment.all.indices {
                let s = same(all[a][k], all[b][k])
                #expect(s < 0.7, "\(Self.names[a]) and \(Self.names[b]), \(side) \(Moment.all[k].name): \(s)")
            } } }
            for (a, beast) in all.enumerated() { for i in beast.indices { for j in beast.indices where i < j {
                let s = same(beast[i], beast[j])
                #expect(s < 0.98, "\(Self.names[a]) \(side) \(moments(Self.names[a])[i]) and \(moments(Self.names[a])[j]): \(s)")
            } } }
        }
    }
}
