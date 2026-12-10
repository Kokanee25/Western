# Blind critic, #1818 round 1

Judged: floor and furniture only, P against Q per room (960x540 renders), against the undertaker showroom and coffin-room paintings, the undertaker workshop painting and the 1880s Trinidad saloon photo. Crops are `x y w h` in the named render.

| room | walked path | board to board | sheen | furniture | one-line reason |
|---|---|---|---|---|---|
| showroom | P slightly | P | P slightly | tie | P's boards vary more in tone and a duller lane shows mid-floor; Q is greyer and evenly speckled with pale glints. |
| showroom_coffins | Q slightly | Q slightly | Q slightly | tie | P lays a pale grey wash across the boards in from the door (looks applied); Q is warmer, with softer board-to-board differences. |
| bench | tie | tie | Q slightly | tie | P has a cooler, bluer gloss across the middle of the floor; otherwise the same, with the same pale rectangle of boards at right. |
| bar | tie | tie | tie | tie | Hardly any difference; the floor is too dark to judge wear in either. |
| bar_night | tie | tie | tie | tie | The floor is mostly hidden or dark; the visible changes are in the people, not the floor or furniture. |
| shop | Q slightly | P | P slightly | tie | Q shows a paler centre lane from the back door but reads as a bleached wash, and its boards flatten out; P keeps board tone and a broken sheen. |
| desk | tie | tie | tie | tie | Practically the same image; the desk is clean and new-looking in both. |

Better sets: showroom P, showroom_coffins Q, bench Q (slightly), shop P; bar, bar_night and desk tie.

## Five biggest differences from the references

1. **The floors have a cool, blue-grey gloss where the references show warm, dry wood.** The showroom painting's boards are sun-bleached, matte and warm; the renders catch a blue-white specular wash that reads like wet or lacquered deck. Crops: `bench_P 300 300 400 200`, `showroom_Q 400 340 400 190`. Fix: warm the floor's albedo, raise roughness overall (dry, unfinished pine), keep only faint satin in the untrodden margins, and stop the sky or window reflection tinting it blue.
2. **No walked lane reads from the doorway in any set.** In the showroom painting the traffic area from the door to the counter is abraded paler and duller, with grain raised and board edges rounded; in the renders wear is either nowhere (showroom, bench) or a broad soft wash (shop Q, coffins P) with no direction or edges. Crops: `showroom_P 250 300 500 240`, `shop_Q 380 330 200 210`. Fix: drive a wear mask along the real path (door to counter, door to bench), narrow (one or two people wide), and make it change the material (finish worn off: rougher, paler bare wood, grit in the joints), not a colour tint; let it fade into the boards at its edges and leave the corners and under-furniture dark and untouched.
3. **The shop's butt joints line up in one column down the centre, like a tiled texture.** Real floors stagger their joints at random; this hard seam running from the camera to the door reads as a repeat, and pulls the eye more than any wear. Crop: `shop_P 430 330 100 210` (same in Q). Fix: stagger board lengths and joint positions per row with a seeded random offset; vary each board's length.
4. **Pale dashed lines along edges.** The pine and red coffins carry bright dotted lines along every edge and moulding, and there are white hairlines where the floor meets the baseboards and the desk's feet; they read as drawn stitching, not nail heads or wear. Crops: `showroom_coffins_Q 340 170 300 150`, `showroom_P 700 330 180 30`. Fix: make nail heads sparse, small and dark (iron, not bright), and replace the floor-to-wall white seam with a contact shadow (AO) and dust collecting in the corner.
5. **The furniture is factory-new.** The roll-top desk is one even orange-brown, with crisp sharp edges, clean drawer fronts and untouched pulls; the reference desks and benches are dark, varnished, scuffed at corners and handles, darker with grime in recesses. Crops: `desk_P 230 140 480 400`, `showroom_P 730 250 100 110`. Fix: darker, less saturated varnish; edge wear (paler bare wood) on corners, the desk lip and around pulls; grime and AO in recesses and drawer gaps; slight sheen variation where hands rest.

## Answers

- **Does the walked path read from the doorway in the better sets?** No. In showroom P a darker band shows mid-floor but doesn't lead from the door; in shop P the lane is faint. Nowhere is there a track you'd notice from the doorway as a walked route.
- **Does any set look painted-on or drawn?** Yes: showroom_coffins P's pale grey wash across the boards in from the door (`showroom_coffins_P 330 280 400 200`) looks laid on; shop Q's bleached centre band (`shop_Q 300 330 360 210`) reads as a wash too. Drawn: the pale dashed edges on the coffins and the white floor-to-baseboard hairlines (both sets); the paler rectangle of boards right of centre in bench (`bench_P 820 395 90 70`, both sets) is a hard pasted patch.

---
Key (added after judging): P = after (r3) in showroom, bar, shop; P = before (M3) in showroom_coffins, bench, bar_night, desk. So r3 won showroom (path, boards, sheen), showroom_coffins (all three, slightly), bench (sheen, slightly) and shop (boards, sheen; the before's lane won the path slightly as a bleached wash); bar, bar_night and desk tie. Materials judge: P = after (r3) in every swatch.
