# Materials judge: 2026-12-09_m3_floors_r1 (floors FL1, furniture FN1)

Blind judgment against the yardstick (RDR2 street/saloon wood, Hunt 1896, KCD2). Crops judged as
rendered at 960x540 and upscaled 2x; softness from the upscale is not counted. Crop boxes are
`x y w h` in the named crop's own pixels. The sun's saw-toothed shadow edge was not a factor here.

## FL1_few (fir and pine floor, oiled, worn where feet go; a few years)

### Set P
1. Real stuff: **FAIL**. The grain pattern is fir-like, but the colour is one saturated orange-red
   stain, the colour of an ipe or teak deck. It doesn't read as oiled fir or pine in a working
   building. Box: `FL1_few_P_near 600 560 700 200`.
2. Age reads: **PASS**. A matte, paler, duller band runs from the doorway diagonally down-left,
   where feet would go. It reads as wear. (Nothing is darker or dustier by the wall, though.)
3. No tile tells: **PASS**. No repeats or seams at 1 m.
4. Board to board: **FAIL**. Every board has the same hue and value, and only the grain differs.
   A real floor has boards that are redder, yellower or greyer. Box: `FL1_few_P_near 0 330 1250 420`.
5. Edges and joints: **PASS**. Board gaps and butt joints read as dark, shadowed gaps.
6. Holds at distance: **FAIL**. At 5 m it turns into a dark brown slab of horizontal stripes,
   and the path almost disappears. Box: `FL1_few_P_far 0 100 560 260`.

Grade: **game**.

### Set Q
1. Real stuff: **FAIL**. The same orange deck-stain colour as P, and glossier.
   Box: `FL1_few_Q_near 600 560 700 200`.
2. Age reads: **FAIL**. The path is a whitish glossy haze, more like a wet wipe or a lacquer bloom
   than feet wearing the oil off. Box: `FL1_few_Q_near 0 440 700 300`.
3. No tile tells: **PASS**.
4. Board to board: **FAIL**. Same as P. Box: `FL1_few_Q_near 0 330 1250 420`.
5. Edges and joints: **PASS**.
6. Holds at distance: **FAIL**. The same striped dark slab as P. Box: `FL1_few_Q_far 0 100 560 260`.

Grade: **game**.

**Better: P**, but only within a grade. P's matte path reads as wear; Q's reads as a sheen.

## FL1_old (the same floor, old)

### Set P
1. Real stuff: **FAIL**. Darker red-brown, but still a uniform stained deck, and glossy.
   Box: `FL1_old_P_near 600 560 700 200`.
2. Age reads: **FAIL**. Old is the few-years floor made darker and shinier. The path is a glossy
   sheen instead of dull wear, and there is no dirt by the wall and no checking.
   Box: `FL1_old_P_near 150 420 600 230`.
3. No tile tells: **PASS**.
4. Board to board: **FAIL**. All boards share one tone. Box: `FL1_old_P_near 0 330 1300 420`.
5. Edges and joints: **PASS**. The gaps are wider than in few, which is right for age, and they read as shadow.
6. Holds at distance: **FAIL**. A striped dark slab with no path. Box: `FL1_old_P_far 0 100 560 260`.

Grade: **game**.

### Set Q
1. Real stuff: **FAIL**. Less orange and greyer, closer to old fir, but still one stain over the
   whole floor. Box: `FL1_old_Q_near 600 560 700 200`.
2. Age reads: **PASS**. The finish is duller and greyed, the path is matte and worn, and the open
   grain is raised. It reads clearly older than few, but nothing is darker by the wall.
3. No tile tells: **PASS**.
4. Board to board: **FAIL**. Still one tone throughout. Box: `FL1_old_Q_near 0 330 1300 420`.
5. Edges and joints: **PASS**.
6. Holds at distance: **FAIL**. The same as P. Box: `FL1_old_Q_far 0 100 560 260`.

Grade: **game** (the upper end).

**Better: Q**, within a grade. Q's old floor reads as an old floor; P's reads as a re-varnished one.

**FL1, the one change that would move it up most:** give each board its own tone (yellower,
redder, greyer fir and pine), and pull the base colour away from the orange deck stain toward
honey or grey-brown oiled softwood. That would fix checks 1 and 4 together, and the variation
would also give the 5 m view something to hold. Then darken and dust a band along the wall.
**Best age:** old Q.

## FN1_few (oak, straight-grained, varnished: a chest of drawers; a few years)

### Set P
1. Real stuff: **FAIL**. It reads as flat-pack laminate. The grain is a fine, faint printed figure,
   with no oak ray fleck or open pores, and the colour is a flat orange. The top has almost no
   figure. Box: `FN1_few_P_near 90 0 1020 130`.
