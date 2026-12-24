# The general store (Main Street, north side): the lighting plan (#2163)

Written by `tools/props/building_plan.py store` from `tools/props/building_plans/store.json` and `config/buildings/store.json`: edit the JSON and re-run, never this file.

## The building

- **Keeper:** the storekeeper, his wife and two children, who live over the stock
- **Trade:** general store, grocer and the post office's pigeonholes
- **Grade:** the best-stocked building on the street: buff with green trim, two years old
- **Built / now:** 1880 / 1882
- **Lot:** the valley's lot `general_store`, north side of Main Street; its front faces south
- **Size:** None m wide by None m deep, two, over a goods cellar 

## The rooms

| Room | Level | Rect (x0, z0, x1, z1) m | Size m | Use |
| --- | --- | --- | --- | --- |
| shop | ground | 0.1, 0.1, 16.66, 10.75 | 16.56 x 10.65 | the long shop: a counter along each side, shelving to the ceiling, the stove, the scale, the post office pigeonholes; customers browse and queue, the storekeeper serves and writes his day-book |
| storeroom | ground | 0.1, 10.85, 16.66, 16.97 | 16.56 x 6.12 | stock and the back door; the stair up to the family's rooms |
| cellar | cellar | 0.5, 0.5, 16.26, 9 | 15.76 x 8.50 | the goods cellar: flour, salt pork, pickles, a keg of powder; its stair behind the east counter, its doors under the dock |
| loft | upper | 0.1, 0.1, 16.66, 10.75 | 16.56 x 10.65 | stock loft over the shop: cloth, boots, hardware; windows over Main Street |
| hall | upper | 1.5, 10.85, 16.66, 12.05 | 15.16 x 1.20 | the upper hall at the stair's head |
| room_1 | upper | 1.4, 12.15, 6.85, 16.97 | 5.45 x 4.82 | the storekeeper's and his wife's bedroom |
| room_2 | upper | 6.95, 12.15, 11.75, 16.97 | 4.80 x 4.82 | the family's sitting room and table |
| room_3 | upper | 11.85, 12.15, 16.66, 16.97 | 4.81 x 4.82 | the children's room, or a lodger's |

## The light, room by room

### The lights the building has (`tools/props/light_census.gd`, asked of the building itself)

The building's own dials (its spec's `light`): `window_day` 26.0, `day_fill` 0.55. Faces are the valley's compass; sun is when it stands in front of the opening (the game's sun: it crosses the north sky).

| Room | Lamps (how many, energy, reach m, lit) | Doors and windows (faces, size m, sun) |
| --- | --- | --- |
| shop | 2 x 1.5, 7 m, 17-23 h, shadows; 1 x 1.3, 6 m, 17-23 h | window SW 2.03 x 2.8, sun 17:00-19:30; window SE 2.03 x 2.8, sun 5:00-7:30; door S 1.22 x 3.3, no sun; window S 3.44 x 2.9, no sun; window S 3.44 x 2.9, no sun; window E 1 x 1.5, sun 5:00-11:30; window E 1 x 1.5, sun 5:00-11:30 |
| storeroom | 1 x 1.2, 6 m, 17-23 h | window E 1 x 1.4, sun 5:00-11:30; window E 0.9 x 1.4, sun 5:00-11:30; door N 1.07 x 2.13, sun 6:30-18:30; window N 0.9 x 1.3, sun 6:30-18:30; window N 0.9 x 1.3, sun 6:30-18:30 |
| cellar | **none** | **none** |
| loft | 1 x 1.2, 6 m, 17-23 h | window S 1 x 1.7, no sun; window S 1 x 1.7, no sun; window S 1 x 1.7, no sun; window E 0.9 x 1.5, sun 5:00-11:30; window E 0.9 x 1.5, sun 5:00-11:30; window E 0.9 x 1.5, sun 5:00-11:30 |
| hall | 1 x 1, 5 m, 17-23 h | **none** |
| room_1 | 1 x 1, 5 m, 17-23 h | window N 0.9 x 1.4, sun 6:30-18:30 |
| room_2 | 1 x 1, 5 m, 17-23 h | window N 0.9 x 1.4, sun 6:30-18:30 |
| room_3 | 1 x 1, 5 m, 17-23 h | window N 0.9 x 1.4, sun 6:30-18:30 |

### The lighting plan (#2163; `docs/briefs/cinematography.md` section 4)

