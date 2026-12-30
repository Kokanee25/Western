# The doctor's (Main Street, north side): the lighting plan (#2163)

Written by `tools/props/building_plan.py doctor` from `tools/props/building_plans/doctor.json` and `config/buildings/doctor.json`: edit the JSON and re-run, never this file.

## The building

- **Keeper:** Doc, the town's physician and surgeon, a bachelor
- **Trade:** a doctor's office, surgery and dispensary; he lives in the back rooms
- **Grade:** a professional man's house: planed pine, painted white
- **Built / now:** 1880 / 1882
- **Lot:** the valley's lot `doctor`, north side of Main Street; its front faces south
- **Size:** None m wide by None m deep, one, with a storage loft 

## The rooms

| Room | Level | Rect (x0, z0, x1, z1) m | Size m | Use |
| --- | --- | --- | --- | --- |
| front_office | ground | 0.1, 0.1, 8.43, 3.76 | 8.33 x 3.66 | patients wait on the bench and chairs; his roll-top desk and books; the coal stove; the dispensary's hatch where drugs are sold |
| hall | ground | 4.1, 3.86, 5.32, 14.53 | 1.22 x 10.67 | from the front office to the back door: every room off it; a stretcher's straight way in and out; his bag and coat on pegs |
| surgery | ground | 0.1, 3.86, 4, 8.13 | 3.90 x 4.27 | examining and operating: the table in the east windows' light (a lamp held over it at night), the instrument cabinet, the washstand; the side door to the yard; the sick room through its door |
| dispensary | ground | 5.42, 3.86, 8.43, 8.13 | 3.01 x 4.27 | making up drugs: shelves of bottles to the ceiling, drawers, the counter and scales; the hatch to the front office |
| sick_room | ground | 0.1, 8.23, 4, 11.33 | 3.90 x 3.10 | two iron cots for patients kept overnight (the sheriff's first night; where you wake after you die, DESIGN.md section 3), a chair, a washstand |
| sitting_room | ground | 5.42, 8.23, 8.43, 11.33 | 3.01 x 3.10 | his sitting and dining room: a table, his chair, books |
| bedroom | ground | 0.1, 11.43, 4, 14.53 | 3.90 x 3.10 | his bed, a washstand, his trunk |
| kitchen | ground | 5.42, 11.43, 8.43, 14.53 | 3.01 x 3.10 | his cookstove, table, a dresser; boiling water for the surgery |
| loft | upper | 0.1, 0.1, 8.43, 14.53 | 8.33 x 14.43 | storage (crates of bottles, old journals); a place to shoot from: the front window over Main Street, the back door over the back lot; reached by the ladder outside or the hall's scuttle |

## The light, room by room

### The lights the building has (`tools/props/light_census.gd`, asked of the building itself)

The building's own dials (its spec's `light`): `window_day` 7.0, `day_fill` 0.1. Faces are the valley's compass; sun is when it stands in front of the opening (the game's sun: it crosses the north sky).

| Room | Lamps (how many, energy, reach m, lit) | Doors and windows (faces, size m, sun) |
| --- | --- | --- |
| front_office | 1 x 1.3, 6 m, 17-22 h, shadows; 1 x 1.2, 6 m, 17-22 h | door S 0.91 x 2.51, no sun; window S 1.52 x 2.13, no sun; window S 1.52 x 2.13, no sun; window E 0.76 x 1.52, sun 5:00-11:30; window W 0.76 x 1.52, sun 13:00-19:30 |
| hall | 1 x 1, 6 m, 17-5 h | door N 0.86 x 2.03, sun 6:30-18:30 |
| surgery | 1 x 1.6, 7 m, 17-23 h, shadows | window E 0.91 x 1.83, sun 5:00-11:30; window E 0.91 x 1.83, sun 5:00-11:30; door E 1.07 x 2.13, sun 5:00-11:30 |
| dispensary | 1 x 1.2, 6 m, 17-22 h | window W 0.91 x 0.76, sun 13:00-19:30 |
| sick_room | 1 x 0.9, 6 m, 17-5 h | window E 0.76 x 1.37, sun 5:00-11:30 |
| sitting_room | 1 x 1.2, 6 m, 17-23 h | window W 0.76 x 1.37, sun 13:00-19:30 |
| bedroom | 1 x 0.9, 6 m, 20-23 h | window N 0.76 x 1.37, sun 6:30-18:30; window E 0.76 x 1.37, sun 5:00-11:30 |
| kitchen | 1 x 1.2, 6 m, 17-21 h | window N 0.76 x 1.37, sun 6:30-18:30; window W 0.76 x 1.37, sun 13:00-19:30 |
| loft | **none** | window S 0.76 x 1.07, no sun; door N 0.76 x 1.98, sun 6:30-18:30 |

