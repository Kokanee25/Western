# The church's lighting pass (#2163): the blind critic

One critic, one round, blind: fifteen pairs of the same view, the church as it stands and a dimmer trial, as
A and B in an order it wasn't told, with the look bible (`docs/concept/look-bible/`) and nothing about what
changed. It names the closer of each pair, judges the chosen ones against the bible's lines, lists the five
worst faults and anything that looks like a rendering mistake, and gives a verdict. Every frame is software,
960x540, shot in the valley; no GPU round. The pairs are on `trial.jpg` (the church as it stands on the left
of each); `night_full_moon.jpg` is the church as it stands on the two nights, side by side.

The fifteen views: the nave from its doors and across its pews at nine (01, 02), from the doors and from the
pulpit at two (03, 04), across the pews at four (05), the platform from the nave and from its own back wall at
two (06, 07); then four views at eight in the evening on the first night, 24 June 1882, a half moon low in the
west (08 to 11: the nave from its doors, from the pulpit, the platform, from the platform's back); and the same
four on the night of the full moon, 30 June, the moon an hour up in the east (12 to 15).

The trial: `light.window_day` 10 for 16 (the nave 20 to 30% for 29 to 40, the platform's back wall 36 and 24
for 47 and 34), and the platform's two lamps at 1.15 and 1.0 for 1.6 and 1.4, the second with its light 20 cm
off the wall.

## Round 1 (2026-12-26): the church as it stands, in fourteen of the fifteen; nothing in the trial is taken

The key, kept from the critic: the trial was A in views 01, 03, 04, 07, 09, 13 and 15, B in the rest.

- It chose **the church as it stands** in 01, 03 and 04 (sure: the trial's shaded whitewash "reads khaki", L 87
  against 123), in 05, 06 and 07 (leaning: the brighter wall, the softer edge of the windows' light), and in
  every night view: 08, 10, 11, 12 and 14 (leaning: the platform lamps' stronger pools, "more warmth against
  the grey veil"), 15 (leaning), 09 and 13 (nearly identical).
- **The trial** only in 02 (leaning: across the pews at nine the wall as it stands is L 162, "flatter").

So the church keeps its light, and the plan's aims are now the judged church's (they were written before any
frame was judged). What the critic found in the frames it chose is the list of what is left:

- **By day: PASS.** "Warm highlights", "deep brown-black shadows", "dust in the air the colour of the sun" all
  met. First change: "feather or remove the hard-edged window pools": the curved edge of each window's light on
  the next wall. That is RoomLight's cone (tilted down 31 degrees at these tall windows it is 63 degrees wide,
  and the engine's cone has a slope at its rim whatever its exponent: 0.7 and 0.5 were tried and refused by
  eye). A piece of its own: it moves every daylight view indoors.
- **The first night: FAIL.** No cool light at all ("the panes are brown", "murk, not night"): the same finding
  as the four buildings before it, and Sean's to settle (#2250, choice 2). And "the hanging lamps throw no
  pools: even walls, flat black pews beneath them": the nave's lamps hang on one-metre chains from ties 4.35 m
  over the floor, so their light is 3.7 m up; hung at seven or eight feet they would light the pews under them
  twice as strongly against the walls as now. A longer hanging is the prop lab's (the kit's lamp) and
  gameplay's (the spec's `hang`).
- **The full moon's night: FAIL.** "Warm lamplight leads and cool moonlight is the accent" is broken: the hazed
  east wall is L 135, the lamplit west wall 94, and the blacks are lifted to grey. Each window gives 5.5 under
  the full moon (1.15 on the first night), and the shafts of three east lancets lie one behind another down the
  nave. How strong the moon is indoors is Sean's (#2250, choice 8): the church is its plainest case.
- **Rendering mistakes it lists**: the slots of sky along the gable's rake and at the wall heads (gameplay's);
  scalloped shadow edges and a banded sun patch on the platform (the soft shadows as software draws them: to
  check on the GPU); the "straight diagonal cut of light" is the same cone edge; and white dots in dark
  air, one in each of three frames: dust motes in a shaft, the big soft ones (one in sixteen), about 6 px
  across at 960x540. By day that is the sun on dust; under the full moon they are as white as in sunlight,
  which goes with the moon's strength indoors (#2250, choice 8).

## The critic's report, as it wrote it

Boxes are x0-x1, y0-y1; L is mean luminance (0-255); colours are mean RGB. By day one frame of each pair carries about 35 L more on shaded whitewash; at night the frames differ only round the platform's two wall lamps.

## 1. The pairs

