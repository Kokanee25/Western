# Materials judge: 2026-12-04_stone_scan_r5 (lime: PL1, PL2)

Blind judge, by `docs/concept/judge/MATERIAL.md` ("Stone and lime"). Yardstick: KCD2 street noon
(the church tower's whitewash, the gate's render and dressed stone), RDR2 street noon, golden and
saloon night, Hunt 1896 street noon and saloon night. Crops: near (1 m, noon), far (5 m, golden),
saloon_night (1 m, lamplight). Boxes are `x y w h` in that crop's own pixels.

Not counted: the floor, the room, the black wedge at the bottom right. The stepped, saw-toothed
strip along the left edge of every far crop (x 0-12) is the known light fault. It is noted here
once and does not affect any check or grade.

An FFT autocorrelation of every near crop found no repeat peak. No texture repeat is in view.

## PL1: lime plaster on a stone wall, whitewashed (an office's inside walls)

### PL1 new: **near the yardstick**
1. Real stuff: **PASS**. A soft, trowelled lime coat with shallow skim ridges and pits reads as hand-laid
   plaster, not drywall paint. It holds up by lamplight: the relief shades well.
2. Age reads: **PASS**. A clean, even, unbroken coat. It is clearly the youngest of the three.
3. No tile tells: **PASS**. No repeat, seam, dots or mush at 1 m.
4. Stone to stone (here, the coat's variation): **PASS**. The undulation varies across the wall
   without reading as noise. The stone behind could telegraph through a little more.
5. Edges and joints: **PASS**. The trowel edges and skim laps read as low relief, not as drawn lines.
6. Holds at distance: **PASS**. At 5 m it is a quiet, faintly mottled plastered wall, as a real one would be.

### PL1 few: **game**
1. Real stuff: **PASS**. Wash flaking off a grey-buff plaster. The flake edges have a slight lip, like a film's.
2. Age reads: **PASS**. The wash has thinned and flaked in patches, clearly between new and old.
3. No tile tells: **PASS**.
4. Variation: **PASS**.
5. Edges and joints: **PASS**. Flake edges read as a film's edge.
6. Holds at distance: **FAIL** `60 60 440 260` (far). At 5 m the flakes become an even, all-over
   camouflage blot pattern with no relief. It reads as a decal laid on a flat card, not a wall shedding its wash.

### PL1 old: **game**
1. Real stuff: **PASS**. Large areas are bared to the grey plaster, and the relief holds at night.
2. Age reads: **FAIL** `0 560 1400 220` (near). There is no grimy band where men lean, no scuffs
   low and no dirt rising at the foot. The bottom of the wall is its cleanest, brightest part.
   The ageing is only "more flakes", spread evenly from top to bottom. The wash should fail
   by use (lean height, the foot, round a stove), not at random.
3. No tile tells: **PASS**.
4. Variation: **PASS**.
5. Edges and joints: **PASS**.
6. Holds at distance: **FAIL** `40 80 500 260` (far). As in "few", but darker: at 5 m it is a
   flat blot pattern, like camouflage, with nothing to say it is relief.

**PL1, the one change:** drive the wash's loss and grime by use and height (a darker, greasy band at
shoulder height where men lean, scuffs and dirt in the bottom 30 cm, loss concentrated low and at
the arrises). Also give the bared patches enough height or occlusion that they still read as relief
at 5 m rather than an even blot field. **Best age:** new.

## PL2: a bare rubble wall, whitewashed (a cell wing's and a cellar's inside walls)

### PL2 new: **game**
1. Real stuff: **FAIL** `380 360 400 240` (near). The stones are well chosen (hammer-squared rubble
   of uneven size), but every face shows a crisp, crumpled-foil faceting under the "wash". Lime
   wash has body: it softens arrises, fills pores and pools in the hollows and the joints. This
   reads as white paint sprayed onto raw rock. The joints are mostly bare dark slits with little
   lime in them, where a whitewashed rubble wall's joints are filled and washed over.
2. Age reads: **FAIL** `1040 80 280 160` (near; compare with the same box in PL2_few_near). It is
   almost indistinguishable from "few": the same stones, a hair less grey.
3. No tile tells: **PASS**.
4. Stone to stone: **PASS**. The sizes and shapes vary and the stones sit believably, though there are few small pinning spalls.
5. Edges and joints: **PASS**. The joints read as recessed gaps in real shadow, not drawn lines.
6. Holds at distance: **PASS**. At 5 m it reads plainly as a whitewashed rubble wall.

### PL2 few: **game**
1. Real stuff: **FAIL** `380 360 400 240` (near). The same crumpled-foil faces and bodiless wash as "new".
2. Age reads: **FAIL** `0 0 1400 780` (near, the whole frame against PL2_new_near). A faint overall
   greying is the only change. There is no thinning on the high points, no flaking, no grime.
   A player would not tell it from new, near or far (PL2_few_far against PL2_new_far).
3. No tile tells: **PASS**.
4. Stone to stone: **PASS**.
5. Edges and joints: **PASS**.
6. Holds at distance: **PASS**.

### PL2 old: **game**
1. Real stuff: **FAIL** `380 360 400 240` (near). The same crumpled faces. The bared stone (brown, with
   a crust) is believable on its own.
2. Age reads: **FAIL** `370 100 80 260` (far) and `0 600 1400 180` (near). The wash is lost in one
   big patch with a nearly straight, vertical edge, which reads as a mask and not as flaking.
   There is no grime band where men lean and nothing low. The bottom is clean white.
3. No tile tells: **FAIL** `1160 430 160 160` (near) and `1180 430 140 120` (saloon_night). Along the
   wash's edge the transition is a regular dither of tiny dots or crosses, like a halftone screen,
   plainly visible at 1 m. Further dither runs at `840 380 90 120` (near).
4. Stone to stone: **PASS**.
5. Edges and joints: **PASS**. The joints are shadowed gaps. The patch edge is covered under 2 and 3.
6. Holds at distance: **PASS**. It still reads as a stone wall at 5 m, but see 2 for the mask edge.

**PL2, the one change:** give the whitewash body. It should fill and pale the joints, soften the stones'
arrises, sit thicker in the hollows and drop the crisp crumpled micro-facets. Its ageing should be
a gradual thinning on the high points with grime and loss driven by use and height, with a ragged, lifted
film edge in place of the dithered, straight-edged mask. **Best age:** new.

## Summary

| Swatch | Age | Grade | Check 3 (no tile tells) |
|---|---|---|---|
| PL1 | new | near the yardstick | PASS |
| PL1 | few | game | PASS |
| PL1 | old | game | PASS |
| PL2 | new | game | PASS |
| PL2 | few | game | PASS |
| PL2 | old | game | FAIL (dithered dots at the wash's edge) |
