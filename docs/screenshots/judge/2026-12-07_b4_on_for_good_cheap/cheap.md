# Cheap judge, 2026-12-07_b4_on_for_good_cheap

## a
- 1 Flat light: PASS (one wall lamp, real falloff into dark corners; blacks deep)
- 2 No atmosphere: FAIL (`440 250 200 200`, `a_lamp_cone.png`): the lamp has a glow halo on the wall but the room's air holds nothing; the light cone is a hard painted wedge on the plaster
- 3 Too clean: FAIL (`400 420 880 300`, `a_empty_floor.png`): floor is one even glossy red-brown from end to end, no scuffs, grit or wear lanes by the doors
- 4 Too straight: FAIL (`400 420 880 300`, `a_empty_floor.png`): dead-level floor, ruler-straight wall/floor and ceiling lines, joists evenly spaced
- 5 Floating objects: FAIL (`900 240 380 240`, `a_plain_wall_window.png`): wall meets floor with a clean seam and no contact darkening or dirt line
- 6 Repetition: PASS
- 7 Empty: FAIL (`400 420 880 300`, `a_empty_floor.png`): a large room with literally nothing in it: no furniture, no crate, no rag
- 8 Scale tells: PASS
- 9 Edges of the world: PASS (blue night beyond the windows reads fine at this size)
- 10 Stiff people: N/A
- **Verdict: cheap indie**
1. **An empty box** (tell 7, `400 420 880 300`): a big room with bare walls and floor; it reads as an unfinished level, not a place. Cause: dressing. Cheapest fix: put the room's furniture in (a cot, table, crates, a coat on a nail).
2. **Floor with no use on it** (tell 3, `400 420 880 300`): one saturated, even, varnished-looking red over the whole floor. Cause: material. Cheapest fix: desaturate it and add a dust/wear mask darker at the walls and lighter on the walking lanes.
3. **Lamp light as a sticker** (tell 2, `440 250 200 200`): the sconce throws a sharp white wedge and halo on the wall that looks painted on, with no light in the air. Cause: light. Cheapest fix: soften the cone into a real falloff and add a little volumetric haze around the lamp.
4. **No contact at the walls** (tell 5, `900 240 380 240`): walls meet the floor in a clean line, no shadow, no dirt. Cause: light. Cheapest fix: stronger AO / a grime band along the skirting.
5. **Everything ruled** (tell 4, `400 420 880 300`): level planks, square corners, even joists. Cause: geometry. Cheapest fix: small random sag and twist on the joists and a few raised or cupped boards.

## b
- 1 Flat light: FAIL (`380 100 520 300`, `b_even_walls.png`): the walls and ceiling are lit nearly evenly warm though the only sources are two small sconces and two hanging lamps; you can't tell what is lighting the far gable
- 2 No atmosphere: FAIL (`380 100 520 300`, `b_even_walls.png`): the hanging lamps and sconces glow, but the air between is clear; a lamplit hall like this wants haze
- 3 Too clean: FAIL (`80 440 1120 280`, `b_pew_rows.png`): pews are uniform matte black with no worn arms or seat polish; floor even
- 4 Too straight: FAIL (`80 440 1120 280`, `b_pew_rows.png`): pews perfectly aligned and spaced, symmetric aisle
- 5 Floating objects: PASS (pews sit dark on the floor)
- 6 Repetition: FAIL (`80 440 1120 280`, `b_pew_rows.png`): identical pews and identical windows mirrored left and right
- 7 Empty: PASS (a church; pulpit, hymn board, lamps)
- 8 Scale tells: PASS
- 9 Edges of the world: FAIL (`100 120 200 360`, `b_window_frame.png`): the window panes read as flat dark-grey smudged cards with no night outside; frames have a white blotchy painted edge
- 10 Stiff people: N/A
- **Verdict: good indie**
1. **Light from nowhere** (tell 1, `380 100 520 300`): the whole interior glows evenly orange; the little lamps don't explain it, so the night mood feels like a filter. Cause: light. Cheapest fix: drop the ambient fill so the lamps make pools and the corners go dark.
2. **Dead window panes** (tell 9, `100 120 200 360`): grey smeared panes with no sky, moon or reflection, and a blotchy white outline around frames. Cause: material. Cheapest fix: give the glass a dim night-sky view plus a faint reflection of the lamps.
3. **Clone pews** (tell 6, `80 440 1120 280`): eight identical black pews in perfect rows. Cause: geometry. Cheapest fix: tiny per-pew offsets/rotation and a worn-wood tint on arms and seat edges.
4. **No air** (tell 2, `380 100 520 300`): lamps don't bloom into smoke or haze. Cause: light. Cheapest fix: a light volumetric fog density so the hanging lamps get halos.
5. **Spotless** (tell 3, `80 440 1120 280`): no hymnals, no dust, no scuffed aisle. Cause: dressing. Cheapest fix: a few hymnals and hats on pews, a darker walked lane down the aisle.

