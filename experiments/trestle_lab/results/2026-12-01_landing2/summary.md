# The trestle's landing, step 2: the cars pile in, with the couplers' impulse (2026-12-01, #1395)

Sean (2026-11-29, #466): the landing is its own run of sessions, each judged in play. Step 1 (#1383) left the
engine digging in, folding or rolling where it comes down. This is the second: the cars behind coming down onto
it and onto each other. What breaks (frames, wheels, trucks, boilers) is the next step's.

The same job as landing 1 (A, the couplers holding in the air; three bents and both rails at the hole's ends;
40 km/h x3 and 58 km/h x3), each a fresh headless game in the valley (`collapse_runs.py --landing=1
--world=valley`), now with a second table, `runs/table_pile.md`.

## What it did before (landing 1's runs, and this session's run of it)

The cars went over one by one on their couplers and came down 0-20 m past the end, among and behind the engine.
Two things kept it from being a pile:

- **A broken car took its couplers with it.** `TrainWreck._break_car`'s comment said they went to its sections;
  the code dropped them. The first car to break on the bed (14 t of boards stopped past `car_break_dv`) let go of
  the train ahead of it and behind it, so the front's stop went no further back than that car.
- **Two cars met as rock meets rock.** A car coming down end first on another stopped in a tick (Jolt's rigid
  contact) and broke into sections there. Nothing telescoped.

## What changed

- **Couplers go to the section at that end** (`_join`): a broken car's front half keeps its coupler to the car
  ahead and its back half the one to the car behind (its draft gear stays with its end sill). Then the rules that
  were there already decide: folded past `jackknife_deg` it shears, strained past `coupler_tears` it lets go.
- **Telescoping** (`_telescopes`, `_crush`, `_lock`; TrainTuning's pile group). A car striking another end on
  (the contact within 1.5 m of its end, the closing speed along its length past `telescope_speed`, 4 m/s, and
  most of the blow along it) where one of the two is a car of boards telescopes. Their contact is turned off
  between them, the tick the solver stopped them on is given back, and the crushing of the body that gives,
  `telescope_crush_kn` (300 kN, PROPOSED), acts at the point against the end's going. So it goes in
  d = m v^2 / 2F (m the pair's reduced mass at that point, the train behind pushing through its couplers on top)
  and stops over that distance, not in a tick: a coach from 10 m/s into a standing engine goes 1.5 m in 0.18 s
  (the test). At most `telescope_max` (0.6) of its length, or of the other's depth along the blow (an engine
  lying on its side is ~3 m deep, not 9 m long). Then the two are welded as they lie, one crushed heap, which a
  save keeps (`heaps`). A telescoped car isn't broken into sections after (what breaks is the next step's). Two
  coupled cars' coupler goes as they telescope (the drawbar driven back out of its pocket).
  The figure: a wooden car's body above its floor (posts, sides, seats) shearing as the other's frame goes
  through. It's far under its sills' crushing: ~6 MN for four 5 x 8 in pine sills at the Wood Handbook's 58 MPa
  along the grain. Cited: Ashtabula (1876), the cars "telescoped" as they came down on each other in the gorge;
  Revere (1871), the express driven into the standing train's rear car. Both from Wikipedia's accounts.

## The pile (`runs/table_pile.md`, six runs; `table_pile_set1.md`, the set before the crush acted at the point)

| | Cars or sections lying by the engine (within 8 m along, 6 m up or down) | On another car (by a ray down) | Telescoped | Couplers torn |
|---|---|---|---|---|
| 40 km/h x3 | 7; 10; 3 pieces | 5's front on the engine (one run) | 0-1 a run, 0.07-0.58 m, at 4-11 m/s | all six in 3.3-7.5 s: jackknife, one telescoped |
| 58 km/h x3 | 2; 4; 4 | none | 1-2 a run, 0.0-0.28 m, at 4-8 m/s | three to six in 1.8-10.7 s |

Over both sets (12 runs): every car went into the canyon in 10. In the other two (58 km/h, run 3 of each set)
the couplers tore at a jackknife 2-2.5 s in and the last cars stopped on the deck. The pile ran from 0-10 m before
the end (20 m once) to 20-30 m past it (a thrown roof to 49), 3-12 m high. The tender lay within 8 m of the engine
in 9 of 12. Cars telescoped in 11 of 12 runs, 0.0-0.8 m, into the car ahead, the tender or the engine. The
furthest: the engine 0.79 m into car 3's front at 14 m/s, after car 3 came down on it first. The couplers tore at
the jackknife as the cars folded on the bed (every coupler in 9 of 12 runs, from the engine's landing to 8.5 s
after it), and in 7 runs at least one as two cars telescoped.

**The stop through the train** (the last column): as the engine lands the car going over the edge is pulled
down hard (8-10 m/s along to 3-6), but the cars still on the deck barely slow (10 to 9). In the air the couplers
only pull, so the train behind keeps its way and pours over the edge on top of what's down. That is what the
1870s accounts say happened: the cars behind went on into the gap. The stop runs back car by car as each one
lands on the pile, not through the train at once.

**Short telescoping.** The cars come down nearly straight onto the pile (the held couplers take their way along
the line), so the blow is mostly down and the closing along a car's length is 4-11 m/s. At 300 kN that's under
a metre. Historical telescoping of several metres came from trains running into each other along the line at
speed (Revere). If Sean wants the cars driven further in, `telescope_crush_kn` is the dial (150 kN about
doubles it).

## Frames (`runs/frames.md`)

All six fail the gate (#492), one at 57 ms only on its slow spell. The worst frames are what they were in landing 1:
Ground's edits under a crater (`wreck_dig` 36-109 ms here) with the people's sight re-reading the new tiles
(`senses` 50-135 ms), art's scatter as the camera follows the wreck (up to 489 ms), the room light, a fire
route. The new code costs little: in those frames `train` less `wreck_dig` is 2-10 ms, the same as before.
This session's run of the old code (`r4_a`, before) also failed: 106 ms worst here and a 1.3 s slow spell.
Landing 1's 3 of 6 is not met here. What would fix it: the digs and the sight's re-sync (#1383's open item).

## Films

`films/l2_pile_a.mp4`: A at 40 km/h in the valley at noon, from the same free camera as landing 1's film,
18 m over the bed where the engine comes down. It runs from the charges to 12 s after the engine left the rails.
`films/l2_beside_l1.mp4`: landing 1's film (left) beside this (right).

## Open

- Telescoping is short (0-0.8 m) because the cars come down onto the pile from above. `telescope_crush_kn` sets it.
- A car's roof section thrown hard enough sometimes goes through the bed (`lost`, kept from going on falling).
  Already so before this step.
- The frames: as landing 1 (the digs, the sight's re-sync, art's scatter).
- What breaks: frames, wheels and trucks thrown, boilers split (the next step).
