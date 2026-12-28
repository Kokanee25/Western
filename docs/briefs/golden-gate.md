# Brief: the golden gate drawn only when it counts (#2163, the light's Fable pass)

Art lane, 2026-12-27. The golden images gate every fixed view (`tools/screenshots.gd`, `tools/golden_check.py`,
`.github/workflows/visual.yml`, nineteen views in five lots). Two things are wrong with the gate itself, and both
cost the light's work a day for every daylight change.

## What is wrong

1. **It draws frames nobody looks at.** A view's waits draw some 240 frames before the one that is saved (40
   physics frames, 40 process frames, a 5 s timer that is 150 frames because game time moves at most 1/30 s a
   drawn frame, RoomLight's settle, 8 more), at up to 15 s a frame under lavapipe at night indoors, and the load
   draws its frames too. A night view inside the hotel is an hour; a lot is up to three hours here and the hotel's
   was cut off at five on CI (the 25th), which cancelled the nightly.
2. **It wobbles by itself.** The real look's anti-aliasing is temporal (FSR2), and one frame is saved, so the
   picture depends on the frame count when it is saved. The waits count wall time (`create_timer(5.0)`; two
   physics steps a drawn frame at most), so that count, and with it the clouds' place, the lamps' flicker and
   every shader's `TIME`, move with how fast the machine draws. The same build twice on CI is 0.02 apart; after
   any change to how long the valley loads, or between a session and CI, an edge-rich view is 1.5 to 2.5 apart
   with nothing moved, against a floor of 1.5 (`hotel_front_day` 0.26, then 1.69 after merging main, 2.23 on CI).
   Nine of nineteen failed the nightly of 12-26; most of it is this.

## The change

All of it in the gate's own tools; nothing in the game changes.

- **A fixed step.** `golden_check.py` starts Godot with `--fixed-fps 60` (and `screenshots.gd` says so if it is
  run without): a frame is 1/60 s of game time however long it takes to draw, one physics step a frame.
- **Nothing drawn until it counts.** The game's own viewport (`GameViewport`) is switched off through each
  view's waits and between views (`render_target_update_mode`, as the lighting rig does), and the render loop
  itself only while the valley is built (one frame). The window's empty frames go on: with the whole render
  loop off, tried first, the renderer's upload queues never turned and every frame of the waits stalled inside
  lavapipe for 0.3 to 2 s; with only the world off a waited frame is 9 to 31 ms. The waits are counted in
  frames, not seconds (the 5 s is 300 frames).
- **Every view at its own frame.** A lot's load takes 44 frames (the valley is built in one). After it the
  script idles, undrawn, to frame `PAD` (600) and stages each later view `SLOT` (1,500) frames after the one
  before (`screenshots.gd`'s `view_frame`; a view that would be staged late says so and fails the check), so
  each view is staged at the same game time in every run and on every machine whatever the load or the drawing
  took, and a view rendered alone (`--only=`) stands where it stands in its lot's run: the clouds, the lamps'
  flicker and `TIME` stand where they stood. (A hook to pin each of them was the other way: a line in the sky's,
  the lamp's and four shaders' code, and the next thing that moves by time forgotten.) Each run writes
  `frames.json` (the frame each view was staged and saved at), which the check reads.
- **The last frames drawn, the mean of eight saved.** Drawing comes back on for `DRAWN` frames (40: FSR2's
  history, the fog's reprojection, the shadow and decal atlases, the pipelines' first use), then eight more are
  read back and their mean saved: a whole cycle of FSR2's jitter at native scale, so the picture no longer
  hangs on which phase the save lands on.
- **A world standing still for the mean.** The tree is paused for the last `STILL` (8) of the drawn frames and
  the mean's eight, so the mean is of the jitter alone. Without it whatever moves is doubled: the close views'
  man sways about 7 cm a second, four pixels across the eight frames, and his face in the mean had half the
  detail of any one frame (found by the look-over of the first nineteen). A view rendered alone stands still as
  long as the views of its load before it would have, so its world has ticked as often as in the whole run
  (`views_before`). And the views' people tick every tick, as they do near you (`people_bands` off): by his
  distance to the parked player the man was the far band's, moved every fourth tick.
- **`golden_check.py`:** a view asked for and not rendered is a failure (today it is listed and passed); a
  timeout a lot, so a hung render ends as a red job, not a cancelled nightly.
- **All nineteen approved again**, each looked at beside its old golden before it goes in (never in a blanket):
  the clouds, the horses and the flicker stand elsewhere than in today's goldens, and eight views are stale from
  the lighting passes anyway. From CI's own renders if this session can read them (the artifacts' host is
  refused here: asked for), else from this container's with the first nightly watched.
