# Blind critic, #1790 round 2

References: undertaker showroom.jpg and coffins.jpg (paintings), figure-undertaker-workshop.png (painting), saloon_trinidad_co_1880s.jpg (photo). Renders: `rooms/<room>_P.jpg` and `_Q.jpg` for showroom, showroom_coffins, bench, bar, bar_night, shop, desk (960x540).

| room | walked path better | sheen better broken | furniture better | one-line reason |
|---|---|---|---|---|
| showroom | P | P | tie | P has a paler, duller band from the door toward the coffins and darker boards by the walls; Q is one even brown with no path. |
| showroom_coffins | P | P | tie | Same as the showroom: P's worn lane reads between the coffins; Q is uniform. P's lane is a little grey, like a wash. |
| bench | Q (slightly) | tie | tie | Both read as a used shop floor (shavings, blue-grey wear). Q is a touch warmer and less blue in the open lane; the difference is very small. |
| bar | tie | tie | tie | The two are almost the same pixel for pixel (mean diff 0.6/255). The saloon floor is nearly black, so no path can be seen. |
| bar_night | tie | tie | tie | Almost the same. The bar top is an even satin varnish with one hot highlight under each lamp, and nothing on the floor reads as broken sheen. |
| shop | P (slightly) | P (slightly) | tie | P has a faintly paler centre aisle from the door to the front; Q is a bit brighter all over and more even. Neither has dark, dusty edges by the walls. |
| desk | tie | tie | tie | Almost the same. The desk looks factory-new in both. |

## The five biggest differences from the references

1. **The saloon floor is lost in black (bar, bar_night, either set).** Crops: bar_P 560 300 400 200; bar_night_P 580 340 380 200. In the Trinidad photo the floor is the brightest, most worn surface in the room, scuffed pale in front of the bar. Here it is a near-black brown with no path from the door to the bar, and no lamp pools on the boards. **Fix:** let the lamps' light reach the floor. Lift the floor's base value about a stop, and wear the lane in front of the bar rail visibly pale and dull.
2. **The worn lane in the showroom reads as a grey wash, not wear (showroom_P, showroom_coffins_P).** Crops: showroom_P 300 360 420 180; showroom_coffins_P 320 380 500 160. The paintings show wear as sun-bleached, dry and raised grain *inside each board*, with board-to-board variation. P's lane is a soft grey haze laid across the boards, the same on every plank. **Fix:** break the wear per board (each plank its own amount, stronger on the leading edges), pale it toward dry silver-tan rather than grey, and keep the gaps dark through it.
3. **Bright white lines where the floor meets the walls and furniture (showroom, showroom_coffins, desk; both sets).** Crops: showroom_P 120 320 200 220 (left skirting); showroom_P 680 300 280 160 (back-room desk base and threshold); desk_P 0 330 200 60. A thin lit seam runs along the skirting and under the back-room desk, like an outline drawn on. The references have dark, dusty corners there. **Fix:** remove the edge highlight or rim, and darken and dust the 10-20 cm strip along every wall and furniture foot (ambient occlusion plus a grime mask).
4. **The furniture is factory-new (desk, showroom coffins and trestles, bar top; both sets).** Crops: desk_P 300 300 380 240; showroom_P 230 180 200 180. The doctor's roll-top is clean, even orange pine with crisp, evenly lit edges and bright pulls. It has no darkening round the pulls, no worn corners and no dust in the pigeonholes. The coffins have spotless, even finishes. The reference desk and counter are darker, oiled and rubbed pale on their edges. **Fix:** darken and desaturate the desk wood, add grime round the pulls and in the recesses, and rub the top's front edge and the drawer fronts lighter. Add dust on the horizontal tops. The bar top needs rings and rubbed patches, not even varnish.
5. **The shop floor is evenly bleached, with a hard seam line (shop, both sets).** Crops: shop_P 0 400 960 60 (the straight cross-joint running the full width); shop_P 0 330 200 200 (the walls, no darker edge). Every board is the same light tan and satin. A long, perfectly straight cross-joint runs across the whole room, like a ruled line. The walls have no darker, dustier band. **Fix:** stagger the board ends at random lengths, and darken and dust the boards within about 0.5 m of walls and under counters. Make the aisle from door to counter duller and greyer than the rest.

Also seen: in the showroom (both sets), the wood grain near the left wall is magnified into large rings that look like a stretched texture (showroom_P 130 380 90 150). The bench's sawdust lane is the only floor that reads as truly used.

Does the walked path read from the doorway in the better sets? Partly: it shows in the showroom P sets and faintly in the shop P set, but as a grey haze rather than worn boards, and not at all in the saloon.
Does any set look painted-on or drawn? Yes: showroom_P and showroom_coffins_P's lane looks like a laid-on grey wash, and the white skirting and threshold lines in the showroom and desk views (both sets) look drawn.

---
Key (added after judging): P = before (M3) in showroom, showroom_coffins; P = after (round 2) in bench, bar, bar_night, shop, desk. Materials judge: P = after (round 2) in every swatch.
