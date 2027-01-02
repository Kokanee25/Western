## src/render (the per-texel look)

- `src/render/` — **one per-texel lighting system for the world, people and props:**
  `tiles.gdshaderinc` (mosaic tiles: `tile_centre()`, `tile_light_at()` moves `LIGHT_VERTEX` and
  the normal to the centre of the texel a fragment shows, from screen derivatives of texel coords,
  so light, shadows and fog are flat per texel; ragged tile edges; shader globals
  `tile_light`/`tile_ragged` in project.godot [shader_globals], set by `Settings.tile_look`,
  **P** cycles square / ragged / off, default square). Users: `texel_grid.gdshader(inc)`, the one
  material for everything in the world on the texel grid (`PixelArt.material()`: pixel texture at
  `texels_per_meter`, UV or triplanar mapping; members, blockouts, props; `member_holes.gdshader`
  is the same with bullet holes; a `WEAR` hook at the end of its fragment, inert unless defined, is
  the building lab's lived-in marks, `experiments/building_lab/wear.gdshaderinc`), `src/world/ground.gdshader`, and the people's
  `body_skin.gdshaderinc`. `MemberMesh` puts each face's size in UV2 so the point stays on thin
  faces. **A minimum square on screen** (shader global `min_square_px`, 2 render pixels since §10.4,
  was 4: the painting's far men are still 2–3 px blocks, but distance softens, never chunks; 0 = off;
  `screenshots.gd --min-square=N`): where a texel would be smaller, `tile_square()` gives squares
  of 2, 4, 8... texels, each the colour of the one texel at its centre (not the mip's average: that
  read plain) and lit as one, on the texel grid and the ground, so the far street stays chunky as
  the painting's does; `fixed_squares` keeps a material out of it (SignArt's boards: lettering).
  **The screen mosaic** (`depth_mosaic.gd(shader)`, `DepthMosaic` on the game camera, since
  2026-10-03, `Settings.mosaic` on by default, saved; `screenshots.gd --no-mosaic`, `--mosaic=K
  --steps=N`): the finished lit frame cut into blocks of about `MOSAIC_K` 5 / depth render
  pixels (3–4 px on a man across a table, 2 px far off, at 1280 wide: the saloon painting's
  blocks are nearly one size), each block one colour (the sample at its centre; a block takes
  its colour only from its own distance band, so a near thing keeps its own blocks), the light
  posterised into `MOSAIC_STEPS` 14 tones. Silhouettes go stair-stepped at the block size as the
  painting's are and a model's facets hide under the blocks. Not on the Compatibility renderer
  (no depth texture). The finish's softening is off by default under it (`LOOK_VERSION` 5).
  The first trial of it (`--screen-squares=N`, 2026-10-02) only chunked far surfaces and
  averaged each block, and lost to the old judge that rewarded noise. `pixel_screen`: F6.
  **The quantise-once look** (Pixel-factory's plan A1, 2026-10-03; `Settings.quantise_once`,
  **I** toggles, saved, off by default until Sean's eye on a real GPU; `screenshots.gd
  --quantise-once`): every pre-blocking step off (tile light off, `min_square_px` 0: Settings
  owns that global now, `MIN_SQUARE_PX` 2; `PixelArt.smooth`: the factory's textures from
  `assets/textures/smooth/`, the same paintings cut by `reduce.py --smooth` at four times the
  texels with no palette, the grid density ×4 with them; `PeopleBodies.smooth_paint`: a whole
  man's `<id>_skin_smooth.png` / `_head_smooth.png` from `fit_tripo.py --smooth`, no squares,
  from `head_paint.py bake --smooth`'s unquantised head) and the mosaic refined by
  `DepthMosaic.tuning` (`Settings.QUANTISE_TUNING`; shader knobs `depth_power`, block size as
  `block_k / depth^power`, 0.5 = nearly one size near and far; `soft`, pixels of blend across
  block edges; `average`, a block as the mean of its own band's pixels, with `dark_weight` the
  darker pixels weighing more so shadow edges keep the shadow; `sat_steps`, `hue_steps`, the
  block's colour snapped to a limited palette as well as `steps` of light; and `block_in` /
  `block_out`, the block size under a roof and in the open, 4 and 6 px: the mosaic node casts a
  ray up from the camera every quarter second and eases between them; `--mosaic-tune=k:v,...`,
  `--saloon-tune=` / `--street-tune=` for one shot). The world's materials take their textures
  when built, so the switch reloads the scene. Verdict in the status entries;
  `docs/screenshots/quantise_once/compare.png` (`tools/quantise_compare.py`).
  **Native is the default** (`Settings.NATIVE`, F2's first stop, since §10.10: render at the window's
  size; `LOOK_VERSION` 4 moves a saved 1280×720 to it) and **the finish pass** (off by default
  since the screen mosaic, `Settings.finish`, docs/ART_REVIEW.md §8.7; `screenshots.gd --no-finish`): `pixel_screen`
  softens a render pixel on a hard edge between blocks toward its neighbours (`finish_soften`
  0.5, a jump across the pixel both ways; fine lines and smooth areas untouched) and the tile
  light is worked out part way back from the tile's centre toward the fragment (shader global
  `tile_gradient` 0.3), a faint gradient of the real lighting across each tile.
  **The surface-blocks look** (docs/briefs/renderer.md, 2026-10-05; `Settings.surface_blocks`,
  **M** toggles and reloads the scene, saved, off by default until Sean's eye; `--blocks` on any
  run's command line for that run; `screenshots.gd --global=name:value,...` sets any shader
  global for a render): the blocks are the surfaces' own texels, as the tile look's are, with
  no screen pass. `tiles.gdshaderinc`: `block_soft` (global, render pixels of blend across a
  texel's edge: `tile_soft_point()` is the pixel-art anti-aliasing trick, the texel sampled at
  its centre everywhere but within that of its edge, where the sample slides to the neighbour,
  and `tile_sample_soft()` the bilinear fetch that blends there; the light is worked out at the
  same point, so it slides across the edge too), `light_bands` (each light's share in steps,
  `tile_band()`; 0 = smooth: the judge preferred flat blocks lit smoothly, bands drew rings on
  the table) and each material's `shade_tint` (what the lower light leans toward:
  `PixelArt.SHADE_TINT`, a warm brown, on the world and on skin). `texel_grid_blocks.gdshader`
  / `member_holes_blocks.gdshader` are the grid shaders with that `light()`
  (`PixelArt.blocks`, `grid_shader()`, `hole_shader()`; compare shaders with `is_grid_shader`
  / `is_hole_shader`, since either may be in use); `body_skin` and `ground.gdshader` take the
  globals in place. Under it `min_square_px` is 0 (distance softens into the mip and the haze,
  never chunks), the mosaic and the finish are off (`Settings.mosaic_active()`).
  `tools/pan_frames.gd` pans a view frame by frame and measures how much changes and flips back
  (the flicker probe's measures), for judging a look in motion.
  **The probe mosaic** (a trial, 2026-10-05, the characters session at Sean's request;
  `src/render/probe_mosaic.gd(shader)`, `ProbeMosaic` on the game camera; `Settings.probe_mosaic`,
  **V** toggles, not saved, off by default; `--probe-mosaic[=texels] [--probe-bands=N]` on any
  run's command line, `--probe-param=name:value,...` in `screenshots.gd` and `probe_walk.gd`):
  texel splatting's idea (Ebert 2026, from the paper's description) as one pass over the finished
  frame. Each pixel's point in the world falls in a texel of a cube of `probe_texels` (384, spaced
  by equal angle) a face round an origin snapped to a `probe_cell` (0.5 m) grid, and the whole
  block takes the frame's colour at its centre, so blocks stay put as you turn and, within a cell,
  as you walk, and outlines step at the block size; crossing a cell re-cuts them with a
  block-by-block cross-fade; within `near_screen` (0.7 m, the gun) blocks are cut on the screen,
  past `far` (200 m, sky and backdrop) the frame is left. Under it the game viewport is
  multisampled (`ProbeMosaic.MSAA`, 4x, put back when it goes; `--probe-msaa=N` for a trial) and
  the textures' texel edges are soft (`Settings.PROBE_SOFT`, 1 px of blend; `--probe-soft=`): it
  re-reads the frame at each block's middle, so a texel edge or an outline's stair-step jumping a
  pixel there flips the whole block. Light bands (`probe_bands`), a mean of 3x3 samples
  (`samples`), a dark-weighted mean (`dark_weight`), a blurred read (`prefilter`) and a
  cross-fade that blends the old cube's colours into the new (`fade_blend`) are there, off. It
  brings the quantise-once textures and gives way to the surface blocks
  (`Settings.probe_active()`). **Motion measures:** `tools/probe_walk.gd` renders six camera paths
  through the saloon shot's set at a fixed step (or, `--depth-pass`, every pixel's distance and
  each frame's camera), and `tools/probe_walk.py stability DEPTH RUN...` moves each pixel back to
  where its point of the world was a frame before and counts those whose colour isn't there (the
  camera's own movement taken out; no mosaic scores 0.1-0.2 %); `measure` gives the plain changed
  and flipped-back shares, `video` a side-by-side (`--crop=` for a phone).
  **Surfaces to the man** (roadmap 1.4, 2026-10-15): the world's near surfaces in the portrait
  man's squares (his face and coat, 36-48 a metre). The game's woods are drawn in squares of 4 of
  C's 128 texels, 32 a metre (`grain_woods.py` `squared`, `woods_grain.json` `squares`: a square's
  dark-weighted mean, specks under a square left out, snapped to the board's tones; ends in squares
  of 2), and `texel_grid` `square_texels` / `end_square_texels` (`PixelArt.WOODS_SQUARE`;
  not the table's drawn top, finer in the painting) reads each whole (`tile_block_sample`: the mip of
  its size) and lights it as one. `tools/surface_squares.py` measures square size and finish crop by
  crop (`surface_squares.json`) and makes target | before | now sheets.
  **The main street** (`docs/briefs/road.md`, Sean's road target, 2026-10-16): smooth painted earth
  to the boardwalks, no squares. `tools/textures/draw_street.py` draws its map from `config/town.json`
  (`assets/textures/street/street_map.png` + `.json`: R churned vs packed, G the wagon ruts' height
  the street's length at a wagon's gauge, depth and wear varying, A where stones lie; imported as
  data, no alpha-border fix) and the old prints' list and decal pictures. `ground.gdshader`'s street
  path (`use_street`, `PixelArt._street`): two painted earths (`road_compact`, `road_loose`, the
  texture factory's, each with `_height`) blended by the map, the earths' relief and the ruts lit
  pixel by pixel, rut troughs dark and lips lit, a short shadow trace toward the sun; the squared
  ground past the map (the drawn road at 32 a metre, squares square on screen, `tile_square_screen`).
  `RoadStones` (`src/art/road_stones.gd`): faceted rocks along the ruts' lips, one MultiMesh;
  `RoadPrints`: old horseshoe and boot prints as Decals, `press()` for gameplay's fresh ones.
  Fixed views `road_low_golden` / `road_low_noon` look down the ruts as the target does.
  Still lit smoothly (StandardMaterial3D): guns, lamps, `PropLibrary` props, effects.
  **Light with range** (`docs/ART_REVIEW.md` §3.1, §8.1): the night room is dark
  (`ambient_energy_night` 0.7, the saloon's `night_ambient` 0.035, `exposure_night` 0.72) and lit by
  its lamps; only true emitters bloom: the chimney glass is drawn well over display white round
  the flame (`chimney_glass.gdshader` `bloom`), the moon at 2.5, and the environment's glow
  (scene file, lighting lines) is screen-blended at threshold 1.7 with `glow_bloom` 0 (any bloom
  share veils the whole frame), so nothing lit by a lamp blooms. The review's light numbers
  (median L*, deep-shadow and highlight shares, chroma–L* correlation) are the check, not the
  judge's score, until judge v2.

**The light pass's looks** (issues #318, #321, `docs/screenshots/light_pass/`): `LightLooks`
(`light_looks.gd`, a node `main.gd` adds). **The game's light** (Sean, #321) is B by day and C at
night: `config/looks/light_game.json` names the two and the sun heights between which every dial
they set is blended (`night_share`; the sky's dials stay day's; the grade steps in four lookups,
cached). **8** cycles the game's / today's old / A / B / C (`--light-look=game|today|a|b|c` for a
run). Moving the clock re-blends: a bridge `set` before a `time` is overwritten (set after it).
The blend's cost (#491: it was a ~160 ms stall at Sean's every ~2.4 s at dusk): LookPreset finds
the clock, the lamps and the buildings by their groups (`day_cycle`, `oil_lamps`, `structures`),
never a search of the tree; every grade step's lookup is built when the game's light is picked
(`LightLooks.warm_grades`); Prof `light_looks` times it (in "else"). `tools/dusk_frame.gd`
(`-- [--hour=17.6] [--speed=30] [--seconds=20] [--spec]`) times dusk frame by frame and fails
if the light's share of a frame passes 8 ms at Sean's.
Round 2's parts: the noon fill's colour (`DayCycleConfig.ambient_day_cool`, `ambient_day_colour`:
cool shade); `MoonWindows` (`src/art/moon_windows.gd`: a soft cool spot inside the saloon's door
and windows, strength by the moon's, `moon_window_*`); grime and sun on upright texel-grid faces by
world height (shader globals `grime_amount|height|tint`, `bleach_amount|from|to`); `StreetWear`
(`src/art/street_wear.gd`, `config/street_wear.json`: damp ground round troughs and rails via the
ground's `damp_spots`/`damp_dark`, straw and droppings as two MultiMeshes); the saloon's lamps'
range edges were the floor's curved shapes (soft with `attenuation`, `lamps.saloon_hanging|wall`).
Round 3 (issue #412, the saloon at night): `light_game.json`'s `night_values` go over the night
look's (C's file unchanged for 8; `LightLooks.addresses()` counts them): the saloon's fill (its
ambient probe, `building.saloon.night_ambient`, in the lamps' gold, `SaloonDressing.ROOM_FILL_COLOUR`)
up, its lamps' falloff softer and reach longer, the night grade flatter, warmer and fuller. Lamp props' lights burn at their own chimney's flame and light that chimney
(`SaloonDressing._light_at_flame`, `_prop_chimney`: a sconce's light was ~0.3 m over its flame,
the critic's blown wall smears); `chimney_glass.gdshader` clear glass, near-white only over the
flame. Round 4 (the street at golden hour): `light_game.json`'s `day_values` go over the day
look's (B's file unchanged) and stay day's at every night share (they act only with the sun low):
the shade's fill a warm colour (`day.ambient_sky_low_sun` down, `ambient_low_sun` up: at golden
hour the coded sky's radiance, which the fill took half from, is dim, and the ambient's energy
doesn't scale it), `exposure_low_sun` up, the road's `ground.sky_fill_low_sun` up, and the painted
sky's `paint_span` shorter (its panels' blue tops come down between the clouds), `paint_gain` and
`paint_saturation` down. Round 5 (the saloon's back and table, no dials): the back bar's mirrors
painted (src/art/saloon_dressing.gd), the probe re-taken (`RoomReflections`), the shot's table top
drawn smooth (`tools/textures/draw_table.py --style=painted`, the default; `blocks` the old) and
polished (`ShotMatch.TABLE_*`), the lamps' brass and the table's token gold. `screenshots.gd --variants=A.json,B.json` saves a view again under each LookPreset file
(over the game's light) in the same run, for trials.
The looks' files apply `config/looks/light_{a,b,c}.json`, LookPreset files of dials: DayCycle's high-sun dials,
the sky's `cloud_band`, the ground's `ground_tint`/`ground_saturation`/`churn_dark`/`patches`
(street colour), SSAO, `grade.*` (`LightGrade`: a 16-cube lookup on the environment's colour
correction: split tone, oranges pulled back (`orange_pull_hi` the highlights' own pull, `orange_keep` flame's own orange left alone (#2166), `orange_chroma` where a dark
red-brown is reached, #1801), saturation, an S of contrast; strength 0 = off and the
environment's adjustments off as before; the period grades `config/looks/grade_*.json`: `daylight` the game's, true daylight by day and `remington_soft`, A dialled back, by night, #2301), `finish.*` (`LightFinish`: a quad the player's camera
carries, vignette, grain, heat shimmer by day on far level ground seen just under the horizon, never a
building (#1266: `shimmer_flat`, `shimmer_band`, `shimmer_rise`); none carried at 0; the grain's noise is an
integer hash, `grain_noise`, with its tested copy `LightFinish.grain_noise` (#2163: the float hash before it was
stripes 9.7 pixels apart from 15 seconds after the game started and one flat value from a minute), and
`finish.mid_dip` is that flat value's darkening of the mid tones kept as a dial, which every look carries with
its `finish.grain` at 0: the picture as it was played and judged, till Sean picks a grain, #2250), the saloon's lamps
by kind (`lamps.saloon_hanging|saloon_wall`) and night fill. Today's = every address they set put
back to what LookPreset read first. Not saved; the goldens are today's until Sean picks.

**The real look** (docs/briefs/red-dead.md R0, Sean 2026-11-04: realistic, in Red Dead's
direction; `RealLook`, `src/render/real_look.gd(shaderinc)`; `Settings.real_look`, off by default
and saved; the look panel N's first group, `--real` / `--painted` for a run,
`--look=res://config/looks/real.json`, `screenshots.gd --variants=res://config/looks/real.json`
renders both looks in one run; `tests/test_real_look.gd`). No reload: on, it recompiles the world's
shaders (`RealLook.SHADERS`: texel grid, holes, ground, skin, insides) with `REAL_LOOK` defined after
`shader_type` (`Shader.code`), so their `GRID_FILTER` samplers are linear, mipmapped and anisotropic,
no drawn squares, no light per texel, members' seams a soft groove `real_groove` m wide with a
rounded arris, relief from the albedo's lightness (`real_bump`, Mikkelsen 2010: `real_relief` m)
until R2's scanned maps, people lit by the engine's own light (no painted light or glow); the tile
globals off (`Settings.tile_globals`), no screen mosaic, shading or finish; the game viewport
anti-aliased by FSR2 at native scale (sharper than Godot's TAA + MSAA, which read soft), 16x
anisotropic (`RealLook.VIEW_REAL`, look addresses `view.*`; `view.scaling_3d_scale` under 1 upscales); the environment's dials
from `config/looks/real_dials.json` (AgX, SSIL, the fog taking GI; SDFGI off since #643, its cascades
scrolling as you walk a long frame every ~0.8 m, N's switch turns it on), every one put back off;
exposure a `CameraAttributesPractical` multiplier (`real.exposure`: DayCycle sets the tonemap's
own); inside a building by day (under a roof and in an `interior_ambient` probe's box, so not under a
porch roof) the exposure eases to `real.exposure_indoor` (2.8, #1639) over `real.indoor_ease` s, scaled by
daylight, snapping across a cut (#1053: the eye adapting; the street keeps `real.exposure`); a lamp's drawn
light is divided by what the eye opened (`RealLook.lamp_eye` sets `OilLamp.eye`: the night's exposure over this
moment's, #2163: saloon B's lamps lit at five under x2.8 washed the bar room out; RoomLight's `_zone_day` takes
the lamps' share of the fill by it; `energy`, what SightLight reads, is untouched);
SDFGI's energy eased to `real.sdfgi_indoor` under a roof (a ray up four times a second),
`real.sdfgi_outdoor` in the open; StandardMaterial3Ds' and decals' nearest filtering made linear,
what's added later too. Emitters that undo ACES (`aces.gdshaderinc`: fire, glass, backdrop) still
assume ACES under AgX.
**Its anti-aliasing** (#721, Sean's test): FSR2 at native scale by default (`VIEW_REAL`); **key 0**
(`debug_aa`) switches FSR2 <-> Godot's TAA live, `--aa=fsr2|taa` for a run (`RealLook.aa`, `set_aa`,
not saved). Under lavapipe FSR2 anti-aliases almost nothing (a 1 m old board's pixel noise 11.8, TAA
3.1): the material lab renders through TAA (`--aa=taa`). The game's default waits on Sean's PC.

**The real look's light** (docs/briefs/red-dead.md R1, light with shape; `config/looks/real_light.json`):
while `Settings.real_look` is on, LightLooks lays the file's `night_values` over the game's night
and its `day_values` over the game's day (light_game.json's stay the painted look's; switching the
look re-picks the light at once, `LightLooks._on_settings`), and RoomLight is on whatever
`Settings.room_light` says (on by default; its bounce carries the lamps' pools). The saloon at night: light pass
round 3's warm wash taken back (the room's fill, the wall lamps' reach and falloff, the grade's
blacks and its cool shadow tint), RoomLight's bounce up and its moonlight down, the room's fill
neutral, the lamps' haze in a thin room haze.
RealLook's own part of it: the four lamps hung over the saloon (OilLamp meta `lamp_group` "hung";
the `saloon_hanging` dials reach only the porch lantern) shaded, their tin shade casting a shadow
and the lamp casting shadows with the camera within 14 m, their light x `real.hung_energy` (after
OilLamp's flicker, read back) and reach x `real.hung_reach`: a pool on the floor with the chairs'
shadows in it, the ceiling over each dark; every building's interior probe (`interior_ambient`,
taken once at noon) taken again when the room's light changes. By day nothing yet (`day_values`
empty: R1's haze and shade read as washed noon to the cheap judge, round 2).
Trials: `screenshots.gd --variants=` files that set `settings.real_look` first, then the dials.

**The real sky** (#918; `RealSky`, RealLook's child; dials `config/looks/real_sky.json`; `tests/test_real_sky.gd`).
Under the real look it swaps our own sky in for the painted one on the world's Sky (`-- --painted-sky`:
the before) and lights the world from it each frame after DayCycle (process priority 101): `SkyModel`
(`src/render/sky_model.gd`: Hillaire 2020 / Bruneton 2017 air, dust and ozone, a 128x32 transmittance
table, CPU single scattering for the fog and clouds, the moon's phase, Allen's phase law, the stars'
frame) gives the sun's colour and energy (what the air leaves of it), the moon's (phase by date: day 1
full, so every shot keeps its moon; it rides `(phase - 0.5) * 24.8` h behind DayCycle's full-moon
path), the fog's colour (the horizon's radiance; density x `light.fog`, x `fog_far` with far land), the
ambient (the sky's own radiance, contribution 1). `src/render/real_sky.gdshader` draws it: the
scattering at quarter size (Rayleigh, Mie, ozone, multiple scattering as a share), sun disk and glare,
the moon lit from its phase, airglow, stars on a cube grid (PCG hash) and the Milky Way turning round
the pole (opposite the noon sun, `sun_tilt_degrees` up). Its uniforms are named apart from the painted
sky's (DayCycle keeps sending `sun_dir`/`moon_dir`/`star_strength` to whatever sky is in place); it
reads no `POSITION` (a sky that does is re-lit whenever the camera moves: `eye_height` in 25 m steps).
`sky.<uniform>` addresses reach it while it's on; `sky.coverage` is the clouds' coverage.
**The twilight** (#2163): the sky is lit by its own sun, `RealSky.twilight_sun`: the true sun while it is up,
and under the horizon one that sinks `sky.twilight_stretch` as fast (till the true sun is 12 degrees down; the
true one again from 18: the night is untouched), so the afterglow, the sky's light on the
street and the clouds' last colour come down over the real twilight's length (the true air's fall reaches the
game's night level a quarter of an hour after sunset). `RealSky.twilight_eye` is the eye opening for the
failing daylight: the sun's light, the sky's (the shader's `sun_light`) and what the clouds and haze take of
them times `sky.twilight_eye` at the horizon and `sky.twilight_eye_dusk` from 4 degrees under it, 1 with the
sun over `sky.twilight_eye_from`; never the lamps, the moon or the stars. **The blue hour**
(`sky.twilight_blue`, the shader's `scatter` and its CPU copy `RealSky.twilight_tint` for the fog, the clouds
and the far land): with the sky's sun under the horizon the sun's scattered light away from the afterglow goes
toward `TWILIGHT_COLOUR` at its own brightness, the dial's share 13 minutes after sunset and all of it by half
an hour (single scattering has no blue hour: the dusk sky drew rose, then maroon through grade A); low and away
from the sun it starts with the sun 8 degrees up, the dial's share by the time the sun is on the horizon (the
model leaves a gold band there, which read as a second sunrise). **The ground under it**
(`RealSky.twilight_fill`, `sky.twilight_fill`): the ambient times the dial with the sun between the horizon and
3 degrees under it, in from `sky.twilight_fill_from` (6 degrees up: a fifth at 4, with the eye opening from
`twilight_eye_from` 11.5 degrees, so the road holds its level through the last sun and as it goes behind the
hills; from 8 degrees and half at 4 the last sun's long shadows drowned in the fill) and down with the sky to nothing at 12 under (by day the look keeps the
shade deep beside the sun; with no sun the sky-lit road drew at the black floor under a lit sky). It multiplies
the night's set colour too, which stands for the dusk sky's cool light (the sky's own share of the ambient is a
fifth by then: on that share alone the dial did little); the night's own fill is DayCycle's, untouched.
**The stars** come out from `sky.stars_first` to `sky.stars_all` (the sun 6 to 13 degrees under:
`RealSky.star_fade`), the brightest first (`RealSky.stars_out`, `sky.stars_few`; the shader's `star_out`: a
star is out once its rank is in the share that is). **The day's shade** (#2301; `RealSky.day_fill`): with the sun up,
`light.bounce_day` (a share of the sun's light, `bounce_tint`) is what the sunlit street throws into a porch, carried in
the ambient's flat part (the engine never scales the sky's part by the ambient's energy: `ambient_energy` and
`ambient_low_sun` do nothing while the sky gives all of it). **The low sun's dust** (`RealSky.low_sun_dust`; the bible's
rules 6 and 9): with the sun from the horizon to 6 degrees up (none from 16: a day's air is clear) the scene's fog is
`light.dust_low_sun` a metre thicker, a `light.dust_dawn` share of it before the day has raised it, and
`light.dust_sun_scatter` of it glows toward the sun in the sun's colour (the fog's own sun scatter); the fog
takes the sky's colour behind it (`aerial_perspective`), so it is the sun's gold into the sun and pale away. The day's haze is `light.far_haze` (the air's thickness) and `light.far_even` (how evenly it takes the horizon's colour; #2301: at 1.6 and 0 the hills' feet read as a sea). **The far land's haze is by bearing** (`FarLand.set_haze`'s `toward` and `bearing`, the
shader's `haze_sun`, `sun_bearing`): toward the sun the land is seen through the sun's glow low on that side,
taken evenly by every colour (the dust's forward glow: the sun's colour), the rest through the horizon's
radiance away from the sun, and with the sun low (`RealSky.haze_even`, the shader's `haze_even`) the air takes
that colour evenly on every bearing, not the short waves first (the mean round the compass and the day's blue
weights made the hills away from a low sun turquoise). The sun's own light, its disk and the moon keep the true
sun. DayCycle's `daylight` (exposure, RoomLight's
windows, SightLight) still ends with the sun 3 degrees down. The rig's street shots:
`tools/lighting_bakeoff/plans/street.json` (`"world": true` shots, `--shots=`), trial dials `sky.<section>.<dial>`.
**The clouds** (`src/render/cloud_layer.gdshader`): a dome kept on the camera, drawn at the back of the
depth range (behind everything, over the sky), a flat sheet `height` m up, two scales of a tiling noise
and a broad one bunching them, Beer and powder along the light (Schneider 2015), lit by the sun at a
third of their height, then the moon; `coverage` (RealSky.set_coverage(to, seconds), for weather)
dims the sun (`overcast_sun`), fades its shadows and greys the sky. **The far land** (`FarLand`, the valley
only; `-- --no-far-land`): the bake every 32 m (its quads re-sorted back to front from the camera every
150 m, ~8 ms) and the ranges round the valley to 45 km (a ring mesh, outer rings first), in the
transparent pass at depth 0 so only the sky's pixels take it, unshaded: lit and hazed in its shader
from RealSky's light (`FarLand.set_light`, `set_haze`). Traps: Godot keeps a 24-bit depth where the card
has it (one step behind the far plane: no far-plane depth tricks); the scene's fog reads a fragment's
depth (the far land is fog_disabled and hazes itself); a 45 km far plane drew the whole valley from the
trestle (22.7 M primitives); LightFinish's quad (sorting -1000) lays the pre-transparent screen over the
frame, so the clouds and far land sort after it (`RealSky.SORT_*`), and anything transparent sorted
before it is wiped.

**Indoor light that knows the building** (issue #608 part 1, `RoomLight`, `src/render/room_light.gd`;
dials `config/room_light.tres` `RoomLightTuning`, look addresses `room.<dial>`; lab
`experiments/light_lab/`). **On for good under the real look** (B4, #1638: `Settings.room_light` true;
`-- --room-light=off` or `settings.room_light` false is the before; the painted look never has it); main adds the node. On: each lit `OilLamp` in a `FalseFrontBuilding` casts three rays (down, up, the
nearest wall) and a shadowless spot under 90 degrees faces into the room from each surface (the
patch's share of the lamp x its wood's sRGB lightness x `bounce_gain`, tinted by the wood's texture
averaged once), merged and capped per room, following the flicker; lamps looked at every 0.2 s
(moved, out, smashed: re-cast). The interior probe at night dark amber at `ambient_scale` x the
share of its lamps lit (DayCycle multiplies the probe's `room_light_scale` meta). Openings: the door
and front windows and holes found from `Events.member_broken` (`RoomLight.wall_patch`, then a ray
grid through that patch, again after `hole_settle`) each a spot of moon or sky (MoonWindows stands
down while it's on). `Events.shot_fired`/`exploded` inside thicken `RoomHaze` (`haze_*`; only a building with `room_haze` has one: the old
saloon's, no spec building). Off takes
it all away and puts the probe and haze back.
A building that has `light_openings()` (a spec building with `light`, #824) gives every outer
door and window instead (each with its wall's frame); its meta `room_fill` is its fill colour and
`room_window_gain` scales its daylight in them (its opening spots then have no specular). Under the
real look RoomLight follows `Settings.room_light` (on by default).
**By day, told by the structure** (#2176). A window's light has a size (`day_window_size` x the opening's smaller side:
soft shadows; `RealLook.soft_shadows` turns the positional filter on, `-- --soft-shadows=0` the before) and comes back
off the room: where each window's light lands (the floor along its aim, the far wall) a shadowless `DayBounce` spot
faces back into the room (`_day_bounce`; near ones merged, the strongest `day_bounces_max` kept, `_day_merge`; its
energy the windows' own x `day_bounce_gain` x the surface's lightness, no more than `day_bounce_most` of a window's,
tinted by `day_bounce_tint`; group `room_light_day`; none at night). The sky's light through an opening falls
with the sun (`sky_level`: all of it over ~37 degrees, `day_window_low_sun` of it on the horizon, #2163: a low
sun's streaks and long shadows carry the room, "the rest in warm dark"; the zone's day fill by it, `_zone_day`). A
building's windows cast their shadows only while the eye is in it or within `day_shadow_near` of its walls, and
of those the nearest always, the next while they all fit in `day_shadows_most` windows (`_shadow_set` four times a
second, `shadow_set`; #2163: the viewport's shadow atlas holds 64 lights, `scenes/main.tscn`, and every daylight
building's every window asked, so the room you stood in went without). Every door and window is looked at by rays for
its open share (`open_share`: `open_cells` squared rays from 0.3 m outside to past the studs, glass let through;
`let_in` scales its area by it, none under `open_least`): boards over a window, a shutter or a shut door give no
light, and a board pulled off gives it back. Each is looked at again in turn (a round every `open_recheck` seconds: what no event tells),
a moment after a member of its building breaks, and 20 times a second while a door by it swings (`Doors.moving()`); its light eases over
`open_ease`. A sun patch is cast from outside through the wall (`ray_past_glass`), so boards stop it too.
A daylight window's cone is a cosine about its axis (`day_window_spread` 78, its edge 1: Lambert's law, so no cone's edge
on the next wall), the same light whatever its cone (`DAY_LOBE` over `lobe()`). **A window can't light its own wall**
(#2163): its spot stands a hand in front of the wall, so its cone points no more than `day_window_back` (4) degrees
back past straight down (`day_spread`), where it used to fall on the lower sash and the boards from centimetres
off in the cone's shape. **Its cone and its aim are two things** (`day_axis`): the cone itself leans no more than
`day_window_axis_max` (16, which with 78 and 4 needs no narrowing), and the aim (`o.tilt`, at the floor
`day_window_aim` of the way across) is only where its floor bounce lands; a steeply aimed window still gives
what it gave squeezed (`day_steep`, `day_window_steep_keep`), since every building's level was set with that. A part-shut opening's spot
stands where it is open (`open_part`, the box of the cells `open_share`'s rays got through: a shut door's light
is its transom's, not a lamp at the middle of its leaf). Its far wall (its reach, its bounce's
place) is the farthest of six level rays across it (`_far_wall`): what stands in the window isn't the room's wall. A zone's least fill by day is the day
its doors and windows let in (`_zone_fills`: all shut, the night's least). A spec with a cellar fill has its two probes
meet in the middle of the ground floor's boards, each whole `SpecBuilding.FILL_EDGE` from its face and running that far
into the other (#2163: a board resting low, and the boards' sides between two faces, took the sky's); the cellar's
probe covers the whole underfloor (the joists where no cellar is; its zone is the cellar alone, the probe's `fill_box`),
and the house's box stands a blend outside the wall lines, whole from the lines in (an outward plank door's planks,
shut, are 2 mm inside the line).
By night (#1801) `opening_night_tilt` turns a daylight room's openings down under their heads (a cool pool by
each window, not the day's level wash; 0 keeps the day's aim) and `opening_night_sky` lets the moonless sky's glow
in (a share of a high full moon's); both 0 but in `grade_remington_soft.json` and `grade_daylight.json`, whose night is the same.
**Rooms** (#1574, `docs/briefs/bounce-light.md` B1): a spec whose `light.bounce` names it (the
undertaker's; `levels` its cellar only) has a `Pool` of bounces a spec room (box from its rect and level, below the floor too),
a lamp in the room it hangs in; `rays` a lamp (eight round, up, down), each hit at `drawn_albedo` (the
member's library material: a scan's `mean_linear` by its tint and paint, the rubble's `wall_mean`),
`tint` its colour bleed, `cap` spots a room; a spot's reach stops at its room's partitions
(`clipped_reach`; a floor's bounce `nudged` off them, under `REACH_LEAST` dropped). Other buildings as before.
**Fills from the room's own light** (#1611, B2): a spec whose `light.bounce.fill` is set (the undertaker's, the
doctor's, the store's, saloon B's; `rooms` false keeps the old bounces), and since B4 every spec with `light` that names no
`bounce` (`RoomLight.SPEC_BOUNCE`: fill, no rooms; `"bounce": false` keeps its constants: the jail, church, hotel, line shack,
Harlan's cabin and barn), has a `Zone` a probe (InteriorAmbient, a
cellar's CellarAmbient). Each lamp's rays give its `flux` (4 pi x the mean of the engine's falloff x d^2; a ray
that leaves the room puts nothing) and `rho` (the mean albedo hit); a zone's fill is `fill_level`: flux x rho /
(1 - rho) / its box's surface x its enclosure (1 - its openings' share of its walls), x `fill_gain`; by day its
windows' sky spots too (x `fill_window_gain`). Never under `fill_floor` / `fill_day_floor` x the building's own
constants (`night_ambient`, `day_ambient`, `cellar_fill`). Written as the probe's metas `room_fill_night` /
`room_fill_day` (DayCycle prefers them) and to the probe while the clock is held. `bounce_fill` 0 is the before.
**A room's own fill** (#2163; a spec's `light.fills`: `[{id, rooms: [ids], gain, window_gain, floor, day_floor,
day_fill, night_fill}]`; the doctor's front office, surgery and sick room): `_room_zones` makes a probe
`RoomAmbient_<id>` inside the house's, over the rooms' rects (`room_fill_box`: to a partition's middle, the house's
own face at an outside wall, from the house's floor, or just under an upper room's own boards' top, to just under
the top of the boards over it), its `Zone` worked out from the windows and lamps in its box with its own dials.
The same light still counts in the house's zone, so the house's fill is as it was wherever no room has its own.
**Where two probes overlap Godot gives the smaller one's fill** and the larger's only over the smaller's blend
distance from its faces (measured in 4.7.2 with two coloured probes: no mean of the two, whichever was made
first), so a room's probe needs no hole in the house's. Each is one of the reflection atlas's 64 probes: name the
rooms that need one. `room_fills` off is the house's one fill (the lab's before).
**The cone's edge** (#2163; the church's critic: a side window's light started on the end wall with a curved
edge, 1.5 m from the corner). It was the day cone's rim: the cone leaned with its aim, and past 16 degrees it was
squeezed to 90 + `day_window_back` - tilt (63 at the church's 31) so that nothing pointed back at the window's
own wall; the engine's profile, 1 - rim^e, meets nothing with a slope for every e (0.7 and 0.5 were refused by
eye in the church). Now the cone is never squeezed: it leans 16 degrees at most and keeps its 78, so its rim
lies within 12 degrees of the window's own wall, where the cosine has all but gone out, and the sky's downward
lean is carried by the floor bounce alone, which still lands where the window is aimed. The window's light is
what it was (`day_steep`: 0.69 of a level one's at the church's 31), so the rooms keep their levels: less of it
on the floor at the window's foot, more on the walls. Tried on the rig (`tools/lighting_bakeoff/variants/
cone_before.json` is the before): a wider cone hides the rim better (85 and 9: the church's end wall clean) but a
shadowed spot's shadow map is a perspective of twice its cone, and it breaks into blocks on the store's ceiling
at 85, faintly at 80, on the pews at 89; unshadowed windows light through partitions. The spot can't stand in or
behind the wall instead: with shadows on, the sash bars throw a fan of hard shadows from a point, and the
reveals a few centimetres off burn out (the falloff is the inverse square).
**Through the twilight** (#2163): a window's light and its share of the fill are the greater of the day's
(`daylight` x `sky_level`) and `dusk_level` (`day_window_dusk` till the sun is a degree under, down with the sky
to nothing at 12 under), cooling to `dusk_window_colour` as the sun goes under (`dusk_cool`); the fill's night
level takes the windows' share of it (`_zone_night`), since DayCycle's blend to the day's fill is gone with
`daylight`. They had gone out 13 minutes after sunset under a sky that lights the street for fifty.
**Breaks and fire** (#1629, B3): a member broken or burnt away re-casts the lamps whose rays touched it (`Lamp.touches`;
a ray that then leaves the building, `_holds`, puts nothing in it), and its hole lowers the enclosure once probed (~0.7 s).
Char: every refresh `_char_step` re-weighs each lamp's hits at `charred_albedo` (the mean of char.gdshaderinc's squares at
the member's `Structure.fire_look`), its bounce's gain and `rho` too, and merges its pool again if one moved. Fire:
`FireSystem.lights()` in a zone's box add `box_flux` (its six axis rays to the box's sides, no casting) x their steady
`energy` meta to its light (`Zone.fire_flux`). Film and frame times: `experiments/building_lab/saloon_b/break_film.gd`.

**What it doesn't work out** (#2169): a building whose ball (`_sees`: its box and the farthest any of its lights reach,
`Room.reach`) is wholly outside the camera's frustum takes its turn every `UNSEEN_S` (0.5 s), not every third frame, and at
once as it comes into view. RoomLight takes its lamps' turns with their room's (`OilLamp.driven`, `turn`); a lamp's own
`_process` runs only with RoomLight off. A room's fill is worked out when its `fill_due` says something changed (a lamp, a
hole, char, the sky's light; every refresh while a fire's lit) and one room a refresh whatever: a new thing that feeds a fill
sets `fill_due`, and a new light that reaches further raises `Room.reach`. SunShafts goes through only the near buildings
(`_look`: again once the camera has moved far enough for one to come or go, and every 0.5 s) and sends its shaders what
changed, the dials every 0.25 s (`redo()`: at once). RealSky keeps what the air leaves of a light (`_air`) and the stars'
frame till they've moved 0.01 and 0.075 degrees.

**Sun shafts and dust** (#1576, `SunShafts`, `src/render/sun_shafts.gd`; dials `config/sun_shafts.tres`
`SunShaftTuning`; `Settings.sun_dust` full / low / off, `-- --sun-dust=`, the look panel's `settings.sun_dust`; main adds
the node after RoomLight and it runs while RoomLight does). By night the moon casts them (#1831, `shaft_light`:
the sun while it's up, else the moon, its energy x `moon_gain` 4, no warm floor tint; no board gaps' shafts by the moon, `moon_gaps`, #1838: 3-4 cm slits landed as blobs on saloon B's ceiling). Each FalseFrontBuilding within `near` of the camera: its
apertures are `RoomLight.openings_of` (doors, windows, holes) plus the board gaps between its vertical siding's
columns (`board_gaps`, 4 mm-30 cm; board-and-batten has none). Each opening is cast in cells (`cell`; a gap in
`slit_cell` lengths) by three rays a cell (to the sun from outside, through the wall, into the room up to
`max_length`; glass let through), `rays_per_tick` a physics tick, again when the sun moves `recast_degrees`; lit
cells merge into oblique boxes along the sun while their runs agree (`cell_rects`, `runs_agree`, #1669: no box runs on
through a floor some of its cells stop on; `shaft_mesh`: one ArrayMesh, each box's inverse map in CUSTOM0-2).
`sun_shaft.gdshader` marches each pixel's run inside its box (slab test, cut by the depth: the part through the
floor draws nothing), Henyey-Greenstein forward, soft edges, slow clumps with clear air between, additive, the sun's
colour by the sunlit floor's tint (`floor_tint`: RoomLight's sun patches; `shaft_warm`). Motes: one GPUParticles3D a
building emitting only from points inside the boxes, lit by the shadowed sun alone (`dust_mote.gdshader`, no
ambient, no fill lights); each knows its box (its index in the emission colour, the maps in `box_maps`) and fades
out of it; a few big ones, varied glints, blurred near the eye. Dust a building (`dust_of`): its spec's `use.years` / `dust_full_years` and
`use.clean`, read from the building's wear context (`WearContext.dust`). Footsteps, walkers, crashes, shots and blasts inside stir it
(`stir_*`, easing by `stir_half_life`). `-- --sun-dust-parts=shafts|motes|debug|debug2|debug3` for trials (debug3:
red where the depth hides the box). Labs take `--hour=H`.
**Bullet holes** (#2176): a ball through a member of a near building (`Events.bullet_hit`, `penetrated`) marks the
house; `hole_wait` after, by day only, each through-hole's channel (the newest `hole_tests_max`) is tried by 3 x 3
rays down the sun's line (`hole_line`: clear sky behind it, a run of `hole_run_min` inside), and failing that film's
way (#2163, `hole_wall_reach` 0.35 m; 0 the true test alone: the sun's line runs through a hole only when the shot
came within about 25 degrees of it, 5 through a lined wall, so level shots made no shafts): from the hole's mouth on
the room's side (`hole_mouth`) the line runs on into the room and only the wall itself stands in it; each the sun gets through
(to `holes_max`) is a box in one `HoleShafts` mesh (the shaft shader's `pencil`: the sun's image through a pinhole,
the hole's own radius at the wall, `hole_radius_min`-`max`, wider by `SUN_HALF` a metre and dimmer as it spreads;
`hole_gain` x the room's dust, never under `hole_dust_min`, brighter while shots stir it, and a ball through a board
of the house stirs it too: `stir_hit`, #2163), a second box the dust's own glow round the beam (`hole_halo`,
`hole_halo_size`: a soft skirt of its light, a box of strength 1 + the radius, wide; in the beam's own box the march
missed the beam and drew beads), a third the dust lit
round its mouth (`hole_aureole`, a box of negative strength), and a `HoleSpot` decal where it lands, in that
surface's colour (`hole_spots_max`), and the landings give a little of the sun back to the room (#2163,
`hole_bounce_*`: merged by `hole_clusters` into at most `hole_bounce_max` shadowless `HoleBounce` spots facing off
what they land on, as RoomLight's day bounces; a wall shot to a sieve lights its room); recast as the sun moves, none at night or by the moon.
**A pencil's air** (#2163): the beam and its glow in finer clumps than a window's (`hole_fine`, `hole_fine_scale` 22 cm and a third of it,
drifting by `hole_fine_drift`: bright and faint by turns along its length), and its motes (`HoleMotes`, one MultiMesh a
building, `hole_motes_per_m` a metre, `hole_motes_max`; `hole_mote.gdshader`, `SunShafts.hole_mote_data`): nothing
simulated, an instance is its hole (the mouth, the run, the radius, the hole's seed, the mote's number) and the shader
places it crossing a tube `hole_mote_tube` beam-widths wide, lit by the pencil's own image there (the shadow map
would leave them dark, film's way), so it is faint in the glow and flares in the beam; one is never drawn over
`hole_mote_most_px` pixels and fades out by `hole_mote_far` m (the first critic: discs near, beads along a far beam). Clumps and motes go by one
clock a house (`hole_clock`, 1 + `hole_air_stir` times as fast fully stirred), sent each frame only while its holes show. A holed member casts from
its own carved mesh (it leaves the joined shadow, #2118), so the sun's own spot is the hole's too. With the sun low the dust's gain falls (`low_sun`, `low_sun_gain` 0.5 on the
horizon, #2163: the beams lie flat across a whole room and the eye looks through them all); the sun's patches keep theirs.

**Clear air round a lamp's flame** (#2176, `LampAir`, `src/render/lamp_air.gd`, `lamp_air.gdshader`; RealLook adds
it): one world FogVolume whose shader takes the haze away within `RoomLightTuning.lamp_air_radius` (0.12 m) of the
nearest 32 lit lamps whose light shows in the air (looked for every 0.25 s). The fog lights a froxel at one point,
moved every frame, and a point beside a lamp that falls off as the inverse square flashed the froxel white for a
third of a second (the square by saloon B's chandelier in the bake-off's pan).

**Material layers' wear context** (#1631 M1, `docs/briefs/material-layers.md`; `WearContext`, `src/render/wear_context.gd`;
`tests/test_wear_context.gd`): one a spec building, made in `SpecBuilding._library_finishes` (its `wear_context`) and set on
its library material copies (`apply`): age (BuildingAge, else `use.years`) and `use` {years, clean, traffic, smoking, damp,
lean}, `dust`; the plan map (the traffic map grown to RGBA8, one texture shared: R feet, G by a wall, B damp inside outer
doors and under ground-floor windows); up to 8 sources (stoves from the dressing, OilLamps; smoky ones and stoves 1, lamps
within 0.6 m merged) and 16 openings (`light_openings`). **`wear_layers.gdshaderinc`**, scan_wood's one include for wear:
the use pass (`wl_use_pass`/`wl_use_draw`, wood_use.gdshaderinc folded in), the floor's traffic (`wl_traffic`,
`wl_traffic_draw`), paint's peel drive and street dust (`wl_paint_drive`, `wl_paint_dust`), moved unchanged; layers 4-7
came in M2 (#1556): **`wl_walls`**, on a building's inside walls and ceilings only (the `inside*`, `ceiling` and `joists` finishes'
own copies, keyed `/in`; `wear_inside`): grime and grease (the hands band by traffic and lean, beside each door's jambs; boots'
scuffs low), damp (a ragged tide line from the floor, by `use.damp`, higher in a cellar; under each window's sill; roof leaks,
`WearContext.leaks`, seeded in buildings past `leak_from_age`), soot (`wl_plume` over each source, a ceiling band by the
sources and `use.smoking`, tobacco up the walls), all by age and cut by `use.clean`. Dials `config/wear_layers.json`;
`-- --wear-walls=off` the before; bridge `wear_gain G D S` (live), `building_point ID X Y Z`. Breakup from `big_noise` (the
wear atlas came with M3). **M3 (#964): layers 3, 4 and 7 on a traffic floor's top** (`wl_floor`: the path's earlywood scoured to
bare tan below the latewood, a relief from the scan's hardness two taps across the grain; dirt in the path's margins and the joints;
dust by the walls (G) and wherever feet don't go), **7 on furniture tops** (`wl_furniture_dust`: wiped where the plan's feet are,
thick by its walls), all from the plan map alone (no map, no path: Sean, 2026-12-09); **layer 1's oak** (`wl_oak`: pores as lines
widened to a pixel by coverage, ray fleck on three boards in five; FN1 `pores`, `ray_fleck`). **The wear atlas**
(`assets/textures/wear/wear_atlas.png`, `tools/textures/wear_atlas.py`, `MaterialLibrary.wear_atlas()`): R grime, G speckle, B scuff,
A cracks, 1024 RGBA, from the library's CC0 scans (dirt, dry_ground_rocks, white_rough_plaster, mud_cracked); hashes on a lattice use
`wl_ihash` (integer). M4 the chips. **Debug view:** `wear_debug` N (0 off, 1 all, 2 feet, 3 by a wall, 4 damp, 5 soot, 6 openings, 7 dust,
8 bands, 9 use) as light over a dark grey: bridge `wear_debug N`, any run `-- --wear-debug=N`. **#1790's floors** (a setting, `config/wear_layers.json`
`floors`: m3 | r1 | r2, `MaterialLibrary.floors_look`, `--wear-floors=NAME`): `wl_floor` gives the floor's roughness whole (a
satin oil off the lane, the lane matte, its core scoured by `wear_floor_core`), `wl_floor_m3` the before; furniture's thin edge
faces a reveal; `wl_furniture_hands` (the plan's feet round a piece). **r3** (#1818, `wear_floor_r3`): each board its own tone, hue, sheen and share of the path's wear (soft along it, `wl_floor`'s `along`), the lane at `wear_floor_core` 0.5, `wl_oak`'s flakes gone on rails under 6 cm and at their mean under 1.5 px. Kit props get no wear context (one town-wide material).

**Footfall** (#1760; `Footfall`, `src/render/footfall.gd`; `tools/footfall.gd` + `footfall_run.gd`; dials
`config/footfall.json`; `tests/test_footfall.gd`): the plan map's R (feet) is the town lived, not a guess. `tools/footfall.sh
[--days=100] [--seed=1] [--only=saloon_b,undertaker] [--proposed=0]` (~2 min for 100 days; **re-run after rooms, furniture
or routines change**, then commit `assets/textures/footfall/`): the social lab's town (the game's schedules, `--proposed`
people in, Harlan away, no verbs) a quarter hour a step; each building in the valley with a spec built alone with its
dressing, each level's cells asked of the physics (a 0.2 m man, shin to chest); every visit walked by A* from a door (a
visitor's the front's or the corner's) round what's in the way, one of `route_variants` ways (a seeded lumpy cost) and
his own lane along it (#1789, `Footfall.own_line`: a held Gaussian offset, a wander, his ends spread, squeezed where the
room pinches), stood/leant/sat/worked a step's worth (`dwell_rate`; each stay shifted, a share reaching a step out: a dish,
not a dot), work rounds between the work points; stairs and the cellar's stair join levels. Baked a floor
(`bake_floor`: a boot's blur, plants a day x the spec's `use.years`, `1-exp(-(x/plants_full)^ease_power)`) to
`assets/textures/footfall/<spec>_<level>.png`; `WearContext._plan` reads the ground floor's (`Footfall.feet_of`; `footfall`
true), else the guessed ways. Debug view: `docs/screenshots/footfall/<spec>_<level>.png` (false colour, furniture grey);
`python3 tools/footfall_sheet.py` the sheet; `python3 tools/footfall_lanes.py` the lanes' half-peak widths and the share
worn (#1789); `build/footfall/report.md` visits a building and what's thin. From bodies:
`-- --footfall` turns the recorder on, `Footfall.watch(building)`, and HumanBody's gait plants each foot (`plant_world`).

**Instance uniforms** (`InstanceUniforms`, #1260): every instance whose material declares an `instance uniform` holds 16
slots of the global shader buffer, set or not, seen or not. Forward+ on Vulkan gives 65,536 slots; the Compatibility
renderer (OpenGL, and the fallback when Vulkan is missing, as on a bare cloud box) keeps it in a uniform block capped at
64 KB, 4,096 slots: 255 instances. Per-member variation goes in a shared material (`SashWindow.pane_material(half)` a pane
size, `PropModels.chimney_lit` a lamp's lit twin), vertex colour or MultiMesh custom data; only the shaders listed in
`tests/test_instance_uniforms.gd` may declare one (fire, smoke, a held sleeve, a card in play), and saloon B must stay under
80 %. perf_bench's census has `iu_instances`, `iu_slots`, `iu_by`.

**Draw calls** (#2220; `tools/draw_census.gd`: a place's picture and shadow draws, `--parts` by kind, `--lights` by light; at
`--size=96x54 --plain` a bare cloud box counts them as a GPU does). What the renderer does (tried on 4.7.2):
- **Occlusion** (`WallOccluders`, one occluder a building, `--no-occluders`): quads by wall section over the whole
  board walls and floors, a section's quad gone the moment a member of it is hurt, moved, burnt or freed (`member_hurt`), so what's behind
  a fresh hole is drawn on the next frame. Things in your hands are never hidden (`Layers.hold`). The sun's shadow passes don't use it.
- **A lamp's shadow is kept and drawn again only when something in its reach changes**: a caster that moves or is posed
  (`set_bone_pose`, even to the same pose), one that sways in its vertex shader, the lamp's range or mask written. So nothing that
  ticks, swings or sways may cast where a room's lamps reach: a clock's pendulum casts nothing; tree crowns are on
  `Layers.VIS_LEAVES`, out of `ROOM_CASTERS` (a room's lamps and window lights); your legs are posed only when they move.
- **`RoomShadows`** (`--no-room-shadows`): past 30 m from a building's walls its furnishings cast nothing and its corks and labels
  (`StaticBatch.is_slight`) aren't drawn; its walls, doors, roof and porch always cast.