## c
- 1 Flat light: PASS (sun through the windows lays shapes on the floor and pews)
- 2 No atmosphere: FAIL (`360 20 560 120`, `c_roof.png`): the sunlit hall has no dust in the shafts; light gaps in the roof are sharp white triangles
- 3 Too clean: FAIL (`0 430 1280 290`, `c_pews_clean.png`): pews are one flat pastel sage green, freshly-painted plastic look, no chips or wear; floor glossy
- 4 Too straight: FAIL (`0 430 1280 290`, `c_pews_clean.png`): exact rows, exact spacing, exact symmetry
- 5 Floating objects: PASS
- 6 Repetition: FAIL (`0 430 1280 290`, `c_pews_clean.png`): identical pews and windows, mirrored
- 7 Empty: PASS (a church)
- 8 Scale tells: PASS
- 9 Edges of the world: PASS (`1040 220 200 260`, `c_window_view.png`: plains and mountains outside read well)
- 10 Stiff people: N/A
- **Verdict: good indie**
1. **Toy-coloured pews** (tell 3, `0 430 1280 290`): smooth, even pastel green with a plastic sheen; the single loudest "game asset" note. Cause: material. Cheapest fix: a darker, desaturated paint with chipped edges showing wood and a grime ramp near the floor.
2. **Clone pews in perfect rows** (tell 6, `0 430 1280 290`): every pew the same model at the same spacing. Cause: geometry. Cheapest fix: per-pew jitter in position/angle and tint.
3. **Clear air in a sunlit room** (tell 2, `360 20 560 120`): no dust beams despite strong sun. Cause: light. Cheapest fix: light volumetric fog so the window shafts show.
4. **Floor too glossy** (tell 3, `0 430 1280 290`): the boards mirror the windows like polished laminate. Cause: material. Cheapest fix: raise roughness, add dust.
5. **Ruler-straight build** (tell 4, `0 430 1280 290`): walls, battens and trusses all perfect. Cause: geometry. Cheapest fix: slight variation in board widths and a few warped battens.

## d
- 1 Flat light: FAIL (`320 40 860 220`, `d_ceiling.png`): the ceiling and walls take a near-even fill; no source reads
- 2 No atmosphere: FAIL (`280 380 800 330`, `d_empty_lobby.png`): the back hall is as crisp as the front; no air
- 3 Too clean: FAIL (`0 0 340 720`, `d_plank_wall.png`): wall boards a uniform pale tan with scattered identical white dots; no wear at hand height
- 4 Too straight: FAIL (`320 40 860 220`, `d_ceiling.png`): ceiling boards ruled, dead level
- 5 Floating objects: PASS
- 6 Repetition: FAIL (`0 0 340 720`, `d_plank_wall.png`): the same plank texture on walls and ceiling, the knot speckle repeating
- 7 Empty: FAIL (`280 380 800 330`, `d_empty_lobby.png`): a hotel lobby with no desk, chairs, rug, spittoon or sign; just a staircase
- 8 Scale tells: FAIL (`0 0 340 720`, `d_plank_wall.png`): the near wall's boards are huge and blurry, like the texture is stretched or at the wrong scale for this distance
- 9 Edges of the world: PASS
- 10 Stiff people: N/A
- **Verdict: cheap indie**
1. **Empty lobby** (tell 7, `280 380 800 330`): bare floor and a staircase; nothing says a hotel. Cause: dressing. Cheapest fix: a front desk with register and key rack, two chairs and a rug.
2. **Smeared giant planks** (tell 8, `0 0 340 720`): the near wall's boards are wide, blurry and speckled with white dots like a low-res tile. Cause: material. Cheapest fix: correct the texture's scale/resolution and add per-board variation.
3. **Even fill everywhere** (tell 1, `320 40 860 220`): the ceiling glows as brightly as the walls with no visible source. Cause: light. Cheapest fix: cut ambient, let the doorway and a lamp do the lighting.
4. **One board texture for everything** (tell 6, `0 0 340 720`): wall and ceiling the same pale tan planks. Cause: material. Cheapest fix: a darker, aged ceiling stain distinct from the walls.
5. **No air down the hall** (tell 2, `280 380 800 330`): the far stair is as sharp as the near wall. Cause: light. Cheapest fix: a little interior fog and a brighter, bloomy back window.

## e
- 1 Flat light: FAIL (`636 400 324 140`, `e_blown_floor.png`): a hard yellow blown-out patch on the floor reads as a lighting bug, not sun
- 2 No atmosphere: PASS (a soft dim interior with gaps of light; acceptable)
- 3 Too clean: PASS (weathered grey boards, clutter on the table)
- 4 Too straight: PASS (the framing and shelving lean and vary)
- 5 Floating objects: PASS
- 6 Repetition: FAIL (`0 120 300 300`, `e_wall_tile.png`): the grey board texture is the same everywhere on walls, floor and gable
- 7 Empty: PASS (stove, table, bottles, coats, bedroll)
- 8 Scale tells: PASS
- 9 Edges of the world: PASS
- 10 Stiff people: N/A
- **Verdict: good indie**
1. **Blown floor patch** (tell 1, `636 400 324 140`): a flat bright yellow rectangle in the corner of the floor looks like a broken light. Cause: light. Cheapest fix: soften/attenuate that light or clamp its exposure.
2. **One wood for the whole shack** (tell 6, `0 120 300 300`): walls, floor and gable share one grey tile. Cause: material. Cheapest fix: a second, darker wood for the floor and rafters.
3. **Lantern too saturated** (tell 3, `340 180 160 160`, `e_red_lamp.png`): the red lantern is a bright toy red that pops against the dull room. Cause: material. Cheapest fix: dull and scuff the red paint.
4. **Walls slightly flat** (tell 1, `0 120 300 300`, `e_wall_tile.png`): the walls take an even grey fill without the lamp shaping them. Cause: light. Cheapest fix: lower ambient so the lamp on the table shapes the room.
5. **Dressing looks placed** (tell 7, `340 180 160 160`): bottles and lamp are neat in a row. Cause: dressing. Cheapest fix: knock a few over, add a plate and scraps.

## Ranking
From least to most cheap-looking: e, c, b, a, d
