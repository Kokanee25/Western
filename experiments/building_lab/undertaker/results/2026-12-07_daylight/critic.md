# Blind critic, round 1 (#1639): Q = indoor eye 2.2, K = 2.8, M = 2.8 with the windows' day fill x1.5

The critic saw only the reference and the three renders of five views, labelled Q/K/M.

1. Per view: workroom M, bench M (K nearly the same), side_door K/M tied, lid M (very small difference). Q is the
   darkest and most contrasty in every view.
2. Saloon (door): none blown; M slightly washed (the gallery wall flat and creamy); K reads best.
3. Overall: M by a slim margin over K, low to moderate confidence; K the safer for the saloon. "The three differ far
   less than any of them differs from the reference."
4. Against the reference, most important first:
   1. Exposure and key: the reference is high-key daylight; the renders dim and low-key, deep shadows on the
      ceilings, far walls and under the benches.
   2. Dark back walls (the lumber room's partition, rough dark boards) where the reference is whitewash everywhere:
      they kill the bounce.
   3. Floors still read a little varnished (a blue-grey sheen at glancing angles); the saloon's floor plainly glossy.
   4. Colour: cool blue-grey shadows on the floors against cream walls; the reference a warm dusty white.
   5. No clear sun patch on the floor; the light comes in as a hazy glow at the doorways.
   Moire: still a fine moire on the workroom's and bench's ceilings, a little shimmer on thin vertical boards.

Taken: K (2.8: M's extra window fill moves every room's day fill and barely shows), and the floors' matte made firmer
(FL1 `rough_min` 0.82 -> 0.9, specular 0.2 -> 0.12) after this round, not re-judged.
