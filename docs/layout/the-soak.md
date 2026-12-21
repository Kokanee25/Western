## The soak

**The soak** (`tools/soak.gd`, `.github/workflows/nightly.yml`, every night at 09:17 UTC if main
changed since the last soak, and by hand): `godot --headless --fixed-fps 60 -s res://tools/soak.gd -- --minutes=240 --out=build/soak`
runs the street for hours of game time flat out (~3.4x real time here) with the clock at 30x: the
gang rides in whenever it's gone, one of them picks a fight every 5 minutes, a fire and a stick
twice every 100 minutes. Two soaks a night since #863 (a matrix, `--world=town` and `--world=valley`:
in the valley No Law's folk and their murder, the player carried round at a gallop, sticks and holes).
Fails on any error, memory or nodes still climbing, orphan nodes *not held on purpose* still climbing
(members at rest keep their mesh and shape aside, `StructureMember.rest`, and rubble drawn by its cell
too, `RubbleRest.held_nodes()`: ~19,000 of a town's orphans are those; `orphans_problem`, tested in
`test_soak_rules`), rubble with nothing left on it, the members' mesh cache past
`MemberMesh.CACHE_LIMIT`, anyone stuck a minute on his way somewhere, anything under the ground or off the map, or the frame
time creeping (the last 5-minute window's median over 3x the first's). `soak.md` is the run's
summary and an artifact; its table has, each window, the held count, the rubble, members at rest and
the mesh cache, and it ends with the kinds of node that grew most. Rubble growing is by design
(DESIGN §8: persistent, nothing vanishes); it isn't a fault. A red night opens an issue labelled
`nightly red` (or comments on the open one). Each problem is also printed as it's found (`soak problem, <kind>: ...`,
lost bodies with their path, script, rubble members and speed; stuck men with where they are and
where they're going) and each window prints the process's resident memory, so a run the runner
kills still leaves its log; past 6 GB resident it stops early and reports. A frozen game prints
nothing, so it writes the game clock to `build/soak/clock.txt` every 600 frames; the workflow runs
it in the background into `build/soak/soak.log`, and with that log quiet 10 minutes writes
`frozen.md` (the clock a minute apart, every thread's state, wait channel and gdb backtrace, five
samples of the main thread) to the log and the summary, sends SIGSEGV for the GDScript backtrace
and fails. `--hang-at=S` hangs it on purpose to try that. (A GDScript watchdog thread was tried and
went silent with the game: a GDScript thread runs through the engine, its calls, prints and the
script language's locks, so a main thread stuck in the engine can hold it too. The game's own
watchdog since #624 is native, `CrashGuard`, and touches only the system; "Bug reports".)

**The lines** (#2056, `SpeechWatch`; LAYOUT "src/people", Speech): the soak hears every line said and judges it. A line
round the director, or by the dead, a man out cold or one not in the world, is a problem (`lines`); `soak.md`'s "The
lines" has the counts (stacked, repeated, what the gate and the director stopped and why, keys said too often, the
catalogue's keys never said by family) and `soak.json` `lines` the same. `--speech=off` says every line as before
#2056 and counts what would have been stopped.

**The continuity soak** (#2078; `tools/continuity_soak.gd`, which loads `tools/continuity_run.gd`; `ContinuityLedger`
in `src/save/`; the nightly's `continuity` job, seeds 2078 and the night's): `godot --headless --fixed-fps 60 -s
res://tools/continuity_soak.gd -- --seed=N --out=DIR`, ~4 min. Day 3's evening in the valley (No Law's first night
behind it), by the seed: a fist fight, a theft (tried again till a cast is free), a dispute Harlan's word settles,
a townsman shot dead and found, one shot in the leg and bound, Harlan cut and bound, a board of a building holed, a
chair broken; then a sleep in a bed (the save), Continue onto a fresh valley, and the next morning. `ContinuityLedger.take`
writes the world before the sleep; `check(before, after)` gives each mismatch as [rule, who, what]: `dead` (dead stay
dead, stage and grave kept, nobody gone for good back), `wounds` (#2025 A2: NPCs keep theirs; Harlan alive, no
worse), `teeth` (B2: none on the ground by morning), `structures` (broken members and holes stay; more harm is no
failure), `news` (every record, each man's who, whom and dead the same; small news he was only told fades, as
`TownNews.overnight` has it), `book` (a man out on his day book is in the world); `save` (the sleep's capture against the
reload's, story and folk; `legs` and a called man let go on the load, FolkSave's rule, aside); `lines` (SpeechWatch's
faults, `unknowing` too). `continuity.md` and `.json`: what the evening staged, the counts, the failures by rule;
exit 1 on any. Not in it yet: a fire (the valley has no FireSystem), a lost tooth and a broken nose as looks (gore:
#2028, ChatGPT's labs first). Rules' tests: `tests/test_continuity_ledger.gd`.

**Saloon B's fight gate** (#1667, the nightly's `saloon_b` job; sixty people's "a nightly bench leg holds it"): the
12 fights (`experiments/gunfight_lab/run.py --scenarios=saloon_b ... --seeds=1-4 --jobs=1 --wallclock`, ~21 min on
a runner), then `experiments/gunfight_lab/gate.py build/saloon_b`: red under 9 of 12 fights with no frame over
43 ms (28 at Sean's) x the machine's scale (the fights' median `people_calm_ms` / 3.85, `gate.json`), judged on the
game's part of a frame (`perf.worst[].parts`; the rest is the runner stalling). Its own concurrency group; by hand
with `legs=saloon_b` it runs alone on the branch dispatched (the other legs skip). The summary: a row a fight, its
worst frame and heaviest system; the log has the worst frames as JSON (`--dump`) since the artifact host may be shut.
