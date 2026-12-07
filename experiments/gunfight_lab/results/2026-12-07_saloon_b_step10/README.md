# Saloon B's fight: the town's way-finding asked a piece a tick (sixty people step 10, #1604)

The same 12 fights as steps 8-9 (seeds 1-4 × hold, cover, push; variant D, fixes all), `--wallclock`, `--jobs=1`, on
2026-12-07, **alternating fight by fight** with the fix on (`on`) and off (`off`, `GF_WAYS_SPREAD=0`: the ways asked
whole, as before), so the day's drift falls on both. The loop: for each seed and style, `GF_WAYS_SPREAD=1` then `=0` of
`run.py --scenarios=saloon_b --hours=night --weapons=revolver --styles=S --variant=D --seeds=N --fixes=all --jobs=1
--wallclock --out=build/gf/ab_on|ab_off`. Table: `table.md` (`saloon_b.py on=... off=...`).

**Named** by step 9's laps and one fight with a stack print on `FireFlight.route` over 4 ms: the townsfolk going back to
their places (`CivilianBrain._route_home`, 34-35 ms twice), running from the shots (`Reaction._go`, 4-24 ms), the
climb's `Cover.climb_search` (`routes_from`, 14-22 ms) and the hunt's `route_to_point` (18 ms): all asked whole in one tick.

**The fix:** `Waypoints.WayAsk`, `route` and `route_to_point` a straight walk (`_walkable`) a `step()`, the same
questions in the same order (the plain calls run it to the end); `step_shared()` shares 2 ms a tick (200 queries under
`--deterministic`) between every ask under way, one step each at least. Stepped by `Reaction._go`, `_route_home`
(`_route_home_step`) and the gang's hunt and press (`_ask_hunt_way`); a man waiting keeps walking the way he had (none:
he stands those ticks). The climb search's ways are a stage of its own (`Cover.Search._climb_piece`, a place asked a
piece, before its spots); `has_up` asks them at once for whoever needs it now; the brain asks `no_up` when the search
ends and does then what it did before (`_stale_move`).

| ms here (×0.65 Sean's) | on | off |
|---|---|---|
| Fights with no frame over 43 ms (the gate: 9 of 12) | **10 of 12** | 8 of 12 |
| Frames over 43 ms here, a fight | 0.17 | 0.67 |
| Frames over 28 ms here, a fight | 3.9 | 6.0 |
| The worst frame of a fight (median) | 35.5 | 36.6 |
| The gang's brains' worst frame (median) | 9.3 | 15.6 |
| The frame (mean) / worst 5% | 12.66 / 17.9 | 13.22 / 18.1 |
| The people in the calm second before (the drift check) | 3.73 | 4.03 |
| The heaviest system of the frames over 28 ms | people_body 15, ballistics 7, outlaw_brain 6, civilian_brain 3 | outlaw_brain 17, people_body 14, civilian_brain 8, ballistics 5 |

**Left (frames over 43 ms, on):** `civilian_brain` 40.8 ms once (push, seed 4, t 25 s: a way not yet spread; the other
callers of `FireFlight.route`: chores, MannersAct, the fire's `way_out`'s `routes_from`) and `people_body` 40.5 ms once
(hold, seed 4, t 20.6 s; not found). Off, the gang's brains were 5 of its 8.

**The player:** a townsman running from the shots or walking back to his place may stand a tick or two first (most
asks end in one); a man of the gang going up the stair, or hunting you, starts a few ticks later. The same ways.