- `visual.yml` (gameplay's CI): only what the new command line needs, said in the commit.

## What done looks like, and how it is judged

Measured on one lot first (the undertaker's two views: an outdoor front and a showroom by day), then on all five.

| Measure | Now | Done |
|---|---|---|
| The same build twice (the nightly's flicker check, a against b) | 0.02 | no worse |
| A run whose load is made longer (`--stall=N`, frames idled before the pad) against a plain one | 1.5 to 2.5 on edge-rich views | under 0.3 on every view |
| This container against CI, the same commit | 1.5 to 2.5 | under the floor with room (0.5) |
| Frames drawn a view | about 240 | 48 |
| A lot's render, here | 1 h (saloon, three views) to 3 h (hotel) | stated, per lot |
| Nothing unsettled | - | each view with 48 drawn frames against the same with 160: under 0.3, and the differences looked at |

The floor (1.5 mean, 1% of pixels) stays where it is; `tolerances.json` stays empty unless a view's own noise
earns it. If the pad or the drawn frames can't make a view hold (a thing that moves by wall time, or by a
thread's luck), the brief's answer is to say which and how far, not to raise the floor.

## Measured (2026-12-28, this container, the undertaker's lot: its front from the street and its showroom by day)

| Measure | Was | Is |
|---|---|---|
| The same build twice | 0.02 | front 0.00 (the same bytes), showroom 0.018 |
| The load made 250 frames longer (`--stall=250`) against a plain run | 1.5 to 2.5 | front 0.013, showroom 0.017 |
| Frames drawn a view | about 240 | 48 |
| The lot's render | 25 min of load, then about 240 drawn frames a view (5.8 to 7.3 s a frame here: over 20 min a view) | 15 min: 4 of load, 5 to 6 a view |
| 48 drawn frames against 160 (`--drawn=160`) | - | showroom 0.08; front 0.51 |

The front's 0.51 is not a picture unsettled: the 160-frame run is saved 1.9 s of game time later, and all of
the difference is the clouds, the two horses at the rail and the panes' reflections having moved on (the sky's
cells 1.5 to 3.7 apart, the building and the road 0.02 to 0.3; the two pictures' levels the same to 0.01).
The other lots' times and the nineteen approvals are in the PR; this container against CI is read from the
first run of `visual.yml` on the new goldens.

**All nineteen** (2026-12-28, this container, one lot after another): 2 h 2 min, no view late, the largest lot's
peak 12.7 GB. The first set, drawn before the world stood still for the mean, was looked over pair by pair
against the old goldens: seventeen sound, the two close views' man doubled (above); the second set differs from
the first by under 0.3 outside the night rooms' lamps (0.5 to 0.9) and the two close views, whose man now has
the detail of a single frame (237 and 209 against 148 and 154; the old goldens' 226 and 218). All nineteen
approved from the second set, a view at a time.

**Seen on the way:** a window's shafts come and go with their dust's clumps, which drift by the shaders' clock
(`sun_shaft.gdshader`): the showroom's golden of 12-26 caught them thick and the new one, 35 s into its run,
thin. Both are the game; the gate now always sees the same moment.

## Not in this

The GPU runner's goldens (lavapipe's stay the gate; the GPU's are a guide). A golden for every key shot of the
lighting plans (cinematography.md §4: after this, when a view costs minutes). `flicker_probe.gd`, which still
looks for the old street.
