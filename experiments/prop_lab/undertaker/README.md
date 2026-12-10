# The undertaker's props, batch U1 (#1181)

`tools/props/undertaker.py` writes the kit files (29 props, members only: library woods, the kit's bare iron,
brass, tin and cloth looks, `glass:` tints; **no Blender**, no `bpy` in the session that made them).
`experiments/building_lab/undertaker/make_spec.py` places them (batch `U1` of his spec's `dressing`; re-run it,
never the JSON by hand). The period notes and what the building holds: `experiments/building_lab/undertaker/README.md`.
`tests/test_undertaker_props.gd` (each stands, weighs, is handed out; the hung ones have their nails; the batch's
member count and every look known).

## What each is, and against what

| Prop | What | Reference |
| --- | --- | --- |
| `coffin_hex`, `coffin_hex_open`, `coffin_lid` | the six-sided toe-pincher (1.95 m, shoulders 0.58), closed / open with a lined bottom and pillow / its lid alone; walnut, a moulded lid with a brass plate, brass bar handles | Habenstein and Lamers, *American Funeral Directing* (1955); the Smithsonian's and Bowers Museum's toe-pinchers |
| `coffin_rect` | the rectangular casket (2.0 m), raised lid moulding, handles | as above (coming in, 1880s) |
| `coffin_child` | a child's coffin, white-painted pine, 1.05 m | the undertaker's notes (README): a child's often white |
| `trestles`, `bier` | sawhorse pair 0.56 m; the parlour's bier: two trestles, two boards, a black cloth hung over with weighted hems | period bier cloths were black wool or crepe |
| `workbench`, `tool_rack`, `glue_pot`, `plank_stack` | the cabinetmaker's bench (oak top, quick-screw vise, dogs, a jack plane, saw and mallet on it), a peg board of saws, planes and a square, a hide-glue pot, seasoning boards on stickers | Roubo and the joiner's bench of the Peterborough museum; the 1880s Sears catalogue |
| `embalming_table`, `zinc_pail` | planed pine, a zinc-lined top sloping a degree to a drain at its foot; a pail under it | Renouard, *Undertakers' Manual* (1878); README: wood tables, porcelain is 1890s on |
| `cooling_board`, `sheeted_board` | the slatted board on splayed legs; the same with a sheet over it (lumps, nothing under) | Renouard 1878 |
| `embalming_pump` | a stand with a hand force-pump, red rubber tubes, an aqua jar and an amber bottle | arterial embalming by hand pump after the Civil War |
| `carboy`, `fluids_shelf`, `shroud_shelf` | a green glass carboy in a slat cradle; a shelf of jars and bottles; a shelf of folded muslin shrouds | the undertaker's stock |
| `ice_bin`, `corpse_cooler` | a plank box of ice blocks in sawdust; the zinc-lined cooler on legs with an ice pan and two blocks | corpse coolers sold from the 1870s |
| `coffin_rack` | two-tier racking for coffins, 1.55 m | |
| `safety_coffin` | a casket with a frame of two posts and a beam at its head, a brass bell and a cord from the lid | Vester's patent 81,437 (1868); a sample, plausible not common |
| `posing_stand`, `posing_chair` | the photographer's iron head-rest stand; a walnut chair with a dark cloth over its back. Never a body in it | README: the stand held the *living* sitter still |
| `hair_wreath` | a hair wreath in a deep walnut shadow box under glass | Victorian mourning work |
| `iron_lantern` | a sheet-iron lantern hung by its ring on a hook | |
| `hearse` | the box hearse: the buckboard's running gear stretched, pine deck, black body with glass sides, a roof with plumes in a cup at each corner, the driver's box | Habenstein and Lamers; Sayers & Scovill and Concord hearse catalogues |
| `harness_rack` | a leather horse collar with hames and a bridle with bit on a peg board | Montgomery Ward 1880s |

Nothing is made up beyond that: no photograph's "dead man posed on the stand", no porcelain table, no rubber hose
before the 1840s (it was there). What I could not source in this session (the archives are blocked here) is a
photographed reference for each: the prose above is from the period notes, not from a looked-at picture.

## Where each goes (building space: x west from the east corner, z back, y over the floor; cellar flags at -2.67)

Parlour: bier at (1.6, 2.9) facing 90 with `coffin_hex_open` on it (y 0.59); the wreath on the wall (3.19, 1.5, 2.0).
Showroom: three trestles at (4.3, 2.2), (6.0, 1.5), (8.9, 2.0) carrying casket, toe-pincher and the child's.
Workroom: bench (7.8, 5.92), its tool rack on the front wall (7.8, 1.6, 5.5), lid on trestles (1.0, 7.6), planks (9.3, 8.2),
glue pot on the stove (8.9, 11.3). Cellar, embalming room: table (7.6, 13.4) facing 270 (drain to the back wall, pail at
14.42), pump stand (8.6, 11.95), carboys at the west wall (9.05, 12.8 and 13.4), the fluids shelf on the cross wall (8.6, 11.32),
shrouds on the back wall (6.3, 14.55), the sheeted board (4.6, 14.35). Ice room: the bin on the back wall (2.25, 14.3), the
cooler along the east wall (0.85, 13.2) (the thick door's way in stays clear). Coffin store: the rack on the cross wall
(1.9, 10.4) with a toe-pincher below and a casket above, the safety coffin along the west wall (8.85, 8.7) facing 90, the
posing stand (7.75, 10.7) behind its chair (8.35, 10.7), the lantern on a hook in the east girder (6.47, 7.95). Yard: the
harness on the stall's back wall. **The hearse is not placed** (below).
The first placement of the safety coffin stood across the walk from the bulkhead to the stair's foot: the test
(`test_a_man_walks_down_into_the_cellar_and_up_the_bulkhead`) caught it; it lies along the west wall now.

## Judged (#1190, 2026-12-03): two blind rounds on the GPU runner, then Sean

`experiments/prop_lab/results/2026-12-03_undertaker_u1/`: `sheet.jpg` (target, r1, r2 by room), `r1/critic.md`, `r2/critic.md`
(renders by `tools/gpu_render.py run`, requests `requests/render/undertaker-u1-r1.txt` and `-r2`, $0.03 and $0.04).
r1's fixes: coffins in oak (the library's walnut is parked, it drew black), the open coffin's raised ivory bed, ruffle
and pillow, the bier's drape to near the floor, the zinc liner lifted (its tilt sank half into the top), the wreath 62 cm
on a cream ground, `glass:ice`, the coffin store's lamp past the rack (at 1.8 the rack hid it), a `bench` view.
r2 still: showroom coffins read as dressers on metal legs (the trestles' dark legs; the lid's brass plate reads as felt),
the coffin store black, the lining and drape lost in the parlour's dark, the embalming room's shelves read empty, the ice
bin low crates, most small props NOT SEEN from the building lab's room cameras. What's next is Sean's (the issue).

## Baked, U2 (#1474, Sean's A on #1468)

`tools/blender/props/undertaker.py` (bpy 5.0.1; ~1 min a model; `--only=coffins,trestles,bier,embalming,ice,cooler,rack,lantern`)
bakes the six props that carry the rooms the gun way; each member draws its part (`pbr:<model>`), the members are U1's
(physics, fire, breakage unchanged) but the ice bin's (walls 0.6, sawdust 30 cm deep, blocks 42 cm tall standing proud).
- Coffins: the toe-pinchers and the child's in stained pine and white paint, the casket in black cloth (the 1880s
  cloth-covered casket), each wall with a plinth and a moulding, a chamfered crown on the lid, silver-plated bar handles
  and plate; the open one lined: a tufted bed (drawn 10 cm over its member so the lamp reaches it), shirred sides, a
  ruffle over the rim and a frilled pillow. `safety_coffin` draws `coffin_rect`'s parts.
