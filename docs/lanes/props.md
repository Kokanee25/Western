# Prop lab: current state

Branch `claude/prop-lab-…` or `claude/props-…`; brief `docs/briefs/prop-lab.md`. May edit art's `src/props/`
and `assets/props/` (say so in each commit); members, fire or blast code go to gameplay. Replace your lines
at the end of a session; no history (`docs/status/`). Keep under 10 KB (a test fails the build over 12).

## How props are made
- Every prop is in `docs/PARTS.md` "Props". The kit: `assets/props/kit/`, `PropKit`/`KitProp`/`GlassProp`/
  `LooseProp`, `PropContents` (barrels that hold and leak).
- The factory's recipe (`docs/briefs/prop-factory.md` "The recipe brought up to date"): woods from the
  material library (`lib:` looks), metal the gun way (`pbr:`, `tools/blender/props/metal.py`), CC0 scans for
  natural things, Rodin pay-per-call for soft hero props, each prop checked against a period reference and
  judged blind in its room (`experiments/prop_lab/doctor/dress.gd`).

## Open
- **ChatGPT's asset brief** (#1931; `docs/briefs/chatgpt-assets.md`: paste-ready for Sean, then how we judge): first job the coffee grinder (replaces G2's `coffee_mill` stand-in), then the store's printed art. Conventions marked "proposed" are ours to confirm on the first delivery; LODs have no repo rule yet.
- **ChatGPT's chair and table tested** (#1940; `experiments/prop_lab/chatgpt_furniture/README.md`): kits `saloon_chair_v2`/`saloon_table_v3` and the oiled `saloon_chair_v3`/`saloon_table_v4` (in_game false); waits on Sean (#2022). Ours if taken: PropBatch skips `pbr:` looks (+700 draws); a voxel-carved mesh member draws as its box; each copy keeps its own mesh. Trap: saloon B's front room is hidden past ~5 m.
- **ChatGPT's props** (#1931 brief `docs/briefs/chatgpt-assets.md`; #1940 chair and table tested, `experiments/prop_lab/chatgpt_furniture/`, kits `saloon_chair_v2`, `saloon_table_v3` in_game false, v3/v4 fixed per #2022). Traps: PropBatch skips `pbr:` looks; a carved mesh member draws as its box; saloon B's front room hides past ~5 m.
- **The building planner** (#2019; `tools/props/building_plan.py`, `docs/layout/the-building-planner.md`): plan file in `tools/props/building_plans/` -> `docs/briefs/buildings/<name>-plan.md` and `-chatgpt.md`. Pilot: the barber's (12 new props, 4 ChatGPT days; the chair's size not in any catalogue read). Waits on Sean (A send / B change / C batch). The barber's building itself (its spec) is the building lane's.
- **The line shack's kit, L1 placed** (#1263; `tools/props/line_shack.py`, test `tests/test_line_shack_props.gd`; judge
  `docs/screenshots/judge/2026-11-26_line_shack_r2/`). Trap: the cabin test's player spot (3.5, 2.4) (README).
