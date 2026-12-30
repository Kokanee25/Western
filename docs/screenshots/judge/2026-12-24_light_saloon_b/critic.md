# Saloon B's lighting pass (#2163): the blind critic

One critic, blind: pairs of the same view before and after the pass, as A and B in an order it wasn't told,
with the look bible (`docs/concept/look-bible/`) and nothing about what changed. It names the closer of each
pair, judges the chosen ones against the bible's lines, lists the five worst faults and gives a verdict.

## Round 1 (2026-12-24, eight pairs)

Before: the GPU's frames of the plan's shots as the building stood (`light-saloon-b1`). After: software frames
of the first pass (no GPU could be had that morning). The key, kept from the critic: the new render was B in
views 1, 2, 4 and 8, and A in views 3, 5, 6 and 7.

So it chose **the new render** at 17:36 and in every night view (3, 4, 5, 6, 8; 7's two frames turned out not
to be the same camera), and **the older one at noon and at four** (1 leaning, 2 sure), where the new frames
had no cast shadows.

## 1. Which is closer to the bible, per view

| View | Pick | How sure | Why |
|---|---|---|---|
| 1 noon, from the street door | **A** | leaning | The two are nearly the same picture. In A the post, the chairs and the stove at right throw soft shadows away from the door side (floor right of the post at 765-830, 425-465 is luma 77 against 88 in B), so the light has a direction; in B that floor is shadowless and the under-gallery ceiling is lifted. Both are a mid-brown room with no bright source and no real dark. |
| 2 four o'clock, across the card tables | **A** | sure | A reads as a room lit from its windows on the right: bright cream panes at (640,250), the floor falling to deep brown under the stair, the stage recess and bar in umber dark, a soft sun-coloured shaft at (590,150) ending in a lit patch on the floor. B is the same room filled flat: the stair's underside evenly bright grey-tan, chairs with no shadows, the stringer near white. |
| 3 17:36, from the street door | **A** | sure | A has low sun coming in from the left, long shadows of the chairs, post and stove raked across the floor, pale gold patches, the bar side in warm brown. B is a warm milk over everything: mean luma 126, the black stove washed to beige, the bartender and the curtain bleached out, no shadow anywhere. |
| 4 night, from the street door | **B** | sure | In B the wheel chandelier hangs in the well with five flames and makes a real pool: the stair treads, the left wall and the left-hand tables can be read (stairs luma 36 against 22). In A the same wheel glows up among the ceiling beams, lights only the top of the wall, and the stair side is lost. The rest is the same: gold lanterns under the gallery, the bar lamp on the bartender, a dark floor. |
| 5 night, across the card tables | **A** | sure | A: the wheel chandelier at (585,100) lights the near table's green baize and the boards round it (table top luma 33), the crowd sits in a second pool under the gallery lanterns, the stair underside is dark but boarded. B: the whole foreground is a black cut-out (table top luma 13, floor 9); 63% of the frame is under luma 12. |
| 6 card room upstairs, night | **A** | sure | A: two shaded hanging lamps over the tables and a wall sconce; amber walls with the shades' cut-off line near the ceiling, green baize readable, door and floor dark. B: the sconce alone; the round table and the left half of the room are black, and the strongest thing after the sconce is a grey-blue beam through the door. |
| 7 down into the well, night | **A** | leaning | Not the same camera (above). A is the view named: a gold pool in the well (tables, players, the chandelier ring at 500,260) seen through dark balusters over a dark gallery floor. B shows a lit gallery, a cool shaft from a left-hand window at (190,140) and a post. Both are in keeping; A answers the brief. |
| 8 upstairs hall looking west, night | **B** | leaning | B has a second sconce down the hall at (445,243), so there are two gold pools with dark between them and the hall's end door can be found; in A the hall beyond the first lamp is a black hole. Both are very dark. |


## 3. The five biggest faults in the chosen versions

1. **The upstairs hall is black.** View 8 (B), the floor at about (450,430) and the near wall at (120,300).
   More than half the frame is within five levels of black; the floor a player walks on cannot be seen.
   Cause, as far as the picture shows: each sconce lights a patch of its own wall some 60 px across and
   nothing reaches the floor or the opposite wall; the wall across the well is at luma 75 and none of that
   comes back into the hall. `crops/1_dark_hall.jpg` (as rendered, and lifted to show what is lost).
2. **The stage curtain burns like a furnace door.** View 4 (B) at (390,265); the same in view 5 (A) at
   (270,240), view 7 (A) at (495,180) and view 3 (A) at (390,250). It is the largest and brightest light
   in the bar room, its lower half a flat cream-orange, its glow over the heads of the men in front. The
   source is the footlight row at the stage lip, which is believable; the level is not, against a
   five-flame chandelier, and the cloth loses its red where it is lit. `crops/2_curtain_furnace.jpg`.
