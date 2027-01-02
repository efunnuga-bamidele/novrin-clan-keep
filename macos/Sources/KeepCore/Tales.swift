// Tales: now and then a traveller comes to the gate, and the player chooses how it goes on.
//
// Everything a way costs and brings is said before by `Way.terms`, which is made from the same numbers that are paid and given.
// Who comes and when follows from the number of the village and the book of tales (`Dice`), and from nothing else. A tale waits as long as one likes.

/// Something a tale leaves behind. It stands in the village and does nothing but look well.
public enum Keepsake: String, Codable, CaseIterable, Sendable {
    case lantern, windChime, tourneyBanner, starStone, eggNest, songTree, clockBird, skep, moonGarden
    public var name: String {
        switch self {
        case .lantern: "Wizard's Lantern"; case .windChime: "Glass Wind Chime"; case .tourneyBanner: "Tourney Banner"; case .starStone: "Star Stone"; case .eggNest: "Dragon's Nest"
        case .songTree: "Singing Tree"; case .clockBird: "Clockwork Bird"; case .skep: "Golden Skep"; case .moonGarden: "Moon Garden"
        }
    }
}

public enum Tale: String, Codable, CaseIterable, Sendable {
    case lostWizard, witchInTheWood, tourney, merchantOfWonders, dragonsEgg, fallingStar, oldRuin, cubAtTheGate, minstrels, beekeeper, wolfWager, riddlingTroll, clockmaker, honeyBear, weatherWife, oldSoldier
    // Second parts, which only come after the first
    case wizardReturns, hatchling, doorInTheRuin

    public struct Way: Equatable, Sendable {
        public enum Need: Equatable, Sendable { case hero(Troop), building(Kind) }
        public enum Extra: Equatable, Sendable {
            /// Heroes who rest are fresh at once.
            case rested
            /// It moves into the Beast Yard.
            case beast(Troop)
            case keepsake(Keepsake)
            /// A friendly fight at home against a few beasts of this kind.
            case bout(Troop)
            /// The tale goes on another time.
            case later(Tale)
        }
        /// What the button says, and how it went, for the book.
        public let title: String, end: String
        /// In hundredths of the loot of a raid at this Keep; coins for each of its levels.
        let cost: Gift, gain: Gift
        public let need: Need?, extra: Extra?
        init(_ title: String, cost: Gift = Gift(), gain: Gift = Gift(), need: Need? = nil, _ extra: Extra?, _ end: String) {
            self.title = title; self.end = end; self.cost = cost; self.gain = gain; self.need = need; self.extra = extra
        }
        init(_ title: String, cost: Gift = Gift(), gain: Gift = Gift(), need: Need? = nil, _ end: String) { self.init(title, cost: cost, gain: gain, need: need, nil, end) }
        /// Costs nothing, needs nothing and brings nothing.
        public var isNo: Bool { cost.isEmpty && gain.isEmpty && need == nil && extra == nil }
        private static func full(_ g: Gift, _ keep: Int) -> Gift { let l = Village.loot(keep); return Gift(stone: l.stone * g.stone / 100, honey: l.honey * g.honey / 100, coins: g.coins * keep) }
        public func costs(keep: Int) -> Gift {
            var g = Self.full(cost, keep)
            if case .beast(let t) = extra { g.honey += Realm.tamePrice(t) }
            return g
        }
        public func brings(keep: Int) -> Gift { Self.full(gain, keep) }
        /// All of it, said before one chooses.
        public func terms(keep: Int) -> String {
            if isNo { return "Costs nothing and brings nothing." }
            var all: [String] = []
            let c = costs(keep: keep), g = brings(keep: keep)
            all.append(c.isEmpty ? "Costs nothing." : "Costs \(c.text).")
            if !g.isEmpty { all.append("Brings \(g.text).") }
            switch extra {
            case .rested: all.append("Heroes who rest are fresh at once.")
            case .beast(let t): all.append("A \(t.name) moves into your Beast Yard. Needs the Tamer, and room in the yard.")
            case .keepsake(let k): all.append("The \(k.name) will stand in your village.")
            case .bout(let t): all.append("A small pack (\(t.name)) comes for a friendly fight with your guard. Nothing is taken. Whoever falls rests. Needs a Keep of level \(Rules.beastKeep).")
            case .later: all.append("The tale goes on another time.")
            case nil: break
            }
            switch need {
            case .hero(let t): all.append("Needs the \(t.hero.title).")
            case .building(let k): all.append("Needs a \(k.name).")
            case nil: break
            }
            return all.joined(separator: " ")
        }
    }

