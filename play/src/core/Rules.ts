import { traits, world, type Goods, type Group } from "./Traits.ts"

/** Division of whole numbers as Swift does it, towards zero and never -0. Exact below 2^53. */
export const div = (a: number, b: number): number => Math.trunc(a / b) + 0
const within = (n: number, low: number, high: number): number => Math.min(Math.max(n, low), high)

/** All numbers of the game. A battle is counted in whole numbers only: 1 square = 1000, 20 steps = 1 second. */
export const Rules = {
    /** Raise this whenever a battle could go differently than before, here and on the Mac. Replays and a raid that is going on are bound to it. */
    version: 2,
    side: 32, rim: 3, square: 1000, second: 20,
    longest: 150 * 20,
    top: 8,
    /** Level n of anything against level 1. */
    grown: (n: number, level: number): number => div(n * (100 + 22 * (Math.max(1, level) - 1)), 100),
    /** How much a wall or a building in the way counts, in tenths of a square. */
    wallCost: 80, blockCost: 100,
    /** The pace of walkers in water, in hundredths. */
    wading: 40,
    /** What an electric fence gives back for each blow at level 1, and from how near a blow must come. */
    fenceHarm: 12, fenceReach: 1500,
    /** How much harder an Engineer strikes walls and fences. */
    tools: 8,
    /** How far behind its target a Fighter Jet turns. */
    pass: 14_000,
} as const

const kinds = ["keep", "quarry", "hive", "stoneyard", "cellar", "green", "drill", "works", "smithy", "hut", "nest", "thrower", "bramble", "sunglass", "kite", "gunpost", "rockets", "shock", "wall", "flak", "missiles", "radar", "searchlight", "mine", "mortar", "laser", "fence", "hangar", "house", "well", "park", "school", "hospital", "firehouse", "townhall", "monument", "farm", "orchard", "henhouse", "sheepfold", "cowshed", "pigsty", "stable", "fishery", "mill", "bakery", "woodcutter", "claypit", "ironmine", "coalmine", "brickworks", "foundry", "toolsmith", "weaver", "warehouse", "turbine", "solar", "powerhouse", "market", "depot", "harbour", "station", "airfield"] as const
export type Kind = typeof kinds[number]
/** `time` in seconds. */
export type Price = { stone: number, honey: number, time: number, goods: Partial<Record<Goods, number>> }
export const price = (stone = 0, honey = 0, time = 0, goods: Partial<Record<Goods, number>> = {}): Price => ({ stone, honey, time, goods })

