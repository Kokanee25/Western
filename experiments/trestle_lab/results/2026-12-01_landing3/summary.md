# The trestle's landing, step 3: the nose-first stick, then what breaks (2026-12-01, #1399)

Sean (#1396, 2026-12-01): "the engine does a nose dive then gets stuck nose first in the ground"; "I'd rather the
physics just decides what it does". Step 0 finds why and fixes the cause; then what breaks, each part from its own blow.
Every run is A at 40 km/h x3 and 58 km/h x3 in the valley (`collapse_runs.py --landing=1 --world=valley`), now with
`table_rest.md` (what holds the engine where it rests, then everything it touches let go) and `table_breaks.md`.

## Step 0: why it stood on its nose

Before (main's code, `runs/before_set1_*` and `before_set2_*`, 11 runs): it came to rest nose down (pitch past -35)
in 3. It strikes nearly vertical (pitch -66 to -82 in most runs: round 3's pitch, the engine hanging from the tender's
coupler as it goes over), then topples back a little and stops. What held it, checked one by one:

- **The couplers: no.** The coupler to the tender had torn (at the jackknife on the bed, 2.6-4.0 s) in every run
  before the engine came to rest.
- **The mass: honest.** A 2-8-0 carries ~86% on its drivers (u 2.95-6.85 m from its front) and ~14% on its pony (u 1.15):
  its centre ~4.4 m back. The body's is at 4.0 (the trucks' middle), 1.5 m up. Its inertia comes from its shapes (boiler,
  frame, cab, wheels), not a uniform box: 217, 208 and 24 t m^2.
- **RubbleSleep: yes, once.** The wreck's bodies were in the `rubble` group, so a piece "still but jiggling" for 1.5 s was
  frozen where it lay. An engine balanced on its nose and just starting to topple back looks exactly like that. In
  r4_a_r3 it was frozen (`F`) at pitch -57. In another run at rest its centre of mass was 5 cm behind its last contact on
  the timber: balanced on an edge. **Fixed:** RubbleSleep leaves `train_wreck` bodies to Jolt's own sleep.
- **The soil: yes.** `_soil_force` acted against the nose point's going in every direction for 1.5 s, so it also pulled
  the nose back down as it lifted over the crater's rim: a pin the engine turned about as if set in concrete. Soil resists
  a body driven into it; it doesn't pull it back. **Fixed:** the force acts only while the point goes down into the ground.
- The rest held it honestly. One lay upside down with its cab roof on the tender. One leaned on the fallen bent's posts
  and braces with its nose 2 m into its crater: timber under it, still lying there awake (let go, 4 s on, it hadn't moved).

After the two fixes (`runs/after0_*`, 6 runs, nothing breaking yet): on its nose in 0 of 6; on its side in 5, on its
wheels in 1. With everything (`runs/table_*`, the final code, 6 runs): 0 of 6 (the steepest -31, on its side). It folded
over onto its back in 3, its side in 2, its wheels in 1. In a run on an earlier version, with the frame keeping its centre
of mass after its boiler went, it rested nose down in 3 of 6, propped on its own torn boiler and cab and on the timber.
Fixed too: a torn part now takes its share of the centre of mass with it (`WreckBreaks._less`).

Found on the way: in the valley the train isn't drawn every frame when it's far from the player, nor its solids placed
every tick, and the wreck took the drawn cars and trucks over as last drawn, 300 m behind their bodies. **Fixed:**
`TrainWreck.start` places both first.

## What breaks (`WreckBreaks`, TrainTuning's "What breaks" group)

Each part from its own blow. The force on it is what its body must put on it to take it along, m (a - g), less what its
own contacts push, read over 0.05 s (a wooden frame's crush; Jolt stops a body in a tick). The speeds come from where the
bodies went tick by tick: Jolt's reported velocities spiked to 500 m/s for a car hanging on its coupler at the deck's
end, and its contact impulses read ~170x a resting engine's weight. A body's contact forces are its change of momentum
and spin (Newton, Euler), shared as pushes along the contact normals, none pulling. Each figure is cited in
`train_tuning.gd`:

- **Frames split at their sills.** The car is a free beam under those forces and its own inertia. It splits where its
  bending passes four 5 x 10 in longleaf sills at the Wood Handbook's MOR (100 MPa, 540 kN m), plus 670 kN of wrought-iron
  truss rods sagging and the sides' Howe truss on a shell (1,600 kN m, PROPOSED). Across, the side sills work as a pair,
  7,800. Coming down flat on the bed they mostly hold (worst 0.1-0.8 of it); across something they don't: 2 of 6 runs,
  at 1.10 and 1.71 of the hold, cut where it broke (u 3.7, 9.1 m). Cars still break at the jackknife (3-5 a run).
- **Trucks torn at the king bolt** (1 1/2 in wrought iron: 315 kN shear, 280 kN pull). Nearly every car loses one or both
  as it strikes the bed: 287-1,377 kN, mostly shear, at 2-22 m/s. Each goes on as a body with its wheels and lies
  1-41 m from where it came off.
- **Wheels off their axles** (press fit 270 kN along the axle): 4 in 6 runs, 271-513 kN, struck along the axle by a
  thrown truck landing on its side; 1-15 m off.
- **The engine.** Its cab (120 kN, wood bolted down) went in every run, its boiler off its saddle (2.2 MN) in every run
  (2.2-3.4 MN, thrown 1-17 m), its stack (90 kN) in 4 and dome (150 kN) in 2. Each part takes its own triangles of the
  model (`cut_model`). The boiler's shell split (4.1 MN at the seam) in 2 runs (4.4 and 5.4 MN), kept as an event and
  `boiler_split` for fire and steam's step. One part is built a tick, 6-13 ms each here.

## Films (`films/`)

- `l3_breaks.mp4`: A at 40 km/h, noon, landing 2's nearer free camera (`camera 1197 -9 -73 1189 -20 -80.5 70`, 11 m
  over the bed). It runs from the charges to 14 s after the engine left the rails. In this run the engine's cab and
  boiler came off as it struck (166 kN, 2.3 MN) and car 2's frame split at its sills on the bed (1.01 of its hold).
  Eleven trucks sheared off at 316-784 kN.
- `l3_breaks_slow.mp4`: the landing (frames 180-330) at a third of the speed.
- `l3_beside_l2.mp4`: landing 2's `l2_pile_b` (left) beside this (right).

They were made under lavapipe's GL fallback (flat light, black sky), graded with gamma 1.4 and contrast 1.15 (2.4 washed
these out). The film was made on the code before the last centre-of-mass fix. Each run is chaotic: a film is its own run.

## Open

- Three sections fell through the bed in the film's run (`lost`, known since landing 2): thin sections thrown hard.
- Frames: as landings 1-2 (Ground's digs, the sight's re-sync, art's scatter), not measured further here.
- The engine still goes over the edge nose down, -66 to -82 (round 3's coupler pitch). That's left to the physics.
