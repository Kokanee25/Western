# Occidental lab

[View the Godot screenshots](../../docs/screenshots/occidental/README.md)

This branch starts from Western main at `18877bb`. It uses the game's valley, player, saloon, day cycle, terrain and scanned materials. The default launch stays on the existing look. The ground and wood trials cover the north boardwalk. The lighting trial fades around the saloon. The grove trial adds cottonwoods and grass. The street trial dresses the porch and varies the three horses tied outside. The road trial changes the ground around the crossroads. The landscape trial follows the East Road into open country.

[Backyard](https://github.com/RezAIT00/backyard) is a reference for how daylight, shade and fine detail read at walking distance. Salt Creek stays in 1882. Check the ground at the foot of the steps, the transition onto the boards and the view through the doorway. The target is a street that looks used, with a clear path to the door.

## Play

Use the normal Godot 4.7.2 project setup, including the native library. On Linux, `bash tools/setup.sh` builds and imports the project with Rust installed. From the repository root, run one of the following.

```sh
python3 tools/occidental/lab.py play control
python3 tools/occidental/lab.py play verge
python3 tools/occidental/lab.py play porch
python3 tools/occidental/lab.py play light
python3 tools/occidental/lab.py play grove
python3 tools/occidental/lab.py play street
python3 tools/occidental/lab.py play road
python3 tools/occidental/lab.py play landscape
python3 tools/occidental/lab.py play frontage
python3 tools/occidental/lab.py play threshold
python3 tools/occidental/lab.py play patina
python3 tools/occidental/lab.py play block
python3 tools/occidental/lab.py play canopy
python3 tools/occidental/lab.py play surface
python3 tools/occidental/lab.py play relief
python3 tools/occidental/lab.py play horizon
python3 tools/occidental/lab.py play detail
python3 tools/occidental/lab.py play shopfront
python3 tools/occidental/lab.py play foothills
python3 tools/occidental/lab.py play afternoon
python3 tools/occidental/lab.py play canvas
python3 tools/occidental/lab.py play bounce
python3 tools/occidental/lab.py play daylight
python3 tools/occidental/lab.py play both
```

The player starts at the crossroads. Walk east with the saloon on the left. Follow the boardwalk to the steps, go into the bar, then look back out. The control uses Remington Soft. The verge trial adds patches of coarser, less orange dirt, small stones and dry grass beside the walk. It uses the valley’s terrain heights and scanned meshes. The new stones and grass have their own tints and shadow-casting batches. They add no collision bodies. The porch trial adds the saloon wood pass to the verge. The light trial adds the lighting from Round 3 to the porch. The daylight trial changes the grade alone. The `both` mode keeps its original meaning of daylight plus verge. Use `--godot PATH` if the executable isn't on PATH.

## Inspect the ground

```sh
python3 tools/occidental/lab.py ground
```

Open the printed `index.html` in a browser. The file includes all four frames and works offline. Choose **Road edge** or **Stairs** and drag across the image. The left side shows the original ground and the right shows the trial.

This small scene builds one terrain block, the boardwalk and steps, and nearby pebbles, clods and grass. It uses fixed sunlight and the same two cameras for both versions. Use it to check the spacing of grass, shadows under stones and the worn path to the stairs. It leaves out the surrounding buildings, day cycle and period grade. Use the valley comparison below for those.

## Inspect the wood

```sh
python3 tools/occidental/lab.py ground porch
```

This pair holds the improved ground fixed and swaps only the saloon walk. Compare the edge of the steps, the planks and the posts where they meet the dirt. The trial uses the game’s scanned pine, nail heads, age, grain normals and wear. On the steps, the tread projects 23 mm past the riser. Both pieces share the same damageable member and stay inside the original box. The shader rounds edges through lighting. The deck boards can twist slightly.

To try just the wood in the valley, launch Godot with `-- --real --world=valley --occidental-wood`. The flag is off by default. Try walking up the steps and shooting a plank, and check the shadows at low sun.

## Round 3 · Saloon daylight

```sh
python3 tools/occidental/lab.py ground light
python3 tools/occidental/lab.py play light
python3 tools/occidental/lab.py compare light
```

The first command makes an offline slider. The scene uses the valley builder to place the saloon and its side walk on the real lot. Both cameras use the same ground, wood, sun direction and building. The control uses the earlier study’s fixed light. The trial adds soft sunlight, tighter contact shading, screen-space indirect light, a small exposure lift and warm haze. Screen-space bounce can only use what the camera sees. This exterior test uses a procedural sky and omits the surrounding town, indoor furnishings, lamps and reflection probes.

In play, compare `play porch` with `play light`. Both use Remington Soft. The latter adds `--occidental-light` to the valley’s existing real sky, contact shadows, indirect light and exposure adaptation. Its influence fades between 14 and 32 metres from the walk, going inside the bar and at dusk. The valley comparison uses the porch as its control for the light trial. Check motion, shadow stability and frame time on the target machine.

## Round 4 · Cottonwoods and wind

```sh
python3 tools/occidental/lab.py ground grove
python3 tools/occidental/lab.py ground grove --motion
python3 tools/occidental/lab.py play grove
python3 tools/occidental/lab.py compare grove
```

The first command makes the same two-view slider with Round 3 as the control. The second writes 40 PNG frames at 720 × 450. Play them at 10 fps for a four-second wind loop with the sun and camera fixed. The study leaves out the other buildings, street props and people. In the full valley, compare `play light` with `play grove`. Both use Remington Soft and the same ground, wood and daylight.

`--occidental-grove` adds two seeded cottonwoods, bunchgrass at the walk, blowing dust and light weathering on the saloon's red paint. The side tree assumes the owner waters it. The eastern tree stands past the trough. The game checks both footprints against the dressed street before placing the trunks. They have solid bases. Grass, dust and leaves have no collision. Leaves and grass bend in the shadow pass too. Rain suppresses the dust.

Check the side balcony for stray branches and the canopy for shimmer as you walk or ride. The trees use individual leaves and draw out to 200 m. Check their frame cost and the transition at that distance before adopting the trial.

## Round 5 · Main Street

```sh
python3 tools/occidental/lab.py ground street
python3 tools/occidental/lab.py ground street --motion
python3 tools/occidental/lab.py play street
python3 tools/occidental/lab.py compare street
```

The fixed study shows how the corner fits into town. Drag the slider at the street corner, the steps, on Main Street and by the trough. The left side is Round 4. The right adds the jail, hotel, horses, wagons, barrels and porch details. The first two cameras match Round 4. The other two look down the street and into the yard. The study uses the game's building and street placement code. It omits people, indoor furnishings, lamps and reflection probes.

The motion command writes 40 PNG frames, `rail_00.png` through `rail_39.png`. Play them at 10 fps. This four-second excerpt samples the horses' longer idle animation and redraws the tied reins as their heads move.

The full valley already has the buildings, horses and street freight. Compare `play grove` with `play street` to isolate the new changes in play. The `--occidental-street` switch gives the three horses at the saloon rail individual coat tints and idle timing. It places a plank bench, a water barrel, a tin pail and a broom against the saloon wall. The street builder checks each footprint against paths and other props. Test walking past the bench and approaching the rail on horseback on the target machine.

## Round 6 · Wagon tracks

```sh
python3 tools/occidental/lab.py ground road
python3 tools/occidental/lab.py play road
python3 tools/occidental/lab.py compare road
```

Start with **Main Street** in the slider, then choose **Wheel tracks** for the view from a metre above the dirt. Both sides keep the same Round 5 buildings, horses, sun and trees. The three remaining angles show how the dirt meets the boardwalk and yard.

In the valley, compare `play street` with `play road`. The extra flag is `--occidental-road`. The ground shader uses the existing wheel lanes, mixes the valley's rocky trail scan into the dirt and adds hoofprints on two lines of travel and by the rail. Pebbles stream in with the other stones. The marks are fixed surface detail. They don't follow live traffic or change contact heights, movement or collisions. The treatment fades out beyond the block.

## Round 7 · Open country

```sh
python3 tools/occidental/lab.py ground landscape
python3 tools/occidental/lab.py play landscape
python3 tools/occidental/lab.py compare landscape
```

Start with **East Road** in the slider, about 140 metres east of the crossroads. Check the gaps between grass clumps, the width of the wagon road and the skyline. Switch to **Main Street**, **Street corner** or **Trough and yard** to compare the ridges from the same positions as Round 6. The East Road camera draws an extra strip of terrain on both sides of its comparison. The other cameras use the original terrain blocks.

Compare `play road` with `play landscape`. The extra switch is `--occidental-landscape`. The lab uses the valley's existing sagebrush stand-in, dry grasses and rocks. They load in the regular scatter cells along the eastern approach. Placement checks the road, lots, rail bed, pads, fords and distance to water. The ridge mesh changes beyond the playable area toward the north and east. The experimental mesh has 1,440 segments and 220 rings, up from 720 and 110. The western gap stays open for sunset. Playable ground heights and collision shapes stay the same.

The fixed study leaves out most of town and distant vegetation. In the full valley, ride out past the hotel and follow the East Road to check how the grass and shrubs fade with distance. Measure frame time on the target GPU.

## Storefront realism study

```sh
python3 tools/occidental/lab.py ground frontage
python3 tools/occidental/lab.py play frontage
python3 tools/occidental/lab.py compare frontage
```

The visual reference is [Backyard's shop from the pavement](https://github.com/RezAIT00/backyard/blob/main/docs/pictures/store_front.jpg). Compare shadow under the canopy, the depth behind glass, the texture of the wood and the irregularity of branches. Salt Creek keeps its own 1882 saloon and assets.

In the fixed study the camera positions and sun direction stay fixed. The control uses the Round 7 setup. The trial shows the saloon's existing furnishings and enables any local reflection probes that the study had hidden. This makes the comparison sensitive to staging as well as rendering. The full game already has the furnishings. In play, compare `play landscape` with `play frontage` to isolate the effect of `--occidental-frontage`.

The flag changes the balance of daylight and shade near the steps, alters the saloon's paint and pane materials, adds lettering to individual glass members and changes branch and leaf geometry on the two cottonwoods. The saloon glass uses local copies of the pane materials. The trees use the previous collision cylinders. Check canopy movement, glass at grazing angles, performance and lighting transitions on the target GPU.

## Entrance and hitching rail

Use `python3 tools/occidental/lab.py play threshold` to walk up the steps in the valley. The baseline is `play frontage`. The extra switch is `--occidental-threshold`. Both runs have the furnished saloon. The screen-space lighting and sun settings stay the same.

* Look for the New Occidental sign above the steps, braced timber posts, handbills, an exterior reflection probe and worn treads. The trim is decorative. The original posts and steps carry the load and the flight keeps its ramp. The two delivery casks use the game's street placement checks.
* The verge uses the existing Poly Haven stone, grass and shrub scans. The sign and timber trim use the rough wood colour, normal and roughness maps. See [credits](../../CREDITS.md).
* At the rail, three horses use a close coat mesh with 46,400 triangles. The offline bake refines the existing 2,900-triangle bay and three pieces of tack. It interpolates skin weights on the original rig. The far meshes, body shapes, reins and idle are unchanged. Run `godot --headless -s res://tools/occidental/bake_horse.gd` after importing the project to regenerate the four checked-in meshes. No character service is needed.

Run `python3 tools/occidental/lab.py ground threshold` to make an offline comparison with four views and a separate bounce-light comparison at the entrance. The bounce view adds four SDFGI cascades with 25 cm minimum cells and sky light. It allows six frames for the field to update. A fixed view cannot establish the cost of walking through the scene.

Use `python3 tools/occidental/lab.py play bounce` for that hardware test. Walk toward the door, enter the bar, turn around and head back toward the crossroads. Compare frame times with `play threshold`. The game previously disabled SDFGI because the cascades caused stutters during movement (#643). The additional switch `--occidental-bounce` is experimental and the original environment settings return when the local light pass ends.

## Coat, timber and dirt

Run `python3 tools/occidental/lab.py play patina` to try this pass. It adds `--occidental-patina` to `play threshold`. Both use the same standard lighting.

Walk to the rail and watch the tail as the bay shifts its weight. The three bays share a mesh of tapered locks bound to the tail joints. The coat uses the existing markings, softer colour on the flank and fine directional noise in the skin UVs. The saddle has a separate leather finish. Take it off to check that it keeps its material.

At the steps, compare the dry path up the middle with the churned ground at the hitching rail. Look along the edges of the porch boards and at the stacked timber on the sides of the stairs. The original ramp and damageable step bodies stay in place.

Run `python3 tools/occidental/lab.py ground patina` for an offline slider at the front, entrance, side and rail. Use `python3 tools/occidental/lab.py compare patina` to compare with the previous entrance in the valley lighting rig.

## East block

Use `python3 tools/occidental/lab.py play block` to walk east from the crossroads toward the Salt Creek Hotel. This adds `--occidental-block` to `play patina`. It keeps SDFGI off and adds a little warm haze in daylight near the saloon.

* Start at the corner and look along the row of canvas shades. Each one hangs from a beam. The original steps and sign remain clear.
* Walk past the trough to the wagon in the saloon yard. The hay, grain, coffee, cases and spare wheel use the existing prop kits. Look for the chaff around the feeding places.
* Cross the road to the jail. Four solid telegraph poles carry the two wires along this side of the street. The wires and canvas are decorative. Check the low point between the poles and the view back toward the corner.
* The five additional cottonwoods share the original two trees’ crowns and wind. The other teams use the coat and leather materials on their ordinary meshes. Only the three bays at the saloon get the close meshes and extra tail hair.

Run `python3 tools/occidental/lab.py ground block` to compare the four fixed views with the previous pass. For the full valley lighting rig, run `python3 tools/occidental/lab.py compare block`. The default game launch remains unchanged.

## Canopy

Run `python3 tools/occidental/lab.py play canopy` for the east block with nine more cottonwoods and a mix of tall grass and sage. Start at the crossroads and walk east. Watch the shadows move over the ruts. Turn back from the jail to see how the trees frame the hanging sign. The trunks are solid. The five batches of low plants have no collision.

The lab uses the same sun direction and clock. Close to the saloon in daylight, it reduces the extra road haze, cools the sky fill and lifts the direct light. The weather still sets the underlying fog. The lower leaves near the trunk get a darker tint and move with the same gusts as the exposed tips.

* `python3 tools/occidental/lab.py ground canopy` makes four matched comparisons against `block`. These cameras show the saloon, hotel and jail with the wind on the cottonwoods held at half a second.
* `python3 tools/occidental/lab.py compare canopy` runs the valley lighting comparison. Measure frame time on the target GPU before considering this for the default game. The new trees share the original meshes but each visible crown still casts its own shadow.

## Ground, timber and indirect light

Run `python3 tools/occidental/lab.py play surface` to walk the new pass. It adds `--occidental-surface` to `play canopy`. The default launch and the earlier comparisons keep their existing materials.

* Walk east from the crossroads. The wheel beds pick up more of the cracked clay scan and the loose shoulders pick up more of the dry gravel scan. Both supply colour, normal and roughness. Small changes to the apparent height fade with distance. Rain and standing water still cover the detail.
* Look at the lower edges of the painted boards and at the joints between them. The saloon has stronger weathering than the hotel. The trough beside the saloon has a darker band of damp pine around its base. Its thirteen pieces still break independently.
* Walk up the steps, turn your back to the sunny road and walk inside. Screen-space indirect lighting (SSIL) can only bounce light from visible surfaces. A little extra sky fill keeps the shaded porch readable as the street leaves the frame. The light changes fade inside, at night and away from the saloon. This pass leaves the sun and SDFGI settings alone.

Run `python3 tools/occidental/lab.py ground surface` for six matched views, including the foot of the steps and the porch. `python3 tools/occidental/lab.py compare surface` compares the two modes on the valley lighting route. The comparison uses the canopy pass as the control. Godot draws ten warm-up frames for the reflection probes, then renders both sides at 1280 × 720. Check frame times and screen-edge changes while walking on a target GPU.

## Board edges, ground displacement and vegetation

Run `python3 tools/occidental/lab.py play relief` to walk the saloon stretch of Main Street. This adds `--occidental-relief` to the surface pass.

* At the stairs, look along the chipped leading edges. Each bevel tapers to meet the end grain. The boards on the porch have skewed cuts and the siding varies along both edges. The existing stair ramp and breakable members stay in place.
* Look down the street from the hitching rail. Over a 36 × 16 metre area, the finest terrain block goes from two metres between points to 6.25 cm. The vertex shader follows the existing wheel tracks and builds small ridges along the shoulders. Displacement is limited to 4.5 cm down and 5.3 cm up. It fades at the perimeter and around excavations. Collision, digging and saves still use the original heights.
* Check the cottonwood trunks and clusters of olive and silver leaves. Low plants and tall seed heads grow in 22 sheltered patches. They share the bunchgrass wind and leave the middle of the stairs clear.

Run `python3 tools/occidental/lab.py ground relief` for seven comparisons against `surface`, including a low view across the wheel tracks. Run `python3 tools/occidental/lab.py compare relief` for the valley lighting route. Check close foot and hoof contact, the cost of rebuilding the mesh when digging, and frame times on the target GPU before using this outside the lab.

## Cottonwoods, distant ridges and shadows

Run `python3 tools/occidental/lab.py play horizon` to add `--occidental-horizon` to the relief pass. Start at the crossroads facing east, then walk to the trough.

* Look up through the branches. Two shapes grow away from the saloon and three more alternate along the street. The same trunks block the same paths. The leaf clusters share wind with the earlier pass.
* Follow the road into the distance. The nearer benches and the high ridges rise separately beyond the playable terrain. Patches of woodland break up the slopes. The far shader uses elevation and distance for haze and follows the valley's changing daylight. The western sunset notch stays open.
* Look at the shadow under the rail and then walk under the balcony. High-quality filtering and four overlapping shadow cascades cover 82 metres at full strength. The sun angle is unchanged. Street dust adds to the weather in daylight. Going inside, walking away or reaching night restores the original shadow settings.

Run `python3 tools/occidental/lab.py ground horizon` to compare seven cameras with `relief`. Run `python3 tools/occidental/lab.py compare horizon` for the valley lighting route. Profile startup, shadow cost and movement across the split boundaries on target hardware. The fixed cameras hold wind at half a second and cannot measure motion or frame rate.

## Siding, leaves and daylight

Run `python3 tools/occidental/lab.py play detail` to walk the `horizon` block with the new materials and light.

* Look past the trough at the hotel. The painted wall boards overlap by a few extra millimetres. Wear on the edges exposes wood along the grain, fading as the chips get smaller than a pixel. The steps and walking surfaces keep their gaps.
* Follow the cottonwood limbs into the light. The bark uses the roughness map from the same Wood086 scan as its colour and normal. Clumps of leaves share a tint. Thin tips let through more light. The grass has cooler, darker roots.
* Compare the shaded windows with the sunlit posts. The pass reduces dust close to the camera and shortens the reach of bounced light. The valley still controls the sun direction and weather.

The lab starts this mode with `--aa=smaa` for 4× MSAA and a second pass over high-contrast edges. It runs for the whole viewport. Press **0** once to return to FSR2 while keeping the new materials and light, then restart the lab to return to SMAA. The ordinary game launch still uses FSR2. Compare frame times, moving leaves and wire edges on a GPU before choosing a default.

Run `python3 tools/occidental/lab.py ground detail` for seven fixed views against `horizon`. The control retains the study's 2× MSAA. The trial uses the same spatial filters as play and 16× anisotropic filtering. For the valley route use `python3 tools/occidental/lab.py compare detail`.

## Saloon windows and the boardwalk

Run `python3 tools/occidental/lab.py play shopfront` with Godot 4.7.2 Forward+. Walk up the steps and look obliquely through the windows, then turn to face them. Compare the lettering against the reflected street and look for the shelves beyond it.

* The saloon's street panes use the porch reflection probe. The new shader bends the opaque room image slightly and varies the dust and ripples across the sheets. Screen refraction is limited to what the camera sees. The probe captures the street once, so moving objects can be missing from reflections.
* Projecting sills, applied mouldings and drip caps deepen the recess around the original sash. The bills follow their panes. The slate follows the jamb. The trim has no separate collision.
* A carpenter left a saw and ginger beer on the bench. The tin cup and beer bottle rest on the delivery barrel. These use the existing prop kit. Check the approach to both flights of steps and try moving the props in play.

Run `python3 tools/occidental/lab.py ground shopfront` to save seven native 1920 × 1080 PNGs in the printed directory. It uses the full viewport after 18 frames for the reflection probes. The front, gallery, saloon, Main Street and yard cameras match the previous pass. Two closer views cover the bills and bench. Each PNG comes directly from the viewport. The previous pass used smaller texture imports and a 720p viewport, so the gallery presents the new set on its own.

Use `python3 tools/occidental/lab.py compare shopfront` to compare with `detail` in the valley lighting test.

## Foothills and afternoon shade

Run `python3 tools/occidental/lab.py play foothills`. From the crossing, face east past the last wagon. Walk to the trough, look up through the cottonwoods and turn back to the shaded bench.

* The wider sun softens shadow edges. A shorter ambient occlusion radius keeps contact shadows close to the wood. Screen-space indirect lighting picks up nearby colours, with warmer ambient fill under the awning.
* The original trunks carry uneven forks, partly bare branches and drooping clusters of leaves. Gusts vary in strength across the street. The new stands of wild oats share the other grasses’ wind clock.
* The distant ridge mesh follows the valley height map with extra relief outside town. Split rails, barns, wind pumps and two species of trees occupy the middle distance. These are visual scenery for the crossing. They have no collision and fade out between 52 and 75 metres from the origin as the player leaves town.

Run `python3 tools/occidental/lab.py ground foothills` for seven native 1920 × 1080 PNGs and an offline comparison. The viewer uses the checked-in `shopfront-*.png` images on the left, captured with the same cameras, fixed sun direction and wind time. Use `python3 tools/occidental/lab.py compare foothills` to run both looks in the valley lighting test.

## Main Street and Backyard

Run `python3 tools/occidental/lab.py play afternoon` to walk the latest block. Start by the hitching rail and move towards the steps. Look across the window at a shallow angle, then face it squarely. Walk past the far end of the porch and look up through the cottonwoods.

* Five broad, overlapping lights near road level approximate warm reflected daylight. They follow the local sun and fade as the camera leaves the block or enters the building. They contribute diffuse light only. The short range limits spill, though this approximation can still light objects through the wall.
* The glass keeps its grime near the putty and sill. Less surface distortion, a weaker reflection probe and lower opacity head-on let the room show through. The bills use lighter paper.
* Each cottonwood has fine woody shoots with alternating folded leaves. The shader keeps the leaf bases fixed, bends each tip and transmits green light from behind. The older tree meshes remain available in `canvas`.

Run `python3 tools/occidental/lab.py ground afternoon` for two native 1920 × 1080 PNGs. Run `python3 tools/occidental/lab.py ground foothills --main-street` for the earlier version. The first looks east along Main Street. The second looks across it at the New Occidental. The camera moves while the sun, buildings, horses and surface settings stay fixed. This uses the existing foothills lighting and the current canvas awnings in their undamaged state. It builds the saloon, hotel and jail in the street study and warms the reflection probes for 18 frames. It leaves out townspeople and uses fixed weather.

| PNG | Camera XYZ in metres | Target XYZ | Vertical field of view |
| --- | --- | --- | --- |
| `main_trial.png` | 3.0, 1.85, −0.6 | 28, 3.45, −2.1 | 54° |
| `across_trial.png` | 8.4, 1.78, 1.8 | 13.6, 2.16, −9.7 | 42° |

Open [the review](../../docs/screenshots/occidental/street-review.html) from a checkout with internet access. The viewer compares the two local pairs and reads [Greengage on Main Street](https://github.com/RezAIT00/backyard/blob/1a5aa202c760431a351d35557823845b57432f15/docs/pictures/store_front.jpg) from RezAIT00’s Backyard repository. Select **Before / After** for the same cameras in Godot. Select **After / Backyard** and **Storefront** for the closest angle across games. The other tabs show details from the originals. The scenes have different lighting, geometry and lenses.

To rebuild the portable viewer and four labelled PNGs, download the original file from the Greengage link. With Node.js and `@napi-rs/canvas` 0.1.100 available, run the following command in the repository root.

```sh
node tools/occidental/street_review.cjs /path/to/store_front.jpg ../Main-Street-Review
```

The script checks the reference file and uses the archived Salt Creek frames by default. Append the `ground afternoon` output directory to replace the new pair while preserving the original controls. The HTML embeds the original images for offline viewing. Each plate places the full frames beside each other with a label strip above them.

## Canvas fall test

[See the 1080p saloon stills](../../docs/screenshots/occidental/README.md#saloon-awnings-at-1080p) · [Watch the balcony drop](../../docs/screenshots/occidental/README.md#canvas-fall-test)

Run `python3 tools/occidental/lab.py play canvas`. Find the three green and cream awnings above the saloon boardwalk. Watch the scalloped edges in a gust, then send a character over the balcony onto the stripes. A fall beyond the roller misses the cloth. The earlier `foothills` mode keeps the awnings still.

The cloth and the cottonwoods use the same travelling gust in their shaders. One seam stays fixed to the wall. The other travels with the roller. A downward crossing by the player or a limp human loads the fabric at the point of contact. A spring and damper slow the fall over 32 cm of travel. The frame flexes and a hard hit leaves a bend. The canvas opens along the weave and splits across the impact. The two flaps share a jagged edge at release. Loose threads stay rooted to each flap as it swings. The native cloth solver moves those scraps until they settle. Wind keeps the edges moving. Without the native solver, the scraps hang in a fixed fold with shader wind.

Try hitting near the front of a bay, off to one side. Each bracket takes a share of the energy the canvas absorbs, based on distance from the wall and position between the arms. A share above 205 joules pulls that arm out. This is a gameplay tuning value. The released arm hangs from the roller, which swings down around the opposite pin. If both fastenings go, the top seam still holds the fabric and roller. The lettering stays with the front band.

Contact follows the tilted, retracted sheet. Wind, threads and swinging ironwork are visual. Each bay handles one falling body at a time. The usual landing and injury rules still apply.

**Cloth contact, shots and fire**

With the native cloth solver, a fall carries the torn edges around the moving player capsule or ragdoll limbs. The nearest loose ends can catch for up to 0.22 seconds. They slip off sooner if they reach their limit. The two seams remain pinned. The solver follows the person for at most 0.75 seconds. The cloth cushions the original fall. A loose flap cannot haul a person back up.

In `play canvas`, aim up through the stripes from the boardwalk. Each unobstructed leg of a ball or pellet's path can pierce the sheet, the hem and the moving or resting flaps. A hit leaves a ragged hole without stopping the projectile or igniting the sheet. The latest 32 distinct punctures per bay travel with the stripes. The shot follows the mesh and the bracket movement. The small wind displacements are visual.

In a debug build of the valley, aim at intact cloth and press Ctrl+L to light that spot. The valley leaves town fire off. In scenes with a fire controller, a burning support or nearby heat can ignite the cloth. To stop the burn, choose the bucket with 4, fill it at a trough with R and throw water at the burning rim. The burned opening stays clear for a subsequent fall. A bay tracks one spreading burn. The fabric does not ignite the surrounding buildings. The game's normal lamp ignition setting is unchanged.

Run these from the project root for the six 1920 × 1080 stills and the separate 960 × 540 sequence of 148 frames.

```sh
python3 tools/occidental/lab.py ground canvas --damage
python3 tools/occidental/lab.py ground canvas --damage --motion
```

The three-bay cutaway follows a ragdoll through the center awning. The next shot moves to the right bay, where four rounds pass upward. The study then lights that sheet directly and douses it. The valley and component tests cover the saved damage and the burning timber separately. Play the movie at 24 fps. It takes one frame per tick during the fall, then samples every two, four and finally ten ticks so the burn and cooldown fit into six seconds.

Sleep in a bed to save damage. Load that save in `canvas` mode to see the holes and bent frames again. Each damaged bay stores the edges and depth of its tears, the permanent bend and which mounts gave way. Punctures, char and any active burn also survive a reload. Older saves keep both arms attached. Flaps hang in a settled pose on load and still move in the wind. The exact folds and motion at bedtime are discarded. Earlier modes have no live awnings, so saving again in those modes omits the damage.

Run `python3 tools/occidental/lab.py check canvas` for the automated valley check. It drops a ragdoll and the player onto two separate saloon awnings, saves to a temporary test slot, builds the street again and checks the restored damage. It also runs the smaller tests for repeated falls, untouched neighbours and broken beams.

Run `python3 tools/occidental/lab.py stills canvas` for five 1920 × 1080 PNGs. The close-up uses the valley’s saloon and boardwalk with the street traffic omitted. It drops a ragdoll above the center panel, records the damage, writes a temporary save, rebuilds the awnings on the same building and applies their saved state. The camera moves below the roller for the last view. Use `check canvas` to test a complete street rebuild.

Add `--corner` to either capture command for the right hand bracket study. The stills use the same camera as the original for the first four frames. The last frame looks up from closer to the loose corner. The corner video uses a 960 × 540 viewport. Both runs fail if the right arm does not release on its own.

```sh
python3 tools/occidental/lab.py stills canvas --corner
python3 tools/occidental/lab.py ground canvas --corner
```

To repeat the center video shot, run `python3 tools/occidental/lab.py ground canvas`. It releases a ragdoll over the railing on a three-bay cutaway and writes 144 PNGs at 1280 × 720 in the printed folder. The simulation runs at 60 Hz. For the six-second slow-motion clip, run this command in that folder.

```sh
ffmpeg -framerate 24 -i frame_%03d.png -vf scale=in_range=pc:out_range=tv:out_color_matrix=bt709 -pix_fmt yuv420p -c:v libx264 -crf 16 -colorspace bt709 -color_primaries bt709 -color_trc bt709 -movflags +faststart -an canvas-drop.mp4
```

## Compare in the valley

```sh
python3 tools/occidental/lab.py compare verge --quick
python3 tools/occidental/lab.py compare verge
python3 tools/occidental/lab.py compare porch
python3 tools/occidental/lab.py compare light
python3 tools/occidental/lab.py compare daylight
python3 tools/occidental/lab.py compare both
```

Each run makes a fresh control and trial under `build/occidental/`. Open the printed index.html to slide between matched views. Quick captures one low-resolution view at noon. The valley porch comparison shows both ground and wood against the original game. The full run covers eight views across noon, low sun and night in the game's existing lighting rig. Its saloon region limits distant buildings. The views freeze people for photography. Check motion in play.

Use the same GPU and resolution for both runs. The reports include clipped and dark pixel fractions, render CPU time and draw calls. Only a real playthrough on the target PC can confirm 60 fps, GPU cost, shadow stability, collision and destruction. Software renders help check position and framing. Compare the sky and lighting on the target GPU.

## Decide what graduates

1. Compare the verge alone. Reject floating stones, evenly spaced grass, visible popping or any obstruction at the stairs. Keep the wagon lane bare.
2. Compare daylight alone. Look for grain on the bright trim and detail under the awning. At night the bar and moonlit street should retain their existing colours.
3. Check the combined view in motion, including a shot through the wall and a broken lamp. Record performance against control. Keep changes independently reversible.
4. Check the porch in motion, then window reflections and light through the door. Add a street tree only after finding a watered spot clear of traffic and testing its moving shadows. Move successful changes back separately after review.
