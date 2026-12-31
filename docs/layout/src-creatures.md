## src/creatures (the horse)

- `src/creatures/horse.gd` — `Horse`, the town's only animals (never targets: DESIGN.md §5). Loads
  `assets/creatures/horse/horse.glb` (a Skeleton3D of 39 bones, the meshes `coat`, `coat_lod`,
  `saddle`, `blanket`, `bridle`, `reins`, `saddlebags`, `tack_lod`, the 12 s animation `idle`) and
  draws every mesh in the men's skin shader (`Horse.material`, HeldHand's way: `use_uv`, uv_scale 1);
  near meshes to `FAR` (26 m), the far ones past it. The idle loops, each horse at his own phase and
  pace from where he stands (so a shot repeats). `body`: a StaticBody3D on `Layers.WORLD` with ten
  capsules (barrel, quarters, neck, head, each leg's parts; `horse.json`'s `capsules`, from
  `horse_shape.capsules`) that follow their bones every
  `SHAPE_STEP` (`follow_bones`, `bone_move`). `take_off(part)` hides a piece of tack and drops it as
  a RigidBody3D (debris layers, its rest shape), `put_on` puts it back. `tie_to(point)` hides the
  ridden reins and draws two sagging reins from the bit (`bits()`, from `horse.json`) to the point.
  Model space: head at -X, his right -Z, ground y = 0. In the group `horses`.
- `src/creatures/horse_gait.gd` — `HorseGait` (#2154): his walk and trot in code (two-bone legs, each hoof planted while it's
  down, the phase by the ground he's covered; each leg turned about HIP or SHOULDER, not the rig's own heads, which are off the horse); set as `Horse.gait`, it poses him in place of the idle.
- `src/creatures/horse_bolt.gd` — `HorseBolt.start(horse, rail, bang, data, mid_z)` (#2154, `config/quirks.json` `bolt`): a tied horse hauls
  back on his reins; a rail that holds, and he stands down (`done`); one that gives (`HitchingRail.pull`: post and rail one body)
  comes with him (`away`): the reins a stiff spring between his bit and the knot, he picks his way by sphere casts, shoves who he brushes,
  stops `gone_m` on. The game's first horse that goes anywhere: nobody rides him.
- `src/creatures/ride_there.gd` — `RideThere` (#1120, the valley's `ride`), a stand-in for riding
  (#478): `config/ride_there.json`'s places (valley.json ids), each a hitch on a town lot (`lot`,
  `along`, `out`) or back along one of its roads (`road`, `back_m`, `side_m`), a `HitchingRail` there;
  your horse (`horse`, `horse_at`) at the one nearest where you start. E at any tied horse
  (`horse_here`, `claims_use`): the list (`offered`: `known` always / been / fact:KEY[=V]; not where
  you are), 1-9 or E; `ride(id)`: the fade, `DayCycle.pass_hours` by `ride_of` (flat distance x
  `winding` at valley.json's `horse_trot`, + `extra_s`), `Events.hours_passed(h, &"rode")`, you and
  your horse at the rail (`stand`, facing the place). `refusal()`: carried/dragged man, bleeding over
  `bleed_ml_s`, `hostile_near` (an OutlawBrain against you that knows you, or within `close_m`), a
  running Act's `ride_refusal()` (data `ride_no`, or `"ride": "ok"`; a `ride` dictionary is an act's own
  card, not a yes), the group `ride_check` (FarmhouseMission while ON), a companion following you further
  than `with_m` (`companions(p, false)`: "Not without Joe"; #1530). Those within it ride with you (put down
  beside you; `last.with`). `arrived(to)` at the black: an act whose way it was starts there (the hideout); `beats_on_way` asks the group `timed_beats` (`ValleyFolk.beats_due`:
  the murder, the sheriff's day, the funeral; "on" = it happens by its own clock after you arrive,
  its `say` on arrival; "no" refuses). Places `horse_<id>` for `goto`; the bridge's `ride [PLACE]`.
- `tools/blender/horse_weights.py` (#2154): run on the glb after it, the tail off his hind legs and his legs' seams welded.
- `tools/blender/horse.py --shape=GLB` (the game's horse since 2026-10-24): Rodin's model from the
  Character Studio (`inputs/horse/shape.glb` on its `claude/studio-horse`, from pictures Sean approved),
  turned, scaled and measured by `horse_rodin.py` (legs by level cuts, poll, muzzle, withers, the tail
  by its paint) into `horse_shape`'s landmarks (`set_legs`...); its own paint baked as the coat. Without
  `--shape`, the sculpt:
- `tools/blender/horse.py` (pip bpy, ~40 s, ~80 s when the sculpt changes; `--blend` keeps
  `build/horse/horse.blend`): Sean's pictures (`docs/concept/horse/`) read by `horse_ref.py` (cut out
  by colour, 454 px a metre, each view's place); the sculpt (`horse_shape.py`: the body, neck and
  head lofted from his side outline, legs, ears, muscles and tail as round cones and ellipsoids,
  in a signed distance field, marching cubes at 1 cm, cached by a hash of the code and pictures),
  decimated to 2,900 + a 477-triangle LOD, laid out by parts (`horse_uv.py`), baked (position, the
  sculpt's normals, occlusion) and painted by projecting the four pictures onto him
  (`horse_paint.projected`: each texel from the pictures that face it and see it, by a depth test;
  `--paint=rules` the old rule-painted bay); the tack laid on the sculpt's surface, painted by rule; the
  skeleton and weights (`horse_shape.bones`, `weights`: by distance, kept to each part's side and
  region, crisp below the knees and hocks); the idle (`horse_idle.py`: dials over 12 s, the planted
  hooves solved two bones at a time). Writes `horse.glb`, `horse_coat.png` (1024), `horse_coat_lod.png`
  (256), `horse_tack.png` (512), `horse.json` (counts, bones, the bit's rings, the toes, capsules).
- The street (`StreetDressing._horse`) ties each horse to its named rail's bar; `_rail` keeps a
  rail clear of steps and doors point by point and cuts it to its longest clear stretch.
- Tests `tests/test_horse.gd`; shots `docs/screenshots/horse/`.
