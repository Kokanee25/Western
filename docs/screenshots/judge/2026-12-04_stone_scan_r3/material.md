# Materials judge: 2026-12-04_stone_scan_r3 (stone and lime, PL1 and PL2)

Blind judge, by `docs/concept/judge/MATERIAL.md`, "Stone and lime" section. Yardstick: the six AAA
screenshots (KCD2 the closest: its gate tower's dressed stone and the church's lime render). All 18
crops viewed at full size; seams checked in 3x nearest-neighbour zooms. Boxes are `x y w h` in the
named crop's own pixels.

The light: no saw-toothed sun-shadow edge was seen in these crops. The lamplight's orange colour is not
judged.

## PL1: lime plaster on stone, whitewashed (an office's inside walls)

### PL1 new
1. Real stuff: **PASS.** A soft trowelled lime coat with low relief, ridges and skim marks. It reads as plaster, not paint on drywall.
2. Age reads: **PASS.** A sound, clean, even coat, clearly the freshest of the three.
3. No tile tells: **FAIL.** A patch of the coat's tone and relief steps in square pixel blocks, with horizontal dashes. It is faint at noon and plain by lamplight. Boxes: `PL1_new_near 200 150 260 340`, `PL1_new_saloon_night 0 120 460 500`.
4. Stone to stone (coat variation): **PASS.** The thickness and trowel marks vary naturally.
5. Edges and joints: **PASS.** Skim edges read as raised film with soft shadow, not lines.
6. Holds at distance: **PASS.** At 5 m it is a plain plastered wall. It is flat, but a fresh lime coat is flat.

**Grade: game.** One clear tell, the stepped pixel blocks, which become obvious at night.

### PL1 few years
1. Real stuff: **PASS (marginal).** The left half is convincing: wash flaking off in small lifted scales with relief. The right half reads as a digital-camo texture (see 3).
2. Age reads: **PASS.** Clearly older than new. The wash flakes and thins and the coat greys in patches.
3. No tile tells: **FAIL.**
   - The thinned-wash patches are drawn as a blocky, pixel-stepped mask, with stair-cased edges and no relief: `PL1_few_near 880 40 520 470`, `PL1_few_saloon_night 880 40 520 520`.
   - At 5 m, a ruler-straight horizontal tone seam crosses the wall: `PL1_few_far 0 140 200 20`.
4. Coat variation: **PASS.**
5. Edges and joints: **FAIL.** On the left the flake edges read as lifted film. On the right they are flat stepped pixel boundaries: `PL1_few_near 900 300 300 200`.
6. Holds at distance: **PASS.** At 5 m it reads as flaking whitewash, apart from the seam in 3.

**Grade: game.** Two clear tells: the blocky mask and the far seam.

### PL1 old
1. Real stuff: **FAIL.** The large central loss reads as a pixel-camo pattern, not wash failing off plaster: `PL1_old_near 480 250 420 320`, `PL1_old_saloon_night 160 150 760 450`.
2. Age reads: **FAIL.**
   - It is hardly older than "few". There are more blotches, but the same kind and nearly the same amount (few to old differs by about as much as new to few).
   - There is no grimy band where men lean, no scuffs low and no stone showing through where the plaster has failed: `PL1_old_far 0 0 560 360` against `PL1_few_far 0 0 560 360`.
3. No tile tells: **FAIL.**
   - Pixel-stepped mask blocks across the top band and centre: `PL1_old_near 160 40 700 520`.
   - At 5 m, a straight horizontal seam where the flaking stops dead on a level line: `PL1_old_far 0 135 190 15`. A second one: `PL1_old_far 230 105 80 10`.
4. Coat variation: **PASS.** The right third, with its lifted flakes and relief, is good: `PL1_old_near 950 150 450 500`.
5. Edges and joints: **FAIL.** Most loss edges are stepped pixel boundaries, not film edges: `PL1_old_near 500 280 380 260`.
6. Holds at distance: **PASS.** At 5 m it reads as a heavily flaked whitewashed wall. The spots are rather even all over.

**Grade: fake.** At 1 m the stepped blocks cover about half the frame, by lamplight even more. The one sound piece is the right third.

**PL1, the one change:** draw the wash loss and thinning with a smooth, high-resolution mask that follows the relief, so every loss edge is a lifted film edge like the left half of "few". At present the blocky low-resolution mask shows its pixels. Best age: **new**.

## PL2: bare rubble whitewashed (a cell wing's and a cellar's inside walls)

