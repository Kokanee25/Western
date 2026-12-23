# The look bible: how 1882 saw itself (#1746)

Salt Creek stays realistic (DESIGN.md §4: real materials, real light, its destruction). This is
its direction within realistic: graded like the paintings and photographs of the period, not like
another game. The judges and the critic measure against these pictures, not against RDR2.

## The look in a dozen lines

1. Warm highlights: the sun and the lamps are gold, never white-blue.
2. Deep brown-black shadows, lifted only a touch, toward umber (olive-black under the moon), never grey.
3. A gently faded palette: colour is kept, but no screen-saturated blue or orange.
4. The materials keep their own colour; the colour goes into the light and the shade.
5. Hard low sun at dawn and dusk: long shadows, lit faces gold, the rest in warm dark.
6. Dust in the air where the sun crosses it, the colour of the sun, never grey.
7. Inside at night: lamp-lit pools with real darkness round them; the dark is part of the picture.
8. Outside at night: moonlight cool green-blue, lamps the only warm thing.
   **The night rule** (Sean, 2026-12-09, #1786): inside, warm lamplight leads and cool moonlight is the
   accent (window shafts, a cool patch on the floor, a faint edge on people); outside it flips, the moon
   the main light and warm light spilling from windows and doors. The blue stays soft and slightly grey,
   never vivid; warm and cool keep to their own areas and meet in the shadows. Moonlight is real light
   from the moon and the night sky through the openings, never an overlay; with no moon the night sky
   still gives a faint cool light, so the darks read as night, not murk.
9. Distance pales to a warm haze on the ground and a grey-blue on far hills.
10. Highlights roll off to paper, not to a clipped screen white.
11. Contrast is firm but the darks hold their shapes (a print's, not a crushed video's).
12. Grain is fine and quiet: a print's tooth, not noise.

## Motivated lighting (Sean, 2026-12-21, #2132)

The best-looking light wins, as long as every light could plausibly come from something in 1882: the player
believes the source, not measures it. In order: (1) the player can read the scene (real kerosene levels are too
dark to play: here the game bends); (2) it looks its best by these rules (warm pools, deep shadows, haze in the
light); (3) every light has a believable period source, non-negotiable. Allowed cheats, as film does: a lamp
brighter than a real wick; an extra lamp or lantern where the room could have had one; window light a little
stronger or better angled; a soft unseen fill on faces only where a nearby window or lamp could explain it.
Never: a lit face with no source near it; cold or electric-looking light indoors; light that ignores the time of
day. The period's sources in numbers and the cinematographers' rules: `docs/briefs/cinematography.md`.

## What each reference teaches

All public domain (painters dead before 1927, US survey photographs, US works before 1929); each
file's source page is in `refs.json`, fetched by `tools/look_bible_fetch.py` (`.github/workflows/look_bible.yml`).

| File | Source | Teaches |
|---|---|---|
| `remington_old_stagecoach_night_1901.jpg` | [Commons](https://commons.wikimedia.org/wiki/File:Remington_The_Old_Stage-Coach_of_the_Plains_1901.jpg), Remington | Night: the whole frame cool blue-green, one warm lamp in the coach window; the darks hold shapes. |
| `remington_fired_on_1907.jpg` | [Commons](https://commons.wikimedia.org/wiki/File:Frederic_Remington_-_Fired_On_-_Google_Art_Project.jpg), Remington | Moonlight: green-olive light, near-black olive shadows, one pale lit subject. Shadow colour at night. |
| `remington_moonlight_wolf_1909.jpg` | [Commons](https://commons.wikimedia.org/wiki/File:Frederic_Remington_-_Moonlight,_Wolf.jpg), Remington | The same: a lit ground plane against deep dark, with no grey haze between. |
| `remington_fight_for_waterhole_1903.jpg` | [Commons](https://commons.wikimedia.org/wiki/File:Frederic_Remington_-_Fight_for_the_Waterhole_-_Google_Art_Project.jpg), Remington | Hard noon: bleached warm ground, blue-violet shade, a pale sky; heat by value, not by orange. |
| `russell_smoke_of_a_45_1908.jpg` | [Commons](https://commons.wikimedia.org/wiki/File:Charles_Marion_Russell_%E2%80%93_Smoke_of_a_.45_%E2%80%93_Google_Art_Project.jpg), Russell | A street: dust lit warm, weathered wood in its own colour, distance a grey-violet. |
| `russell_poker_game_1894.jpg` | [Commons](https://commons.wikimedia.org/wiki/File:Charles_Marion_Russell_-_The_Poker_Game_-_2007.56.1_-_Yale_University_Art_Gallery.jpg), Russell | Palette: ochre grass, blue-grey hills, colour in the cloth, never all one hue. |
| `bierstadt_sunset_on_the_plains_1887.jpg` | [Commons](https://commons.wikimedia.org/wiki/File:Albert_Bierstadt_-_Sunset_on_the_Plains_(c._1887).jpg), Bierstadt | Golden hour: the air itself gold toward the sun, the shade warm brown, the sun's glare soft. |
| `osullivan_black_canyon_1871.jpg` | [Commons](https://commons.wikimedia.org/wiki/File:Black_Canyon_Colorado_River_by_Timothy_O%27Sullivan_1871.jpeg), O'Sullivan | An albumen print: violet-brown darks, cream paper highlights, a pale sky with no blue. |
| `osullivan_canyon_de_chelly_1873.jpg` | [Commons](https://commons.wikimedia.org/wiki/File:Timothy_O%27Sullivan,_Anasazi_ruins_(the_%22White_House%22),_Canyon_de_Chelly,_Arizona,_1873.jpg), O'Sullivan | The print's warm brown range: texture held in shade, the light rolled off. |
| `jackson_survey_camp_1870.jpg` | [Commons](https://commons.wikimedia.org/wiki/File:An_1870_camp_of_the_Survey,_Laramie_County,_Wyoming_-_NARA_-_516856.jpg), W. H. Jackson | Flat open ground in daylight: a pale grey-white sky, low contrast at distance. |
| `watkins_yosemite_valley_1865.jpg` | [Commons](https://commons.wikimedia.org/wiki/File:Carleton_Watkins,_Yosemite_Valley,_California,_ca._1865.jpg), Watkins | Aerial depth: dark near, pale far, by value alone. |
| `saloon_trinidad_co_1880s.jpg` | [Commons](https://commons.wikimedia.org/wiki/File:Trinidad_CO_Saloon_1880s.jpg), unknown | A real bar room: dark wood near black, bright windows and glass, nothing glowing grey. |
| `tintype_cowboy_portrait.jpg` | [Commons](https://commons.wikimedia.org/wiki/File:Portrait_of_a_Cowboy_(5710940307).jpg), Museum of Photographic Arts (no known restrictions) | A face of the time: warm grey-brown skin, soft fall-off, a dark plate. |

## Never

- Milky haze: a grey wash over half a room or a street.
- Grey or white shafts: a sunbeam is the sun's colour, tied to a window and a lit patch on the floor.
- Flat even light: every face lit the same, no dark between the lamps.
- A sepia (or any single-colour) filter over everything: the materials keep their colour.
- Posterising, mosaic or quantised colour (retired with the painted look, `docs/briefs/red-dead.md`).
- Teal-and-orange screen colour, crushed video blacks, clipped white highlights.

## The grades

`config/looks/grade_remington.json` (A), `grade_albumen.json` (B), `grade_bierstadt.json` (C):
`LightGrade`'s dials (with #1746's `black_tint`, `white`, `blue_pull`) and `LightFinish`'s, laid over
the real look's light by `LightLooks` when `Settings.period_grade` names one (`-- --grade=<name>`, look
address `settings.period_grade`). None by default until Sean picks.