|View|Closer|How sure|Why|
|---|---|---|---|
|01|B|sure|Shaded whitewash 144-216, 156-312: A L 87 (99,86,64) reads khaki; B L 123. B's dark under the pews 0-240, 468-528 stays umber (45,30,20).|
|02|B|leaning|Wall 222-305, 167-289 is already white in B (L 126). A lifts it to 162 and the roof 222-622, 11-89 to 43 (B 30): flatter.|
|03|B|sure|Shaded wall 744-816, 156-312: A 91, B 125. Aisle floor 444-516, 396-504: 49 against 74, both umber.|
|04|B|sure|Wall over the door 422-533, 111-189: A 83, B 116. The arc on the left wall is softer in B (inside/outside 1.4 against 1.7).|
|05|A|leaning|East wall 878-955, 167-467: A 72, B 48. Pews 478-778, 383-444: 67 against 45.|
|06|A|leaning|Corner 311-383, 111-333: A 100, B 75. Pool edge softer in A (2.3 against 2.9).|
|07|B|leaning|Wall between windows 367-439, 122-278: A 109, B 142. Pulpit 222-367, 367-511: (48,50,37), (70,72,57).|
|08|A|leaning|Right platform pool 520-555, 215-265: A 169, B 152; flame 414-428, 236-252: 215 against 204.|
|09|B|nearly identical|Mean difference 0.9 L. Door 415-475, 200-300: 116.6, 117.4.|
|10|A|leaning|Corner 311-383, 111-333: 116 against 98; lamp pool 760-900, 90-200: 199 against 187.|
|11|A|leaning|Sconce pool 50-120, 100-260: 122 against 105.|
|12|A|leaning|Right pool 520-555, 215-265: 188 against 178.|
|13|B|nearly identical|Mean difference 1.0 L. Door 450-490, 235-320: 141.8, 142.6.|
|14|A|leaning|Corner 311-383, 111-333: 135 against 120: more warmth against the grey veil.|
|15|B|leaning|Sconce pool 50-120, 100-260: A 129, B 143; left edge 0-40, 60-400 brighter and warmer in B.|

## 2. The chosen frames against the bible

**Day (01B, 02B, 03B, 04B, 05A, 06A, 07B)**
- Met: "Warm highlights: the sun and the lamps are gold": sunlit whitewash (226,214,168). "Highlights roll off to paper": no pixel reaches L 250.
- Met: "Deep brown-black shadows, lifted only a touch, toward umber": darkest tenth (28-36, 19-26, 12-17). "The darks hold their shapes": under the pews L 33 ± 15.
- Met: "Dust in the air… the colour of the sun": shafts (191,180,143), tied to windows and floor patches.
- Strained: "the colour goes into the light and the shade": the shade has the sun's own yellow (red/blue 1.39 against 1.34); 0.5% or less of any frame is cool.
- Strained: "the player believes the source": the pools round the windows end in a hard, compass-drawn edge (04, 05, 06).

**Faint moon (08A, 09B, 10A, 11A)**
- Met: flames gold (235,221,171), unclipped (max L 233). At the platform, "lamp-lit pools with real darkness round them": pool 169, the wall beside it 65.
- Broken: "with no moon the night sky still gives a faint cool light, so the darks read as night, not murk": three pixels in the four frames are cooler than neutral; the panes are brown (51,40,29).
- Broken: "Flat even light… no dark between the lamps": nave walls 85 near, 80-86 far; the floor under a hanging lamp is 29, as everywhere.
- Broken: "the darks hold their shapes": front pews L 8.6 ± 1.6; a quarter of 08A is at L 16 or less.

**Full moon (12A, 13B, 14A, 15B)**
- Met: "The blue stays soft and slightly grey, never vivid": panes (108,111,121). The shafts start at the east windows and land as patches, real light and not "an overlay", though the patches are hard, flat and neutral (144,141,141; 13B 699-739, 255-319).
- Broken: "warm lamplight leads and cool moonlight is the accent": 30% of 12A is cool or neutral; the hazed east wall is L 135, the lamp-lit west wall 94.
- Broken: "Grey or white shafts" and "Milky haze": the shaft is (141,137,140). "Warm and cool keep to their own areas": they mix to mauve-grey (147,132,126).
- Broken: "olive-black under the moon… never grey": 14A's darkest 1% is L 31.

## 3. The five worst lighting faults

1. 08A, panes 55-115, 130-300, and the whole frame: no cool light at all on the faint-moon night.
2. 12A, 560-700, 200-330: grey moon haze, L 138, brighter than the lamp-lit wall; it leads the picture.
3. 14A, 483-567, 322-433 and 22-222, 433-522: blacks lifted to grey, (38,36,36) and (52,46,51); six nights earlier (10A) the same boxes are (20,15,8) and (21,14,9).
4. 08A, walls 140-215, 150-300 and 262-292, 180-290 (85, 80), pews 20-230, 395-440 (8.6): the hanging lamps throw no pools: even walls, flat black pews beneath them.
5. 06A, 400-560, 20-340: the compass-drawn pool edge on the back wall (191 inside, 82 outside); also 04B 230-290, 110-320 and 05A 550-610, 140-270.

Next: 05A, 222-305, 167-278: glare L 213 ± 5 dissolves the window frames.

## 4. Rendering mistakes

- Stair-stepped white notches along the gable rake, sky through gaps (L 190 on a roof of 25): 01 A and B, 352-614, 46-159; also 02 to 05 and 07, both letters.
- Scalloped shadow edges and a banded sun patch: 06 A and B, 725-945, 365-520 and 640-680, 468-540.
- A straight diagonal cut of light on the wall: 02 and 05, both letters, 0-110, 40-200.
- Full-white dots in unlit air, different in each letter: 15A 327-337, 446-456 (226,224,203); 14B 235-240, 173-178; 02B 672-682, 505-515.

## 5. Verdict

- **Day: PASS.** First change: feather or remove the hard-edged window pools (06A).
- **Faint-moon night: FAIL.** First change: put the dusk sky's cool light in the panes and beside them, so the dark reads as night, not brown.
- **Full-moon night: FAIL.** First change: thin the moon haze to an accent, until 14A's blacks return to about L 10 and the lamps lead.
