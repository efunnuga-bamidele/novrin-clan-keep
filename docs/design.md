# Novrin Clan Keep: design

A strategy game for one player: build a village, train troops, raid the villages of other clans. Mac first, native Swift with SpriteKit.
No account, no internet, no advertising, no purchases, no waiting for days.

## World

The Fells are five lands between the reed shore and the snow. Small clans live there, each round its **Keep**. They cut **stone**
and gather **honey**, and they raid each other, by old custom, without hurting anyone: a troop that is beaten runs home,
and a village that was raided stands again the next moment. You lead one clan. Names, drawings, rules and numbers are this game's own.

## The field

32 × 32 squares, seen at an angle. Buildings may stand on the inner 26 × 26; the rim of three squares is always free.
The player's own village can grow four times, by two squares on every side each time, to 42 × 42 for buildings (`Base.grown`, `Grid`). Old squares keep their numbers, so the new ones
have negative ones, and nothing moves. Each strip costs more stone and honey (`Realm.landPrices`); no Keep level is needed. All other villages keep the plain size.
Everything in a battle is counted in whole numbers: 1 square = 1000, 20 steps = 1 second. There is no chance in a battle.

## Buildings

`Rules.swift` holds all numbers; this is what they mean.

| Building | Size | For |
|---|---|---|
| Keep | 4 | The heart. Its level (1 to 8) decides how high buildings go, and how many of each kind it provides for. Holds some stone and honey |
| Quarry, Hive | 2 | Bring stone and honey all the time |
| Stoneyard, Honey Cellar | 3 | Hold more |
| Muster Green | 3 | Room for troops |
| Drill Yard | 3 | Each level brings a new kind of troop |
| Smithy (Keep 2) | 3 | Makes each kind of troop better, one rank at a time |
| Herb Hut (Keep 3) | 3 | Room for helps |
| Wall | 1 | Holds up walkers. All walls have one level, raised together |
| Arrow Nest | 2 | Quick, one target, ground and air. *Weak against many at once* |
| Stone Thrower (Keep 2) | 2 | Far, hits a whole group on the ground. *Slow; the stone lands where the group was; blind close by* |
| Bramble Ring (Keep 3) | 2 | Hits and slows all walkers around it. *Short reach; never reaches slingers at their distance* |
| Sunglass (Keep 4) | 2 | A ray that grows hotter on the same target. *Starts again with each new target, so many small ones beat it* |
| Kite Lance (Keep 5) | 2 | Flyers first, and very strong against them. Walkers only when no flyer is in reach, *one at a time with a tenth of the harm* |
| Machine Gun (Keep 3) | 2 | Very fast, little harm a shot, one target, ground and air. *Slow against what is very tough* |
| Rocket Battery (Keep 5) | 2 | Three rockets at a time on a whole group, ground and air, from very far. *Slow; blind close by* |
| Shock Tower (Keep 6) | 2 | A hard stroke that jumps on up to three times, each time with six tenths of the harm. *Weak against troops that keep apart* |
| Iron Works (Keep 4) | 3 | Each of its four levels brings a modern troop: Gunner, Robot, Drone, Tank |

Level *n* has 100 % + 22 % · (*n* − 1) of the strength of level 1, for buildings and for troops alike.

## Troops and helps

