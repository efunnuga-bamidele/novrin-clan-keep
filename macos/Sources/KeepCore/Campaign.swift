/// One village of the campaign.
public struct Village: Sendable, Identifiable {
    /// From 1. Saved stars go by it.
    public let id: Int
    public let name: String, word: String
    /// The Keep level that is enough to win here.
    public let level: Int
    public let base: Base
    public var land: Land { Land.allCases[min((id - 1) / 6, 4)] }
    public var loot: Purse { Village.loot(level) }
    static func loot(_ level: Int) -> Purse {
        let n = [170, 380, 720, 1200, 1900, 2800, 3900, 5200, 6700, 8400, 10_300, 12_400, 14_700, 17_200, 19_900, 22_800, 25_900, 29_200, 32_700, 36_400][min(max(level, 1), Rules.top) - 1]
        return Purse(stone: n, honey: n * 3 / 4)
    }
    /// Once for each new star.
    public var gift: Purse { Purse(stone: loot.stone / 3, honey: loot.honey / 3) }
}

public enum Land: String, Codable, CaseIterable, Sendable {
    case shore, vale, moor, cliffs, fells
    public var name: String { switch self { case .shore: "Reed Shore"; case .vale: "Birch Vale"; case .moor: "Red Moor"; case .cliffs: "Salt Cliffs"; case .fells: "High Fells" } }
}

/// Reads a village from a short text. `r a b c d` is a ring of walls, `l a b c d` a line, `- x y` takes a wall away; a letter as in `Base.text`
/// sets a building with its upper corner on x y. In front of any of them: `x` or `y` sets a second one mirrored left to right or top to
/// bottom, `2` turned round the middle, `4` all four. A number after the letter is its level, otherwise that of the village.
enum Drawing {
    static let kinds: [Character: Kind] = ["K": .keep, "q": .quarry, "h": .hive, "S": .stoneyard, "C": .cellar, "G": .green, "D": .drill, "Y": .smithy, "U": .hut, "N": .nest, "T": .thrower, "B": .bramble, "L": .sunglass, "A": .kite, "I": .works, "M": .gunpost, "R": .rockets, "Z": .shock]
    static func base(_ text: String, level: Int, wall: Int, arms: Int) -> Base {
        var walls = Set<Spot>(), buildings: [Building] = []
        for part in text.split(whereSeparator: { $0 == ";" || $0 == "\n" }) {
            let words = part.split(separator: " ")
            guard var head = words.first.map(String.init) else { continue }
            let n = words.dropFirst().compactMap { Int($0) }
            var fold = Character("1")
            if head.count > 1, let f = head.first, "xy24".contains(f) { fold = f; head.removeFirst() }
            let sign = head.removeFirst(), own = Int(head)
            func turns(_ s: Spot, _ size: Int) -> [Spot] {
                let a = Spot(32 - s.x - size, s.y), b = Spot(s.x, 32 - s.y - size), c = Spot(32 - s.x - size, 32 - s.y - size)
                return switch fold { case "x": [s, a]; case "y": [s, b]; case "2": [s, c]; case "4": [s, a, b, c]; default: [s] }
            }
            switch sign {
            case "r", "l":
                precondition(n.count == 4, "wall in \(part)")
                for x in min(n[0], n[2])...max(n[0], n[2]) { for y in min(n[1], n[3])...max(n[1], n[3]) where sign == "l" || x == n[0] || x == n[2] || y == n[1] || y == n[3] { walls.formUnion(turns(Spot(x, y), 1)) } }
            case "-":
                for s in turns(Spot(n[0], n[1]), 1) { walls.remove(s) }
            default:
                guard let k = kinds[sign], n.count == 2 else { preconditionFailure("unknown: \(part)") }
                for s in Set(turns(Spot(n[0], n[1]), k.size)).sorted() { buildings.append(Building(id: buildings.count + 1, k, min(own ?? (k.isDefence || k == .keep ? arms : level), Rules.top), at: s)) }
            }
        }
        // A building stands where it was drawn; walls give way
        for b in buildings { walls.subtract(b.spots) }
        return Base(buildings: buildings, walls: walls, wallLevel: min(wall, Rules.top))
    }
}

