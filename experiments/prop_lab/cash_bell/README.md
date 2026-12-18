# Cash Bell’s Barber & Bathhouse

Salt Creek, Colorado • Saturday, 12 August 1882

![Cash Bell’s counter](review/view_00.jpg)

This is an isolated review study for Claude. It builds on the existing [regulars branch](https://github.com/Kokanee25/Western/tree/6bd9cb14be0ab6d6e4ba5712b661b3044c8c2faa/experiments/prop_lab/barber_regulars) and its shop assets. All new work stays under `experiments/prop_lab/cash_bell`. No main scene, autoload, collision, save state or live game script changes.

## Run the study

Open `cash_bell/demo/project.godot` with Godot 4.7.2 and press F5. Keep the neighbouring `barber_bathhouse` and `barber_regulars` folders in place. The study reads the GLBs directly. The parent .gdignore keeps review content out of normal imports.

| Key | Action |
| --- | --- |
| Left / right | Visit 35 camera positions |
| Up / down | Choose a regular and bring their own cup to the marble |
| M | Return or fetch that cup |
| C | Open or close the presentation case |
| B | Throw the bath bolt |
| F / D | Swing the fire door / turn the damper |
| H | Toggle heat and see the mirror fog or clear over about 12 seconds |
| Space / Tab / Esc | Pause motion / hide guide / exit |

The two mug repair views temporarily bring the relevant cup to the counter. The private bath and cold room views set heat on and off. The clock starts at 10.09 for inspection. The ticking and iron contractions use generated nonmusical effects. The clock movement here uses local time. Preserve the original clock’s game-time adapter when integrating.

## What goes into the game

Use GLBs under `assets/` for real props. `demo/main.gd` shows attachment points, local axes, temporary shader overrides and a sixteen-customer mug switch. Bind customer selection to the shop’s shave event in the game. Use the same mug node on the counter and the shelf. The new Rudd cup occupies slot 4 and stays in place. The mineral line, clippings in the water, replacement peg colour, pencil strips, repair stitches, graduations, chipped cup, wet glass, counter marks and steam are demonstrated in the study. Their placement and animation live in script. Water and steam are visual effects. The mirror uses shaded glass with a simulated window highlight. It has no live camera reflection.

Wall planks, door leaves, floor, mirror surround, ember bed, lighting and cameras are temporary review scenery. The two doors show numbered signs and hardware in one sightline. Keep the locks on the inside of each private room when dressing the actual shop. Connect heat and flow to the game’s heater. The study uses local switches and a fixed water level. Fracturing, spills, sound mixing in the final rooms and physics remain with game integration.

## Story decisions to check

**Opening-day photograph deferred.** Leave the spot on the marble clear until the barbershop is built in-game and Cash Bell’s final character is ready. Then pose Cash in his Sunday suit outside the actual storefront, capture the scene in Godot and finish it as a warm 1879 cabinet card. Use the existing frame design and the caption “C. Bell 1879”. The draft likeness and storefront are retired. The frame recipe becomes available when the finished capture is supplied as `source/opening_day_game.png`. The original study placement was (0.162, 0.8615, 0.102) m with −8° yaw.

The 1878 inscription in the case, the ledger appointments and debts, the lost ring, individual repairs and the barber’s verdict on the miracle tonic are inventions. Cornelius Rudd died in the year Cash arrived. The empty hotel-key cup suggests the men met. Check that story beat before treating it as canon.

Each asset note links its measurements or the object it was fitted to. Some sizes, including small fittings, use period objects or the dimensions of their hosts as proxies. The study uses original project assets. No catalogue scans, third-party models, typefaces or stock textures are included.

## Details

| [Ten cents a shave](review/view_03.jpg) | [The book](review/view_01.jpg) | [Still waiting](review/view_04.jpg) |
| --- | --- | --- |
| ![Tickets and coins](review/view_03.jpg) | ![Ledger](review/view_01.jpg) | ![Miracle](review/view_04.jpg) |
| [Case](review/view_06.jpg) | [Repair](review/view_29.jpg) | [Fire door](review/view_27.jpg) |
| ![Presentation razor](review/view_06.jpg) | ![Handle](review/view_29.jpg) | ![Heater](review/view_27.jpg) |

[Cash Bell's counter](review/view_00.jpg) · [Saturday's book](review/view_01.jpg) · [Forgotten ring](review/view_02.jpg) · [Ten cents a shave](review/view_03.jpg) · [The clipping](review/view_04.jpg) · [On the shelf](review/view_05.jpg) · [The velvet case](review/view_06.jpg) · [A clean shave](review/view_07.jpg) · [Silvering](review/view_08.jpg) · [The regulars](review/view_09.jpg) · [Mr Rudd](review/view_10.jpg) · [Tuttle's place](review/view_11.jpg) · [The Lark](review/view_12.jpg) · [The chair](review/view_13.jpg) · [Patent and adjuster](review/view_14.jpg) · [A mended arm](review/view_15.jpg) · [Headrest](review/view_16.jpg) · [Between the boards](review/view_17.jpg) · [Private bath](review/view_18.jpg) · [Brass and enamel](review/view_19.jpg) · [Privacy bolt](review/view_20.jpg) · [Hot water](review/view_21.jpg) · [Steam on silver](review/view_22.jpg) · [Bath rules](review/view_23.jpg) · [New peg](review/view_24.jpg) · [Waterline](review/view_25.jpg) · [Heater room](review/view_26.jpg) · [Firebox](review/view_27.jpg) · [Cold tank](review/view_28.jpg) · [Mended handle](review/view_29.jpg) · [Chipped rim](review/view_30.jpg) · [Shears and soap](review/view_31.jpg) · [The vent](review/view_32.jpg) · [Floating hair](review/view_33.jpg) · [A cold room](review/view_34.jpg)

## Asset register

41 packed Blender sources and 42 GLBs. Each prop has its own 1024² albedo and linear ORM. The duckboard has two levels sharing the same atlas. The studio sheets use 1, 3 and 10 m rows and front, side, three-quarter and close columns. Camera framing changes to keep small objects legible.

| Asset | X × Y × Z in mm | Triangles, LOD0 / LOD1 | Sheet |
| --- | --- | --- | --- |
| [alum_block](assets/alum_block/README.md) | 63 × 29.5 × 39 | 516 | [12 views](assets/alum_block/previews/sheet.jpg) |
| [appointment_book](assets/appointment_book/README.md) | 206 × 25 × 152.2 | 1300 | [12 views](assets/appointment_book/previews/sheet.jpg) |
| [bath_notice](assets/bath_notice/README.md) | 406.4 × 279.4 × 15.4 | 652 | [12 views](assets/bath_notice/previews/sheet.jpg) |
| [bath_number_1](assets/bath_number_1/README.md) | 102 × 102 × 8.3 | 628 | [12 views](assets/bath_number_1/previews/sheet.jpg) |
| [bath_number_2](assets/bath_number_2/README.md) | 102 × 102 × 8.3 | 628 | [12 views](assets/bath_number_2/previews/sheet.jpg) |
| [bath_receipt](assets/bath_receipt/README.md) | 96 × 2.4 × 56 | 788 | [12 views](assets/bath_receipt/previews/sheet.jpg) |
| [bay_rum](assets/bay_rum/README.md) | 62 × 171 × 62.5 | 1520 | [12 views](assets/bay_rum/previews/sheet.jpg) |
| [braces](assets/braces/README.md) | 125.2 × 463.3 × 44.5 | 1784 | [12 views](assets/braces/previews/sheet.jpg) |
| [brass_nail](assets/brass_nail/README.md) | 16 × 16 × 38 | 572 | [12 views](assets/brass_nail/previews/sheet.jpg) |
| [chair_fittings](assets/chair_fittings/README.md) | 131.5 × 77 × 18 | 1100 | [12 views](assets/chair_fittings/previews/sheet.jpg) |
| [copper_rivets](assets/copper_rivets/README.md) | 1291.3 × 10.5 × 486.8 | 2288 | [12 views](assets/copper_rivets/previews/sheet.jpg) |
| [cup_staples](assets/cup_staples/README.md) | 14.1 × 4.1 × 14 | 616 | [12 views](assets/cup_staples/previews/sheet.jpg) |
| [cutting_comb](assets/cutting_comb/README.md) | 172 × 4 × 32 | 1460 | [12 views](assets/cutting_comb/previews/sheet.jpg) |
| [damper_wheel](assets/damper_wheel/README.md) | 74 × 74 × 18.5 | 516 | [12 views](assets/damper_wheel/previews/sheet.jpg) |
| [dime](assets/dime/README.md) | 17.9 × 1.3 × 17.9 | 612 | [12 views](assets/dime/previews/sheet.jpg) |
| [dip_pen](assets/dip_pen/README.md) | 155 × 8 × 8 | 524 | [12 views](assets/dip_pen/previews/sheet.jpg) |
| [duckboard](assets/duckboard/README.md) | 693 × 57.1 × 431.8 | 3804 / 1444 | [12 views](assets/duckboard/previews/sheet.jpg) |
| [enamel_hook](assets/enamel_hook/README.md) | 36 × 64 × 66 | 672 | [12 views](assets/enamel_hook/previews/sheet.jpg) |
| [florida_water](assets/florida_water/README.md) | 58 × 178 × 58.5 | 1520 | [12 views](assets/florida_water/previews/sheet.jpg) |
| [folded_towels](assets/folded_towels/README.md) | 210.8 × 84.3 × 195 | 1764 | [12 views](assets/folded_towels/previews/sheet.jpg) |
| [hair_brush](assets/hair_brush/README.md) | 152.4 × 36.3 × 54 | 1672 | [12 views](assets/hair_brush/previews/sheet.jpg) |
| [hair_clipping](assets/hair_clipping/README.md) | 116 × 154.7 × 3.3 | 944 | [12 views](assets/hair_clipping/previews/sheet.jpg) |
| [hair_oil](assets/hair_oil/README.md) | 52 × 145 × 52.5 | 1520 | [12 views](assets/hair_oil/previews/sheet.jpg) |
| [hair_sweep](assets/hair_sweep/README.md) | 132.6 × 0.4 × 29.1 | 1008 | [12 views](assets/hair_sweep/previews/sheet.jpg) |
| [hair_tonic](assets/hair_tonic/README.md) | 60 × 174 × 60.5 | 1520 | [12 views](assets/hair_tonic/previews/sheet.jpg) |
| [heater_badge](assets/heater_badge/README.md) | 160 × 112.9 × 10.3 | 1056 | [12 views](assets/heater_badge/previews/sheet.jpg) |
| [inkpot](assets/inkpot/README.md) | 48 × 40 × 48 | 584 | [12 views](assets/inkpot/previews/sheet.jpg) |
| [lather_brush](assets/lather_brush/README.md) | 35.2 × 89 × 35.2 | 1116 | [12 views](assets/lather_brush/previews/sheet.jpg) |
| [neck_duster](assets/neck_duster/README.md) | 104 × 152.4 × 59.7 | 924 | [12 views](assets/neck_duster/previews/sheet.jpg) |
| [pencil_names](assets/pencil_names/README.md) | 112 × 20.7 × 2.4 | 788 | [12 views](assets/pencil_names/previews/sheet.jpg) |
| [pocket_comb](assets/pocket_comb/README.md) | 86 × 4 × 28 | 1180 | [12 views](assets/pocket_comb/previews/sheet.jpg) |
| [presentation_razor](assets/presentation_razor/README.md) | 167 × 23.3 × 13.1 | 1468 | [12 views](assets/presentation_razor/previews/sheet.jpg) |
| [privacy_bolt](assets/privacy_bolt/README.md) | 101 × 32 × 31 | 1632 | [12 views](assets/privacy_bolt/previews/sheet.jpg) |
| [ring_saucer](assets/ring_saucer/README.md) | 92 × 15.7 × 91.7 | 832 | [12 views](assets/ring_saucer/previews/sheet.jpg) |
| [rudd_mug](assets/rudd_mug/README.md) | 96 × 90 × 135.8 | 1264 | [12 views](assets/rudd_mug/previews/sheet.jpg) |
| [shave_ticket](assets/shave_ticket/README.md) | 67 × 2.4 × 37 | 788 | [12 views](assets/shave_ticket/previews/sheet.jpg) |
| [shaving_soap](assets/shaving_soap/README.md) | 72 × 25 × 72 | 572 | [12 views](assets/shaving_soap/previews/sheet.jpg) |
| [shears](assets/shears/README.md) | 214.7 × 7.8 × 65 | 1184 | [12 views](assets/shears/previews/sheet.jpg) |
| [shop_razor](assets/shop_razor/README.md) | 167 × 23.3 × 13.1 | 1380 | [12 views](assets/shop_razor/previews/sheet.jpg) |
| [velvet_case](assets/velvet_case/README.md) | 194 × 73 × 63 | 1432 | [12 views](assets/velvet_case/previews/sheet.jpg) |
| [wedding_band](assets/wedding_band/README.md) | 22 × 4 × 21.9 | 840 | [12 views](assets/wedding_band/previews/sheet.jpg) |

## Rebuild and checks

The source folder contains the original procedural geometry, stroke lettering, surface generator and Blender export code. Use Python 3.13 with bpy 5.3.1, NumPy, SciPy, Pillow and FFmpeg on PATH. Run `python author.py` there to write a sibling CashDetails directory. Optional positional arguments are asset IDs. Run `python verify.py` and `python reopen.py` there. The checks cover part names, applied transforms, closed oriented solids, winding, UV islands, texel density, map contents and triangle counts. The reopen test matches both packed images against the PNG files. Use `python names.py` to rebuild the shared pencil strip.

From the source directory run `godot --path . --script res://studio.gd -- ABSOLUTE_SOURCE_DIRECTORY` with a graphics device for the individual neutral renders. To repeat the interaction and capture test, run `godot --path demo -- ABSOLUTE_CASH_BELL_DIRECTORY ABSOLUTE_EMPTY_OUTPUT_DIRECTORY` from cash_bell. Use a debug-capable editor build so assertions run. Both arguments must be absolute paths and the destination must already exist. The test cycles every living customer, checks the return slot, tests heat and cooldown, motion, door, vent, bolt and lid, and writes all room views.