export type KindArms = {
    harm: number, every: number, reach: number, blind: number, splash: number, ground: boolean, air: boolean
    /** Steps until it arrives. */
    flight: number
    /** Hundredths of the harm for walkers. Below 100, flyers come first and walkers feel no splash. */
    walkers: number
    /** Shots at a time, and how often a stroke jumps on. */
    salvo: number, jumps: number
}
const names: Partial<Record<Kind, string>> = {
    keep: "Keep", quarry: "Quarry", hive: "Hive", stoneyard: "Stoneyard", cellar: "Honey Cellar", green: "Muster Green", drill: "Drill Yard", smithy: "Smithy", hut: "Herb Hut", nest: "Arrow Nest", thrower: "Stone Thrower", bramble: "Bramble Ring", sunglass: "Sunglass", kite: "Kite Lance", works: "Iron Works", gunpost: "Machine Gun", rockets: "Rocket Battery", shock: "Shock Tower", wall: "Wall",
};
const abouts: Partial<Record<Kind, string>> = {
    keep: "The heart of the village. Its level decides how high everything may be raised, and it holds stone and honey.",
    quarry: "Brings stone, all the time.",
    hive: "Brings honey, all the time.",
    stoneyard: "Holds more stone.",
    cellar: "Holds more honey.",
    green: "Room for troops.",
    drill: "Each level brings a new kind of troop.",
    works: "Each level brings a new modern troop: Gunner, Robot, Drone and Tank.",
    smithy: "Makes troops better, one kind at a time.",
    hut: "Room for helps: Balm, Ward and Roots.",
    nest: "Quick arrows at one target, on the ground or in the air. Weak against many at once.",
    thrower: "Hits a whole group on the ground from far away. Slow, and blind close by.",
    bramble: "Hits and slows all walkers around it. Cannot reach far.",
    sunglass: "A ray that grows hotter on the same target. Starts again with each new one, so many small troops beat it.",
    kite: "Shoots at flyers first, and very hard. Walkers it hits only when no flyer is in reach, one at a time and with a tenth of the harm.",
    gunpost: "Fires without a pause, on the ground and in the air. Each shot does little, so it is slow against what is very tough.",
    rockets: "Three rockets at a time on a whole group, on the ground and in the air, from very far. Slow, and blind close by.",
    shock: "A hard stroke that jumps on to troops close by, each time weaker. Keep them apart.",
    wall: "Holds up walkers. All walls have the same level.",
};
const sizes: Record<Kind, number> = {
    keep: 4, quarry: 2, hive: 2, nest: 2, thrower: 2, bramble: 2, sunglass: 2, kite: 2, gunpost: 2, rockets: 2, shock: 2, stoneyard: 3, cellar: 3, green: 3, drill: 3, works: 3, smithy: 3, hut: 3, wall: 1, mine: 1, fence: 1, well: 1, flak: 2, missiles: 2, radar: 2, searchlight: 2, mortar: 2, laser: 2, house: 2, park: 2, monument: 2, henhouse: 2, pigsty: 2, fishery: 2, mill: 2, bakery: 2, woodcutter: 2, claypit: 2, ironmine: 2, coalmine: 2, toolsmith: 2, weaver: 2, turbine: 2, hangar: 3, school: 3, hospital: 3, firehouse: 3, townhall: 3, farm: 3, orchard: 3, sheepfold: 3, cowshed: 3, stable: 3, brickworks: 3, foundry: 3, warehouse: 3, solar: 3, powerhouse: 3, market: 3, depot: 3, harbour: 3, station: 4, airfield: 4,
};
const healths: Partial<Record<Kind, number>> = {
    keep: 1700, quarry: 260, hive: 260, stoneyard: 420, cellar: 420, green: 260, drill: 330, works: 330, smithy: 330, hut: 330, nest: 360, thrower: 340, bramble: 460, sunglass: 430, kite: 400, gunpost: 380, rockets: 350, shock: 420, wall: 300,
};
const counts: Partial<Record<Kind, number[]>> = {
    keep: [1, 1, 1, 1, 1, 1, 1, 1], drill: [1, 1, 1, 1, 1, 1, 1, 1], quarry: [1, 2, 2, 3, 3, 4, 4, 5], hive: [1, 2, 2, 3, 3, 4, 4, 5], stoneyard: [1, 1, 1, 2, 2, 2, 3, 3], cellar: [1, 1, 1, 2, 2, 2, 3, 3], green: [1, 2, 2, 3, 3, 4, 4, 4], smithy: [0, 1, 1, 1, 1, 1, 1, 1], hut: [0, 0, 1, 1, 1, 1, 1, 1], nest: [1, 2, 2, 3, 4, 4, 5, 6], thrower: [0, 1, 1, 2, 2, 3, 3, 4], bramble: [0, 0, 1, 1, 2, 2, 3, 3], sunglass: [0, 0, 0, 1, 1, 1, 2, 2], kite: [0, 0, 0, 0, 1, 2, 2, 3], works: [0, 0, 0, 1, 1, 1, 1, 1], gunpost: [0, 0, 1, 1, 2, 2, 3, 3], rockets: [0, 0, 0, 0, 1, 1, 2, 2], shock: [0, 0, 0, 0, 0, 1, 1, 2], wall: [24, 44, 64, 84, 104, 124, 144, 164],
};
const kindArms: Partial<Record<Kind, (Partial<KindArms> & Pick<KindArms, "harm" | "every" | "reach">)>> = {
    nest: { harm: 17, every: 16, reach: 7000, air: true, flight: 5 },
    thrower: { harm: 42, every: 64, reach: 9500, blind: 2500, splash: 2000, flight: 18 },
    bramble: { harm: 15, every: 12, reach: 3400 },
    sunglass: { harm: 6, every: 5, reach: 6200, air: true },
    kite: { harm: 76, every: 24, reach: 8500, splash: 1300, air: true, flight: 8, walkers: 10 },
    gunpost: { harm: 6, every: 5, reach: 6000, air: true, flight: 3 },
    rockets: { harm: 20, every: 110, reach: 11000, blind: 3000, splash: 1700, air: true, flight: 12, salvo: 3 },
    shock: { harm: 90, every: 50, reach: 6500, air: true, flight: 2, jumps: 3 },
    flak: { harm: 20, every: 12, reach: 9500, splash: 1700, ground: false, air: true, flight: 6 },
    missiles: { harm: 180, every: 80, reach: 13000, ground: false, air: true, flight: 16 },
    mortar: { harm: 32, every: 100, reach: 14000, blind: 4000, splash: 2200, flight: 34 },
    laser: { harm: 22, every: 30, reach: 8000, splash: 450, air: true },
    mine: { harm: 60, every: 20, reach: 700, splash: 1500 },
};