3. **At 17:36 there is no dark.** View 3 (A), the stove at (590,365), the stair and left wall at (100,280).
   A pink-gold haze covers the left and middle of the room, not only where the beams cross; the black
   iron stove goes milky brown, the stair goes pale, and large white flecks of dust float over it
   (for example (305,268), (534,340) and (679,420)). The long shadows survive but the "warm dark" does not. It looks
   like the beams' haze plus the house lamps on top. `crops/3_sunset_wash.jpg`.
4. **Noon is flat and has no source.** View 1 (A), the whole frame; see the floor at (480,480) and the
   curtain at (390,245). A mid-brown room between luma 23 and 150: no sun patch, no bright window or glass,
   no dark wood near black, only faint soft shade from the door side. The one strong thing is the curtain,
   an evenly bright, saturated red (folds to (219,131,118)) in the dimmest bay, which reads as lit from
   inside. `crops/4_flat_noon.jpg`.
5. **The card room spends its range at both ends.** View 6 (A), the sconce halo at (655,182) and the floor
   at (480,470). A blank cream disc on the wall above, a black floor below, and the light on the walls
   rather than on the tables the lamps hang over. The pale wallpaper takes the light and the dark boards
   give none back. `crops/5_sconce_halo_black_floor.jpg`.

Smaller, in passing: the hard slivers of sun in view 2 (A) across the newel post at (728,497) and
along the floor; lamps burning in the back bar by day (view 1 at (854,245), view 2 at (243,246));
the cold smudge in view 8 (B) at (530,525).


## 5. Overall verdict

**PASS, narrowly by day.**

By day (views 1 to 3) it passes without distinction. Four o'clock is the best of the three: window light
from one side, deep brown shade, a sun-coloured shaft, nothing clipped. Noon breaks no rule outright but
has neither the bright windows nor the near-black wood of the bible's own bar room, and comes close to
"flat even light". At 17:36 the low sun, the long shadows and the gold are right, but the haze takes away
the warm dark that line 5 asks for and the curtain is lit harder than the sun. No "never" is committed in
the chosen frames; in the frames not chosen, view 2 B is flat even light and view 3 B is a warm milky
haze over the whole room, and either would fail. By night (views 4 to 8) the bar room passes clearly:
gold lamps, pools at the chandelier, the lanterns and the bar, brown-black darkness that keeps its
shapes, cool only in the window panes, and every lit thing has its lamp. The card room passes with its
walls over-lit and its floor black. The upstairs hall is the weak place and passes only narrowly: the
darkness is right in kind and too much in amount. The standing fault through dusk and night is the stage
curtain, which out-shines every lamp in the house.


### What was done about it

