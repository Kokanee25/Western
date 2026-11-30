# The trestle lab, round 4: the couplers in the air (Sean's trial), the wreck breaks what it strikes, the ties hang (2026-11-30, #1372)

Sean on #1371: "maybe try the engine flying free to see if it can keep going and taking out more
tresses". Round 2's gorge (`routes/gorge.json`), headless on this workspace's VM, each run a fresh
game. The trial: `collapse_runs.py --round4=1` (`runs/table4.md`); round 3's matrix again:
`--round3=1` (`runs/table3.md`).

## What changed

- **A coupler that can let go in the air** (`TrainTuning.coupler_air_pull`, kN; 0 = A, round 3's, the
  default till Sean picks: #1377). B is 390 kN (`coupler_air_pull_b`): a link and pin parts at its pin,
  a 1 1/4 in wrought-iron pin in double shear (2 x 1.23 in^2 x ~36,000 psi, ~88,000 lb); the link's
  legs at ~118,000 lb. The pull is what acts on the car in the air besides its weight, m (a - g),
  over 0.05 s (`TrainWreck._air_pull`). No published 1880s breaking figure was found.
- **The wreck breaks what it strikes** (`TrainWreck._strikes`): a car in the air (or just landing)
  against a member of the bridge breaks it past its wood's `impact_toughness` (Structure's rule for
  its own falling timber, `Structure.strike`), and carries on with the rest of its energy. Before it,
  the far edge of the hole (the stringers lying on the standing cap, 2 m under the deck) stopped a
  31 t engine from 14 m/s dead, at any speed, A or B: the trial couldn't answer the question.
- **A hanging rail struck lets go** (`Trestle._struck`): the contacts' impulse past its joints'
  `joint_pull` a pin. Hanging rails are damped (`HANG_DAMP`): they swung for over half a minute.
- **The ties hang from the rails** (`TrestleTuning.spike_pull`, 14.8 kN a spike, two a rail: the
  USDA Wood Handbook's withdrawal, p = 54.12 G^2.5 D L, a 5/8 in spike 5 in into fir of G 0.45).
  A tie whose deck falls with a rail over it is a body of its own pinned to the rails, a rope ladder;
  it goes with a rail torn off or let go, stays on a cut rail's length, and draws when what holds it
  pulls past its spikes (struck, or snatched as its rail lands). The guards and stringers still fall.
- **Saves** keep the cuts (a cut rail's lengths stand again, `TrackChunk.restore_rail_cut`, and
  TrackState reads only the gap gone), the hanging rails' pins, the ties' spikes, and what
  RubbleSleep held still (`RubbleSleep.hold`): `test_a_save_keeps_the_cut_and_hanging_rails`.

## The trial (`runs/table4.md`, 3 runs each, the proper job)

| | Engine past the end, 20 m down / at rest (m) | Fresh bents it took out | What goes over |
|---|---|---|---|
| A, couplers hold, 40 km/h | 12-13 / 1-13 | 1-2 | all seven cars, coupled |
| B, 390 kN, 40 km/h | 17-20 / 18-20 | 2-3 | engine, tender, first car (a second once); the rest on the bridge |
| B, 25 km/h | 11-18 / 10-18 | 0-1 | the engine; the train stops on the deck |
| B, 58 km/h | 12-24 / 10-24 | 0-2 | engine, tender, then most of the train, chaotically |

The engine leaves the rails at 39 km/h (~11 m/s) in every 40 km/h run: round 3 was already at line
speed; its 5-7 m/s was the engine's speed going 3 m under the rail, its nose already down. In A the
couplers held 0.8-2.9 MN in the air (the first runs), 2-7 times what the pin takes.

## Films

`films/`: `r4_floor_side_by_side.mp4` and `r4_rim_side_by_side.mp4` (A | B | B at 60 km/h), each
alone (`r4_floor_*`, `r4_rim_*`), and from the deck with no train, the ties hanging: `r4_bents_only.mp4`
(the bents blown at their feet: rails and ties hang across the hole), `r4_rails_end.mp4` (the proper
job: the rails end at the cut). 960x540 under lavapipe; the sky renders black there, and the movie
writer's slow frames raise the game's "stalled" notice at the bottom: neither is this round's.

## Round 3's matrix again (`runs/table3.md`, 30 runs, A)

Outcomes no worse: the poor jobs (one post, two inner posts, one bent) hold or wedge in 8 of 9; two
bents go over 3 of 3 (round 3: 1); two bents with the rails cut over them 3 of 3 (round 3: dipped and
wedged); the proper job over 9 of 9, fired on time, early or late (round 3: 8 of 9); three bents at
their feet only over 2, dipped 1 (round 3: 3 of 3: within the runs' chaos). The engine carries 6-17 m.
The frames: worst 76 ms at Sean's (round 3: 59.5; under the 100 ms gate), the slow spell to 1.04 s
(round 3: 1.0; it fails on two and three bents as before, #638 is Sean's). The runs with hanging rails
(two bents and up) were run again after the last fixes (a rail carries its ties' load at its joints;
what RubbleSleep held on the ladder is let go with it): those are the figures here; the poor jobs hang
no rails and weren't.

The films were made before those last two fixes: in them the train goes over as in the runs.

## Open

- The landing (#466): the cars on the gorge's floor, what they break and how they lie.
- B's coupler figure is worked from wrought iron's strength, not a measured 1880s coupler.
- The slow spell over the half second on two and three bents (#638).