const arms: Partial<Record<Kind, KindArms>> = {}
for (const k of kinds) { const a = kindArms[k]; if (a) arms[k] = { blind: 0, splash: 0, ground: true, air: false, flight: 0, walkers: 100, salvo: 1, jumps: 0, ...a } }

const fortress: readonly Kind[] = ["keep", "quarry", "hive", "stoneyard", "cellar", "green", "drill", "works", "smithy", "hut", "nest", "thrower", "bramble", "sunglass", "kite", "gunpost", "rockets", "shock"]
const steps = [10, 22, 45, 80, 125, 180, 250, 330], times = [4, 8, 15, 25, 40, 60, 80, 100]
const step = (level: number): number => steps[within(level, 1, Rules.top) - 1]
const isWall = (k: Kind): boolean => k === "wall" || k === "fence"
const defences = new Set<Kind>(["nest", "thrower", "bramble", "sunglass", "kite", "gunpost", "rockets", "shock", "flak", "missiles", "radar", "searchlight", "mortar", "laser"])
const none = [0, 0, 0, 0, 0, 0, 0, 0]

export const Kind = {
    allCases: kinds as readonly Kind[],
    /** The fortress, as it was from the start. */
    fortress,
    /** What came with the world, in the order of the lists. */
    world,
    /** Everything but walls and fences. */
    buildings: [...fortress, ...world.filter(k => !isWall(k))] as readonly Kind[],
    trait: (k: Kind) => traits[k],
    isWorld: (k: Kind): boolean => traits[k] !== undefined,
    /** Stands only beside water. */
    needsWater: (k: Kind): boolean => k === "fishery" || k === "harbour",
    /** Set like a wall, one square at a time. */
    isWall,
    group: (k: Kind): Group => traits[k]?.group ?? (defences.has(k) || k === "wall" ? "defence" : Kind.isStore(k) ? "works" : "army"),
    name: (k: Kind): string => names[k] ?? traits[k]!.name,
    about: (k: Kind): string => abouts[k] ?? traits[k]!.about,
    size: (k: Kind): number => sizes[k],
    isDefence: (k: Kind): boolean => defences.has(k),
    isStore: (k: Kind): boolean => k === "quarry" || k === "hive" || k === "stoneyard" || k === "cellar",
    health: (k: Kind, level: number): number => Rules.grown(healths[k] ?? traits[k]!.health, level),
    /** How many a Keep of this level provides for at the plain price. The player may pay for more. */
    count: (k: Kind, keep: number): number => (counts[k] ?? none)[within(keep, 1, Rules.top) - 1],
    /** A second one would be of no use. */
    isSingle: (k: Kind): boolean => k === "keep" || k === "drill" || k === "works" || k === "smithy" || (traits[k]?.isSingle ?? false),
    /** The Keep level that provides for the first one. */
    first: (k: Kind): number => Math.max(0, (counts[k] ?? none).findIndex(n => n > 0)) + 1,
    /** How high it may go. Buildings that come later have fewer levels. */
    top(k: Kind, keep: number): number {
        switch (k) {
            case "drill": return Math.min(keep, 7)
            case "works": return Math.min(Math.max(1, keep - Kind.first(k) + 1), 4)
            case "smithy": case "hut": return Math.max(1, keep - Kind.first(k) + 1)
            case "mine": case "well": return Math.min(keep, 4)
            case "hangar": return Math.min(Math.max(1, keep - 2), 4)
            default: return keep
        }
    },

    // MARK: What it costs

    steps: steps as readonly number[], times: times as readonly number[],
    /** The price of reaching this level. */
    price(kind: Kind, level: number): Price {
        const n = within(level, 1, Rules.top) - 1, k = steps[n], t = times[n]
        switch (kind) {
            case "keep": return price(k * 14, k * 9, div(t * 3, 2))
            case "quarry": return price(0, k * 5, t)
            case "hive": return price(k * 5, 0, t)
            case "stoneyard": case "cellar": return price(k * 7, 0, t)
            case "green": return price(k * 8, 0, t)
            case "drill": return price(k * 4, k * 8, t)
            case "smithy": case "hut": return price(k * 6, k * 4, t)
            case "nest": return price(k * 9, 0, t)
            case "thrower": return price(k * 11, 0, t)
            case "bramble": return price(k * 10, 0, t)
            case "sunglass": return price(k * 9, k * 3, t)
            case "kite": return price(k * 11, 0, t)
            case "works": return price(k * 5, k * 7, t)
            case "gunpost": return price(k * 10, 0, t)
            case "rockets": return price(k * 12, 0, t)
            case "shock": return price(k * 9, k * 4, t)
            // One piece. Raising all of them is `Realm.wallPrice`
            case "wall": return price(5)
            case "fence": return price(5, 10)
            default: {
                // Goods in tenths of a step, and more of what is newer the higher it goes
                const p = traits[kind]!.price, goods: Partial<Record<Goods, number>> = {}
                ;(["wood", "bricks", "steel", "tools"] as const).forEach((g, i) => { if (p[i + 2] > 0) goods[g] = Math.max(1, div(k * p[i + 2], 10)) })
                return price(k * p[0], k * p[1], t, goods)
            }
        }
    },
    wallSteps: steps.map(s => price(s * 12)) as readonly Price[],
    /** Stone or honey a minute. */
    brings: (level: number): number => 25 + 15 * level,
    /** What it holds: a Keep of both, a store of its own. */
    holds: (k: Kind, level: number): number => k === "keep" ? step(level) * 25 + 300 : k === "stoneyard" || k === "cellar" ? step(level) * 18 + 150 : 0,
    /** Of each kind of goods. */
    holdsGoods: (k: Kind, level: number): number => k === "keep" ? 50 + step(level) : k === "warehouse" ? 50 + 2 * step(level) : 0,
    room: (level: number): number => 10 + 2 * level,
    helpRoom: (level: number): number => div(level + 1, 2),

    // MARK: How it defends

    arms: (k: Kind): KindArms | undefined => arms[k],
    /** How far a Radar and a Searchlight help, in thousandths of a square. They do not shoot. */
    aura: (k: Kind): number | undefined => k === "radar" ? 6000 : k === "searchlight" ? 7000 : undefined,
    /** In squares, measured from its middle. Undefined for everything that does not defend. */
    reach(k: Kind): number | undefined { const r = arms[k]?.reach ?? Kind.aura(k); return r === undefined ? undefined : r / 1000 },
    blind: (k: Kind): number => (arms[k]?.blind ?? 0) / 1000,
    /** Harm a second on one target. The Sunglass begins with this and ends with eight times as much. */
    harm(k: Kind, level: number): number { const a = arms[k]; return a ? div(div(Rules.grown(a.harm * a.salvo * 10, level) * Rules.second, a.every), 10) : 0 },
}

