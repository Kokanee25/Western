# Blind critic: stone scan, round 4 (2026-12-04)

Targets: the jail sheet (`experiments/building_lab/jail/sheet/sheet.jpg`), the undertaker sheet
(`experiments/building_lab/undertaker/sheet/sheet.jpg`), `docs/concept/style/interior-jail-night.png`.
Renders: `requests/render/out/stone-scan-r5/` (jail: front, corner, office, corridor, cell; undertaker:
ice, ice_bin, embalming_shelves, rack). Crops in `critic/`.

## 1. The cell wing is cold blue and clinical, not warm stone and lamplight
- Crop: `corridor.jpg 0 100 900 440` (`critic/1_cell_wing_cold_blue.png`), also `cell.jpg 200 300 760 240` (`critic/1b_cell_floor.png`).
- Render: walls read as white marble with blue veins; the floor is a pale blue square-tile grid; overall
  cool daylight-blue cast, like a bathroom.
- Painting: rough rubble/coursed stone walls in warm ochre-grey, worn dark plank floor, a hanging lantern
  throwing amber pools; the night concept is all amber wood and iron.
- Likely cause: the cell wing has a wrong or fallback material (a plaster/marble or tile texture) on walls
  and floor, lit by cool sky fill with no warm interior light.
- Cheapest fix: put the jail's stone wall material and the plank floor (as in the office) on the cell
  wing's walls and floor; add one warm lantern light in the corridor.

## 2. The office is an empty, blotchy grey box
- Crop: `office.jpg 180 150 720 390` (`critic/2_office_empty.png`).
- Render: bare room, no furniture at all; walls are grey with large dark blotches like mould or a stretched
  noise texture.
- Painting: whitewashed stone with wanted posters and maps, a desk with lamp and ledger, pot-bellied
  stove, bench, gun rack, coat hooks, safe; warm light through the windows.
- Likely cause: the office dressing is not placed in this build; the plaster texture is scaled too large
  so its dirt reads as giant blotches.
- Cheapest fix: place the office props from the floor plan (desk, stove, bench, rack, safe, posters);
  shrink the plaster texture's scale/tile size so dirt reads as grime, and warm its tint.

## 3. Outside, the ground is near-black and the stone reads dark grey (and the front shot is blocked)
- Crops: `corner.jpg 0 300 960 240` (`critic/3_exterior_dark_ground.png`); `front.jpg 0 0 460 540` (`critic/3b_front_blocked.png`).
- Render: the street ground is a dark chocolate-black, most of the frame; walls are dark grey cobble with
  little sun on them. In the front view a big orange object in the foreground hides nearly half the frame,
  and there is no SHERIFF sign or porch step.
- Painting: pale, sunlit dusty ground; golden, warm limestone walls with clear quoins; the front fully
  visible with its sign over the door and a stone flag walk.
- Likely cause: ground albedo/exposure too low for low sun (or ground in shadow); stone albedo too dark;
  the front camera sits behind a prop (a wagon or horse) or the view is placed wrong.
- Cheapest fix: raise the ground texture's brightness toward a pale tan; brighten/warm the stone albedo;
  move the front camera clear of the foreground object; add the sign board.

## 4. The cellar floor is a clean pale tile grid
- Crop: `ice_bin.jpg 250 340 710 200` (`critic/4_cellar_floor_tiles.png`); same in `ice.jpg` and `rack.jpg`.
- Render: large cream square flags with dark straight grout lines, like a kitchen floor; black hard-edged
  patches (rugs/sacking with pitch-black shadows) sit on it.
- Painting: an earthen floor of packed dirt, straw and sawdust; irregular, dim and dirty.
- Likely cause: a flagstone/tile floor material used for the cellar; the floor items' shadows have no
  ambient fill.
- Cheapest fix: swap the cellar floor to a dirt/straw material (or darken and break up the flags heavily);
  raise ambient in the cellar so shadows under mats aren't pure black.

## 5. The ice is a few small grey-blue tins, not big translucent blocks
- Crop: `ice_bin.jpg 290 215 205 170` (`critic/5_ice_blocks_small.png`).
- Render: four small opaque grey-blue boxes with a stencilled mark, sitting in a crate; read as tins or
  soap, not ice.
- Painting: a wall of big pale, glassy ice blocks stacked in sawdust behind a heavy plank door, catching
  the lantern light.
- Likely cause: ice blocks modelled small with an opaque, flat material (and a label-like texture).
- Cheapest fix: scale the blocks up to proper cut-ice size (about 0.5 m), stack more of them, give them a
  pale, slightly translucent/specular material and bed them in sawdust.

## Notes
The undertaker's embalming room (`embalming_shelves.jpg`) and the stone walls in `ice.jpg`/`ice_bin.jpg`
are the closest to the paintings: warm rubble stone and lamp light read right there.
