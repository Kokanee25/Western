# Blind critic: the film's stills (#1629 B3)

Given: stills/ (before, shot, blown, burning; GPU, 960 wide) and the aim (the fill follows breaks, char, fire); no code.

**Placement: larger indie 50%, small indie 25%, AA 22%, AAA 3%.**

**Its top three:** (1) when the wall breaks the far end reads *brighter*, not darker: pale broken studs, a warm haze in the
middle third, hard stripes across the floor (lower right); (2) the fire's light an even orange wash over ceiling and walls,
no falloff, the near corners not kept dark; (3) burnt members by the flames still pale, the flames blocky bars.

Our reading (not settled): the fill itself fell (0.449 -> 0.395 in frames.csv); what brightens after the blast is the room's
haze thickening (`haze_per_blast_kg`) in the lamps' light, the blast's dust, and the new hole's sky spot (the floor's stripes,
light through the standing studs). The charge doesn't char; the fire's char shows only as the fire works. The fire's wash is
FireSystem's own lights (range 4-14 m, one shadowed) plus the fill rising with it. B4 looks at these view by view.

---

The critic's answer, as given:

1. Placement: small indie about 25%, larger indie about 50%, AA about 22%, AAA about 3%. The base lamp-lit frame reads well.
2. 1 -> 2: the fill doesn't change; a small hole, nearly believable, but no cool night fill round it. 2 -> 3: the fill goes
the wrong way: the far end brighter, the broken studs cream and tan as if lit from inside, warm haze in the middle third,
bright parallel stripes on the floor (lower right), the ceiling the same orange, the corners no darker. 3 -> 4: the fire
warms the room strongly, right in direction, but the whole room comes up evenly, the near-left wall and foreground floor too.
3. Problems: (1) 3_blown centre band, bright pale wood where the opening to the night should be; (2) 4_burning upper half, an
even orange wash with almost no falloff; (3) 4_burning centre right, blocky stair-stepped flames; (4) 3_blown and 4_burning
lower right, hard floor stripes with no visible source; (5) the back wall's wood by the flames stays pale.
4. Fixes: take the broken wall's bounce away and let the night in (broken edges lit from outside or near black); fire light
falling off and blocked; char darker, and the floor stripe found and removed.