// New ones only at the end: files hold troops by their number
const troops = ["spear", "slinger", "magpie", "ram", "bull", "herb", "owl", "storm", "gunner", "robot", "drone", "tank", "copter", "jet", "medic", "engineer"] as const
export type Troop = typeof troops[number]
export type TroopArms = {
    health: number, harm: number, every: number, reach: number
    /** Thousandths of a square in a step. */
    pace: number
    splash: number, flight: number
    /** Shots in a burst. */
    salvo: number
}
const troopNames: Record<Troop, string> = {
    spear: "Spearfolk", slinger: "Slinger", magpie: "Magpie", ram: "Ram Crew", bull: "Bullhide", herb: "Herbalist", owl: "Owl Rider", storm: "Stormcaller", gunner: "Gunner", robot: "Robot", drone: "Drone", tank: "Tank", copter: "Helicopter", jet: "Fighter Jet", medic: "Ambulance", engineer: "Engineer",
};
const strongs: Record<Troop, string> = {
    spear: "Cheap, and sturdy for its size.", slinger: "Shoots over walls.", magpie: "Very fast. Three times the harm to stores, quarries and hives.", ram: "Opens walls of its own rank at one blow.", bull: "Takes very much, and draws the fire on itself.", herb: "Heals all friends around the one it follows.", owl: "Flies over walls, and hits hard.", storm: "Hits several things at once from far away.", gunner: "Fires fast, over walls too. Sturdier than a Slinger.", robot: "Very tough, and hits defences hard.", drone: "Flies over walls and shoots from a distance.", tank: "Shoots farther than all others, and its shells hit several things.", copter: "Flies to the defences and shoots at them from a distance, in short bursts.", jet: "Faster than all others. One hard strike in each pass, first at what shoots at flyers.", medic: "Heals people and machines around it, more than a Herbalist.", engineer: "Opens walls and fences quickly and stays. Fences and mines do nothing to it.",
};
const weaks: Record<Troop, string> = {
    spear: "Must come close. Many together suffer from the Stone Thrower.",
    slinger: "Falls quickly.",
    magpie: "Nearly useless against defences.",
    ram: "Works once, then it is gone. Needs somebody to follow through the hole.",
    bull: "Slow, and hits softly. The Sunglass melts it.",
    herb: "Cannot fight.",
    owl: "The Kite Lance, which shoots at flyers before all others.",
    storm: "Falls at the first hit. Needs others in front.",
    gunner: "Must come closer than a Slinger. Groups suffer from splash.",
    robot: "Takes much room. The Sunglass melts it.",
    drone: "Falls quickly. The Kite Lance and the Machine Gun.",
    tank: "Very slow, and takes the most room and honey. Less tough than a Robot.",
    copter: "The Flak Gun, the Missile Battery and the Kite Lance.",
    jet: "Thin skin, and a long time from one strike to the next.",
    medic: "Cannot fight, and is easily beaten for its size.",
    engineer: "Does little to buildings, and falls quickly.",
};
const goals: Record<Troop, string> = {
    spear: "The nearest building", slinger: "The nearest building", owl: "The nearest building", storm: "The nearest building", gunner: "The nearest building", drone: "The nearest building", tank: "The nearest building", magpie: "Stores, quarries and hives first", ram: "The first wall on the way to the nearest building", bull: "Defences first", robot: "Defences first", copter: "Defences first", jet: "What shoots at flyers first, then other defences", engineer: "Walls and fences first", herb: "Follows the nearest friend who fights", medic: "Follows the nearest friend who fights",
};
const rooms: Record<Troop, number> = {
    spear: 1, slinger: 1, magpie: 1, gunner: 1, ram: 2, bull: 5, herb: 4, owl: 4, storm: 4, drone: 4, robot: 9, tank: 19, copter: 8, jet: 12, medic: 6, engineer: 2,
};
const troopPrices: Record<Troop, number> = {
    spear: 4, slinger: 5, magpie: 5, ram: 10, bull: 24, herb: 22, owl: 26, storm: 28, gunner: 6, drone: 20, robot: 46, tank: 110, copter: 42, jet: 66, medic: 34, engineer: 11,
};
const troopArms: Record<Troop, Partial<TroopArms> & Pick<TroopArms, "health" | "harm" | "every" | "reach" | "pace">> = {
    spear: { health: 72, harm: 13, every: 20, reach: 1100, pace: 85 },
    slinger: { health: 32, harm: 12, every: 18, reach: 4000, pace: 90, flight: 6 },
    magpie: { health: 40, harm: 9, every: 14, reach: 1100, pace: 160 },
    ram: { health: 95, harm: 420, every: 6, reach: 1100, pace: 125, splash: 1600 },
    bull: { health: 570, harm: 24, every: 30, reach: 1100, pace: 62 },
    herb: { health: 130, harm: 10, every: 14, reach: 2600, pace: 85 },
    owl: { health: 160, harm: 38, every: 26, reach: 900, pace: 115, splash: 900 },
    storm: { health: 64, harm: 38, every: 34, reach: 4000, pace: 75, splash: 1300, flight: 10 },
    gunner: { health: 36, harm: 8, every: 8, reach: 3700, pace: 85, flight: 3 },
    robot: { health: 840, harm: 40, every: 30, reach: 1100, pace: 70 },
    drone: { health: 88, harm: 6, every: 10, reach: 2700, pace: 130, flight: 3 },
    tank: { health: 675, harm: 110, every: 80, reach: 4600, pace: 46, splash: 1300, flight: 10 },
    copter: { health: 220, harm: 15, every: 50, reach: 3000, pace: 110, flight: 3, salvo: 4 },
    jet: { health: 210, harm: 230, every: 120, reach: 1200, pace: 260, flight: 4 },
    medic: { health: 150, harm: 14, every: 14, reach: 2900, pace: 85 },
    engineer: { health: 110, harm: 10, every: 20, reach: 1100, pace: 90 },
};

