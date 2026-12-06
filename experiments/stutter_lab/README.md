# The stutter lab (#1624)

Does the first shot, fire, blood, glass or blast hitch on a shader or pipeline compile?

- `bridge.gd`: `st_start`, `st_mark NAME`, `st_stop [MS]` (every frame's wall ms and the renderer's
  pipeline compiles in it: `surface`/`mesh` when a thing's pipelines are made, `special` the
  specialised ones built in the background, `draw` a draw that had to wait on one), `st_warmup`
  (`ShaderWarmup.last` and the cache files).
- `clear_cache.gd`: clears `user://shader_cache` and `user://vulkan` (a cold start).
- `after_local.txt`: the town cold, with the warm-up (`python3 tools/lab_film.py experiments/stutter_lab/after_local.txt`;
  `--game-args=--no-warmup` on its `@start` for the before). `gpu.txt`: before, after and warm on the
  GPU pod (`python3 tools/gpu_render.py run experiments/stutter_lab/gpu.txt`).
- `summary.py out/replies.jsonl [--over=25]`: the table.

Traps: lavapipe draws the town at ~1 frame a second, so its frame times say nothing against 25 ms; count
the compiles there and take milliseconds from the GPU. The valley on lavapipe grows to 12 GB in two minutes
(OOM here): measure in the town (the valley has no fire anyway). Lavapipe writes no pipeline cache file.
One game at a time.
