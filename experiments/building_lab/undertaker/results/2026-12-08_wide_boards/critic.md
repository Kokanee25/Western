# Blind critic: undertaker workroom, wide boards (2026-12-08)

Reference: prop_lab/.../r2/targets/bench.jpg. Renders: A workroom_after, B bench_after, C workroom_before. Crop boxes are x y w h in the render's pixels (960x540).

## 1. Five biggest differences (most important first)

1. **Light and exposure.** The reference is a bright, airy room flooded with warm daylight from an open door: whitewashed walls read near-white and every shadow is soft and open. A and B are dim and grey-brown, with heavy murky shadows and the walls a muddy putty grey. Evidence: A left wall (0 40 260 300); B right half (600 60 360 300).
2. **Wall boards.** The reference walls are horizontal shiplap, wide boards with deep shadowed laps, painted chalky white and worn. A and B have vertical narrow tongue-and-groove with faint seams, flat and clean, so they read as modern panelling, not frontier siding. Evidence: A back wall (380 140 350 200); B back wall (480 110 330 200).
3. **The bench and coffin read new and toy-like.** In the reference the bench is dark, oiled, battered old oak and the coffin is a plain six-sided box of real pine with grain. In A and B the coffins and bench parts are uniform pale yellow blond, smooth and bright, with little grain or wear, like freshly cut plywood. Evidence: A coffin (230 330 260 180) and (630 360 260 180); B (150 280 160 130).
4. **Clutter and life on the walls.** The reference has tools hung on the walls in silhouette (planes, saws, coffin templates) and boards leaning everywhere; the walls are full. A's walls are mostly bare expanses with a few boards at the left; B has a single tool rack. Evidence: A back wall (380 140 350 200); A left wall (0 40 260 200).
5. **Floor and shavings.** The reference floor is pale grey, sun-washed, wide planks with shavings in soft drifts that catch light. A and B floors are saturated orange-brown, glossy and stripy, with shavings as scattered bright white flakes that read as paper confetti. B also has a large dark open floor hatch with a railing dominating the foreground. Evidence: A floor (430 380 200 160); B floor (0 360 400 180).

Also noticed: the beams and posts in A/B are dark, near-black and heavy, absent from the reference's light, open room (A 170 0 580 120); the reference shows a view outside through a bright open door that the renders lack.

## 2. A or C

A is closer. C's back wall is dark, rough, weathered log/board siding that makes the room's heart black and gloomy; A turns it into the same pale painted boarding as the rest, nearer the reference's white walls. A is still far darker than the reference overall.

## 3. Moire, shimmer, dotted lines, sparkle

- **A ceiling: yes.** Rows of small bright dots run along the board seams across the whole ceiling, giving a speckled, sparkly, dotted-line texture, strongest between the beams in the middle and right (400 40 360 110) and on the left ceiling (200 0 200 70). It would likely shimmer in motion.
- **A walls: mild.** Faint dotted vertical lines along the seams on the left wall (0 40 260 280); low contrast, mostly visible zoomed.
- **B right wall: yes, clearly.** Two vertical lines of isolated bright white pixels (fireflies) on the dark wall above the stove, like nail heads catching light too hard (750 90 60 190). Very noticeable.
- **B ceiling:** fine lines but no obvious sparkle at this size (480 0 480 120); faint aliasing on the far ceiling boards.
