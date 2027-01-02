// The feasts of the year, one in each season, each with three tasks and a gift for each.
//
// They follow the year of the village (`Sky`), where a `Festival` follows the weeks of the calendar. Nobody has to take part:
// what was brought for a task that was not finished comes back when the season ends, and a gift that was earned comes by itself.

/// Stone, honey and coins that are given or taken.
public struct Gift: Codable, Equatable, Sendable {
    public var stone: Int, honey: Int, coins: Int
    public init(stone: Int = 0, honey: Int = 0, coins: Int = 0) { self.stone = stone; self.honey = honey; self.coins = coins }
    public var isEmpty: Bool { self == Gift() }
    /// "40 stone, 20 honey and 5 coins"
    public var text: String {
        let all = [(stone, "stone"), (honey, "honey"), (coins, coins == 1 ? "coin" : "coins")].filter { $0.0 > 0 }.map { "\($0.0) \($0.1)" }
        return all.count < 2 ? all.first ?? "nothing" : all.dropLast().joined(separator: ", ") + " and " + all.last!
    }
}

extension Season {
    public var feastName: String { switch self { case .spring: "Blossom Fair"; case .summer: "Midsummer Fires"; case .autumn: "Harvest Feast"; case .winter: "Long Night" } }
    public var feastAbout: String {
        switch self {
        case .spring: "Garlands hang over every door, and the whole village smells of cake."
        case .summer: "Fires burn on the hill, and nobody goes to bed before the sun does."
        case .autumn: "One long table, from the Keep to the gate, and a chair for everyone."
        case .winter: "A candle in every window, until the morning comes back."
        }
    }
    var tasks: [Realm.Feast.Task] {
        switch self {
        case .spring: [.init(.honey, "Bring honey for the blossom cakes"), .init(.train, "Train troops to carry the garlands"), .init(.raids, "Bring buildings down in raids, and ribbons home")]
        case .summer: [.init(.stone, "Bring stone for the rings around the fires"), .init(.train, "Train troops to carry the torches"), .init(.share, "Bring half of a village down in one raid, in hundredths")]
        case .autumn: [.init(.honey, "Bring honey for the mead"), .init(.stone, "Bring stone for new ovens"), .init(.raids, "Bring buildings down in raids before the table is laid")]
        case .winter: [.init(.honey, "Bring honey and wax for the candles"), .init(.stone, "Bring stone for warm hearths"), .init(.train, "Train troops to keep the long watch")]
        }
    }
}

extension Sky {
    /// Seasons since the village began. The first is 0.
    public var seasons: Int { Int(clock / Self.season) }
    public static func name(ofSeason n: Int) -> String { "\(Season.allCases[n % 4].name) of year \(n / 4 + 1)" }
}

extension Realm {
    public struct Feast: Codable, Equatable, Sendable {
        public struct Task: Equatable, Sendable {
            /// `honey` and `stone` are brought with `bring`; the others count by themselves.
            public enum Deed: Sendable { case honey, stone, train, raids, share }
            public let deed: Deed, title: String
            init(_ deed: Deed, _ title: String) { self.deed = deed; self.title = title }
            public var isBrought: Bool { deed == .honey || deed == .stone }
            func goal(_ keep: Int) -> Int {
                let l = Village.loot(keep)
                return switch deed { case .honey: max(20, l.honey / 8); case .stone: max(20, l.stone / 8); case .train: 4 + keep / 2; case .raids: keep < 5 ? 2 : 3; case .share: 50 }
            }
            /// All three of a feast together are less than the loot of one raid.
            func gift(_ keep: Int) -> Gift {
                let l = Village.loot(keep)
                return switch deed {
                case .honey: Gift(stone: l.stone / 5, coins: keep)
                case .stone: Gift(honey: l.honey / 4, coins: keep)
                case .train: Gift(honey: l.honey / 5)
                case .raids: Gift(stone: l.stone / 5, honey: l.honey / 5)
                case .share: Gift(stone: l.stone / 5, coins: 3 * keep)
                }
            }
        }
        /// Which season of the village it belongs to, and the Keep when it began: tasks and gifts stay as they were told.
        public let number: Int, keep: Int
        public internal(set) var done = [0, 0, 0], claimed = [false, false, false]
        /// Troops who were sent home and counted for nothing any more: so many must be trained before new ones count, also in the feasts that follow. Nil: none.
        var owed: Int?
        /// Troops who were trained above the goal while the gift waits. They go home first, and nothing is owed for them. Nil: none.
        var extra: Int?
        init(number: Int, keep: Int) { self.number = number; self.keep = keep }
        public var season: Season { Season.allCases[number % 4] }
        public var tasks: [Task] { season.tasks }
        public var goals: [Int] { tasks.map { $0.goal(keep) } }
        public var gifts: [Gift] { tasks.map { $0.gift(keep) } }
        func isSound(level: Int, sky: Sky?) -> Bool {
            guard let sky, (0...sky.seasons).contains(number), (1...level).contains(keep), done.count == 3, claimed.count == 3, (1...Realm.mostTroops).contains(owed ?? 1), (1...Realm.mostTroops).contains(extra ?? 1) else { return false }
            return zip(done, goals).allSatisfy { (0...$1).contains($0) } && zip(claimed, zip(done, goals)).allSatisfy { !$0 || $1.0 == $1.1 }
        }
    }

