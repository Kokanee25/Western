# Brief: material layers, dirt, wear, damp and chips by age and traffic (#1579; Sean, 2026-12-05)

Sean's plan on #953 (2026-12-05): before one building a week, two shared systems that lift every building.
This is one (the other: `bounce-light.md`). **Goal:** one way to put dirt, wear, damp, soot and edge chips on
every library material (wood, paint, floor, furniture, stone, plaster), driven by each building's age and use
and by where a surface is (its height, near a door, under a window, round a stove or lamp, along a walked
path), so a room reads used without anyone painting it. Sean, 2026-12-04 (#1556): "All the buildings also
look way too clean inside." First users: #1556 (lived-in walls) and #964 (floors and furniture), as layers
of this, not systems of their own. The vocabulary of marks is `docs/briefs/lived-in.md`'s; this is how the
material layers draw the ones that belong to a surface's whole area rather than to one member.

## What's there today (use and extend it, never a second one)

- **BuildingAge** (`src/structures/building_age.gd`, `config/building_age.tres`): `Structure.age_years` ->
  `wear()` 0-1 (`full_years` 30, `wear_curve` 0.7), seeded by the structure, nothing to save. Geometry only:
  boards gone, patched, kicked; sags and leans. "Interiors are left as built." **The layers' age input.**
- **The library's ages:** each finish names an entry and an age, new/few/old (`spec.materials.finishes`,
  `MaterialLibrary`); per-building material copies (`SpecBuilding._lib_material`, keyed entry/age/role).
- **scan_wood's use pass** (#901, `src/render/wood_use.gdshaderinc`): `use_wear`, `dings` (a spec's
  `materials.wear`), use roles in CUSTOM2.w (door leaf, tread, walk, kick, bar top, seat, grip): arrises worn,
  knocks, polish, grime round pulls, cuts and burns. **The member-scale marks; the layers sit over them.**
