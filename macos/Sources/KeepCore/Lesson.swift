/// A short battle that shows one thing.
public struct Lesson: Sendable, Identifiable {
    public let id: Int, title: String, words: [String], done: String
    public let setup: Setup

    private static func make(_ id: Int, _ title: String, _ words: [String], done: String, _ drawing: String, level: Int, _ army: Army) -> Lesson {
        Lesson(id: id, title: title, words: words, done: done, setup: Setup(base: Drawing.base(drawing, level: level, wall: 1, arms: level), army: army, ranks: Troop.allCases.map { _ in level }, helpLevel: 1))
    }
    public static let all: [Lesson] = [
        make(1, "Land your troops", ["Choose Spearfolk below, then click on the grass outside the village. Each click lands one; hold the button down for more.", "They walk to the nearest building by themselves. Bring down the Keep, the large house in the middle, to win a star."],
             done: "The Keep has fallen. That is one star. A second one is for all defences, a third for everything.",
             "K 14 14; N 20 15; q 10 11; h 10 18", level: 1, Army([.spear: 12, .slinger: 4])),
        make(2, "Open the wall", ["This Keep stands behind a closed wall. Walkers would hack at it for a long time.", "Land some Spearfolk first, so that the nest shoots at them. Then send a Ram Crew: it bursts at the first wall in its way. Everybody else goes through the hole."],
             done: "One blow, and the way is open. Slingers and Owl Riders do not need a hole at all.",
             "K 14 14; r 11 11 20 20; N 12 12; N 18 18; q 7 14; h 23 16", level: 1, Army([.spear: 16, .ram: 3])),
        make(3, "Do not stand together", ["Stone Throwers hit everything in a circle. A heap of troops falls at one stone.", "Land your Slingers far apart, on several sides of the village."],
             done: "Spread out, a stone hits one or two. Look at a village before you land: every defence has its weak side.",
             "K 14 14; T 11 11; T 19 19; q 21 11; h 9 19", level: 1, Army([.slinger: 24])),
        make(4, "Strong in front, helps in time", ["Land the Bullhides first: they go for the defences and draw the fire. Then the Herbalist, then the Slingers behind them.", "When the Bullhides are badly hurt, choose Balm and click on them. A Ward would take away most of the harm for a while."],
             done: "That is all you need to know. Your own village is waiting.",
             "K 14 14; r 12 12 19 19; - 15 19; - 16 19; T 15 9; 2N 9 13; N 15 22; S 22 20; q 7 20", level: 2, Army([.bull: 2, .slinger: 14, .herb: 1], [.balm: 1, .ward: 1])),
    ]
}
