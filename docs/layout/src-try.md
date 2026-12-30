## src/try (ChatGPT's systems behind switches, #2091)

ChatGPT's lab work from the private Studio, ported (never merged from its branches), each system behind
its own switch, **all off unless asked for**: off, the game runs its own code. Wounds and their records,
the lines (`Speech.say`) and the save stay the game's with a switch on. Credits: CREDITS.md.

- **`Try`** (`try.gd`): the switches (`Try.on(&"fps")`, `set_on`, `listen`, `state`). Turned on by the
  options' "Try" boxes (kept in `user://try.cfg`), the bridge (`try fps on`), the command line
  (`-- --try=fps,doorkick`, `--try=all`) or a `try.cfg` beside the executable (CI writes one into the
  build of a branch named in build.yml's Package step, so Sean's try build starts with `fps` on). A
  headless run reads no file (tests set them: `Try.set_on(name, on, false)`, `Try.all_off()`).
- **`fps`** (`fps/`, its README names the interface and the update recipe): ChatGPT's playable
  first-person project (`chatgpt/fps-1` b7c2041, a fork of the game at 1df253d; only what ChatGPT
  changed is ported). **`TryRig`** your hands and arms from its private `.rig` files (Harlan V31-G,
  fetched from the Studio's `frozen/harlan_fp_rig` into `assets/people/private/try_fps/` by
  `fetch_private.sh --fps-rig`; absent, the game's hands) in its own skin and `rig_cloth.gdshader`;
  **`TryReload`** (Reload 01) the hand-overs, a layer over `_animate_loading` (`restore()` before,
  `apply_pose()` after); **`TryGesture`** (First Person 16) the thumb off the hammer, the forearms'
  trail; **`TryThumb`** the reshaped right thumb; **`TrySleeve`** the folds on the game's own sleeve.
  The hands are chosen when built (`HeldHand.build`): a switch flipped mid-game shows at the next load.
  The camera, draw, aim, fire, mechanism, wounds and controls are the game's. Not rendered here.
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
- **`brawl`: `TryBrawl`** (`brawl/`, its README; #2141): ChatGPT's brawl (Brawl 08D, the grip chain) as
  rules and numbers (`brawl.json`) on the game's player and men, on the game's buttons (no new binding):
  holstered and empty-handed, fists up; `fire`/`aim` punch (tap jab, hold haymaker), both take the lapels;
  your feet drive, drag and steer him; what's behind him decides (`place.gd`: a wall pins, the bar, a rail,
  a window or a stair's head at the lab's speeds takes him over or through, by Structure.break_member and
  the ragdoll); Space or V throws him moving, shoves him still. The man (`foe.gd`) is off his brain while
  it lasts and fights by his dials; the room's lines through Speech.say. On, it replaces PlayerShove's
  press when it has a man and TownTrouble's punch and swing at you (never both). **You can lose** (#2231, `floor` in
  brawl.json; the port's own): blows on your head add up, and down you wake half an hour on where you fell or put
  out on the saloon's walk (`PlayerWounds.floor_wake`), your purse lighter (`TownMoney.from_harlan`), the town
  knowing (`TownNews` `laid_out`, `laid_out_robbed`) and the room saying so the next days (`SaloonRoom._hail_beaten`).
- **The rest of the gore isn't in** (re-read 2026-12-19 at `experiment/gore10-wipe` 78c6954, now under
  Sean's all-rights-reserved notice, no GPL left): the face's blood and its runs, the wipe, the mouth,
  teeth, the swollen eye and the torn shirt are shader fragments spliced stage on stage into the
  clothing labs' V23 skin and fabric shaders (not on that branch), placed by the private T1 head's
  own millimetres, with their own blood books (state the game owns). Only Gore 06 has a hand-over
  note. To come in they need one assembled shader a part, placed in bone space, reading the game's
  wounds (the review's rule: the add-on only draws).
- **Not in (the sort, 2026-12-19):** **clothing** (~30 chained patch kits for an old private
  game copy with a second, 57-bone body: needs garments handed over skinned to the game's 17 bones);
  **falls** (joint
  targets only, the active-ragdoll controller wasn't handed over); the stage cloth (4.8 prototypes).
- **`weather`: `TryWeather`** (`weather/`, its README; #1825; not ChatGPT's): thunderstorms, dust storms and the creek in
  flood by the calendar and a seed (`WeatherPlan`, a pure function of the clock; `config/weather.tres`). Drawn through
  RealSky's hooks and real lights, particles and fog (`WeatherSky`); sight through `SightLight.air_m`; men's shelter through
  `FolkDayBook.block_now`; news kinds `storm`, `dust`, `flood`, `strike` in TownNews; the ford's detour in `RideThere`; saved
  in SaveGame's `weather` section only while it's on. A stroke raises `Events.lightning_struck` for fire (#1129).
- Tests: `tests/test_try.gd` (every switch off by default; each on: loads, plays, ends as the game's).