| Troop | Room | Goes for | Strong | Weak |
|---|---|---|---|---|
| Spearfolk | 1 | nearest building | cheap, sturdy for its size | must come close |
| Slinger | 1 | nearest building | shoots over walls | falls quickly |
| Magpie | 1 | stores and mines | very fast, three times the harm to them | useless against defences |
| Ram Crew | 2 | the wall in its way | opens walls of its own rank at one blow, once | then it is gone |
| Bullhide | 5 | defences | takes very much | hits softly, slow; the Sunglass melts it |
| Herbalist | 4 | follows a friend | heals those around the friend | cannot fight |
| Owl Rider | 4 | nearest building | flies over walls | Kite Lances |
| Stormcaller | 4 | nearest building | hits several things from afar | falls at once |
| Gunner | 1 | nearest building | fires fast, a little sturdier than a Slinger | must come closer |
| Robot | 9 | defences | very tough, hits hard | takes much room; the Sunglass |
| Drone | 4 | nearest building | flies, shoots from a distance | falls quickly; Kite Lances |
| Tank | 19 | nearest building | shoots farthest, shells hit several things | very slow, costs the most, less tough than a Robot |
| Helicopter (Air Base 1) | 8 | defences | flies, shoots from a distance in short bursts | Flak, Missiles, Kite Lances |
| Fighter Jet (Air Base 3) | 12 | what shoots at flyers, then other defences | fastest of all, one hard strike in each pass | thin skin, six seconds from strike to strike |
| Ambulance (Hospital 1) | 6 | follows a friend | heals people and machines around it, more than a Herbalist | cannot fight, easily beaten for its size |
| Engineer (Toolmaker 1) | 2 | walls and fences, then the nearest building | opens walls with eight times its harm and stays; fences and mines do nothing to it | does little to buildings |

Helps are laid on a place during battle: **Balm** heals in a circle for some seconds, **Ward** takes most of the harm away in a circle for some
seconds, **Roots** break the walls in a circle and do nothing else.

Training is done at once and costs honey. A troop can be sent home again for the full price.

## Battle

- The attacker lands troops one after another, on any free square that is not next to a building. So a hole of 3 × 3 squares inside a village is a landing place.
- **Choosing**: a troop takes the nearest building of the kind it prefers, any building when there is none, and keeps it until it falls.
- **Way**: walkers take the shortest way, where breaking a wall counts as much as eight squares more and a building in the way as ten. So they go round when the way round is short. Ram Crews
  walk as if walls were not there and burst at the first one. Corners cannot be squeezed through.
- The way is worked out from the target outwards over all squares (Dijkstra); since everything can be broken, there is always a way. It is worked out again only when something falls.
- **End**: everything has fallen, or no troop that can fight is left on the field or waiting, or 150 seconds are over, or the attacker calls the troops home. So a battle takes at most 3000 steps.
- **Stars**, each for itself: the Keep has fallen; every defence has fallen; everything has fallen (walls do not count). One star is a win.
- **Loot** lies in Keep, stores and mines and is won when they fall. What the own stores cannot hold is left there; the game says so before.
- Troops that did not land or are still standing go home and can be used again.
- **Replay**: the start and the list of orders with their steps. The same start and orders give the same battle on every Mac. Each has the number of the rules it was
  fought by; a version with other rules does not show it wrongly but says that it is too old. A test holds the fingerprint of known battles, so the rules cannot change unnoticed.

### Air defence, rays, fences and water

| Defence | In a fight |
|---|---|
| Flak Gun | Flyers only. Fast, and each shell bursts among them |
| Missile Battery | Flyers only, one at a time. Follows its target, very hard, very far, slow |
| Radar | Does not shoot. Defences within 6 squares reach a fifth farther; a second one adds nothing |
| Searchlight | Does not shoot. Whoever is within 7 squares takes a quarter more harm from everything; a second one adds nothing |
| Mine | Goes off once under walkers. Stops nobody, is no target, and counts for no star and no share. Landing places do not give it away |
| Mortar | Walkers only, from 4 to 14 squares, over walls |
| Laser Tower | Everybody near the line from the tower through its target, as far as it reaches |
| Electric Fence | A wall. Each blow from close by brings a stroke back. Flyers, shooters and Ram Crews feel nothing |

All but the mine and the fence are defences: Bullhides and Robots go for them, and the star for the defences needs them, too.

Nobody lands on water. Walkers wade at two fifths of their pace, and the way counts it as two and a half times as long, so they take a bridge or go round when that is not much longer.
Roads and bridges change nothing. Flyers do not care. Since water never closes a way, nobody can be stuck.

