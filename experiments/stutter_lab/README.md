# The stutter lab (#1624)

Does the first shot, fire, blood, glass or blast hitch on a shader or pipeline compile?

- `bridge.gd`: `st_start`, `st_mark NAME`, `st_stop [MS]` (every frame's wall ms and the renderer's
  pipeline compiles in it: `surface`/`mesh` when a thing's pipelines are made, `special` the
  specialised ones built in the background, `draw` a draw that had to wait on one), `st_warmup`
  (`ShaderWarmup.last`: by kind, and the cache files), `st_new` (the draw keys first drawn in each
  step, and `blame`: what was added, shown or changed in the frames before each surface compile),
  `st_try KIND` (one thing by the game's own code in front of the camera, to bisect an event:
  burst, burst_through, smoke_own, flash_light, vm_flash, shot_event).
- `st_start` waits for the load's warm-up to end first (#1812: its heavy frames run several physics ticks each,
  so a `wait` could end inside it and its draws were counted as play's). The game's `--warmup-guard=all` draws
  every shader on a box as before #1812 (the old pass), `--warmup-skip=KIND` skips a kind.
- `clear_cache.gd`: clears `user://shader_cache` and `user://vulkan` (a cold start).
- `after_local.txt`: the town cold, with the warm-up (`python3 tools/lab_film.py experiments/stutter_lab/after_local.txt`;
  `--game-args=--no-warmup` on its `@start` for the before). `gpu.txt`: before, the old box pass, after and warm on the
  GPU pod (`python3 tools/gpu_render.py run experiments/stutter_lab/gpu.txt`).
- `summary.py out/replies.jsonl [--over=25]`: the table.

`quick_local.txt` (the wall shot and the blast, caches kept: ~5 min on lavapipe), `try_local.txt`.

What #1624's second session found: a pipeline lives as long as its shader, and a built-in material's
shader only as long as some material of its kind, so the warm-up must keep what it drew
(`ShaderWarmup.kept`); a node's `transparency` (a fade) draws with its own pipelines (`FADES`).
A draw key that matches a warmed one and still compiles means one of those, not a new layout.

Traps: `st_try`'s camera is the game viewport's (`street.get_viewport()`, not the lab node's: the
root window has none). Lavapipe draws the town at ~1 frame a second, so its frame times say nothing against 25 ms; count
the compiles there and take milliseconds from the GPU. The valley on lavapipe grows to 12 GB in two minutes
(OOM here): measure in the town (the valley has no fire anyway). Lavapipe writes no pipeline cache file.
One game at a time.
