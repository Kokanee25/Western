# The trestle's landing, step 1: the engine digs in, folds or rolls (2026-11-30, #1383)

Sean (2026-11-29, #466): the landing is its own run of sessions, each judged in play; this is the
first, the engine coming down on the creek bed. A (Sean's pick on #1377): the couplers hold in the air.
The proper job (three bents and both rails at the hole's ends, as the engine comes on 60 m short at
40 km/h; and at 58 km/h, 90 m short), each run a fresh headless game in the **valley** on the great
trestle (`collapse_runs.py --landing=1 --world=valley`, `runs/table_landing.md`): its canyon floor is
the game's diggable Ground; the lab's own gorge is a plain body, so nothing digs there.

## What it did before (round 4, and the valley's run of it)

The flight trace (now kept for the whole run): the held couplers drag the engine's speed along the line
down to 0-3 m/s in the air, so it comes down almost straight at 11-16 m/s, nose down 55-90 degrees,
12-20 m past the end. Jolt's contact made the creek bed rock: it stopped in a tick (or on the fallen bent
timber, frozen), toppled onto its side and lay there.

## What changed

- **The soil gives** (`TrainWreck._soil`, TrainTuning's landing group). An iron car (the engine, the
  tender) coming down on Ground faster than `dig_speed` (3 m/s) at the point that strikes digs in.
  The soil resists a blunt body driven into it as Poncelet's F = (q + rho v^2 / 2) A: q the creek bed's
  ultimate bearing, 800 kPa (NAVFAC DM-7.02's presumptive 2-3 tons/ft^2 for loose to medium sand and
  gravel, at a safety factor of 3), rho 1,900 kg/m^3, A 2 m^2 (a 4-4-0's smokebox and pilot end on).
  It stops in d = m / (rho A) ln(1 + rho v^2 / 2q), m the mass felt at that point (its inertia counted):
  31 t at 14 m/s straight on, 1.7 m. The crater is dug that deep (at most the 2 m to the hardpan,
  Ground's floor) just ahead of the point, the speed the solver took in its rigid stop is given back,
  and the soil's force acts at the point while it's in the ground: it stops over the crater's depth
  (0.77 s in the test, not a tick) and turns over its nose by how it struck.
- **What lies on the bed is driven in with it**: the dig opens under the timber lying there (up to a
  metre under the car), by the ground's own height, not a ray (one stops on the timber).
- **The lip**: half the earth it pushes aside is pressed into the ground round it (as a blast's
  `crater_packed`); the rest is heaved out in two heaps outside the rim, a third of a second on.
- **On the ground it slides as iron on gravel**, `ground_friction` 0.5 (Potyondy 1961, soil to steel
  0.4-0.6), not its wheels on the ties (0.04: on its side it skated).
- Pressed into a dug tile it's `Ground.rescue`d (one run threw the engine out at 34 m/s).
- **Two fixes that every ground edit in the valley paid for**: each Structure walked all its members
  for each edit (`Structure._on_ground_changed`, ~55 ms: now only one whose bounds reach the edit), and
  the people's sight walked every body it knew (`Sight._on_ground_changed`, ~30 ms: now only the ground's
  tiles the edit touched).

## The landing (`runs/table_landing.md`, six runs)

| | Strikes at (m/s down / along) | Crater | How it turned | How it lies | Slid after |
|---|---|---|---|---|---|
| 40 km/h x3 | 4-13 / 1-2 | 0.2 x 0.9 m; 1.2 x 1.5 m (4.4 m^3); none, on the timber | folded nose over onto its back; turned past its side and back; rolled | on its back; on its side x2 | 0-3 m |
| 58 km/h x3 | 9-13 / 3-5 | 0.4 x 1.1 m and a second as it rolled; 0.8 x 1.3 m; none, on the timber | rolled x2; folded past its side | on its side x3 | 0-3 m |

Over the session's last three sets (18 runs: the lip and the guard changed between them, not the
soil): it dug in 15 times, 0.2-2.0 m deep (the hardpan) and 0.9-2.0 m across the middle, 0.2-12.5 m^3;
it ended on its side 13 times, on its back 3, on its wheels 2. (One of the first set struck at 37 m/s,
thrown out of a dug tile: what `Ground.rescue` now catches.)

It slides little because there's little to slide with: under A the train behind holds the engine back
in the air, so it arrives with 0-5 m/s along the line. Cited: Ashtabula (1876), the second engine,
Columbia, held to the first's coupling for a moment, broke loose, struck the west abutment and came
down on the first car (Wikipedia; the Legends of America accounts); Tariffville (1878), both engines
went down with the span into the Farmington River. The photographs show engines on their sides and
backs among the timbers, not standing on their noses.

## Frames (`runs/frames.md`)

The gate (#492: one hitch under ~100 ms at Sean's, back over 50 fps within half a second): 3 of 6
pass; one is 102 ms at Sean's (an 80 ms dig here); one fails on a 0.58 s slow spell; one on 330 ms of
art's scatter building as the camera follows the wreck into the canyon (art's grass and rocks built where
the camera goes, not the landing's). A dig is 40-80 ms here (26-52 at Sean's), and the people's sight takes
the new tiles in the frame after, ~50-85 ms here. The valley's run before this work passed at 33 ms.
What's left is Ground's edit itself (its loops are GDScript) and the sight's re-sync: a next step's.

## Films

`films/l1_landing_a.mp4`: A at 40 km/h in the valley at noon (`hour=12`: at the runs' 17:30 the canyon's
floor is in shadow), from 18 m over the creek bed looking down at where the engine comes down (the
bridge's free camera, `camera 1201 -2 -70 1189.45 -20 -80.5`), from the charges to 10 s after it left the
rails; saved by the run itself (`shots=`: in the valley the movie writer recorded the player's eyes, not
the camera), 30 frames a second of game time, 1280x720 under the GL fallback (lavapipe's Vulkan wasn't
there here), the sky black. `films/l1_beside_r4.mp4`: round 4's floor film (the lab's gorge, the same
job, before: it stops dead) on the left, this on the right. A film is its own run (going over is
chaotic). The film's run: it struck 10.7 m past the end at 11 m/s down and 4 along, nose down 80 degrees;
one crater 1.07 m deep, 1.44 m across the middle; rolled onto its side and slid 3.3 m. From above, the
dust and the falling timber hide it in places, and at the end it lies partly under the bents' timber.

## Open

- The cars piling into it (the next step).
- The ground's edit cost (GDScript loops, the sight's re-sync of new tiles) if Sean wants more craters.
- The lab's gorge line isn't diggable: the landing's runs and films are the valley's.
