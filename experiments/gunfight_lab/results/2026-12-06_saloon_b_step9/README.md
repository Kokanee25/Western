# Saloon B's fight: the gang's cover searches share one budget a tick (sixty people step 9, #1554)

The same 12 fights as step 8 (`../2026-12-04_saloon_b_step8/`: seeds 1-4 × hold, cover, push; variant D, fixes all),
`--wallclock`, `--jobs=1`, on 2026-12-06, **alternating fight by fight** with the fix on (`shared`) and off (`own`,
`GF_COVER_SHARED=0`), so the day's drift falls on both (`build/ab.sh` in the PR's description). Table: `table.md`
(`saloon_b.py shared=... own=...`).

**Named by laps** (a first run of the 12, Prof laps round the brain's ways, Cover's pieces and Waypoints' routes, as
renamed wrappers, not lambdas): of the long frames (over 28 ms here, in each fight's worst eight) with the gang's brains
over 4 ms in them, **23 of 32 were `_step_search`**: 8-12.5 ms at t 0.7-1.1 s and mid-fight. Each man's search step is
bounded to Cover.STEP_MS (4 ms), but the three began together, each spent his own 4 ms, in one frame. The rest: a
climb's `Cover.climb_search` (its `Waypoints.routes_from` all at once, 14 and 22 ms, 2), `_hide`/`_break`/`_peek`
(1-2 each), the hunt's `route_to_point` (18 ms, 1). Outside the gang: fleeing townsfolk's `fire_route` →
`route_to_point` 10-12 ms (in most fights, t 1.6-2.1 s); `people_prep` 69 and 104 ms once each (not found);
`ballistics` 15-23 ms.

**The fix:** `Cover.Search.step_shared` (OutlawBrain's `_step_search`): every search under way shares STEP_MS /
STEP_ASKS a tick; a man still gets one piece a tick; he finds his spot a few ticks later.

| ms here (×0.65 Sean's) | shared | own |
|---|---|---|
| Fights with no frame over 43 ms (the gate: 9 of 12) | **8 of 12** | 4 of 12 |
| Frames over 43 ms here, a fight | 0.3 | 1.4 |
| Frames over 28 ms here, a fight | 8.0 | 30.2 |
| The worst frame of a fight (median) | 37.6 | 46.4 |
| The gang's brains' worst frame (median) | 9.7 | 12.5 |
| Gang brain frames over 2 ms, a fight | 98 | 128 |
| The frame (mean) / worst 5% | 14.45 / 20.9 | 15.75 / 23.5 |
| The people in the calm second before (the drift check) | 4.48 | 4.59 |

The wallclock fights aren't the same fight twice (work spread by the clock), so their ends differ run to run: you down
11 of 12 shared, 8 of 12 own; at 12 fights a side that's within what two runs of one build give (step 8's columns
moved as much). **The player:** nothing seen but a man starting his run for cover a few ticks later when the three start
at once (the 4 ms is shared, not shortened).

**Left (next):** the climb's routes (`climb_search`'s `routes_from` outside any budget), the townsfolk's flight routes
(`fire_route`'s `route_to_point`), and the hunt's `route_to_point`: all the town's way-finding asked whole in one tick.