const armsOf = {} as Record<Troop, TroopArms>, numbers = {} as Record<Troop, number>
troops.forEach((t, n) => { armsOf[t] = { splash: 0, flight: 0, salvo: 1, ...troopArms[t] }; numbers[t] = n })
/** How many troops there were in files up to 0.3.0, and in those up to 0.5.0. The missing ones are filled in. */
const olds = [8, 12]

export const Troop = {
    allCases: troops as readonly Troop[],
    name: (t: Troop): string => troopNames[t],
    strong: (t: Troop): string => strongs[t],
    weak: (t: Troop): string => weaks[t],
    goesFor: (t: Troop): string => goals[t],
    room: (t: Troop): number => rooms[t],
    /** Honey. The same at each rank. */
    price: (t: Troop): number => troopPrices[t],
    number: (t: Troop): number => numbers[t],
    /** What brings it, and the level it needs. */
    school(t: Troop): Kind {
        switch (t) {
            case "gunner": case "robot": case "drone": case "tank": return "works"
            case "copter": case "jet": return "hangar"
            case "medic": return "hospital"
            case "engineer": return "toolsmith"
            default: return "drill"
        }
    },
    yard(t: Troop): number {
        switch (t) {
            case "gunner": case "robot": case "drone": case "tank": return numbers[t] - numbers.gunner + 1
            case "copter": case "medic": case "engineer": return 1
            case "jet": return 3
            default: return Math.max(1, numbers[t])
        }
    },
    filled: (list: readonly number[], n: number): number[] => olds.includes(list.length) ? [...list, ...troops.slice(list.length).map(() => n)] : [...list],
    /** Written as before while there is nothing to say of the later troops. So a village without them stays readable for 0.5.0. */
    written: (list: readonly number[], n: number): number[] => list.length === troops.length && list.slice(12).every(x => x === n) ? list.slice(0, 12) : [...list],
    /** Honey for the next rank, and the seconds it takes. */
    rankPrice: (rank: number): Price => price(0, step(rank) * 6, times[within(rank, 1, Rules.top) - 1]),
    flies: (t: Troop): boolean => t === "owl" || t === "drone" || t === "copter" || t === "jet",
    /** Has no weapon and stays near a friend. */
    heals: (t: Troop): boolean => t === "herb" || t === "medic",
    /** Steps from one blow to the next. */
    beat: (t: Troop): number => armsOf[t].every,
    arms: (t: Troop): TroopArms => armsOf[t],
    health: (t: Troop, rank: number): number => Rules.grown(armsOf[t].health, rank),
    /** Harm a second (Herbalist and Ambulance: healing a second; the Ram Crew: its one blow at a wall). */
    harm(t: Troop, rank: number): number { const a = armsOf[t]; return t === "ram" ? Rules.grown(a.harm, rank) : div(div(Rules.grown(a.harm * a.salvo * 10, rank) * Rules.second, a.every), 10) },
    /** Squares. */
    reach: (t: Troop): number => armsOf[t].reach / 1000,
    /** Squares a second. */
    pace: (t: Troop): number => armsOf[t].pace * Rules.second / 1000,
}

