# Round 3 on the valley's great trestle (config/valley.json bridge_c, 2026-11-30)

One run each, `collapse_runs.py --world=valley --round3=1` (the bents footed on the baked canyon):

| Job, the train at 40 km/h | Rails cut / hanging / gave / let go | Train | Off at s, carried (m) | Speed going over (m/s) | Worst frame at Sean's (ms) | Slow spell (s) |
|---|---|---|---|---|---|---|
| three bents (the feet only) | 0 / 2 / 2 / 0 | went over | 1274.3, 15.0 | 5.5 | 47.1 | 0.84 (fails #492's 0.5) |
| three bents and both rails at the hole's ends | 4 / 2 / 2 / 0 | went over | 1274.3, 12.7 | 5.8 | 47.2 | 1.12 (fails) |

As on the gorge: the engine's nose drops off the rail end and the train goes over on its couplers,
12-15 m on. In the first run one coupler went as a car landed on the wreck in the hole before any car
was 20 m down (it had landed: the rule holds); in the second none before the first car was down.
`runs/valley_table3.md` has the rest.
