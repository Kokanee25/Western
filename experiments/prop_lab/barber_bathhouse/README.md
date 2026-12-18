# ChatGPT's barber & bathhouse props, reviewed (#2047)

ChatGPT's first building batch, made from the barber's plan (`docs/briefs/buildings/barber-plan.md`, its
package `barber-chatgpt.md`; Sean sent it, #2030 "A"): the plan's 12 new props and 7 wall pieces of its own,
handed over on Western's branch `art/barber-bathhouse-1882` (one commit, `277e51d6`, 2026-12-18; ChatGPT's
PR #2046 was closed unmerged). Reviewed by the standing rule (#2030; `docs/briefs/chatgpt-assets.md`).

**The batch was not merged as it stands.** It was 295 MB (each prop's .blend, LOD0 and LOD1 GLBs with their
maps embedded, 12-15 preview JPEGs, room studies, four 4-5 MB picture inserts, and the pole demo's copies of
the pole). This branch starts from main and `integrate.py` brings in only what passed: each GLB with its
embedded maps taken out (0.03-0.5 MB of geometry), its two maps, and a kit file written from its named meshes
(43 MB in all). The sources, LODs and previews stay on ChatGPT's branch: keep it. ChatGPT's per-prop
READMEs (references, sizes, what's documented and what's its licence) are kept here as delivered.

    python3 experiments/prop_lab/barber_bathhouse/integrate.py [--check]    # kits and models from 277e51d6
    godot --headless --fixed-fps 60 -s res://tests/run_tests.gd -- --only=barber_props
    godot --headless -s res://experiments/prop_lab/barber_bathhouse/memory.gd -- --n=10
    xvfb-run -a godot --path . --rendering-driver vulkan -s res://experiments/prop_lab/barber_bathhouse/render_valley.gd -- \
        --out=DIR [--day|--night] [--views=a,b] [--extra=CHATGPT_FOLDER]

## The verdicts

| Prop | Verdict | Kit id | Why |
| --- | --- | --- | --- |
| barber_pole | **in** | `barber_pole` | 46 x 46 x 213 cm as the plan; 3 turned/boxed pine members; faded stripes, chipped box. 9,848 tris (the package's 6-10 k), 2K maps. A ball holes it, a boot slides it (64 kg), a shove at the ball takes it over. |
| cold_water_tank | **in** | `cold_water_tank` | 109 x 122 cm; 28 staves (each its own member, turned to face out), bottom, lid; holds 600 l of 799, a ball through a stave leaks. Staves 8.5 cm thick (heavy for a tank; a note). |
| bath_tub | **in** | `bath_tub` | 168 x 61 x 48 cm; four pine sides and the rim, the copper liner drawn on the rim; holds 150 l of 357, leaks shot low. A man dropped at 6 m/s cracks its rim and a side; it stands. |
| bath_heater | **in** | `bath_heater` | 152 x 61 x 150 cm, all iron: the firebox (door and pipes on it) and two ring stands (the tank on one). No water or fire yet (follow-ups). |
| razor, hone, strop | **in** | `razor`, `hone`, `strop` | Hand-held loose props (LooseProp). The strop doesn't hang or swing yet; 2,360 tris for a strop (budget 0.5-1.5 k: a note). |
| shaving_mug | **in** | `shaving_mug` | Ironstone that shatters (GlassProp); one atlas for every copy (the regulars' names in gold are a follow-up). |
| price board | **in** | `barber_prices` | The barber's own card (the kit's `price_board` is the undertaker's standing board); "SHAVE 10¢ BATH 25¢". |
| mountain_print, mule_print, railway_photo, river_bather | **in** | as named | Framed pictures for the waiting wall: four frame pieces, backing, print; hang by two nails; ChatGPT's own additions. The river bather is a nude from behind (the barber-shop kind): Sean's call to keep or drop. |
| The Lark (barber_clock) | **in** | `barber_clock` | Came wired by ChatGPT (WallClock, its own kit file and test); given its `_doc`, roles and compressed maps. Replaces the plan's `wall_clock` row in the shop. |
| barber_chair | **fix** | | A measured chair (Smithsonian 1981.0740.07, 41 1/2 x 36 x 25 1/2 in): settles the plan's weak number. But its base is one fused 1,460-triangle block (grain Y, longest X) and the headrest has no grain: split the base. |
| dressing_case | **fix** | | The carcass (`base`, 1.2 m) and the drawers are one member each whose grain tag disagrees with its long axis; the three marble slabs are one mesh. A kick or a man can't break it. |
| mug_case | **fix** | | Three members for 20 pigeon-holes: every shelf and divider one mesh (2,520 tris), the crest 2,308 tris. |
| barber_washstand | **fix** | | The cabinet is one fused member; otherwise right (basin, tank, slab, splash separate). |
| peg_rail | **drop** | | The kit's `coat_pegs` is the plan's (PARTS.md: never a second); 2,948 tris for a rail. |
| pole_break demo | **drop** | | A separate Godot project with its own collision and sounds; the game's KitProp breaks the pole (the test). |

## The numbers

- Tests (`tests/test_barber_props.gd`): every member drawn from its own part (within 0.1 mm of its box), a
  `role` each, maps VRAM-compressed with mipmaps, GLBs geometry only; floor pieces stand, wall pieces hang;
  the pole, the tank, the tub and the mug as above. ChatGPT's clock test kept (`tests/test_wall_clock.gd`).
- Mass (kg): pole 64, tank 770 with 600 l, tub 197 with 150 l, heater 851. The heater is heavy: KitProp
  counts the hollow of an iron box as char, a fifth of solid (ours, `StructureMember.weight`).
- Video memory (S3TC with mipmaps): 2K pairs 5.6 MB (pole, heater), 1K pairs 1.4 MB; all 14 kits 27.9 MB.
- Memory a copy (`memory.gd`, 10 each): pole 1.5 MB, tank 1.6 MB, tub 0.7 MB, heater 1.5 MB, a print
  0.25 MB; far over the 15 KB-a-member rule, as every mesh-drawn kit prop: each copy keeps its own mesh (#2040
  step 3: share one mesh across copies). One of each in town but the tubs and mugs.
- Draws: one batch a member's material untouched (PropBatch skips `pbr:` looks, #2040).

## The fix note for ChatGPT (Sean pastes it)

See the `waiting on Sean` comment on #2047 for the paste-ready text.

## The renders

`experiments/prop_lab/results/2026-12-18_barber_props/`: lot 13 in the valley, a bare room the barber's size
with the game's interior probe. Day in software (shop, stations; the pieces sent back drawn from ChatGPT's GLBs),
lamplight on the GPU (shop, stations, waiting wall, bath; kit props only). Rendered with `--no-far-land`: the far
land draws over this room (#2052). The waiting wall by day hung past 30 min in software.

## The blind critic (one round, 2026-12-18)

The shop reads as an 1882 barber's: chairs, cases (black mirrors), mug case, pictures and price card pass; tank and
tub pass (the tub's boards a little crate-like). Weak: the heater's boiler (glossy new gold, not sooted copper), the
mugs (clean white), the clock (small at that distance), razor and hone (too small to read). The strop "a stiff rod":
ours, a LooseProp doesn't hang yet. Not the props': the pole stood outside every view rendered; the mugs and strop
float in the lamplight views because the cases they stand on are the pieces sent back (not on the pod); a bright
line across the bath view. The heater's boiler and the mugs' glaze go into the fix note; they stay in.