const helps = ["balm", "ward", "roots"] as const
export type Help = typeof helps[number]
const helpNames: Record<Help, string> = {
    balm: "Balm", ward: "Ward", roots: "Roots",
};
const helpAbouts: Record<Help, string> = {
    balm: "Heals everybody in the circle for eight seconds. Too slow against one great blow.",
    ward: "Takes away two thirds of all harm in the circle for six seconds. Heals nothing.",
    roots: "Breaks the walls in the circle at once. Does nothing to buildings.",
};
const helpPrices: Record<Help, number> = {
    balm: 30, ward: 35, roots: 30,
};
const helpReaches: Record<Help, number> = {
    balm: 2800, ward: 3000, roots: 1900,
};
const lasts: Record<Help, number> = {
    balm: 160, ward: 120, roots: 1,
};

export const Help = {
    allCases: helps as readonly Help[],
    name: (h: Help): string => helpNames[h],
    about: (h: Help): string => helpAbouts[h],
    price: (h: Help): number => helpPrices[h],
    number: (h: Help): number => helps.indexOf(h),
    /** Thousandths of a square. */
    reach: (h: Help): number => helpReaches[h],
    radius: (h: Help): number => helpReaches[h] / 1000,
    lasts: (h: Help): number => lasts[h],
    balmHeals: 9, rootsHarm: 900,
}

