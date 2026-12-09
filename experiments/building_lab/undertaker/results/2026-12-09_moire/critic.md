# Blind critic: undertaker workroom, ceiling and walls (2026-12-09)

Crop boxes are "x y w h" in the 960x540 render. A/B = after, C/D = before.

## 1. Five biggest differences (after vs before), most noticeable first

1. **Ceiling sparkle mostly gone (workroom).** C's ceiling is covered in a grid of bright single-pixel dots along every board seam, which reads as a speckled or perforated ceiling. In A the boards read as smooth painted planks. Evidence: `240 0 600 150` (strongest at `420 40 300 80`).
2. **White dots on the right wall's batten seams gone (workroom).** C has a dotted white line running down the vertical seams. A is clean. Evidence: `740 30 120 270`.
3. **Stray bright dots on the dark back wall gone (bench).** D has a vertical cluster of about 8 white specks right of the window. B has none. Evidence: `750 80 50 100`.
4. **Floor plank seams darker and crisper (bench).** B's floorboards show more defined dark joints and slightly more contrast in the grain, and the shavings edges are a little sharper. Evidence: `240 320 420 200` and `0 330 300 210`.
5. **Ceiling seams on the near slope of the bench view slightly cleaner.** There are fewer bright ticks, but the change is small. The dashed dark seam lines remain in both. Evidence: `100 0 460 90`.

Everything else (props, light, layout) is unchanged.

## 2. Artefacts in A and B

- **Residual ceiling sparkle, A:** a loose scatter of about 15 bright pixels stays in the lit ceiling patch between the beams. It is far fewer than in C, but visible in motion as twinkle. Box `500 85 160 50`. Also in C, much worse.
- **Dashed/dotted seam lines, B ceiling:** board joints on the near ceiling slope render as broken dash-dot lines rather than continuous grooves. Box `100 0 400 60`. Also in D, about the same.
- **Dark "nail" ticks along the wall-ceiling junction, B:** a row of black dots runs along the top of the left wall boards. They could read as nails, but they are irregular and alias. Box `100 10 230 40`. Also in D.
- **Fine horizontal line aliasing on the far-right ceiling, B:** the distant ceiling seams shimmer into a fine comb. Box `700 60 260 60`. Also in D.
- **Floor seam crawl, B:** the crisper seams on the receding floor are likely to crawl in motion. Box `0 380 240 160`. Slightly worse than D.
- I see no z-fighting, doubled boards or opening seams in either pair.

**Verdict:** the moiré and sparkle are much reduced (the workroom ceiling and walls are nearly clean, and the bench back wall is clean), but faint ceiling twinkle in A and dashed ceiling seams in B remain, as they did before.

## 3. Five biggest problems still visible in A and B

1. **The walls and ceiling look new, uniform and clinically clean.** The board-and-batten is evenly white-grey with no paint wear, dirt, smoke from the stove, water stains or variation between boards. It reads as modern panelling, not an 1880s frontier shop. Boxes: A `380 140 340 200`, B `480 100 330 200`.
2. **The floor has a cold blue, wet-looking specular sheen.** Old dry pine should be matte and dusty, but in B it looks varnished or wet, and the sky-blue reflections clash with the warm interior. Boxes: B `0 360 330 180`, `660 360 300 180`; A `0 400 230 140`.
3. **The coffins and lumber are flat blond with weak shading.** They read as untextured CG pine, too bright and too evenly lit compared with the dim room. They look like they glow. Boxes: A `230 330 250 180`, `630 360 250 180`; B `140 280 170 120`.
4. **There are lighting holes and blown-out openings.** A's skylight or roof opening is a pure black slab. The doorways and windows are blown-out grey or white with no exterior detail. Boxes: A `70 0 155 55`, `445 222 50 90`; B `580 150 55 110`, `240 165 40 50`.
5. **The shavings look like confetti.** They are uniform bright flecks pasted flat on the floor, with no curl, depth or shadow, and the coverage is too even. Boxes: A `470 360 120 180`; B `340 300 280 100`.
