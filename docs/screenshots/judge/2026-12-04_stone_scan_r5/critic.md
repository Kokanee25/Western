# Blind critic: stone scan, round 5 (2026-12-04)

Targets: `experiments/building_lab/jail/sheet/sheet.jpg`, `experiments/building_lab/undertaker/sheet/sheet.jpg`, `docs/concept/style/interior-jail-night.png`. Renders: `requests/render/out/stone-scan-r9/jail/{front,corner,office,corridor,cell}.jpg`, `requests/render/out/stone-scan-r9/undertaker/{ice,ice_bin,embalming_shelves,rack}.jpg`. Crops in `critic/`.

## 1. The jail's cell wing is cold blue-white, with big soft "cartoon" stones under the whitewash
Crop: `jail/corridor.jpg 0 0 430 540` -> `critic/1_jail_whitewash_cold_blue.png` (same in `cell.jpg`)
- **Render:** the whitewashed wall reads as pale blue ice; under it are huge rounded stone shapes (each a third of the wall's height) with smeared blue-grey shadows, like a heavily scaled normal map on rubber. The floor is a grid of bright blue tiles. No lantern or warm pool anywhere; the light is all sky fill.
- **Target:** the cell room is dim and warm: rough rubble stone with small, sharp, varied stones and dark mortar, a hanging lantern and a high barred window throwing the only light; dark worn floor.
- **Likely cause:** the interior is lit only by blue sky ambient (no lamp/fire light) and the whitewash's stone relief is scaled several times too large and too soft.

## 2. The cells are wooden lattice crates, not riveted iron strap cages
Crop: `jail/cell.jpg 0 0 700 540` -> `critic/2_wooden_lattice_cells.png`
- **Render:** square-grid cages of thick, weathered grey wood slats, evenly spaced on all sides, nothing inside the cells (no bunks, buckets, blankets); the open-grid ceiling of the cages repeats like a crate.
- **Target:** "riveted iron strap-work cage": dark, thin iron straps woven in a tighter, heavier pattern with rivets, iron doors with lock plates, bunks with blankets in each cell.
- **Likely cause:** the cage material is a wood texture (or iron shading reads as wood under this light) and the strap width/spacing is too coarse; cell dressing not placed.

## 3. The undertaker's cellar stone is a flat, stamped crazy-paving pattern
Crop: `undertaker/embalming_shelves.jpg 60 0 440 280` -> `critic/3_stamped_flat_cellar_stone.png` (also `ice_bin.jpg`, `ice.jpg`)
- **Render:** walls are an even mosaic of same-sized, pillow-flat stones outlined by thin dark crack lines, like a printed wallpaper or stamped concrete; the outline pattern repeats across both walls and the stones have no depth, no deep mortar joints and no colour variety. The floor in `ice_bin.jpg` is large plain slabs with dark grout and stray bright white dash marks (around 500-650, 380-500).
- **Target:** rough, deep-jointed rubble with irregular stone sizes, partly lime-washed and flaking, strong lamp falloff carving each stone; floor of packed dirt and straw or rough flags.
- **Likely cause:** a single tiled albedo/normal with weak height and no macro variation; the white dashes look like a decal or z-fighting artefact on the floor.

## 4. The jail office is an empty grey box with blotchy whitewash
Crop: `jail/office.jpg 0 0 960 540` -> `critic/4_empty_grey_office.png`
- **Render:** a bare room with a large, clean plank floor and beams, nothing in it (no desk, stove, bench, gun rack, posters). The whitewash is a mid-grey smeared, spray-stained pattern that reads as dirty concrete; the stone only shows at one door reveal. Flat even light, no lamp glow.
- **Target:** cluttered warm office: posters on lime-white walls, flat-top desk with lamp and papers, stove, bench, coat rack; bright limewash catching warm window light.
- **Likely cause:** dressing not placed in this build, and the whitewash's dirt mask is too strong and too grey (lime should be near-white with stone showing through in patches).

## 5. The front view is blocked, and the facade lacks its signs and street life
Crop: `jail/front.jpg 0 0 720 400` -> `critic/5_front_blocked_no_signs.png` (also `corner.jpg`)
- **Render:** an orange, low-poly object (a horse or figure right against the camera) fills the left 45% of the frame. The jail facade has no "SHERIFF"/"JAIL" boards; stone on the exterior is a fine, uniform, busy cobble that reads darker and more even than the target; neighbours are plain white boxes and the ground is flat dark brown.
- **Target:** a sunlit, honey-coloured coursed rubble facade with dressed quoins, a stepped parapet carrying JAIL and SHERIFF signs, a stone flag walk and steps, and a lived-in street.
- **Likely cause:** the camera spawn overlaps an actor; the signage and neighbours are not in this build, and the exterior stone tiles too small with too little tone variation.
