# Materials judge: 2026-12-09_m3_floors_r2

Blind judge, rubric `docs/concept/judge/MATERIAL.md` (floors and furniture, #825). Yardstick: RDR2 street noon,
street golden and saloon night; Hunt 1896 street noon and saloon night; KCD2 street noon (their wood only: RDR2's
saloon floor and stair rails, worn porch boards; Hunt's grey weathered planking). Crops are 960x540 renders upscaled
2x; upscale softness is not counted. Crop boxes are `x y w h` in the named crop's own pixels (near and night
1400x780, far 560x360). The saw-toothed sun-shadow fault was not seen on these swatches.

## FL1: fir and pine floor boards, oiled, worn where feet go

### FL1_few, set P
| check | | evidence |
|---|---|---|
| Real stuff | PASS | Reads as oiled softwood boards: flat-sawn cathedral figure, a dull warm brown. It reads a little redder and more even than oiled fir, but not as laminate. |
| Age reads | FAIL | FL1_few_P_near `300 470 300 260`: the worn path is a pale, frosted haze with a soft vertical edge that crosses five boards at the same x. It reads as a painted-on smear, not as wear that follows each board and the line people walk. There is no darker, dustier band by the wall (`100 325 1050 60`). |
| No tile tells | PASS | No repeat or seam. The figure differs from board to board. |
| Board to board | FAIL | FL1_few_P_near `0 330 1300 440`: every board has the same hue and value, so the boards read as one sheet ruled into strips. Real floor stock varies in tone and in how much it has darkened from board to board. |
| Edges and joints | PASS | Long joints and butt joints read as thin shadowed gaps, with no bright outlines. |
| Holds at distance | PASS | FL1_few_P_far: it holds as boards with no shimmer, though it reads as an even dark-brown striped band and the path almost disappears. |
**Grade: game.**

### FL1_few, set Q
| check | | evidence |
|---|---|---|
| Real stuff | FAIL | FL1_few_Q_near `200 440 700 200`: a saturated orange-red with a wet-looking sheen. It reads as a stained hardwood deck or laminate, not as oiled pine or fir in a working building. |
| Age reads | FAIL | The same pale smear path as P (`300 470 300 260`), and on the glossy orange it looks even more like a haze laid on top. No dust by the wall. |
| No tile tells | PASS | No repeat. |
| Board to board | FAIL | `0 330 1300 440`: the boards are uniform in tone. |
| Edges and joints | PASS | Shadowed gaps. |
| Holds at distance | PASS | FL1_few_Q_far: it holds, a little redder than P. |
**Grade: game** (worse than P).

### FL1_old, set P
| check | | evidence |
|---|---|---|
| Real stuff | PASS | Greyer and duller than few, with more open gaps. It reads as old oiled softwood. |
| Age reads | FAIL | It is clearly older than few_P: greyer, with fine raised grain and wider gaps. But FL1_old_P_near `150 360 500 300`: the path is still a pale cloud whose edge ignores the boards, and the wall edge (`100 325 1050 60`) is no darker or dustier than the middle of the room. |
| No tile tells | PASS | No repeat. |
| Board to board | FAIL | `0 330 1300 440`: there is slightly more variation than in few, but it still reads as one tone. |
| Edges and joints | PASS | Wider, dark, shadowed gaps suit the age. |
| Holds at distance | PASS | FL1_old_P_far: it holds as boards, a uniform striped band. |
**Grade: game** (the best of the floor sets).

### FL1_old, set Q
| check | | evidence |
|---|---|---|
| Real stuff | FAIL | FL1_old_Q_near `600 330 700 270`: a glossy, saturated red-orange that reads as freshly varnished decking. |
| Age reads | FAIL | The old floor reads newer and shinier than FL1_few_P. The wear smear (`150 360 500 300`) and the gaps are the only signs of age, and there is no dust by the wall. |
| No tile tells | PASS | No repeat. |
| Board to board | FAIL | `0 330 1300 440`: the boards are uniform. |
| Edges and joints | PASS | Shadowed gaps. |
| Holds at distance | PASS | FL1_old_Q_far: it holds. |
**Grade: game** (on the edge of fake).

**FL1, P vs Q:** P is better at both ages: it keeps the dull, matte surface of oiled softwood, where Q's colour and gloss turn it into a deck. The difference is within one grade (both are game). The best age is old, set P.
**The one change that moves FL1 up most:** make the wear follow use and the boards. Make the path a duller, paler band whose edges break board by board along the walking line, with grime packed in the grain and the gaps. Add a darker, dustier band along the wall. Then vary tone from board to board.

## FN1: oak, straight-grained, varnished office furniture (a chest of drawers)

### FN1_few, set P
| check | | evidence |
|---|---|---|
| Real stuff | FAIL | FN1_few_P_near `150 130 900 170`: a flat orange-tan with faint low-contrast hairline grain. It reads as a flat-pack laminate chest. There is no oak ray fleck, no open pores and no depth under the varnish. |
| Age reads | FAIL | `360 190 480 70`: the pulls are clean, with no rubbing or grease. Nothing shows a few years of use. Next to old_P it only reads as "new". |
| No tile tells | PASS | No repeat or blocks at 1 m. |
| Board to board | FAIL | `150 130 900 600`: every drawer front has the same tone and figure, and there is no stile or rail stock that reads as separate pieces. |
| Edges and joints | FAIL | `190 290 800 30`, `230 455 720 30`, `270 595 630 25`: the drawer edges carry pale dotted lines drawn along them, not worn arrises. FN1_few_P_far `60 80 340 20` shows the same dashes under the top. |
| Holds at distance | FAIL | FN1_few_P_far: a flat orange box with a grey-lilac top, with no figure or finish. At night (saloon_night) the fronts go to a featureless dark slab under a flat orange top. |
**Grade: fake.**

### FN1_few, set Q
Almost the same as P. The grain is a hair more legible, but the fails are the same: Real stuff (`150 130 900 170`), Age reads (`360 190 480 70`), Board to board (`150 130 900 600`), Edges and joints (dotted edge lines `190 290 800 30`), Holds at distance (flat box, far). No tile tells passes.
**Grade: fake.** It ties with P, with no real difference.

### FN1_old, set P
| check | | evidence |
|---|---|---|
| Real stuff | PASS | Short ray flecks across the fronts read as oak, though they sit evenly, close to a sprinkled noise (FN1_old_P_near `200 300 700 160`). |
| Age reads | PASS | Darker halos round the pulls (`780 190 80 60`), a duller and slightly dusty top. It reads as older than few. |
| No tile tells | PASS | No repeat. The fleck is even but is not a visible tile. |
| Board to board | FAIL | `150 130 900 600`: the drawer fronts are identical in tone. |
| Edges and joints | FAIL | `190 290 800 30`, `230 455 720 30`: the same pale dotted lines along the drawer edges. |
| Holds at distance | FAIL | FN1_old_P_far: still a flat orange box. The fleck shows only faintly and the dashes under the top remain (`60 80 340 20`). |
**Grade: game.**

### FN1_old, set Q
| check | | evidence |
|---|---|---|
| Real stuff | FAIL | FN1_old_Q_near `150 140 880 160`: a smooth, flat surface with a few drawn-looking cathedral arcs. It reads as a printed wood laminate, not as straight-grained oak. |
| Age reads | PASS | Grease halos round the top pulls (`360 200 80 60`, `790 190 80 60`), a duller top. |
| No tile tells | PASS | No repeat. |
| Board to board | FAIL | `150 130 900 600`: the fronts are uniform. |
| Edges and joints | FAIL | `190 290 800 30`, `230 455 720 30`: dotted edge lines. |
| Holds at distance | FAIL | FN1_old_Q_far: a flat box. |
**Grade: fake** (on the edge of game).

**FN1, P vs Q:** at few they tie. At old, P is better by a full grade (game against fake), because its ray fleck at least says oak.
**The one change that moves FN1 up most:** give it real varnished oak. That means a deeper amber-brown with clear quarter-sawn ray fleck and dark open pores under a glossy coat whose sheen varies. It also means separate stock for each front, stile and top, so their tone and figure differ. Replace the dotted edge lines with rounded arrises rubbed through to paler wood. The best age is old, set P.

## Summary

| swatch | set P | set Q | better | margin |
|---|---|---|---|---|
| FL1_few | game | game | P | within a grade |
| FL1_old | game | game | P | within a grade |
| FN1_few | fake | fake | tie | none |
| FN1_old | game | fake | P | a full grade |