    public var title: String { all.title }
    public var text: String { all.text }
    public var ways: [Way] { all.ways }
    static let seconds: [Tale] = [.wizardReturns, .hatchling, .doorInTheRuin]
    public var isSecond: Bool { Self.seconds.contains(self) }

    private var all: (title: String, text: String, ways: [Way]) {
        switch self {
        case .lostWizard: ("The Lost Wizard", "An old man in a blue coat knocks at the gate. He has turned his map into a duck, and the duck will not say where it was going.", [
            Way("Give him supper and a bed", cost: Gift(honey: 6), .later(.wizardReturns), "He ate four bowls of soup, and the duck ate one. In the morning both were gone, and the bed was made."),
            Way("Draw him a new map", gain: Gift(coins: 2), "He paid for the map with coins from a country nobody knows. They ring true."),
            Way("Wish him a good journey", "He thanked you, bowed to the duck, and followed it down the road.")])
        case .wizardReturns: ("The Wizard Comes Back", "The man in the blue coat is at the gate again. This time he knows exactly where he is, and he has not forgotten the soup.", [
            Way("Let him hang up a lantern", .keepsake(.lantern), "It burns without oil, and a little brighter when somebody comes home."),
            Way("Ask him to help at the quarry", gain: Gift(stone: 25), "He spoke kindly to the rock, and it came out in neat squares."),
            Way("His company is thanks enough", "You talked until late. The duck is well, and has a pond now.")])
        case .witchInTheWood: ("The Witch in the Wood", "Smoke rises between the firs. A witch has set up her kettle there, and she sends word by a crow: her shelf is full, and her pantry is empty.", [
            Way("Trade honey for her strong tea", cost: Gift(honey: 8), .rested, "It tasted of moss and thunder. Everyone who drank it got up and looked for something to do."),
            Way("Send your Witch to visit her", gain: Gift(honey: 15, coins: 3), need: .hero(.witch), "They turned out to be cousins. Your Witch came home with a full basket and a new hat."),
            Way("Leave her in peace", "The crow nodded. Some evenings you can smell the kettle, and it smells good.")])
        case .tourney: ("The Knights' Tourney", "A herald in red and white unrolls a very long scroll. There is a tourney in the meadow below, with blunt lances, sharp cheese, and a prize for good manners.", [
            Way("Send your Knight", gain: Gift(coins: 6), need: .hero(.knight), "Your Knight came second in lances and first in manners, and was prouder of the second prize."),
            Way("Help to build the stands", cost: Gift(stone: 10), .keepsake(.tourneyBanner), "The stands held. The heralds left you their best banner, and it flies over your village now."),
            Way("Stay at home this year", "From the walls one could hear the cheering, and nearly smell the cheese.")])
        case .merchantOfWonders: ("The Merchant of Wonders", "A cart with eleven little doors stops at the gate. \"Wonders,\" says the merchant, \"and some honest stone, for those who have wonders enough.\"", [
            Way("Buy the glass wind chime", cost: Gift(coins: 3), .keepsake(.windChime), "It rings before the wind comes, which is the wonder of it."),
            Way("Buy the honest stone", cost: Gift(honey: 10), gain: Gift(stone: 25), "Good stone, well cut. Behind the eleventh door somebody was snoring."),
            Way("Only look", "You looked behind all eleven doors. The merchant did not mind at all.")])
        case .dragonsEgg: ("The Dragon's Egg", "Children found it by the brook: an egg as large as a barrel, warm as bread. Now and then something inside it knocks, politely.", [
            Way("Keep it warm with honey and hay", cost: Gift(honey: 8), .later(.hatchling), "The whole village takes turns to sit by it. It knocks back when you sing."),
            Way("Carry it up to the mountain", gain: Gift(stone: 20), "In the morning the egg was gone, and a heap of good stone lay at the gate. Somebody up there says thank you."),
            Way("Leave it where it lies", "By evening a great shadow had come and gone, very gently, and the egg with it.")])
        case .hatchling: ("What Was in the Egg", "It has hatched. It is the size of a goat, it hiccups sparks, and it follows the baker everywhere. Far away over the hills its mother is calling.", [
            Way("Light a fire to show her the way", cost: Gift(stone: 5), gain: Gift(coins: 6), "She came down as softly as snow. She left coins in the ashes, older than any king."),
            Way("Build it a nest to come back to", cost: Gift(stone: 12), .keepsake(.eggNest), "It flew home with its mother. But the nest is warm on some mornings, and the baker leaves the window open."),
            Way("Let it find the way by itself", "It circled the Keep three times, hiccupped, and was gone over the hills.")])
        case .fallingStar: ("The Falling Star", "Last night a star came down behind the orchard. It lies in a small hole, humming, and the snails have gathered round to listen.", [
            Way("Set it up in the village", cost: Gift(honey: 5), .keepsake(.starStone), "On clear nights it hums along with the others, a little out of tune."),
            Way("Dig out the stone around it", gain: Gift(stone: 20), "The ground was full of fine stone. The star you left to the snails."),
            Way("Let it lie", "After a week it had got its breath back, and went home.")])
        case .oldRuin: ("The Old Ruin", "The rain has washed a wall out of the hillside, and then a stair. Nobody remembers who lived here. They had very good stairs.", [
            Way("Clear the stair, step by step", cost: Gift(honey: 6), .later(.doorInTheRuin), "Forty steps down there is a door, and light under it. It is late. Another day."),
            Way("Take the loose stones home", gain: Gift(stone: 20), "You took only what had fallen, and swept the stair."),
            Way("Let it sleep", "The ivy will be back by spring. It was here first.")])
        case .doorInTheRuin: ("The Door in the Ruin", "The door at the foot of the stair stands open now. Behind it is a garden under the hill, lit by pale flowers, and a very old gardener who is glad of the company.", [
            Way("Take seedlings home", cost: Gift(honey: 6), .keepsake(.moonGarden), "They open when the moon is up. The gardener comes by sometimes, and says you water them too much."),
            Way("Help with the weeding", gain: Gift(honey: 20, coins: 2), "It took all day. The gardener paid in honey as white as milk."),
            Way("Say good day, and close the door softly", "From the stair you heard the gardener humming.")])
        case .cubAtTheGate: ("The Cub at the Gate", "A young wolf sits at the gate in the rain. It does not howl. It looks at the gate, and then at you, and then at the gate.", [
            Way("Let your Tamer take it in", .beast(.wolf), "It slept for two days. Now it walks the walls at night, and is very serious about it."),
            Way("Bring it back to its pack", gain: Gift(coins: 3), "The pack was waiting at the ford. On the way home you found a lost purse, and nobody who had lost it."),
            Way("Leave the gate shut", "At dawn a grey shape came for it, and both trotted off through the wet grass.")])
        case .minstrels: ("The Stranded Minstrels", "Five minstrels, four instruments, three shoes. Their wagon has lost a wheel, and they would play for a roof over their heads.", [
            Way("Let them play in the Guild Hall", cost: Gift(honey: 5), need: .building(.guildhall), .rested, "Nobody could stay in bed with that going on. By midnight even the tired ones danced."),
            Way("Mend the wheel, and ask for a song", cost: Gift(stone: 6), .keepsake(.songTree), "They taught the old tree by the gate their song. It has not stopped since, but it is a good song."),
            Way("Point them to the next inn", "They went off singing, in step, as far as three shoes allow.")])
        case .beekeeper: ("The Wandering Beekeeper", "A woman with a hive on her back asks whether your meadow is free. Her bees have walked far enough, she says, and so has she.", [
            Way("Give her the meadow for a week", gain: Gift(honey: 20), "She left at dawn, and a row of full jars stood along the wall."),
            Way("Build her bees a house", cost: Gift(stone: 10), .keepsake(.skep), "Half of the bees liked it so much that they stayed. In the sun it shines like gold."),
            Way("The meadow is taken", "She nodded, and the bees buzzed something that was probably polite.")])
        case .wolfWager: ("The Woodsmen's Wager", "Two woodsmen have been quarrelling for a mile. One says that your guard could hold off a pack of wolves. The other has brought the wolves. They are his, he says, and only want to play.", [
            Way("Let them try it", .bout(.wolf), "It was a fine scuffle. Afterwards everybody, on two legs and on four, had supper."),
            Way("Settle it over a jar of mead", cost: Gift(honey: 5), gain: Gift(stone: 15), "They agreed on everything in the end, and split a cartload of stone to prove how strong they are."),
            Way("Send them on", "One could hear them quarrel until the next hill.")])
        case .riddlingTroll: ("The Riddling Troll", "A small troll, for a troll, sits on the road. He will let everyone by, of course. But he has a riddle, and nobody ever stays to hear it.", [
            Way("Bring the children from the School", gain: Gift(stone: 15, coins: 3), need: .building(.school), "They had it in no time, and asked him eleven more. He has never been so happy."),
            Way("Guess all evening", cost: Gift(honey: 4), gain: Gift(stone: 15), "The answer was \"a bridge\". It is always a bridge. He gave you one, in pieces."),
            Way("Another time, perhaps", "He said that this is what they all say, but he waved.")])
        case .clockmaker: ("The Clockmaker's Bird", "A clockmaker sets a tin bird on the table. It sings the hours, she says, though not always the right ones. She is on her way to have a word with it.", [
            Way("Buy the bird as it is", cost: Gift(coins: 3), .keepsake(.clockBird), "It sings eleven at noon. The village has begun to like a late lunch."),
            Way("Let your Dwarf Smith see to it", gain: Gift(coins: 6), need: .hero(.smith), "One tap of the hammer. The bird sang the hour, the right one, and the clockmaker paid at once."),
            Way("Wish her luck", "As she went down the road it struck midnight, in bright sunshine.")])
        case .honeyBear: ("The Bear Who Liked Honey", "Somebody has been at the hives. He is still there. He is very large, rather ashamed, and sticky to the ears.", [
            Way("Offer him a place, and regular meals", .beast(.bear), "He has a bed of straw now, and a pot with his name on it. Nobody gets past him."),
            Way("Let him work it off at the quarry", cost: Gift(honey: 5), gain: Gift(stone: 20), "He carried in one day what others carry in a week, and took one last pot for the road."),
            Way("Look the other way", "He put the lid back on the hive, and left on the tips of his paws.")])
        case .weatherWife: ("The Weather Wife", "She sells wind in knotted string: one knot for a breeze, two for a good drying day, and the third you had better leave alone.", [
            Way("Buy a breeze for the hives", cost: Gift(stone: 8), gain: Gift(honey: 20), "The clover leaned towards the hives all day long. The bees hardly had to fly."),
            Way("Buy a drying day for the quarry", cost: Gift(honey: 8), gain: Gift(stone: 20), "Dust-dry by noon. The carts ran like sledges."),
            Way("The weather is good as it is", "She looked up, and said that she quite agreed.")])
        case .oldSoldier: ("The Old Soldier", "He has walked home from a war that everyone else has forgotten. He asks for a place by the fire, and has a great many stories.", [
            Way("Gather everyone to listen", cost: Gift(honey: 6), .rested, "By the third story the tired ones sat up, and by the fifth they wanted to go out and have some of their own."),
            Way("Ask him to show the masons a trick", cost: Gift(honey: 3), gain: Gift(stone: 15), "He knew how to make ten stones do the work of twelve. He had learned it under a bridge."),
            Way("Give him a warm coat for the road", "He saluted the gate, and the gate, some say, stood a little straighter.")])
        }
    }
}

