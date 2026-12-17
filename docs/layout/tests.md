## tests

- `tests/` — tiny self-contained runner (no addon): `extends TestCase`, methods `test_*`, may `await`.
  A Logger turns any script error during a test into a failure.
- `--shard=K/N` (#1015) runs the K-th of N shares of the files, split by `config/test_times.json`
  (seconds per file; longest first, each to the lightest share; a missing file counts 30 s). The
  runner prints `  time test_x.gd 12.3s` after each file; `python3 tools/test_times.py LOG...`
  rebuilds the table from the shards' raw logs (`--check` shows the split). Every file runs in
  exactly one shard (`test_test_shards.gd`). A test that fails only in its shard leans on one run
  before it: a real fault, fixed in the test.
- Each file starts from `GameReset.clear_statics()` and the settings as the suite began (#1015): the props' per-id counters (ids,
  variants, seeds), lamps, blood, smoke and the story as at the game's start, so a file plays the
  same alone, in its shard or in the whole suite (before, the props earlier files made changed its
  world: the card game's and town_day's fights passed only after them). The runner quits as
  GameQuit does, without the watchdog (in-flight tasks waited for, the sound warm-up finished):
  without it three of the six shards crashed at exit (SIGABRT, a null mutex in the engine's
  cleanup) after every test passed; the whole suite in one run didn't.
- **The leak check** (#1326, `tests/leak_check.gd`): after each file the runner compares the root's
  children, the nodes under each autoload, the world's physics bodies, dead listeners on autoload
  signals, every class's public plain `static var`, the engine's dials and tweens with before it. A
  leak fails the file (`LEAK test_x.gd: static ValleyFolk.murder_auto: true -> false`) and is put back;
  `config/test_leaks.json` "known" only prints. Put a file-wide dial back in `after_all()` (TestCase,
  once after its last test). GameAudio, SpawnQueue and DentWatch (made on the root with no scene) are
  freed after every file; statics that follow a setting are re-applied (`FOLLOWERS`); counters are
  `IGNORED_STATICS`. SceneTreeTimers can't be listed. `--leaks=off` skips it (to replay the old order).
  Since #1412 it also compares every public static array and dictionary by contents (Missions.forced,
  StoryState, PeopleGrid.people, SaveGame.pending ...) and puts them back; it compares after the next
  file's fresh start (what GameReset clears isn't a leak), loads every class with a static first (one first
  loaded inside a file had nothing to compare with), and prints `orphans` (nodes neither in the tree nor freed).
- `--shuffle=SEED` (or `random`) runs the files in a seeded order after the shard's split; the nightly
  (`nightly.yml` "shuffled tests") runs all eight shards shuffled by its run number.
- **The valley's tests each in their own process** (#1412, `tools/run_shard.py`): CI runs a shard through
  it: the shard's files in their order, each test that builds the valley (names `valley.tscn`, or a helper
  that does) alone in a Godot process, the other files together between them. What a valley leaves in the
  engine (Jolt's bodies and order, timers) can't be listed, and the next valley test went differently in a
  long run (#1643, #1336). It adds ~6 s a valley test. `--order=` runs files in a given order, `--list`
  prints a run's files; every run prints its `files:` line first. **Replay a CI shard:**
  `python3 tools/run_shard.py --replay-shard=K --run=<run id>` (its log's order, its processes, CI's one
  thread; warns if the checkout isn't the run's commit). `--one-process` runs all in one, as before.
- **One worker thread** (#1595): CI's test jobs (build.yml, nightly.yml) write an `override.cfg` with
  `worker_pool/max_threads=1` first. Jolt steps the same on any pool, but reports contacts (and which it
  keeps past `max_contacts_reported`) in its threads' order, so a wreck read through them varied run
  to run; on one thread a shard repeats exactly, at no cost in time. The runner's first line says which
  you have; replay CI with the same file (run_tests.gd's head), and remove it after. In one process a
  test's repeats still differ (what earlier tests left in Jolt): `--repeat=N` runs each chosen test N
  times over, for a flake's odds.
- Two checks the valley's tests keep (moved from the gameplay lane file): `test_valley` fails past 80% of
  `max_bodies` (#1327, bodies and memory); `test_wrong_lines.gd` checks a wording's `need` (#1529, lines by
  their facts). Real saves for load tests live in `tests/saves/` (test files only, never a player's slot).
