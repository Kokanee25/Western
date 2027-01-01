## addons/saltcreek_native (the native plugin)

- `addons/saltcreek_native/` — the native plugin (Rust, gdext 0.5.5, `api-4-7`; `cargo build
  --release` there, copy `target/release/libsaltcreek_native.so` into its `bin/`; `cargo test
  --release` for its own tests): `volume.rs` (Pixel-factory's brick volume, cells per axis),
  `carve.rs`, `mesh.rs` (greedy, two surfaces + collision), `pool.rs` (worker threads: `submit`, `each` for
  borrowed work, a job's panic caught, joined at unload), `sync.rs` (`lock`: a poisoned lock recovered, #1585),
  `member.rs` (`VoxelMember`), `lib.rs` (`NativeBench`), `sight.rs` + `sight_geo.rs`
  (`SightWorld`, the sight service: below), `fire.rs` (`FireCore`, the fire's member tick: "src/fire"),
  `blast.rs` (`BlastCore`, `Blast.face_impulse`'s sum and `torn_stretch`'s search: "src/blast"),
  `crash_guard.rs` (`CrashGuard`: crash handlers, minidumps, the freeze watchdog: "Bug reports"),
  `cloth.rs` + `cloth_core.rs` (`ClothCore`, our own cloth: "src/bodies"),
  `watchdog.rs` (`QuitWatchdog`, the quit's last layer), `rig.rs` (`RigCore`, every standing man's 17 bones
  at his queue and his deform rig and shoulder helpers in one call a tick: "src/bodies", The fuller skeleton's
  "Native"; hold nodes as `Gd` handles checked with `is_instance_valid`, not `try_from_instance_id` each tick).
  `pose.rs` (`PoseCore`, a library man's clip frame, joint maths and joint sets, Godot's f32 quaternion rules
  written out: "src/bodies", His pose native).
  `loads.rs` (`LoadCore`, the structure's load solver, #2324: `StructuralAnalysis`'s sums, after the solve in
  Sean's core, and masonry's bearing and bond, #2330; the only load sums there are, held to fixed ones to the
  bit, so keep the order they're summed in; reads the packed `SupportGraph`; a
  round runs on the pool with no Godot object in it: "src/structures", The sums in the native plugin).

- **The sight service** (`src/people/sight.gd`, `Sight`; more-cores step 3): every body on the
  world and walk layers copied from the physics server into `SightWorld` (boxes, spheres,
  capsules, cylinders, triangle meshes for carved members and dug tiles; a surface-area BVH, what
  moves or changed kept beside it), and sight lines asked of it: `Sight.cast` (one line: fraction,
  then `hit_kind/normal/body`), `Sight.clear` (one line, stops at the first thing), `Sight.lines`
  (a batch, across the plugin's threads over 200), `Sight.ray` (Jolt's dictionary). Jolt's rules:
  no hit on a convex shape a line starts inside, a line along a face touches it, carved meshes
  one-sided. Fed by the tree (`node_added`/`node_removed` of bodies and their shape nodes), the
  physics' movers placed once a physics frame, and `Sight.changed` / `shapes_moved` / `moved` where
  a script moves or reshapes a body the tree doesn't see (a kit prop set down, the horse's
  shapes, a pane gone, a carve, the player's step); `Events.ground_changed` re-takes the ground.
  Cover's lines, `Senses._clear`, `SightLight`'s lamp and sky lines and `OutlawBrain._clear` ask
  it; room to stand, ways on foot, balls, feet and hearing stay on Jolt. Without the plugin (web)
  or with `--jolt-sight` every question goes to Jolt through the same face. `sight_sync` in the
  lab's perf is its upkeep. Its tree is rebuilt (over 256 prims beside it) on a thread of its own
  (#1542: on the spot it was 38-64 ms in the valley), the old tree and what's beside answering till
  it's in; on the spot under `--deterministic`, or when a quarter is dead (that renumbers the prims). Its lab: `experiments/sight_lab/` (census, bench); the gate test
  `tests/test_sight_world.gd`.
