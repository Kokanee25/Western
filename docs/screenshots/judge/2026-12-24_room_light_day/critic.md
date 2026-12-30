# The blind critic: RoomLight by day and the bullet-hole shafts (the undertaker's showroom, #2163 piece 1)

Two rounds (the most a step gets), each a fresh agent shown only the look bible's README, a few of its pictures
and unlabelled stills drawn in software (lavapipe) in the valley at 15:00: X and Y the same view on main and on
this branch in an order it wasn't told, T the VoxelGI render of the same room (Sean's target on #2175), and the
hero frames (the showroom shuttered by day, then after a volley of 40 balls through its alley wall at 16:00).
It didn't run the game and was told nothing of what had changed.

**The key.** Round 2: X is main (before), Y is this branch (after), in all three views. Round 1's key is under
its report.

**The verdicts, round 2.** Hard patches: wide fails, bar passes, dark passes narrowly. Shaded wood: wide fails
narrowly, bar and dark pass. Y is the closer to T in all three views, "sure" each time. The hero frames fail on all
three counts: the shuttered room reads as an unlit render, the shafts as thin wires, the holes as pale blocks.

**What was done after round 2** (not judged again: two rounds is the limit, the rest is Sean's on the sheet):
the day bounce's cone made a true cosine about its surface (it was 82 degrees with a soft edge) and the landed
spot's disc made as an image (it was a gradient texture). A confirming render showed neither changes what the
critic named: the shape on the ceiling is the ceiling beam's shadow in the window's own light, the stepped shape on
the side wall is the show window's light grazing that wall (the shadow map's steps at a shallow angle), and the
flat rectangle is a spot cut by the small face it lands on. Left as they are, and named on Sean's sheet with
these: the holes' pale blocks (the carved hole's own cells seen against daylight: the structure's mesh,
gameplay's), the unlit lamp's glass showing pale in the dark (its shader is unshaded), the shuttered room with no
further adaptation of the eye, and that most holes pass no sun (a ball fired across the sun's line leaves a hole
the sun can't see through).

---

# Round 2


X and T came at 1280x720, Y at 960x540; compared at matched scale. Crops are in `crops/` (`_STRETCHED`, `_GAIN9`: altered, for inspection only). Numbers: luminance of 255.

## A. Day views

**Wide**
1. Hard patches. X: obvious. A spotlight-shaped arc on the back wall by the door, lit below, dark above (`wide_backwall.jpg`). Y: obvious, three places: the same arc, softer; a stair-stepped shape on the right wall by the window (`wide_Y_rightwall_patch_native.png`); a straight-edged polygon on the ceiling at frame top (`wide_Y_ceiling_patch_native.png`).
2. Shaded wood. X: black; the near coffin's side is a blank slab at 10 (`wide_coffin_shade.jpg`). Y: partly; that side is dark maroon with faint plank lines (15 against T's 80), its trestles near black.
3. Y is closer to T; sure. Its walls and ceiling outshine its floor, as in T.
4. X: floor grey, not brown (saturation 0.14 against T's 0.54), and lit even under the coffins. Y: near floor almost black (20). Both: blue-white bloom round door and shopfront (`wide_X_doorhalo_native.png`, `wide_Y_doorhalo_native.png`); dashed floor seams (`wide_Y_floorseams_native.png`).

Better: Y. Against T: (a) shaded faces get almost no bounce, so coffin side and trestles sink; (b) the three hard shapes, where T grades softly; (c) both side walls fall dark toward the camera (right: 53 against 171) and the window glow is cold where T's is warm.

**Bar**
1. X: obvious. A stair-stepped edge splits the door leaf into dark and light halves, with a stepped dark rectangle on the wall behind (`bar_leaf_zoom.jpg`, `bar_wall_top.jpg`). Y: slight; a soft dark band down the leaf.
2. X: keeps. Y: keeps (`bar_coffin.jpg`).
3. Y; sure.
4. X: grey floor brighter than the walls, lit under the coffin; blue floor in the far room (`bar_doorway_floor.jpg`); olive walls. Y: walls and door khaki, not cream. Both: no shadow where coffin and chair meet wall.

Better: Y. Against T: (a) no soft shadow behind and under the coffin; (b) the wall darkens upward (114 to 81) where T's brightens (149 to 170); the leaf is dim (55 to 83 against 133 to 162); (c) the far room is dim where T's glows and spills onto the passage floor.

**Dark**
1. X: obvious. Stepped rectangles on back and left walls; the ceiling's right half falls to black (`dark_backwall_STRETCHED.jpg`, `dark_leftwall_STRETCHED.jpg`, `dark_ceiling.jpg`). Y: slight; one straight shadow edge on the back wall beside the right door's header (`dark_Y_wall_specks_native.png`).
2. X: keeps. Y: keeps.
3. Y; sure.
4. X: floor pure grey (saturation 0.03), olive walls. Y: floor near black (17 against 35), khaki walls, white specks along the wall grooves.

Better: Y. Against T: (a) no soft shadow behind coffin and chair or in corners; (b) the ceiling brightens to the right (104 to 119) where T's darkens (127 to 89); (c) lower walls and door leaves are dim khaki (59 to 96) where T's are its brightest surfaces (123 to 162).

## B. The shuttered room

**1. `hero_1_shuttered.png`.** Dark enough (median 8). Three things are lit by nothing: the floor, faint grey with hard furniture shadows, striped board by board (`hero_1_shuttered_GAIN9.jpg`); a lamp chimney floating pale on a black wall (`hero1_lamp.png`); a white hairline along one floor seam (`hero1_floor_hairline.png`). Walls, ceiling and furniture are one flat value (10, 8, 7) with no shape; no chink shows at any board or door edge. It reads as an unlit render, not a dark room: not a film frame.

**2. `hero_2_after_volley.png`**, worst first.
- The shafts read as taut yellow wires: 2 to 3 px wide, hard-edged, evenly bright, cut off dead, no dust, no spread (`hero2_centre_shafts.png`).
- The holes read as pale blue-grey blocks with dark middles, up to 27 px tall, several times a ball's width (my estimate) (`hero2_holes_topmid.png`).
- Most holes have no shaft; two shafts start in mid-air (`hero2_left_shafts.png`).
- The spots are ragged orange-and-grey specks, some with no shaft (`hero2_holes_mid.png`, `hero2_floor_landing.png`).
- The room is no brighter anywhere.

Right: the shafts' warm tan and single vanishing point. Not a film frame.

**`hero_3_after_volley_close.png`**, worst first.
- The holes are saw-toothed cool-white blocks (`hero3_holes.png`).
- The long shaft is a flat tan ribbon, 10 to 12 px wide throughout; it dims sevenfold (177 to 24) and dies before the floor (`hero3_big_shaft_top.png`, `hero3_big_shaft_foot.png`).
- Short shafts are hairlines with beaded ends, some doubled (`hero3_short_shafts.png`).
- The one clear spot is a flat tan rectangle, dimmer than the holes, detached from its shaft (`hero3_landing_spot.png`).
- The chimney floats again; white hairlines on floor seams (`hero3_floor_hairlines.png`).

The two long shafts come nearest to sunlight. Not a film frame.

## C. Rules broken (Y in each view), worst first

- Wide: rule 1, blue-white bloom at door and window. Rule 11, coffin side, trestles and near floor lose their shapes. Rule 6, sun through a shopfront and no lit dust.
- Bar: rule 4, cream boards turned khaki. Rule 2, no deep shadow where furniture meets wall. Rule 12, dashed seams and stepped edges, not grain.
- Dark: rule 4, the same khaki. Rule 11, floor crushed near black. Rule 12, white wall specks.

## D. Verdicts

| | Hard patches | Shaded wood |
|---|---|---|
| wide (Y) | fail | fail, narrowly |
| bar (Y) | pass | pass |
| dark (Y) | pass, narrowly | pass |

| | Shuttered room | Shafts | Holes |
|---|---|---|---|
| hero | fail | fail | fail |

---

# Round 1

Its key: see the last lines. After it the floor probe's seam, the day's least fill, the cosine window cone, the
pinhole beams and the far wall found past what stands in a window were fixed; round 2 judged those.


Crops are in `crops/`. Panels in three-panel crops run X, Y, T.

## Wide: X is better
1. **Hard patches:** X obvious, Y obvious: a razor-edged diagonal curve on the back wall that T lacks (`wide_backwall.jpg`). Both also have a straight hard dark wedge at the foot of the near left wall (`wide_leftwall.jpg`).
2. **Shaded sides:** X black, Y black on the near coffin's side and end; the far coffin's end only partly keeps grain (`wide_coffins.jpg`).
3. **Closer to T:** X, fairly sure, mostly because of the door. The spread elsewhere is nearly the same.
4. **New faults:** Y's front door stands open or is missing where X and T show it shut, with a glare halo, an orange crescent on the leaf and a stray bright square in the curtain (`wide_door.jpg`). Check whether this is scene state rather than lighting.

## Bar: Y is better
1. **Hard patches:** X obvious: rectangular bands on the back wall and a vertical bar on the right door leaf (`bar_corner.jpg`, `bar_door.jpg`). Y slight.
2. **Shaded sides:** X keeps, Y keeps (coffin). The chair behind it is black in both.
3. **Closer to T:** Y, fairly sure.
4. **New faults:** Y has a pinkish left door leaf and a woven, screen-like grain on the walls. X has an olive-grey cast.

## Dark: X is better
1. **Hard patches:** Y obvious: a hard rectangular step across the right wall above the lamp. X slight (`dark_wall.jpg`). Both have a rectangular edge above the left door (`dark_top.jpg`).
2. **Shaded sides:** X keeps, Y keeps (coffin). The chair and table cloth are near black.
3. **Closer to T:** X, sure.
4. **New faults:** Y's ceiling and walls go dirty olive-grey. X looks flat and sourceless on the right wall.

## Biggest differences from T (better picture)
**Wide X**
1. Coffin sides are black; T has red-brown wood (`wide_coffins.jpg`).
2. The hard curved light edge (`wide_backwall.jpg`).
3. The near left partition is a dead dark slab; T lights it softly (`wide_leftwall.jpg`).

**Bar Y**
1. Door leaves are wrong: T has the left in shade and the right bright; Y is nearly the reverse (`bar_door.jpg`).
2. The floor is grey-blue and lifted; T's is dark, warm brown (`bar_door.jpg`).
3. There is no soft dense shadow round the coffin and chair back, so they look pasted on (`bar_corner.jpg`).

**Dark X**
1. The floor through the doorways is pale blue-grey; T's is dark warm (`dark_floor.jpg`).
2. No contact darkening behind the coffin (`dark_wall.jpg`).
3. No soft falloff into the wall and ceiling junctions; X grades broadly to the left instead (`dark_top.jpg`).

## Hero pair
**5. Shuttered:** Only partly. Walls and ceiling are dead black (about RGB 10,9,7), but the floor is evenly lit (about 91,88,87) by nothing. It reads as moonlight through a missing roof, not a shut room. Also wrong: a bright blue-white strip across the floor (`h1_strip.jpg`, also visible by day in `wide_floorstrip.jpg`), pale lines along wall and door bottoms, and no contact falloff (`h1_bright.jpg`). **This is the worst fault in the set.**

**6. After the volley:** There are shafts, but they read as drawn lines, or gold rods: one width, one brightness, hard edges, no dust, no soft spread (`h2_shafts.jpg`).
- Holes are square, blocky, cold blue-white glyphs, while the shafts are gold (`h2_holes.jpg`). This is obvious.
- Many holes have no shaft.
- Some shafts on the left start in blackness with no visible hole (`h2_left.jpg`); they may be hidden behind the partition, I cannot tell.
- Spots are tiny flecks that look like wood chips. Some have no shaft, and the shafts ending on the coffin leave no lit spot (`h2_spots.jpg`).

**Better:** round, warm, clipped-core holes with a little bloom; soft-edged shafts that widen slightly, with uneven density and drifting motes, fading along their length; a soft elliptical spot on whatever each one hits, throwing a little bounce; a shaft for every hole facing the sun.

## Furthest from the look bible
1. **Grey-blue and olive where umber should be:** floors everywhere (rule 2, `dark_floor.jpg`).
2. **Cold blue-white window glare:** washes the coffins and frames; highlights should be gold and roll off (rules 1 and 10, `wide_door.jpg`).
3. **Darks do not hold shapes:** black coffin sides and left corner in wide, beside flat even walls in bar and dark (rule 11 and "Never: flat even light", `wide_coffins.jpg`).

Round 1's key: {'wide': ('after', 'before'), 'bar': ('before', 'after'), 'dark': ('after', 'before')}