A fight without any of this goes step for step as before, so `Rules.version` is still 2.

Measured with `KeepLab world`: raids won by the automatic player at equal levels, on twelve endless villages of each strength. First as they are, then with one of each new
defence and four mines beside the Keep, then with six more of the older defences instead (Kite Lance, Rocket Battery, Arrow Nest, Machine Gun, Stone Thrower, Shock Tower).

| Strength | On foot: as it is | new ones | six older ones | By air: as it is | new ones | six older ones |
|---|---|---|---|---|---|---|
| 5 | 51 % | 9 % | 7 % | 20 % | 0 % | 0 % |
| 6 | 58 % | 19 % | 18 % | 27 % | 1 % | 1 % |
| 7 | 59 % | 22 % | 21 % | 27 % | 0 % | 1 % |
| 8 | 47 % | 16 % | 16 % | 17 % | 0 % | 0 % |

So the new ones are as good as the older ones and no better; six more of any kind make a village much harder. Villages made by the game should get them in place of others, not on top.
The largest army (400 troops, `KeepLab crowd`) took 29 millionths of a second a step before and 31 after.

### Leaving in the middle of a battle

A battle waits whenever its page is left, the window is hidden or another app comes to the front. Nothing is lost and nothing is won by it. Start, orders and step are saved, and the raid goes on, paused, at the same step the next time. Looking at a village before the first troop lands costs nothing.
When a later version with other rules finds such a raid, it gives all its troops back.

## Building and selling

Everything can be built from the start by whoever can pay for it. The numbers in brackets above say from which Keep level one is provided for. Each one beyond what the Keep provides for
costs half of the plain price more than the one before. There is only one Keep, Drill Yard, Iron Works and Smithy. At most 600 buildings, 800 walls, and an army of 400 places and 40 helps, so that battles stay quick.

Selling brings back half of the plain price of all levels, never the extra, so building and selling is never a gain; a wall brings its whole price. Not for sale: the Keep, the Drill Yard, the last quarry, hive
and Muster Green, what is being raised, what the army needs for its room or its kinds of troop, and the Smithy while troops hold ranks from it. Nothing is sold during a raid. For a building the game asks first; a wall goes at once.

## The world

What was asked for is in `docs/world.md`. Nobody starves, nobody leaves, nothing breaks: whatever is missing only means less of a gain. All of it is counted in whole numbers and steps of ten seconds, so it comes out the same however often it is looked at.

```swift
// World.swift
realm.have(_ g: Goods) -> Int;  realm.coins: Int;  realm.goodsRoom: Int      // room for each kind of goods
Recipe.all: [Recipe];  kind.recipe: Recipe?;  goods.recipe: Recipe;  goods.from: String   // who makes it, out of what
Realm.worthGoods(_ b: Building) -> [Goods: Int]                              // comes back beside `worth` when it is sold
// Ground.swift
Ground.laid: [Ground];  ground.name;  ground.price: Kind.Price               // of one square
realm.whyNotLay(_:at:) -> Refusal?;  realm.lay(_:at:) throws
realm.top(at:) -> Ground?;  realm.whyNotClear(at:) -> Refusal?;  realm.clear(at:) throws
```

**Goods** are paid for like stone and honey, and half of them come back when something is sold. A Keep holds 50 and its step (`Kind.steps`) of each kind, a Warehouse 50 and twice its step; what comes back may lie above that.
Woodcutter and Clay Pit cost only stone; every other kind of goods follows from these two, which a test shows.

| Made by | Goods | Out of |
|---|---|---|
| Woodcutter, Clay Pit, Iron Mine, Coal Mine | wood, clay, iron, coal | |
| Brickworks | bricks | clay |
| Foundry | steel | iron, coal |
| Toolmaker | tools | wood, steel |
| Sheepfold, Weaver | wool, cloth | wool for the cloth |
| Field, Mill, Bakery | grain, flour, bread | each out of the one before |
| Orchard, Hen House, Cow Shed, Pigsty, Fishing Hut | fruit, eggs, milk, meat, fish | |

