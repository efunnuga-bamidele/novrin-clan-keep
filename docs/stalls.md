# Blocks of the main thread

Measured with `NOVRIN_DEMO=1 NOVRIN_SCENE=stalls NOVRIN_MEASURE=12 NOVRIN_REST=2 .build/fast/release/NovrinClanKeep` (an optimised build with `-DDEBUG`). `NOVRIN_REST` is the number of seconds after which an unused sheet is given back (60 in the app), `again:` is the second round, after that. `NOVRIN_TELL=1` prints each step as it begins. Sounds are off here, so their blocks are not in the table.

## Before, 1.0.0 (2d6b602)

```
 3921 ms   1 x  again: page battles  |  Art.Sheet.(unpacked in _F7BF3E402E0CEC4E9E74DD2DED09FCBA)() -> Swift.O < closure #1 () -> Swift.Optional<__C.CGImageRef> in Art.Sheet.open() -> < function signa
 2672 ms   2 x  page battles  |  closure #2 (Pen) -> () in static Art.picture(_: Swift.String, land: La < function signature specialization <Arg[4] = Dead> of static Picture.dr < function signature sp
 1578 ms   1 x  again: a defence  |  function signature specialization <Arg[1] = Exploded> of part #1 (Keep < function signature specialization <Arg[4] = Dead> of static Art.pictur < FieldScene.draw(_
 1295 ms   1 x  again: the defence ends  |  FieldScene.(plant in _A4484433B806E7667347FF0ECDD2FC43)() -> () < FieldScene.show(_: FieldLook, sharpness: Swift.Double) -> () < FieldView.(settle in _A4484
  945 ms   3 x  again: the raid is fought  |  Art.Sheet.(unpacked in _F7BF3E402E0CEC4E9E74DD2DED09FCBA)() -> Swift.O < closure #1 () -> Swift.Optional<__C.CGImageRef> in Art.Sheet.open() -> < function
  886 ms   1 x  panel army  |  Art.Sheet.(unpacked in _F7BF3E402E0CEC4E9E74DD2DED09FCBA)() -> Swift.O < closure #1 () -> Swift.Optional<__C.CGImageRef> in Art.Sheet.open() -> < function signature spec
  876 ms   1 x    |  Art.Sheet.(unpacked in _F7BF3E402E0CEC4E9E74DD2DED09FCBA)() -> Swift.O < closure #1 () -> Swift.Optional<__C.CGImageRef> in Art.Sheet.open() -> < function signature specialization
  872 ms   1 x  again: a replay  |  main
  679 ms   1 x  page learn  |  Art.Sheet.(unpacked in _F7BF3E402E0CEC4E9E74DD2DED09FCBA)() -> Swift.O < closure #1 () -> Swift.Optional<__C.CGImageRef> in Art.Sheet.open() -> < function signature spec
  568 ms   1 x  page raids  |  Art.Sheet.(unpacked in _F7BF3E402E0CEC4E9E74DD2DED09FCBA)() -> Swift.O < closure #1 () -> Swift.Optional<__C.CGImageRef> in Art.Sheet.open() -> < function signature spec
  403 ms   1 x  again: page learn  |  main
  379 ms   2 x  the raid ends  |  closure #2 (Pen) -> () in static Art.picture(_: Swift.String, land: La < function signature specialization <Arg[4] = Dead> of static Picture.dr < function signature s
  244 ms   2 x  the raid is fought  |  function signature specialization <Arg[1] = Exploded> of part #1 (Keep < function signature specialization <Arg[4] = Dead> of static Art.pictur < FieldScene.draw
  232 ms   1 x  again: another moment of it  |  Art.Sheet.(unpacked in _F7BF3E402E0CEC4E9E74DD2DED09FCBA)() -> Swift.O < closure #1 () -> Swift.Optional<__C.CGImageRef> in Art.Sheet.open() -> < functi
  190 ms   2 x  a raid is scouted  |  Art.Sheet.(unpacked in _F7BF3E402E0CEC4E9E74DD2DED09FCBA)() -> Swift.O < closure #1 () -> Swift.Optional<__C.CGImageRef> in Art.Sheet.open() -> < function signatu
  166 ms   1 x  again: a raid is scouted  |  function signature specialization <Arg[6] = Dead> of static Art.(settl < function signature specialization <Arg[6] = Dead> of static Art.(settl < function 
  165 ms   1 x  the defence ends  |  main
  134 ms   1 x  again: the raid ends  |  main
  123 ms   1 x  a replay  |  FieldScene.(plant in _A4484433B806E7667347FF0ECDD2FC43)() -> () < FieldScene.show(_: FieldLook, sharpness: Swift.Double) -> () < FieldView.(settle in _A4484433B806E7667347
  118 ms   1 x  panel build  |  main
  113 ms   1 x  a defence  |  main
  111 ms   1 x  again: panel army  |  main
  103 ms   1 x  again: page raids  |  main
  102 ms   1 x  page country  |  main
  102 ms   2 x  back to the village  |  main
  101 ms   1 x  build tab 1  |  main
   96 ms   1 x  the replay is closed  |  main
   95 ms   1 x  again: back to the village  |  main
   92 ms   1 x  page trade  |  main
   91 ms   1 x  build tab 6  |  Art.Sheet.(unpacked in _F7BF3E402E0CEC4E9E74DD2DED09FCBA)() -> Swift.O < closure #1 () -> Swift.Optional<__C.CGImageRef> in Art.Sheet.open() -> < function signature spe
   87 ms   1 x  build tab 5  |  Art.Sheet.(unpacked in _F7BF3E402E0CEC4E9E74DD2DED09FCBA)() -> Swift.O < closure #1 () -> Swift.Optional<__C.CGImageRef> in Art.Sheet.open() -> < function signature spe
   81 ms   1 x  build tab 4  |  main
   80 ms   1 x  build tab 2  |  main
   79 ms   1 x  again: page trade  |  main
   71 ms   1 x  panel life  |  main
   69 ms   1 x  panel smithy  |  main
   68 ms   1 x  again: panel smithy  |  main
   68 ms   1 x  again: a building in the hand  |  Art.Sheet.(unpacked in _F7BF3E402E0CEC4E9E74DD2DED09FCBA)() -> Swift.O < closure #1 () -> Swift.Optional<__C.CGImageRef> in Art.Sheet.open() -> < func
   67 ms   1 x  build tab 3  |  main
   66 ms   1 x  page settings  |  main
   65 ms   1 x  again: build tab 0  |  main
   56 ms   1 x  again: build tab 4  |  main
   56 ms   1 x  again: panel life  |  main
   53 ms   1 x  again: build tab 3  |  main
   48 ms   1 x  again: page settings  |  main
   46 ms   1 x  page festivals  |  main
   46 ms   1 x  again: page country  |  main
   45 ms   2 x  a city opened  |  main
   44 ms   1 x  again: build tab 2  |  main
   42 ms   1 x  again: page festivals  |  main
   41 ms   1 x  again: build tab 1  |  main
   34 ms   1 x  again: the replay is closed  |  
   34 ms   1 x  build tab 7  |  main
stalls: 61 blocks over 30 ms, 48 over 50 ms, worst 3921 ms, most memory 1525 MB, sound 0
```

