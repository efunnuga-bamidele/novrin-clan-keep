import type { Kind } from "./Rules.ts"

// What the village is made of beyond the fortress: one row for each kind. Everything about a `Kind` is asked of `Kind` in Rules.ts.
export type Group = "defence" | "army" | "people" | "food" | "works" | "power" | "trade"
const groupNames: Record<Group, string> = { defence: "Defences", army: "Army", people: "People", food: "Food and animals", works: "Materials", power: "Power", trade: "Trade", }
export const Group = {
    allCases: Object.keys(groupNames) as Group[],
    name: (g: Group): string => groupNames[g],
}

export type Trait = {
    readonly name: string, readonly group: Group, readonly size: number, readonly health: number
    /** Stone, honey, wood, bricks, steel and tools for the first level, in tenths of `Kind.steps`. */
    readonly price: readonly number[]
    /** How many there may be at the plain price. */
    readonly plenty: number, readonly isSingle: boolean, readonly about: string
}
function trait(name: string, group: Group, size: number, health: number, price: number[], plenty: number, isSingle: boolean, about: string): Trait {
    return { name, group, size, health, price, plenty, isSingle, about }
}

/** What came with the world, in the order of the lists. */
export const world: readonly Kind[] = ["flak", "missiles", "radar", "searchlight", "mine", "mortar", "laser", "fence", "hangar", "house", "well", "park", "school", "hospital", "firehouse", "townhall", "monument", "farm", "orchard", "henhouse", "sheepfold", "cowshed", "pigsty", "stable", "fishery", "mill", "bakery", "woodcutter", "claypit", "ironmine", "coalmine", "brickworks", "foundry", "toolsmith", "weaver", "warehouse", "turbine", "solar", "powerhouse", "market", "depot", "harbour", "station", "airfield"]
/** Nothing for the kinds of the fortress. */
export const traits: Partial<Record<Kind, Trait>> = {
    flak: trait("Flak Gun", "defence", 2, 390, [10, 0, 0, 0, 0, 0], 3, false, "Shells that burst among flyers, far up and again and again. Cannot aim at walkers."),
    missiles: trait("Missile Battery", "defence", 2, 360, [14, 0, 0, 0, 0, 0], 2, false, "One missile after another that follows a flyer wherever it goes. Very hard, very far, and slow. Cannot aim at walkers."),
    radar: trait("Radar", "defence", 2, 300, [8, 3, 0, 0, 0, 0], 1, false, "Does not shoot. Every defence close to it reaches farther."),
    searchlight: trait("Searchlight", "defence", 2, 300, [6, 2, 0, 0, 0, 0], 1, false, "Lights up what comes near: whoever stands in its light takes more harm from everything."),
    mine: trait("Mine", "defence", 1, 60, [2, 0, 0, 0, 0, 0], 8, false, "Lies in the ground, and nobody sees it. Goes off once under walkers, and lies there again after the fight."),
    mortar: trait("Mortar", "defence", 2, 360, [12, 0, 0, 0, 0, 0], 2, false, "Throws a shell very far and high, over walls and houses, on to whole groups on the ground. Blind close by."),
    laser: trait("Laser Tower", "defence", 2, 430, [13, 4, 0, 0, 0, 0], 2, false, "A ray that goes through everybody in its line, on the ground and in the air."),
    fence: trait("Electric Fence", "defence", 1, 0, [0, 0, 0, 0, 0, 0], 0, false, "A wall under power. Whoever strikes it gets a stroke back. Set it on a free square, or on a wall that stands."),
    hangar: trait("Air Base", "army", 3, 380, [9, 7, 0, 0, 0, 0], 1, true, "Each level brings something new for the air: Helicopter, then Fighter Jet."),
    house: trait("House", "people", 2, 240, [6, 0, 0, 0, 0, 0], 12, false, "People live here. From a cottage of clay to a tower of glass, as it is raised."),
    well: trait("Well", "people", 1, 200, [4, 0, 0, 0, 0, 0], 3, false, "Water for everybody near. Healthy people work better."),
    park: trait("Park", "people", 2, 160, [4, 2, 0, 0, 0, 0], 4, false, "Trees, benches and a pond. People like to live near it."),
    school: trait("School", "people", 3, 330, [7, 4, 3, 0, 0, 0], 2, false, "People who learned something make more of everything."),
    hospital: trait("Hospital", "people", 3, 360, [8, 6, 0, 3, 0, 0], 1, false, "Keeps people healthy, and sends out Ambulances in a fight."),
    firehouse: trait("Fire Station", "people", 3, 360, [8, 3, 2, 0, 0, 0], 1, false, "After a raid what was broken stands again sooner, and the village loses less."),
    townhall: trait("Town Hall", "people", 3, 600, [10, 6, 4, 0, 0, 0], 1, true, "Here the country is run: laws for everybody, one more with each second level."),
    monument: trait("Monument", "people", 2, 500, [20, 10, 0, 4, 2, 0], 1, false, "Good for nothing but pride, and that is a lot."),
    farm: trait("Field", "food", 3, 120, [3, 2, 0, 0, 0, 0], 5, false, "Grain, green in spring and golden before the harvest."),
    orchard: trait("Orchard", "food", 3, 160, [4, 2, 0, 0, 0, 0], 3, false, "Apples, pears and plums."),
    henhouse: trait("Hen House", "food", 2, 160, [3, 2, 0, 0, 0, 0], 2, false, "Hens, and eggs every day."),
    sheepfold: trait("Sheepfold", "food", 3, 180, [4, 3, 0, 0, 0, 0], 2, false, "Sheep. Their wool becomes cloth."),
    cowshed: trait("Cow Shed", "food", 3, 220, [5, 4, 0, 0, 0, 0], 2, false, "Cows on a meadow, and milk."),
    pigsty: trait("Pigsty", "food", 2, 180, [4, 3, 0, 0, 0, 0], 2, false, "Pigs in the mud, as pigs like it."),
    stable: trait("Stable", "food", 3, 240, [6, 4, 0, 0, 0, 0], 1, false, "Horses. Carts and wagons go faster with them."),
    fishery: trait("Fishing Hut", "food", 2, 200, [5, 0, 0, 0, 0, 0], 2, false, "Fish out of the river. Stands beside water."),
    mill: trait("Mill", "food", 2, 260, [7, 0, 2, 0, 0, 0], 2, false, "Makes flour out of grain. Beside water it works half as fast again."),
    bakery: trait("Bakery", "food", 2, 260, [6, 2, 2, 0, 0, 0], 2, false, "Bread out of flour. Everybody likes bread."),
    woodcutter: trait("Woodcutter", "works", 2, 200, [4, 0, 0, 0, 0, 0], 3, false, "Fells trees at the edge of the land, and plants new ones."),
    claypit: trait("Clay Pit", "works", 2, 180, [4, 0, 0, 0, 0, 0], 2, false, "Clay for bricks."),
    ironmine: trait("Iron Mine", "works", 2, 280, [7, 0, 2, 0, 0, 0], 2, false, "Ore out of the hill."),
    coalmine: trait("Coal Mine", "works", 2, 280, [7, 0, 2, 0, 0, 0], 2, false, "Coal for the Foundry and the Power Station."),
    brickworks: trait("Brickworks", "works", 3, 320, [7, 2, 3, 0, 0, 0], 2, false, "Burns clay to bricks."),
    foundry: trait("Foundry", "works", 3, 380, [9, 3, 3, 3, 0, 0], 2, false, "Steel out of iron and coal."),
    toolsmith: trait("Toolmaker", "works", 2, 280, [6, 3, 2, 0, 0, 0], 1, false, "Tools out of wood and steel. Whoever has tools works faster. Its Engineers go along on a raid."),
    weaver: trait("Weaver", "works", 2, 240, [5, 3, 2, 0, 0, 0], 1, false, "Cloth out of wool."),
    warehouse: trait("Warehouse", "works", 3, 360, [7, 0, 2, 0, 0, 0], 2, false, "Room for more of all goods."),
    turbine: trait("Wind Turbine", "power", 2, 260, [5, 0, 0, 0, 2, 0], 3, false, "Power out of wind."),
    solar: trait("Solar Field", "power", 3, 180, [4, 0, 0, 0, 2, 2], 3, false, "Power out of the sun. Quiet and clean."),
    powerhouse: trait("Power Station", "power", 3, 460, [9, 0, 0, 4, 3, 0], 1, false, "Much power out of coal."),
    market: trait("Market", "trade", 3, 260, [6, 3, 2, 0, 0, 0], 1, false, "People buy here what is left over, and pay with coins. Raises trade with others."),
    depot: trait("Depot", "trade", 3, 300, [6, 3, 3, 0, 0, 0], 1, false, "Carts, then wagons, then lorries, as it is raised. They carry goods on roads to other places."),
    harbour: trait("Harbour", "trade", 3, 340, [8, 3, 4, 0, 0, 0], 1, false, "Boats, then ships. Much room, not fast. Stands beside water."),
    station: trait("Railway Station", "trade", 4, 420, [10, 4, 0, 4, 4, 0], 1, false, "Trains: much, and fast."),
    airfield: trait("Airport", "trade", 4, 380, [12, 6, 0, 4, 6, 2], 1, false, "Aircraft: the fastest of all, to every place."),
}

