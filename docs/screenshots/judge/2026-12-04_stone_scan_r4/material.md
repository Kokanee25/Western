# Materials judge: 2026-12-04_stone_scan_r4 (PL1, PL2)

A blind judge, using MATERIAL.md's "Stone and lime" section. The yardstick is the stone and plaster in the
KCD2 street (the gate tower's lime render and its dressed stone), and the walls in the RDR2 and Hunt shots.
Crop boxes are `x y w h` in the named crop's own pixels.

The light's known fault: stepped, saw-toothed edges show along the left edge of every `_far` crop
(e.g. `PL2_old_far 0 80 20 260`), and a black wedge sits at the bottom right of the near and night crops.
I did not count either against any material.

## PL1: lime plaster on stone, whitewashed (an office's inside walls)

### new
1. Real stuff: **PASS.** It reads as trowelled lime: soft lifts and ridges and a matte, chalky surface. It
   does not read as paint on drywall.
2. Age reads: **PASS.** The coat is clean and whole, which is right for new.
3. No tile tells: **PASS (marginal).** On the left side, faint stair-stepped texel dashes show in the
   relief: `PL1_new_near 200 170 260 300`, and the same at night in `PL1_new_saloon_night 200 170 260 300`.
   You only see them if you look for them.
4. Patch to patch: **PASS.** The trowel marks vary across the wall and nothing repeats.
5. Edges: **PASS.** It has no joints. The edges of the ridges read as relief, not as drawn lines.
6. Holds at distance: **PASS.** At 5 m it reads as a soft limewashed wall. There is a faint step in tone at
   `PL1_new_far 0 300 60 40`.

**Grade: near the yardstick.** It is a little too even in tone: real limewash mottles faintly even when new.

### few
1. Real stuff: **PASS.** Where the wash has broken up on the left, the flakes read as a film with lifted
   edges over plaster.
2. Age reads: **PASS.** It is clearly different from new: the wash is flaking and patchy.
3. No tile tells: **FAIL.** The right half shows the mask's texels as a blocky "camouflage" pattern,
   stair-stepped squares that no flaking wash makes: `PL1_few_near 880 60 520 440` (worst at
   `PL1_few_near 900 80 350 350`), and the same at `PL1_few_saloon_night 880 60 520 440`. At 5 m a straight
   horizontal seam crosses the wall, with a rectangular patch edge under it: `PL1_few_far 0 100 330 60`.
4. Patch to patch: **PASS.** The losses vary in size, and the left half looks natural.
5. Edges: **FAIL.** On the right, the edges of the losses are steps of texels with no thickness or lift, so
   they read as a pattern stamped on the wall, not as a film's edge: `PL1_few_near 1000 250 300 200`.
6. Holds at distance: **PASS.** At 5 m the flaking reads as worn wash, apart from the seam noted in check 3.

**Grade: game.** It has one big clear tell, the blocky mask over half the wall.

### old
1. Real stuff: **PASS (weak).** The edges still read as plaster, but the middle reads as a pixelated decal.
2. Age reads: **FAIL.** It is only "few" with more loss, spread evenly over the wall. There is no grimy band
   where men lean, no scuffing low, and the wash has not thinned towards the foot. Compare
   `PL1_old_near 0 500 1400 280` with the same region of `PL1_few_near`: the lower band is no dirtier.
3. No tile tells: **FAIL.** Blocky texel camouflage dominates the centre and upper left:
   `PL1_old_near 480 260 420 340` and `PL1_old_near 150 50 450 250`, and the same at
   `PL1_old_saloon_night 480 260 420 340`. At 5 m there is a rectangular patch with straight edges:
   `PL1_old_far 0 100 170 240`, with a seam at `PL1_old_far 0 105 330 15`.
4. Patch to patch: **FAIL.** The losses are spread evenly, like noise, and do not follow how a wall is used
   or where damp sits: `PL1_old_near 0 0 1400 780`.
5. Edges: **FAIL.** The loss edges are texel steps, not lifted flakes: `PL1_old_near 520 280 300 250`.
6. Holds at distance: **FAIL.** At 5 m it reads as rectangular tonal patches:
   `PL1_old_far 0 100 170 240`.

**Grade: fake.** The tells are everywhere in the middle of the wall.

**PL1, the one change:** draw the wash-loss mask at the resolution of the relief, or derive it from the
relief's own height, so that a peel's edge is a smooth, slightly lifted film edge and not a staircase of
texels. That one change fixes few and old near, at night and the far patches. Next, give "old" a grimy band
at shoulder height and scuffs low, instead of more loss everywhere. **Best age: new.**

## PL2: bare rubble whitewashed (a cell wing's and a cellar's inside walls)

### new
1. Real stuff: **PASS.** The hammered faces of the rubble read convincingly under a matte wash. The joints
   are thin, though, so in places it reads as a fractured rock face rather than stones laid in lime.
2. Age reads: **PASS.** The wash is fresh and even.
3. No tile tells: **FAIL.** Two long, perfectly straight diagonal seams cut across several stones; no wall
   would have them. They are most visible by lamplight: `PL2_new_saloon_night 80 20 250 530` and
   `PL2_new_saloon_night 1230 280 170 170`, and at noon at `PL2_new_near 260 20 80 110` and
   `PL2_new_near 1240 280 160 160`.
4. Stone to stone: **PASS.** Sizes and shapes vary, and they sit differently.
5. Edges and joints: **FAIL.** Many joints are hairline dark cracks with no body of mortar, so they read as
   lines drawn between stones: `PL2_new_near 560 440 260 40` and `PL2_new_near 590 320 160 40`. The deeper
   joints (`PL2_new_near 300 220 260 60`) do read as shadowed gaps.
6. Holds at distance: **PASS.** At 5 m it reads as a whitewashed rubble wall.

**Grade: game.**

### few
1. Real stuff: **PASS.** Same as new.
2. Age reads: **FAIL.** It cannot be told from new. The only change is a faint tan cast on a few stones
   (`PL2_few_near 820 200 200 160`): no thinning of the wash on the high spots, no dirt in the joints, no
   grime low.
3. No tile tells: **FAIL.** The same straight seams as new: `PL2_few_saloon_night 80 20 250 530` and
   `PL2_few_saloon_night 1230 280 170 170`.
4. Stone to stone: **PASS.**
5. Edges and joints: **FAIL.** The same hairline joints: `PL2_few_near 560 440 260 40`.
6. Holds at distance: **PASS.**

**Grade: game.**

### old
1. Real stuff: **PASS.** The exposed stone reads as real tan stone under the wash.
2. Age reads: **PASS (marginal).** It is clearly different, with a large patch of wash lost. Still, the
   whole age is that one blob, placed mid-wall: there is no grime band and no low scuffs, and the rest of
   the wall is as fresh as new.
3. No tile tells: **FAIL.**
   - The same straight seams: `PL2_old_saloon_night 80 20 250 530`.
   - The loss patch has straight, triangular edges that ignore the stones: `PL2_old_near 540 240 160 70`
     and `PL2_old_near 200 300 60 180`.
   - Dithered checker dots sit along its edge: `PL2_old_near 490 560 110 60` and `PL2_old_near 0 560 70 60`.
4. Stone to stone: **PASS.**
5. Edges and joints: **FAIL.** The wash's edge is faceted and dithered, not a flaked film:
   `PL2_old_near 540 240 160 70`. The hairline joints remain: `PL2_old_near 560 640 200 30`.
6. Holds at distance: **PASS.** At 5 m the patch reads as a damp-stained, flaked area of a rubble wall
   (`PL2_old_far 200 250 240 110`).

**Grade: game.**

**PL2, the one change:** remove the two long straight seams in the relief, the diagonal lines that cross
stones top to bottom. They show at every age and under both lights, and they are the first thing the eye
finds by lamplight. After that, make the ages real: grime in the joints and low on the wall for "few", and a
wash loss for "old" that follows the stones' edges and has no dithered or triangular boundary.
**Best age: new (few is identical).**

## Summary

| Swatch / age | 1 Real | 2 Age | 3 No tile tells | 4 Stone-to-stone | 5 Edges | 6 Distance | Grade |
|---|---|---|---|---|---|---|---|
| PL1 new | PASS | PASS | PASS (faint texel dashes) | PASS | PASS | PASS | near the yardstick |
| PL1 few | PASS | PASS | **FAIL** (blocky mask; far seam) | PASS | FAIL | PASS | game |
| PL1 old | PASS (weak) | FAIL | **FAIL** (blocky mask; far rectangles) | FAIL | FAIL | FAIL | fake |
| PL2 new | PASS | PASS | **FAIL** (straight diagonal seams) | PASS | FAIL | PASS | game |
| PL2 few | PASS | FAIL | **FAIL** (straight diagonal seams) | PASS | FAIL | PASS | game |
| PL2 old | PASS | PASS (marginal) | **FAIL** (seams; faceted, dithered loss edge) | PASS | FAIL | PASS | game |