### The lighting plan (#2163; `docs/briefs/cinematography.md` section 4)

**The building's light in a sentence:** small rooms off one hall, each with one window and one lamp: the darkest house on the street by day, and meant to be (a careful man's rooms, blinds half down), except the surgery, built for its east windows' morning light on the table. By night each room is one pool, and three lamps never go out: the hall's two and the sick room's, turned low. Every light is a lamp someone lit or a window.

Shots are building metres (x along the front, y up, z back); the rig renders each at each of its hours in the valley: `tools/lighting_bakeoff/bakeoff.gd -- --plan=tools/props/building_plans/doctor.json`.

#### front_office

**What its light says:** Where patients wait: the front windows' sky on the bench and his roll-top desk by day; in the evening two lamps, one at each end, the middle of the room between them dimmer.

**Every light and its source:**

- Two front windows and the door's glass (south: sky only), a small window each end (east: morning sun; west: afternoon).
- Two bracket lamps, one on each end wall (KitLamp01, KitLamp02), five till ten.

**Sun and sky:** The end windows only: a small patch in the morning at the east end, in the afternoon at the west.

**Haze and smoke:** None.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_east | 0.6, 2.55, 3.4 | 7.5, 2.1, 0.6 | 66 | 10, 20 | the room toward the front windows and the desk |
| from_west | 7.9, 2.55, 0.6 | 1, 2.1, 3.4 | 66 | 10, 20 | back to the bench and the hall's door |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 26-40, dark 0.0-0.2, clipped 0-0.02; night: p50 6-22, dark 0.1-0.6, clipped 0-0.01, pool_over_median 4-400

#### surgery

**What its light says:** The one room built for light: the table stands in the east windows' morning sun, the instruments' steel bright on white cloth; at night his strongest lamp over the table, the rest of the room dark, a room you do not want to be in.

**Every light and its source:**

- Two east windows and the side door (direct sun 5:00 to 11:30).
- One bracket lamp by the table (KitLamp00, the strongest in the house), five till eleven.

**Sun and sky:** East: the morning sun on the table until 11:30.

**Haze and smoke:** None; carbolic steam is not drawn.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_hall_door | 3.6, 2.55, 4.2 | 0.4, 1.9, 7.5 | 66 | 9, 20 | the table in the windows' light |
| from_back | 3.6, 2.55, 7.8 | 0.5, 2, 4.3 | 66 | 9, 20 | the table from its foot, the lamp over it |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 20-34, dark 0.05-0.3, clipped 0-0.02; night: p50 8-18, dark 0.2-0.5, clipped 0-0.01, pool_over_median 4-400

#### hall

**What its light says:** The spine of the house, windowless but for the back door: dim by day, lit by what the rooms' doors let out; two small lamps burning all night, one toward each end, for a doctor who is called at three.

**Every light and its source:**

- The back door's glass (north).
- Two bracket lamps, one between the surgery's and the sick room's doors (KitLamp03), one between the sitting room's and the kitchen's, 3.6 m from the back door (KitLamp09); five in the evening till five in the morning.
- Borrowed light from every room's door.

**Sun and sky:** None.

**Haze and smoke:** None.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| to_back | 4.7, 2.55, 4.2 | 4.7, 2.3, 14.4 | 66 | 12, 22 | down the hall to the back door |
| to_front | 4.7, 2.55, 14.2 | 4.7, 2.3, 4 | 66 | 12, 22 | back up it to the front office |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 6-22, dark 0.1-0.6, clipped 0-0.02; night: p50 4-12, dark 0.3-0.7, clipped 0-0.01, pool_over_median 4-400