public enum Campaign {
    /// Name, a word about it, the level of the Keep that is enough, the levels of the walls and of all that defends, the drawing.
    typealias Line = (name: String, word: String, level: Int, wall: Int, arms: Int, drawing: String)
    static let lines: [Line] = [
        // Reed Shore
        ("Otter Landing", "One Arrow Nest, no walls. Land where it cannot reach you yet.", 1, 1, 1,
         "K 14 14; N 20 15; q 10 11; h 10 19; G 19 20"),
        ("Heron Steps", "Two nests on two sides. Take one, then the other.", 1, 1, 1,
         "K 14 14; 2N 11 9; q 19 10; h 9 17; S 14 21; l 10 13 10 16; l 21 15 21 18"),
        ("Reed Fence", "The fence has a gate. Walkers find it by themselves.", 1, 1, 1,
         "K 14 14; r 11 11 20 20; - 15 20; - 16 20; N 12 12; N 18 18; N 22 9; q 8 14; h 22 16; C 14 23"),
        ("Swan Ferry", "The stores lie outside. Magpies like that.", 2, 1, 2,
         "K 14 14; r 12 12 19 19; T 14 9; xN 9 15; 2S 7 8; 2C 22 8; q 14 24; h 17 24; - 15 19"),
        ("Mudbank", "The first Stone Thrower. Do not land everybody in one heap.", 2, 1, 2,
         "K 14 14; T 15 19; 2N 10 12; q 7 17; h 20 9; S 9 21; G 21 21; l 9 11 9 15; l 12 18 19 18"),
        ("Drowned Oak", "One small gate, on the far side. Go round, or bring slingers.", 2, 2, 2,
         "K 14 14; r 10 10 21 21; - 14 21; - 15 21; 2T 11 11; 2N 19 11; xq 7 15; yh 15 6; S 23 22"),
        // Birch Vale
        ("Fox Hollow", "The Bramble Ring sits in the middle. Slingers stay out of its reach.", 3, 2, 4,
         "K 17 13; B 12 14; N 11 10; N 11 18; T 17 18; N5 17 10; r 9 9 22 21; l 15 9 15 21; xS 4 13; q 12 24; h 18 24; G 12 5; C 18 5"),
        ("Birch Gate", "Two courts, one behind the other.", 3, 2, 2,
         "K 14 11; r 10 9 21 21; l 10 16 21 16; B 15 18; 2N 11 13; T 12 18; xq 7 10; xh 7 18; S 14 23; C 11 5; N 15 6; T 19 10"),
        ("Three Kilns", "Three small forts. Together they cover each other.", 3, 3, 6,
         "K 14 14; r 13 13 18 18; r 7 7 11 11; N 8 8; T 8 10; r 21 7 25 11; N 23 8; B 22 10; r 14 21 18 25; T 15 22; N 16 24; xq 8 15; h 8 21; C 22 20"),
        ("Long Barn", "Narrow and long. The short side has fewer nests.", 3, 3, 3,
         "K 14 14; r 5 12 26 19; l 12 12 12 19; l 19 12 19 19; xN 8 13; xT5 8 17; xB 10 15; N 15 18; xS 5 21; xC 5 8; q 14 21; h 16 9"),
        ("Miller’s Bend", "The Sunglass burns one at a time. Give it many small targets.", 4, 3, 3,
         "K 11 14; T 10 12; L 17 15; r 9 11 20 20; 2T 12 7; xN 7 9; xN 7 21; B 17 12; B 17 18; l 6 13 6 18; xS 3 14; q 14 23; h 10 23; C 18 4"),
        ("Wasp Orchard", "Hives everywhere, and four nests over them.", 4, 3, 4,
         "K 14 14; 4N 10 10; r 9 9 22 22; r 13 13 18 18; 4h 6 6; T 15 19; T 15 11; B 11 15; L 19 15; G 15 25; S 14 4"),
        // Red Moor
        ("Heather Ring", "Ring in ring. Whoever is stuck at the outer one stands under all throwers.", 4, 4, 6,
         "K 14 14; r 7 7 24 24; r 12 12 19 19; 4N 9 9; 2T 15 9; yB 9 15; L 21 15; xS 3 14; C 14 26; q 9 4; h 21 4"),
        ("Peat Cut", "A trench of walls leads straight to the Bramble.", 4, 4, 4,
         "K 14 8; l 12 6 12 25; l 19 6 19 25; l 12 6 19 6; l 12 13 19 13; B 15 15; B 15 20; xT 9 11; xN 9 17; xN 13 23; xN 11 3; T 15 4; L 15 17; xS 5 14; xC 5 20; q 8 6; h 22 6"),
        ("Rust Hill", "The throwers stand in front, the rest behind. Reach the blind spot.", 5, 5, 5,
         "K 14 18; r 11 16 20 24; r 6 7 25 14; xT 8 9; xT 12 9; B 15 11; xN 7 12; xN 12 22; xB 12 16; L 15 14; A 15 23; 2S 4 17; 2C 25 17; q 5 24; h 25 25; xT 8 25; B 13 25; L 17 25"),
        ("Bell Pits", "Six small pits, each with its own guard.", 5, 5, 5,
         "K 14 14; r 13 13 18 18; 4T 9 9; r 8 8 11 11; r 20 8 23 11; r 8 20 11 23; r 20 20 23 23; xN 9 13; xN 9 17; yB 15 10; L7 19 15; A 11 15; xS 4 14; yC 14 4; 4q 5 5"),
        ("Crow Parliament", "Kite Lances guard the Keep. Flyers must wait until they are gone.", 5, 4, 6,
         "K 14 14; r 9 9 22 22; l 9 13 22 13; l 9 18 22 18; 4N 10 10; 4T 14 10; 2B 11 15; L 18 19; A 12 19; A 18 11; xS 4 8; xC 4 20; yq 15 5; G 5 14"),
        ("Fire Watch", "Two Sunglasses. Bullhides alone will not do here.", 5, 5, 5,
         "K 14 14; r 10 10 21 21; r 6 6 25 25; 2L 12 12; 2B 18 12; 4N 8 8; 2T 15 8; 2T 8 15; A 15 19; xS 3 9; xC 3 20; yq 15 3"),
        // Salt Cliffs
        ("Gull Stairs", "Three terraces. The Keep is on the last one.", 6, 5, 7,
         "K 14 6; r 11 4 20 11; r 8 11 23 17; r 5 17 26 24; xT 9 13; T 15 15; xN 12 13; xB 11 9; L 15 11; xN 7 19; xT 11 20; B 15 19; xA 18 18; L 15 22; xS 4 12; xC 4 6; q 12 26; h 18 26; xT 8 4; xN 8 7; xA 12 5"),
        ("Salt Pans", "Wide open squares, and nothing between you and the throwers.", 6, 6, 8,
         "K 14 14; r 12 12 19 19; 4T 10 10; yL 13 10; xB 9 15; 4N 6 7; yA 17 20; l 9 9 14 9; l 17 9 22 9; l 9 22 14 22; l 17 22 22 22; l 9 9 9 13; l 9 18 9 22; l 22 9 22 13; l 22 18 22 22; yS 14 4; xC 4 14; 2q 10 5; 2h 20 5"),
        ("White Stack", "Four Bramble Rings round the Keep.", 6, 7, 7,
         "K 14 14; r 11 11 20 20; 4B 12 12; r 7 7 24 24; 4N 8 8; yL 15 8; xT 8 15; 2T 12 8; 2A 18 8; 2T 8 11; xS 4 10; xC 4 19; yq 12 4; yh 18 4"),
        ("Cormorant Rock", "The cellar is the bait. The brambles know it.", 6, 6, 7,
         "K 17 14; r 15 11 24 20; r 6 9 15 22; C 9 14; C 9 18; S 9 10; B 12 14; B 12 18; B 12 11; 2T 16 12; T 22 18; L 21 15; L 13 16; yN 7 12; yN 19 12; N 22 12; A 17 18; A 12 20; T 7 15; q 12 25; h 16 25; S 16 5; G 11 4"),
        ("Brine Lock", "Every court is closed. Bring rams, and save some for the last wall.", 6, 6, 7,
         "K 14 14; r 6 6 25 25; l 12 6 12 25; l 19 6 19 25; l 6 12 25 12; l 6 19 25 19; 4T 9 9; 4N 7 7; yL 15 9; xB 9 15; xA 7 15; xA 10 13; B 15 23; xN 13 23; 2S 3 10; 2C 26 10; q 15 3; h 15 27"),
        ("Tide Mill", "It turns like a wheel. No side is the weak one.", 6, 7, 8,
         "K 14 14; r 12 12 19 19; l 12 5 12 12; l 19 19 19 26; l 19 12 26 12; l 5 19 12 19; r 5 5 26 26; 2T 14 8; 2T 21 14; 2N 9 9; 2N 21 9; 2B 10 14; 2L 16 10; 2A 8 14; 2T 7 21; 2S 14 3; 2C 22 23; 2q 7 11; 2h 22 7"),
        // High Fells
        ("Raven Court", "Nothing flies here for long.", 7, 7, 8,
         "K 14 14; r 12 12 19 19; r 6 6 25 25; l 6 15 12 15; l 19 16 25 16; l 15 6 15 12; l 16 19 16 25; 4A 10 10; 4T 8 8; 4N 13 7; xB 9 13; xB 9 17; 2L 17 10; 2T 7 13; N 7 17; N 23 13; 2T7 12 10; 2L 10 8; 2B 10 23; 2S 7 19; 2C 22 19; xq 3 15; yh 15 3"),
        ("Cairn Hall", "The gates are open. They are meant to be.", 7, 7, 7,
         "K 14 14; r 11 11 20 20; r 5 5 26 26; - 15 5; - 16 5; - 15 26; - 16 26; yB 15 7; yB 15 11; 4T 11 7; 4N 7 7; xL 12 15; xT 7 13; xA 7 17; xL 9 14; xB 9 17; B 11 21; T 13 23; yL 17 7; xN 9 21; yA 13 9; 2S 6 10; 2C 23 10; xq 3 15; yh 18 3"),
        ("Wolf Stile", "Seven throwers. Spread out, and keep moving.", 7, 7, 7,
         "K 14 14; r 12 12 19 19; r 7 7 24 24; 4T 10 9; 2B 12 9; 2T 13 22; 4T 8 12; yL 15 10; xB6 10 15; 4N 8 8; yA 15 22; xA 22 15; xS 3 11; xC 3 18; yq 11 4; yh 18 4"),
        ("Storm Gate", "All kinds of defence, each at its best place. Look before you land.", 8, 8, 8,
         "K 14 14; r 11 11 20 20; r 6 6 25 25; 4B 12 12; 4T 9 8; 4N 7 11; xL 9 15; yL 15 9; 4A 11 9; xN 7 15; 2T 17 7; 2B 9 12; T 9 17; 2T 7 13; yN 15 7; 4N 7 7; xS 3 10; xC 3 19; yq 10 3; yh 20 3"),
        ("Icebound", "The walls are as strong as they get. Roots open them at once.", 8, 8, 7,
         "K 14 14; r 13 13 18 18; r 9 9 22 22; r 6 6 25 25; 4T 10 10; 4N 7 7; 4B 11 13; yL 15 10; xL 7 15; yA 15 7; 2T 17 7; yA 13 10; 2N 23 17; L 11 15; T 19 15; 2A 7 11; 4N 11 7; xS 3 9; xC 3 20; 2q 7 18; 2B 7 20; T 9 23; h 15 26"),
        ("The High Keep", "The oldest clan of the Fells. Here everything counts that you have learnt.", 8, 8, 8,
         "K 14 14; r 12 12 19 19; r 9 9 22 22; r 5 5 26 26; l 5 15 9 15; l 22 16 26 16; l 16 5 16 9; l 15 22 15 26; 4L 10 10; 4T 13 10; 4B 10 13; yT 15 6; xT 10 15; 4N 6 6; 2T 6 10; 4A 10 6; 4N 13 7; 2S 6 16; 2C 6 19; 2B 7 8; 2q 15 3; 2h 7 13"),
    ]
    public static let villages: [Village] = lines.indices.map { village($0) }
    /// With other levels than its own, for measuring.
    public static func village(_ n: Int, wall: Int? = nil, arms: Int? = nil) -> Village {
        let l = lines[n]
        return Village(id: n + 1, name: l.name, word: l.word, level: l.level, base: Drawing.base(l.drawing, level: l.level, wall: wall ?? l.wall, arms: arms ?? l.arms))
    }
    public static func setup(_ v: Village, _ force: Force, mix: Int, might: Int = 100) -> Setup {
        Setup(base: v.base, army: force.army(mix), ranks: force.ranks, helpLevel: force.helpLevel, loot: v.loot, might: might)
    }
}
