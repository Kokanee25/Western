# The funeral at dawn (#2163; hero film 3 of #2132): the blind critic, two rounds, both FAIL

One critic a round, blind, each a fresh one: the look bible (`docs/concept/look-bible/`: its README, Bierstadt's
"Sunset on the Plains", Remington's "Fight for the Waterhole", Jackson's survey camp, Russell's "Smoke of a
.45"), the moment in two sentences (a funeral at dawn on the cemetery hill, 1882: the town at an open grave
while the preacher speaks, the box lowered, they stand a while after; the sun just up, due east, four degrees),
and eight frames in film order, the start and end of each of four shots (the wide, the prayer, the lowering,
after). Told to leave out: the people's models and that nobody holds a rope, the plain box (the coffin's
stand-in where there is no undertaker's), that no town shows, no sound, the software renderer's edges.

**What the frames are.** Software, 1280x720, the valley's cemetery hill alone (`--region=-100:-195/36`, the
twelve mourners kept): the whole valley does not fit in a session's memory and the GPU cloud had no card (see
the status entry). So there is no town behind, no coffin from the shop and no carry up Church Lane in them; the
carry shot was left out of both rounds (nothing to see in a region). `tools/films/funeral.gd --place --stills`.

**The film** (`film.jpg`: a still from the middle of each of its five shots) was drawn after both rounds, on the
GPU in the whole valley (job `film-funeral-8`, 37 s, 1280x720): the same four shots as round 2, with the carry up
Church Lane before them and the shop's own coffin in place of the box. No critic has seen it.
https://raw.githubusercontent.com/Kokanee25/Western/gpu-renders/film-funeral-8/funeral/funeral_at_dawn.mp4

## Round 1 (`round1.jpg`): FAIL

- **Wide:** reads as a burial, long shadows (line 5 met); "does not hold beside Bierstadt": fence and horizon
  halve the frame, nearest the lens a pixelated slab and smooth capsule mounds.
- **Prayer:** "the best shot. Low camera, bowed heads against the sky, shadows running at the lens"; but the
  centre of frame a featureless black back, and who is preaching cannot be told.
- **Lowering:** "does not read": square-on at ground level, a line-up; the box "sits like a bench" and is gone,
  the grave a ten-pixel slit; no face has a gold side.
- **After:** reads as lingering, with depth; a cross sits over the heap, the spade and a face.
- **Light:** every light is sun or sky, the shadows agree. Doubts: the sun's glow lies over the men in front of
  it ("a screen glow, not air"), no sun disc shows, the clouds the same ochre toward the sun and away.
- **Values:** darks umber (lines 2, 11 met), nothing clips (line 10), the palette faded but over-faded: "the
  sun side is pale lemon where Bierstadt's air is gold" (line 1 weakly met); lit ground barely lighter than
  shadowed.
- **Faults, in its order:** the lowering shot; the hill "a dead-flat tabletop of one dirt texture", the old
  graves untextured capsules; the lip "a thin scalloped collar like torn card", the hole razor-square, the heap
  "a skin like draped canvas" with a hard line at the ground; the milky glow; the blurred mosaic slab, the
  headboards on stilts, the spotless white fence at the figures' hips and its shadows' moire.
- **First change:** reshoot the lowering raised and three-quarters toward the sun.

**Changed for round 2.** All four shots framed again (the wide from a standing man's eye among the old graves;
the prayer low from the grave's head over the dug earth, the preacher at its foot facing the lens, the sun behind
the widow; the lowering from over the head down the grave's length; after, the first round's prayer framing
moved so the grave shows between two of them). `GraveDressing`: the heap with lumps, grit, a spill that thins out
in crumbs and clods; the lip wider, ragged, crumbling in over the hole's edge, with clods; the cemetery's old
graves real mounds (six shapes) in a warmer earth, not half balls. Not changed: the dawn's sky and sun (the low
sun's round, 2026-12-28, set them by measure), the kit's slab and headboards (the prop lab's), the fence.

## Round 2 (`round2.jpg`): FAIL

- **Wide:** reads at a glance; long shadows and soft cream glare (lines 5, 10 met); the far hills warm
  yellow-grey, not grey-blue (line 9 broken); "no gold in the air".
- **Prayer:** "does not read": nobody reads as a preacher, a woman looks into the lens, the heap fills the lower
  right third and hides the grave. The flare behind the woman is believed (line 1).
- **Lowering:** reads only across the pair; the hole looks a hand deep; the darkest shot.
- **After:** "the best": silhouettes on a pale sky, the sun's rim behind the right-hand man, heap, spade and
  crosses in the gap; no dust in the light (line 6), two big backs block a third of the frame.
- **Light:** one sun and the sky, no lit face without a source. Not believed: **the picket shadows stay
  razor-edged ten metres and more from the fence** ("a 4 degree sun's half-degree disc would blur them to soft
  grey"); hard stripes in the hole under its lip. No frame shows the sun on a face (line 5's gold faces).
- **Values:** darks umber (line 2), nothing clipped (line 10), faded (line 3) but too far: "99% of coloured
  pixels lie between hue 26 and 55. It is one amber wash", against the bible's "never all one hue" and
  Remington's blue-violet shade; the sun lemon-cream, not gold.
- **Faults, in its order:** (1) the fence-shadow zebra across the whole middle ground of six frames, breaking
  into curved rings at distance: "it out-shouts the grave"; (2) the single amber hue; (3) the dug earth close
  up, "smooth dough with a few identical round clods", the lip an even scalloped rim, the hole shallow ("at
  01's distance the heap is good"); (4) the old mounds "pale, smooth, hard-edged plaster ellipses", the fence
  ruler-straight, fresh white, at waist height behind every figure; (5) the horizon's hard slivers and an
  untextured block (the region's edge).
- **First change:** soften and fade the picket shadows with distance, or turn the camera or fence so they
  don't rake the stage; next, let shade and distance go cool.

## What that leaves (no third round: Sean's call, #2250)

In the critic's order, and whose each is:

1. **The sun's shadows have no penumbra** (art, the light): at four degrees a picket's shadow runs fourteen
   times its height and the sun's half degree should have blurred it out within a few metres. A dial of the
   sun's own (its angular size and the shadow filter), so it moves every low-sun golden: a piece of its own.
2. **The dawn is one amber hue** (art, the sky and the grade): no cool shade, no grey-blue distance at 5.1 h.
   The low sun's round set the levels by measure and was never before a critic.
3. **The grave** (art's dressing; gameplay's ground): close up the heap and the lip are still drawn stand-ins.
   The ground can be dug (`Ground.take`, `put`: real earth in the ground's own material) but only as round
   bowls: a box-shaped take and the funeral dug with it would make the hole and the spoil real.
4. **The old graves' mounds, the fence, the kit's markers** (art's mound; the prop lab's slab and headboard):
   the mounds want the ground's own material; the fence wants weather and a lean.
5. **The preacher** (gameplay's and characters'): nothing marks him (no book, no collar, his hat is hidden).

Found on the way: the sun's shadows are hard by setting (`project.godot`
`directional_shadow/soft_shadow_filter_quality=0`, and the sun has no angular size), which is fault 1.
