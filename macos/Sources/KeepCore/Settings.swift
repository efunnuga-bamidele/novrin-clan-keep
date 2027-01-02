public struct Settings: Codable, Equatable, Sendable {
    public enum Light: String, Codable, CaseIterable, Sendable {
        /// By itself: morning, noon, evening and night follow each other. `light` is always noon, and `dark` always evening, as before there were times of day.
        case cycle, system, morning, light, dark, night
    }
    public var light = Light.cycle
    public var hasSound = true, volume = 0.5
    /// Raising takes some seconds, or no time.
    public var hasTimes = true
    /// Raiders come by themselves now and then.
    public var hasRaiders = true
    /// People, animals and carts move in the village.
    public var hasLife = true
    /// Circles that show how far defences reach, during a raid.
    public var showsReach = false
    public var showsElder = true, hasSeenLesson = false
    /// The Elder spoke of roads once.
    public var hasHeardOfRoads = false
    public var speed = 1
    /// Heroes chosen for raids, also while one of them rests.
    public var raidHeroes: [Troop] = []
    /// Quarters by which the view is turned; nil is not turned.
    public var turn: Int?
    public init() {}
    /// A setting that is missing or not known takes its usual value.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self), u = Settings()
        func get<T: Decodable>(_ k: CodingKeys, _ usual: T) -> T { (try? c.decode(T.self, forKey: k)) ?? usual }
        light = get(.light, u.light); hasSound = get(.hasSound, u.hasSound); hasTimes = get(.hasTimes, u.hasTimes); hasRaiders = get(.hasRaiders, u.hasRaiders); hasLife = get(.hasLife, u.hasLife)
        // Before there were times of day every village followed the Mac's look unless light or dark was chosen; such a file knows of no heroes either
        if light == .system, !c.contains(.raidHeroes) { light = .cycle }
        showsReach = get(.showsReach, u.showsReach); showsElder = get(.showsElder, u.showsElder); hasSeenLesson = get(.hasSeenLesson, u.hasSeenLesson); hasHeardOfRoads = get(.hasHeardOfRoads, u.hasHeardOfRoads)
        turn = (try? c.decode(Int.self, forKey: .turn)).flatMap { (1...3).contains($0) ? $0 : nil }
        raidHeroes = Array(get(.raidHeroes, u.raidHeroes).filter(\.isHero).prefix(Rules.mostCalled))
        let v = get(.volume, u.volume)
        volume = v.isFinite ? min(1, max(0, v)) : u.volume
        speed = [1, 2, 4].contains(get(.speed, 1)) ? get(.speed, 1) : 1
    }
}

/// The battles that can be seen again, the newest first.
public struct Chronicle: Codable, Equatable, Sendable {
    public struct Entry: Codable, Equatable, Sendable, Identifiable {
        public let id: Int, target: Realm.Target, replay: Replay, outcome: Outcome
        /// Seconds since 1970.
        public let date: Double
    }
    public static let most = 20
    public private(set) var entries: [Entry] = []
    public init() {}
    public mutating func add(_ r: Realm.Report, _ replay: Replay, date: Double) {
        guard !entries.contains(where: { $0.id == r.id && $0.date == date }) else { return }
        entries.insert(Entry(id: r.id, target: r.target, replay: replay, outcome: r.outcome, date: date), at: 0)
        entries = Array(entries.prefix(Self.most))
    }
    public var isSound: Bool { entries.count <= 100 && entries.allSatisfy { $0.target.isSound && $0.replay.isSound && $0.date.isFinite && (0...100).contains($0.outcome.share) } }
}