#### dispensary

**What its light says:** Shelves of bottles to the ceiling: the west window's afternoon sun through coloured glass; one lamp at night and a hundred small glints.

**Every light and its source:**

- One west window (direct sun 13:00 to sundown).
- One bracket lamp (KitLamp04), five till ten.

**Sun and sky:** West: from 13:00, across the bottles.

**Haze and smoke:** None.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_hall_door | 6.5, 2.55, 4.2 | 8.2, 2.3, 7.8 | 66 | 16, 20 | the shelves and the window, from beside the hatch (the hall door's leaf stands open where this stood) |
| from_back | 8, 2.55, 7.8 | 5.8, 2.2, 4.2 | 66 | 16, 20 | back to the hatch and the door |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 8-18, dark 0.15-0.55, clipped 0-0.02; night: p50 8-20, dark 0.1-0.45, clipped 0-0.01, pool_over_median 4-400

#### sick_room

**What its light says:** Two iron cots: a single east window by day; all night one lamp turned low (the weakest in the house), a face on a pillow at the edge of it.

**Every light and its source:**

- One east window (direct sun 5:00 to 11:30).
- One bracket lamp turned low (KitLamp05), five in the evening till five in the morning.

**Sun and sky:** East: morning sun across the nearer cot.

**Haze and smoke:** None.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_door | 3.7, 2.55, 11 | 0.4, 1.7, 9 | 66 | 9, 23 | the cots, the washstand and the window, and the surgery through its door (from the corner beyond the hall door's leaf) |
| from_window | 0.6, 2.55, 11 | 3.6, 1.9, 8.6 | 66 | 9, 23 | back to the door |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 20-40, dark 0.05-0.3, clipped 0-0.02; night: p50 4-12, dark 0.3-0.7, clipped 0-0.01, pool_over_median 4-400

#### sitting_room

**What its light says:** His own room: a table, his chair, books; the west window's late sun, then one lamp and a man reading.

**Every light and its source:**

- One west window (direct sun 13:00 to sundown).
- One bracket lamp (KitLamp06), five till eleven.

**Sun and sky:** West: from 13:00.

**Haze and smoke:** His pipe.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_door | 6.6, 2.55, 8.6 | 8.1, 2, 11 | 66 | 16, 21 | the chair and the table toward the window (past the door's open leaf) |
| from_window | 8, 2.55, 11 | 5.8, 2, 8.6 | 66 | 16, 21 | back to the door |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 12-22, dark 0.1-0.3, clipped 0-0.02; night: p50 8-20, dark 0.1-0.4, clipped 0-0.01, pool_over_median 4-400

#### The pass

As it stood (software in the valley, 960x540; medians of the frame). The front office by day (25.7 and 30.5%) and the surgery at nine (21.2 and 24.9) were right: the windows the key, the shade deep. These were not. The rooms of one window and the hall stood near black behind bright panes: the dispensary at four 4.9 and 7.2 with 84 and 59% of the frame near black, the hall at noon 5.6 with 66%, the sitting room 9.8 and 14.2. By lamplight the house was brighter than by day, and flat: the dispensary 20.5 and 28.3 with a tenth of the frame dark, the front office 26.4 from its east end; the house's fill was 0.29 at eight in the evening against 0.17 at noon. And three of the plan's shots stood in a doorway looking into the door's own open leaf.

The day: the windows' share of the house's fill is 9 (`light.bounce.fill.window_gain` in the spec; RoomLight's own is 3.33), which puts the fill at 0.45 at noon. The dispensary 4.9 to 9.7 and 7.2 to 13.9 (near black 84 to 43% and 59 to 23%), its shelves and counter to be read; the hall 5.6 to 8.8 toward the back door and 10.5 to 19.3 from it; the sitting room 9.8 to 16.1 and 14.2 to 16.7. The window is still each room's key. One fill serves the whole house (RoomLight's fill is a level for each probe, and a house has one), so the lit rooms rise with them: the front office 30.5 to 35.4 and 25.7 to 30.2, the surgery 21.2 to 25.7 and 24.9 to 28.7, the sick room 21.1 to 26.1 and 31.5 to 36.6. Tried and not taken: `light.window_day` 10 with it (the front office 42).

The night: every lamp at four fifths of its strength and reaching 4.5 m (the kit's 6; the surgery's was 7), and the eight that cast no shadow with their light 20 cm off the wall (`flame`), as in saloon B, the barber's, the hotel and the store. A lamp that casts no shadow lights through the partitions, and at 6 m each room's lamp was lighting the rooms round it: that, more than the lamps' strength, was the flatness. Now the dispensary is 10.9 and 15.1 (40% and 24% near black), the front office 8.6 and 17.9, the surgery 9.5 and 11.8, the sitting room 14.2 and 17.8, the sick room at eleven 9.2 and 9.9: each a pool at its lamp and dark beyond it, the room still to be read. The fill's share of the lamps' light stays RoomLight's 4: 2.2 was tried and took the hall from the back door to nine tenths near black.

The hall has two night lamps: KitLamp03 between the surgery's and the sick room's doors, where it was, and KitLamp09 between the sitting room's and the kitchen's, 3.6 m from the back door; both at 0.8, reaching 4.5 m, five in the evening till five in the morning. The hall is 10.7 m long, and with one lamp 3.2 m from its front end the view from the back door at ten was 4.0% with 90% of it near black, the bedroom's and kitchen's doors not to be found: that end had been lit through the partitions by the rooms' lamps. With two it is 8.1 with 49%, two pools down the hall and both near doors in them (to the back door 7.6). Tried and not taken: the one lamp reaching 9 m and casting a shadow, which was no brighter at the back door and cost that view 487 draw calls and 0.8 ms.

The cameras. Three shots stood in a hall doorway whose leaf opens into the room, and looked into the leaf: the dispensary's is from beside the hatch now, on its window, counter and shelves (`from_hall_door`); the sitting room's from past the leaf toward its window (`from_door`); the sick room's from the corner beyond the leaf, on the cots, the washstand, the window and the surgery through its door (`from_door`).

The blind critic (two rounds, the most; `docs/screenshots/judge/2026-12-26_light_doctor/critic.md`). Round 1, nineteen pairs: by lamplight it chose the pass in eight of nine (four sure: as it stood 'evenly bright cream with no dark anywhere', after 'a lit side and a dark side') and the house as it stood in one, sure: the hall from the back door, where 'the two near doors cannot be seen'. That was the hall's second lamp (above), and round 2 chose the two-lamp hall in both its views, sure from the back door. By day it chose the pass in the five views of the dim rooms (sure in the hall and the dispensary: as they stood 'flat black', 'loses the shelves, the back wall and the floor') and the house as it stood in the five views of the lit rooms, all leaning: with more fill the front office, the surgery and the sick room are 'paler and flatter'. Not fixed: one fill serves the house; readable comes first, so the fill stays. Its verdicts on the frames it chose: the day PASS, narrowly (the hall and the dispensary are still 'lit like dusk at noon and at four', their panes 'cold blue-white panels that do not light their rooms'); the night FAIL, as every building's: no cool light anywhere, 'the darks read as murk, not night' (Sean's: #2250, choice 2), though what the pass was for is met: 'lamp pools with real darkness round them, and nothing clips'.

Left, and whose. A room's own light: a fill for each room, and a window's light set by its room (the critic's first change for the day: warm light from the dispensary's own window), so the dim rooms can rise without paling the lit ones: RoomLight's, a piece of its own, with the cone's edge the church's critic named (here the oval of window light on the hall's wall at noon, through an open door). The night's cool light through the windows: Sean's (#2250, choice 2). For gameplay: the hall's back door, glazed in the spec, is a black slab at noon with daylight along its top and latch side (to check); a lamp that casts no shadow still lights through a partition within its reach. For art, to check: the dispensary's lower pane is brighter at night than the lamp beside it; in the surgery at nine the window wall is brighter from the room side than any sun patch on the table. No GPU round: every frame is software, in the valley.

## Sources

