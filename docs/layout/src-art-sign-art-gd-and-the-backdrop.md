## src/art/sign_art.gd and the backdrop

- `src/art/sign_art.gd` (`SignArt`): the factory's painted sign boards, laid on once at their own
  shape; `FalseFrontBuilding` hangs one for its `sign_text` (SALOON, DRY GOODS, …) where there is
  one, else the lettered label. **Painted signs** (2026-10-25, Sean #402): `FacadeArt._sign` lays a
  front's painted letters (`letters_<text>`, the factory's kind `lettering`: a sign-writer's letters
  painted on white, `reduce.py` takes the white into alpha) on its own boards, and the saloon's
  framed board from `SignArt.board_id` (R1's boards: `R1_BOARDS` over `BOARDS`); the porch boards
  (`_hung_board`) are two painted faces back to back; the squares drawn in code
  (`letter_sign.py`) only where nothing's painted. Paid painting: People workflow `textures =
  paid:BUDGET:ids` (`paint_textures.py --budget`). `src/art/street_dressing.gd` (`StreetDressing`, a node in the test
  street): the false fronts down the street (`BUILDINGS`: saloon, general store, barber, hotel, eating house;
  livery, jail, assay office) and their boardwalks (`WALKS`), carriage lanterns, barrels,
  crates, hay, hitching rails with horses (`_rail`), a covered wagon and a buckboard, boards hung
  under the porches (`_hung_board`: MEALS, BATHS, ROOMS, GUNSMITH, SHERIFF, ASSAYS), telegraph poles
  and wire, the water tower over the roofs on the right, dry
  grass (`src/art/dry_grass.gd`, `DryGrass`: one multimesh of crossed-quad tufts, thick along the
  road's edges, none under floors or down the wheel tracks). **The street is one painted 8 m tile**
  (`road_wide`, kind ground: ruts, hoof marks, stones and grass painted as real things from
  above, docs/ART_REVIEW.md §8.3); `ground.gdshader` lays it along the street with its middle on
  the road's centre line, mirrored end for end every other 8 m and the 2 m `road` tile showing
  through in broad patches (its own drawn ruts and pebbles are left out while it's in use; without
  it they draw as before). The ground has its own `light()`: the sun's direct light scaled
  (`sun_direct` 0.7) plus an unshadowed share of it half way to grey (`sky_fill` 0.15: the ground
  faces the whole sky, and the painting's road is lit ochre in the fronts' shadows too; a flat
  surface under a 15-degree sun drew at L* 20 to the painting's 50); `sun_wrap` is there, 0. The
  sky (`src/world/sky.gdshader`, `disable_fog`) paints its own horizon haze, keeps the warm glow
  near a low sun and the rest a pale grey-blue (the painting's upper sky is L* ~61), and has
  painted clouds (`cloud_shape()`: loose bands of small ragged heaps stretched across the street,
  `cloud_cover`/`_scale`/`_ragged`; soft-edged, shaded smoothly from cream-gold tops through warm
  bodies to grey-violet undersides, `cloud_tones` 0 = smooth; dark at night). The sky is smooth
  (`sky_squares` 0, `sky_mosaic` 0 since §10.4: the painting's sky and far clouds are soft).
  **The painted sky** (2026-10-16, Sean's `targets/7_sky_target.jpg`): while the sun is low
  (`painted`, under ~26 degrees) two painted panels replace it, 180 degrees each toward and away
  from the sun (`tools/textures/paint_sky.py` paints them, `reduce_sky.py` cuts them to
  `assets/textures/sky/` with `sky.json`, Backdrop hands them over), turned and lifted so the
  painted sun lies on DayCycle's; `paint_gain`, `paint_saturation`. Only what's seen: the radiance
  pass (`AT_CUBEMAP_PASS`) keeps the coded sky, so the town's light doesn't move with it. The haze
  at golden hour is DayCycle's (`volumetric_low_sun` 0.3: at 1, with `fog_low_sun` 0.85, it took
  the street's darks from 7.6% of the frame to 1%); the saloon's smoke is its `room_haze` (0.02).
  **The painted backdrop** (`src/art/backdrop.gd`, `Backdrop`, added by StreetDressing): the
  country round the town as three painted strips on rings round `CENTRE` (far spires and mesas 650
  m, mid hills 430 m, near foothills with junipers 260 m), lit by the time of day in
  `backdrop.gdshader` (unshaded, its own haze from the fog's colour, colours through the ACES
  inverse: as painted at noon, gold on the sunward side and warm shade with gold skyline rims with
  the sun low, dark at night). Painted by `tools/textures/paint_backdrop.py` (People workflow input
  `backdrop`: all / a layer / panels; FLUX.2 [max], four 90-degree panels a layer on a green
  screen, the street painting's mountains as reference; `tools/textures/backdrop.json` says what
  each panel shows, its bearing and `shift`, the layer's `scale` and `band`) and cut by
  `reduce_backdrop.py` (runs anywhere: green keyed out, the band under the land's foot dropped,
  squares at 0.15 degrees (half the first cut's: the painting's far rock is soft; since 2026-10-17
  `smooth`: 0.1 degrees, its own colours, read filtered, no mosaic or palette), panels shown
  smaller than 90 degrees tapered at their sides, the near layer kept to a low band under a
  rolling hill line, columns filled solid, a faint mosaic, a palette a layer (40/36/32 colours);
  in the shader each layer's haze is scaled by the scene's fog density (`haze_scale`) → `assets/textures/backdrop_<layer>.png` + `backdrop.json`). Bearings increase to
  the right as you look out (`Backdrop.direction()`: 270 is west, down the street).
