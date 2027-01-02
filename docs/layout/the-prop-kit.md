## The prop kit (src/props/prop_kit.gd, kit_prop.gd)

- The prop lab's (`docs/briefs/prop-lab.md`; parts in `docs/PARTS.md` "Props"). Every prop defined
  once as data, `assets/props/kit/<id>.json` (members: kind, size, at, rot, wood, look, `draw`:
  lathe, sweep (`grain_up`, `caps`: a stave) or disc-cut shapes in the prop's space laid into the
  member's, `dress` layers glued on (a barrel's hoops: each named `Dress<k>`), `repeat` along a line
  or round Y (a sweep, its dress's too, turned with it); a `seat`; `splits_below`; `blow_wood_share`), read by
  `PropKit` and built by `KitProp` (a `Structure`: its members break, burn and are carved by the
  shared code; untouched, one batch per material plus its dress layers). `PropLibrary.spawn(id)`
  hands out a kit prop for any id whose kit file says `in_game` (`use_kit`), with the drawn prop's
  metas. Each member's joints (what touches it at either end, `_ends`): one that's lost its joint at
  one end hangs from the other and, as the prop goes over, tears out if the weight on its free end
  over its length passes `BodyImpacts.nailed_moment`. A prop put down settles onto what's under it
  (up to 0.2 m, a stack bottom up); a foot over nothing drops out of its footprint. Hung props
  (`"hangs": {"nails"}`: the deer head, the painting; a GlassProp sconce) hold on what's behind
  their nails (`WALL_REACH`). Fixtures (`"fixture": true`: counter, shelves, table, trough, the bar)
  are fitted to their place by `PropKit.fit`/`spawn_fitted` (nine-slice);
  `FalseFrontBuilding._fixture` puts them in a building's Props, and `WaterTrough` is a KitProp.
  KitProp's own rules: each grounded member's floor (what's under it 4 frames after load; checked
  every 0.25 s: gone, it falls); its balance (the hull of its feet against its weight and a seated
  man's, less his `sway`: off it, everything left goes loose as one rubble body); `splits_below`
  (a holed member below that share of its section breaks); `take_blow(m, at, impulse, blow_mass)`
  (an inelastic knock: the wood's share of the energy lost against its `toughness` x section x
  `blow_span` (the stretch that bends: a leg below the seat) breaks
  it, else what's left moves, or holds under a seated man unless it'd slide `hold` out from under
  him); `take_landing(on, at, joules, impulse, him, settled)` (#1962: a man landing on it; the floor holds
  it, so TimberTuning `body_land_wood_share` of the work goes down `load_path` (the members he's on, then
  each tier they rest on, by nearness), the member furthest past its toughness breaks, else cracks once he's
  still, a flat board he's on splitting at `board_cleave` of it (a card table's top and baize); bearing
  outside its feet, it goes over); `Events.exploded` (what the blast didn't break is thrown: each member pushed by `Blast.face_impulse` at
  itself, through `Blast.shielding`, a frame after it goes loose; under `LOOSE_FROM` it stays put;
  out of reach, or short of it even at `Blast.most_face_impulse` a member, nothing is walked,
  #538); every prop's breaks heard
  through one listener by structure id (`_any_member_broken`);
  going loose drops at once what stood only on it (Fittings' items), its pieces kept clear of a
  dropped lamp's hitbox (a fixed body inside the fallen lamp);
  `sit(man)`/`leave()` (his weight times `share` as the seat's `extra_load`; he goes limp when the
  chair goes loose, its seat breaks or it's knocked from under him). At rest (footed) it joins its
  world's `PropBatch` (`src/props/prop_batch.gd`, a child of the topmost Node3D, the street): the
  resting props in each 20 m cell drawn as one mesh a material and one far-lamp shadow, joined from
  their own batches (`batch_nodes()`), non-indexed so a prop that `leave`s (any `unbatch`, moved,
  hidden, freed, rebuilt) has its stretch zeroed in place (`mesh_surface_update_vertex_region`)
  and its own batches shown; only materials that read the same in any mesh's space join
  (`PropBatch.joins`: the texel grid's UV and world mappings, weathering only where the mesh has no
  CUSTOM0). Any other's shadow joins (#2105): the cell's shadow-only mesh a layer and cull (positions
  and normals), the prop's own mesh drawn with `cast_shadow` off till it leaves; only where the material
  can't change the shadow (`PropBatch.shadow_cull`: nothing see-through, cut out, holed or moved in its
  vertex shader). **Since #2220:** one joined shadow a cell for everything in it whatever its material
  (keys `s<cull>|<layers>`), carrying the far lamps' layer too where it's the prop's whole shadow; `scan_wood`'s boards join as
  well (keys `w…`): each board's turn goes into the joined mesh as a quaternion in `CUSTOM3`, and the shader turns
  the grain, the warp and the normal by it (zero or none: the mesh's own axes). A building's props have a cell of
  their own a storey (`cell_of`; `cells_in(building)`), apart from the street's. A GlassProp or LooseProp joins when it rests and
  leaves on `rouse`, `shatter`, `set_litres`, moved or hidden (out of the dressing's StaticBatch with
  it). Off in Compatibility and with `-- --no-prop-batch`. **Props wait for their event** (#1535):
  a KitProp or GlassProp footed and still (not seated, swinging on a hook, loose, held) stops its own tick
  (`resting`); one shared poll a class (`_poll_resting`) gives each its quarter-second look (feet or nails,
  its light, the flames), and whatever moves it wakes it first (`wake`: a break, blow, blast, shot, fire,
  sit, hinge, the ground dug; GlassProp's `rouse` in `wake`, `take_up`, `put_down`). `rest_all` (on;
  `--no-prop-rest`, `set_rest_all`) for the old way; `perf_bench --props-ab` measures it. Meshes it draws are indexed
  (a structure's batch keeps the first mesh's indices: a non-indexed one after an indexed draws
  nothing). The bench: `experiments/prop_lab/` (README).

- **The prop factory** (`docs/briefs/prop-factory.md`): props in batches. Families written as kit
  files by generators (`tools/props/wagons.py`: the wheels and wagons, every wheel built down the
  tier ladder so it stands on its rim); organic shapes made in Blender (`~/bpyenv/bin/python
  tools/blender/props/build.py [--only=]`; bpy 5.0.1 on Python 3.11 via `uv venv -p 3.11` and `uv pip
  install bpy==5.0.1 numpy`; `common.py`: geometry in game space, UVs in metres, a part an object)
  into `assets/props/models/<id>.glb` (then `godot --headless --import`, commit the `.import`), drawn
  on members by `"draw": {"shape": "mesh", "model", "part", "at", "rot"}` (`PropKit.model_part`) or a
  loose prop's `"model": "glb:<id>"` + `looks`. Lathes and sweeps take `"at"`/`"rot"` (onto any axis).
  Contact sheets: `python3 experiments/prop_lab/factory_sheet.py --ids=a,b --out=DIR` (the lab's
  bridge `prop ID X Y Z [YAW]`: before the saloon, a townsman beside, noon and 21:30).
  `tools/props/coach.py` (#782): the Baron's coach (`baron_coach`) and its `strongbox`, on wagons.py's
  wheels. The kit keys it brought, in KitProp: `"hinges"` (`open_hinge(name, amount)`,
  `hinge_open`, `is_locked`/`unlock`; its members turned about the line, hung on its `"on"` members in
  `_hang_hinged`), `"shot_breaks"` (J: a member a ball breaks, which iron never splits: a padlock, a
  trace hook; `_any_bullet_hit`), `"carries"` (kit props put in as children on their floor:
  `carried(name)`), and data for the heist (`"seats_at"`, a member's `"plate": true`).

- **Props that shatter** (`GlassProp`, `src/props/glass_prop.gd`; kit `"kind": "shatters"`, made by
  `PropKit.make`): its model (PropModels' `bottle`/`lamp`) drawn batched (StaticBatch's `OWNERS`) over
  a frozen `Body` (DEBRIS, `ballistic_thickness` = two walls: a ball passes and `Events.bullet_hit`
  breaks it); its footing as KitProp's (and `KitProp.went_loose`); `breaks_at` (closing speed),
  `shatters_kpa` (Blast.overpressure_kpa through shielding; less, Blast's push wakes it), `heat_seconds`
  (FireSystem.fire_near); shattering: shards of its `glass` meshes, its `whole` groups as pieces,
  GlassCuts, the glass noise; a lamp's `OilLamp` children smashed (their hitboxes off: the prop is
  the hitbox), else `Events.liquid_spilled(at, liquid, litres, source)`.
- **What a prop holds** (`PropContents`, `src/props/prop_contents.gd`; a KitProp whose file has `holds`
  and `contents`, made in `KitProp._ready`): litres, the level from the inside's shape (a table of
  litres by height), `kg()` in `KitProp.mass`; `leaks` from members' `damaged` (a through-hole's outer
  end: an orifice, `flow` by Torricelli) and `Events.member_broken` (a side gone: a slot); each tick
  while one runs, the level falls, the jets (`Jets`, an ImmediateMesh of crossed strips along each
  parabola) are redrawn every 3 frames, and every 0.5 s each leak's litres go on the bus where it
  lands (`landing`); `on_loose` (from `KitProp.go_loose`): one body, sides whole, it rides in it (its
  mass added; `_burst` when that body breaks up), else `release` (the lot, round where it stood).
  Idle (no physics process) till it leaks. Kit files `like` another (`PropKit.definition` lays theirs
  over it): `whiskey_barrel`, `water_barrel`, `oil_barrel` are the barrel full.
- **Loose rigid props** (`LooseProp`, `src/props/loose_prop.gd`, extends GlassProp; kit `"kind": "loose"`:
  the spittoon, the tin cup): GlassProp's standing, footing, waking and blast throw; `shatter` means
  struck hard (a dent), `_on_bullet_hit` holes (`Mark` quads, both sides via `_far_side`) and knocks
  it by the momentum the ball lost (`bullet_hit`'s `mass`, energy before and after), `take_blow(at,
  impulse, blow_mass)`, `dent` (copies the model's meshes, vertices pushed in a smooth dish),
  `_spill` (tipped past `spills_below`, or holed under its contents' `level`); no `_heat`. A
  `"shape": "cylinder"` fit body (GlassProp) so it rolls; `roll_damp` its angular damping.
- **Props that are cloth** (`ClothProp`, `src/props/cloth_prop.gd`; kit `"kind": "cloth"`, made by
  `PropKit.make`; the bar rag `bar_cloth.json`): a `SoftBody3D` grid (`points`, UVs in metres, layer
  0, mask WORLD | BODY_PARTS | DEBRIS); `hold(man, side)` pins the points within `grip_radius` of
  his palm to his hand part, `hang_on(man, side)` its middle 2 x 2 on top of his shoulder
  (`shoulder_top`) to his chest part, `let_go`/`knock`; Jolt doesn't hold pinned points, so each
  tick it moves them (`soft_body_move_point`); the holder's hands and forearms are collision
  exceptions (and 0.6 s after he lets go). `Events.bullet_hit` (a ball within 16 cm of its middle),
  `exploded` (Blast.impulse on 0.12 m²), `doused`, a `shove` deed at its wearer knock it; FireSystem
  `small_fire` once `fire_near` its middle for `catch_seconds`; `soak(ml, at)` from
  `HumanBody.wound_under_hand`. Its texture is an Image painted in code (`paint`), updated as it
  bloodies and chars; the factory's painted cloth (`PixelArt.factory("bar_cloth")`, painted whole: reduce.py `whole` cuts it as painted, not rolled to tile) replaces the code's, its hem drawn on it (`hem`). Prof `cloth`
  (People). The lab: `experiments/barkeep_rag/`.
- **The mop and its bucket** (`MopProp`, `src/props/mop_prop.gd`, kit `"kind": "mop"`, `mop.json`;
  `MopBucket`, `src/props/mop_bucket.gd`, kit `"kind": "bucket"`, `mop_bucket.json`): the mop's handle
  a rigid body when free, fixed when STANDING (`stand_at`) or HELD (`take`, `hold_at(foot, lean)`,
  `let_go`); its head one SoftBody3D of `strands` (ClothProp's way: the tops on the ring moved each
  tick, `_keep_on_floor` keeps points above the boards, the bucket's body excepted). The head holds
  `water_ml`, `dirt`, `blood`, `other`; dragged wet it lifts `take_rate` x speed of what's under it
  (`FloorMarks.take`) and leaves a film of its own; in the bucket `_exchange` rinses it, `press`
  wrings it. The bucket (BucketLine's model, `bucket_model()`) holds water and what's rinsed in it,
  darkening (`murk`); `carry`/`set_down`, `empty_out` (on boards a spill, outside it soaks away),
  `fill`, `give`/`receive`. Prof `mop` (People). The lab: `experiments/mopping/`.

**Library woods, baked metal and the factory's doctor's batch** (#788, `docs/briefs/prop-factory.md`
"The recipe brought up to date"): kit looks `lib:<entry>/<age>[/top]` (`PropKit.dress_lib`, a member
drawn as a material library board by `PropKit.board_mesh`, the building lab's board mesh shared;
a member run to a profile in a library wood by `PropKit.lib_profile_mesh`, #873: the sides one long face
whose across runs round the outline, so the scan wraps it; a member's meta `draw` keeps its profile when
a library finish is laid over it later, as `Railing`'s rail does;
`lib_material` one a wood and age, indoors) and `pbr:<model>` (`PropModels.pbr`: a model's baked
`_albedo.png` and `_orm.png`, from `tools/blender/props/metal.py`'s finishes, the guns' recipes).
`tools/props/doctor.py` writes the doctor's kit files, `tools/blender/props/doctor_d1.py` their
models (`cushion`, `soft_box`, `drape`). A building's props are its spec's `dressing`, placed by its
build (`SpecBuilding._dressing` -> `PropDressing.place`, `src/props/prop_dressing.gd`; #844), in play and
in every lab alike, its glass props' fixed parts drawn by a `StaticBatch` under it (`-- --no-dressing`:
the rooms bare, the bench's before); `experiments/prop_lab/doctor/dress.gd` renders a batch's views from
`building.dressed` (the doors' leaves set aside). A kit
lamp's chimney is its light's (`GlassProp._take_hitbox` hands it to the OilLamp). A dressing lamp's
`light` is the OilLamp's foot (its light burns 0.22 m over it); `unlit` names the prop's meshes its own
light leaves alone (`PropDressing.OWN_LAMP_LAYER` through `OilLamp.cull_out`: a shade's white inside, which
still casts its shadow) and `flame_size` is its flame's width, for a soft edge from a shade's rim (#2163,
saloon B's gaming lamps). Cloth wipes
(`ClothProp.wipe_at`, a kit file's `wipe_rate`) and hangs over a rail (`hang_over`).

**Saloon B's props** (#866): `tools/props/saloon.py` writes batch S1's kit files (the bar's arm rail its own
kit, `bar_arm_rail`), `tools/blender/props/saloon_s1.py` their models (the faro layout and the wheel's
face printed by Pillow). A hanging lamp is a GlassProp hung by a hook (`"hangs": {"hook"}`: footed on
what's over it) that swings (`"swing"`: its model and lights on a `Swing` pivot, a damped pendulum driven
by its joist's acceleration, `push_swing`; drawn, no body) and whose body is only `"hit"`'s box. A kit
file's `"stove"` gives a KitProp a `StoveFire` (`src/props/stove_fire.gd`: a glow by the hour; going
loose lit, its coals as a `FireSystem.small_fire`). A member's `"solid"` is the share of its box that's
material (hollow iron, a tube; the rest still weighs as char, a fifth). Judged on the lab's stand (`experiments/prop_lab/saloon/s1_sheet.py`,
the bridge's `stand` and `prop_light`).
