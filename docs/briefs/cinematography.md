# Brief: the cinematographer's job (#2132, Sean 2026-12-21)

Every building is lit as a film would light it: from its own period sources, judged against the look bible
(`docs/concept/look-bible/`). This brief is step 0's research (the period's light in numbers, the
cinematographers' rules, Godot's budget for it), the rule every lighting decision follows, and what a
building's lighting plan and cinematography pass are. It's art's (the look audit, #2132).

## The rule: motivated lighting (Sean, 2026-12-21)

The best-looking light wins, as long as every light could plausibly come from something in 1882. The player
has to believe the source, not measure it. In order:

1. **The player can read the scene** (a man going for his gun by the bar is seen). Real kerosene levels are too
   dark to play: this is where the game bends.
2. **It looks its best by the look bible** (warm pools, deep shadows, haze in the light).
3. **Every light has a believable period source.** Non-negotiable.

**Allowed cheats (as film does):** a lamp brighter than a real wick; an extra lamp or lantern where the room
could have had one; window light a little stronger or better angled; a soft unseen fill on faces only where a
nearby window or lamp could explain it.
**Never:** a lit face with no source near it; cold or electric-looking light indoors; light that ignores the
time of day.

The period research (below) says what kinds of sources there were and roughly where; the look bible and the
cinematography pass decide how strong, and where one more goes.

## 1. The period's light, in numbers

Sources: Wikipedia's *Kerosene lamp*, *Candlepower*, *Lux*, *Color temperature*, *Argand lamp* (read
2026-12-21). One candlepower (CP) is 0.981 candela, 12.57 lumens; a source of N CP lights a surface d metres
off at about N/d² lux.

| Source | Light | Notes for 1882 |
|---|---|---|
| Candle | 1 CP, ~1,850 K | the unit itself (a spermaceti candle, the 1860 Gas Act); a sconce, a bedside, a chamberstick |
| Flat-wick kerosene lamp | 2 CP (1/4" wick) to 20 CP (1-1/2") | the common lamp: table, wall bracket, hanging lamp; "the lowest light output" |
| Duplex burner (two 1" flat wicks) | ~30 CP | on the market from 1865; the better parlour, hotel or saloon lamp |
| Central-draft round wick | 67-80 CP (1-1/4" to 1-1/2") | three to four times a flat wick; the Rochester-type is (as far as we know) 1884, after the slice: check a date before a plan names one |
| Argand oil lamp (1780) | 6-10 cd | the older round wick, "six or eight candles" (Jefferson, 1784) |
| Lantern (barn, street) | a small flat wick, a few CP (estimate) | carried, hung at a door or a post |
| Stove | a glow at the mica and the cracks, no useful light | a warm accent low in a room, never a key |
| Full moon | 0.05-0.3 lux | the night's whole light outside |
| End of civil twilight | 3.4 lux | |
| Sunrise or sunset, clear | ~400 lux | |
| Daylight, overcast / full / direct sun | 1,000 / 10,000-25,000 / 32,000-100,000 lux | |

Colour: a flame is ~1,850 K (candle; a kerosene flame much the same, no source fetched), the low sun the
same, daylight 5,500-6,500 K. So the lamps and the low sun are the same gold (bible rule 1), noon is not.

**How dark a lamplit room was.** A 20 CP lamp lights a table 1.2 m under it at ~14 lux, the floor 3 m off at ~2
lux; a 67 CP round wick the same table at ~46 lux. Today's living room is ~50 lux, an office 320-500. So an
1882 room by lamplight was a few lux to a few tens: about a tenth of ours, with the dark between the lamps
real. Daylight inside: a modest window gives a room a few percent of the sky's light (a rule of thumb, no
source fetched), so a shop by day is hundreds of lux by the window and a few tens at the back, with the window
far brighter than anything in the room.

**Windows.** Glass in a frontier town came by rail in panes (two-over-two and four-over-four sash, a shop's
larger lights); the store and the saloons had the biggest. A plan names its windows from the building's own
sources (the planner's `period sources`), not from here.

**What this means for the game.** We can't show 2 lux and 50,000 lux in one picture, and shouldn't: the eye
adapted, and the exposure (`real.exposure`, x1.05 by day to x1.4 by night, `real_light.json`) does the same.
What we keep is the **ratios**: the lamp's table against the room's far wall (10-30x in the period; at least
3 stops in a render), a window against the room it lights (10x and more), the moon's whole street against a
lamp's spill (the lamp the brighter by far, close to it).

## 2. The cinematographers' rules for period light

How films lit by (or as if by) candle, lamp and window light did it, in words (no stills copied):

- **Barry Lyndon** (1975, John Alcott): scenes shot entirely by candlelight, on f/0.7 lenses and the film pushed a
  stop; some interiors lit by lamps outside aimed through diffused windows. The source in frame is real; where it
  isn't enough, the light is added *where the source is* (the window), never from nowhere.
- **Days of Heaven** (1978, Néstor Almendros): much of it at magic hour (about twenty minutes a day), natural light
  after silent films; interiors "with light coming in from the outside" lit artificially to keep that intruding
  light constant. The window is the motivation; the strength is the film's choice.
- **McCabe & Mrs. Miller** (1971, Vilmos Zsigmond): the negative flashed (pre-fogged) and filters on the camera for
  a faded, antique look. A warning as much as a model: a flash lifts every black, which is the bible's "milky haze".
  Our lift is a touch in the grade (`grade.black`): neutral by day (#2301), toward umber at night.

The principles they share, which the pass holds every room to:

1. **Motivated sources:** every light comes from a lamp, a window, a door, the stove; the viewer could point at it.
2. **One key, almost no fill:** a room has a main light and its shadow side falls off to dark; the fill is what
   the room's own walls bounce back (RoomLight's bounce), not a second light.
3. **Faces found by the lamp:** a face is lit because it's near a lamp or a window; a man out of the light is a
   silhouette or a shape, and that's the drama.
4. **Haze to show the light:** smoke, dust and steam make the light's path visible (a shaft from a window, a glow
   round a lamp); thin, local and lit, never a grey wash.
