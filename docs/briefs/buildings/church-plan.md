# The church (the rise north-west of town): the lighting plan (#2163)

Written by `tools/props/building_plan.py church` from `tools/props/building_plans/church.json` and `config/buildings/church.json`: edit the JSON and re-run, never this file.

## The building

- **Keeper:** the town's families; a circuit preacher on alternate Sundays
- **Trade:** a Protestant meeting house; the school on weekdays
- **Grade:** modest but proud: the one painted building in a town of raw boards
- **Built / now:** 1880 / 1882
- **Lot:** the valley's place `church`, on the rise north-west of town; its front faces south
- **Size:** None m wide by None m deep, one, open to the trusses, with a belfry over the porch 

## The rooms

| Room | Level | Rect (x0, z0, x1, z1) m | Size m | Use |
| --- | --- | --- | --- | --- |
| porch | ground | 2.535, -3.56, 5.995, 0 | 3.46 x 3.56 | the bell rope and the ladder to the belfry; where the families greet and the coffin waits |
| nave | ground | 0.1, 0.1, 8.43, 9.4 | 8.33 x 9.30 | services: twelve pews either side of the aisle, the stove in the corner; weddings and funerals; the school's classes |
| chancel | ground | 1.665, 9.5, 6.865, 13.29 | 5.20 x 3.79 | the preacher at the pulpit on the platform, the hymn board beside it, the altar rail across the front |

## The light, room by room

### The lights the building has (`tools/props/light_census.gd`, asked of the building itself)

The building's own dials (its spec's `light`): `window_day` 16.0, `day_fill` 0.22. Faces are the valley's compass; sun is when it stands in front of the opening (the game's sun: it crosses the north sky).

| Room | Lamps (how many, energy, reach m, lit) | Doors and windows (faces, size m, sun) |
| --- | --- | --- |
| porch | **none** | door S 1.5 x 3, no sun; window E 0.6 x 1.2, sun 5:00-11:30; window W 0.6 x 1.2, sun 13:00-19:30 |
| nave | 3 x 1.4, 7.5 m, 17-23 h | door S 1.5 x 2.7, no sun; window S 0.95 x 3.2, no sun; window S 0.95 x 3.2, no sun; window E 0.95 x 3.2, sun 5:00-11:30; window E 0.95 x 3.2, sun 5:00-11:30; window E 0.95 x 3.2, sun 5:00-11:30; window W 0.95 x 3.2, sun 13:00-19:30; window W 0.95 x 3.2, sun 13:00-19:30; window W 0.95 x 3.2, sun 13:00-19:30 |
| chancel | 1 x 1.6, 7 m, 17-23 h, shadows; 1 x 1.4, 6 m, 17-23 h | window N 0.92 x 2.85, sun 6:30-18:30 |
| outside (the walk) | **none** | window E 0.95 x 3.2, sun 5:00-11:30; window W 0.95 x 3.2, sun 13:00-19:30 |

### The lighting plan (#2163; `docs/briefs/cinematography.md` section 4)

**The building's light in a sentence:** white boards and clear glass: by day the tall side windows lay bars of sun across the pews (east in the morning, west in the afternoon) and the room is the brightest interior in the valley, plain and cool; the chancel window behind the pulpit faces the sun's side of the sky, so the preacher stands against light. By night three lamps hung from the trusses down the aisle and two at the chancel: pools on the pews' backs, the roof lost in the dark above. Every light is a lamp someone lit or a window.

Shots are building metres (x along the front, y up, z back); the rig renders each at each of its hours in the valley: `tools/lighting_bakeoff/bakeoff.gd -- --plan=tools/props/building_plans/church.json`.

#### nave

**What its light says:** By day bars of sun from the side lancets across the pews and the aisle, dust in them, the white walls carrying the light to the roof; at an evening service three hanging lamps over the aisle, the congregation's backs in their pools and the trusses dark.

**Every light and its source:**

- Six side lancets: three east (direct sun 5:00 to 11:30), three west (13:00 to sundown); the doors and two front windows (south: sky only).
- Three lamps hung on hooks from the trusses' ties over the aisle; five till eleven.

**Sun and sky:** East lancets' bars cross the pews in the morning, the west ones' in the afternoon; near noon neither.

**Haze and smoke:** Dust in the sun's bars; the stove's smoke in winter; lamp smoke under the trusses at a night service.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| aisle | 4.265, 2.4, 1 | 4.265, 2.6, 13 | 66 | 9, 14, 20 | from the doors down the aisle to the pulpit (the golden image church_nave) |
| from_pulpit | 4.3, 2.9, 9 | 4.3, 2.4, 0.5 | 66 | 14, 20 | the preacher's view: the pews, the doors |
| pews | 0.6, 2.55, 0.7 | 7.5, 2.2, 8.8 | 66 | 9, 16 | across the pews from the back corner, against the far lancets |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 14-34, dark 0.02-0.4, clipped 0-0.02; night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### chancel

**What its light says:** The platform: the pulpit and the hymn board against the back window's light by day; two lamps on the back wall at night, the preacher lit from behind and above.

**Every light and its source:**

- The back window (north: direct sun 6:30 to 18:30 in this valley), two side lancets.
- Two bracket lamps on the back wall (KitLamp00, KitLamp01), five till eleven.

**Sun and sky:** North: the back window's sun down onto the platform through the day.

**Haze and smoke:** As the nave's.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_nave_east | 2, 2.9, 9.8 | 5.8, 2.6, 13 | 66 | 14, 20 | the pulpit and the back window |
| from_back | 6.5, 2.9, 12.9 | 2.5, 2.4, 9.8 | 66 | 14, 20 | from the back wall out over the pews' end |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 12-26, dark 0.05-0.5, clipped 0-0.02; night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

## Sources

