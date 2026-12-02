# Press to shot in saloon B (combat C3, #1443)

`run.py --scenarios=saloon_b --weapons=revolver --styles=cover --seeds=1-4 --jobs=2` (8 fights each),
this workspace, 2026-12-02. The bot's squeeze to your ball leaving, in physics ticks
(`player_bot.gd` `press_to_shot_ticks`; `analyse.py`'s headline line "your press to shot").

| | shots | 1 tick | 2 | 3 | 4 | your hits |
|---|---|---|---|---|---|---|
| the trigger read in `_process` (first try) | 21 | 0 | 16 | 4 | 1 | 11 |
| read in the physics tick (merged) | 22 | 18 | 3 | 1 | 0 | 10 |

Read in `_process`, a ready gun's ball left two ticks after the press (the press read a frame late, the
ball waiting for the next tick). `RevolverViewmodel._physics_process` reads the squeeze now: one tick.
The 2-3 tick shots are squeezes made while the hammer was still coming back, kept (`trigger_buffer`)
and fired as it set; before C3 those were dropped. Eight fights each: too few to say anything about
hits or the fight's shape (C4 plays the full matrix).
