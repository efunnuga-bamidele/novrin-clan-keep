// The day, the year and the weather. All of it follows from seconds of play and the village's own number, never from chance, and none of it takes anything away.

public enum DayTime: String, Codable, CaseIterable, Sendable {
    case morning, noon, evening, night
    public var name: String { switch self { case .morning: "Morning"; case .noon: "Noon"; case .evening: "Evening"; case .night: "Night" } }
    public var next: DayTime { let all = Self.allCases; return all[(all.firstIndex(of: self)! + 1) % all.count] }
}

public enum Season: String, Codable, CaseIterable, Sendable {
    case spring, summer, autumn, winter
    public var name: String { switch self { case .spring: "Spring"; case .summer: "Summer"; case .autumn: "Autumn"; case .winter: "Winter" } }
    /// The goods it hastens, and by how much, in hundredths.
    var gifts: Set<Goods> {
        switch self { case .spring: [.eggs, .milk, .meat, .wool]; case .summer: [.grain]; case .autumn: [.fruit, .flour]; case .winter: [.iron, .coal, .clay, .bricks, .steel, .tools, .cloth] }
    }
    static let gift = 10
    public var about: String {
        let what = switch self { case .spring: "Animals give"; case .summer: "Fields bring"; case .autumn: "Orchards and mills bring"; case .winter: "Mines and workshops make" }
        return "\(what) \(Self.gift)% more."
    }
}

public enum Weather: String, Codable, CaseIterable, Sendable {
    case clear, rain, mist, snow, storm
    public var name: String { switch self { case .clear: "Clear"; case .rain: "Rain"; case .mist: "Mist"; case .snow: "Snow"; case .storm: "Thunderstorm" } }
}

/// What the clock of a village says. It begins in a spring morning.
public struct Sky: Codable, Equatable, Sendable {
    /// In seconds of play. Each time of day is as long as the others, and goes over into the next one at its end.
    public static let day = 1440.0, season = 3 * day, year = 4 * season, spell = 240.0, dusk = 60.0
    /// Seconds of play.
    public private(set) var clock: Double
    /// The village's own number, so that not every village has the same weather.
    public let number: UInt64
    static let most = 1e12
    public init(number: UInt64 = 0, clock: Double = 0) { self.number = number; self.clock = clock }
    var isSound: Bool { clock.isFinite && (0...Self.most).contains(clock) }

    private func part(_ whole: Double) -> Double { clock.truncatingRemainder(dividingBy: whole) }
    public var time: DayTime { DayTime.allCases[min(3, Int(part(Self.day) / (Self.day / 4)))] }
    /// How much of the next time of day there is already, from 0 to 1. It begins and ends gently.
    public var turning: Double {
        let quarter = Self.day / 4, s = max(0, (part(quarter) - (quarter - Self.dusk)) / Self.dusk)
        return s * s * (3 - 2 * s)
    }
    public var season: Season { Season.allCases[min(3, Int(part(Self.year) / Self.season))] }
    /// Each weather lasts a few minutes.
    public var weather: Weather {
        var d = Dice(number ^ (UInt64(clock / Self.spell) &+ 1) &* 0x9E37_79B9_7F4A_7C15)
        let n = d.below(100)
        return switch season {
        case .spring: n < 60 ? .clear : n < 85 ? .rain : .mist
        case .summer: n < 78 ? .clear : n < 90 ? .rain : .storm
        case .autumn: n < 50 ? .clear : n < 75 ? .rain : .mist
        case .winter: n < 50 ? .clear : n < 90 ? .snow : .mist
        }
    }
    /// Seconds until the next season.
    var untilSeason: Double { Self.season - part(Self.season) }
    mutating func go(_ seconds: Double) { clock = min(Self.most, clock + seconds) }
}

extension Realm {
    public var season: Season { sky?.season ?? .spring }
    /// How much of it is made in this season, in hundredths. Never less than 100.
    func bounty(_ g: Goods) -> Int { season.gifts.contains(g) ? 100 + Season.gift : 100 }
}
