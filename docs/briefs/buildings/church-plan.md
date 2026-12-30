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

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 24-42, dark 0.0-0.2, clipped 0-0.02; night: p50 6-16, dark 0.2-0.6, clipped 0-0.01, pool_over_median 8-400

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

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 28-50, dark 0.0-0.2, clipped 0-0.02; night: p50 10-22, dark 0.1-0.5, clipped 0-0.01, pool_over_median 8-400

#### The pass

The pass changes nothing in the church: it was shot, a dimmer church was tried, and the blind critic chose the church as it stood. As it stands (software in the valley, 960x540; medians of the frame): by day the nave 29 to 40% and the platform's back wall 47 from the nave, 34 from its back; at an evening service the nave 11.6 and 13.3 with about a third of the frame near black, the platform 19.2 and 15.3 with a sixth.

The trial, not taken: `light.window_day` 10 for 16, which put the nave at 20 to 30 and the platform's back at 24 and 36 (the plan's first aims, written before any frame was judged: 14 to 34 and 12 to 26); and the platform's two lamps at 1.15 and 1.0 for 1.6 and 1.4, the one that casts no shadow with its light 20 cm off the wall. Whitewash in a room of eleven windows is pale, and a step darker it reads as khaki, not as shade. The aims above are now the judged church's.

Also tried and not taken: a softer edge on the windows' cones (`day_window_angle_attenuation` 0.7 and 0.5 for 1). The curved edge of a window's light on the next wall stays and the room is a quarter and a half brighter: the engine's profile is 1 - rim^e, which has a slope at the rim for every e, and under 1 it gathers the light to the cone's axis. The edge is the cone's own: tilted down 31 degrees at these tall windows it is 63 degrees wide, so a window's light begins on the next wall about 1.2 m from the corner. RoomLight's, a piece of its own (it moves every daylight view indoors).

The moon. The rig and the game have the real 1882 sky by the date (#1832): on the first night (24 June) the moon is a half moon low in the west with a sixth of a full moon's light, and each of the church's windows gives 1.15 (RoomLight's units; by day 6.1). On the night of the full moon (30 June, the moon an hour up in the east at eight) each gives 5.5: the east lancets throw shafts across the nave and their shapes onto the west wall, the nave goes from 11.6 to 16.8 and the platform from 19.2 to 30.7 with none of the frame near black. In a room of eleven tall windows the moon is the key light and the lamps' gold is lost.

The blind critic (one round, fifteen pairs in an order it wasn't told: seven by day, four at eight in the evening on the first night, the same four on the night of the full moon; `docs/screenshots/judge/2026-12-26_light_church/critic.md`): it chose the church as it stood in fourteen of the fifteen. By day it was sure in three (the dimmed whitewash 'reads khaki': shaded wall L 87 against 123) and leaning in three; only across the pews at nine did it lean to the dimmer room (the wall there was 162, 'flatter'). By night it leaned to the stronger platform lamps in six and found two pairs nearly the same. So nothing in the trial is taken. Its verdicts on the frames it chose: the day PASS ('warm highlights', 'deep brown-black shadows', 'dust in the air the colour of the sun' all met; first change the hard, compass-drawn edge of the windows' light on the walls); the first night FAIL (no cool light at all: the panes brown, 'murk, not night'; and the nave's lamps throw no pools: even walls, flat black pews); the full moon's night FAIL (the moon's haze leads the picture: the hazed east wall L 135, the lamplit west wall 94, the blacks lifted to grey).

Left, and whose. The window cones' edge: RoomLight's (above). The night's cool light through the windows and the full moon's strength indoors: Sean's (#2250, choices 2 and 8; the church is the plainest case of both). The nave's pools: its three lamps hang on one-metre chains from ties 4.35 m over the floor, so their light is 3.7 m up and falls evenly on walls 4.3 m away; a church's lamps hung on long chains or rods at seven or eight feet, where the pews under a lamp would take three and a half times the light the walls do (1.7 times now). That is a longer hanging for the kit's lamp (the prop lab's) and the spec's `hang` (gameplay's). The slots of sky between the rafters along the rake and at the wall heads: gameplay's. No GPU round (none asked for): every frame is software, in the valley.

## Sources