**Ground**, a square: water 4 stone, road 3 stone, rails 6 stone and 1 steel. The whole price comes back. A way on water becomes a bridge, and so does water led under a way; taking up takes the way first, then the water.
A road and rails cannot cross. Water that a Fishing Hut or Harbour stands on cannot be taken away. A fence set on a wall that stands gives the stone of the wall back.

**People** (`Living.swift`): houses hold 5 to 80, the Keep 6. Half of them come by themselves, the others where there is food. Each of them eats 0.6 meals a minute, of what there is most of.
**Joy** (0 to 100): food for all 20, kinds of food 24, water 12, parks 12, health 12, learning 10, cloth 5, a monument 5, and what laws add or take.
**Pace**: 50 to 100% by the hands there are for the work places, times 100% and half of joy, up to 25 for power, 10 for schools, 10 for tools in store, and laws. Power comes from wind, sun, or coal that is burnt.
**Ages**: see `Realm.needs(_:)`. Each comes once, with coins, and changes the look of roads. None is lost again.
**Laws**: one, and one more with each second level of the Town Hall.
**Market** (`Trade.swift`): pays less for the next the more is sold, and asks half as much again as it pays. The price goes back to usual by a hundredth every ten seconds. People pay coins there by themselves.
**Routes**: a Depot, Harbour, Station or Airport sends vehicles to villages that were beaten once. The first three need their way to the edge of the land. A vehicle leaves with a full load only, and goes again and again. Every village pays double for two kinds of goods, and has two that are cheap.
**Country** (`Country.swift`): six places can be founded and raised. They are not walked through or fought over: each has a level, and sends its goods home once a way leads there (road 60%, water 80%, railway 100%, air 120%).

## Raids

**Campaign**: thirty villages in five lands, made by hand in `Campaign.swift`. Each opens when the one before has a star. Each new star brings a gift once; loot can be won every time.

What the tests show by fighting: every village can be won with what a Keep of its level can have, by the automatic player; from village 15 on, none is won with everything landed at
once in one place, whichever of many places and armies is tried; and the strength that is needed rises from village to village.

**Without end**: a number and a strength from 1 to 8 give a village. The same number always gives the same one.
From strength 4 on, three of four numbers are modern: new defences stand on the squares of older ones, never on top of them, with a house, a field and a park; mines too, and fences under power from strength 6. Raiders go with the times as well: an Engineer from Keep 4, an Ambulance from 5, a Helicopter from 6, a Fighter Jet from 7.

**Automatic player** (`Captain`): it chooses a side and an army, sends the strong ones first, opens walls, keeps the others behind, uses the helps where the troops are. It only gives orders a player could give. The computer's raids on you use it too.

## Defence

Raiders come after some minutes of play (only while the game is in front, only from Keep 2 on, never while something else is going on), or when asked for. The player may send them away without a loss, and the setting can be switched off.
Holding the Keep brings a gift. When it falls, they take at most a tenth of what is in the stores. All buildings stand again at once. The raiders get a little stronger after each defence that held and weaker after each that fell.
The raiders' plan is worked out when they come, and then watched like a replay; it can be skipped to its end. The result counts when it has been seen or skipped. Whoever quits in the middle finds the same attack again.
**Practice**: your own troops against your own village, without cost or gain.

## Building up

### Weekly festivals

The Festival page rotates its name each Monday at 00:00 UTC. Objectives count completed raids, new campaign stars and held defences since the first time the game opens that week. Each gift can be collected once. Progress and claims are saved with the village; older saves start a fresh festival when opened. Festivals do not require a connection.

