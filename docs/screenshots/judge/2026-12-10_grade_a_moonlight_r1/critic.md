# Blind critic: grade A dialled back and the moonlight, round 1 (2026-12-10)

**Headline:** The moon is almost invisible indoors (a grey glow in two window panes, 1% cool pixels, no shaft, no floor patch, no edge on anyone), the night interiors are still one amber-brown monochrome with a third of the frame below luma 16, and the day street reads cold grey while the church reads milky.

## Measurements (Rec.709 luma; 960x540; refs downscaled to 800 px)

| image | p1 | p10 | p50 | p90 | p99 | <16 % | >=250 % | cool px % | med sat | mean RGB |
|---|---|---|---|---|---|---|---|---|---|---|
| bar_room_night | 7 | 10 | 22 | 63 | 176 | 34.8 | 0 | 0.0 | 0.63 | 47,29,18 |
| bar_night (moon) | 7 | 9 | 28 | 110 | 216 | 31.6 | 0 | 1.0 | 0.65 | 65,42,27 |
| bar_night_moonless | 7 | 9 | 26 | 108 | 216 | 34.0 | 0 | 0.1 | 0.65 | 63,41,26 |
| man_close | 8 | 12 | 25 | 94 | 187 | 21.7 | 0 | 0.1 | 0.64 | 56,35,23 |
| street_golden | 7 | 15 | 115 | 193 | 216 | 11.6 | 0 | 36.2 | 0.15 | 104,102,99 |
| church_nave | 35 | 57 | 167 | 212 | 224 | 0.0 | 0 | 0.0 | 0.26 | 162,148,121 |
| ref: Trinidad saloon (photo, mono) | 5 | 21 | 75 | 196 | 242 | 6.2 | 0.39 | 0 | 0.00 | 92,92,92 |
| ref: Old Stagecoach (night) | 12 | 29 | 103 | 153 | 170 | 2.4 | 0 | 43.2 | 0.19 | 89,100,92 |
| ref: Fired On (night) | 16 | 21 | 46 | 171 | 241 | 0.8 | 0 | 58.7 | 0.44 | 61,82,54 |
| ref: Moonlight, Wolf | 35 | 44 | 73 | 141 | 165 | 0.0 | 0 | 5.4 | 0.34 | 83,86,57 |
| ref: Poker Game | 31 | 81 | 118 | 132 | 144 | 0.5 | 0 | 10.2 | 0.41 | 127,110,82 |
| ref: Bierstadt sunset | 21 | 39 | 133 | 177 | 209 | 0.1 | 0 | 0.0 | 0.49 | 143,122,68 |

## Plain answers

**(a) Moonlight indoors.** Only in bar_night, and only as a dull grey-blue glow in the right-hand front window panes (about x 800-860, y 200-280). There is no shaft, no cool patch on the floor, no cool edge on the woman or the men by the window. Cool pixels: 1.0% (moonless 0.1%, bar_room_night 0.0%). It does not read against the lamps; you have to look for it. bar_room_night shows no moon at all.

**(b) Orange.** Too much. Median saturation 0.63-0.65 in every night view, mean RGB roughly 2.4:1.5:1 red:blue; the shadows and mid-tones are amber-to-umber everywhere, so walls, floor, bar, skin and the barkeep's white shirt are all one tan-brown family. Wood still reads as wood (grain and planks visible near lamps) but as orange-brown, not as varied brown timbers; the shirt reads beige, not white under lamplight.

**(c) Day views.** street_golden reads cold and washed: median saturation 0.15, 36% cool pixels, mean RGB nearly neutral grey (104,102,99); a grey-blue sky with a white sun, not a gold one, and the building's red is the only colour. church_nave reads washed and milky: p1 = 35, nothing below luma 16, cream-white walls and pale pews, a flat pale wash rather than warm light and dark.

**(d) Darks.** Crushed in the night views: 22-35% of pixels below luma 16, p10 at 9-12 (refs' night paintings p10 21-44). The ceiling, the left wall and the floor away from lamps go to near-black with little shape. Where detail survives it is deep brown, not grey, which is right in colour but too dark in level.

**(e) Moon vs moonless.** Barely different: mean luma p50 28 vs 26, cool pixels 1.0% vs 0.1%; the only visible change is the window panes going from grey-blue glow to black. The moonless darks are not "night" either: no faint cool sky light anywhere, just the same amber murk.

## The five

1. **The moon is not a light in the room.** No window shaft, no floor patch, no edge on people; just tinted glass. Crop: `crop_moon_only_in_panes.jpg` (left moon, right moonless).
2. **Night interiors are a single amber-orange cast** (sat 0.65), close to the "single-colour filter" the bible forbids; materials lose their own colour, whites go tan. Crop: `crop_orange_cast_skin_wood.jpg`.
3. **Crushed darks** away from the lamps: a third of the frame below 16, floor and ceiling lose their shapes; the references keep darks lifted with legible forms. Crop: `crop_crushed_floor_dark.jpg`.
4. **The golden-hour street is cold and grey**: white sun, blue-grey sky, desaturated ground (sat 0.15, 36% cool), nothing like Bierstadt's gold haze. Crop: `crop_street_cold_grey.jpg`.
5. **The church is milky and flat**: no dark below luma 35, pale cream wash over walls and pews, sunlit windows blown to a white haze; no warm shafts or deep shade. Crop: `crop_church_milky.jpg`.