- **Noon and four o'clock chosen from the older render (no cast shadows in the new).** Not the room's fault but
  the game's: the viewport's shadow atlas holds 64 lights, and at noon 78 asked (21 of the saloon's windows, 57
  of its neighbours'), so the saloon's went without. A building's windows now cast only with the eye in it or
  near it, the nearest building first and no more than fit (`RoomLight.shadow_set`).
- **1, the upper hall black:** its two lamps 0.45 reaching 5 m (0.2), their light 0.2 m out from the reflector.
- **2, the curtain a furnace door:** the footlights 0.16 of a lamp each (0.38) and lit seven till two; and the
  cloth's colour was being read as linear, three times too bright (`DrawCurtain`), which was also fault 4's
  "lit from inside" at noon.
- **3, no dark at 17:36:** the shafts' dust and motes halve toward the horizon (`SunShaftTuning.low_sun_gain`);
  the sun's own patches keep their strength.
- **5, the card room's light on its walls:** the two gaming lamps' light stood over their shades (a dressing
  lamp's `light` is its foot; the light burns 0.22 m over it), so the shade's shadow fell round the table and the
  walls were lit to the ceiling. It is under the dome now. The sconce's light 0.2 m out from its reflector.
- **"Lamps burning in the back bar by day":** an unlit chimney's glass was drawn unshaded; it takes the room's
  light now.
- Left for Sean's sheet: noon from the door is front-lit and plain (fault 4's other half).

## Round 2 (2026-12-24, eight pairs, the final round: the GPU's frames)

Before: `light-saloon-b1` again. After: the GPU's frames of the pass as it stood after round 1's fixes
(`light-saloon-b5`, and `light-saloon-b7` for the card room). The key, kept from the critic: the new render was
A in views 1, 2 and 6, and B in views 3, 4, 5, 7 and 8.

So it chose **the new render in seven views of eight** (2 and 6 leaning; 3, 4, 5, 7 and 8 sure) and found **no
difference at noon** (view 1: the older "by a hair", for its darker curtain).

| View | Pick | How sure | Which that is |
|---|---|---|---|
| 1 bar room from the street door, noon | none (B by a hair) | no difference | the older |
| 2 across the card tables, 16:00 | A | leaning | **the new** |
| 3 from the street door, 17:36 | B | sure | **the new** |
| 4 from the street door, 21:30 | B | sure | **the new** |
| 5 across the card tables, 21:30 | B | sure | **the new** |
| 6 the card room, 21:30 | A | leaning | **the new** |
| 7 the upstairs hall looking west, 21:30 | B | sure | **the new** |
| 8 the card room from the gallery, 21:30 | B | sure | **the new** |

### The verdict

**Day (views 1 to 3): PASS, narrowly.** "Warm light, umber darks, a tan shaft tied to the floor at 16:00 and
hard low sun with long shadows at 17:36; the marks against are the curtain's red, the sparkling walls, clipped
motes and a small blue-grey glare at one window."

**Night (views 4 to 8): FAIL.** "The bar room and the hall have their lamp pools and their dark, but not one of
the five views has the cool moonlight the night rule requires, so the dark is murk; the card room adds lamps
drawn as blank discs and a ruled shadow line."

**Nevers.** One committed: the card room's hanging lamps "electric-looking in form, though warm in colour". Two
on the edge: clipped highlights (the lamp discs, a handful of motes and footlights) and crushed blacks (the
hall's ceiling). Not committed: milky haze, grey or white sunbeams, flat even light, a single-colour filter,
posterising, teal-and-orange, a lit face without a source, light that ignores the hour. (The older render of
view 3 does commit milky haze.)

### The five biggest faults in the chosen versions

1. **The card room's hanging lamps are flat cream discs, not lamps** (views 6 and 8): "no flame, chimney, oil
   font or shade is drawn: seen from below, a kerosene lamp shows its font dark against the light; these show
   an even glowing dish, which is how an electric pendant with a diffuser looks"; two ceiling panels above them
   paper white. `crops2/fault1_card_room_lamp_discs.jpg`.
2. **No night in the night interiors** (views 4 to 8): cool pixels 3, 0, 18, 0 and 0; the windows in view are
   brown; 41 to 67% of each frame lies under luma 16, where the bible's two Remington nights keep 2 and 3%.
   "Likely cause: moon and sky light far weaker than the lamps, or shut out at the glass; in 8 the lamps drown
   a shaft that the same window gives in the other version." `crops2/fault2_no_moonlight_brown_windows.jpg`.
3. **A ruled shadow line round the card room** (views 6 and 8): the wall's luma jumps from 22 to 82 across one
   hard edge; "a stencil, not a pool with dark round it". `crops2/fault3_hard_shade_line.jpg`.
4. **The stage curtain is the one screen-saturated colour in every bar-room frame**: (123,15,14), saturation
   0.89, in view 2; the footlight boxes at its foot clip in view 4. `crops2/fault4_curtain_saturated_red.jpg`.
5. **The painted walls sparkle**: pale flecks 25 or more levels over the wall round them on 3.5% of the wall at
   17:36, 3.0% at noon, 1.9% at night; "chipped-paint flecks in the wall's surface, lighter and shinier than
   the paint, aliasing under direct light". `crops2/fault5_wall_flecks_noise.jpg`.

Smaller: dust motes clipped near white at 17:36; a blue-grey glare at one window at four; the low sun tan
rather than gold; the wall lamps' cores flat (about 500 px each); the hall's ceiling without shape.

Where the older render was better: view 8 before is "the only render of the sixteen with cool light worth the
name" (a moon shaft from the right window, warm on the left wall and cool on the right kept apart); view 6
before is the night rule as written (one warm pool, a moon shaft through the doorway, real dark round both);
view 2 before has the stronger sun shaft; view 1 before the deeper curtain.

### What was done about it

No third round is allowed (CLAUDE.md: never more than two, then Sean), so what follows is unjudged; the frames
after it are in the PR, and what is left is on Sean's sheet.

- **1, the lamps as discs:** with the light under the dome (round 1's fix) the dome's white inside stood
  centimetres from a point light and burnt flat, hiding the chimney. A dressing lamp can now name the meshes its
  own light leaves alone (`unlit`: the two gaming lamps' `ShadeInner`); they still cast its shadow and take
  every other light, and the chimney's glow is what shows. The card room from the gallery as merged (a software frame, in the sheet; the GPU had no card to give after round 2): the lamp shows its shade, its frame and its lit chimney, nothing in the frame is clipped, the rim's edge on the walls is a soft band, and a cool patch lies by the east window; the median is 7.4% as it was.
- **3, the ruled line:** a dressing lamp's `flame_size` (the flame 3 cm wide on the two): the rim's edge on
  the walls is a soft one.
- **2, no cool moonlight:** in part the rig's own doing, in the card room: view 8's new frame was the first
  shot after the clock moved to night, taken before the moon's shafts were cast (the rig waits for them now).
  The rest is the moon's strength against the lamps indoors, which is Sean's open question (#1842: the moon and
  its shafts x2, or as now) and is not changed here; the critic's finding is added to it.
- **4, the curtain:** its crimson a dustier one, 0.42, 0.115, 0.105 (0.5, 0.06, 0.07 was near pure red).
- **5, the walls' sparkle:** not this pass's (the painted-board material's chipped flecks under no
  anti-aliasing); on Sean's sheet.
