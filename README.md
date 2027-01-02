# Novrin Clan Keep

A world-building strategy game for the Mac, with an early version for Windows. Raise a fortress into a village, a town, a city and a country of your own. Train troops and raid the villages of other clans.

- **Your village:** a Keep with twenty levels that looks grander as it grows, quarries and hives, camps, walls, and defences from arrow nests to flak guns, missiles, lasers, radar and electric fences. Move everything whenever you like, or try a whole layout in a plan first. Build whatever you can pay for, sell what you no longer want, and buy more land, up to twelve strips, when the field is full.
- **People who live there:** houses, food, water, schools and parks bring villagers and joy. Animals, fields, mills and bakeries feed them, mines and workshops make what is needed, and wind, sun or coal bring power.
- **Water and ways:** lay rivers, ponds, bridges, roads and railways square by square, or let one button join everything by roads.
- **Trade and transport:** a market with prices that move, and carts, lorries, boats, ships, trains and aircraft that carry goods to the villages you have beaten.
- **Five ages**, from fortress to country, laws of your choice, and six more settlements to found and join by road, rail, water or air.
- **Sixteen troops and three helps**, from spears to helicopters, fighter jets, ambulances and engineers, each with a strength and a weakness.
- **Thirty villages to raid** in five lands, each made by hand, and villages without end: the same number gives the same village on every Mac.
- **See every battle again**, at one, two or four times the speed, from any moment.
- **Raiders come to you**, now and then, only while you play. You may send them away. Your army, the aircraft of the Air Base, and the cars and tanks of the Motor Pool go out to meet them, and nobody is lost by it.
- **Four seasons, day and night:** blossom, high corn, red leaves and snow, with weather to look at. Each season gives a little more of something and takes nothing.
- **Wild beasts** come out of the woods, from wolves to trolls, a Frost Wyrm and an Ember Dragon. You may send them away, or switch them off.
- **Twelve heroes** in the Guild Hall, each with a power of its own, and tamed beasts in the Beast Yard. They defend your village, and three heroes come along on a raid.
- **Tales and feasts:** travellers with nineteen tales in which you choose the way, and a feast in every season.
- **Weekly festivals** offer three objectives for raids, new stars and successful defences. Collect each gift once before the next Monday UTC.
- **Fair:** no advertising, no purchases, no account. Raising a building takes seconds or a few minutes, or no time at all if you like. Nothing is ever lost because you were away.
- **For everybody:** mouse, trackpad or keyboard alone, VoiceOver, day and evening, and four short lessons.

## Windows

Version 1.1.0 is for Windows 10 and 11 on ordinary (x64) computers. It is the same game from fortress to country, with the same villages, troops and rules as the Mac had in its version 1.1.0. What came to the Mac later is not in it yet: levels above eight, more than four strips of land, an army that defends the village, seasons, beasts, heroes and tales. It has been tried by automatic play on one Windows computer, not yet by people.

The installer is not signed with a paid certificate, so Windows may warn you. Choose **More info**, then **Run anyway**. Everything stays in `%APPDATA%\Novrin Clan Keep`. An Android version is in work.

## Your village is safe

- It is saved after every step. A battle waits when you leave it and goes on at the same moment, even after a restart.
- A few older copies are kept. A damaged file, or one from a newer version, is never overwritten. The app says so.
- A raided village stands again at once. Raiders can take at most a tenth of your stores.

All rules are in [docs/design.md](docs/design.md).

## Keys

