## src/blast

- **The first instant** (#596 step 3): `BlastCloud._flash` (one OmniLight, no shadows, white-hot to
  orange and out in `flash_s`, 0.1 s; `flash_sprites`, unlit glows that go with it, their clock the
  frame's), `_ring`/`ring_at` (dust kicked out flat along the ground or floor under the charge, its
  speed and reach setting the drag; none past `ring_height` up) and `_spray` (loose dirt or splinters
  thrown up out of the vent as streaks, falling back; `speed_cap` keeps it and the chunks under a
  ceiling). Dials in BlastTuning's "The first instant" (proposed). The ring and dirt start on the
  tick after the blast with the dust; all three warmed at load (`warm_up`). GPU particles only.
  Films: the sound lab's `instant_*` scenarios with `--picture` (`--crash-watch=600,0` and a crash box
  each: no notices over a drawn film); tests `test_blast_first_instant.gd`.
- **Men thrown through the air** (#596 step 3b): `BlastTuning.blast_lift` (0 the real push alone,
  the game's until Sean picks; proposed 0.8 / 1.1) adds a lift to `HumanBody.take_blast`'s push,
  `Blast.lift_share` (steep: ~all of it a metre off, a quarter at 3 m, none at 6), up by `lift_angle`
  from a charge under his chest; `HumanBody._blast_lift` (its own dice: his seed and the blast's
  place) gives a tumble about his weight's centre (`_turn_whole`), `_thrown` holds his arms out and
  knees up for the flight (the brace's tone, `THROWN_TUCK`; out cold at half), and `_step_thrown`
  hurts what lands hard (`take_blow`, `land_*`). No new bodies. Lab: the ragdoll lab's group Z,
  `--lift=F`, `thrown.py`; the blast-freeze lab's `bf_blast men=N men_r=M lift=F`; tests
  `test_blast_thrown.gd`.
- **Native sums** (#538): `Blast.native` (the plugin's `BlastCore`, made by ClassDB; null on the web
  or with `-- --blast-core=script`) takes `face_impulse`'s loop over the samples and
  `torn_stretch`'s halving search; the member's measures stay the script's. The same sums in the
  same order: `test_the_native_face_sum_is_the_scripts` holds them to the bit (on Linux; CI).
- **`Blast.gather`'s rubble** (#538): the `rubble`/`fallen` groups are walked, not asked of Jolt
  (excluded from both sphere queries: each was ~15 µs there); one whose middle is past the reach
  is still in when a shape of it reaches in (`_shapes_within`), as the query had it
  (`test_gather_finds_the_rubble_the_queries_found`). Timers `gather_query`/`_panes`/`_loose`.
  The panes are walked only in structures whose bounds come within reach (`Structure.bounds()`,
  `may_reach`: every member's box in its own space, made at build, 1.5 m spare). The timber keeps
  Jolt's order on purpose: it's the order the structures break in, and another order broke
  919-1,043 of the street's three sticks' members, main 947-952 (#538 round 5,
  `experiments/blast_freeze/results/2026-11-02_blast_frame_5/`).
- **A blast's side-work off its tick** (#538 round 5): the fire's load checks sit out the tick
  after too; a townsman's cry at a blast waits 0.2 s plus the sound's travel to him
  (`CivilianBrain.CRY_AFTER`, his fear at once); the insides of what it tore open are built 0.04 s
  on (`HumanBody.open_wound(..., soon)`); `GlassCuts.spray` casts no rays with nobody in reach;
  a kit prop's push is bounded for the whole prop first (`KitProp._blast_push`, `bounds_distance`).
- `src/blast/` — `Blast` (Kinney-Graham overpressure/impulse by scaled distance, reflected off a
  face by the shock's strength, `reflection()`: x2 weak to x8 strong, less as it strikes the face
  more glancingly; people take it reflected too, `reflected_kpa`, lamps side-on; a charge on or
  near the ground or a floor hits as 1.8x its TNT, `effective_kg`/`ground_share`, for all but the
  crater and the look, #220; a timber bedded on the ground, a sill, is cut but stays, `_bedded()`; `detonate()` breaks
  members by impulse energy vs bending capacity, glass by pressure, throws splinters through
  Ballistics, pushes loose bodies, sets off sticks nearby, calls `take_blast(at, kg, held)`
  on people; what it acts on comes from `gather()`: every member where timber can break,
  `break_reach_per_cbrt_kg`, by a query of its own, and out to the reach debris, ragdolls, sticks,
  every pane, loose rubble; boards, floor and roof boards it breaks are cut over `torn_stretch()`,
  the run where the kick over a hand-span beats what it soaks up, not broken whole; heavy timber
  is tougher by its least side, `toughness()`, BlastTuning `heavy_from`/`heavy_power`, #647: a
  bundle of four cuts a 12x12, three sticks don't; what breaks is decided on its tick and broken
  nearest first, `BREAK_TICK_MS` on it and `Structure.BREAK_FRAME_MS` a tick after, the settle after
  the last, `Structure.break_members`' budget, `-- --blast-break=whole` the before), `BlastTuning` (`config/blast.tres`), `DynamiteStick` (the stick in the world: fuse,
  sparks, shot/fire/sympathetic detonation), `BlastEffects` (the cloud, scorch, sound). A charge on (or just over) the dirt digs a crater
  (`Blast.crater`, `crater_size`: 0.8 x cbrt(kg) across, 0.27 of it deep, less higher up; the earth
  taken partly packed, the rest a lip via `Ground.put` and 16 `Clod`s, `src/world/clod.gd`, that lie
  down as loose earth where they land on the dirt; BlastTuning's Craters group). It lights no wood
  itself (`ignite_chance` 0 since 2026-10-28, Sean): a fire after a blast is a lit lamp's oil (GlassProp
  past `shatters_kpa`, thrown and broken, or down with its shelf: `OilLamp.smash`). `src/effects/blast_cloud.gd`
  (`BlastCloud`, brief `docs/briefs/blast-look.md`): what a charge throws up (a blink of flash, a dust
  jet out of the open side `vent_of`, the billow and ground surge in the colour of what it blew apart
  `dust_of`, dark chunks, a fog volume), lit by the world, seeded; judged in the breakage lab's
  `run.py --look=T,T...` and `sheets.py look`.
  `src/player/player_wounds.gd` is the player's own anatomy + wound effects.
