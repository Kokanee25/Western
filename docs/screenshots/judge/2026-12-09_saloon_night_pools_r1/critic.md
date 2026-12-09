# Blind critic: saloon B at night, round 1 (2026-12-09)

**References** (docs/concept/look-bible/, README read): `saloon_trinidad_co_1880s.jpg`, `remington_old_stagecoach_night_1901.jpg`, `tintype_cowboy_portrait.jpg` viewed. Numbers also taken from `remington_fired_on_1907.jpg`, `osullivan_canyon_de_chelly_1873.jpg` and `russell_poker_game_1894.jpg`.
**Renders** (critic/, 960x540): `bar_room_night.jpg`, `man_close.jpg`, `gallery.jpg`.

## Headline

The bar room comes close to the look. It has lamp pools, dark gaps between them and soft highlights with nothing clipped. Three faults spoil all three frames. First, everything is one saturated red-orange, like a single-colour filter. Second, the darks are a flat lifted red-brown with little shape in them. Third, the upper gallery is washed with light from end to end, so it loses the dark between the lamps. Faces are lit and modelled, but the barkeep's white shirt is brighter than his face.

Luma percentiles (P5 / P25 / P50 / P75 / P95 / P99):

| Image | P5 | P25 | P50 | P75 | P95 | P99 |
|---|---|---|---|---|---|---|
| bar_room_night | 0.050 | 0.059 | 0.092 | 0.168 | 0.401 | 0.795 |
| man_close | 0.052 | 0.081 | 0.122 | 0.184 | 0.602 | 0.776 |
| gallery | 0.053 | 0.065 | 0.103 | 0.259 | 0.577 | 0.841 |
| saloon_trinidad (ref) | 0.055 | 0.157 | 0.294 | 0.541 | 0.851 | 0.945 |
| canyon_de_chelly (ref) | 0.009 | 0.053 | 0.181 | 0.344 | 0.601 | 0.830 |

## The five

1. **One red-orange hue over everything (all three renders).** Wood, walls, floor, skin, the shirt and the bar back are all the same rust colour. The green felt tables (bar room, lower right) only just survive. Measured: 98% of coloured pixels fall in the red-orange band in every render, with a hue spread (IQR) of 10-15 degrees and a median saturation of 0.77. Stagecoach Night has a hue spread of 115 degrees and saturation 0.19. Fired On has 83 degrees and 0.44. This is the README's "Never: a sepia (or any single-colour) filter" and breaks lines 3 and 4. Remington keeps the frame cool and makes one lamp the only warm thing. In the Trinidad saloon, dark wood reads as near-black, not red. **Fix:** move the lamp colour from orange toward gold (less saturated, more yellow) and lower the grade's saturation by about a third. Then check that the green felt and the white linen come back. Crop: `crop_one_hue.jpg` (bar room, right half, the bar run).

2. **The darks are a flat, lifted red-brown floor with no shape (bar room foreground; gallery lower left).** From P1 to P25 the luma only moves from 0.045 to 0.059 in all three renders, so half of each frame sits on one value. Local detail in dark areas (8 px block std / mean) is 0.10-0.14. The references measure 0.21-0.58: Trinidad 0.41, Canyon de Chelly 0.58, Fired On 0.21. In the bar room, boards, chair legs and the stove base fade into one rust murk. This breaks line 11, "the darks hold their shapes." The Trinidad bar front is near black (P1 0.024) but you can still read its carving. **Fix:** lower the flat ambient or black lift so the floor drops toward 0.02. Give shape back with a little bounce or fill from each lamp, or a toe in the curve, not a uniform lift. Crop: `crop_flat_darks.jpg` (bar room, lower-left quarter).

3. **The gallery's upper floor is lit end to end (gallery, top half).** The far wall is lit corner to corner, cream-gold, with a median luma of 0.47 and a P10 of 0.21. Nothing between its lamps goes dark. The right-hand gallery floor runs to P90 0.27. The chandelier, the wall lamps and the wall blend into one glowing room instead of separate pools. This is line 7 and the "Never: flat even light / milky haze" rule. In Stagecoach Night the lamp lights its window and almost nothing else. **Fix:** shorten the range and soften the falloff of the upper-level lamps (or cut them to one) so the far wall falls to dark between the windows. Keep the chandelier pool on the rail and the well below. Crop: `crop_gallery_wash.jpg` (gallery, top-left 560x315).

4. **The barkeep's white shirt outshines his face (man_close, centre).** The shirt chest has a mean luma of 0.46 and a P95 of 0.77. The face's mean is 0.29. The eye goes to the linen, not the face. The face is lit from front and above, with a shadow side to frame right, so that part works. But the shelf lamps behind him put no rim on his hair or shoulders. In the tintype, the face and the cloth sit close in value, and the face reads first. **Fix:** make the shirt's albedo an off-white linen (about 0.6, not near white). Let the nearest shelf lamp give a faint warm rim to his hair and shoulder.

5. **The visible lamps light nothing around them (man_close shelves; bar room hanging lamps over the bar).** The small flames on the back shelves are bright dots, but the bottles and boards beside them get no more light than those further away. Along the bar, the back bar is lit evenly from end to end, with no brighter patch under each hanging lamp. The light seems to come from somewhere you can't see. In the references, every bright patch has a source you can point to: the coach window, and the Trinidad windows and glass. **Fix:** give each visible small lamp a short-range point light (a radius of 1-2 m) and cut the hidden fill that evens out the bar back.

Aside: the gallery's subtitle reads "Dawn. ..." on a night frame.

## Pools of light with dark between?

- bar_room_night: **partly.** There are lamp pools with gaps between them, but the gaps are a flat rust murk, not darkness. The floor's brightest tenth to darkest tenth ratio is 3.0, against 4.3 on the Trinidad floor.
- man_close: **partly.** The figure is lit and the back is darker, but the shelf lamps make no pools and the shirt is the brightest thing.
- gallery: **no.** The upper floor and far wall are washed evenly. Only the stairwell corner (left) goes dark.
