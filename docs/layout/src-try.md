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
  and the controls untouched. Reload 04 itself can't come (an offline NumPy render).
- **`fps`, from the playable project** (`chatgpt/fps-1`, a fork of the game at 1df253d; only what
  ChatGPT changed is ported, in `fps/`): **`TryGesture`** (First Person 16's sweep: after cocking the
  thumb leaves the hammer along a 29-frame recorded path, weighted in and out, cut short by a reload or a
  holster; the forearms trail the wrist through the reload; the left sleeve eased in from below);
  **`TryThumb`** (Harlan's right thumb reshaped on the game's own cut arm, cached; only with the private
  hands in) and **`TrySleeve`** + `sleeve_folds.gdshader` (the game's cloth shader with ChatGPT's folds).
  The layers run every frame after `_animate_loading` (as in the project); the thumb and the sleeves are
  chosen when a hand is built (`HeldHand.build`), so a switch flipped mid-game shows them at the next
  load. Left in the Studio: its `.rig` hands and textures (private; the game cuts the same arms itself,
  the frames match), its yard, noise sounds and stub player. Not rendered here: judged on Sean's PC.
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
- **`gore`: `TryGore`** (`gore/try_gore.gd`; ChatGPT's Gore 08 ramp and colours): drawing only. The
  bruise the game puts on a man for a blow (`HumanBody.take_blow`) is tagged and recoloured by the clock
  (`DayCycle.pass_hours` -> `TryGore.age`): a red flush, blue-black by nine hours, green, yellow, gone at
  168 game hours. The blow, its harm and record are the game's; the age is the decal's own, not saved.
- **The rest of the gore isn't in** (re-read 2026-12-19 at `experiment/gore10-wipe` 78c6954, now under
  Sean's all-rights-reserved notice, no GPL left): the face's blood and its runs, the wipe, the mouth,
  teeth, the swollen eye and the torn shirt are shader fragments spliced stage on stage into the
  clothing labs' V23 skin and fabric shaders (not on that branch), placed by the private T1 head's
  own millimetres, with their own blood books (state the game owns). Only Gore 06 has a hand-over
  note. To come in they need one assembled shader a part, placed in bone space, reading the game's
  wounds (the review's rule: the add-on only draws).
- **Not in (the sort, 2026-12-19):** **clothing** (~30 chained patch kits for an old private
  game copy with a second, 57-bone body: needs garments handed over skinned to the game's 17 bones);
  **brawl** (kinematic choreography on a fixed lane with the room moved under it, fitted to the private
  T1 arms and sack coat: a port is a retarget into HumanBody, a step of its own); **falls** (joint
  targets only, the active-ragdoll controller wasn't handed over); the stage cloth (4.8 prototypes).
- Tests: `tests/test_try.gd` (every switch off by default; each on: loads, plays, ends as the game's).
