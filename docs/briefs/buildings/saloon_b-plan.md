# Saloon B (the New Occidental, the corner of Main and North-South Street): the lighting plan (#2163)

Written by `tools/props/building_plan.py saloon_b` from `tools/props/building_plans/saloon_b.json` and `config/buildings/saloon_b.json`: edit the JSON and re-run, never this file.

## The building

- **Keeper:** the New Occidental's owner (the spec's identity), his barkeep and his cook
- **Trade:** saloon, gaming room and lunch counter; a dance hall over the bar; four rooms let upstairs
- **Grade:** the best house in town: two storeys on a corner lot, dark red with cream trim
- **Built / now:** 1881 / 1882
- **Lot:** the valley's lot `saloon`, north side of Main Street on the corner of North-South Street; its front faces south
- **Size:** 12.8 m wide by 21.95 m deep, two, over a keg cellar 

## The rooms

| Room | Level | Rect (x0, z0, x1, z1) m | Size m | Use |
| --- | --- | --- | --- | --- |
| bar_room | ground | 0.1, 0.1, 12.7, 13.36 | 12.60 x 13.26 | the bar down the yard wall (20 ft), the stage on the back wall (#1917), six card tables, the open stair up the well under the gallery, the piano by the stair hall's door |
| stair_hall | ground | 10.05, 13.46, 12.7, 21.85 | 2.65 x 8.39 | the side street's own door, the change room's door, the stair up to the rooms, the back door to the yard |
| change_room | ground | 6.15, 13.46, 9.95, 19.46 | 3.80 x 6.00 | the acts' and the band's: dressing, waiting to go on; the stage's entrance up four steps, its own door from the stair hall (#1917) |
| kitchen | ground | 6.15, 19.56, 9.95, 21.85 | 3.80 x 2.29 | the cook and the lunch counter |
| store_room | ground | 0.1, 13.46, 6.05, 21.85 | 5.95 x 8.39 | barrels and cases; the trap to the cellar; the back door to the yard |
| cellar | cellar | 0.45, 8.15, 4.124, 21.5 | 3.67 x 13.35 | kegs and spirits kept cool |
| dance_hall | upper | 0.1, 0.1, 7.31, 13.36 | 7.21 x 13.26 | dancing on payday night, the band in its back corner (#1917: the stage is the bar room's now); open to the well along its west side |
| card_room | upper | 7.36, 0.1, 12.7, 5.44 | 5.34 x 5.34 | the card room over the corner (#1917): the faro bank, the wheel, a table; off the gallery, doors onto both streets' balcony |
| gallery | upper | 11.48, 5.54, 12.7, 13.36 | 1.22 x 7.82 | along the well's rail: watching the card tables below |
| upper_hall | upper | 0.1, 13.46, 12.7, 15.19 | 12.60 x 1.73 | from the stair's head to the dance hall's doors, the rooms' doors and the door to the outside stair |
| office | upper | 8.74, 15.29, 11.53, 21.85 | 2.79 x 6.56 | the owner's office by the stair's head (#1917) |
| room_4 | upper | 5.84, 15.29, 8.64, 21.85 | 2.80 x 6.56 | let by the night |
| room_5 | upper | 2.95, 15.29, 5.74, 21.85 | 2.79 x 6.56 | let by the night |
| room_6 | upper | 0.1, 15.29, 2.85, 21.85 | 2.75 x 6.56 | let by the night |

## The light, room by room

### The lights the building has (`tools/props/light_census.gd`, asked of the building itself)

The building's own dials (its spec's `light`): `window_day` 14.0, `day_fill` 0.32. Faces are the valley's compass; sun is when it stands in front of the opening (the game's sun: it crosses the north sky).

| Room | Lamps (how many, energy, reach m, lit) | Doors and windows (faces, size m, sun) |
| --- | --- | --- |
| bar_room | 8 x 0.99, 3 m, 17-4 h; 6 x 1.72, 4.5 m, 17-4 h; 6 x 2.6, 5.25 m, 17-4 h; 2 x 1.04, 3 m, 17-4 h; 2 x 2.86, 4.5 m, 17-4 h; 1 x 3.12, 5.25 m, 17-4 h; 1 x 2.73, 4.5 m, 17-4 h | window S 2.44 x 2.4, no sun; window S 2.13 x 2.4, no sun; window S 1.83 x 2.4, no sun; window W 1.52 x 2.3, sun 13:00-19:30; window W 1.52 x 2.3, sun 13:00-19:30; window W 1.52 x 2.3, sun 13:00-19:30; door SW 1.83 x 2.89, sun 16:00-19:30 |
| stair_hall | 1 x 1.04, 3 m, 17-4 h | door W 1.07 x 2.53, sun 13:00-19:30; window W 0.91 x 1.83, sun 13:00-19:30; door N 0.91 x 2.13, sun 6:30-18:30 |
| change_room | 1 x 1.21, 3 m, 17-4 h; 1 x 1.04, 3 m, 17-4 h; 1 x 4.16, 5.25 m, 17-4 h, shadows | **none** |
| kitchen | 1 x 3.12, 4.5 m, 5-22 h | window N 1.22 x 1.22, sun 6:30-18:30 |
| store_room | 1 x 2.34, 4.5 m, 17-23 h | window E 0.91 x 1.22, sun 5:00-11:30; door N 1.07 x 2.13, sun 6:30-18:30 |
| cellar | **none** | **none** |
| dance_hall | 2 x 0.73, 3 m, 17-4 h; 2 x 2.6, 5.25 m, 17-4 h; 1 x 0.78, 3 m, 17-4 h | door S 1.22 x 2.3, no sun; door S 1.22 x 2.3, no sun; window E 1.22 x 1.83, sun 5:00-11:30; window E 1.22 x 1.83, sun 5:00-11:30 |
| card_room | 2 x 5.2, 3.75 m, 17-4 h, shadows; 1 x 1.04, 3 m, 17-4 h | window S 0.91 x 1.83, no sun; door S 0.91 x 2.13, no sun; door W 0.91 x 2.13, sun 13:00-19:30; window W 0.91 x 1.83, sun 13:00-19:30 |
| gallery | 1 x 2.6, 3 m, 17-4 h | window W 0.91 x 1.83, sun 13:00-19:30; window W 0.91 x 1.83, sun 13:00-19:30 |
| upper_hall | 2 x 0.52, 3 m, 17-4 h | window W 0.91 x 1.83, sun 13:00-19:30; door E 0.91 x 2.13, sun 5:00-11:30 |
| office | 1 x 2.34, 4.5 m, 19-23 h | window N 0.91 x 1.52, sun 6:30-18:30 |
| room_4 | 1 x 2.34, 4.5 m, 19-23 h | window N 0.91 x 1.52, sun 6:30-18:30 |
| room_5 | 1 x 2.34, 4.5 m, 19-23 h | window N 0.91 x 1.52, sun 6:30-18:30 |
| room_6 | 1 x 2.34, 4.5 m, 19-23 h | window E 0.91 x 1.52, sun 5:00-11:30; window N 0.91 x 1.52, sun 6:30-18:30 |
| outside (the walk) | 3 x 3.64, 4.88 m, 17-4 h; 1 x 3.64, 4.88 m, 17-4 h, shadows | **none** |

### The lighting plan (#2163; `docs/briefs/cinematography.md` section 4)

**The building's light in a sentence:** pools of lamplight with real dark between them (Sean, #1768), the chandelier's pool the brightest thing in the house and every other lamp a smaller one; by day a deep room lit from its windows' side, the far side falling to umber. Every light below is a thing a man in 1882 lit or a hole in a wall (the look bible's motivated-lighting rule).

Shots are building metres (x along the front, y up, z back); the rig renders each at each of its hours in the valley: `tools/lighting_bakeoff/bakeoff.gd -- --plan=tools/props/building_plans/saloon_b.json`.

#### bar_room

**What its light says:** The town's one big lit room: by night a pool under the chandelier over the card tables and a line of light down the bar, the corners and the ceiling left to the dark; by day a deep room lit from two sides, the street's sky in at the front and the afternoon sun low through the three side windows.

**Every light and its source:**

- The chandelier: a wheel of six flat-wick founts hung on iron rods from a truss in the well (Lamp24-29), 2.75 m over the floor and 2 m over the card tables since this pass (it hung at 4.65 m: six small lamps that far up put an eighth of a wall lamp's light on a table), lit by the barkeep at five, burning till four.
- Two bar lamps on the bar top (Lamp30, Lamp31): glass founts with chimneys, the barkeep's own; five till four.
- Six hanging lamps in two rows under the dance floor's joists, over the bar and the tables beside it (hanging_lamp_0 to 5), five till four.
- Wall bracket lamps with tin reflectors: one over the side windows (KitLamp00), one by the front door (KitLamp03), two on the back wall by the stage (KitLamp01, and the one by the stage's steps); five till four.
- By day: three front windows on Main Street (south, the sun never on them: the game's sun crosses the north sky), three side windows and the corner door on North-South Street (west: the sun from one o'clock, the corner door from four).
- By night with the lamps out: the moon through the side windows only.

**Sun and sky:** Front (south): sky only, all day. Side windows (west): direct sun 13:00 to sundown, its patches crossing the floor toward the bar and reaching it near six. The corner door: sun from 16:00.

**Haze and smoke:** Cigar and pipe smoke from the tables rises into the well and hangs under the gallery; the stove by the stage in the cold months; dust from the street door by day. The haze is the building's one box today (RoomHaze): thicker under the ceiling.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_door | 11, 2.55, 1.9 | 3.5, 2.3, 9.5 | 66 | 12, 17.6, 21.5 | the room as you walk in: the bar's line of light, the stage, the dark over the tables |
| bar | 1.2, 2.65, 9.9 | 8.34, 2.4, 3.5 | 66 | 12, 21.5 | from behind the bar's end: the bar top, the tables, the front windows (the golden image saloon_night) |
| tables | 11.6, 2.55, 11.8 | 3, 2.2, 6.5 | 66 | 16, 21.5 | across the card tables under the chandelier to the bar; by day the side windows' sun behind you on the floor |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400; day: p50 12-26, dark 0.05-0.5, clipped 0-0.02

#### stair_hall

**What its light says:** A passage, dimmer than the bar room it leaves: one bracket lamp at the stair's foot, the stair climbing into dark; by day the side door's light across the floor.

**Every light and its source:**

- One wall bracket lamp at the stair's foot (KitLamp08), five till four, the barkeep's.
- By day: the side street's door (west, sun from 13:00), the yard door (north, sun most of the day when it stands open), the window over the stair (west).

**Sun and sky:** The side door (west) from 13:00; the stair's upper window (west) puts a patch on the stair wall in the afternoon.

**Haze and smoke:** What drifts in from the bar room.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_bar | 10.6, 2.55, 14 | 11.3, 2.3, 21 | 66 | 12, 21.5 | down the hall to the yard door, the stair on the left |
| back_door | 11.4, 2.55, 21.3 | 11, 3.2, 14.5 | 66 | 15, 21.5 | from the yard door: the stair up, the bar room's light through its door |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400; day: p50 12-26, dark 0.05-0.5, clipped 0-0.02

#### change_room

**What its light says:** A windowless back room: two small lamps and nothing else, the acts dressing in their pools; by day, with no lamp lit, near dark but for the doors.

**Every light and its source:**

- Two wall bracket lamps (KitLamp04 by the stage's steps, KitLamp05), five till four, lit by whoever goes on first.
- No window. By day only what comes through its door from the stair hall.

**Sun and sky:** None.

**Haze and smoke:** Lamp smoke; powder.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_door | 6.6, 2.55, 13.9 | 9.3, 2.2, 18.8 | 66 | 12, 21.5 | the room from its door |
| back | 9.5, 2.55, 19 | 6.6, 2.2, 14 | 66 | 12, 21.5 | back toward the stage's steps |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### kitchen

**What its light says:** A working room, the brightest small room in the house: the cook's lamp from before dawn, the yard window's sky all day.

**Every light and its source:**

- One hanging lamp (a flat wick under a tin shade) over the table, lit by the cook at five in the morning and out at ten at night.
- The yard window (north: the sun on it most of the day).

**Sun and sky:** North window: direct sun from 6:30 to 18:30 (the sun crosses the north sky), its patch on the floor through the middle of the day.

**Haze and smoke:** Steam and frying smoke over the stove at meal times.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_door | 6.5, 2.55, 19.9 | 9.4, 2.2, 21.5 | 66 | 12, 21.5 | the stove and the window |
| back | 9.6, 2.55, 20 | 6.6, 2.2, 21.4 | 66 | 12, 21.5 | the table under its lamp |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400; day: p50 12-26, dark 0.05-0.5, clipped 0-0.02

#### store_room

**What its light says:** Barrels in the dark: one lamp by the trap, lit only while the bar is open; by day a small east window's morning light.

**Every light and its source:**

- One hanging lamp (the barkeep's, five till eleven).
- A small yard-side window (east: morning sun) and the yard door (north).

**Sun and sky:** East window: direct sun from sunrise to 11:30. The yard door when it stands open.

**Haze and smoke:** Dust.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_bar | 5.6, 2.55, 13.9 | 0.8, 2, 20.5 | 66 | 9, 21.5 | the barrels, the window's morning patch |
| back | 0.6, 2.55, 21.3 | 5, 2, 14.5 | 66 | 9, 21.5 | back toward the bar's door |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400; day: p50 12-26, dark 0.05-0.5, clipped 0-0.02

#### cellar

**What its light says:** Black. Nobody keeps a lamp burning by the kegs: whoever goes down carries one, and the trap's square of light is all there is.

**Every light and its source:**

- No lamp of its own (the census: none). A lantern carried down; by day what falls through the open trap from the store room.

**Sun and sky:** None.

**Haze and smoke:** Damp.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_trap | 0.9, -0.5, 8.6 | 3.5, -1.2, 20 | 66 | 12, 21.5 | the cellar from under the trap: dark, not flat grey |
| back | 3.7, -0.5, 21 | 1, -1.2, 9 | 66 | 12, 21.5 | back toward the trap's light |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): night: dark 0.9-1.0; day: dark 0.8-1.0

#### dance_hall

**What its light says:** Payday night's room: a ring of small bracket lamps round the walls and the chandelier's glow coming up the well, dancers lit from the side and from below; by day an empty floor with the morning sun across it.

**Every light and its source:**

- Three small wall bracket lamps (KitLamp09 on the yard wall, KitLamp10 and KitLamp11 on the front wall), five till four.
- Two hanging lamps from the trusses' ties over the floor (dance_lamp_0, dance_lamp_1), five till four.
- The chandelier's light up the well from the bar room.
- By day: two glazed doors onto the balcony (south, sky only) and two yard-side windows (east: morning sun).

**Sun and sky:** East windows: direct sun from sunrise to 11:30, two long patches across the floor in the early morning.

**Haze and smoke:** The bar room's smoke rising up the well; the floor's dust on a dance night.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_hall | 3.7, 6.5, 12.6 | 3.7, 6.2, 1 | 66 | 9, 21.5 | down the floor to the balcony doors |
| across | 0.8, 6.5, 1 | 6.8, 6, 11 | 66 | 9, 21.5 | from the front corner across to the well and the chandelier |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400; day: p50 12-26, dark 0.05-0.5, clipped 0-0.02

#### card_room

**What its light says:** The faro bank's room over the corner: the richest light in the house, a shaded lamp low over each green cloth and the faces round it, the walls a stop or two down and the corners dark.

**Every light and its source:**

- Two hanging lamps under green dome shades, hung from the truss's tie over the faro bank and the card table (shaded_lamp_0, shaded_lamp_1), five till four: the gaming lamps, which had been left over the change room downstairs when the games moved up (#1917).
- One small wall bracket lamp on the dance hall's partition (KitLamp12), at a third like the house's other wall lamps, five till four.
- By day: a front window and a balcony door (south, sky only), a balcony door and a window on the side street (west: sun from 13:00).

**Sun and sky:** West window and door: direct sun from 13:00 to sundown, across the table by four.

**Haze and smoke:** Cigar smoke over the table, the thickest in the house.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_gallery | 8, 6.5, 5 | 11.8, 6, 1.2 | 66 | 16, 21.5 | the room from its door on the gallery |
| table | 12.2, 6.5, 0.7 | 8.5, 5.9, 4.5 | 66 | 16, 21.5 | from the corner back across the table |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400; day: p50 12-26, dark 0.05-0.5, clipped 0-0.02

#### gallery

**What its light says:** A place to watch from: its one lamp behind you, the lit tables below.

**Every light and its source:**

- One wall bracket lamp (KitLamp13), five till four.
- The chandelier, now below the rail: you look down on its wheel and the tables it lights.
- By day two side windows (west: sun from 13:00).

**Sun and sky:** West windows: afternoon sun across the gallery's floor and down into the well.

**Haze and smoke:** The well's smoke hangs at its height.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| along | 12.35, 6.5, 13 | 12, 6.2, 6 | 66 | 16, 21.5 | along the gallery to the card room's door |
| down | 12.35, 6.5, 7.6 | 9, 3.2, 9.6 | 66 | 16, 21.5 | over the rail: the chandelier and the tables under it |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400; day: p50 12-26, dark 0.05-0.5, clipped 0-0.02

#### upper_hall

**What its light says:** A corridor at night: two small lamps, doors in the dark between them, light under some.

**Every light and its source:**

- Two small wall bracket lamps on the rooms' wall (KitLamp14 between the first two rooms' doors, KitLamp15 toward the stair), five till four. The west one had been given the dance hall's front wall by mistake and stood on top of that room's lamp: the hall's west half was black.
- By day a window at the stair's end (west) and the outside stair's door (east).

**Sun and sky:** West window: afternoon. East door: morning, when it stands open.

**Haze and smoke:** None to speak of.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| west | 12.2, 6.5, 14.3 | 0.5, 6.3, 14.3 | 66 | 12, 21.5 | down the hall from the stair's head |
| east | 0.6, 6.5, 14.3 | 12.2, 6.3, 14.3 | 66 | 12, 21.5 | back from the outside stair's door |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400; day: p50 12-26, dark 0.05-0.5, clipped 0-0.02

#### office

**What its light says:** The owner's desk under one lamp, late: a pool on the papers, the rest of the room his own dark.

**Every light and its source:**

- One wall bracket lamp by the desk (KitLamp19), seven till eleven, the owner's.
- A yard window (north: sun most of the day).

**Sun and sky:** North window: direct sun 6:30 to 18:30.

**Haze and smoke:** His cigar.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_door | 9.2, 6.5, 15.7 | 11, 6, 21.3 | 66 | 12, 21.5 | the desk and the window |
| back | 11.1, 6.5, 21.4 | 9.2, 6, 15.8 | 66 | 12, 21.5 | from the window back to the door |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400; day: p50 12-26, dark 0.05-0.5, clipped 0-0.02

#### room_4

**What its light says:** A let room: a bed, a washstand, one lamp the lodger lights; by day the yard window's light on the bed.

**Every light and its source:**

- One wall bracket lamp (seven till eleven, the lodger's).
- A yard window (north: sun most of the day).

**Sun and sky:** North window: direct sun 6:30 to 18:30.

**Haze and smoke:** None.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_door | 6.29, 6.5, 15.7 | 8.14, 6, 21.3 | 66 | 12, 21.5 | the bed and the window |
| back | 8.14, 6.5, 21.4 | 6.29, 6, 15.8 | 66 | 12, 21.5 | from the window back to the door |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400; day: p50 12-26, dark 0.05-0.5, clipped 0-0.02

#### room_5

**What its light says:** A let room: a bed, a washstand, one lamp the lodger lights; by day the yard window's light on the bed.

**Every light and its source:**

- One wall bracket lamp (seven till eleven, the lodger's).
- A yard window (north: sun most of the day).

**Sun and sky:** North window: direct sun 6:30 to 18:30.

**Haze and smoke:** None.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_door | 3.4, 6.5, 15.7 | 5.25, 6, 21.3 | 66 | 12, 21.5 | the bed and the window |
| back | 5.25, 6.5, 21.4 | 3.4, 6, 15.8 | 66 | 12, 21.5 | from the window back to the door |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400; day: p50 12-26, dark 0.05-0.5, clipped 0-0.02

#### room_6

**What its light says:** A let room: a bed, a washstand, one lamp the lodger lights; by day the yard window's light on the bed.

**Every light and its source:**

- One wall bracket lamp (seven till eleven, the lodger's).
- A yard window (north: sun most of the day), and a second on the yard side (east: morning sun).

**Sun and sky:** North window: direct sun 6:30 to 18:30. East window: sunrise to 11:30.

**Haze and smoke:** None.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_door | 0.55, 6.5, 15.7 | 2.4, 6, 21.3 | 66 | 9, 21.5 | the bed and the window |
| back | 2.4, 6.5, 21.4 | 0.55, 6, 15.8 | 66 | 9, 21.5 | from the window back to the door |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400; day: p50 12-26, dark 0.05-0.5, clipped 0-0.02

#### The pass

Before (the GPU, `light-saloon-b1`, 59 renders): by night the card tables under the chandelier stood black (median 3.7%) and the card room at 4%, its one lamp lighting its own wall; the upper hall's west half black; the change room the brightest room in the house (22%).

Golden hour (17:36 from the door: median 48%, no darks). Two causes, found by turning things off in turn: every window's sky light stayed at noon's strength until dusk and flattened the room (now it falls with the sun: `RoomLight.sky_level`, the dial `day_window_low_sun`), and the house's lamps, lit at five, were drawn under the day's indoor exposure (now a lamp's drawn light is divided by what the eye opened: `OilLamp.eye`, set by RealLook). The low sun's streaks, long shadows and shafts carry the room, the rest in warm dark.

The chandelier hung at 2.75 m over the floor (the spec's `lamps.chandelier.y` 5.6 -> 3.7): 2 m over the card tables, which take eighteen times the light.

The two shaded gaming lamps moved from over the change room to the card room's tables, shadowed so the shade cuts the light above its rim; the card room's wall lamp at a third like the others, burning as late as the tables.

The upper hall's west lamp put on the hall's own wall (it stood in the dance hall on top of that room's lamp).

The stage's eight footlights at 0.38 of a lamp's each (0.55): they burnt the red drop to orange-white, the brightest thing in the room from the door.

An unlit lamp's glass chimney takes the room's light (`chimney_glass.gdshader`: it was unshaded, pale grey in a dark room).

The census counts every lamp in the building's tree (the hung lamps are dressing props, not in the building's own list) and puts a wall lamp in the room it stands in.

The blind critic, round 1 (eight pairs, before and after in an order it wasn't told): it chose the new render at golden hour and in every night view, and the older one at noon and at four, where the new frames had no cast shadows. The cause was the game's, not the room's: the viewport's shadow atlas holds 64 lights and 78 asked at noon (21 of the saloon's windows, 57 of its neighbours'), so the saloon's went without. Now a building's windows cast only with the eye in it or within 6 m (`RoomLightTuning.day_shadow_near`). From its list: the upper hall's two lamps 0.45 reaching 5 m ("the floor is not there" at 0.2); the footlights 0.16 and lit seven till two (the drop "a flat cream-orange, the largest and brightest thing in the room", burning from five with the curtain shut); the shafts' dust thinner with the sun low (`SunShaftTuning.low_sun_gain`: "a pink-gold haze over the left and middle, the black stove milky").

## Sources