5. **Practicals a little bright:** a lamp in frame reads hot (its glass and flame), its pool soft-edged.
6. **Silhouettes in doors and windows:** a bright opening behind a figure is a shape against light; don't fill it.
7. **Expose for the light, let the dark go:** the highlights roll off (rule 10) and the darks hold their shapes
   (rule 11); nothing pulled up to "see everything".

## 3. Godot's budget for it

Measured in this repo (render CPU, ms at Sean's 3.25 GHz core; perf_bench scales this workspace's by 0.65,
`src/debug/frame_budget.gd`). **The render budget is 4.0 ms of the 14 ms frame** (`config/frame_budget.tres`).

| Feature | Cost | Source |
|---|---|---|
| A shadowed lamp (cube, six passes) | ~0.7 ms; redraws its room's casters (~800 draws in the dance hall) | saloon_b README, barber-plan.md "Lighting audit" |
| The same lamp in two passes (`OilLamp.shadow_halves`) | ~0.25 ms | saloon_b README |
| Three hung lamps' shadows over saloon B's tables | ~0.9 ms (bar room 4.36 -> 3.49 without) | #1799 |
| Day-window shadow spots | night view 2.0 -> 3.2 ms | `room_light.gd` |
| Indoor sun dust (shafts' motes) | within noise (~570 draws) | #1665 |
| Moon shafts | ~0.04 ms | 2026-12-07 status |
| Smoke grid (simulation, worker threads) | ~0.9 ms a 29k-cell grid; drawn as one FogVolume a building, its draw not measured | 2026-10-06 status |
| Volumetric fog, SSAO, SSIL | not measured in render CPU (GPU-side work); on in every scene (`real_dials.json`) | - |
| RoomLight's refresh over the valley's lamps | ~1.5 ms when it runs (not every frame) | `room_light.gd` |

Where rooms stand: saloon B's bar room at night 4.36 ms, its gallery 4.60 (over, #1799); the barber's front
4.08-4.30, shop 3.08-3.17 (#2118); the undertaker's embalming shelves ~10 (2026-12-03 status); the hotel not measured
(the valley OOMs a 15 GB box under lavapipe: measure it on the GPU runner).

**So the budget allows, per room in view:** one or two shadowed lamps (halves where they hang), any number of
unshadowed lamps (each a light, not a pass), the shafts and dust freely, the fog as it is. Shadows are the cost;
the proposed cap (one shadowed lamp a working room, two in view, #2019's R4) is what the plans assume.

**Global (one setting for the whole valley):** the grade (`config/looks/grade_*.json`, `Settings.period_grade`),
the real look's light (`real_light.json`, `real_dials.json`: exposure, SSAO, SSIL, glow, volumetric fog), the
DayCycle's sun, moon, sky and fog (`config/day_cycle.tres`), RoomLight's rules (`config/room_light.tres`), the
shafts (`config/sun_shafts.tres`). **Per building:** its spec's `light` block (fill, `window_day`, `bounce`,
haze), its lamps (kind, place, energy, reach, shadows, lit hours) and the room's smoke sources. A dark fault
in every building is fixed globally; one building's is fixed in its spec.

## 4. A building's lighting plan and its cinematography pass

**The pipeline's rule from now on (Sean, 2026-12-21): a building is done only when it has its lighting plan and
its cinematography pass** (`docs/briefs/building-pipeline.md`, `docs/layout/the-building-planner.md`).

**The lighting plan** lives in the building's plan (`tools/props/building_plans/<name>.json`, written out by
`tools/props/building_plan.py`), a room at a time:
- **Lamps:** kind (candle, flat wick and its size, duplex, lantern, a chandelier's founts), where each hangs or
  stands, how many are lit at which hours, and who lights them (the keeper at dusk, the barkeep at opening).
- **Windows and doors:** which the sun comes through and when (the hour its patch reaches the floor), which the
  moon does at night.
- **Haze and smoke:** the stove, cigars and pipes, cooking, steam, gun smoke, the floor's dust: where and when.
- **Key shots:** two or three a room (camera, look at, hour), the frames the pass is judged at and the goldens lock.

**The cinematography pass** in the building lab (its `render_valley.gd` / `render_frame.gd` views are the tool):
the building lit to its plan at dawn, noon, dusk and night, the haze and smoke tuned, judged against the look
bible (a blind critic given the twelve rules, the period pictures and the shots), its key shots' golden images
locked, the render budget stated for each room.

## 5. How a render is checked against it (the audit's measures)

On a 1280x720 render in the game's grade: the luma's 5th and 50th percentiles (darks that are dark, not grey),
the share of the frame under 0.08 (real darkness), the darks' hue (neutral to a little cool by day, #2301; umber by lamp, olive-black under
the moon), the clipped share over 0.98 (rule 10: near none), and for a lamplit room the ratio between the
brightest pool and the room's median (at least 8x, 3 stops). The numbers guide; the critic and Sean decide.