    /// Begins the feast of this season. True when it is a new one. Nothing of the last one is lost.
    @discardableResult public mutating func syncFeast() -> Bool {
        guard let sky, feast?.number != sky.seasons else { return false }
        if let f = feast {
            for (n, t) in f.tasks.enumerated() where !f.claimed[n] {
                if f.done[n] == f.goals[n] { give(f.gifts[n]) } else if t.isBrought { give(t.deed == .stone ? Gift(stone: f.done[n]) : Gift(honey: f.done[n])) }
            }
        }
        let owed = feast?.owed
        feast = Feast(number: sky.seasons, keep: level)
        feast!.owed = owed
        return true
    }
    /// Brings as much as there is and as is still missing. Gives back how much that was.
    @discardableResult public mutating func bring(toFeast n: Int) -> Int {
        guard var f = feast, f.tasks.indices.contains(n), f.tasks[n].isBrought else { return 0 }
        let isStone = f.tasks[n].deed == .stone, all = min(f.goals[n] - f.done[n], isStone ? stone : honey)
        guard all > 0, (try? pay(Kind.Price(stone: isStone ? all : 0, honey: isStone ? 0 : all))) != nil else { return 0 }
        f.done[n] += all; feast = f
        return all
    }
    @discardableResult public mutating func claimFeast(_ n: Int) -> Bool {
        guard var f = feast, f.tasks.indices.contains(n), !f.claimed[n], f.done[n] == f.goals[n] else { return false }
        give(f.gifts[n])
        f.claimed[n] = true
        // From here on whoever goes home is owed, or the same troops would bring the next gift
        if f.tasks[n].deed == .train { f.extra = nil }
        feast = f
        return true
    }
    mutating func give(_ g: Gift) { grant(coins: g.coins, stone: g.stone, honey: g.honey) }

    private mutating func celebrate(_ deed: Feast.Task.Deed, _ change: (Int) -> Int) {
        guard var f = feast, let n = f.tasks.firstIndex(where: { $0.deed == deed }), !f.claimed[n] else { return }
        f.done[n] = min(f.goals[n], max(0, change(f.done[n])))
        feast = f
    }
    /// One more, or one less. Whoever is sent home again was not trained for the feast, and who comes in the place of an old one is not new.
    mutating func celebrate(trained n: Int) {
        guard let f = feast else { return }
        if let t = f.tasks.firstIndex(where: { $0.deed == .train }), !f.claimed[t], f.done[t] == f.goals[t], n > 0 || f.extra != nil {
            let extra = min(Self.mostTroops, (f.extra ?? 0) + n)
            feast!.extra = extra > 0 ? extra : nil
            return
        }
        let owed = f.owed ?? 0, counts = f.tasks.indices.contains { f.tasks[$0].deed == .train && !f.claimed[$0] && f.done[$0] > 0 }
        if n > 0 ? owed > 0 : !counts { feast!.owed = owed == n ? nil : owed - n } else { celebrate(.train) { $0 + n } }
    }
    mutating func celebrate(_ o: Outcome) {
        if o.share > 0 { celebrate(.raids) { $0 + 1 } }
        celebrate(.share) { max($0, o.share) }
    }
}
