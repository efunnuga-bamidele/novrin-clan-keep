# Clan Keep for Windows and Android

The user asked on 2027-01-02 for versions for Android and Windows, in the store. The Mac app stays native Swift. Windows and Android share one version, written in TypeScript in `play/`.

## Why this way

- The user's internet is slow: no large downloads. The Swift tools for Android and Windows are gigabytes; this way needs some tens of megabytes here. GitHub's computers build both packages, run the Windows one on Windows and the Android one on an emulator.
- One version for both, so that a fault is mended once.

## Parts

| Folder | What | Taken from |
|---|---|---|
| `play/src/core` | rules, battles, villages, saving | `KeepCore`, file by file with the same names |
| `play/src/view` | the field, drawn with PixiJS (WebGL) | `KeepView`, `Field`, `Crowd`, `Blasts`, `GroundArt`, … |
| `play/src/ui` | pages, panels, cards, drawn with Preact | `Root`, `VillagePage`, `FightPage`, … |
| `play/assets` | the Mac app's rendered pictures as WebP | `Sources/NovrinClanKeep/Art` |
| `play/desktop` | Electron shell for Windows | |
| `play/android` | Android shell: one activity with a WebView | |
| `play/tools` | scripts that make assets and the bundle | |

## Rules for the code

- Plain TypeScript that Node runs by itself: no `enum`, no parameter properties, imports with `.ts`. Names as in the Swift code, one file for each Swift file (`Battle.swift` → `Battle.ts`).
- Swift enums are string unions with the same case names. Structs are plain mutable objects or classes; whoever needs a copy makes one (`copy()`), since Swift copies by itself and TypeScript does not.
- `Int` is a number. `/` of whole numbers is `Math.trunc`. `UInt64` (`Dice`, `Battle.print`) is `BigInt`. Nothing in the core asks for the time or for chance.
- **The same battles as on the Mac.** `KeepLab golden <folder>` writes villages, battles with their checksum at many steps, and villages lived through for days, as JSON from the Swift code. The tests in `play/test` must reach the same values to the last digit.
- Saved villages have the same JSON as on the Mac, so that a village can be carried from one to the other as a file.
- Nothing long on the main thread: pictures are decoded with `createImageBitmap`, grounds are painted in a worker.
- No internet: the page may load nothing from outside (Content-Security-Policy), and the Android app has no internet permission.

## Touch and sizes

Windows: mouse, wheel, keyboard as on the Mac. Android: one finger moves the field, two fingers zoom and turn, a tap picks, holding and moving drags a building or draws walls while one is in the hand. Everything that can be touched is at least 44 points. Layouts: wide (from 900 points), and narrow for phones, upright and lying, with the bar of places below. Folding must keep everything.

## Stages

1. Core with golden tests; pictures and grounds; shells and workflow.
2. Field: village, crowd, battle, blasts, turning, zoom, build by touch and mouse.
3. Pages, sounds, saving, VoiceOver's counterpart (labels for TalkBack and Narrator).
4. Self-test on Windows and on the Android emulator at GitHub, review, release as further files of the same version, store.

## Copies by the system

The game sends nothing itself. On Android the system's own backup (`allowBackup`) may keep the village in the player's account, so that a new phone has it again. No text may promise that a village never leaves the device.
