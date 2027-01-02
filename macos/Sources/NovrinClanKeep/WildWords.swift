import KeepCore

/// Wild beasts in words.
enum WildWords {
    static let title = "Wild beasts at home"
    /// "6 wolves and 2 bears".
    static func who(_ b: Beasts?) -> String { (b?.packs ?? []).map { count($0.troop, $0.count) }.joined(separator: " and ") }
    static func near(_ p: Realm.Prowl) -> String { "Beasts at the edge of the woods: \(who(p.battle.setup.beasts))" }
    private static func count(_ t: Troop, _ n: Int) -> String {
        if t == .wyrm || t == .dragon { return "the \(t.name)" }
        let one = t.name.lowercased()
        return n == 1 ? "1 \(one)" : "\(n) \(t == .wolf ? "wolves" : one + "s")"
    }
}