### PL2 new
1. Real stuff: **PASS.** It is convincingly hammer-squared rubble of uneven sizes under a thick lime wash. The relief is strong and the stones are knobbly. It is close to KCD2's stone.
2. Age reads: **PASS.** A fresh, even wash, with the joints left as dark open gaps.
3. No tile tells: **FAIL.**
   - A ruler-straight diagonal seam runs from the top edge down to y≈540. Stones are cut and shifted across it and the relief changes on each side, which no wall has: `PL2_new_near 140 0 200 540`, `PL2_new_saloon_night 80 0 260 560`.
   - A second straight diagonal seam on the right: `PL2_new_near 1220 280 150 190`.
   - At 5 m, a straight horizontal seam where the stones are cut and offset: `PL2_new_far 130 186 150 14`.
4. Stone to stone: **PASS.** Size, shape and how the stones sit vary well, with no rows ruled level.
5. Edges and joints: **PASS.** The joints are recessed and shadowed, and the arrises are knocked, not loaves.
6. Holds at distance: **PASS.** At 5 m it reads as a whitewashed rubble wall, though low in contrast. The seam is under 3.

**Grade: game.** Strong material, but two straight seams a player will spot at 1 m. Without them it would be near the yardstick.

### PL2 few years
1. Real stuff: **PASS.** The same as new.
2. Age reads: **FAIL.**
   - It is the same image as "new", only a little greyer overall (mean about 12 levels darker).
   - There is no thinning or flaking of the wash, no grime band, no scuffs and no dirt in the joints. Side by side it reads as the same wall under slightly dimmer light: `PL2_few_near 0 0 1400 780` against `PL2_new_near 0 0 1400 780`.
3. No tile tells: **FAIL.** The same diagonal seams as new: `PL2_few_near 140 0 200 540`, `PL2_few_near 1220 280 150 190`, `PL2_few_saloon_night 80 0 260 560`. The horizontal seam at 5 m: `PL2_few_far 130 186 150 14`.
4. Stone to stone: **PASS.**
5. Edges and joints: **PASS.**
6. Holds at distance: **PASS.**

**Grade: game.** The seams, plus an age that doesn't read.

### PL2 old
1. Real stuff: **PASS.**
   - At 1 m the bare stones have good tone and patina, and wash survives in the joints and hollows, which is right: `PL2_old_near 100 350 60 40` and `PL2_old_near 520 430 60 40`.
   - At 5 m the loss reads as one big brown decal blob laid over the wall (see 6).
2. Age reads: **PASS.** Clearly the oldest: whole stretches of wash have gone to bare, darkened stone. It still lacks the grimy lean band and scuffs low.
3. No tile tells: **FAIL.**
   - Halftone dot dithering where the wash meets bare stone: `PL2_old_near 560 0 140 200`, `PL2_old_near 330 510 140 110`, also visible by lamplight at `PL2_old_saloon_night 560 40 120 170`.
   - A wash boundary ruled straight across the middle of a stone: `PL2_old_near 960 345 100 45`.
   - The diagonal seams from new are still there: `PL2_old_near 140 0 200 540`.
   - At 5 m, a vertical strip of bare stone with ruler-straight sides, the clearest seam in the round: `PL2_old_far 523 100 35 260`.
4. Stone to stone: **PASS.** The bare stones differ in tone and patina the way real ones do.
5. Edges and joints: **PASS.** The joints are good. The wash edge itself is soft and blobby rather than a film's lifted edge, but that is covered under 3.
6. Holds at distance: **FAIL.** At 5 m the bare area is one soft-edged blob that ignores the stones, with a straight-sided strip beside it. It reads as a patch laid on, not wash failing stone by stone: `PL2_old_far 10 110 410 250`, `PL2_old_far 523 100 35 260`.

**Grade: game.** The stone is good, but the seams, the dither and the decal-like loss shape are clear tells.

**PL2, the one change:** remove the texture seams: the two straight diagonals at 1 m, the horizontal one and the vertical strip at 5 m. They show in every age and light, and they are what keeps an otherwise strong rubble wall at "game". Next, give "few" its own ageing: thin, greying wash and dirt in the joints, not just a darker copy of new. Best age: **new**.

## Summary

| Swatch | new | few years | old |
|---|---|---|---|
| PL1 (lime plaster on stone, whitewashed) | game | game | fake |
| PL2 (bare rubble whitewashed) | game | game | game |

- PL1's worst tell: the wash-loss mask shows its pixels, in stair-stepped blocks and dashes with no relief. It is worst in "old" and by lamplight, and there are straight horizontal seams at 5 m.
- PL2's worst tell: straight texture seams cut across stones in every age (diagonals at 1 m, horizontal and a vertical strip at 5 m). "Few" is only a darker copy of "new".
