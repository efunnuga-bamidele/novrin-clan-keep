# Novrin Clan Keep

A strategy game for the Mac. Build a village, train troops, raid the villages of other clans.

- **Your village:** a Keep with eight levels, quarries and hives, camps, walls and eight kinds of defence, from arrow nests to machine guns and rockets. Move everything whenever you like, or try a whole layout in a plan first. Build whatever you can pay for, sell what you no longer want, and buy more land when the field is full.
- **Twelve troops and three helps**, each with a strength and a weakness.
- **Thirty villages to raid** in five lands, each made by hand, and villages without end: the same number gives the same village on every Mac.
- **See every battle again**, at one, two or four times the speed, from any moment.
- **Raiders come to you**, now and then, only while you play. You may send them away.
- **Weekly festivals** offer three objectives for raids, new stars and successful defences. Collect each gift once before the next Monday UTC.
- **Fair:** no advertising, no purchases, no account. Raising a building takes seconds or a few minutes, or no time at all if you like. Nothing is ever lost because you were away.
- **For everybody:** mouse, trackpad or keyboard alone, VoiceOver, day and evening, and four short lessons.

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
| ⌘1 to ⌘5, and ⌘, | Village, Raids, Battles, How to Play, Festival, Settings |
| ⌃⌘F | full screen |

To reach the buttons and settings on the other pages with Tab, switch on Keyboard navigation in System Settings, Keyboard.

Two fingers move the field, a pinch makes it larger. Hold the mouse button to land one troop after another.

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
- `macos/Sources/KeepArt`: models the pictures in code and renders them, in sets with a file each: `Defences`, `Economy`, `Troops`, `Lands`, `Things`. `cd macos && swift build && .build/debug/KeepArt economy` writes the sheets of one set anew and leaves the others alone; without a name, all. The same models give the same files. `.build/debug/KeepArt --look <folder> nest3` renders single pictures to look at.
- `macos/Sources/KeepView`: the field's view and the list of pictures, shared by both.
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
| `NOVRIN_SELFTEST=<empty folder>` | plays through the app’s own buttons, keys, menu and field, without sound, and ends with code 0 when all was right |
| `NOVRIN_MEASURE=<seconds>` | with `NOVRIN_DEMO=1`: how much processor time the app needs; `NOVRIN_SCENE` is `rest` or `battle` |
