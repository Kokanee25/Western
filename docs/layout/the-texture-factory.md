## The texture factory (tools/textures)

- **The deck and chips** (#1294): `draw_cards.py` draws the 1880s deck (its sources in its head) into
  `assets/textures/cards/deck.png` (8 x 7 cards of 120 x 168) and the clay chip's greys into `chips.png`; no calls.
- **Painted sidings** (the light pass round 2, Sean #321, $0.88): `material_lab.json` set
  `studio10p` uses `paint_woods.py`'s `new_woods` (a wood painted from another's boards: whitewash,
  barn red, pale green, ochre from `store_boards`; run on Actions, `people.yml` `textures:
  mlab:studio10p`), cut here (`--cut`, needs scipy) and promoted (`promote_woods.py`) as
  `woods/painted_white|red|green` (the ochre left out: a painted border). A building takes one by
  `front_wood` (town.json's `set`, `StreetDressing.BUILDINGS`); a new wood also needs its row in
  `ballistics_tuning`, `timber_tuning`, `voxel_damage_tuning`.
- **The material lab** (roadmap 1.4a, brief `docs/briefs/material-lab.md`): `tools/material_lab.gd`
  puts `MaterialStand` (`src/art/material_stand.gd`: wall, post and beam, deck, steps, boards at
  their real sizes, every cut end in end grain, no neighbour repeats) out west of town with the
  Studio's three men in front, under noon, golden hour and the saloon's lamps; `--material=` one
  wood on its parts, `--set=mlab_NAME` a candidate set, masks once a view, `numbers.json`;
  `--repeats` counts Main Street's side-by-side boards sharing a strip. `tools/material_measure.py`
  measures colour and detail against the men (`measure`), makes A/B sheets (`sheet`), the blind
  critic's crops (`crops`) and Sean's one-page pick (`pick`: a row a wood, the candidates across).
  A set's `light_bands` draws its woods in the blocks light at that many steps (`wood_bands`);
  the cut's `knots` and `poster` grades (round 6). Candidate sets: `tools/textures/material_lab.json` ->
  `paint_woods.py --set=NAME` -> `assets/textures/mlab_NAME/` (`raw` re-cuts kept paintings with no
  calls, `boards` paints more boards, `grade` fits a wood into the men's range when cut,
  `inherit`, `length` (longer boards), `props` (materials.json materials cut by `reduce.py --set`,
  as props or, painted as boards, as a wood of the set), `from_painting` (a wood cut from a kept
  painting), `budget` (paint_textures adds up a run's cost and stops short of it); the People
  workflow's `textures = mlab:NAME`); `OakStair` (`src/art/oak_stair.gd`, `--material=stair`) is
  the hotel's oak stair on the same bench; in a scene: `var s := OakStair.new(); s.solid = true;
  s.room = false; parent.add_child(s); s.build()` (a box a board on Layers.WORLD, the flight rising
  along its +Z from its origin, open side at x 0, landing at 2.47 m, a 3 m walkway off it toward -X
  railed at 1 m: `_walk_z()`), drawn in the game's
  `dark_oak` (woods set) and `stair_runner` (factory) since 2026-10-21;
  `PixelArt` lays an `mlab_` set as it lays the game's woods. A set's `"vram": true` imports it
  VRAM-compressed (BC7, high quality); `promote_woods.py --vram=WOODS` (or `--lossless=`) sets the
  game's woods' compression, the exterior ten BC7 since 2026-10-23 (Sean, #286). The men's style sheet
  `docs/concept/targets/9_studio_men.png` (`men_reference.py`) is what `paint_woods.py` and
  `paint_textures.py --style=man` send since 2026-10-21 (target 8 before).
  **Round 3, the weathering layer** (2026-10-21): texel_grid's `weathered` lays a stain sheet
  (`assets/textures/weather/stains_<set>.png`, four masks: R mud splash, G rain streaks, B grime,
  A sun-bleach; `stain_sheet.py`: `--procedural` free, `--from` a painted four-panel sheet,
  `--paint` one call) in the structure's own space where a mesh carries the frame (CUSTOM0 ground,
  drip line, amount; CUSTOM1 nails; `MaterialStand.WEATHER`); a set's `weathering` (palette,
  amounts, reaches, `painting`/`takes`/`pick`/`channels`) -> its lab.json -> `PixelArt._weathering`.
  The cut's board grading (`grade`/`grade_all`: `unify`, `unify_L`, `rows`, `highs`, `calm`,
  `seams`; `paint_woods.board_grade`). The lab's sets draw seams a pixel wide (`edge_aa`, the lap's
  butt a dark line); the game's woods don't until Sean picks.
  **The interior woodwork** (Sean's saloon picture, `docs/concept/targets/10_saloon_interior.png`;
  brief `docs/briefs/interior-woodwork.md`): `Profiles` (`src/art/profiles.gd`: cross-sections as
  data, runs of points smooth within a run: `rect`, `chamfered`, `rounded`, `bar_top`, `handrail`,
  `ogee`, `beaded`), `MaterialStand._profiled` (a profile run along a board, end grain on its ends)
  and `_take` (every board's strip pick); `InteriorStand` (`--material=interior`, or
  `interior_square` with every piece a box): wainscot with raised panels (`_panel`), casings, the bar
  and back bar, chamfered posts with brackets (`_cut`: a board cut to an outline), the gallery's
  joists, deck and balustrade (the oak stair's newels and balusters, a moulded handrail); its own
  views, men and lamps. The interior stain: set `studio_int` (`grade_all.target`: one L*a*b* for
  every wood).
- **In the man's hand** (2026-10-16, `docs/briefs/match-the-man.md`; target 8, the layered cowboy's
  model sheet): `paint_woods.py` repaints each wood's strips (stacked, with his sheet as the style
  reference and each wood's `WEAR`: dirt, stains, splits) and cuts them back along the painted seams
  into the same `woods/<wood>_b<k>.png`, seamless along the length (`--cut` re-cuts the kept
  `raw/woods_<wood>.jpg` with no calls; People workflow `textures = woods[:ids]`).
  `paint_textures.py --style=man` paints materials in his hand (`textures = man:<ids>`); those
  are `smooth` at 128 a metre with their own colours. Match views `man_store_golden`,
  `man_saloon_night`. `paint_reference.py` paints the judge's references (`references.json`).
  The close props (2026-10-17): `prop_wood`, `prop_felt`, `prop_pewter`, `shot_tin`, `prop_brass`,
  `prop_iron`, `prop_glass`, `prop_staves`, `prop_barrel_head`, `walnut` (the gun stock) are factory
  materials under the keys PropModels/ShotMatch already ask for, finer the closer they're seen (512
  a metre over 25 cm for the metals, glass and walnut); `PixelArt.factory_density()` lays a factory
  tile at its own texels a metre (textures.json), a multiple of the world's; `turn` in a material
  turns its painting a quarter round before it's cut. `PropModels.lathe` shares ring normals
  under `SMOOTH_CREASE` (turned props shade round, not in rings).
- **The texture factory** (`tools/textures/`): `materials.json` lists the world's materials (id =
  the key `PixelArt`/`WoodMaterials` ask for: floor, saloon_wall, dark_trim, shot_table, framing,
  weathered_pine, painted_ochre/rust, sign, road) and lettered signs (sign_saloon, …), each with a
  crop of a painting for colour. `paint_textures.py` paints them on OpenRouter (FLUX.2 [max]; run
  it on Actions: People workflow, input `textures` = all / saloon / street / ids; openrouter.ai is
  blocked from the workspace) into `assets/textures/raw/<id>.jpg`; `reduce.py` (runs anywhere)
  flattens the painting's light part way (`FLATTEN` 0.3: its lit side and each board's own colour
  are kept, docs/ART_REVIEW.md §8.3), wipes board joints (`boards`), makes it seamless, cuts it to
  32 texels a metre (`texels_per_metre`) with no pushed mosaic (`MOSAIC` 1.0), applies the judge's
  corrections in Lab (`grade`: `lightness`, `contrast` on L*'s spread, `chroma`, `hue` in degrees),
  snaps to a palette (28 colours a material, the road 32)
  → `assets/textures/<id>.png` + `textures.json`; and for `boards` materials cuts **each board the
  painting drew out as its own strip** (`board_strips`: the bands between its seams, seamless along
  the grain, the tile's palette) → `<id>_b<k>.png`; `WoodMaterials.get_material()` gives every
  member one strip by its ID (`strip_count`), so no two boards on a wall are alike and nothing
  repeats every 2 m (`docs/screenshots/textures/board_strips.png`); woods with no strips keep the
  tinted, shifted tile. `PixelArt.factory(key)` hands them out in place
  of the code-painted texture of that key (`use_factory` off = the old ones); the grid material
  sizes any texture by its own size; the ground shader takes `road`. Change a material's numbers
  and re-run `reduce.py` here: no new painting needed.
  Since 2026-10-15 (the road): a material's `height` has the model paint its relief from its own
  picture (`raw/<id>_height.jpg`, cut the same way into `<id>_height.png`, `height_blur` metres of
  its fine grain off); `smooth` cuts it with no palette or pushed mosaic; its own
  `texels_per_metre`; `median` false keeps small things (stones); the reference may be Sean's road
  picture (`PAINTINGS["road"]`); every call prints OpenRouter's cost.

**The material library** (#701, `docs/briefs/material-library.md`): scanned CC0 woods fetched on
GitHub (`tools/textures/scans/fetch_scans.py`, `.github/workflows/scans.yml`: the catalogue's sheets
while `tools/textures/scans/catalogue/` is absent, then `picks.json` -> `assets/textures/scans/<id>/`,
each with `meta.json`: source, licence, metres, `mean_linear`). Entries in
`config/material_library.json` (`MaterialLibrary.apply` sets `scan_wood.gdshader` from one at an age);
`SamplePanel` builds a panel; `tools/material_lab.gd --panels=rough|common|fine|long|shape`
renders them (south-west facing, noon / golden / night in a room with the saloon's lamps, `far` 5 m
and `near` 1 m, `--man=MODEL`); `tools/material_library_sheet.py` makes a family's sheet.
Trap: a copied `.import` keeps its source's `uid` and `path.*` lines: delete them and re-import.
Round 3 (#721): the 4K copies (`scans4k.yml` -> pool branch `claude/salt-creek-material-panels-tjivo2-scans4k`
-> git-ignored `assets/textures/scans4k/`, `MaterialLibrary.hi_res`); the lab's `--hires`, `--review`
(Sean's shots only), `--settle=N` (frames after a cut; 16-40), `--aa=taa`, `--panels=probe` (one shot,
dials varied; `--probe-aa` the viewport's AA instead); review renders at `--resolution 1920x1080`
(~5 min a shot here; 2560x1440 ~20). MetaHuman Sean beside the panels: lab only, never committed
(the Studio's build laid into `assets/people/`, `studio_in/` with its shaders and a wrapper,
`.git/info/exclude`).
The weave's bisect (2026-11-10): `--panels=bisect` (one flat panel, `scan_wood`'s `bisect` dial turning
the layers on one at a time, 99 all; `--bisect-from=N`, `--bisect-only=a,b`), `tools/weave_measure.py`
(a 2x2 checker's response per 100 of brightness). The materials judge: `docs/concept/judge/MATERIAL.md`
(a blind agent on crops of the wood only, against the Studio's AAA references read in place).
`tools/material_judge.py prepare --from=RUN --out=DIR --refs=<Studio>/references [--before=RUN0 --same]`
cuts a review run's crops and writes the judge's prompt; with `--before` a blind A/B (sets P and Q, the
key under `build/`). scan_wood's later dials: `contact`/`arris` (joints as shadowed gaps; a board's covered
edges in UV2, SamplePanel), `age_split`/`checks`/`end_rot` (few against old), `varnish_dark`.
**Eased edges** (#873): every library board's edges drawn rounded by the normal alone (scan_wood's
`edge_round`, radius new/old in m by age, `edge_round_end` the crosscut ends' share;
`MaterialLibrary.EDGE_ROUND` per class or an entry's own `edge_round`): each face takes its half of a
quarter round toward each of its edges (the board's box in CUSTOM1, the face's own side `v_side`), the
scan's detail laid over it by reoriented normal mapping; under a pixel it fades, so it never sparkles.
No geometry (a bevelled board mesh, `tools/edge_round_bench.gd` on saloon B's 7,287 boards: x2.25 vertices,
x3.6 triangles, x2.2 build time, +1.4 s);
silhouettes and collision stay square. A shaped board (role + 10: `PropKit.lib_cut_mesh`, `lib_profile_mesh`)
keeps its own normals and isn't eased.
**Wear by use and knocks** (#901): scan_wood's `use_wear` and `dings` (a building's spec
`materials.wear`, `SpecBuilding.WEAR_DEFAULT`; kit props `PropKit.LIB_USE`; entries may set them as
dials), drawn by the use pass before the varnish (helpers in `src/render/wear_layers.gdshaderinc`): the
arrises worn uneven and knocked (`knock_r` grows `edge_round` there), one dent or V-groove cut in a
14 cm cell at most, faded under a pixel; and by the board's use role (CUSTOM2.w mod 10; the look's
`/<role>`, `PropKit.LIB_ROLES`; a building member's meta `use_role`): 3 door leaf (latch at +Y, meta
`latch`), 4 tread, 5 walk, 6 kick, 7 bar top, 8 seat, 9 grip. They feed the varnish's `wear` (`urub`)
and draw pale, polish, grime, cuts and burns after it; their relief joins the eased edge's tilt.
**Paint** (#721's paint round, 2026-11-11): entries of family `paint` (codes P1-P6) lie `over` a wood
(`MaterialLibrary.resolved`: the wood's fields under the paint's; `panel_class` the panel's gaps;
`wood_class` the resolved class SamplePanel uses); `--panels=paint`; an `inside` entry adds the 1 m night
shot. scan_wood's `paint_*` (colour, primer, chalk, fade, peel where water sits, cracks, grain through,
relief, brush, sheen, yellowing, dust; `paint_inside` for a coat indoors; `paint_sun` the hot side) and
`bead` (beaded boards). A paint passes at an age into `approved` when the materials judge grades it game or
better with check 3 (no tile tells) passed; buildings take a finish by id (the doctor's `want`s). The
judge's rubric has a "Painted wood" section; rounds in `docs/screenshots/judge/2026-11-11_paint_r*`.
**Floors and furniture** (#825, Sean's picks 2 and 5 on #821): family `floor` entries (`floor_fir_worn`,
FL1) carry `traffic`: scan_wood's `traffic_map` (R feet, G by a wall; `MaterialLibrary.traffic_image`
paints it from ways and room rects, `set_traffic` lays it on the world's floor plane at a height), worn
paths pale and matte, dark by the walls; a building's floor takes its ways from its spec
(`SpecBuilding.traffic_ways`: doors, rooms, use points). Family `furniture` entries (FN1 oak, FN2 painted
pine, FN3 walnut) carry `furniture`: rubbed arrises, grease round pulls (role 2, the kit's
`lib:<entry>/<age>/front`), dust on tops, duller varnish in patches; their scans mapped small.
`panel_class` names the boards' class where `class` is the family. `--panels=floor` (SamplePanel's floor
room: a painted wall, a doorway, a path) and `--panels=furniture` (a chest of drawers on the fir floor).
**Stone and lime** (#860, #857 1a; from scans since #928): family `stone` (S1 `rubble_stone`) and `plaster` (PL1
`plaster_whitewash`, PL2 `rubble_whitewash`) drawn by `src/render/rubble_stone.gdshader` in the building's space: the
rubble a photo-scan of a wall (`wall_scan` stone_wall, `wall2_scan` old_stone_wall at `wall2_share`; albedo, normal,
roughness and height, the fetch's `"height": true`), hex-tiled with a height blend (`hex_cell`, `hex_blend`,
`mirror_share`) so a 30 m front shows no repeat and the cells' seams run through the mortar; `joint_level` the height
under which it's mortar (limewash, PL2's wash pooled, the pointing toward `mortar_color`). PL1 the scanned
white_rough_plaster toward the wash; dressed stone the rock scan (`face_scan`). Inside (PL1, PL2) a lattice corner fades out in the blend's score, not its weight,
and the lattice and wear noise are hashed by integers (`hi()`): the sine hash `h21` gave one lattice point two values
on the GPU across a triangle edge (straight seams, blocky flakes, changing build to build; #1522). S1 keeps `h21`. No screen-space bump (the cause of the
2026-11-13 rounds' outlines). Quoins at `corners`, `drips` streaks, inside `regions` by floor height and finish (the
undertaker's cellar is one). `StoneFinish` (`src/art/stone_finish.gd`) makes the material (each scan's maps and its
metres from meta.json), sets its space and gives each stone member a chamfered mesh (`piece_mesh`, `exposed`);
`SpecBuilding._stone_finish` uses it only once the spec's `materials.stone.want` is approved (or `"trial": true`, lab
only, never committed). `--panels=stone|plaster`. GPU review renders: `tools/shots_to_jpg.gd` after the lab keeps
the runner from shrinking them.
