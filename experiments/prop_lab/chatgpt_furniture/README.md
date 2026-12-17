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

See the `waiting on Sean` issue for the sheet; the numbers are filled in there and in the status entry.