export type ArmyJSON = { troops: number[], helps: number[] }
/** So many of each troop and help. Never less than none. Changes in place: whoever needs it as it was makes a `copy()`. */
export class Army {
    readonly troops: number[]
    readonly helps: number[]
    constructor(t: Partial<Record<Troop, number>> = {}, h: Partial<Record<Help, number>> = {}) {
        this.troops = troops.map(x => Math.max(0, t[x] ?? 0))
        this.helps = helps.map(x => Math.max(0, h[x] ?? 0))
    }
    static from(j: ArmyJSON): Army { const a = new Army(); a.troops.splice(0, a.troops.length, ...Troop.filled(j.troops, 0)); a.helps.splice(0, a.helps.length, ...j.helps); return a }
    toJSON(): ArmyJSON { return { troops: Troop.written(this.troops, 0), helps: [...this.helps] } }
    copy(): Army { const a = new Army(); a.troops.splice(0, a.troops.length, ...this.troops); a.helps.splice(0, a.helps.length, ...this.helps); return a }
    get(x: Troop | Help): number { return x in numbers ? this.troops[numbers[x as Troop]] : this.helps[helps.indexOf(x as Help)] }
    set(x: Troop | Help, n: number): void { if (x in numbers) this.troops[numbers[x as Troop]] = Math.max(0, n); else this.helps[helps.indexOf(x as Help)] = Math.max(0, n) }
    add(x: Troop | Help, n: number): void { this.set(x, this.get(x) + n) }
    plus(b: Army): Army { const c = this.copy(); for (const x of [...troops, ...helps]) c.add(x, b.get(x)); return c }
    get room(): number { return troops.reduce((n, t) => n + rooms[t] * this.get(t), 0) }
    get helpRoom(): number { return this.helps.reduce((a, b) => a + b, 0) }
    get count(): number { return this.troops.reduce((a, b) => a + b, 0) }
    get price(): number { return troops.reduce((n, t) => n + troopPrices[t] * this.get(t), 0) + helps.reduce((n, h) => n + helpPrices[h] * this.get(h), 0) }
    get isEmpty(): boolean { return this.count === 0 && this.helpRoom === 0 }
    get canFight(): boolean { return troops.some(t => !Troop.heals(t) && this.get(t) > 0) }
    get isSound(): boolean { return this.troops.length === troops.length && this.helps.length === helps.length && [...this.troops, ...this.helps].every(n => Number.isInteger(n) && n >= 0 && n <= 1000) }
}