- A new building stands at once. Only raising it takes time: from a few seconds to two and a half minutes, by two crews at the same time, and it can be set to "none". A building goes on working while it is raised.
- Buildings cannot be sold or lost, only moved, for nothing, at any time.
- Quarries and hives also bring something while the game is closed, until the stores are full, for at most eight hours. A Mac clock that was set back or far forward does no harm.
- **Never stuck**: what is held can only grow, and a test buys everything there is, starting from a new village, with what fits into the stores at each time. Since no purchase ever takes away another one, this holds for every order of buying. With no honey and no troops, the first hive brings enough for a small army in about two minutes.
- **Planning**: a copy of the village to move everything in, with undo. It is taken over as a whole or not at all.
- **The Elder** always names one sensible next step.

## Saved data

`~/Library/Application Support/Novrin Clan Keep/`, JSON, readable by the user only.

| File | Holds |
|---|---|
| `village.json` | everything that counts, in one file: village, stores, troops, stars, the raid that is going on. So a raid ends and its loot arrives in the same step |
| (when it is written) | after every step, every few seconds in a battle, and when the window is left. What the quarries bring in between is worked out from the time |
| `village older 1.json` … `3` | copies from earlier starts, at least ten minutes apart |
| `replays.json` | the last twenty battles |
| `settings.json` | sound, looks, times |

Saving writes a new file beside the old one, brings it to the disk, and swaps it.

- **Damaged** (not readable, or not possible by the rules): the file is renamed, never deleted, and the newest older copy that is sound is taken. The app says so.
- **Newer version**, or a file that cannot be read: it is not touched. This version keeps its own beside it, `village v1.json`, beginning with the newest sound older copy, and says so. That file has older copies of its own, so those of the other version stay.
- **Cannot be saved**: the app says so; play goes on.
- A second copy of the app on the same data brings the first to the front and ends.

## Look

- Everything is drawn in code as simple solid shapes with light from the upper left: turf roofs, stone, timber, honey-coloured lamps. Each land has its own ground. Light and dark (evening, with lit windows), after the Mac or by choice.
- Pictures are drawn anew for the size and screen they are shown on.
- Told apart without colour: every building and troop has its own shape; allowed and forbidden places differ by a tick or a cross; bars show strength by length.
- Reduce motion: no swaying, no shaking, no flying pieces; troops still move, since that is the battle.
- When nothing moves, nothing is drawn.
- Many troops can stand on the same spot in the rules. They are drawn a little apart, so that each can be seen.
- Sounds are worked out in code, quiet, with a volume and an off switch.

## Turning the view

The view turns in quarters (`Turn` in KeepView), so that nothing stays hidden behind a building. Rules and saved villages never know of it: only the way from the squares to the picture turns. The pictures of buildings exist from one side only, so they keep facing the player, while ground, shores, roads, rails, bridges and walls are drawn or chosen anew. The ground of the cliffs stays as it is, because its wall is painted from the front; what stands on it turns. The setting is kept on this Mac.

## Nothing waits

In the window no picture, sound or file is made on the main thread: they are made beside it, and until a picture is ready the old one or a plain place stands for it. `NOVRIN_SCENE=stalls` plays through everything and names each step over 30 ms; the times are in `stalls.md`.

## For everybody

Mouse, trackpad (two fingers move, pinch makes larger) and keyboard: arrows move a place over the field, Return picks or lands, Tab goes to the next building, 1 to 9, 0 and - choose the first eleven troops in the bar from left to right (the twelfth is for the mouse), D, F and G choose Balm, Ward and Roots, Space pauses. In the lists for building, troops and Smithy the arrows choose a card, Return does it and Delete sends a troop home; R raises and M moves the chosen building. While a battle is paused, a click only lets it go on. VoiceOver: buildings are buttons with name, level and place; in battle there are eight landing places round the village and a spoken summary.
The lesson has four short battles.

## Later

Other systems; playing against people, which needs a server; more lands; own villages to share as a number.

Files up to 0.3.0 hold lists of eight troops. When they are read, the new troops are filled in: none of them in the army, rank 1.
