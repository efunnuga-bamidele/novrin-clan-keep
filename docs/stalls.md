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

## After, nothing made on the main thread in village and battle

Measured on a busy computer (load 20 to 26), so the times are on the high side. The pages are another piece of work.

```
 3713 ms   1 x  again: page battles  |  Art.Sheet.(unpacked in _F7BF3E402E0CEC4E9E74DD2DED09FCBA)() -> Swift.O < closure #1 () -> Swift.Optional<__C.CGImageRef> in Art.Sheet.open() -> < function signa
 2610 ms   2 x  page battles  |  closure #2 (Pen) -> () in static Art.picture(_: Swift.String, land: La < function signature specialization <Arg[4] = Dead> of static Picture.dr < function signature sp
  595 ms   1 x  page learn  |  Art.Sheet.(unpacked in _F7BF3E402E0CEC4E9E74DD2DED09FCBA)() -> Swift.O < closure #1 () -> Swift.Optional<__C.CGImageRef> in Art.Sheet.open() -> < function signature spec
  389 ms   1 x  again: page learn  |  main
  289 ms   1 x  page raids  |  Art.Sheet.(unpacked in _F7BF3E402E0CEC4E9E74DD2DED09FCBA)() -> Swift.O < closure #1 () -> Swift.Optional<__C.CGImageRef> in Art.Sheet.open() -> < function signature spec
  208 ms   1 x  the raid ends  |  main
  178 ms   2 x  panel build  |  main
  161 ms   1 x  a defence  |  main
  152 ms   1 x  the defence ends  |  main
  152 ms   1 x  again: the raid ends  |  main
  128 ms   1 x  again: the defence ends  |  main
  122 ms   1 x  again: a defence  |  main
  120 ms   1 x  start  |  main
  114 ms   2 x  a raid is scouted  |  main
  111 ms   1 x  panel army  |  main
  111 ms   1 x  a replay  |  main
  110 ms   1 x  again: panel army  |  main
  103 ms   1 x  again: a raid is scouted  |  main
   98 ms   1 x  again: a replay  |  FieldScene.(plant in _A4484433B806E7667347FF0ECDD2FC43)() -> () < FieldScene.show(_: FieldLook, sharpness: Swift.Double) -> () < FieldView.(settle in _A4484433B806E
   95 ms   1 x  again: page raids  |  main
   94 ms   1 x  again: the replay is closed  |  main
   93 ms   2 x  again: back to the village  |  main
   90 ms   1 x  the replay is closed  |  main
   84 ms   1 x  page trade  |  main
   81 ms   1 x  again: page trade  |  main
   78 ms   1 x  build tab 4  |  main
   77 ms   1 x  build tab 5  |  main
   76 ms   1 x  again: build tab 3  |  main
   71 ms   1 x  build tab 6  |  main
   69 ms   1 x  panel smithy  |  main
   68 ms   1 x  again: a building in the hand  |  Art.Sheet.(unpacked in _F7BF3E402E0CEC4E9E74DD2DED09FCBA)() -> Swift.O < closure #1 () -> Swift.Optional<__C.CGImageRef> in Art.Sheet.open() -> < func
   68 ms   1 x  build tab 2  |
   67 ms   1 x  panel life  |  main
   65 ms   1 x  build tab 3  |  main
   63 ms   1 x  again: panel smithy  |  main
   61 ms   1 x  again: build tab 0  |  main
   59 ms   1 x  page settings  |  main
   57 ms   1 x  again: panel closed  |  main
   56 ms   1 x  again: panel life  |  main
   54 ms   1 x  again: build tab 4  |  main
   54 ms   1 x  page festivals  |  main
   53 ms   2 x  again: build tab 2  |  main
   51 ms   1 x  page country  |  main
   50 ms   1 x  again: page settings  |  main
   50 ms   1 x  again: build tab 5  |  main
   49 ms   2 x  the raid is fought  |  main
   48 ms   1 x  again: build tab 1  |  main
   48 ms   1 x  again: page country  |  main
   43 ms   1 x  build tab 1  |  main
   43 ms   1 x  again: page festivals  |  main
   40 ms   1 x  a city opened  |  main
   39 ms   2 x  again: the raid is fought  |  main
   34 ms   1 x  again: evening  |  main
   30 ms   1 x  again: day  |
stalls: 61 blocks over 30 ms, 45 over 50 ms, worst 3713 ms, most memory 1278 MB
```
