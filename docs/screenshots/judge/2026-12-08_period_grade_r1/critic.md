# Blind critic: period grade, round 1 (2026-12-08)

References: the 13 look-bible images (Bierstadt, Remington day and nocturnes, Russell, O'Sullivan, Watkins,
Jackson, the Trinidad saloon, a tintype). Renders: four views, each as now, A (remington), B (albumen),
C (bierstadt). Crop strips in this folder show now | A | B | C left to right:
`crop_street_golden_hour_now-A-B-C.jpg`, `crop_saloon_night_now-A-B-C.jpg`,
`crop_man_saloon_night_now-A-B-C.jpg`, `crop_church_nave_now-A-B-C.jpg`.

General note: the four versions differ far less from each other than any of them differs from the
references. The grades move shadow colour and highlight warmth a little; none changes the light itself.

Measured (mean RGB of the darkest 10% / brightest 5%):

| view | now | A | B | C |
|---|---|---|---|---|
| street shadow | 11,6,3 | 18,10,5 | 22,14,10 | 18,9,4 |
| street highlight | 183,193,200 | 199,201,195 | 194,194,191 | 201,200,181 |
| saloon shadow | 31,7,0 | 30,11,2 | 32,15,7 | 32,9,2 |
| saloon highlight | 188,119,57 | 197,134,71 | 183,139,95 | 201,133,68 |
| church highlight | 244,241,231 | 241,237,219 | 221,218,210 | 246,237,188 |

Reference shadows are never pure-channel: Bierstadt 35,28,18; Russell poker 72,52,38; Remington
nocturnes are green-grey (38,38,31). No reference has a blue channel of 0.

## A (remington)

1. **Saloon interiors stay one orange.** Wall, floor, ceiling and the man's shirt are all the same
   amber; Remington's night pictures are built on a cool (green/blue) ground with warm lamps as accents.
   A gives no cool counter-colour at all. (saloon_night, man_saloon_night; crop_saloon_night)
2. **Street sky still a saturated game-blue**, a little softened; Remington's day skies are pale,
   chalky and warm-grey at the horizon (Fight for the Waterhole). (street_golden_hour; crop_street)
3. **Street shadows lifted slightly and warmed**, which is the right direction (Remington's shadows
   are lilac/grey, mid-value), but they are still near-black under the porches, far deeper than any
   Remington daylight shadow.
4. **Church gets a gentle warm cast** on the walls and window light; reads as late-afternoon and is
   pleasant, but the light is still even and flat across the nave (no pools of sun on the floor).
5. **Highlights slightly rolled off** (church whites 241 vs 244); no clipping. Contrast otherwise
   unchanged from now.

## B (albumen)

1. **Desaturated grey wash.** Saturation drops by about a quarter in every view; the street sky goes
   pale grey-blue and the canyon loses its warmth. This is the "milky" fault, mild. (street,
   church; crop_street, crop_church)
2. **Raised, brown-tinted blacks.** Shadows lifted to ~22,14,10 on the street and the saloon floor turns
   muddy brown; closest to the albumen prints in tint, but the prints also keep deep blacks
   (Watkins, Canyon de Chelly p1 = 0-1), which B gives up.
3. **Highlights capped low** (church whites 221, saloon lamps 183); whites look dull rather than
   luminous. Albumen prints have creamy but bright highlights (O'Sullivan sky ~224, tintype 252).
4. **Posterising risk:** distinct colours fall by ~35% (street 3852 vs ~6000); not visible as bands at
   this size, but gradients in the sky and church walls are visibly flatter.
5. **It sits halfway**: a photograph look applied to a colour scene gives neither the painted colour of
   Remington/Russell/Bierstadt nor the monochrome of the photos; the church in particular reads washed
   grey, not period. (church_nave)

## C (bierstadt)

1. **Strongest golden light**: the church windows and walls glow yellow-gold, and the street's
   highlights warm (blue channel 181) — this is the one version where the light colour reads like
   Bierstadt's sunset. (church_nave, street; crop_church)
2. **Yellow tint over the church whites** borders on a single-colour filter: the bleached walls,
   the pews and the window panes all go the same cream-yellow. Bierstadt's gold sits in the sky and
   haze while foreground stays dark and green-brown.
3. **Saloon goes even more saturated orange** (sat 71 vs 69 now); the same one-colour fault as A,
   slightly worse. (saloon_night)
4. **Street sky shifts toward yellow at the horizon**, good, but upper sky stays saturated blue: a
   blue-top/orange-bottom split that edges toward teal-and-orange. (street_golden_hour; crop_street)
5. **Shadows deep and warm** (street crush 1.6% vs 3.8% now); keeps depth better than B; no haze added,
   so Bierstadt's atmospheric depth (the golden haze over distance) is still absent — the canyon is as
   crisp as the foreground.

## Faults found

- **Single-colour orange filter:** all saloon versions (now, A, C worst; B less saturated but muddier).
  Blue channel of the saloon shadows is 0-2 in now/A/C.
- **Crushed blacks:** now, street (3.8% of pixels <= 5, under porches and horses); C 1.6%, A 0.9%,
  B 0.1%. Mild in the saloon now version.
- **Milky / grey wash:** B, street and church (mild).
- **Flat even light:** church_nave in all four (uniform wall brightness, no sun patches on the floor);
  saloon walls lit evenly by many sconces.
- **Teal-and-orange:** mild in street now and C (saturated blue sky over orange ground).
- **Posterising:** none visible; B has the fewest tones (watch gradients).
- **Clipped whites:** none (max p99 246); church now's windows are close.
- **Grey/white light shafts:** faint pale shafts at the church windows in now and B; C tints them
  gold, which reads better.

## Ranking (1 = closest to the references)

| view | now | A | B | C |
|---|---|---|---|---|
| street_golden_hour | 4 | 1 | 3 | 2 |
| saloon_night | 3 | 1 | 2 | 4 |
| man_saloon_night | 4 | 1 | 2 | 3 |
| church_nave | 3 | 2 | 4 | 1 |
| **overall** | 4 | **1** | 3 | 2 |

I'd pick **A (remington)**: it lifts and warms the shadows and softens the sky without adding a grey
wash or a single-colour tint, so it is the closest in every view but the church. None of the grades
fixes the main gap — the saloons are monochrome orange with no cool counter-light, and the church
light is flat — which needs lighting, not grading; C's gold would be worth borrowing for daylight
interiors only.
