# Blind critic: saloon B at night, shadowed table lamps, round 1 (2026-12-10)

**References** (`docs/concept/look-bible/`): `saloon_trinidad_co_1880s.jpg`, `remington_old_stagecoach_night_1901.jpg`,
`remington_fired_on_1907.jpg`, `russell_poker_game_1894.jpg`, and README.md (line 7, the night rule under line 8, "Never").
**Renders** (`critic/`, 960x540): `bar_room_night.jpg`, `gallery.jpg`, `man_close.jpg`.

**Headline:** The room has real darkness now and nothing clips, but the light falls on the walls, the balcony and the back
bar, not on the card tables: the near green table is almost black. Everything is one saturated orange, with no cool moon accent at all.

## Measurements

Luma Rec.709 (0-255). "Cool px" = pixels where blue > red. Saturation = median (max-min)/max over pixels with max > 20.

| Image | p1 | p10 | p50 | p90 | p99 | % < 16 | % >= 250 | cool px | sat |
|---|---|---|---|---|---|---|---|---|---|
| bar_room_night | 11.0 | 13.1 | 20.2 | 59.9 | 165.3 | 35.7 | 0.00 | 0.00% | 0.77 |
| gallery | 11.0 | 12.8 | 16.3 | 70.0 | 184.9 | 49.3 | 0.01 | 0.02% | 0.77 |
| man_close | 11.7 | 13.9 | 27.2 | 85.5 | 191.5 | 19.5 | 0.00 | 0.01% | 0.78 |
| Trinidad saloon (ref) | 6.0 | 22.0 | 75.0 | 196.0 | 241.0 | 6.1 | 0.39 | (mono) | - |
| Remington stagecoach (ref) | 10.8 | 28.2 | 103.4 | 153.6 | 172.1 | 2.9 | 0.01 | - | - |

Mean RGB of the bar room is (53, 26, 13): red runs four times blue across the whole frame.

**Bar room floor** (bottom 38%): brightest tenth 42.2 / darkest tenth 12.1 = **3.5x**.

**Bar room regions** (mean / p95 luma): near green table 17.8 / 31.6; the left card players 22.6 / 59.7; the middle tables
26.2 / 55.2; the right table 25.6 / 69.7; back bar wall 47.7 / 94.2; upper-left wall 52.3 / 159.2; balcony rail 45.1 / 156.8.

**Plain answers**
- *Are the card tables and their people the brightest, clearest things?* **No.** The upper walls, the balcony rail
  and the back bar are two to three times brighter. The near felt table is the darkest large object in the frame. The
  seated men at the left read only as silhouettes with a rim of light.
- *Do the lamps make pools on the floor with dark between?* **Only weakly.** There's a soft glow near the bar and round
  the near stove column, and dark between, but the brightest floor reaches only luma ~42. No pool sits under a table
  the way a hung lamp would make one.
- *Does anything clip to white?* **No.** The lamp flames peak at (255, 245, 212), warm and below white (0.00% at 250+).
  Gallery: 0.01%, only the chandelier flames.

## The five

1. **One orange hue over everything, with no cool moonlight** (all three; worst in `bar_room_night`, back bar and walls,
   `crop_orange_cast.jpg`). Median saturation is 0.77 and 0.00% of pixels lean cool. The wood, the walls, the skin, the
   shirts and the shadows are all the same red-orange, which reads as the README's "sepia (single-colour) filter".
   Russell's *Poker Game* keeps colour in the cloth. The night rule wants a cool accent inside (window shafts, a patch on
   the floor, an edge on people), and the Remington stagecoach shows the cool frame round one warm lamp. *Fix:* pull
   the lamp colour from orange toward gold (lower saturation, raise green). Let moon and sky light in through the
   front windows and doors as a soft grey-blue on the floor and the near faces. Let the wood's own brown and the green
   felt show.
2. **The lamps light the architecture, not the game** (`bar_room_night`, centre and foreground, `crop_tables_dark.jpg`).
   The near green table (17.8) and the card players (22.6) sit far below the upper-left wall (52.3) and the balcony
   (45.1). The eye goes to empty walls and the ceiling fixture. In *Fired On*, one pale lit subject carries the
   picture. In the Trinidad photograph, the men at the bar are the readable centre. *Fix:* hang a shaded lamp low over
   each card table, so its pool takes in the felt, the hands and the faces at ~120-170 luma. Dim the wall sconces and
   the high chandelier by about half, so they read as points with a small halo rather than lit wall panels.
3. **The darks are one flat brown-black with no shapes** (`gallery` left 40%, `crop_dark_murk.jpg`; `bar_room_night`
   lower-left floor and right column). p1 and p10 sit at 11-13 in all three: a third to a half of each frame lies in a
   five-level band. Chairs, rails and floorboards in shadow dissolve. The Trinidad bar front is near black yet its
   carving still reads, and the stagecoach's darks hold their shapes (README line 11). *Fix:* add a faint cool sky and
   bounce fill so the deep shadow spans about 6-30 rather than sitting on 11-16. Drop the black lift slightly, so
   the true blacks go darker while the near-blacks separate.
4. **Floor pools are timid** (`bar_room_night`, bottom third). The floor's brightest tenth over its darkest is only
   3.5x, and its top is ~42 luma. The boards near the bar glow evenly instead of making a puddle of light that fades.
   README line 7 asks for lamp-lit pools with real darkness round them. The Trinidad floor shows a lit floor beside a dark
   bar front. *Fix:* use tighter cones or shades so each lamp puts a defined, warmer pool on the boards, 80-120 at the
   centre falling to the dark within a table's width, with the gloss on the boards catching it.
5. **The close-up reads as a red-lit stage, and the gallery's caption contradicts it** (`man_close`, `gallery`). The
   barman's skin, shirt, bottles and wall share one red-orange. His white shirt is the brightest thing (p99 191), and his
   face is lit the same as the bottles. The tintype and the stagecoach show warm grey-brown skin set against
   neutral dark. Separately, the gallery's subtitle says "Dawn." over a night scene. *Fix:* use a neutral-warm key on the
   face with a soft cool edge from the room, and let the shirt sit a stop under the face. Check the time-of-day text
   against the clock in the night shot.
