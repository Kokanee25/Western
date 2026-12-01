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
  save keeps (`heaps`). A telescoped car isn't broken into sections after (what breaks is the next step's). Once
  they've gone 0.1 m into each other (`TELESCOPE_IN`) a coupler between them goes (the drawbar driven back out of
  its pocket); short of that it was a knock, and they part again. Two cars both still in the air don't telescope:
  A holds them on their couplers there.
  The figure: a wooden car's body above its floor (posts, sides, seats) shearing as the other's frame goes
  through. It's far under its sills' crushing: ~6 MN for four 5 x 8 in pine sills at the Wood Handbook's 58 MPa
  along the grain. Cited: Ashtabula (1876), the cars "telescoped" as they came down on each other in the gorge;
  Revere (1871), the express driven into the standing train's rear car. Both from Wikipedia's accounts.

## The pile (`runs/table_pile.md`: the final code, six runs)

Two sets came before it, on earlier versions: `table_pile_set1.md` read the crush at the cars' middles, and
`table_pile_set2.md` let a knock count as a telescoping. In both, some telescopings stopped at 0.00 m but still
tore the coupler and welded the cars, including two cars bunching in the air. The final code fixes both.

| | Cars or sections lying by the engine (within 8 m along, 6 m up or down) | Telescoped (into, at, how far) | Couplers torn |
|---|---|---|---|
| 40 km/h x3 | 7; 5; 5 pieces; the tender 6 m behind it each time | 4 into 5, 5 m/s, 0.22 m; none; 5 into 4 and 6, 4 m/s, 0.18 and 0.13 m | 5 or 6 of 6, 3.8-8.4 s; two as cars telescoped |
| 58 km/h x3 | 5; 2; 2 | none; the tender into 2, 8 m/s, 0.25 m; the tender into both halves of 2, 8 m/s, 1.04 and 0.69 m | 6, 4 and 6 of 6, 1.8-7.6 s, all at a jackknife |

Every car went into the canyon in 5 of the 6. In the sixth (58 km/h, run 2), the couplers tore at a jackknife 2-3 s
in and cars 5 and 6 stopped on the deck, with part of car 4. Over all 18 runs every car went in, in 15. The pile ran from 0-16 m
before the end to 16-34 m past it, 3-11 m high. Cars telescoped in 4 of 6 runs, 0.13-1.04 m. The furthest was the
tender, 1.04 m into car 2's back half at 8 m/s, after car 2 broke on the bed just ahead of it. The couplers tore as
the cars folded on the bed (at the jackknife), and twice as two cars telescoped.

**The stop through the train** (the last column): as the engine lands the car going over the edge is pulled
down hard (8-10 m/s along to 3-6), but the cars still on the deck barely slow (10 to 9). In the air the couplers
only pull, so the train behind keeps its way and pours over the edge on top of what's down. That is what the
1870s accounts say happened: the cars behind went on into the gap. The stop runs back car by car as each one
lands on the pile, not through the train at once.

**Short telescoping.** The cars come down nearly straight onto the pile (the held couplers take their way along
the line), so the blow is mostly down and the closing along a car's length is 4-8 m/s. At 300 kN that's about
a metre at most. Historical telescoping of several metres came from trains running into each other along the line at
speed (Revere). If Sean wants the cars driven further in, `telescope_crush_kn` is the dial (150 kN about
doubles it).

## Frames (`runs/frames.md`)

All six fail the gate (#492): worst 105-384 ms here (68-250 at Sean's), slow spells of 1.2-9.2 s. The worst frames
are what they were in landing 1:
- Ground's edits under a crater (`wreck_dig`, 16-163 ms here) and the people's sight re-reading the new tiles after
  (`senses`, 50-115 ms);
- art's scatter as the camera follows the wreck (up to 356 ms);
- a fire route and the room light.

In those frames `train` less `wreck_dig` is 3-6 ms, the same as before this step. This session's run of the old
code (`r4_a`, before) failed too: 106 ms worst here and a 1.3 s slow spell. Landing 1's 3 of 6 isn't met on this
machine today. What would fix it is the digs and the sight's re-sync, #1383's open item.

## Films

`films/l2_pile_a.mp4`: A at 40 km/h in the valley at noon, from the same free camera as landing 1's film,
18 m over the bed where the engine comes down. It runs from the charges to 12 s after the engine left the rails.
`films/l2_beside_l1.mp4`: landing 1's film (left) beside this (right). A film is its own run (going over is
chaotic). In this one, the engine struck 12 m past the end at 14 m/s and dug two craters (1.6 m and 1.3 m deep).
Car 2 broke on a bent's timber on the way down. The tender, car 2's halves and car 3 came down on and behind the
engine. The couplers between them tore at a jackknife 0.3 s after, and the last three cars stopped on the deck
(the 3-in-18 case above). From 18 m up, the dust and the falling timber hide most of it, and at the end the
wreck lies under the bents' timber, as in landing 1's film.
`films/l2_pile_b.mp4`: a second run, from a free camera 11 m over the bed and nearer the landing
(`camera 1197 -9 -73 1189 -20 -80.5 70`). Every car came down: the tender and car 2 beside the engine, the rest
behind it on the bed. The tender telescoped 0.24 m into car 2. Cars 4 and 6 broke as they struck the bed. Between
the timbers you can see the coach shells and the trucks coming down, and the frames and wheels lying in the pile
at the end. Both films were made on set 2's code. In this one, cars 2 and 3 "telescoped" 0.00 m in the air (it tore
their coupler and welded them), which the final code no longer does.

How they were made: `collapse.gd` with `hour=12 shots=DIR run_up=80`, in a copy of the tree on bridge port
8740, 1280x720 under the GL fallback. The frames were joined at 30 fps with the gamma lifted 2.4. Each film
took ~55 min here, the first frame after ~20. One attempt died inside LLVM's shader compiler (lavapipe), not in
the game's code.

## Open

- Telescoping is short (0.1-1 m) because the cars come down onto the pile from above. `telescope_crush_kn` sets it.
- A car's roof section thrown hard enough sometimes goes through the bed (`lost`, kept from going on falling).
  Already so before this step.
- The frames: as landing 1 (the digs, the sight's re-sync, art's scatter).
- What breaks: frames, wheels and trucks thrown, boilers split (the next step).