## After, 1.1.0

All fixes together.

```
  260 ms   2 x  the raid ends  |  main
  211 ms   2 x  panel build  |  main
  209 ms   1 x  again: the defence ends  |  main
  208 ms   1 x  again: page learn  |  main
  204 ms   1 x  again: panel army  |  main
  203 ms   1 x  the defence ends  |  main
  198 ms   1 x  page learn  |  main
  190 ms   2 x  a raid is scouted  |  main
  179 ms   2 x  a city opened  |  main
  176 ms   1 x  page raids  |  main
  176 ms   1 x  panel army  |  main
  163 ms   1 x  again: a replay  |  
  160 ms   1 x  again: the raid ends  |  main
  153 ms   1 x  a replay  |  main
  152 ms   1 x  build tab 4  |  main
  147 ms   1 x  again: the replay is closed  |  main
  146 ms   1 x  again: a defence  |  main
  142 ms   1 x  again: page raids  |  main
  140 ms   1 x  again: panel smithy  |  main
  139 ms   1 x  the replay is closed  |  main
  134 ms   2 x  page battles  |  main
  133 ms   1 x  build tab 3  |  main
  131 ms   1 x  again: page trade  |  main
  130 ms   1 x  page trade  |  main
  123 ms   2 x  again: page battles  |  main
  121 ms   1 x  build tab 1  |  main
  110 ms   1 x  build tab 2  |  main
  110 ms   1 x  again: build tab 0  |  main
  107 ms   1 x  panel life  |  main
  105 ms   1 x  panel smithy  |  main
  102 ms   1 x  again: panel life  |  main
  101 ms   1 x  again: build tab 4  |  main
  101 ms   1 x  page settings  |  main
   94 ms   1 x  again: a raid is scouted  |  main
   90 ms   1 x  again: build tab 3  |  main
   89 ms   1 x  the raid is fought  |  main
   88 ms   3 x  back to the village  |  main
   84 ms   1 x  again: page festivals  |  main
   80 ms   1 x  again: page settings  |  main
   72 ms   1 x  again: page country  |  main
   70 ms   1 x  again: build tab 2  |  main
   65 ms   1 x  again: build tab 1  |  main
   64 ms   1 x  page country  |  main
   59 ms   1 x  build tab 6  |  main
   57 ms   1 x  again: build tab 5  |  main
   56 ms   4 x  again: back to the village  |  main
   43 ms   1 x  build tab 5  |  main
   43 ms   1 x  again: build tab 6  |  main
   43 ms   2 x  again: panel closed  |  main
   42 ms   1 x  zoom  |  main
   41 ms   1 x  again: panel build  |  main
   39 ms   2 x  panel closed  |  main
   37 ms   1 x  again: build tab 7  |  main
   36 ms   1 x  again: the raid is fought  |  main
   35 ms   1 x  build tab 7  |  main
   34 ms   1 x  picked  |  main
   32 ms   1 x  day  |  
   31 ms   1 x  build tab 0  |  
   31 ms   1 x  again: a building in the hand  |  
stalls: 72 blocks over 30 ms, 52 over 50 ms, worst 260 ms, most memory 1539 MB
```