| Key | Does |
|---|---|
| Arrow keys | move a marked place over the field |
| ↩ | choose, put, or land a troop there |
| Tab, ⇧ Tab | next, previous building |
| 1 to 9, 0, - | in a battle: choose the first eleven troops in the bar, from left to right |
| D, F, G | in a battle: choose Balm, Ward, Roots |
| C, Y, Z | in a battle: the three heroes, first to land them, then for their power |
| Space or P | pause, go on |
| B, T, S, N, L | build, troops, Smithy, more land, plan the layout |
| in a list | arrows choose, ↩ builds, trains or makes better, Delete sends a troop home |
| R, M | raise, move the chosen building |
| A | the same army as last time |
| E | follow the Elder's advice |
| O | close a message |
| W, K, U | in a plan: buildings or walls, take up all walls, use it |
| X, H | in a battle: speed, call home |
| ← → | in a replay: five seconds back or forth |
| ⌘← ⌘→ | on the Raids page: the village before, the next one |
| V | watch the newest battle |
| Delete | sell the chosen building, after a question, or the chosen wall, at once |
| Esc | put away, close, leave |
| ⌘Z and ⇧⌘Z | undo and redo in a plan |
| ⌘+, ⌘-, ⌘0 | larger, smaller, show everything |
| ⌘1 to ⌘7, and ⌘, | Village, Trade, Country, Raids, Battles, How to Play, Festival, Settings |
| , and . | turn the view left, right |
| ⌃⌘F | full screen |

To reach the buttons and settings on the other pages with Tab, switch on Keyboard navigation in System Settings, Keyboard.

Two fingers move the field, a pinch makes it larger. When something stands behind a building, turn the view: with the two round arrows, the keys `,` and `.`, or two fingers. Hold the mouse button to land one troop after another. Hold ⇧ while you build to place several of the same.

## Limits

- You play against the computer only. Playing against people would need a server.
- It has been tried on one Mac with Apple silicon. It has not been tried on Intel or on other Macs yet, and the download is for Apple silicon only.
- A battle fought by an older version may not be shown any more when the rules have changed. The app says so.

## Privacy

It never uses the internet. Village, battles and settings stay in `~/Library/Application Support/Novrin Clan Keep`.

## Install

Needs macOS 14 or later and Apple silicon. The app is not signed with a paid Apple account, so macOS blocks it the first time. Try to open it once, then choose **Open Anyway** in System Settings, Privacy & Security.

## Build

- `macos/Sources/KeepCore`: rules, battles, villages, campaign, files and sounds, without the window.
- `macos/Sources/KeepArt`: models the pictures in code and renders them, in sets with a file each: `defences`, `economy`, `people`, `food`, `industry`, `trade`, `weapons`, `ways`, `traffic`, `folk`, `goods`, `troops`, `crowd` and others (all are in `ArtIndex.sets`). `cd macos && swift build && .build/debug/KeepArt economy` writes the sheets of one set anew and leaves the others alone; without a name, all. The same models give the same files. `.build/debug/KeepArt --look <folder> nest3` renders single pictures to look at.
- `macos/Sources/KeepView`: the field's view and the list of pictures, shared by both.
- `play`: the version for Windows and Android, in TypeScript; see [docs/play.md](docs/play.md).
- `macos/Sources/NovrinClanKeep`: the app. It uses `novrin-kit`, which must be in the folder next to this one.

```bash
cd macos && swift test
```

```bash
macos/package.sh
```

The app and the disk image are then in `macos/dist`.

For trying things out, in a debug build only:

| Setting | Does |
|---|---|
| `NOVRIN_DATA=<folder>` | keeps everything there; no sound |
| `NOVRIN_DEMO=1` | keeps everything in a temporary folder of its own; no sound |
| `NOVRIN_SNAPSHOT=<folder>` | draws the window into files there and quits; `NOVRIN_SCENE` is a list such as `village8,raid30:dark` (all names are in `Demo.swift`), `NOVRIN_SIZE` is `1200x740` |
| `NOVRIN_SHEET=<file prefix>` | draws all buildings and troops into two files, day and evening |
| `NOVRIN_SELFTEST=<empty folder>` | plays through the app’s own buttons, keys, menu and field, without sound, and ends with code 0 when all was right. It has one minute, so build it with `swift build -c release -Xswiftc -DDEBUG --scratch-path .build/fast` |
| `NOVRIN_MEASURE=<seconds>` | with `NOVRIN_DEMO=1`: how much processor time the app needs; `NOVRIN_SCENE` is `rest` or `battle` |
