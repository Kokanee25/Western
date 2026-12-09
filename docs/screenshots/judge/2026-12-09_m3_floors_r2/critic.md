# Blind critic, #964 M3 round 2

References: the undertaker's workroom and coffins paintings, the Trinidad saloon photograph. Renders: `rooms/after_*.jpg` (960x540). Floors and furniture only.

1. **No walked paths: the wear is spread evenly over each floor, not scoured along routes.**
   Renders: after_showroom, after_showroom_coffins, after_shop, after_bar, after_bench.
   Crops: showroom 380 380 480 160 (door to coffins to the office door: same grey wash on every board); shop 80 380 800 160 (the aisle from the door to the counters is no paler than the floor under the tables); bar 560 380 400 160 (in front of the bar and between tables is the same glossy brown as far from them).
   Wrong: every board carries the same light-grey weathering and grain from wall to wall. There is no paler, matte band from the door to the counter, bar or bench, and no darker, oil-rich, dusty margin along the walls and in corners, so the room doesn't read as lived in.
   Fix: drive the wear from a per-room traffic map (door to counter/bar/bench/coffin), pale and matte with raised grain on the path, darker oiled boards with dust at the walls and in corners.

2. **The sheen is an even varnish, and in the saloon a wet gloss.**
   Renders: after_bar (most), after_showroom_coffins, after_showroom.
   Crops: bar 560 380 400 160 and 60 360 200 180 (lamp highlights smeared evenly down every board); showroom_coffins 380 300 560 240 (window light makes a uniform glossy streak across the planks).
   Wrong: the specular is continuous and the same on every board, so the floor reads as polished or lacquered. It should be broken: dull where people walk, a dark oily sheen only at the edges.
   Fix: break the roughness up with the wear map plus per-board and low-frequency noise (matte on the paths, satin oil at the walls, never a mirror streak).

3. **Furniture looks factory-new and clean: flat orange stain, no dust, no oak pores or fleck, no handling wear.**
   Renders: after_desk (most), after_bench, after_workroom, after_showroom.
   Crops: desk 240 140 460 260 (rolltop: one uniform orange tone with no pores, no dust in the pigeonholes or on the back shelf, no wiped patch in front of the blotter, edges crisp); workroom 200 320 280 220 (the coffin boards and bench are pristine pale pine with no grime or tool marks); showroom 230 280 180 120 (the black casket is an even plastic-like sheen).
   Wrong: it reads as a catalogue model. Nothing shows years of use: no dust where nobody works, no darkened, polished edges where hands go, and no open-pore oak grain or ray fleck.
   Fix: give the oak a pore/fleck normal and albedo, add dust masks on the upper faces away from the work zone, and darken and polish the edges and the work area.

4. **The floors are too uniform and repetitive in colour and plank layout, especially the store's.**
   Renders: after_shop (most), after_showroom, after_bench.
   Crops: shop 80 380 800 160 (long same-toned blonde boards with regular butt joints in neat columns, like a laminate); bench 600 300 360 240 (a sharp dark rectangle of boards beside the hatch reads as a pasted-on patch).
   Wrong: every plank has nearly the same value, and the joints line up in a grid. Where variation does appear, it comes as a hard-edged block rather than graded wear or replaced boards, so it looks placed.
   Fix: vary the tone and width board by board, stagger the butt joints irregularly, and blend any repaired or darker zone with soft edges and wear.

5. **No dirt in the joints or along the edges, and the skirting meets the floor too cleanly.**
   Renders: after_showroom, after_showroom_coffins, after_desk, after_shop.
   Crops: showroom 130 370 120 170 (the floor meets the skirting crisply with no grime line); showroom_coffins 640 340 320 200 (the floor runs clean into the doorway and the wall base); desk 120 400 200 140 (the boards under the desk and by the green skirting are clean).
   Wrong: the joints are thin clean lines, with no packed dirt, no grime collected at the wall bases and none under the furniture. The workroom's shavings are the only dirt, and they lie as a scattered decal on a clean floor.
   Fix: put a dark dirt fill in the board gaps that thickens towards the walls, furniture feet and doorways, with dust drifts at the skirting.

**Do the floors read as walked along sensible paths? No:** the wear and sheen are the same across each whole floor. No room shows a paler, matte route from the door to the counter, bar, bench or coffin, or darker, dusty margins where nobody treads.
