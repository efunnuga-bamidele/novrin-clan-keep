import KeepCore

/// Heroes in the report after a battle and in the warning of an attack.
enum HeroWords {
    /// "Sir Alric was beaten and rests for 5 minutes." Nil when all of the player's heroes are well.
    static func beaten(_ b: Battle, isHome: Bool, _ r: Realm) -> String? {
        let down = (isHome ? b.guards : b.fighters).filter { $0.troop.isHero && !$0.isUp }.map(\.troop)
        let resting = (r.heroes ?? []).filter { down.contains($0.troop) && $0.rests != nil }
        guard let longest = resting.compactMap(\.rests).max() else { return nil }
        let minutes = max(1, Int((longest / 60).rounded(.up))), one = resting.count == 1
        return "\(list(resting.map(\.troop.ownName))) \(one ? "was" : "were") beaten and \(one ? "rests" : "rest") for \(minutes == 1 ? "a minute" : "\(minutes) minutes")."
    }
    /// "with a Witch and a Knight". Nil when raiders bring none.
    static func with(_ heroes: [Troop]) -> String? { heroes.isEmpty ? nil : "with \(list(heroes.map { "a \($0.name)" }))" }
    private static func list(_ all: [String]) -> String { all.count < 2 ? all.first ?? "" : all.dropLast().joined(separator: ", ") + " and " + all.last! }
}