**The building's light in a sentence:** a deep shop behind two big show windows: by day the goods nearest the glass are bright and everything behind them falls away down sixty feet of shelves into brown, the counters' ends and the hanging tinware catching what reaches them; by night three bracket lamps make three pools on the counters and the shelves between go dark. It is the brightest building on the street by day (the most glass), and should still fall to the saloon's level by its back wall. Every light is a lamp someone lit or a window.

Shots are building metres (x along the front, y up, z back); the rig renders each at each of its hours in the valley: `tools/lighting_bakeoff/bakeoff.gd -- --plan=tools/props/building_plans/store.json`.

#### shop

**What its light says:** By day the show windows' sky on the front third of the shop and the east windows' morning sun across the dry-goods counter; the stove and the post office's pigeonholes at the back in half-dark. By night a pool on each counter under its lamp, the hanging stock overhead only shapes.

**Every light and its source:**

- Two show windows, the recessed entry's angled lights and the door's glass (south: sky only, the game's sun crosses the north sky).
- Two east windows (direct sun 5:00 to 11:30).
- Three bracket lamps with reflectors: two on the west wall over the grocery counter (KitLamp00, KitLamp01), one on the east wall (KitLamp02); five till eleven.

**Sun and sky:** East: the morning sun across the floor and the east counter until 11:30. Front: sky only.

**Haze and smoke:** Dust from sacks and the street door by day; the stove's smoke in winter. No tobacco haze to speak of.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_door | 7, 2.7, 2 | 12.5, 2.3, 9.5 | 66 | 10, 16, 22 | just inside the door, off the posts' line: the grocery counter, the stove, the back wall |
| from_back | 15.8, 2.7, 10.2 | 2, 2.2, 1.5 | 66 | 10, 22 | from the back corner down the shop to the show windows and the east windows |
| east_counter | 0.8, 2.7, 10 | 14, 2.3, 2 | 66 | 16, 22 | from the east wall's back end across both counters to the west lamps |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 12-26, dark 0.05-0.5, clipped 0-0.02; night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### storeroom

**What its light says:** Stock in a working half-light: the back windows and door (on this side of the street they take the sun), crates and barrels as dark masses against them; one lamp by night.

**Every light and its source:**

- Two back windows and the back door (north: direct sun 6:30 to 18:30), an east window.
- One bracket lamp on the west wall (KitLamp03), five till eleven.

**Sun and sky:** North: sun on the floor by the back door through the day.

**Haze and smoke:** Dust.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_shop | 16, 2.7, 11.3 | 2, 2.2, 16.5 | 66 | 12, 21 | across the stock to the east window and the stair |
| from_stair | 0.7, 2.7, 16.5 | 15, 2.2, 11.5 | 66 | 12, 21 | back to the lamp and the shop's door |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 4-22, dark 0.1-0.8, clipped 0-0.02; night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### loft

**What its light says:** The stock loft over the shop: three small front windows and three east ones on bolts of cloth and boots; one lamp at night, rarely lit.

**Every light and its source:**

- Three front windows (south: sky only), three east windows (morning sun).
- One bracket lamp (KitLamp04), five till eleven.

**Sun and sky:** East: morning sun in three patches.

**Haze and smoke:** Dust and lint.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_back | 16, 6.6, 10.2 | 2, 6, 1 | 66 | 12, 21 | down the loft to the front and east windows |
| from_front | 0.7, 6.6, 0.7 | 15, 6, 10 | 66 | 12, 21 | from the front corner to the lamp |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 4-22, dark 0.1-0.8, clipped 0-0.02; night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### room_2

**What its light says:** The family's sitting room: a table under one lamp in the evening, the children's faces in it; by day the back window.

**Every light and its source:**

- One back window (north: direct sun 6:30 to 18:30).
- One bracket lamp (KitLamp07), five till eleven.

**Sun and sky:** North: sun on the table through the day.

**Haze and smoke:** None.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_door | 7.4, 6.6, 12.6 | 11, 6.1, 16.6 | 66 | 15, 20 | the table toward the window |
| from_window | 11.3, 6.6, 16.5 | 7.5, 6.1, 12.6 | 66 | 15, 20 | back to the door |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 12-26, dark 0.05-0.5, clipped 0-0.02; night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### cellar

**What its light says:** The goods cellar: no lamp, the hatch's light only; a keg of powder in the dark.

**Every light and its source:**

- No lamp; whoever goes down carries one.

**Sun and sky:** None.

**Haze and smoke:** Cool, still air.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_front | 1, 0.2, 1 | 15, -0.6, 8.5 | 66 | 12 | down the cellar |
| from_back | 15.8, 0.2, 8.5 | 2, -0.6, 1 | 66 | 12 | back up it |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: dark 0.8-1.0

## Sources