- **The traffic map** (`MaterialLibrary.traffic_image`, `set_traffic`; `SpecBuilding.traffic_ways`): R feet,
  G by a wall, laid on the floor plane. FL1 only; its path reads as a milky haze (#964).
- **Paint's own wear** (scan_wood `paint_*`: peel where water sits, fade, dust, yellowing), **stone and
  lime** (`rubble_stone.gdshader`: `drips`, inside `regions`), **PastStains** (#1187: old blood, soot up the
  boards over a smoky lamp), **char** (`src/fire/char.gdshaderinc`, the fire's), decals (`RoadPrints`, blood).
Each draws its own dirt its own way, in one material family; none knows where the doors, stoves or damp are.

## The design

### The wear context (one a building, built with it)
Built at `Structure.rebuild` after BuildingAge, seeded the same way, rebuilt each load (nothing to save):
- **Age:** `BuildingAge.wear(s)` and the spec's `use` (`traffic` 0-1, `smoking` 0-1, `damp` 0-1, `lean`
  0-1, `clean` 0-1: the hotel's public rooms high), per room where the spec has rooms.
- **A plan map** a building, RGBA8 at 10 cm over its footprint (the traffic map grown): R feet (walked
  paths), G by a wall (corners and skirting where dust and dirt gather), B damp (the cellar, the ground's
  low side, under a roof board BuildingAge took away, under windows), A spare (spills, a past's patch).
- **Sources,** uniform arrays in building space: heat and smoke (stoves, every OilLamp and its `smoky`, the
  bar's smokers' spots) up to 8; openings (doors and windows, from `light_openings`/`door_rect`) up to 16,
  each with its sill height and latch side.
- **Analytic bands** (no texture): kick 0-0.35 m, hands and shoulders 0.9-1.6 m, the ceiling's top 0.5 m.
Set on the building's own material copies, as the traffic map is now.

### The layers, in order (`src/render/wear_layers.gdshaderinc`, one include)
Each layer: **where** (a mask from the context) x **how much** (age and use) x **how it breaks up** (the
factory's wear atlas), and it changes albedo, roughness and the normal; later layers sit on earlier ones.

| # | Layer | Where | What it does |
| --- | --- | --- | --- |
| 1 | the material at its age | everywhere | the library entry at new/few/old (FN1's pores are this layer's, #964) |
| 2 | chips and edge wear | arrises (the board's box, CUSTOM1), door edges, the kick band, stone corners | reveals what's under: paint to primer to wood, limewash to stone, varnish to bare |
| 3 | abrasion and polish | the plan map's R, use roles (treads, bar top, grips) | the soft wood worn below the hard (relief, matte; not a pale wash), polish where hands slide |
| 4 | grime and grease | the hands band, round latches and door edges, behind chairs, round the bar | darker, satin; packed in joints and margins |
| 5 | damp | the plan map's B, from the floor up, under sills, under a roof leak | darker and cooler, a tide line, salts on stone and lime, mould low in a cellar |
| 6 | soot and smoke | a plume over each source, the ceiling band, tobacco by `smoking` over the upper wall | darkens and yellows; strongest overhead, fading down |
| 7 | dust | up-facing surfaces (the normal), ledges, the plan map's G, away from feet | pale grey, rough, on top of everything |
| 8 | the player's and the past's | decals and overlays (bullet holes, blood, char) | unchanged: theirs, drawn over the layers |

The member-scale use pass (scan_wood's `use_wear`, `dings`, roles) moves into layers 2-4 rather than staying
beside them: one place a mark is drawn. Paint's peel and dust, the floor's traffic and rubble_stone's drips
fold into layers 2, 3, 5 and 7 the same way.

### The texture factory's part
A **wear atlas**: tileable breakup masks (grunge, tide-line edges, chip shapes, soot streaks, dust speckle)
from CC0 scans by `scans.yml` (ambientCG, Poly Haven; `CREDITS.md` first), packed RGBA, 1024 square with
mips (~1.4 MB compressed), one for the whole game, made by `tools/textures/` and judged on a panel
(`--panels=wear`: one wall, floor and furniture set at three ages and three uses, a door and a window, a stove).

### Memory and cost
- Memory: the atlas once (~1.4 MB); a plan map a building (a 10 x 20 m saloon: 100 x 200 RGBA8, 80 KB; 24
  buildings ~2 MB). No per-member data beyond what members carry now.
- GPU: two texture reads and a few dozen ALU a fragment, the source loop culled to the 4 nearest a material;
  measured on the runner (`tools/gpu_render.py bench`) on saloon B and the store, before and after.
- CPU: the plan map painted at build (~ms a building; in the build's time, not the frame); none a frame.
- Shader compile: one include in the families' shaders; the first load's compile time measured (perf_bench).
- The bounce light (`bounce-light.md`) reads a surface's albedo after layers 5-7 (a sooted wall bounces less).

## How #1556 and #964 become its first users
- **#1556 (lived-in walls):** its references step stands (period photographs, in words); its "system" is
  layers 4-6 on walls (soot over lamps and stoves, grease at shoulders and door edges, kick scuffs, water
  under windows, tobacco), in wood, paint and plaster, plus pale ghosts where things hung (layer 8, a
  past decal). Judged as it says: saloon B's bar room, the store, the doctor's front room and a cabin.
- **#964 (floors and furniture):** FL1's worn path becomes layer 3's floor branch (relief, not haze) with
  dirt in the joints (layer 4) and the dusty band by the walls (layer 7, the plan map's G that doesn't read
  today); FN1's pores and ray fleck stay its own, as layer 1's base material.

## The steps (a session each; Opus medium unless it says)

**M1. The context and the include, no new look.** The wear context (age, use, plan map, sources, openings)
built with each building; scan_wood's use pass, the traffic map, paint's dust and peel moved into
`wear_layers.gdshaderinc`; a debug view that tints each layer's mask in false colour (the bridge, a shot
flag). **Judged:** goldens unchanged within tolerance (the move changes nothing); the false-colour sheet of the
undertaker and saloon B with the PR (a stove's plume over the stove, the door edges, the cellar damp);
`tests/test_wear_context.gd` (sources where the lamps are, openings matching `light_openings`, a seeded map).

**M2. Walls (#1556).** Layers 4-6 on wood, paint and plaster; the wear atlas. **Judged:** the materials
judge on `--panels=wear` (game or better, check 3 no tile tells), then the four rooms beside the period
references; two critic rounds at most; one GPU sheet for Sean. (#1556, 2026-12-08: the layers drawn with `big_noise`'s
breakup; the wear atlas moves to M3, where the floors' joints and dust need its shapes most.)

**M3. Floors and furniture (#964).** Layers 3, 4 and 7 on FL1 and the furniture; FN1's pores (layer 1).
**Judged:** the materials judge as #964 asks (FL1 toward the yardstick, FN1 fake -> game), at few and old.

**M4. Chips and edges.** Layer 2 on every family: paint to primer to wood, limewash off at the foot and
corners, varnish worn. **Judged:** the materials judge on the panels; the doctor's and the jail's trim close.

**M5. Every building.** Each spec's `use` filled (the lived-in pass, `lived-in.md`), the hotel's public rooms
kept clean; perf bench and the GPU bench on every interior view; goldens re-approved view by view in the same
merge. **Judged:** the undertaker's benchmark views and each later building's week (#953).

Order with `bounce-light.md`: B1 (the cellar) first, as the undertaker's week needs it; then M1 and B2
side by side (different files: render's shaders against RoomLight), then M2, B3, M3, B4, M4, M5.

## How it's judged overall

A room reads used for the years it's had and by the men who use it: dirt where hands, feet, smoke and water
go, clean where they don't; nothing repeating, nothing painted by hand. The hotel stays the cleanest; the
livery the oldest. Two judge rounds a session at most, then Sean; software for working rounds, the GPU for a
look's final round (#1565), each job's cost in the status entry.

## Links

#1556, #964, #901 (wear by use), #1187 (PastStains), #825 (floors and furniture), #928 (stone and lime),
`lived-in.md` (the marks and the spec's `use` and `past`), `material-library.md`, `bounce-light.md`, #953.