## The largest village, raiders at home

`NOVRIN_SCENE=largest` (land of twelve strips) and `largest4`, `NOVRIN_MEASURE=10`, longest gap between frames in three runs, load of the computer 24 to 53.

| | land 12 before | land 12 after | land 4 after |
|---|---|---|---|
| opened | 175, 209, 187 ms | 116, 103, 107 ms | 49, 51, 50 ms |
| battle entered | 687, 934, 939 ms | 91, 89, 96 ms | 45, 43, 46 ms |
| battle closed | 745, 1052, 844 ms | 115, 70, 56 ms | 38, 35, 39 ms |

- Closing worked the rest of the battle out, and then the whole battle from its start once more (`Realm.settleAttack`). The end is known from the beginning and is kept now.
- Entering worked the whole battle out twice on the main thread (`beginAttack`, then `Fight.init`). It is done once, beside the main thread, while the card asks.
- The measure itself did the work of most steps with every frame, not once: the numbers before for selling (one building a frame) and opening are too high. The numbers before are from that measure.
- Gaps of 9 and 34 seconds at closing were seen once each and did not come again in four runs before the change or three after it. No work of the game was found in them: the thread that looks at the main thread noted no place for the 9 seconds and no block for the 34. The cause is not known.
- What is left of opening is the village being built anew (`FieldScene.build`, 900 buildings in one frame).