extension Rules {
    /// Seconds of play until the first traveller, and the least and the most between two.
    static let firstTale = 600.0, betweenTales = (least: 900, more: 600)
    /// A book with more pages than this is full, after hundreds of hours.
    static let mostPages = 2000
    /// The share of a whole pack that comes to a friendly fight, in hundredths.
    static let bout = 50
}

extension Realm {
    public struct Tales: Codable, Equatable, Sendable {
        /// The tale that waits at the gate, and the Keep when it came: what was said stays so, however long it waits.
        public struct Waiting: Codable, Equatable, Sendable {
            public let tale: Tale, keep: Int
        }
        /// A tale that was lived: which way was taken, and in which season of the village, see `Sky.name(ofSeason:)`.
        public struct Page: Codable, Equatable, Sendable {
            public let tale: Tale, way: Int, season: Int
            public var chosen: Tale.Way { tale.ways[way] }
        }
        var until = Rules.firstTale
        public internal(set) var waiting: Waiting?
        /// The oldest first.
        public internal(set) var book: [Page] = []
        /// Second parts that were begun and not yet told. Never the one that was begun only just now.
        var owed: [Tale] { Tale.seconds.filter { isOwed($0, book.dropLast()) && isOwed($0, book[...]) } }
        private func isOwed(_ t: Tale, _ pages: ArraySlice<Page>) -> Bool { pages.count { $0.chosen.extra == .later(t) } > pages.count { $0.tale == t } }
        func isSound(level: Int, sky: Sky?) -> Bool {
            let now = sky?.seasons ?? 0
            guard until.isFinite, (0...1e6).contains(until), book.count <= Rules.mostPages, book.allSatisfy({ $0.tale.ways.indices.contains($0.way) && (0...now).contains($0.season) }),
                  zip(book, book.dropFirst()).allSatisfy({ $0.season <= $1.season }) else { return false }
            // No second part without its first
            for (n, p) in book.enumerated() where p.tale.isSecond { guard isOwed(p.tale, book[..<n]) else { return false } }
            return waiting.map { (1...level).contains($0.keep) && (!$0.tale.isSecond || isOwed($0.tale, book[...])) } ?? true
        }
    }

