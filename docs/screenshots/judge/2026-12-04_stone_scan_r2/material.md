# Materials judge: stone and lime, round 2026-12-04_stone_scan_r2

This was a blind judgment by the rubric in `docs/concept/judge/MATERIAL.md`, "Stone and lime" section.
The yardstick was the stone, plaster and lime in the RDR2, Hunt: Showdown 1896 and KCD2 reference shots (KCD2's tower is the
closest: dressed, knocked arrises, plaster that is soft, uneven and dirtied where weather and hands reach it).
Crop boxes are `x y w h` in the named crop's own pixels.
I saw no saw-toothed sun-shadow edge in these crops, so it played no part in any grade.

---

## S1: coursed rubble in lime (new / few / old)

The rubble field is the strongest thing in the round. At 1 m it reads as real local stone, hammer-broken, of
uneven size and tone, with crisp natural fracture faces. It is a scan-grade surface and holds up next to the yardstick.
Two things let it down. The three ages are one wall with a colour grade. The quoins at the corner are a different,
far weaker material.

| check | new | few | old |
|---|---|---|---|
| 1 Real stuff | PASS | PASS | PASS |
| 2 Age reads | FAIL | FAIL | FAIL |
| 3 No tile tells | PASS | PASS | PASS |
| 4 Stone to stone | PASS | PASS | PASS |
| 5 Edges and joints | FAIL | FAIL | FAIL |
| 6 Holds at distance | PASS | PASS | PASS |

- **1 Real stuff:** PASS, with one note. The stones are right, but the lime is barely there: the stones nearly touch, with dark
  open gaps between them. The rubric asks for "thick lime joints", and this reads closer to dry-laid. For example, near `560 330 160 130` shows
  almost no mortar face.
