# Blind critic: the undertaker's cellar after the bounce by room (#1574 B1)

Given: the six cellar views (renders/, lavapipe 960x540) and no other context, asked as 2026-12-04_cellar_light's critic was
(placement, what places it there, the light, top three).

**Placement: larger indie, low end (65%)** (2026-12-04: solo or small indie, edging toward AA, 70%).

**Its top three:** (1) the bounce and fill: lift the crushed shadows with sourced bounce, and lose the sourceless blue fill
in the stairwell and the doorways, and the table top's bloom; (2) AO and contact shadows at the props' feet and the walls'
feet; (3) the props' detail and dressing, and the stone's depth and scale.

**Crushed, as it saw them:** coffins' left wall and coffin front (the right wall "close": in 2026-12-04's it was crushed);
rack's post and left panel; embalming_shelves' left wall and the table's underside; ice's right wall's planks.

---

The critic's answer, as given:

## 1. Placement
Larger indie, at the lower end. The texture work is decent and the lighting is warm and atmospheric, but the simple geometry, sparse small props and several lighting faults give it away. Confidence: 65% larger indie, 25% small indie, 10% AA.

## 2. What places it there
1. **The table top blows out under the lamp.** The embalming table has a hot white bloom that reads as a lit panel, not as wood: embalming.jpg (580,290,720,360).
2. **The props are boxy, unworn and lit flat.** The coffins are plain extruded boxes with tiny handles and no edge wear or bevels: rack.jpg (300,170,670,390). The ice bin's open lid is a flat grey panel: ice_bin.jpg (570,125,950,290).
3. **The stone looks like one large tiled texture.** The plaster-stone walls have big, soft, repeating cell shapes with no depth or parallax: embalming_shelves.jpg (40,0,680,330), embalming.jpg (0,0,250,540). Up close, the left wall in embalming.jpg looks like a smeared decal.
4. **The rooms are sparse.** There is very little clutter: no tools on tables, no cloths, no labels, no dust or grime where wall meets floor, so the rooms feel staged and empty: ice.jpg (480,290,600,400), rack.jpg (380,380,700,540).
5. **The ice isn't believable.** The blocks are clear glassy cubes on a brown slab, with no frost, meltwater sheen or scattering: ice_bin.jpg (310,220,470,310). The puddle on the floor in front looks pasted on: ice_bin.jpg (420,355,510,390).

## 3. Light
- **Do the lamps light their rooms?** Mostly. The embalming sconce and the ice-room lamp both fall off plausibly. In coffins.jpg the far lanterns light their own pockets, but the foreground room has no visible source and a warm wash of unclear origin. In ice.jpg no lamp is visible, yet the room is evenly lit.
- **Are the darks readable?** Partly. These areas are crushed to black:
  - coffins.jpg: the left wall and coffin front (0,150,320,540); the right stone wall (620,0,960,540) is close.
  - rack.jpg: the upright post and left panel (0,0,300,540); the floor and stair base at bottom right (600,380,960,540).
  - embalming_shelves.jpg: the left wall (0,0,180,540); the table's underside and front edge (420,400,900,540) lose the boards.
  - ice.jpg: the right wall's planks (780,40,960,540) are nearly black.
- **Light with no source, or leaks:**
  - The table-top bloom in embalming.jpg looks self-lit.
  - The stairwell in rack.jpg (790,30,960,480) is a cold blue-grey with no source in view, and reads as fill leaking in.
  - The room beyond the door in ice.jpg (480,130,620,300) is flat and evenly lit.
  - The ceiling boards in coffins.jpg (330,0,620,110) are lit bright orange, more evenly than the lamp below could manage.
- **Contact shadows:** weak to missing.
  - The bucket and demijohn in ice.jpg (325,365,440,445) have only faint occlusion.
  - The ice bin's legs float: ice_bin.jpg (740,380,840,480).
  - The rack's base has some: rack.jpg (330,380,420,420).
  - Shadow casting itself works: the distillery's shadow on the wall in embalming_shelves.jpg is good.
- **Hard seams:**
  - In ice.jpg the floor tiles end at the plank wall with a dark line and no transition (600,400,780,440).
  - In ice_bin.jpg the stone wall meets the ceiling beam at a visible seam (180,0,560,45).
  - In rack.jpg the stone wall meets the plank partition sharply, with a light step in the texture (640,20,720,330).

## 4. Top three
1. **Fix the bounce and fill.** Lift the crushed shadows with sourced bounce light, warm near the lamps. Remove the sourceless blue or flat fills in the stairwell and the doorways. Clamp the table top's specular and bloom so it reads as lit wood.
2. **Add ambient occlusion and contact shadows** where props and legs meet the floor, and where walls meet floors and ceilings, so objects sit in the room.
3. **Dress and detail the props.** Bevel and wear the coffins' edges and hardware. Give the ice frost, meltwater and sawdust. Add clutter to the tables and shelves. Give the stone texture real depth (a height or parallax map) at a smaller, less repetitive scale.