- `trestles` (and `trestles_short`, the bier's): planed pine A-frames, a brace across each A. The bier's pall: black
  crepe falling to the floor in folds all round.
- `embalming_table`: a scrubbed zinc tray, rim 4.5 cm rolled, a degree to the iron drain at the foot; dark streaks.
- `ice_bin`: planked walls, red-brown sawdust heaped round blue ice; `corpse_cooler`: a panelled case on turned legs,
  zinc lining rolled over the rim; `coffin_rack`: planed pine, chamfered.
- `iron_lantern`: a sheet-iron barn lantern, a hanging GlassProp (swings, falls with its girder, the globe breaks, the
  oil spills), lit [0, 24] by the dressing's `light` and `lit` (PropDressing took only 17 to 4 before).
Views facing the props in `render_valley.gd`: `showroom_coffins`, `rack`, `embalming_shelves`, `ice_bin`.

## U3, the critic's faults (#1477)

- **The lantern never glowed:** GlassProp lights only a model part named `Chimney*` (`_chimney_mesh`); its globe was `Globe`.
  Renamed in the bake and the kit file; `test_undertaker_props` checks the lamp takes it.
- **The jars were never drawn (U1's fault):** a member's `lathe` draw is placed in the prop's own space at its `at`
  (`PropKit.draw_mesh`), not round its member; U1's jars, bottles and carboys had none and drew round each prop's origin,
  under the floor. `turned()` gives them their member's `at`; `test_turned_members_are_drawn_where_they_stand` checks it. The
  hearse's plumes had it too. Dress `box`/`lathe` draws are in the prop's space as well.
- **The embalming corner:** the pump baked (`embalming_pump`: iron barrel, brass caps, lever, grip, red rubber tubes), the
  carboys in baked wicker (`carboy`: Basket on the cradle member), every jar's fluid (`glass:` amber, green, cobalt) and a
  paper label (`prop:canvas`) as dress lathes; the carboys by the pump (9.0, 12.5 / 12.98), the fluids shelf on the west wall
  facing the table (9.1, 13.75, facing 270): on the cross wall beside the reflector lamp it sat in the lamp's shadow and the
  views saw its end. `embalming_shelves` looks from the table's head into that corner.
- **Ice:** `ice` bluer (0.30/0.56/0.84; 0.50/0.71/0.88 drew white boxes in the warm lamps), its cracks bright (`craze_light`);
  the bin's walls 0.46 (`ICE_H`) and the sawdust 0.36 deep (`ICE_SD`), heaped higher: it shows over the walls.
- **The cooler:** its lid hinged open off the back wall's top (a `trim` member on the `furniture_top` wall), zinc inside with
  the glass face plate, strap hinges; zinc angles and a rim band on the case (`Bands`), the hasp on the front (`Hasp`).
- **Coffins:** `coffin_wood` lifted to 0.50/0.30/0.15; `coffin_pine` (new: `coffin_hex`'s shape in `pine_raw`, no handles or
  plate) on the rack's top tier for the black casket; the open coffin's bed drawn 7 cm under the rim (the parlour's wall lamp
  reaches it); `silver` a third metal and paler (as a 0.8 mirror it read black). A `lid` view for the workroom's lid.

## U4, U3's critic leftovers (#1487)

- **Ice:** a paler core (0.50/0.64/0.74) under a `glass:ice_shell` dress (a new tint in `prop_models.gd`: alpha 0.16, edge
  0.55, sheen 0.6), 6 mm proud of each block; the blocks' turns shared (`ICE_YAW`). Sawdust 0.34/0.19/0.10 with coarse
  chips (`flecks`, `mottle_scale` in metal.py), heaped 13 cm up the blocks. **Critic: white opaque cubes** ("sugar or
  plaster"), sitting on the sawdust, not sunk in it. Next: a bluer core again, the shell's sheen and edge lower, the blocks
  sunk 15 cm (their members lower, the sawdust's top over their feet).
- **Cooler:** the case in `zinc_scrubbed`, the angles plain zinc, square pine legs with stretchers, hinges at the lid's
  ends, an oval plate in a zinc ring. Shape right; **reads cream-white** under the warm lamps (as the embalming table's
  tray, the same look: "chalky white like paper"). Next: a darker, streakier zinc (~0.40 grey, more mottle) for both.
- **Open coffin:** `pine_raw`, satin 0.96, flatter ruffle and tufts. **Still read dark** with a grey-tan lining: it sits
  in the parlour's shadow side (the wall lamp behind it). Next: check its light in the parlour view before more finish.
- **Pump:** 6 cm barrel, heavy lever, three 12 mm hoses, a gallon jar: **CLOSE** (was DIFFERENT); the grip's pale pine
  glows like a flame (darken it); the jar unseen.
- **Fluids shelf:** three boards of tall amber bottles (24 bodies). **Still DIFFERENT:** `glass:amber` reads red, the
  bottles short and few from the view. Next: taller (0.34), a browner tint, more a board.
- **Rack:** 1.4 deep, two coffins a tier (`RACK_Z`; the `coffins` use point moved to z 8.95). **Still DIFFERENT:** the
  pine grey-brown in the store's dim light, a crossbar seen across the lower coffin (the upper tier's front rail).
- Critic: `results/2026-12-03_undertaker_u4/critic.md` (one round); GPU $0.035.

## U5, finishes under the lamps (#1490)

- **Ice:** core 0.30/0.48/0.66 (worn faces 0.62/0.76/0.86, not near white), `glass:ice_shell` fainter (alpha 0.10, edge
  0.35, sheen 0.3); the bin full to its 0.40 rim (`ICE_SD`), the blocks 15 cm into it (`ICE_SINK`: the kit's sawdust member
  stops at their feet; 25 cm broke that thin member under 55 kg blocks). **Critic: still DIFFERENT** ("small opaque
  grey-blue boxes"): to Sean (the cellar's warm light, or accept).
- **Zinc** (`zinc_scrubbed` 0.42 grey, mottle 0.95): the cooler went DIFFERENT to **CLOSE** ("a sheet-metal chest"); the
  tray now reads "matte grey felt with ink spots, not metal" (DIFFERENT): it wants sheen, not paleness. To Sean.
- **Rack:** `RACK_TIERS` (0.3, 0.9) and the upper tier's room-side (-z) rail set back to the middle on two middle posts
  (`RACK_MID_H`): the crossbar is gone. Still DIFFERENT: the pine grey-tan in the store's dim light (art's lamp), two
  coffins seen.
- **Fluids shelf:** 18 tall bottles in a new `glass:brown_bottle` two deep on two boards, four jars on the top: DIFFERENT to
  **CLOSE**. The pump's grip `turned_wood` (no flame); the pump itself read "a stub" this round (DIFFERENT, was CLOSE).
- **Open coffin:** its finish wasn't touched: the parlour's lamp is on the wall behind it and the room reads dark (art's light).
- Critic `results/2026-12-03_undertaker_u5/critic.md`, sheet `sheet.jpg`; GPU ~$0.12 (three runs). **Sean (#1500): the light
  stays, and the props needn't match the painting (an AI target): accepted as they are.**

## U6, the rooms dressed dense, the main props detailed (#1503)

Sean: "let's get this out of indie"; U5's blind placement critic: "rooms hold one or two hero props and little else".
Batch `U6` in `make_spec.py` (about 90 bodies; the kit's own props first), new kit props `BATCH_U6` in `tools/props/undertaker.py`.
- **Parlour:** two `chair`s facing the bier on its inner wall, a small `table` at the coffin's head with a `mourning_card`
  (black-bordered, on an easel), a `flower_stand` (turned pedestal, a black urn of dried everlastings and wheat) by the window.
- **Embalming room:** the pump's table 0.9 by 0.5 (`PUMP_TABLE`), a **brass pitcher pump** 0.44 high (body, spout, cap, an
  iron swan-neck handle) and the **red hose coiled** flat in loops beside it (`PUMP_COIL`), its end off the front edge; on the
  table the doctor's `instrument_tray`, a `drug_jar` and a round bottle (explicit heights: `on` reaches only its own batch);
  a `linen_shelf` over the cooling board (folded linen, one stained); a `tin_pail`, a second `zinc_pail`, a third `carboy`.
- **Ice room:** `ice_tools` on the back wall (tongs, a one-man ice saw, a scoop shovel, an ice pick, baked); three
  `melt_sawdust` (a dark wet heap in a glossy pool of meltwater, baked) round the bin and the cooler's drain.
- **Coffin store:** the rack 2.1 high with a **third tier** (`RACK_TIERS` (0.3, 0.9, 1.5), `RACK_BEARERS`: the top's four
  carry two white children's coffins end to end, a pine one behind); a floor stack (pine under a stained one) beside the
  safety coffin; `lids_leaning` (three lids stood on their feet against the front wall, baked; one body, their bounds);
  a second `plank_stack` on the cross wall; two `shavings` drifts (pine curls and offcuts, baked).
- **Detail:** `zinc_scrubbed` metal 0.8, roughness 0.26 (a sheen, colour kept), the tray's dark streak dress gone and its
  drain's rose wider with a dark hole; `coffin_wood` and `pine_raw` grain 0.85 (pine warmer, honey), the coffins' bar handles
  longer and stouter; the ice's edges melted round (bevel 3.5 cm), rime (`frost`) on its tops, its cracks stronger.
- **Traps met:** the building test's man walks the store along z 8.4 and x 6.9 (the stack and the lids moved off it);
  the valley test's man steps down onto the flags at (1.2, bz): nothing on the floor there; a hung prop's nails must be
  inside its member's box (the linen shelf's under its board hung on air and fell).

## U7, the front rooms dressed dense, U6's leftovers (#1506)

The U6 placement critic: "the back rooms read as working spaces; the front of the house is nearly empty". Batch `U7` in
`make_spec.py` (~50 bodies; the kit's own first), new kit props `BATCH_U7` in `tools/props/undertaker.py`, all baked.
- **Showroom:** the order counter under the office's window (the spec's own: "the order book on the counter"), the
  ledger and ink on it, a chair for the bereaved, a spittoon; a `price_board` (an easel, the prices chalked in lines: a
  pine coffin to the two-horse hearse) by the street doors; a `handle_board` (the trade catalogues' sample of trimmings:
  bar and swing handles, plates, lid screws on black cloth in a walnut frame) on the parlour's wall over the casket; a
  `linen_pile` (folded shrouds, a pleated satin lining sample) on a table by the alley window; sawdust by the workroom door.
  The child's coffin moved to the window's alley end (its middle is the `watch_street` place).
- **Workroom:** a `coffin_half` (a toe-pincher's bottom, head, foot and one side up, two handscrews on its side, a bar
  clamp head to foot, shavings in it; drawn by `coffin_pine`'s parts) on the trestles under the yard window, where the lid
  alone read "a bench"; the lid on the bench (explicit height 0.86: the vise's jaw stands over the top, so not `on`); a
  `clamp_rack` (three maple handscrews, two bar clamps) on the front wall over a third `plank_stack`; shavings under the
  bench and by the trestles, a nail keg, sawdust by the hatch, a pine coffin made up by the back wall, a tin pail by the stove.
- **Leftovers:** the floor stack both `coffin_pine`; `melt_sawdust` mostly water (the heap 0.34 by 0.24, 1.8 cm; three
  pools, `meltwater` wet-flag grey at roughness 0.015, not near-black); `linen_shelf`'s folds baked (`linen_white`, rounded
  slabs, rolled front edges); `zinc_pail` baked in `galvanised` (metal 0.45, rough 0.42, a spangle mottle) with its bead,
  ears and bail. New finishes in `metal.py`: `galvanised`, `linen_white`, `chalkboard`, `chalk`, `maple`.
- **Views** (`render_valley.gd`): `store_west` (the stack, the lids, the safety coffin), `pump_close`, `showroom_front`,
  `counter`, `workroom_east`.
- **Traps met:** a board standing on an easel needs a member under it (the easel's member stops at the ledge, its legs
  above drawn on it); `watch_street` at the showroom window's middle wants a man's room.

## U8, the props read right (#1511)

U7's critics: the trimmings board, chair, nail keg and pails SAME; the half-made coffin "a grey trough", shavings "chain on a
tray", linens "stacked plates", the wet floor "decals", the ice still "opaque boxes", the workroom "almost no tools on the bench".
- **Ice (the fifth try; U3-U7 all an opaque block, its blue and shell changed each round):** a different idea, not a sixth
  colour. Pond ice is clear at its rim and milky at its heart: each block is now a clear glass block (`Shell0..3`,
  `ShellChip`: baked geometry, edges melted round 4 cm, drawn by the kit in `glass:ice_shell`, alpha 0.3, edge 0.5) round a
  smaller milky core (`Block0..3`, `Chip`: `ice_core`, `ICE_CORE` 6 cm in from the faces, rounder, set high so the clear rim
  shows over the sawdust and the sawdust through it). U6's rime patches (white rectangles) read "stamped icons": gone.
- **Wet floor:** the white dashes run in lines on bare floor as well as the pools: the floor's (its joints, or the history's
  melt run, #1187), not the puddles' (art's floor). The pools are now see-through (`glass:meltwater`, `glass:damp` a wider rim
  under each), so the floor shows through them darker and their sheen is the lamp's; the heap is loose clods.
- **Shavings:** no sheet (the drift's `_heap` showed as a tray); 48 ribbons (`_ribbon`: 2.5-4 cm wide, 1.2 mm, loose spirals
  opening to a tail, squashed), the `shaving` finish paler (0.93/0.82/0.62). The same ribbons in `coffin_half` and on the bench.
- **Linens:** `_fold` a soft pillow (domed, lumpy, rounded sides) 5 cm thick (`LINEN_FOLD`), three stacks on the shelf, a
  towel hung over its front; the pile two stacks of 3 and 2, a sheet sagging over the table's front edge, the satin bigger and
  draped down a stack's front onto the table.
- **The coffin half made:** backlit under the yard window (x 1.0) it drew grey: the trestles moved to x 1.9, into the window's
  light (the `lid` work place to x 2.6); handscrews 0.36 long with 6 cm jaws and 14 mm screws, the bar clamp heavier.
- **The workroom:** U1's plane, saw and mallet were `dress` boxes at y 0.05: a dress draw is in the prop's space, so they lay
  on the floor under the bench. `bench_tools` baked on its top (`BENCH_TOOLS`: a coffin's side board, a wooden jack plane on
  it, a try square, a beech mallet, two chisels, offcuts, shavings); the lid off the bench (it covered the top); the
  undertaker's coat and hat on `coat_pegs` by the bench (6.05, 1.6, 5.52); the order counter `store_counter` (oak, drawers).
- **Critic** (`results/2026-12-04_undertaker_u8/critic.md`, one round; GPU ~$0.07, two runs): coat SAME/CLOSE; counter
  and linens DIFFERENT to CLOSE; still DIFFERENT the ice ("glass shells with a bar of soap inside"), the melt's clods
  ("cutouts"), the coffin half ("a grey trough" even in the window's light: so not only the backlight. Its parts are
  `coffin_pine`'s, baked with the lid on: the inside faces likely took the bake's occlusion dark; untested); the bench's tools
  too small from the `bench` view (6 m) to read. The meltwater 0.4 alpha vanished on the dark floor (0.62, sheen 0.75 shows).
- Bodies: +8 (the coat pegs), -1 (the lid). Views: workroom_east, bench, counter, showroom_front, store_west, embalming, ice,
  ice_bin (`requests/render/out/undertaker-u8/`).

## U9, the last DIFFERENTs (#1517)

- **The half-made coffin's grey was not the bake.** `coffin_pine`'s albedo and occlusion are pale on the inside faces
  (occlusion 252/255 in its islands) and its walls' normals point in: the bake was clean. Facing 90 its one long side stood
  between the yard window (x 0) and its inside, which took only the room's fill: turned to 270, its open side to the window.
  It bakes its own box now (`coffin_half`: Base, Wall0, 1, 2, 5 in `pine_fresh`, paler than the stock's `pine_raw`); the
  handscrews' `maple` paler (also the clamp rack's and the bench's mallet and plane).
- **Ice, the sixth try, not a colour:** no opaque core. The core's shape is glass too (`Block0..3`, `Chip`, not baked),
  `glass:ice_milk` (0.82/0.88/0.92, alpha 0.42) with a **negative edge** (-0.9: `bottle_glass.gdshader` thins it toward
  its outline), so the cloud fades into the clear `ice_shell` instead of ending at a face.
- **Melt:** one low soft heap (6 cm, its grid's skirt under the flags: `_heap(floor=)`; the old heap's flat skirt was a
  plate round it) in `sawdust_melt` (the bin's red-brown, wetter) and four round clods.
- **Bench:** a `bench_close` view in `render_valley.gd` (from 1.7 m in front of it).
- **Workroom:** `boards_leaning` (new: six pine boards on end against a wall, one body) on the back wall (6.4, 11.67) and
  the yard wall (0.36, 9.0); shavings `_e` by the trestles and `_f` at the bench's end; the tool rack full (chisels in a
  strap, a drawknife, a hammer, auger bits, a gauge: drawn on). Bodies +4.
- **Fixed:** `tools/props/undertaker.py` crashed at `corpse_cooler` since U8 (an old three-argument `ice_shell` call), so
  every prop after it in the batch (U6's and U7's, `coffin_half`'s draw) was not rewritten: `ice_box_shell` now, the
  cooler's file unchanged byte for byte.
- **Critic** (`results/2026-12-04_undertaker_u9/critic.md`, one round; GPU one run): **the ice, the coffin half, the bench's
  tools and the boards CLOSE**; the melt ("turtle-shaped pads"), the shavings ("paper scraps") and the drawn tool rack ("a dark
  poster") DIFFERENT; the workroom ~35%: an empty middle (the target's bench stands in the floor with a carcass on it).

## U10, the workroom busy (#1520)

- **The room's middle:** a second working place, `mid_trestles` and `coffin_carcass` (new, 5 bodies) at (5.0, 7.75) along x:
  a toe-pincher's bottom and both sides bent round the shoulders (`CARCASS_WALLS` 0, 1, 3, 4), no head or foot, a handscrew
  pulling the foot ends in, a bar clamp across the shoulders, a panel saw across its head; a `carcass` work place at
  (5.0, 7.05). Clear of the hatch, its walk, the `lid` and `bench` places (the walk test passes).
- **Shavings:** a carpet, not a heap (`SHAVINGS_SPREAD` 1.6 by 1.1 m): 240 tighter, narrower ribbons lying flat, thickest
  along a streak and thinning to strays; `shavings_g` round the trestles. The `shaving` finish was a near-white: the
  finishes are **linear** colours (0.93/0.82/0.62 baked to a greyish 194/183/160): pine's honey now, its grain, darker edges.
- **The tool rack baked** (`tool_rack`, `TOOL_RACK` a 2 m peg rail at 1.95): two lid templates, two panel saws (tapered
  blades, closed handles), a brace, a drawknife, a hammer, a try square, seven chisels in a strap, a jack and a smoothing
  plane on a shelf; no panel behind them.
- **Melt:** one heap by the bin (`melt_b`, `melt_c` gone); three ragged slumped lobes (`_lobe`), no round clods (the
  "turtle's legs"), 110 crumbs and fibres strewn into the water; the pool half as wide again; `meltwater` sheen 1.0.
- **Pine** (`pine_raw`, `pine_fresh`): darker and more saturated (linear), the grain full, a broad figure (`grain_wide`)
  that survives at 3-6 m. Rebaked: trestles, coffin_half, boards_leaning, bench_tools, clamp_rack (not the cellar's
  coffins, rack or lids: they keep the old pine till rebaked).
- Bodies +10 (trestles 6, carcass 5, shavings 1, melt -2).
- **The tool rack was in the wall:** the front partition's face is at z ~5.52; U1's rack at 5.5 showed only its dress boxes
  (4-7 cm proud). The baked rail and saws at z 0-0.03 drew nothing in the first GPU run: at 5.535 now.
- **Critic** (`results/2026-12-04_undertaker_u10/critic.md`, one round; GPU two runs): **the tool rack and the carcass CLOSE**,
  the workroom ~40% (U9 35%, "spread thin, walls bare"); shavings DIFFERENT ("confetti", not drifts heaped under the work), the
  trestles and clamp jaws DIFFERENT ("near-white, grainless"), the melt DIFFERENT ("a stain"): to Sean, #1539. Next: #1540.

## U11, the workroom crowded (#1540)

- **Shavings in drifts:** `shavings_drift` (new, 1 body; `DRIFT` 0.84 by 0.52 m, 8.5 cm): ~230 curls of every size heaped over
  a core (`shaving_deep`) banked to its back (-z), seven jack-plane springs (`_long_curl`, `_ribbon(drift=)`: 20-40 cm) over its
  crest and down its front, 45 strays. Placed under the bench's front, between both pairs of trestles, against the alley wall
  at the bench's end (U7's `shavings_f` gone) and in the back corner. The carpet's sizes varied, eight springs in it. Trap: a
  skin's thickness stands ABOVE a grid whose normal points down: its skirt must sit ~1.4 cm under the boards (the drift's core
  and the sawdust drew a pale flat sheet at -0.4 cm).
- **The trestles:** baked 178/147/103 in `pine_raw` (pale) and the grain only ever ran along the part's X, so across the legs
  and beam. `pine_worn` (their own: handled, dirty, linear 0.15/0.092/0.05, bakes 93/73/54) and a finish's `grain_axis` (x, y,
  z; `pine_worn_y`, `_z`, `pine_raw_y`, `maple_y` ...). `maple` darker (linear 0.36/0.21/0.09): the handscrews, mallet and
  plane; coffin_half, clamp_rack, bench_tools, tool_rack, coffin_carcass rebaked.
- **The walls:** `saw_horse` (new, 2 bodies: a board ripped on a joiner's horse, the saw in its kerf, sawdust, a strip on
  the floor) in the open floor by the alley wall (7.5, 8.55); a second `boards_leaning` on the alley wall (9.41, 9.8); `broom`
  (new, 1 body) in the corner by the parlour's door (0.45, 5.75). Bodies +8 (batch `U11` in make_spec.py).
- A `workroom_west` view in `render_valley.gd` (its camera at the carcass's side: the carcass fills its foreground; move it).
- **Critic** (`results/2026-12-04_undertaker_u11/critic.md`, one round; GPU one run, ~$0.04): **shavings CLOSE** (U10
  DIFFERENT), **trestles and clamps CLOSE** (U10 DIFFERENT), the saw horse CLOSE; the room ~40% ("spread thin"). New: the pine
  boards and coffin shells read "straw" and "burlap" (`pine_fresh`/`pine_raw`'s streaky grain at room distance), the bench top
  "bare, smooth, painted"; the broom barely reads.

## U12, the pine reads as boards, the bench worked on (#1547)

- **The grain along each board:** a finish's grain ran along the part's x (U11's `grain_axis` only for a whole part): a
  part now carries its own wood coordinates (`common.grained(part, along)`, baked from a `gco` mesh attribute; `moved` and
  `merged` carry it). The leant boards and lid templates grained along their length; each coffin wall (`_walls`) along its
  own edge (the head, foot and slanted shoulders took it across: "burlap"). Every baker's other parts unchanged.
- **Planed pine, not straw:** `pine_fresh`'s ~6 mm streaks hashed at room distance: coarser (`grain_fine` 11), fewer octaves
  (`grain_detail`), a broader, softer figure (`grain_wide_across`); `pine_heart`, `pine_sap`, `pine_rough` its stock board to
  board. `boards_leaning`: each board its own stock, lean and twist, overlapping (leant on the one behind, pushed clear of
  its face: never through it) or a gap apart; parts Boards, Rough, Heart, Sap.
- **The bench:** its top and shelf baked into `bench_tools` (`Top`: three oak planks, `bench_oak`: worked dark, glue
  `stains`, `dents`, the front edge rubbed; `Shelf`: `pine_worn`); on the top a fore, smoothing and rabbet plane, four
  chisels, a marking gauge, a pencil, a tin of nails (some spilt), 30 more curls heaped on the board and along the back
  rail; on the shelf a tool tote with handles in it, a jointer, five offcuts, an oil can, curls. Dress only: no new bodies.
- **The floor between:** `floor_litter` (new, 1 body: the board): a 2.2 m trail of shavings thinning to strays, the
  wedge offcuts a toe-pincher's shoulders leave, short ends, nails, a coffin board dropped across it; placed bench to
  carcass (6.3, 7.1) and carcass to the half-made coffin (3.3, 7.05), batch `U12`. Bodies +2.
- The broom by the bench's west end on the front partition (5.72, 5.75); `workroom_west`'s camera at (3.6, 2.75, 6.2).

- **Critic** (`results/2026-12-04_undertaker_u12/critic.md`, one round; GPU one run): **the leant boards SAME/CLOSE and the
  coffin shells planed pine** (U11 "thatch", "burlap"); the bench's tools and shelf CLOSE (U11 bare); the room ~50% (U11 40%).
  Still: the bench top "flat, unworn" at room light, the floor between stations bare, the litter "a straight strip", the
  shavings "pasta" (one size), the carcass's open head reads "a crate", the saws flat cut-outs. Next: #1552.

## U13, one crowded corner, the bench top worn (#1552)

- **Pulled together** (Sean's A on U12): the carcass, its trestles and their drift from the room's middle (5.0, 7.75) to
  a metre in front of the bench (7.3, 7.65), the `bench` place (7.8, 6.65) between them; the `carcass` place to their far
  side (7.3, 8.4); the saw horse behind them by the plank stack (7.7, 9.15); the litter trails from the carcass's head
  across the middle to the coffin half made. **A coffin on the bench** as in the target: `coffin_bench` (new, 1 body), a
  child's toe-pincher (`CHILD_HEX`, 1.09 m) glued up at the bench's east end (`BENCH_SHELL`), the bench's tools moved round
  it (the board being planed at the vise's end, its planes and square on it, the chisels and gauge along the front).
- **The carcass's head board** on (`CARCASS_WALLS` + 5; +1 body): its open end read "a crate frame".
- **Shavings:** `_ribbon` 0.6 mm thick (1.2 read "pasta"); `_chip` (small open part-turn curls) and `_fine` (a
  sawdust-fine layer of chips, `shaving_deep`) in `shavings`, `shavings_drift`, `floor_litter` and on the bench;
  sizes from chips to springs. `floor_litter`'s trail bends (an S, a third of a metre off straight) and breaks into
  kicked clumps with bare boards between; its offcuts 28 mm, eased edges, `pine_heart` and `pine_rough` (`Ends`).
- **The bench:** its legs, aprons and ends baked (`Leg0..3`, `Apron_b/f`, `End_w/e`, `pine_worn`, grain along each
  piece) in place of art's `wood:framing` ("bark"); the top's planks heightfields (`_bench_plank`): dished 4.5 mm where
  it's planed, eight saw kerfs into its front edge; `bench_oak` a shade lighter, a broad paler band along its front
  (`front_wear`), amber glue drips (`glue`), its stains softer. **For art's M3** (#1631, the furniture's wear layers): a
  grime layer darkest at the back and in the tool well, oil and handling sheen along the front edge, glue runs down
  the apron under the vise, a paler scrubbed patch where the planing's done, cut marks across the grain.
- **Saws:** `_saw`'s teeth 4 mm at a 5 mm pitch, a skewed back, a fuller handle with its horns, three brass saw nuts
  (`Nuts` in `tool_rack`, `coffin_carcass`, `saw_horse`).
- Bodies +2 (batch `U13` in make_spec.py; the carcass's head).
- **Critic** (`results/2026-12-06_undertaker_u13/critic.md`, one round; GPU ~$0.025): the room 40% (U12's critic 50%); the coffin on the
  bench and the carcass read right (no longer "a crate"). Still: the wall saws black (the rack's `steel` mirrors the dark wall), the
  boards, coffin half and saw horse far from the bench corner, the litter "a path", the bench top unworn at room light (M3). The
  fine layer's `sawdust_dry` drew white: re-baked in `shaving_deep`; its 4 mm dust lobes still drew pale blue-white in either finish (`undertaker-u13b`): left out (`_fine(keep_dust=)`), the chips kept; not re-judged.

## U14, the corner closed up, the saws steel (#1652)

- **The wall saws:** their blades a part of their own (`Blades` in `tool_rack`) in a new finish `saw_hung` (metal.py: grey steel
  at metal 0.35, rough 0.5, freckled): in `steel` (metal 0.8) they mirrored the dark wall boards, "pure black silhouettes".
  The rack down 1.95 -> 1.85 and `bench_close` aimed at 2.3 (was 1.95), so the handles and their brass nuts are in its frame.
- **Pulled to the bench:** `boards_alley` from the alley wall's z 9.8 to beside the bench's east end (9.41, 7.17), between
  the wall lamp (z 6.3) and the window (from 7.75); `drift_wall` into the corner at the bench's end (z 6.1); the clamp rack
  from beyond the showroom's door (3.45) to the wall over the bench's west end (6.1, 1.8), beside the tool rack, over the
  broom. The coffin half stays at (3.9, 7.6): toward the bench it meets the showroom door's walk (x 4.9) and the carcass's
  trestles (from 6.33), and its `lid` place, drift and litter go with it. Bodies unchanged.
- **The litter** (`floor_litter`, both): its shavings heaped at its two ends against the works it joins (clumps weighted
  1.5 and 1.1 there, piled up to 1.4 cm), its middle three light clumps and 12 strays (30); offcuts 2 wedges and 2 ends
  (5 and 4), both in the end heaps; nails 5 (10).
- **The bar clamps** (`coffin_carcass`'s `Iron`, `clamp_rack`'s `Bars`): `iron_grey` (a dull grey mill-scaled iron) for
  `cast_iron`'s black; the carcass's bar deeper (50 by 20 mm), its screw threaded (a ring each 4 mm) through a boss, a
  tommy bar through its end.
- **For art's M3** (#1631) the U13 list stands (grime darkest at the back and in the tool well, oil and handling sheen along
  the front edge, glue runs down the apron under the vise, a paler scrubbed patch where the planing's done, cut marks across
  the grain); add: a dark ring where the glue pot and the oil can stand, and the top's front edge rounded over by wear.
- **Critic** (`results/2026-12-07_undertaker_u14/critic.md`, one round; GPU ~$0.04 with a failed first pod): the room 40%; **the saws
  CLOSE** (U13 DIFFERENT: handles, nuts and tapered blades read; no teeth or shine), **the shavings "concentrated round the trestles and
  bench"** (no longer "a path"), the chips still grey-white flakes; boards CLOSE. Left: `workroom_east` and `lid` look into #1646's
  partition (re-aim), the bench against the wall, the light and floor (art's). The slimmed floor props (#1656: 512 atlases, coarser
  curls) judged the same as U13's by eye in `bench_close` and `workroom_west`: kept.

## U15, the bench into the room, the views re-aimed (#1675)

- **The bench stands out in the room** (U14's critic: "against a side wall instead of standing in the room"; the target's is
  free-standing, angled): its middle from z 5.92 to 6.27, turned 6 degrees (`BENCH_AT`, `BENCH_FACING` in make_spec.py),
  its east end 0.28 m off the front partition, its west end 0.53; the tool rack and clamps stay on the wall behind it. What
  goes with it is placed by `by_bench(dx, dz)` (along it, out of its middle): the coffin on it, `drift_bench`, `shavings_c`
  and the `bench` place, now (7.63, 7.02), west of the middle between the bench's front (6.62) and the carcass's trestles
  (from 7.31). Clear of the nail keg (its west end from x 6.57), the boards on the alley wall (its east end at z 6.49), the
  showroom door's walk, the carcass and its place. It can't go further out without moving the carcass (Sean's A on U12
  put it a metre in front of the bench).
- **The views:** `lid` and `workroom_east` looked west into #1646's partition ("only a dark wall"): `lid` now from inside the
  showroom's door down onto the coffin half (5.6, 6.1 -> 3.7, 8.1); `workroom_east` from just inside the showroom's door
  east to the bench corner (5.0, 6.3 -> 9.0, 7.1; software checks: from the coffin half's side the half filled the
  frame, from the front wall's west corner the showroom door's leaf did).
- **The chips:** the fine layer ("flat grey-white flakes, confetti") is left out of `shavings`, `shavings_drift` and
  `floor_litter` (drawn still, for the rng, so the judged offcuts stay where they were); the curls carry the floor.
  `shaving` warmed to the target's blond ((0.68, 0.40, 0.14), was (0.74, 0.49, 0.23)): every curl, on the bench and floor.
- **The wall saws:** a tooth line of its own (`Teeth` in `tool_rack`, `_saw(teeth_line=)`: a strip 9 mm deep along the
  teeth over both faces) in `saw_teeth` (bright filed steel, metal 0.55, rough 0.32); `saw_hung` a little more sheen
  (metal 0.45, rough 0.42).
- **Not the props':** the room's light ("dim grey-green, cold blue highlights") and the floor ("dark reddish varnished") are
  art's; the bench top's wear is art's M3 (#1631, the list in "U13" and "U14").
- **Critic** (`results/2026-12-07_undertaker_u15/critic.md`, one round; GPU ~$0.023): the room 40%; the two views fixed (no dark wall).
  Shavings CLOSE -> DIFFERENT: warm now but "chunky flakes in tan, brown and near-black, cornflakes": the near-black are likely the
  single-sided curls' back faces (U16: two-sided ribbons, or a thickness, and thinner, paler curls). The bench still reads "against the
  wall" at 0.3-0.5 m: further out needs the carcass moved (Sean's A on U12 put it a metre in front): asked on a `waiting on Sean` issue.
  The saws still "toothless, matte": the 9 mm tooth strip doesn't show at room light (U16: a wider bright edge, or a lamp's glint).
  Software checks of the two views on the way (`workroom_east` twice moved, see above). `test_save_game`'s restore timing failed once
  (1558 ms of 1500) under the full set, passed alone.

## U16, the curls' black, the saws, the bench out in the room (#1692)

- **The dark flakes were the bake's, not back faces** (the curls' normals all agree with their winding): `shavings` packed
  ~35k curl triangles into a 512 atlas with a margin an island, so most islands were smaller than a texel, Cycles baked
  nothing there and they read the atlas's black (62% of the curl vertices sampled albedo 0, occlusion 0 in the ORM). And
  a 0.6 mm curl is all "edge" to the bake's 2.5 mm bevel (worn to the darker `under`), its inside a 1-2 cm hollow to the
  12 mm AO (grimed toward near-black). Fixed: `export_baked(fill=True)` spreads the baked texels into the empty ones
  (nearest first; albedo and ORM) for every prop that carries curls and the tool rack; `shavings`, `shavings_drift` and
  `floor_litter` at 1024; a finish's `grime` dial scales the hollow dark (`shaving` 0.15, `shaving_deep` 0.4); `shaving`
  paler blond (0.74, 0.50, 0.22), edge wear 0.2, its `under` near its colour, the grain faint; `shaving_deep` paler. The
  floor curls narrower (1-2.4 cm). After: 0.1% of the curl vertices under 0.25, the median 0.65.
- **The saws:** the tooth band 16 mm (was 9) in `saw_teeth` near-white at metal 0.2; `saw_hung` a paler grey at metal
  0.25 (at 0.45 it still mirrored the dark boards and the cold light: "slate-blue").
- **The bench out in the room** (Sean's A on #1690): `BENCH_AT` (7.55, 6.85), its back 0.85-1.1 m off the front partition
  with a walk behind it, its east end at x 8.74 (the alley boards from 8.95); the carcass, its trestles and `drift_mid`
  0.7 m back toward the hatch (`CARCASS_AT` (7.3, 8.35); the loft post at (6.47, 8.87) clear by ~0.13), the `carcass`
  place behind them at (7.3, 9.1), the saw horse back to (7.9, 10.35) to make that room, `shavings_g` to (6.0, 7.75)
  between the bench's west end and the carcass's head. Views re-aimed: `bench`, `bench_close` (back to 8.0),
  `workroom_east`, `workroom_west`.

## U17, the bench's shelf, the saws' teeth, the other rooms' worst props (#1702)

Sean, 2026-12-07: done with the curls (they stay as U16 left them).
- **The saws' teeth never drew:** `common.slab` fans its faces from the outline's middle, so on a 0.6 m blade the notches away
  from the middle folded over and filled in, whatever their size (U10-U16's "toothless"). `_saw` cuts the blade to the root
  line and makes each tooth its own triangle (`pitch`, `depth`); the wall saws' 7 and 6 mm deep, a dark gullet line under the
  filed band (`Gullets`, `japanned`). Any outline with notches along a long edge: don't `slab` it whole.
- **The bench's shelf** ("a bare stretcher frame"): coffin boards stacked along its back and out past its east end between the
  legs, a jointer on a heap of offcuts (`UnderHeap`), a fore plane on its side, short ends, curls, in fresh pine.
- **The other rooms' critic** (`results/2026-12-08_undertaker_u17/critic_raw.md`, GPU ~$0.039; `porch`, a new view of the front):
  front 35%, showroom 45%, parlour 25%, coffin store 40%, embalming 55%, ice 35%. Its top five props: the parlour's open coffin
  empty on "a black block", no mirror or clock; the stock coffins "cardboard blocks, no seams"; the ice "glass boxes with soap
  inside"; the black cloth coffin a matte slab and every handle "white plastic bars"; the embalming table dark wood (not zinc)
  and the pump an oversized copper urn. Fixed: a coffin's side two boards with an open joint (`_walls`); `silver` greyer and
  tarnished (0.58, metal 0.6; shared: other buildings' props take it when next baked); the bier's pall folded deeper with a
  silvered `fringe`; `chair_3` under `mourn_2` (a sit place with no chair). Left: the ice (seven rounds, U3-U9), the zinc table
  and pump, the cloth coffin's sheen and trim, the sign, the window display (no coffin shows in either window; the blinds),
  the mirror draped in crape and a clock, the dead in the coffin (a body is gameplay's). Not the props': the cellar's even
  orange light, smooth stone, tile-grid flags; upstairs' narrow vertical boards.

## U18, the zinc table and pump, the cloth casket, the parlour's glass in crape (#1709)

From U17's critic (other rooms): its 1, 2 and 4 of the left list; the front (the sign, the window display) not in this round.
- **The embalming table** ("dark painted wood with decal stains, should be grey zinc, too big"): 1.83 by 0.56 (`EMBALM_TABLE`,
  6 ft by 22 in), its tray a new `zinc_tray` (0.35 metal, paler: at `zinc_scrubbed`'s 0.8 it gave back the dark cellar and
  the warm lamp and read brown; the cooler keeps `zinc_scrubbed`); the blood on its zinc three smaller splats (make_spec's
  `past`); the pail to z 14.36 under the shorter table's drain.
- **The pump** ("too large for its table, a copper urn, its hose a red wire"): drawn as before and shrunk 0.72 about its foot
  (`PUMP_SCALE`; the member 0.13 by 0.32), its caps `brass_old`, the hose a half-inch `rubber_old` lying out to the table's
  front edge, the nozzle just over it (no longer down to the floor).
- **The cloth casket** (`coffin_rect`; "a flat matte slab, no sheen or trim, the plate a sticker"): `broadcloth` (a nap's
  sheen, rough 0.46, greyed where rubbed), silver-headed tacks in two rows round the walls and one round the lid's panel, a
  silvered braid under the moulding and at the crown's foot (`_cloth_trim`), the plate raised 9 mm on a bed. The safety
  coffin draws the same model, so it takes them too. ~19k triangles (the tacks).
- **The parlour**: `crape_mirror` (new, hung on the parlour's wall at z 3.35 between the wreath and the door): a walnut glass
  with a gilt slip, crepe over its top in a swag, two tails past its foot, rosettes. `hair_wreath` baked (it read "a red
  square"): the walnut box and slip, a cream ground, a horseshoe of brown hair loops, five fairer flowers and a bow.
  No stopped clock (the game's `WallClock` runs on DayCycle; a stopped one is a WallClock change: after the slice).
- **The critic** (`results/2026-12-08_undertaker_u18/critic.md`, GPU ~$0.025; one round): parlour 25 -> 60%, showroom 45 -> 50%,
  embalming 55 -> 50%. The mirror in crape CLOSE (its glass banded), the wreath CLOSE (wants a dark ground and paler wreath);
  the pump CLOSE (still glossy), its hose DIFFERENT (thin, reads unattached); the table DIFFERENT ("matte grey, three panels,
  a billiard table": the seams read as panels, still big); the cloth casket DIFFERENT ("a glossy lacquered trunk, white stitch
  piping", the tacks and braid read as piping, the handles dark). Left for U19.
- Trap: a test lists the looks the undertaker's props may use (`test_the_batch_is_few_bodies...`): `mirror` added.

## U19, the embalming room laid out, the zinc table and the cloth casket again (#1721)

From U18's critic, 1 to 4 of its left list:
- **The embalming room's layout** (the critic: "a billiard table filling the cellar", "a wall sconce", "no sheets"; a plan of
  the room against the `embalming` view showed the shroud shelf 1.9 m high at the view's left edge hiding the linen shelf and
  the cooling board, and the table along z right by the camera): the table turned across the room's middle (`EMBALM_AT`
  (6.0, 12.45), facing 0: x 5.12-6.88, its foot, drain and the pail west toward the view), the iron lantern hung from the
  girder at (6.47, 12.45) over it **taken out again before the merge (Sean)**: one more physics body anywhere in the valley
  flips No Law's card table test (#1741, gameplay's), so its line waits in make_spec.py as a comment and the wall lamp is
  back at 0.95, shadowed, until #1741 is fixed (then the lamp to ~0.35 unshadowed, the lantern the room's light); the
  shroud shelf to the cross wall (3.85, 11.33), a low bench (`table` fitted 1.2 x 0.5 x 0.44) of folded sheets
  (`linen_pile`) on the back wall at (6.75, 14.48); the undertaker's `embalm` place at the table's side. PastStains' `TABLE`
  offsets are the building's x and z: swapped for the turned table (and the test's drain and rag spots). The
  `embalming_shelves` view moved off the table (7.1, 12.0).
- **The table**: 1.75 by 0.52, raw pine frame and top (`RAW`; `PINE` is the painted pine, "dark green-black"), the
  seams gone (one sheet), `zinc_tray` metal 0.5, rough 0.25.
- **The cloth casket**: `casket_broadcloth` (rough 0.68; `broadcloth` stays), the braids and the lid's tacks dropped (the
  walls' tacks `tack_dull`), the handles `silver_bright`, an oval domed plate in a beaded border. ~9k triangles (from ~19k).
  The safety coffin draws the same.
- **The wreath** ebonised on black velvet, its loops `hair_fair`, flowers `hair_flaxen`; **the pump's hose** on a brass
  ferrule at the lower port, 23 mm.
- Trap: `metal.py` has `broadcloth` twice (D3's coat's and #1709's: the later wins, so the coat draws #1709's): left as is.

## U20, U19's critic's three worst (#1738)

U19's critic (`results/2026-12-08_undertaker_u19/critic.md`, GPU $0.074, the build with the lantern over the table): embalming
~45%, showroom ~50%, parlour ~55%. Its 1 to 3 fixed (its 4, the mirror's banded glass, is the reflection's: art's; its 5, the pump):
- **The tray** ("warm brown wood, not a grey zinc tray"): `zinc_tray` a sixth metal (0.18, from 0.5), paler and cooler grey,
  less grime, rough 0.34: at half metal it gave back the warm planks and lamp. Its legs stay square (a trestle's splay would
  change its members: #1741's body-count trap).
- **The cloth casket** ("smooth black lacquer, a hard gloss sheen, no weave; a porthole disc"): a new `casket_nap` (rough
  0.93, charcoal 0.072, a fine nap mottle and flecks; `casket_broadcloth` kept), an oblong name plate with cut corners and two
  screws (the oval in its ring read a porthole), an oval backplate under each handle's lug.
- **The sawdust heaps** ("flat brown stepped plaques, placeholder tiles"): baked, model `sawdust_heaps` (parts Wet, Pale:
  `_lobe`s and `_crumbs` as melt_sawdust's; `sawdust_melt`, `sawdust_dry`), the kit's three stacked boxes gone; the members,
  places and bodies as before.
- **Sean's showroom review (2026-12-08)**: (1) the casket "a flat silhouette": `casket_nap` lifted to charcoal (0.092, never
  black), a nap's grain along its panels, edges rubbed grey (wear 0.9), dust on what faces up (`dust`, new in metal.py's
  coat: up-facing, soft drifts), rough 0.84 so the bevels take a soft sheen. (2) the trestles "float a hair": **a placement
  gap, not only the shadow**: the legs were turned 14 deg square-cut, so each foot met the boards on its outer edge, and
  `KitProp._set_down` stands a prop on its members' foot middles (1.2 cm under the origin): the prop rose 1.2 cm and each
  foot's inner half stood ~7 mm clear. The baked legs sheared, not turned (feet and tops level, at the member's foot middle):
  the sole now sits on the boards. The bier draws the same trestles. Whatever contact shadow remains is art's light.
  (3) the showroom tidy: its pale sawdust heap (`show_sawdust`) swept back to the workroom's floor (4.05, 6.2), the same body
  (#1741). No new display props (each a body: #1741); it keeps the order counter, book, ink, a chair, the sample board of
  handles and plates, the linens and the price board.

- **Judged twice** (`results/2026-12-08_undertaker_u20/critic.md`, `r2/critic.md`; GPU $0.055 failed on the pod, $0.028, $0.030).
  Round 1: the heaps "croissants or dung" (dark, glossy lobes), the tray "pale tan board", the casket CLOSE leaning DIFFERENT
  ("lacquer"), the feet "float". Round 2 after: the trestles' soles dirtied (`pine_worn_foot`, metal.py's `foot_dirt`: the
  bake's foot is darker than its leg, 64 against 90), the wet heap one low matte tan mound (`sawdust_soaked`), the tray
  cooler (0.44/0.49/0.54, metal 0.4, rough 0.24). Round 2: the casket CLOSE ("a panel line, a light rim along the base
  moulding, not a pure silhouette; no cloth texture"); the showroom "tidy and respectful, sparse"; the tray still "brown
  wood" (a grey under the warm wall lamp: the lantern over it, #1741, is its key light); the heaps "flat orange-brown stains,
  hard outlines, no height"; the feet "a light bluish rim at each tip, no contact shadow". **The feet touch the boards now**
  (the soles level at the member's foot middle): the rim and the missing contact shadow are the render's (art's light).
- Left: the heaps (a low mound reads a stain, lobes read loaves: try pale dry sawdust, a crumbly edge, or drop the wet ones
  for a dark damp patch under the drain: Sean's call), the tray (wait for the lantern, #1741), the parlour's bier hem and
  pine, the price board, the bottle shelf ("a wine rack"), the demijohns' glass.

## U21, the heaps, the price list and the bottle shelf (#1757)

U20's round-2 critic's DIFFERENTs that need no new body (#1741 still open: no lantern, so the tray waits):
- **The price list** ("a chalk menu"): `price_board` a cream printed sheet in an ebonised frame on the same easel (the same two
  members; parts Board, Sheet, Print). Round 1's blocks of ink read "a barcode": the type is real now, Blender's own font cut
  flat on the sheet (`_text` in tools/blender/props/undertaker.py, `resolution_u` 2: at 12 the board was 177k triangles; 30k
  now): PRICE LIST, the lines with dot leaders (`clip`) and `PRICE_FIGURES`, the terms. `ink_print` new in metal.py.
- **The bottle shelf** ("a wine rack"): 18 bottles of nine kinds (`BOTTLES` in tools/props/undertaker.py: brown quarts, amber,
  clear with fluid showing, hexagonal cobalt, aqua, square-sided (a 4-sided lathe), green, corked jars), set unevenly; the same
  18 members, each box its own bottle's.
- **The soaked heaps** (`sawdust_heaps` Wet; `_crumbly`, `_rim`): round 1 loose sawdust 3.5 cm, a dark soaked foot and a damp
  rim read "spilled sawdust or vomit, dark speckled rims"; round 2 no foot, `sawdust_damp` buff, rounder, 4.5 cm, a small damp
  patch (`glass:damp`, WetDamp) off one side: "dirt piles, dried mud or vomit". Still DIFFERENT; the target's floor is clear but
  for a drain. Sean's call (#1776).
- **Judged twice** (`results/2026-12-09_undertaker_u21/critic.md`, `r2/critic.md`; GPU $0.0505, $0.024): the price list CLOSE
  ("legible as PRICE LIST", "a menu board on an easel"), the shelf CLOSE ("an apothecary rack", "small, doll-house in scale"),
  the heaps DIFFERENT, the tray DIFFERENT (the lantern), the showroom without counter or hat stand, the parlour's coffin toy-like.

## U22, each front room dressed for what it is (#1794)

Sean (2026-12-09): the showroom sells, the viewing room (the parlour) grieves, the workroom as built. Batch `U22` in
`make_spec.py` (`U22_STEPS`, seven steps; `U22_UPTO=N` writes the first N), new kit `BATCH_U22` in `tools/props/undertaker.py`,
baked in `tools/blender/props/undertaker.py` (`JOBS_U22`, `coffins`' `casket_open`).
- **Showroom:** the range: `display_2` is a pine box now (`coffin_pine`, the same 8 members as the stained toe-pincher, so the
  valley's bodies stand), the cloth casket, a **rosewood casket shown open** (`casket_open`: brass bar handles, satin lining,
  pillow; `rosewood` in metal.py) on trestles along the street window (x 6.75-8.75), the child's white coffin 10 cm further into
  the window beside it; the **catalogue** on its stand (`catalogue_stand`, two pages printed: an engraved casket, its name and
  price) between the doors and the window; his **cards** (`card_case`) on the counter; the families' **settee** (walnut,
  horsehair, buttoned) along the alley wall under its window, a side table and a lit `oil_lamp` at its end; green **drapes
  tied back** and a black holland **blind** a third down both windows. The linen table moved to the back wall (6.07, 5.1):
  by the parlour's door it stood in its way in (the building test).
- **Viewing room:** black **drapes drawn** on both windows (a crepe valance), **crepe** over its door (`crepe_swag`), a
  **funeral wreath** on the front wall, two **candle stands** at the coffin's head (lit day and night: a dressing light, its
  flame the OilLamp's own at half size, `flame`), two more **chairs** (one under `mourn_1`), its wall lamp 0.9 to 0.6.
- **Light by drapes:** a spec window's `drawn` (the share of its sky they keep out) reaches RoomLight as its opening's `area`
  (`SpecBuilding.light_openings`): the viewing room's two 0.85, the showroom's 0.3.
- **Bodies (#1741):** 52 new in the valley; `test_the_murder_with_you_sat_at_the_table` green after each of the seven steps (a
  run each, ~2 min), and No Law's whole file at the end. Soft goods are one body each (a pole or batten; the cloth is drawn).
- Views (`render_valley.gd`): `parlour_day`, `parlour_late`, `viewing_head`, `families`, `families_night`, `street_window`.
- Rendered on the GPU (`undertaker-u22` $0.058: the drapes had fallen, their nails in front of the pole; `undertaker-u22b`
  $0.061 after the fix, the open casket turned lengthways). Sheet `results/2026-12-10_undertaker_u22/sheet.jpg` (before: U21,
  the counter U17). Blind critic, one round (`critic.md`): showroom ~65%, viewing room ~60%; candles SAME, drapes, crepe,
  wreath, catalogue, desk and cards CLOSE. Its five biggest: the open casket reads as a bed (straight-sided, no lid shown);
  no sample coffin readable from the street; the viewing coffin empty, its lining like a sheet; no rows of chairs; the
  parlour's wall lamp a black blob at the frame's corner (the camera's). Sean picks what's next (the issue).

## What stands in, and what's open (written before the judging)

- **Rendered once, not judged** (two valley views, `results/parlour.jpg`, `results/embalming.jpg`, 2026-11-23; ~40 min
  each under lavapipe): the parlour shows the open toe-pincher on the bier, its drape and the hair wreath, the wreath
  reading as a flat brown plaque (its hair ring and glass are too dark to read from the room: a lighter wreath, a
  visible glass sheen); the embalming room shows the table with its zinc top near-black green-grey and the shelves, the
  cellar dark and lamplit. **No stand sheet, no cheap judge, no blind critic** for this batch: the other four valley
  views the issue lists (workroom, coffins, ice, yard: the hearse) were not rendered. That is the next session's.
- The lantern and the hair wreath hang on nails like the doctor's pegs: the lantern doesn't swing (a GlassProp needs
  a baked model: no Blender here), the real `hanging_lamp` is the model for a swinging one.
- Glass (jars, carboys, hearse panes, the lantern's) is a kit member of kind `glass` drawn by a lathe or a cut, not a
  `GlassProp`: it breaks as a member, doesn't spill what it holds.
- The sheeted board is a sheet shape over slats: a body is gameplay's (the bier and the board are where one lies).
- No upholstery on the bier's coffin lining, no ice melt, no drip from the drain.

## Used and grim (Sean's add-on, 2026-11-23)

Wet sawdust heaps (`sawdust_wet`, dark) at the embalming table's feet and under its drain, pale ones (`sawdust_pale`)
swept into two corners, `rags` by the pail, `mop_pail` (a mop in pinkish water) by the table; the pail stained inside
(tide-line, dregs), the sheeted board stained through in patches (the shroud shelf stays clean), the table's zinc dulled
with dark and pale streaks. Heaps are small and few, the floor between left clear: **no blood splats or floor stains**,
those come from the building's history (#1187). Looks only (no new texture): the stains are the kit's dark and pale
hide looks drawn as thin boxes, so how they read is for the judge.

## The hearse is made but not placed (CI found it, #1189)

In the valley it tipped loose at once: `test_save_game` (a valley nothing has happened in keeps no structures) listed it.
Why: the yard falls 3.4 cm a metre, and a kit prop looks for every foot's footing at *one* height (its origin's:
`KitProp._find_footing`), so wheels 2.4 m by 1.45 m apart on that slope can't all meet the ground (8 cm). Lowering the
front wheels by the fall did not help (the footing box is still at the origin's height). It stands on a flat floor
(`test_undertaker_props`). To place it: a level pad under the shed in the valley's ground (like `CellarDig`), then the
commented line in `make_spec.py`. The child's coffin hit a different fault: 1.05 m on trestles 1.4 m apart fell between
them (loose too): `trestles_short`.