    /// The book of tales, and what they left behind.
    public var taleBook: [Tales.Page] { tales?.book ?? [] }
    public var keepsakes: [Keepsake] { taleBook.compactMap { if case .keepsake(let k) = $0.chosen.extra { k } else { nil } } }

    private func taleDice(_ salt: UInt64) -> Dice { Dice((sky?.number ?? 0) ^ (UInt64(taleBook.count) &+ salt) &* 0x9E37_79B9_7F4A_7C15) }
    /// Time in which the player really plays. True when a traveller has just come to the gate. Nobody comes while another one waits, or during an attack.
    public mutating func wander(_ seconds: Double) -> Bool {
        var t = tales ?? Tales()
        guard seconds.isFinite, seconds > 0, raid == nil, t.waiting == nil, t.book.count < Rules.mostPages else { return false }
        t.until = max(0, t.until - min(seconds, 60))
        defer { tales = t }
        guard t.until == 0, untilAttack > 0 else { return false }
        var d = taleDice(1)
        var open = t.owed
        if open.isEmpty {
            // Those that were told least often first, and only where there is something to choose
            open = Tale.allCases.filter { !$0.isSecond && $0.ways.contains { !$0.isNo && whatIsMissing($0) == nil } }
            let told = Dictionary(t.book.map { ($0.tale, 1) }, uniquingKeysWith: +), least = open.map { told[$0] ?? 0 }.min()
            open = open.filter { told[$0] ?? 0 == least }
        }
        t.waiting = .init(tale: open[d.below(open.count)], keep: level)
        return true
    }
    /// What a way needs besides its price.
    private func whatIsMissing(_ w: Tale.Way) -> Refusal? {
        switch w.need {
        case .hero(let t) where hero(t) == nil: return .hero(t)
        case .building(let k) where level(k) == 0: return .build(k, 1)
        default: break
        }
        switch w.extra {
        case .beast: return whyNotHouse()
        case .keepsake(let k) where keepsakes.contains(k): return .count
        case .bout where level < Rules.beastKeep: return .keep(Rules.beastKeep)
        default: return nil
        }
    }
    private func whyNotHouse() -> Refusal? {
        let there = companions?.count ?? 0
        if companionRoom == 0 { return level < Rules.yardKeep ? .keep(Rules.yardKeep) : .build(.beastyard, 1) }
        if hero(.tamer) == nil { return .tamer }
        return there < companionRoom ? nil : there >= Rules.mostCompanions ? .yardFull : .build(.beastyard, there + 1)
    }
    /// Why this way of the tale that waits cannot be taken. A no can always be.
    public func whyNotChoose(_ way: Int) -> Refusal? {
        guard let t = tales?.waiting, t.tale.ways.indices.contains(way) else { return .unknown }
        let w = t.tale.ways[way], c = w.costs(keep: t.keep)
        if w.isNo { return nil }
        if raid != nil { return .busy }
        if let r = whatIsMissing(w) { return r }
        if coins < c.coins { return .coins(c.coins - coins) }
        do throws(Refusal) { try check(Kind.Price(stone: c.stone, honey: c.honey)); return nil } catch { return error }
    }
    /// Takes a way: pays, gives, and writes it into the book. A friendly fight comes back like an attack from `beginBeasts`, and goes on with `note(step:)` and `settleAttack`.
    @discardableResult public mutating func choose(_ way: Int) throws(Refusal) -> Replay? {
        if let r = whyNotChoose(way) { throw r }
        let t = tales!.waiting!, w = t.tale.ways[way], c = w.costs(keep: t.keep)
        try pay(Kind.Price(stone: c.stone, honey: c.honey))
        if c.coins > 0 { try payCoins(c.coins) }
        let g = w.brings(keep: t.keep)
        if !g.isEmpty { give(g) }
        var d = taleDice(2)
        tales!.waiting = nil
        tales!.until = Double(Rules.betweenTales.least + d.below(Rules.betweenTales.more))
        tales!.book.append(.init(tale: t.tale, way: way, season: sky?.seasons ?? 0))
        switch w.extra {
        case .rested: for n in (heroes ?? []).indices { heroes![n].rests = nil }
        case .beast(let b): companions = (companions ?? []) + [Companion(troop: b)]
        case .bout(let b): return beginBout(b, side: d.below(16))
        case .keepsake, .later, nil: break
        }
        return nil
    }
    private mutating func beginBout(_ t: Troop, side: Int) -> Replay? {
        var pack = Beasts([.init(t, Beasts.count(t, keep: level, share: Rules.bout))], rank: level, season: Season.allCases.firstIndex(of: season)!, isNight: false, side: side)
        pack.isBout = true
        // No loot: nothing is taken
        let b = Self.beasts(on: base, guards: guards, pack)
        guard b.setup.isSound else { return nil }
        battles = min(Self.most, battles + 1)
        var whole = Replay(b)
        whole.step = 0
        raid = Raid(id: battles, target: .home, replay: whole)
        whole.step = b.step
        return whole
    }
}
