# Blind critic: saloon B at night, round 2 (2026-12-09)

**References:** every .jpg in `docs/concept/look-bible/`, chiefly `saloon_trinidad_co_1880s.jpg`,
`remington_old_stagecoach_night_1901.jpg`, `remington_fired_on_1907.jpg`, `russell_poker_game_1894.jpg`,
`tintype_cowboy_portrait.jpg`; the look bible's README (line 7 and the "Never" list).
**Renders:** `critic/bar_room_night.jpg`, `critic/man_close.jpg`, `critic/gallery.jpg` (960x540).

## Headline

The rooms are dark and the lamps are warm, so the mood is close. But the whole frame is one saturated
red-orange, even the blacks. The darks are one flat value with no shapes in them. The lamps light the
walls and ceilings, not the floor and tables under them, so the pools are on the walls rather than
on the floor. The barkeep's face is the best part: it is lit from the lamp side and falls off well.

## Measurements (luma 0-255, Rec.709, on the 960x540 frames)

| Image | p1 | p5 | p10 | p25 | p50 | p75 | p90 | p95 | p99 | % < 16 | median sat | warm-hue share | darkest quarter: spread, std |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| bar_room_night | 11 | 13 | 13 | 15 | 21 | 36 | 62 | 88 | 194 | 34% | 0.80 | 99% | 1-15, 1.0 |
| man_close | 12 | 13 | 14 | 19 | 28 | 41 | 86 | 142 | 191 | 19% | 0.79 | 100% | 2-19, 2.0 |
| gallery | 12 | 13 | 14 | 15 | 21 | 47 | 82 | 124 | 209 | 36% | 0.78 | 99% | 1-15, 1.4 |
| ref: Trinidad saloon | 6 | 14 | 22 | 40 | 75 | 138 | 196 | 217 | 241 | 6% | 0.00 | n/a | 0-40, 10.3 |
| ref: Remington stagecoach night | 12 | 20 | 28 | 53 | 103 | 142 | 153 | 160 | 170 | 3% | 0.19 | 6% | 1-53, 12.2 |

Floor area, brightest tenth over darkest tenth: **bar_room_night 2.5** (30.0 / 12.2; floor p10 13, p50 16,
p90 26); **gallery 4.3** (52.5 / 12.3; p10 13, p50 16, p90 36). (man_close shows no floor.)

## The five

1. **One hue over everything: saturated red-orange, even in the blacks.** Seen in all three. The bar,
   bottles, walls, faces, shirts and the dark all sit in one red-orange band (median saturation 0.8, 99%
   of lit pixels warm, hue spread about 8 degrees). The darkest quarter averages RGB 21/12/7, a red-black.
   Remington's stagecoach keeps the room cool and only the lamp warm (saturation 0.19). Russell's poker
   game keeps colour in the cloth. The README's "Never" list bans a single-colour filter and
   screen-saturated orange. **Fix:** in the grade, cut saturation to about half and move the lamp
   colour from red-orange to gold. Pull the shadows toward neutral umber so the white shirt, green
   bottles and dark wood keep their own colours.
   Crop: `crop_one_hue.jpg` (the back bar: bottles, wood, plaster and the barkeep, all one colour).

2. **The darks are one flat plate with no shapes in them.** In the gallery's near landing and stair, under
   the bar room's ceiling and among its chairs, a third of each frame sits between luma 11 and 15. The
   darkest quarter has a spread of about 1 (std 1.0 to 1.4). In the Trinidad saloon and Remington's
   night pictures it is 10 to 12. There the near-black wood still shows its carving and the horses
   still read. Line 11 asks for "a print's, not a crushed video's" darks. These are lifted to a floor,
   then flat. **Fix:** in the grade, drop the black lift to about 6. Give the toe a gentler curve so
   values 1-15 spread over about 5-40. Or add a very low warm ambient fill (a few percent) so bounce
   light separates the shapes.
   Crop: `crop_flat_darks.jpg` (the gallery's landing and stair: one even red-black field with only
   the rail's lit edge in it).

3. **No pools on the floor: the lamps light walls and ceilings, not what is under them.** In the bar
   room, the lamps make bright patches on the back wall and the upper wall. The floor and the tables
   under the hanging lamps get a faint, even sheen instead. The floor's brightest tenth is only 2.5x its
   darkest tenth, and its median is 16. The bar counter top is near even along its run (luma 18-29).
   Line 7 asks for lamp-lit pools with real darkness round them. In Remington's night pieces the lit
   ground is what reads, against deep dark. **Fix:** give the hanging lamps over tables and the bar
   shadowed omni lights with a shorter range and more energy, aimed at what is below them. Cut the
   floor's specular sheen so the dark between the pools stays dark.
   Crop: `crop_floor_no_pools.jpg` (the bar room's front floor: an even dim red sheen, no lit circle
   under any lamp).

4. **The back bar is lit evenly from end to end.** In bar_room_night and behind the barkeep in man_close,
   every arched alcove has the same small glow, and every bottle shelf gets the same light (band luma
   33-57 along its length). That is the "flat even light" on the Never list, inside one piece of
   furniture. In the Trinidad saloon, bright glass and mirrors stand against near-black wood, with dark
   gaps. **Fix:** light two or three alcoves, not all of them. Leave the others dark so the glass in
   the lit ones sparkles.

5. **The gallery's far wall is washed bright and blooms.** In gallery, the upper back wall is a broad
   cream glow around the wall lamp with a soft halo, and the windows are lit grey. It reads as a lit
   wall, not a lamp in a dark room. This is near the "milky haze" on the Never list. No reference has
   a glowing grey halo; in the Trinidad saloon, highlights stay small and sharp. **Fix:** shorten the
   wall lamp's range and lower bloom strength, or raise its threshold. Make the night windows
   blue-black, not grey.

Aside: gallery's subtitle reads "Dawn. A shot, a while back..." on a night render.

## Verdict per render: "pools of light with dark between"

- bar_room_night: **partly**. The pools are on the walls; the floor and the bar are evenly dim.
- man_close: **partly**. The face is lit from the lamp side and falls off well, but the back bar glows evenly behind him.
- gallery: **partly**. There is a real dark near the camera and one lit chandelier, but the far wall is washed and blooms.
