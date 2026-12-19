## src/try (ChatGPT's systems behind switches, #2091)

ChatGPT's lab work from the private Studio, ported (never merged from its branches), each system behind
its own switch, **all off unless asked for**: off, the game runs its own code. Wounds and their records,
the lines (`Speech.say`) and the save stay the game's with a switch on. Credits: CREDITS.md.

- **`Try`** (`try.gd`): the switches (`Try.on(&"fps")`, `set_on`, `listen`, `state`). Turned on by the
  options' "Try" boxes (kept in `user://try.cfg`), the bridge (`try fps on`), the command line
  (`-- --try=fps,doorkick`, `--try=all`) or a `try.cfg` beside the executable (CI writes one into the
  build of a branch named in build.yml's Package step, so Sean's try build starts with `fps` on). A
  headless run reads no file (tests set them: `Try.set_on(name, on, false)`, `Try.all_off()`).
- **`fps`: `TryReload`** (`try_reload.gd`; ChatGPT's Reload 01): a layer over
  `RevolverViewmodel._animate_loading`, on the two hand-overs only (the blend `_load_k` between 0 and 1):
  the gun dips and rolls, the left hand comes in lower and wider with loose fingers, the right peels off
  the grip, the elbows swing. `restore()` before the game's pose, `apply_pose()` after; the gun's state
  and the controls untouched. First Person 16 and Reload 04 themselves can't come (keys for a private
  40-track hand rig saved by Godot 4.8; an offline NumPy render).
- **`doorkick`: `TryDoorKick`** (`try_door_kick.gd`, parts in `doorkick/`; ChatGPT's Door Kick 08): on
  Kett's barred cabin door only (NoJusticeCabin adds the watcher; it sets up once you're within 14 m
  with the switch on). The game's `DoorKick` still decides the hold, the bar's snap and the way in, with
  ChatGPT's numbers on this leaf (`CFG`: no cracks in the uprights) and its kick timing
  (`doorkick/plant.gd`, put back when the switch goes off). `boards.gd` bends the four uprights (80
  cached shapes, from `kick.hold`), `sunlight.gd` + `shaft.gdshader` the shafts and motes through the
  seams (its sun is fixed for this door, not the day's), `timber.gd` the bar's torn fibres, chips and the
  two bar halves' first 150 ms, `weathering.gd` nails and dust, `plant.gd` the planted foot,
  `contact.gd` the boot on the bent face. Left out: its capture, trailer cameras, full-body actor, the
  lab body's leg re-skin. Trap: the parts are ChatGPT's untyped GDScript, kept close to the source.
- **`walks`: `TryGaits`** (`try_gaits.gd`; clips `assets/animations/try_gaits/`, made by
  `tools/try/convert_gaits.py` from ChatGPT's files with the T1 model's rest pose): five walks and five
  jogs and runs in the library pool's place (`LibraryMotion.choose`), by a man's id seed, or named for
  him in `config/try_gaits.json`. Armed men keep `walk_gun`/`run_gun`; the rest of the library as before.
  Open: Sean's per-card gait and the chooser by age, build, job and temper; the gait sheet.
- **Not in (the sort, 2026-12-19):** **gore** (every lab file is marked GPL-3.0-or-later: Sean's call
  before any of it is copied here; drawn at the private T1 head's own coordinates; stacked on the
  clothing labs' blood books); **clothing** (GPL-marked too; ~30 chained patch kits for an old private
  game copy with a second, 57-bone body: needs garments handed over skinned to the game's 17 bones);
  **brawl** (kinematic choreography on a fixed lane with the room moved under it, fitted to the private
  T1 arms and sack coat: a port is a retarget into HumanBody, a step of its own); **falls** (joint
  targets only, the active-ragdoll controller wasn't handed over); the stage cloth (4.8 prototypes).
- Tests: `tests/test_try.gd` (every switch off by default; each on: loads, plays, ends as the game's).