/** What is made, carried and sold. New ones only at the end: files hold them by their number. */
export type Goods = "wood" | "clay" | "iron" | "coal" | "bricks" | "steel" | "tools" | "wool" | "cloth" | "grain" | "flour" | "bread" | "fruit" | "eggs" | "milk" | "meat" | "fish"
const goodsNames: Record<Goods, string> = { wood: "Wood", clay: "Clay", iron: "Iron", coal: "Coal", bricks: "Bricks", steel: "Steel", tools: "Tools", wool: "Wool", cloth: "Cloth", grain: "Grain", flour: "Flour", bread: "Bread", fruit: "Fruit", eggs: "Eggs", milk: "Milk", meat: "Meat", fish: "Fish", }
const allGoods = Object.keys(goodsNames) as Goods[]
export const Goods = {
    allCases: allGoods,
    /** The `rawValue` on the Mac. */
    number: (g: Goods): number => allGoods.indexOf(g),
    name: (g: Goods): string => goodsNames[g],
    /** Coins for one, on a usual day. */
    value: (g: Goods): number => values[allGoods.indexOf(g)],
    /** Can be eaten as it is. */
    isFood: (g: Goods): boolean => g === "bread" || g === "fruit" || g === "eggs" || g === "milk" || g === "meat" || g === "fish",
}

/** Coins for one, on a usual day, by the number of each. */
const values = [2, 2, 3, 3, 5, 9, 14, 3, 8, 2, 4, 7, 3, 3, 3, 5, 4]

/** What lies on the ground of a square instead of grass. New ones only at the end. */
export type Ground = "water" | "road" | "rail" | "bridge" | "railBridge"
const groundNames: Record<Ground, string> = { water: "Water", road: "Road", rail: "Rails", bridge: "Bridge", railBridge: "Railway Bridge", }
const allGround = Object.keys(groundNames) as Ground[]
export const Ground = {
    allCases: allGround,
    /** The `rawValue` on the Mac. */
    number: (g: Ground): number => allGround.indexOf(g),
    name: (g: Ground): string => groundNames[g],
    /** Walkers wade through it slowly. */
    isWet: (g: Ground | undefined): boolean => g === "water",
    isRoad: (g: Ground | undefined): boolean => g === "road" || g === "bridge",
    isRail: (g: Ground | undefined): boolean => g === "rail" || g === "railBridge",
    isWater: (g: Ground | undefined): boolean => g === "water" || g === "bridge" || g === "railBridge",
}
