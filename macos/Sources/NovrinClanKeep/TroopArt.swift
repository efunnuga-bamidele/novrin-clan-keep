import CoreGraphics
import KeepCore

/// The little people of the clans. Told apart by their shape: what they carry, how they stand, how large they are.
enum TroopArt {
    enum Pose: Int, CaseIterable { case stand, step, strike }
    /// Steps between two blows of a troop, as in the rules.
    static func beat(_ t: Troop) -> Int { t.beat }
    /// The moment of a blow, `since` steps after the last one: the hit right away, and the wind-up (0, 1) before the next, which comes first for those who strike fast. Nil: no blow.
    static func strikeFrame(since n: Int, beat: Int) -> Int? {
        if n >= beat - 4, n < beat { return n < beat - 2 ? 0 : 1 }
        let after = max(1, min(6, beat - 4))
        return n >= 0 && n < after ? 2 + n * 3 / after : nil
    }
    /// `frame`: of 8 steps or of the 5 moments of a blow. `isAway`: seen from behind.
    static func picture(_ t: Troop, _ pose: Pose, frame: Int = 0, isAway: Bool = false, isFoe: Bool, scale: Double, isNight: Bool) -> Picture {
        let moment = pose == .stand ? "stand" : "\(pose == .step ? "walk" : "strike")\(frame)"
        return (Art.troop(t, moment, isAway: isAway, isFoe: isFoe) ?? HeroArt.field(t, moment, isAway: isAway, isFoe: isFoe)).flatMap { Art.picture($0, scale: scale, isNight: isNight) } ?? .missing
    }
    /// How a beast lies or stands when it neither walks nor strikes: a troll in daylight is stone, and a beaten beast sleeps where it fell. Nil for everybody else, and without a picture of it.
    static func rest(_ f: Battle.Fighter, in b: Battle, isAway: Bool, isFoe: Bool = false) -> String? {
        if f.troop.isHero { return f.isUp ? nil : HeroArt.field(f.troop, "fallen", isAway: isAway, isFoe: isFoe) }
        guard f.troop.isBeast else { return nil }
        let moment = !f.isUp ? "fallen" : f.troop == .troll && b.setup.beasts?.isNight == false ? "stone" : nil
        return moment.flatMap { Art.troop(f.troop, $0, isAway: isAway, isFoe: false) }
    }
    /// How high over its feet the bar of a troop is, and how much wider than that of a small one.
    static func bar(_ t: Troop) -> (high: Double, wide: Double) {
        switch t { case .bull: (72, 1); case .wolf: (48, 1); case .boar: (44, 1); case .bear: (52, 1.4); case .bat: (54, 1); case .spider: (56, 1); case .troll: (72, 1.8); case .wyrm, .dragon: (98, 3); default: t.isHero ? (74, 1.6) : (52, 1) }
    }
    static func picture(_ h: Help, scale: Double, isNight: Bool) -> Picture { Art.picture("help.\(h)", scale: scale, isNight: isNight) ?? .missing }
}
