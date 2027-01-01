# The Rust structure core, held to Godot (#2321)

The study's tools. They change nothing in the game: they measure whether ChatGPT's Rust rewrite of
our structure simulation (Sean's, `Kokanee25/SaltCreekEngine`, crate `saltcreek-sim`, module
`western`, at commit `5fb49e9`) does what today's main does. The findings and the plan are in
`docs/reviews/2026-12-rust-structure-core.md`.

```sh
tools/structure_core/run.sh                  # saloon_b, hotel, barber: about five minutes
tools/structure_core/run.sh barber church    # any spec in config/buildings
```

It needs `cargo` and the network the first time (the core is fetched from Sean's repository by
commit; nothing of it is in this repository yet). Everything it writes is under
`build/structure_core/<spec>/`, with the table printed at the end.

## What runs

1. **`capture.gd`** (and `capture_lib.gd`, loaded at run time): one spec building alone in the
   building lab, with the valley's settle queue, seeded (`World.deterministic`). It is built once
   to write it out and once more for each scenario, so each starts from the building as built.
   - **The building, intact:** `members.json`, `materials.json`, `graph.json`, `scene.json` and
     `loads.json`, in the format the core's importer reads (`simulation/src/western/import.rs`).
     This is Western's own export: every member, every bearing with its contact box, every
     touch, and Godot's load and utilisation for each member.
   - **Six shots** (`rays.json`, `shots.json`, `shots_after.json`): one ball every 36 ticks, each
     from 4 m outside at one member of a kind (a wall board, a stud, a post, a joist, a roof board
     from above, a pane of glass). The ball is the core's own (14.6 g, 260 m/s, 11.4 mm).
   - **A corner** (`anchors.json`, `start.txt`, `corner.json`, `launches.json`): the 25 ground
     members nearest one corner released at once, then 661 ticks. `start.txt` is the structure's
     random state just before; `launches.json` is each new body as it is made, before the
     physics step moves it.
   - **The far corner** (`wide.json`): up to 60 ground members released, more than a settle takes
     on the frame of the break.
   - **A forced break** (`forced.json`): the first member a ball met, broken outright.
   - **An only support** (`hung.json`): the member that is the one support of the most others,
     broken, so what it held has no way down.
2. **`host/`** (Rust): gives the core the intact building, the rays, the ids to release and the
   random state, and counts every difference from what Godot did. The core's own example
   (`western_scale`) asserts the Occidental's counts as they were in build 9079 and stops at the
   first difference; this one goes on and reports. Nothing recorded drives the core.
3. **`table.py`**: the reports as one markdown table.

## Reading the table

- **Loads and use:** every member's load (N) and utilisation, the core's against Godot's analysis
  from the top.
- **Shots:** a ball is held to the core hit by hit until it meets something the core has no notion
  of (glass, a glance, a prop, the ground); those balls are counted apart, not as differences.
- **Failures "in the same order":** how many failures from the start are the same member in both.
  "On the same tick" is counted apart: the order is the simulation, the tick is the settle
  queue's pacing.
- **Bodies:** each piece's size, mass, place, turn, speed and spin as launched, in the order made.
- **Left by Godot's 64 rounds:** the settle queue stopped after 64 rounds when the study was done; this is
  what was still over its limit, and what still had no way down, when it did. (Since #2326 it runs on till
  both are none, and what hangs falls as it's found: the core at that commit does neither.)

## Traps

- Run a capture only after `tools/setup.sh` has finished its import: before that the furniture
  doesn't load and the building isn't the game's.
- A building's first analysis must be whole before anything is done to it. The lab's queue starts
  a routine look a slice a frame; a break during it is handed straight to the queue, with no round
  on the frame of the break. The capture waits for the queue, then warms the analysis.
- The capture is a `-s` script, so it can't name the game's classes itself: its work is in
  `capture_lib.gd`.
- `host/` has a `.gdignore`: Godot doesn't look in it.