- **2 Age reads:** FAIL. New, few and old are the same picture darkened step by step: mean luminance falls by about 10 per step,
  and nothing else changes. New has no pale, fresh pointing (near `540 40 60 300`: the joints are already dark and eroded).
  Old has no rising damp or dirt at the foot, no streaks under the coping and no darker crust in the joints (old near
  `0 560 1400 220` is the same as new's). A player could not tell new from old without the two side by side.
- **3 No tile tells:** PASS. I found no repeated stone and no level-ruled rows in the rubble.
- **4 Stone to stone:** PASS. Size, shape, bedding and tone vary the way real stones do, and the wall does not read as noise.
- **5 Edges and joints:** FAIL at 5 m, because of the quoins. They are perfect flat rectangles with thin pale ruled joints and
  dead-sharp arrises, and they have no relief against the rubble beside them: far `0 0 125 330`, in all three ages. The quoins'
  faces share one crackle pattern, so they read as a stamped decal. In the rubble itself the joints read as recessed shadow at 1 m,
  which passes.
- **6 Holds at distance:** PASS. At 5 m the rubble keeps its relief and reads as a stone wall, with no shimmer.
- **Grade:** new **game**, few **game**, old **game**. The rubble alone would be near the yardstick. The flat stamped quoins and
  the missing aging are clear tells. The best age is **new**, because only new is honest about what it shows.
- **The one change:** make the ages real. Fresh, pale lime pointing standing proud of the joints when new. Joints eroded back and
  greyed, with dirt and damp rising at the foot and streaks under the coping when old. Close second: give the quoins real
  depth and knocked arrises.

---

## PL1: lime plaster on stone, whitewashed (new / few / old)

New reads as a soft, troweled lime coat, which is good. The aging is laid on through a low-resolution mask that shows
as stair-stepped squares at 1 m, and the grime is soft airbrushed clouds, not wear that follows use.

| check | new | few | old |
|---|---|---|---|
| 1 Real stuff | PASS | PASS | FAIL |
| 2 Age reads | FAIL | FAIL | FAIL |
| 3 No tile tells | FAIL | FAIL | FAIL |
| 4 Stone to stone (variation over the wall) | PASS | FAIL | FAIL |
| 5 Edges and joints (edges of the flaking) | PASS | FAIL | FAIL |
| 6 Holds at distance | PASS | PASS | FAIL |

- **1 Real stuff:** PASS for new and few. New shows trowel ridges and a soft, chalky lime surface, not paint on drywall.
  Old FAILS: horizontal grey cloud smudges float over the whole wall and read as a dirt overlay, not grime in the wash
  (old near `0 150 1400 330`; night `350 250 600 250`).
- **2 Age reads:** FAIL for all three. The ages do differ: few flakes, and old flakes more and is grimy. But the wear does not follow use.
  The grime is not a band where men lean, and there are no scuffs low down. The flaking runs in vertical columns from top to bottom
  of the wall (old near `680 0 200 560`), where real wash fails first at the foot and where it is handled.
- **3 No tile tells:** FAIL for all three. The flake and patina masks are magnified until their texels show as stair-stepped squares.
  New near `0 150 450 300`; few near `1130 0 270 300` and `700 180 150 360`; old near `680 0 200 560`, which is just as plain in
  old night `700 0 180 560`. Old far also has a hard straight triangular edge cut through the flaking at `60 240 60 90`,
  and a horizontal step along the wall at far `0 150 560 15`, which also shows in few far.
- **4 Variation:** new PASS. In few and old the far view shows the flaking as near-vertical stripes at regular spacing
  (old far `55 120 60 220`, `315 40 50 320`, `450 140 60 200`), which reads as a pattern.
- **5 Edges:** new PASS. In few and old the edges of the flakes are pixel staircases with no lifted lip, not the broken edge of a coat
  (few near `740 180 100 240`).
- **6 Distance:** new and few PASS: at 5 m they read as a plastered wall. Old FAILS: at 5 m it reads as a smeared, stained card with a geometric seam
  (far `60 240 60 90`).
- **Grade:** new **game** (one tell, the square mask), few **game**, old **fake** (tells everywhere: the squares, the cloud
  smudges, the triangle seam). The best age is **new**.
- **The one change:** drive the flaking and grime from a mask fine enough to have no visible texels at 1 m (or from
  geometry or a procedural mask), and place it by use: a grimy band at shoulder height, failure at the foot and the arrises,
  scuffs low. Not clouds and columns.

---

## PL2: bare rubble whitewashed (new / few / old)

This reads as a whitewashed rubble wall, and its relief is strong under both the noon light and the lamp. Against
that: new and few are the same image, old's dirt is stamped blotches, and a long straight shading crease cuts through the
stones in every age.

| check | new | few | old |
|---|---|---|---|
| 1 Real stuff | PASS | PASS | FAIL |
| 2 Age reads | FAIL | FAIL | FAIL |
| 3 No tile tells | FAIL | FAIL | FAIL |
| 4 Stone to stone | PASS | PASS | PASS |
| 5 Edges and joints | FAIL | FAIL | FAIL |
| 6 Holds at distance | PASS | PASS | PASS |

- **1 Real stuff:** PASS for new and few, with one note. The joints are open black cracks with no lime in them and no wash carried into them,
  so it leans towards white-painted crazy paving rather than rubble laid in lime (near `540 230 60 230`).
  Old FAILS: soft brown blotches sit in the middle of stone faces like a dirt decal, not wash worn thin at the arrises
  (old near `1050 440 200 160`, `400 520 200 120`; far `180 0 80 60`, `470 10 70 60`).
- **2 Age reads:** FAIL. New and few cannot be told apart: the crops are identical apart from a slight overall darkening. Old adds
  only the blotches: the wash does not thin, flake or show a grimy band, and there are no scuffs low.
- **3 No tile tells:** FAIL, the same in every age. A long, dead-straight diagonal shading break cuts across several stones:
  night `90 0 240 540` and `1240 250 120 190`; it also shows at noon, near `255 0 70 150`. It reads as a
  polygon or UV seam, not as a joint.
- **4 Stone to stone:** PASS. Stone sizes and shapes vary naturally.
- **5 Edges and joints:** FAIL at 5 m. The narrow joints come out as thin blue-black strokes that read as drawn lines
  (new far `150 90 30 80`, `455 160 20 50`; the same in old far). At 1 m they read as shadowed recesses, which passes.
- **6 Holds at distance:** PASS. At 5 m it still reads as a stone wall.
- **Grade:** new **game**, few **game**, old **game**. The best age is **new** (equal with few).
- **The one change:** fill the joints with lime and carry the wash into them, so that the joints read as soft recessed mortar
  and not black cracks. That also cures the drawn lines at 5 m. Then fix the diagonal seam, and age the wash by thinning it
  to stone at the arrises and dirtying it low, not with blotches.

---

## Summary

| swatch | age | 1 Real | 2 Age | 3 Tile | 4 Variation | 5 Edges/joints | 6 Distance | grade |
|---|---|---|---|---|---|---|---|---|
| S1 | new | PASS | FAIL | PASS | PASS | FAIL | PASS | game |
| S1 | few | PASS | FAIL | PASS | PASS | FAIL | PASS | game |
| S1 | old | PASS | FAIL | PASS | PASS | FAIL | PASS | game |
| PL1 | new | PASS | FAIL | FAIL | PASS | PASS | PASS | game |
| PL1 | few | PASS | FAIL | FAIL | FAIL | FAIL | PASS | game |
| PL1 | old | FAIL | FAIL | FAIL | FAIL | FAIL | FAIL | fake |
| PL2 | new | PASS | FAIL | FAIL | PASS | FAIL | PASS | game |
| PL2 | few | PASS | FAIL | FAIL | PASS | FAIL | PASS | game |
| PL2 | old | FAIL | FAIL | FAIL | PASS | FAIL | PASS | game |
