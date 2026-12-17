# ChatGPT's chair and card table, tested in the game (#1940)

The first furniture made by ChatGPT (Sean, 2026-12-14; `docs/briefs/chatgpt-assets.md`, #1931), brought
in as kit props **not in the game** (`in_game: false`, replacing nothing) and tested beside ours in saloon
B in the valley. The zips are in the private Character Studio, branch `claude/studio-chatgpt-coats`,
`inputs/chatgpt_furniture_2026-12-14/` (`saloon_chair_v2.zip`, `saloon_tables_v3.zip`).

## What came in

- **The chair v2**: its own kit file as delivered (`assets/props/kit/saloon_chair_v2.json`: our `chair.json`'s
  13 members, the same boxes, each drawn from its named mesh), `assets/props/models/saloon_chair_v2.glb`,
  1024 albedo, ORM, normal. LOD0 4,680 triangles (ours: 156). LOD1 not brought (the kit draws one mesh).
- **The square card table v3, variant 04** (JH, tally cuts): a kit of 12 written from its README and
  grain tags (`assets/props/kit/saloon_table_v3.json`: four planks front to rear, four aprons, four legs;
  each member's box the part's largest section, its grain the box's long axis as the `Grain_` tags have
  it). Dry pine: the game's `framing` timber. `saloon_table_v3_04.glb` (its image URIs pointed at our
  names by `import_assets.py`), on the 2K pine atlas from the chair zip (`saloon_table_v3_*.png`). 3,024
  triangles (our round card table: 772).
- Credited in `CREDITS.md` and the kit files' `_doc` ("made by ChatGPT, 2026-12"; their READMEs: original
  work, no third-party assets). Nothing else from the Studio branch is here.
- `PropModels.pbr` now reads `<model>_normal.png` when a model ships one (only these two do); the GLB's
  tangents survive `PropKit.model_part`.
- Textures imported VRAM-compressed with mipmaps (the lane's rule): the table's 2K set 11.2 MB of video
  memory (albedo 2.8, ORM 2.8, normal 5.6), the chair's 1K set ~2.8 MB; shared by every copy.

## How it's tested

- `tests/test_chatgpt_furniture.gd`: loads, sizes, tangents and normal map; a man sits at the table and
  gets up (thighs against the apron, against ours); kicks; a square and a grazing shot on a plank; a man
  dropped on the table at 1.5, 3 and 6 m/s (ours beside, and theirs in oak, and in oak with 25 mm
  planks); turned spindles and legs struck. Its printed lines are the numbers below.
- `render_valley.gd`: one ChatGPT set (table and four chairs, placed as `BuildingFurnishing` places ours)
  beside our card table 16 in saloon B's front room, in the valley; by day (software) and lamplight (GPU).
- `memory.gd`: memory a prop and a member, ours against theirs. `perf_bench.gd --stand-in=...`: the valley
  night with every chair and card table theirs.

## Results

Renders: `experiments/prop_lab/results/2026-12-17_chatgpt_furniture/` (critic composites and the blind
critic's notes in `critic/`). The sheet is the `waiting on Sean` issue. In short:

- Load: chair 13 members, 4,680 tris (ours 156); table 12 members, 3,024 tris (our round one 772).
- Sitting: thighs clear the apron by 0.6 cm at ChatGPT's 0.65 m, 5.1 cm at the game's 0.85 m; sit and
  stand clip no worse than ours (the game's motion clips ours too).
- Breaking: kicks, square hole, grazing split, a leg under a seated man all work. A man dropped splits
  the pine planks at 1.5 m/s (ours only cracks); at 6 m/s ours smashes, theirs loses one apron and stands.
  Turned parts crack in the record only (a crack is drawn on the box; drawn only once split full length).
- Cost (valley at night, every chair and card table theirs): draws +8.5%, triangles +10.5%, video memory
  +88 MB; one set in view is within frame noise. Memory a member: chair 58.8 KB (ours 22.3), table 48.9 KB
  (ours 32.0). Extra draws: PropBatch joins only texel-grid looks, not `pbr:`.
- Critic: the top reads raw new pine (yellow by day, grey at night), no wear, table and chairs don't match;
  a shot board turns dark brown under the voxel carve (ours to fix if taken).
- Verdict: FIX.

## The oiled set (chair v3, table v4), after the fix note

ChatGPT's revision (the Studio's `Props/Furniture/OiledSet/`): kits `saloon_chair_v3`, `saloon_table_v4`
(in_game false), no normal maps. The tests run both sets; renders `--set=v4`, in
`experiments/prop_lab/results/2026-12-17_chatgpt_furniture_v4/` (critic in `critic/`). In short:

- Colour as asked: table albedo mean sRGB (97, 68, 44) (was 140, 110, 82), chair (95, 66, 42); roughness 0.51.
- Sitting: thighs clear the apron by 2.6 cm at 0.65 m (was 0.6), 6.6 cm at 0.85 m.
- A chair leg under a sitting man snaps at 64 N·s (v2 and ours: 48, a boot's kick): the 40 mm legs.
- A man dropped: as v3 (pine planks split at 1.5 m/s; at 6 m/s one apron breaks, it stands).
- Memory and triangles as v3/v2 (the same meshes). Video memory: table 5.6 MB (was 11.2), chair 5.6 (was ~2.8, now 2K).
- A valley of them on today's main (GPU pod): draws 9,045 → 10,845, triangles 55.9M → 69.0M, render CPU
  13.2 → 14.9 ms; the same meshes as v2/v3, so the rise over last run's +8.5% is the scene (more in view), not
  the set. The cause is ours: PropBatch joins only texel-grid looks.
- Critic: table and chairs now one set, wear good (rings, tallies); still "ash-grey" by lamplight beside the warm
  floor (likely the 0.5 roughness sheen), no edge grime; the shot board and white splinters are ours.

### Pass 2 of the oiled set

ChatGPT's second pass after one more note (the same files replaced): top albedo mean sRGB (94, 64, 39), roughness
0.69 on the top (was 0.51), darker edges; chair seat edges rounded 2.25 mm. The same shapes: the tests' numbers
unchanged. Lamplight renders in `experiments/prop_lab/results/2026-12-17_chatgpt_furniture_v4b/` (`compare_*`:
pass 1, pass 2, ours). A little darker and warmer, less sheen; beside our chairs the same tone. No critic round
(the change is small; the last round's remaining faults were its tone and ours).
