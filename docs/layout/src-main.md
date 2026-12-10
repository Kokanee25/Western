## src/main (the pixel pipeline)

- `src/main/main.gd` + `scenes/main.tscn` — the pixel pipeline: world renders in `GameViewport`
  (SubViewport at `Settings.internal_resolution`, 1280×720 default), drawn to `Screen` with nearest
  filtering.
- `CatchUp` (`catch_up.gd`, #1117): the physics ticks a frame may run to catch up, from what a tick
  costs (the bridge's 40 only while ticks are cheap; the game's own 2 is project.godot's).
- `GameReset` (`game_reset.gd`): **Backspace** reloads the main scene (the game as it started), first
  clearing what's static and would differ (PropKit's and PropLibrary's per-id counters, SightLight's
  lamps, Blood, chips, shards); `tests/test_game_reset.gd` checks a reset street against a fresh one.
  **The story (#864):** a reload (`reset`, `reload_scene`: Backspace, the look's I/M, the bridge's
  `world`) is a fresh start and wipes StoryState (`clear_statics` = `clear_world` + `StoryState.wipe`);
  a mission's retry (`GameReset.retry`: the coach's and the farmhouse's Enter) reloads with the story
  at the mission's checkpoint (`StoryState.mark_checkpoint()` as each mission begins;
  `clear_for_retry`). A save's load (after the slice) will be the retry's shape, never a wipe.
- `GameQuit` (`game_quit.gd`, #435): every way out (the window's close, the smoke test, the soak,
  the bridge's `quit`) goes `GameQuit.quit(tree, code)`: `quitting` up; if a task of ours runs
  (`in_flight`: shadow merges, analyses, the fire's check, the sound warm-up, smoke steps) the tree
  pauses and they're waited for a frame at a time up to 2 s, else it quits in the same frame (an
  extra drawn frame each quit made the engine's hang likelier); then the plugin's `QuitWatchdog`
  armed (`addons/saltcreek_native/src/watchdog.rs`: ends the process with the same code if it's
  still shutting down 5 s after the scene tree's root left the tree, as in the worker pool's exit
  hang, #392; 60 s after the quit whatever; stands down at the plugin's Scene deinit) and `quit`. Every pool task is posted high priority
  (`tests/test_game_quit.gd` reads the source). The cap it makes safe: `project.godot`'s
  `max_physics_steps_per_frame=2` (Godot's 8: a slow frame ran 8 ticks and fed itself).
- **No stutter** (#1624, `shader_warmup.gd`, `ShaderWarmup`): in the game's first frames (`main._warm_shaders`,
  only the main scene run; `-- --no-warmup` skips it) the screen is hidden (black) while the game's own effects
  are made by their own code in front of the camera, as play draws them (smoke, impact, muzzle flashes, blood
  drops and decals, the flame sheet, the smoke column's sheet and fire particles, the smoke field's fog, the
  fuse's sparks, flies, a bucket's water, sun shafts and motes, char and holes on a member's own mesh; what
  breaks: glass shards, a dug ground tile, a clod), kind by kind (`KINDS`: the world's own first, then effects,
  members, breakage, and last the **guard**: every `.gdshader` under `src/` (but `SKIP_SHADERS`) that nothing
  before it drew, on a box/rect/particles/fog, so a new shader is never cold; `last.guard` names them, #1812),
  each till the renderer's compile
  counters are still; it frees what it made but **keeps one material of each kind it drew** (`kept`: a pipeline
  lives with its shader, and a built-in material's shader dies with its last material, #1624) and prints
  `[warm-up] ... ms (world N in ms, ...)`. `ShaderWarmup.last` (bridge `st_warmup`); `--warmup-skip=KIND` (lab).
  A node faded by its `transparency` draws an opaque surface with its own pipelines: `FADES` lists each script.
  Hidden geometry has its pipelines made too (#1624: the F8 bullet traces, now built only while shown). A new effect made in play (particles, fog)
  must be drawn there and listed in `EFFECT_SOURCES`: `tests/test_shader_warmup.gd` scans `src/` for them.
  Godot 4.7's ubershaders mean a draw never waits on a pipeline (`draw` compiles 0); the hitch was each first
  effect's new pipelines and shader compiles. The pipeline cache (`user://vulkan`) is saved during play
  (`project.godot` `save_chunk_size_mb=0.25`: the quit's watchdog ends the process before Godot's save at exit);
  the shader cache (`user://shader_cache`) is kept. Measured by `experiments/stutter_lab/` (its README).
