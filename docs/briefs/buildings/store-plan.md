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
- Three bracket lamps with reflectors: two on the west wall (KitLamp00 in the front corner by the show window, KitLamp01 between the shelving and the post office's case), one on the east wall on the pier between its windows (KitLamp02); five till eleven. None stands behind shelving.
- Three hanging lamps over the floor: the east half's (hanging_lamp_0) over the aisle before the east shelves, casting shadows, at energy 2: that half's pool, on its counter, its floor and the shelves' fronts; the west half's two (hanging_lamp_1, _2) at energy 1, casting none. Lit after dark.

**Sun and sky:** East: the morning sun across the floor and the east counter until 11:30. Front: sky only.

**Haze and smoke:** Dust from sacks and the street door by day; the stove's smoke in winter. No tobacco haze to speak of.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_door | 9.6, 2.75, 3 | 14, 2.3, 10 | 66 | 10, 16, 22 | from the entry, past the end of the party wall, into the west half: the west wall's shelves and counter, the stove, the back wall |
| door_east | 7.1, 2.75, 3 | 2.6, 2.3, 10 | 66 | 10, 22 | from the entry into the east half: the party wall on the left, the shelves and counter, the east windows on the right |
| from_back | 15.8, 2.7, 10.2 | 2, 2.2, 1.5 | 66 | 10, 22 | from the back corner down the shop to the show windows and the east windows |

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

- The hatch by the east counter: by day the east windows' light falls down it and its stair, a pool on the flags and the posts in it.
- No lamp; whoever goes down carries one.

**Sun and sky:** None.

**Haze and smoke:** Cool, still air.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_front | 1, 0.2, 1 | 15, -0.6, 8.5 | 66 | 12 | down the cellar |
| from_back | 15.8, 0.2, 8.5 | 2, -0.6, 1 | 66 | 12 | back up it |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: dark 0.8-1.0

#### The pass

As it stood (software in the valley, 960x540; medians of the frame, and the first GPU round `light-five-2` measured the same): the shop was in its aim by day seen from its back (15.0%) and by night (5.7 to 11.1), and its picture was right: the show windows, the lit front floor, the counters dark against them. These were not. From the street door each half's back did not fall away (the west half 24.0, the east 29.9 with the morning sun); the bare rooms upstairs seen from their windows were pale flat walls (the loft 35.3, the sitting room 34.7; aims 4 to 22 and 12 to 26); the cellar, with no window and no lamp, was lit flat by the house's day fill (5.8, 67% dark; its aim is over 80% dark); and at night the east half's goods had one light, a wall lamp hung inside their shelving, which lit the wall behind the stock and left the tins black cut-outs.

The plan's shot from the door and both goldens stood in the street door looking into the end of the party wall (#1995: the shop is a double store, two halves joined by an arch, the wall starting 1.75 m behind the door). The shots are from the entry into each half now (`from_door` the west, `door_east` the east), and the goldens `inside_store_afternoon` and `inside_store_night` are the west half's.

One fill for the whole house: RoomLight's fill is a level for each probe, and the store's rooms above the cellar share one (0.51 at ten), so the shop, the storeroom and the rooms upstairs can only be set against each other through their windows' own light. The day: `light.window_day` 18 (was 26) with the windows' share of the fill 4.25 (`light.bounce.fill.window_gain`; the default 3.33), which holds the fill where it stood (0.504 for 0.508) and takes a third off the windows' own light. The shop from its back is as it was (15.0 to 14.0, 33% dark to 35%); from the door the west half 24.0 to 19.1 and the east 29.9 to 23.4, the back wall a step under the goods; the loft 35.3 to 28.6, the sitting room 34.7 to 29.9, the storeroom 22.2 to 19.5. The two rooms upstairs are still over their aims: bare cream boards under six and one windows; less fill would take the shop under its own (9.2 from its back at half the fill).

The cellar has its own fill (`light.cellar_fill` 0.03, as the undertaker's): 3.3 with 93% dark at noon, and what shows in it is the east windows' daylight down the hatch and its stair, a pool on the flags and the posts in it (the plan's own motive: the hatch's light only). With the cellar out of the house's box the same light fills less wall (x 1.13), which is why the windows' share is 4.25 and not 4.8.

The floor's seam, found by the blind critic's first round (it chose the old light in four day views for this alone): with a cellar fill the house's fill and the cellar's met 2 cm under the floor's top, the house's full only at the top's exact height, so boards resting a few mm low showed as grey planks, and where the floor has no cellar under it (the back of the shop, the storeroom) the joists and the boards' sides were in neither fill and took the sky's light, a row of pale dots down every gap. `SpecBuilding` now has the two meet in the middle of the boards, each full 5 mm from its face and overlapping by as much, and the cellar's fill covers the whole underfloor (RoomLight's zone for it stays the cellar: the probe's `fill_box`). The undertaker's, the other building with a cellar fill, takes the same.

The back door (the critic's 'glowing door', in both its sets): a plank door hung to open outward lies shut with its planks' inside face 2 mm inside the wall line, where the house's fill had not begun, so it took the sky's light: pale blue in a dim storeroom. With a cellar fill the house's box now runs to the wall lines, full from there in (the siding and the door's own outside face, 2 cm out, are still out of it); the door is a dark leaf with the sun at its edges. Buildings without a cellar fill still fade their fill in over the first 5 cm inside the line: an outward plank door there has the same fault (not changed here: every building's goldens would move).

The lamps. The seven wall lamps that cast no shadow have their light 20 cm off the wall (`flame`), as in saloon B, the barber's and the hotel: the sitting room's burnt a disc on its wall and a glow at the wall's foot, both gone. Two of the shop's three hung inside the shelving (at 1.7 m, where a unit stands against the wall): KitLamp00 is in the front corner by the west show window now (0.85 along the west wall, was 3.4; its reach 6 m, was 7: from the corner its last metre fell on the posts by the entry, the one place in the shop the night sky's cool light shows) and KitLamp02 in the east front corner (0.95, was 7.0; tried on the pier between the east windows, where it lit their panes amber). The east half's hanging lamp is over the customers' edge of the back east counter (x 3.0, z 7.2; was 4.6, 4.2, over the open floor), casting shadows in two halves at energy 1.4 (was 1, none): the half's pool, as the plan asks (a pool on each counter under its lamp), 2.4 m from the shelves' fronts and 3.6 from the bare back wall. The lamps' share of the fill is 3.1 (`light.bounce.fill.gain`; the default 4): with the lamps' light out from their walls and the cellar out of the house's box the night's fill had risen from 0.144 to 0.209 and the darks with it; it is 0.151. At ten at night: the west half from the door 11.1 to 10.5 (28% dark to 32%), the east half 7.2 to 6.9 (58% to 59%; its goods lit from the front now, not from behind), from its counter 5.7 to 7.7 (65% to 52%), the shop from its back 10.3 to 10.2. The hanging lamp's shadows, measured at energy 2 over the open floor: the render thread 2.45 ms from the shop's back (2.22 without), 1.3 ms from the door (1.4), the same draw calls; with shadows its light stays under the shop's ceiling (without, it lit the loft's walls through the floor). The loft's and the storeroom's lamps were tried with 10 m of reach, casting shadows and at 1.6 times (the storeroom from its stair 96% dark to 86%, at 516 more draw calls): left as they are, one lamp at the far end of a bare room.

The blind critic, two rounds, the limit (`docs/screenshots/judge/2026-12-26_light_store/critic.md`; twelve pairs, the old light and the new, in an order it wasn't told). Round 1: the day passes narrowly on the frames it chose, four of them the old light, all for the pale planks and dashed seams the cellar's fill had put on the floor; the night fails: no night light at any opening in either render, the loft at nine crushed in both. Round 2, after the floor, the door and the lamps out of the shelving: it chose the new light in nine of twelve (all three shop views by day, the loft, the sitting room and the storeroom; the shop from its back, the sitting room and the loft at night) and the old in three: the cellar (sure: the dark one "flat", the lit one "holds posts, floor and joists in warm dark"; round 1's critic had chosen the dark one), the west half at night (nearly identical: only the old kept "the cool moon edge on the near post") and the east half at night (leaning: the new "lights the bare back wall most" and "its window glows amber"). The day passes, narrowly; the night fails again on the night rule ("no night light through any window; the panes are brown murk"). The last two were answered after the round (the hanging lamp over its counter, the east lamp off the pier, the front lamp's reach, the lamps' share of the fill) and checked by measure in the critic's own boxes, not judged blind: the back wall L 90 to 55 and the shelves' top 33 to 50, the window 56 to 19, pixels cooler than neutral in the west half's view 2 to 2,515 (3,087 in the old light).

Left: no GPU round (the community cloud gave no card on the 25th: six tries); every frame is software, in the valley. For Sean's eye (#2250): the night's window light, as in the three before it; and the cellar, dark with the hatch's light only (the plan's, kept) or lit to read as it was (the two critics disagree). For gameplay: sky shows between the rafters at the plate upstairs (bright slots under the roof by day); the west half's two hanging lamps cast no shadow and light the loft through the floor. Not traced: at nine at night the house's lamps gave a quarter less fill than at eight and ten in two runs (one lamp not counted when the fill was taken).

## Sources

