# Blind critic, #1818 round 2

Judged: floor and furniture only, P vs Q per room (960x540 renders), against the undertaker showroom and coffin-room paintings, the undertaker workshop painting and the 1880s Trinidad saloon photo.

| room | walked path | board to board | sheen | furniture | one-line reason |
|---|---|---|---|---|---|
| showroom | P slightly | tie | P slightly | tie | P has a faint duller lane from the side door past the black coffin; Q is one even pale-grey grain field |
| showroom_coffins | tie | Q slightly | P slightly | tie | P's lane is a dark mottled band (reads as a damp/grey wash, not polish); Q has no lane but cleaner board-by-board tone |
| bench | tie | tie | Q slightly | tie | P's floor has a cold blue-grey even sheen laid over everything; Q is browner and less washed; neither shows a lane |
| bar | tie | tie | tie | tie | Floor near-black in both; no lane, board or sheen difference readable |
| bar_night | tie | tie | tie | tie | Same as bar; the crowd hides most of the floor; no floor difference visible |
| shop | P slightly | Q slightly | P slightly | tie | P's centre aisle is a touch duller, but its darker front boards read as harder rectangles; Q is softer but uniform |
| desk | tie | tie | tie | P | Floor barely in shot; Q's drawer fronts carry pale dashed flecks that look drawn; P is cleaner (but factory-new) |

## Five biggest differences from the references (across the better sets)

1. **Grain is too busy and contrasty on every board.** Crop `340 300 620 240` in showroom_coffins_Q.jpg (and `130 340 560 200` in showroom_P.jpg). The references' boards read as broad, soft, dusty planks; here each board is a tight zebra of light/dark streaks that reads as a repeated texture. Fix: cut grain contrast by ~40%, widen the grain features, let per-board tone (not grain) carry the variation.
2. **Floors too dark, too saturated, not dusty.** Crop `130 340 560 200` in showroom_P.jpg vs the showroom painting's pale, sun-bleached grey boards. Fix: raise floor albedo, desaturate toward grey-tan, add dust/grit in corners, along skirting and under furniture so the open lane is the cleaner, darker-polished part.
3. **The walked path barely reads; where it does it is a wash.** Crop `380 300 400 200` in showroom_coffins_P.jpg: the lane is a dark, mottled cloud across boards, not a polished track. Fix: confine the lane to a doorway-to-counter/coffin path, follow board direction, make it slightly darker *and* smoother-sheened with a soft edge, and fade the grain within it (worn flat), rather than tinting.
4. **Furniture is factory-new; pale dashed lines on edges.** Crops `310 380 170 160` in desk_Q.jpg (pale dash flecks across drawer fronts) and `340 290 220 70` in showroom_coffins_Q.jpg (pale dotted bead along the coffin base edges). The workshop painting's wood is darkened at hand-touched spots and grimy in recesses. Fix: drop the pale fleck/dash pattern; darken and polish around pulls, top front edge and corners; dirt in drawer gaps and joints.
5. **Bar floor reads as black; no lamp pool, no wear.** Crop `590 380 370 160` in bar_Q.jpg vs the saloon photo's pale, scuffed floor. Fix: lighter, rougher floor albedo so lamplight lands on it, a worn lane along the bar front and to the door, sawdust/grit at the bar's foot.

Also noted: shop_P.jpg `360 470 140 70` has darker front boards that stop at hard ends (pasted rectangles); bench_P.jpg `280 380 300 150` has a cold blue sheen laid evenly over the boards.

## Answers

- **Does the walked path read from the doorway in the better sets?** Only faintly, in showroom P (and slightly in the shop P centre aisle). In showroom_coffins it reads as a grimy cloud, not a polished track; in bench, bar and bar_night it does not read at all.
- **Does any set look painted-on or drawn?** Yes: showroom_coffins_P (the dark mottled lane, a laid-on wash, `380 300 400 200`); bench_P (cold blue-grey sheen washed over the whole floor, `280 380 300 150`); desk_Q (pale dashed flecks on the drawer fronts look drawn, `310 380 170 160`); the pale dotted bead on the coffin bases in both showroom_coffins sets (`340 290 220 70`).

---
Key (added after judging): P = after (r3, round 2) in showroom_coffins, shop, desk; P = before (M3) in showroom, bench, bar, bar_night. So r3 won shop (path, sheen; lost boards: its darker front boards hard rectangles), desk (furniture: M3's drawer fronts had pale flake dashes), showroom_coffins (sheen; lost boards slightly), bench (sheen); M3 won showroom (path, sheen, slightly); bar, bar_night tie. Materials judge: r3 better in FL1_few (board to board PASS, a first) and FN1_few (marginal); M3 better in FL1_old and FN1_old; all within a grade.
