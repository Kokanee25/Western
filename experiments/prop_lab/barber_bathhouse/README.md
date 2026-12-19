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

    python3 experiments/prop_lab/barber_bathhouse/integrate.py [--check]    # kits and models from 277e51d6 and a62914c9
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
| mountain_print, mule_print, railway_photo, river_bather | **in** | as named | Framed pictures for the waiting wall: four frame pieces, backing, print; hang by two nails. The river bather (a nude from behind, the barber-shop kind) is Sean's own ask: kept (Sean, 2026-12-18, #2047). |
| The Lark (barber_clock) | **in** | `barber_clock` | Came wired by ChatGPT (WallClock, its own kit file and test); given its `_doc`, roles and compressed maps. Replaces the plan's `wall_clock` row in the shop. |
| barber_chair | **in** (#2055; its maps back for a look fix) | `barber_chair` | The fix batch: 19 walnut members (legs, four rails and stretchers, seat board, seat, back, arms, footstool, the head-rest's iron slide carrying its walnut backing and plush), 5,916 tris, 1K pair. A man sits in it; kicked it cracks, shot it holes an arm; a man dropped on it at 3 or 6 m/s breaks nothing. The critic: DIFFERENT, the plush reads as grained wood and the frame's edges pale grey. |
| dressing_case | **in** (#2055) | `dressing_case` | 46 members (every board, the three marble slabs as stone, the mirror two `glass` panes in the game's `prop:mirror`), 9,722 tris (furniture's 3-6 k: high, but it is two pieces in one, case and glass), 2K pair. Kicked it holds; a ball holes a side and the dividers behind; a ball shatters the pane it hits. The critic: CLOSE (frame edges grey, the raised slabs read as glass boxes front-on). |
| mug_case | **in** (#2055; its maps back for a look fix) | `mug_case` | 41 members (back, sides, top, bottom, four shelves, 30 strips, bead, crest at 880 tris), 4,192 tris; hung by two nails through its back. A ball along a row splinters the strips; it stays up. The critic: DIFFERENT, the whole case reads grey-white, the shelf edges frosted. |
| barber_washstand | **in** (#2055) | `barber_washstand` | 17 members (bottom, sides, posts, back, rails, shelf, door, the four rails round the basin; slab and splash as stone), basin and tank ride the slab and shelf as dress; 5,792 tris. 105 kg: a kick slides it; a ball holes both sides. The critic: CLOSE (the slab reads tan front-on, grey edge-wear). |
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

The first: the `waiting on Sean` comment on #2047. The second (#2055, the looks left): the issue that
#2055's close points to, paste-ready.

## The fix batch (#2055)

ChatGPT's branch `chatgpt/barber-fix-1` (one commit a62914c9, 2026-12-18, `experiments/prop_lab/barber_fix_1/`;
keep the branch): the chair, dressing case, mug case and washstand split board by board, every `Grain_` tag on
its member's long axis (integrate.py checks), the dressing case's three slabs and two mirror panes separate, the
mug case's crest 880 tris. The heater's boiler and the mugs' glaze were not in it. Their per-piece READMEs here
are the fix batch's, as delivered. Kinds by the support ladder (StructureMember.TIERS): floor pieces `sill`,
uprights `post`, the carcass's boards `furniture_frame`, what lies on them `furniture_top`, what's on top of that
`trim` (never `board`); marble is `stone` (TimberTuning has no marble), the mirrors `glass` in `prop:mirror` (so
their foxed silvering on ChatGPT's atlas isn't drawn: ours). The head-rest's walnut backing rides its iron slide
as dress: as a member it floats 1.5 cm over the back's top and fell at settle. All four are fixtures (new; no
drawn prop to replace, no kit barber chair before). Memory a copy (`memory.gd`, 10 each): chair 1.5 MB, case
3.0 MB, washstand 1.3 MB, mug case 1.7 MB (each copy its own mesh, #2040 step 3); maps S3TC 1.4 MB a 1K pair,
5.6 MB the case's 2K pair.

Renders: `experiments/prop_lab/results/2026-12-18_barber_fix/` (lot 13 in the valley, `--no-far-land`, by day in
software: shop wide, stations, case close, the mug case and washstand). The critic, one round: chair DIFFERENT
(plush with wood-grain streaks, too dark to read as mohair; base and footstool pale grey), mug case DIFFERENT
(grey-white, frosted shelf edges), dressing case CLOSE (grey frame edges and knee-space; the raised slabs read as
glass boxes front-on; the mirror a flat gradient, ours), washstand CLOSE (slab tan front-on, grey edge-wear). The
common cause on the walnut: its varnish roughness ~0.48 (our oiled chair's 0.67) catching the bright day as a
grey sheen, and edge-wear tinted grey rather than lighter brown. All four are in as kits (their boards, the fix
asked for, are right); their maps go back in the note, and integrate.py takes the new ones when they come.

## The look fix (#2062)

ChatGPT's `chatgpt/barber-fix-2` (one commit 8db490e1, `experiments/prop_lab/barber_fix_2/`; keep the branch): new
albedo and ORM for the chair, mug case, dressing case, washstand, heater and shaving mug, same sizes, nothing else.
`integrate.py` reads only those twelve maps from it (`LOOK_REF`); `--check` showed only them changed. Walnut darker,
ORM roughness on the wood ~0.48 -> 0.60-0.66; the plush a crimson pile; the boiler copper; the mug grey-cream.

The render now stands in #2049's building on lot 13 (`render_valley.gd`: the shop's six at its `dressing.waiting`
places, the small things on the cases' marble, views `IN_BUILDING_VIEWS` incl. `heater`; `--bare-room` the old lab
room, which now sits inside the building's walls). Renders and critic: `results/2026-12-18_barber_looks/` (day,
software, `--no-far-land`). Verdicts (round 2): chair, dressing case, mug case, washstand, mugs CLOSE: in; the
boiler DIFFERENT (flat clean salmon copper, no soot or tarnish): its maps back to ChatGPT (#2066).
For whoever places the waiting pieces: the mug case's waiting entry is on the floor (y 0; the render hangs it at
1.4) and B1's `towel_wash` hangs between it and the washstand with nothing to hang on (it drapes over both).

## The boiler fix (#2066)

ChatGPT's `chatgpt/barber-fix-3` (one commit bbf4e84c, `experiments/prop_lab/barber_fix_3/`; keep the branch): new
albedo and ORM for the heater (the boiler aged, tarnished, sooted), the chair (a browner crimson, worn arm fronts and
seat edge) and the dressing case (five varied marble marks for sixteen repeated ones). `integrate.py` reads those
maps from it (`BOILER_REF`, over `LOOK_REF`); `--check` showed only the six changed. Renders and critic:
`results/2026-12-18_barber_boiler/`. Verdicts: the boiler CLOSE (in: soot and verdigris faint), the marble CLOSE (in),
the plush DIFFERENT to the critic (still a saturated red; its worn fronts face away in the stations view).
Fix note, if Sean sends one: the plush a deeper, browner crimson (about a third less saturated), the worn fronts
plainly paler; the boiler's soot heavier under the barrel and at the firebox end, a little verdigris at the rivets.

## The last pass (#2071)

ChatGPT's `chatgpt/barber-fix-4` (one commit 9b12e920, `experiments/prop_lab/barber_fix_4/`; keep the branch): the
chair's plush darker and less saturated (mean saturation 0.73 -> 0.62) with worn arm fronts and seat lip, and the
boiler's soot, flue and door soot and verdigris. `integrate.py` reads them (`PLUSH_REF`; `--check`: only those four
maps). `render_valley.gd` has a `chair_front` view (the first chair from its front-left). Renders and critic:
`results/2026-12-19_barber_plush/`. The chair CLOSE (was DIFFERENT); the boiler between DIFFERENT and CLOSE: its soot
is on the underside, in shadow from the heater view's eye height. Rounds stop here (Sean). Left, if Sean wants them:
the footstool's brass. ChatGPT's footstool is a stuffed plush pad over a brass-covered step, and the step sits
in the pad's shadow. Mapping the pad onto the atlas's brass was tried (#2071 follow-up) and read as olive leather,
because the pad is shaped as a cushion, so it was reverted: a brass top needs ChatGPT to model a flat sheet top
(Kochs 1884 p. 14 also shows plush foot platforms, so the plush may stand). The boiler's soot is in its map (the
underside ~28 of 255, the top ~67) but reads as shadow even from below (`boiler_low`); it stays.
Renders `results/2026-12-19_barber_footstool/`.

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