- **The undertaker's props, U1-U22** (#1181 ... #1794; `tools/props/undertaker.py`, its `make_spec.py`'s batches; README
  `experiments/prop_lab/undertaker/` ("U17"), test `tests/test_undertaker_props.gd`). Baked in
  `tools/blender/props/undertaker.py` (finishes in `metal.py`: **linear** colours, `grain_*`; a part's own grain by **`common.grained(part, along)`**
  (before `moved`; `moved`/`merged` carry it); `bench_oak` (`stains`, `dents`, `front_wear`, `glue`)).
  `BENCH_AT` (7.55, 6.85), `CARCASS_AT` (7.3, 8.35) (Sean's A, #1690); **`export_baked(fill=True)`** for a prop of thousands
  of tiny parts (islands bake black). **`slab` fans from the outline's middle: never slab a long
  notched edge whole** (U17's `_saw`). U19 (#1721): the embalming room laid out (the table turned
  across it at `EMBALM_AT`, 1.75 x 0.52 raw pine, sheets on a bench (the lantern over it waits on #1741: a body flips No Law's test), the shroud shelf on the cross
  wall; PastStains' `TABLE` offsets are building x/z), judged (`results/2026-12-08_undertaker_u19/`). U20-U21 (#1738, #1757): the casket, price list (`_text`) and fluids shelf CLOSE; the wet heaps DIFFERENT (Sean's A/B/C, #1776). U22 (#1794): the showroom and viewing room dressed (drapes with `drawn` on their window, `flame` candles, crepe, wreath, settee, catalogue, open casket); critic ~65%/~60%. Sean (#1806): the casket's lid stays off, chairs along the walls, the viewing coffin empty, the street window bare (coffins will stand in it to show dead outlaws). **A hung prop's nails must lie inside a member** (the test checks): one in front falls as placed and rubble keeps no dress. Left: a coffin in the street window, a stopped clock; the ice (U3-U9) and the dead (gameplay's) not. #1646 (art): the coffin half at x 3.9; the lumber room. Melt waits on Sean (#1539). Shared numbers: the upper-case names in `tools/props/undertaker.py`.
  **make_spec.py writes `config/buildings/undertaker.json`: edit the script, never the JSON;** run the whole factory. Keep clear: the store's
  floor along z 8.4 and x 6.9 and (1.2, 8.6); the workroom's z 9.8 from x 1.5 to 3.2, the hatch (x 3.33-6.39, z 9.35-10.25), the `carcass`
  place (7.3, 8.4) between the carcass and the saw horse (7.7, 9.15), the nail keg (6.3, 5.8); `watch_street` (7.95, 0.75). The workroom's front
  partition's face is at z ~5.52. `on` takes a prop's highest member: explicit heights. Run `--only=card_game` after dressing. Things lying on a board in a bake: lift them onto it
  (`floor_litter`'s `y_at`). The hearse waits for a level pad.
- **The general store, G1 to G4 placed** (#1139, #1172, #1182, #1192; `tools/props/store_g1.py`, `store_g2.py` (numbers, kits, `STOCK` per
  board; its main also writes G3's), `store_g3.py` (the post office's `post_case` and mail, ledger, day-book, ink, cash; G4: the hung
  `hung_pails`, `hung_ham`, `hung_lantern`, `hung_boots`, bar clusters 1 to 1.3 m wide), `tools/blender/props/store_g2.py`, `store_g3.py`
  (models; `bpy` 5.0.1 in `~/.venvs/studio`, ~1.3 min); plan, judging and what's next in `experiments/prop_lab/store/README.md`;
  refs `refs/store/`). `gen_spec.py` imports all three (drops G1's `west_shelves_d`); edit there, re-run `store_g2.py` then
  `gen_spec.py`. G4's critic (two rounds spent): counter books CLOSE (a `counter_top` view in `render_valley.gd` now sees them), hung
  goods still DIFFERENT: too big from the door's camera (the cluster at z 2.6 to 2.7), hams read as gourds, boots as slabs. Next G5:
  shrink or drop that near cluster, net and string on the hams, boots with an opening. The room's ceiling, posts, light are art's.
  Rodin sack and boots wait on Sean (#1175). `probe_shelves.gd` reports "BAD" for anything not on a board (hung, counter goods): read `moved`.
- **Saloon B's S5, the walls (#1030), merged with steps 1-6:** batch `S5` in `saloon_b_dress.py`: the back bar's every
  bay stocked, the **wall clock** (`WallClock`, a part: DayCycle's time, pendulum, tick, stops when shot through its works;
  `tools/props/wall_clock.py`, `tools/blender/props/wall_clock.py`), trophies (deer heads, the steer skull), the **rifle on
  pegs** (the game's own Winchester, `pbr:@<weapon sheet>`), spittoons, coat pegs, and #903's stage/dressing-room props placed
  (the footlights were #902's). The nude's place is beside the back bar (`NUDE_PLACE`, yard wall z 0.1-1.9). Critic round 1
  `results/2026-11-17_saloon_b_walls/critic.md`: skull, dress rail, trunk SAME; clock, rifle, deer head, mirror, screen,
  bottles CLOSE; spittoons DIFFERENT (the old drawn one reads as rocks: S4). **Steps 7-8 wait for #1032** (pictures and ads);
  the pronghorn is bought (up to $2, Sean #1042; no elk). No arm rail on the bar's top (Sean): the foot rail is the brass.
- **Saloon B, the New Occidental, is dressed by `docs/briefs/occidental-dressing.md`** (#1612): batches O1-O9 in order (O1 the opening
  critic and the bar's own props; S4's notes folded into O1, O6, O7; S5's steps 7-8 are O5, after #1032).
- **Next:** the lantern over the embalming table once #1741 is fixed (then the tray), the heaps by Sean's #1776; O1 (its issue holds the handover).
- **The booze, step 4 merged** (#1222; `docs/briefs/booze.md`, `tools/props/booze.py` brands/shapes/kits, `tools/blender/props/booze.py`
  model + the one label sheet `pbr:booze_labels`): 50 bottled brands on 10 bottle kits (`variants`; a dressing entry's `variant`
  names the brand, `booze.variant_of`), 5 stencilled casks. Placed: saloon B (back bar, bar, No Law's table, Riedl's kegs, a Burnt
  Hollow barrel), the store's top grocery board, the doctor's three. **Not yet placed:** the hotel's F brands and the Railroad
  Saloon's R and dumb ones (Lowry's barrel, Wiener's, Uranus...): place them when those buildings are dressed.

## Traps
- `bpy`: `python3.11 -m venv ~/.venvs/bpy && ~/.venvs/bpy/bin/pip install bpy==5.0.1 pillow numpy`; Vulkan:
  `mesa-vulkan-drivers`; a room view ~5 min.
- A kit prop's going parts (WallClock's hands) are walked by the building lab's `Checks.destructible`: they're listed there.
- A lavapipe view ~10-15 min; never two renders (or a render and the suite) at once. The valley render needs ~14 GB:
  on a 15 GB box add 8 GB swap (`fallocate`, `mkswap`, `swapon`).
- A fitted fixture is fitted to its members' own box: fit it smaller (G1's shelving, cornice and rail proud) and
  PropKit.fit squashes it, its boards no longer at the numbers its goods were placed by. `on` names its own batch only.
- New baked pngs import uncompressed without mipmaps headless: set their .import as the doctor's (mode 2, mipmaps).
- `gpu_render.py run FILE`: keep FILE out of `requests/render/` (that path is emptied first).
- A same-kind member thinner than 12 mm isn't "on" the one under it (CONTACT_EPSILON). The valley has no StaticBatch.
- A hung cloth needs `hang_over` (a bar slips between points).
- A use point on furniture (a bed, a table, a chair) names it (`prop`), or the fit check fails it.
- **Props wait for their event** (#1535): kit and glass props at rest don't tick (`resting`; one shared poll a class).
  What newly moves a prop calls its `wake()` (GlassProp `rouse()`), or waits for the poll's quarter-second look (or for ever).
- Glass props cost at rest: the doctor's ~270 add ~0.3 ms a frame at Sean's. Their fixed parts draw through the
  dressing's `StaticBatch` (Forward+ only: without `mesa-vulkan-drivers` the bridge is OpenGL and draws read ~2x).
- `model_paint` refuses a StandardMaterial3D; Rodin props need mipmapped paints.
- Every kit member is a physics body standing: put small things on a prop as its `dress`, give hollow
  members `"solid"` (the share that's material) or their weight is the box's.
- A kit prop is held only by what's under its own bottom (its local -y): turned on its side it goes loose. A
  lying thing is built lying (`beer_keg_side`): members by tier up its sides, feet whose four lowest corners
  are level and whose middles are over what it stands on (KitProp._set_down's ray is under each foot's middle).
- The lab bridge's `prop_light HEIGHT` takes the kit's `light_height` (the flame); the lamp goes 0.16 under it,
  as the game places it. A chimney whose flame isn't the table lamp's: `prop:chimney_glass@<y>`.
- The dev bridge's `stand` is the player's: the lab's is `prop_stand`; the S1 stand is on the road east (40, 0, -5.4).
- A repeated member's mesh draw isn't renumbered: lay meshed members out one by one.
- A sandbox under ~10 GB can't render the town or the valley; build the plugin with `tools/setup.sh` (the valley
  refuses to start without it). Vulkan: `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json`.
- A hanging lamp's hook goes 1 cm under a joist: they're every 0.305 from z 0.157 (dance floor), 13.417 (upper
  hall), 15.297 (rooms), underside 3.635 over the ground floor; the ties' 7.31 (`joist_z` in saloon_b_dress.py).
- The stand puts props in the wall's shadow at noon: everything reads blue-black there (both critics said so);
  `prop:mirror` paints a lamplit room, so outdoors it reads as a dark window. Judge in the room once placed.
- Saloon B's bars, chairs and walks are in the valley: any member added there (even to `bar`) shifts Jolt's
  contact order and tips CI's card-game chair tests (#834). Add props as their own kits, placed later.
