# Blind critic, #964 M3 round 1

Seen: the two undertaker targets' style (workroom.jpg), the Trinidad saloon photograph, and the seven renders in `rooms/`. Crops are x y w h in the 960x540 frame.

1. **The store's walked path is a straight painted stripe.**
   Render: after_shop.jpg. Crop: 360 380 100 160 (and 80 380 800 160 for context).
   What's wrong: a single pale band runs dead straight from the back door to the camera. It is one board-run wide, has hard parallel edges and is the same lightness all the way down. It reads as a runner or a decal, not as wear. Nothing leads off it to the counters (left post-office desk, right shelving counter at 770 300). The rest of the floor is one even tan with no darker, oil-and-dust margin at the walls.
   Fix: make the wear a soft-edged, branching field that is widest at the door and fans out to each counter front. Darken and dust the margins along the walls and under the tables.

2. **The saloon floor is one uniform glossy red-brown with no wear at all.**
   Render: after_bar.jpg. Crop: 600 330 360 210 (also 430 360 200 180 in front of the bar).
   What's wrong: the whole floor carries the same saturated red tone, the same contrast in the flat-sawn grain, and the same specular sheen. There is no scoured, paler strip along the bar's foot rail or between the door and the bar, and no dark corners. The bar top and table tops are also an even, mirror-like varnish. The period photo shows a matte, dull, much lighter floor.
   Fix: desaturate and matte the boards. Add a pale, rough wear lane along the bar front and from the door to it. Darken the floor under the tables and by the walls, and break up the bar top's gloss with ring marks and a wiped zone.

3. **The undertaker's showroom floor is evenly grey-washed, like a weathered outdoor deck.**
   Renders: after_showroom.jpg and after_showroom_coffins.jpg. Crops: 380 320 420 220 (coffins) and 150 380 500 160 (showroom).
   What's wrong: every board has the same whitish, raised-grain bleaching and the same sheen. The "worn" look is spread uniformly to the walls and the baseboards, so no path exists (door to coffins to office). The repeated cathedral-grain figure is visible board after board, and dotted nail lines run in perfectly even rows.
   Fix: keep the bleach and raised grain only in a lane from the street door past the coffins to the office doorway. Make the rest darker oiled fir with dust at the baseboards, and vary the grain figure and nail spacing per board.

4. **The furniture is clean, flat and plasticky: no open pores, no ray fleck, no dust, no wiped zones.**
   Renders: after_desk.jpg (crop 230 140 480 400), after_bar.jpg (bar top 200 290 420 250), after_workroom.jpg (benches 200 330 300 200).
   What's wrong: the roll-top desk is a single orange-tan tone with almost no grain, so it reads as painted MDF. The drawer fronts are identical. The writing surface carries no wear around the blotter and no dust on the pigeonhole shelf or the top. The coffin-board benches and new boards in the workroom are the same featureless pale yellow.
   Fix: give the oak an open-pore normal/roughness map with occasional ray fleck. Darken and dust the tops of the pigeonholes and the far corners, and add a hand-polished, slightly darker patch where the writer's arms rest.

5. **The workroom floors are too cold and too even, and the dark wall margins and joint dirt are missing.**
   Renders: after_bench.jpg (crop 0 300 960 240) and after_workroom.jpg (crop 0 330 560 210).
   What's wrong: the boards are a bluish-grey, silvered tone like exposed exterior planking. The target workroom's floor is warm, dark, oiled pine, lighter only around the bench. The wear is spread evenly. Corners and the base of the walls (e.g. bench 880 330 80 100, by the stove) are no darker than the middle, and the joints don't hold packed dirt. The shavings are the only sign of use, and they lie in a fairly even scatter rather than piling under the bench vise and in the corners.
   Fix: warm the base tone to oiled pine. Confine the pale, worn area to the bench front and the door-to-bench route. Darken the room margins and the board seams, and bank the shavings against the bench legs and the walls.

**Walked along sensible paths? No.** Only the store shows a path, and it is a straight painted stripe that ignores the counters. The saloon has no wear at all, and the undertaker's rooms are worn evenly edge to edge, so nothing ties wear to the doors, counters, bar or benches.
