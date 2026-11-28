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