2. Age reads: **PASS**. A clean, sound finish with no wear is believable for a few years indoors.
3. No tile tells: **PASS**.
4. Board to board: **FAIL**. The top, carcase and every drawer front are the same tone and figure,
   with no difference between pieces. Box: `FN1_few_P_near 150 130 880 600`.
5. Edges and joints: **FAIL**. A bright, broken dashed line is drawn along the lower edge of each
   drawer opening, where there should be a shadowed gap. Box: `FN1_few_P_near 190 290 800 30`.
6. Holds at distance: **FAIL**. At 5 m it is a flat orange box, and the top reads as a grey-blue
   slab like stone or plastic. Box: `FN1_few_P_far 60 60 345 30`.

Grade: **fake**.

### Set Q
1. Real stuff: **FAIL**. As P, though the grain has a little more contrast.
   Box: `FN1_few_Q_near 90 0 1020 130`.
2. Age reads: **PASS**.
3. No tile tells: **PASS**.
4. Board to board: **FAIL**. Box: `FN1_few_Q_near 150 130 880 600`.
5. Edges and joints: **FAIL**. The same bright dashes. Box: `FN1_few_Q_near 190 290 800 30`.
6. Holds at distance: **FAIL**. Box: `FN1_few_Q_far 60 60 345 30`.

Grade: **fake**.

**Better: Q**, only within a grade (slightly more visible figure).

## FN1_old (the same chest, old)

### Set P
1. Real stuff: **FAIL**. Redder and the grain is nearly gone, so it reads as painted MDF.
   Box: `FN1_old_P_near 150 300 830 170`.
2. Age reads: **FAIL**. The grease round the pulls is a soft, round, blurred halo of the same
   size at every knob, more like an airbrushed dot than grime. No edges or arrises are rubbed
   through, and the top's dust is barely visible. Box: `FN1_old_P_near 360 200 70 60`.
3. No tile tells: **FAIL**. The halo is identical at all eight pulls, a stamped pattern.
   Box: `FN1_old_P_near 360 190 480 520`.
4. Board to board: **FAIL**. Box: `FN1_old_P_near 150 130 880 600`.
5. Edges and joints: **FAIL**. The bright dashed lines along the drawer edges again.
   Box: `FN1_old_P_near 190 290 800 30`.
6. Holds at distance: **FAIL**. A flat box with a grey top. Box: `FN1_old_P_far 60 60 345 30`.

Grade: **fake**.

### Set Q
1. Real stuff: **FAIL**. Box: `FN1_old_Q_near 150 300 830 170`.
2. Age reads: **FAIL**. As P: identical halos, no rubbed edges. The top is slightly mottled.
   Box: `FN1_old_Q_near 360 200 70 60`.
3. No tile tells: **FAIL**. Box: `FN1_old_Q_near 360 190 480 520`.
4. Board to board: **FAIL**. Box: `FN1_old_Q_near 150 130 880 600`.
5. Edges and joints: **FAIL**. Box: `FN1_old_Q_near 190 290 800 30`.
6. Holds at distance: **FAIL**. Box: `FN1_old_Q_far 60 60 345 30`.

Grade: **fake**.

**Better: neither**. Q is marginally better on the top's dust, within a grade.

**FN1, the one change that would move it up most:** a real quartersawn or straight-grained oak
figure with ray fleck and dark open pores, under an amber varnish whose tone varies from piece to
piece (top, sides, each drawer front). That needs to come first, ahead of any wear: right now the
piece reads as laminate before anything else. Next, replace the bright dashed edge lines with
shadowed reveals, and rub the arrises through instead of stamping halos at the pulls.
**Best age:** few Q.

At night, by lamplight, both swatches lose most of their figure. The floor's grain still reads;
the chest's front goes almost black, and its top is a flat orange plane.

## Summary

| swatch | set | real | age | tiles | board | edges | distance | grade |
|---|---|---|---|---|---|---|---|---|
| FL1_few | P | FAIL | PASS | PASS | FAIL | PASS | FAIL | game |
| FL1_few | Q | FAIL | FAIL | PASS | FAIL | PASS | FAIL | game |
| FL1_old | P | FAIL | FAIL | PASS | FAIL | PASS | FAIL | game |
| FL1_old | Q | FAIL | PASS | PASS | FAIL | PASS | FAIL | game |
| FN1_few | P | FAIL | PASS | PASS | FAIL | FAIL | FAIL | fake |
| FN1_few | Q | FAIL | PASS | PASS | FAIL | FAIL | FAIL | fake |
| FN1_old | P | FAIL | FAIL | FAIL | FAIL | FAIL | FAIL | fake |
| FN1_old | Q | FAIL | FAIL | FAIL | FAIL | FAIL | FAIL | fake |

Better set: FL1_few **P** (within a grade); FL1_old **Q** (within a grade); FN1_few **Q**
(within a grade); FN1_old **neither** (Q marginally).
