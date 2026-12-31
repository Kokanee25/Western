## src/save (the save)

- `src/save/save_game.gd` — **`SaveGame`** (#1138; `docs/briefs/saving.md` has the inventory, what's
  deliberately not kept, what isn't yet, and how a body is laid back). Static: `capture(tree)` (the
  world as one dictionary: `SECTIONS` story, clock, structures, ground, floor, blood, dynamite, folk,
  people, player), `write(d, slot)` / `read(slot)` / `head(slot)` (`user://saves/<slot>.save`: a JSON
  first line, then `var_to_bytes` compressed; temp file then rename, the last kept as `.bak`),
  `apply(tree, d)` onto a valley built fresh (returns `{missed, ms}`), `save(tree, slot)` (capture and
  write, timed), `differences(a, b, tol, tol_m, skip)`. `VERSION`, `MIGRATIONS` (version -> Callable).
  `pending` / `load_slot(tree, slot)` (#1148: read, `GameReset.load_save` clears the world's statics and
  puts the story back, reloads; `ValleyWorld._load_pending` applies it under a black cover once the folk
  are in, `LOAD_AFTER_FRAMES`, and skips the command line's mission starts), `last_load`. `load_waits()`: a
  load under way (pending, `coming_in` or `loading`): no story scene, burial or act starts then (the day book's
  story steps, `BodyStages.step`, ValleyWorld's Missions poll; #2001: the sheriff's scene started on the fresh
  valley's noon and FolkSave freed its cast). Test with a real save: `test_day_two_reload.gd`.
- `src/player/player_sleep.gd` — **`PlayerSleep`** (`player.sleep`, #1148): E at a bed (group `beds`:
  SpecBuilding puts every `use: sleep` use point there) fades out, `DayCycle.pass_hours` to `WAKE_HOUR`
  (`hours_to_dawn`), `Events.hours_passed(h, &"sleep")` (your mending, townsfolk's wounds), the town
  placed, then the save (after the night: you wake at dawn by the bed), fade in. `why_not` refuses
  bleeding, a carry or seat, a hostile man within `DANGER_M`, a shot within `SHOT_S`, a Moment not done. E (not
  `sleep()` itself) is refused too within `UP_H` of a night's sleep and on the burying's morning (`too_soon`, #1879).
  The offer (`OFFER`) is up for as long as E would do it.
  `last`, `last_capture`, `slot`.
- `src/save/continue_card.gd` — **`ContinueCard`**: the plain valley start with a save offers it (Enter:
  Continue, Space: new game; `offered(args, slot, headless)`; not on `--mission=`/`--moment=`, the
  bridge unless `--continue-card`, headless, a reset). The bridge: `sleep [bed]`, `save`, `load`,
  `continue`, `newgame`, `saves`.
- Each system's own half: `Structure.to_dict` / `from_dict` (`maybe_changed`, `untouched`,
  `_lay_piece`; `cut_member(..., quiet)`; `StructureMember.restore_holes`), `HumanBody.save_dict` /
  `load_dict` / `made_from` (`plain`, `_pose_as`, `_lie_as`, `_lie_again`, `dropped_gun`),
  `Relations.from_dict`, `ValleyFolk.save_dict` / `load_dict` / `load_laid` (`FolkSave.load_minds`, #1430: the
  minds' half, the social lab's save check calls it too; keeps the folk's `_ran` and `run_seed`, `_legs`, `_said_n`,
  `_said_by`, TownNews' `_rng` state and `_began`, TownBarks' `last_said`, TownDrunk's day; an old save loads them fresh), `TownNews.save_dict` /
  `load_dict`, `FloorMarks.save_dict` / `load_dict`, `Blood.save_list` / `load_list`,
  `PlayerWounds.save_dict` / `load_dict`, `RideThere.save_dict` / `load_dict` (the `horse` section: his rail).
  #1154: `ValleyFolk.kept` (a hurt man indoors: his body's state on the book, run on by the clock, `_keep`,
  `_run_on`, `_put_back`, `_can_come_out`; laid up or `died_indoors`). People are keyed by `person_id`, structures by
  `structure_id`, members by `member_id`: a save warns (`warnings`) of two of a name.
- `tests/test_save_game.gd`: the file, a structure, a man, marks and blood, the whole valley.
  `tests/test_sleep.gd`: a sleep saves and wakes you at dawn, loaded onto a fresh valley it's the same;
  refused shooting or bleeding; Continue only with a save.
