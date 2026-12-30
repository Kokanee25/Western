# Salt Creek · The New Occidental

[Main Street and Backyard](#main-street-and-backyard) · [Canvas damage](#canvas-damage) · [Bracket failure](#bracket-failure) · [Play the clips](#play-the-clips) · [Saloon awnings at 1080p](#saloon-awnings-at-1080p) · [Canvas fall test](#canvas-fall-test) · [Foothills and afternoon shade](#foothills-and-afternoon-shade) · [Saloon windows and the boardwalk](#saloon-windows-and-the-boardwalk) · [Siding, leaves and daylight](#siding-leaves-and-daylight) · [Cottonwoods, distant ridges and shadows](#cottonwoods-distant-ridges-and-shadows) · [Board edges, ground displacement and vegetation](#board-edges-ground-displacement-and-vegetation) · [Ground, timber and indirect light](#ground-timber-and-indirect-light) · [Canopy](#canopy) · [East block](#east-block) · [Coat, timber and dirt](#coat-timber-and-dirt) · [The saloon entrance](#the-saloon-entrance) · [Storefront study](#storefront-study) · [Open country](#round-7--open-country) · [Wagon tracks](#round-6--wagon-tracks) · [Main Street](#round-5--main-street) · [Cottonwoods and wind](#round-4--cottonwoods-and-wind) · [Saloon daylight](#round-3--saloon-daylight) · [Ground](#round-1--ground) · [Wood](#round-2--wood) · [Run the lab](../../../tools/occidental/README.md)

Godot 4.7.2 captured the Salt Creek views under fixed sunlight with software Vulkan. The before and after studies use matched cameras. Select a picture to see it at full size. Rounds 5 through 7 include the saloon, hotel and jail. Earlier studies isolate the saloon or its boardwalk.

## Main Street and Backyard

[Main Street](street-east.png) · [Across the road](street-across.png) · [Backyard source](https://github.com/RezAIT00/backyard/blob/1a5aa202c760431a351d35557823845b57432f15/docs/pictures/store_front.jpg) · [Repeat the study](../../../tools/occidental/README.md#main-street-and-backyard)

| Salt Creek · Godot 4.7.2 | Backyard · Unreal Engine 5.8 |
| --- | --- |
| ![Looking east past the New Occidental](street-east.png) | ![Greengage on Main Street by RezAIT00](https://raw.githubusercontent.com/RezAIT00/backyard/1a5aa202c760431a351d35557823845b57432f15/docs/pictures/store_front.jpg) |

**Across the road**

![The New Occidental from across the street](street-across.png)

Both Salt Creek captures use the existing lighting and materials. For a closer comparison of windows, ground and trees, open [street-review.html](street-review.html) from your local checkout. It loads the 1920 × 1080 reference from RezAIT00’s repository. The cameras and sunlight differ between games.

The worn boards and painted awning stand out against the porch shade. Behind the glass, the notices and bottles blend into the reflections. In Greengage, the signs, displays and shelves read as separate layers. Look at the upper right of the street view for angular leaves against the sky.

## Canvas damage

[Impact](damage-impact.png) · [Catch](damage-wrap.png) · [Release](damage-release.png) · [Four shots](damage-holes.png) · [Fire](damage-fire.png) · [After water](damage-char.png) · [MP4](motion/damage.mp4?raw=true) · [WebM](motion/damage.webm?raw=true)

The center awning tears under a fall. From underneath, watch the striped flap catch on the moving body and pull free. The second shot moves to the neighboring bay. Four bullets pass up through it. A separate ignition starts a fire that eats through the fabric. Water stops the spread and leaves a scorched opening.

![Short loop of the cloth catch, four holes and burning canvas](damage-loop.gif)

| Impact | The flap catches | Clear of the awning |
| --- | --- | --- |
| ![The body goes through the stripes](damage-impact.png) | ![The striped flap bends around the body](damage-wrap.png) | ![The flap has slipped free above the boardwalk](damage-release.png) |
| **Four punctures** | **Fire at the rim** | **After water** |
| ![Four holes through the green and cream weave](damage-holes.png) | ![Flames follow the ragged opening](damage-fire.png) | ![A permanent charred edge around the hole](damage-char.png) |

All six stills are 1920 × 1080 Godot renders of a three-bay cutaway. The 960 × 540 movie plays the fall in slow motion, then speeds up the burn and cooldown. [Reproduce the study](../../../tools/occidental/README.md) with `ground canvas --damage`.

## Bracket failure

[Before](corner-before.png) · [Impact](corner-fall.png) · [After](corner-torn.png) · [Reloaded](corner-restored.png) · [Under the roller](corner-below.png) · [MP4](motion/corner.mp4?raw=true) · [WebM](motion/corner.webm?raw=true)

Watch the right end of the Lager Beer awning. A fall near the corner pulls its bracket out of the timber. The roller drops and swings back toward the wall while the left end holds. The stripes split along the weave and short threads follow the torn edges in the wind.

![A slow-motion fall through the right side of the striped canvas](corner-loop.gif)

The six-second clip uses a three-bay cutaway at 960 × 540. Godot ran the fall at 60 Hz and the video plays the frames at 24 fps. The five 1920 × 1080 stills below use the saloon and boardwalk with street traffic omitted.

| Before the fall | Impact |
| --- | --- |
| ![Three intact saloon awnings](corner-before.png) | ![The falling body catches the right side of the center bay](corner-fall.png) |
| **After the fall** | **After loading the saved awnings** |
| ![Dropped right corner and torn fabric](corner-torn.png) | ![The saved tear and loose bracket in the rebuilt awning](corner-restored.png) |

**Under the roller**

Compare the [earlier street view](canvas-below.png) with this closer look up at the loose arm. The save keeps the torn edges and failed bracket. The fabric settles into a resting pose when loaded.

![View up at the broken bracket and split canvas](corner-below.png)

## Play the clips

Choose a file below. If GitHub shows a file page, use **Download raw file** and open the saved clip in your device’s video player. The MP4s use H.264 Baseline. The WebM files use VP9.

| Godot capture | Time | MP4 | WebM |
| --- | --- | --- | --- |
| Canvas damage | 6 seconds | [Download MP4](motion/damage.mp4?raw=true) | [Download WebM](motion/damage.webm?raw=true) |
| Bracket failure in slow motion | 6 seconds | [Download MP4](motion/corner.mp4?raw=true) | [Download WebM](motion/corner.webm?raw=true) |
| Balcony fall in slow motion | 6 seconds | [Download MP4](motion/awning.mp4?raw=true) | [Download WebM](motion/awning.webm?raw=true) |
| Horses at the hitching rail | 4 seconds | [Download MP4](motion/horses.mp4?raw=true) | [Download WebM](motion/horses.webm?raw=true) |
| Wind in the cottonwoods | 4 seconds | [Download MP4](motion/wind.mp4?raw=true) | [Download WebM](motion/wind.webm?raw=true) |

![Small looping preview of the balcony fall](motion/preview.gif)

For offline playback, open `motion/index.html` in your local copy with the other files in the same folder. The [recovery guide](../../../README.md#recover-the-work-on-another-computer) also rebuilds `Salt-Creek-Videos.zip` with the three earlier MP4s and recovers the corner and canvas damage studies separately in both formats. Each clip is silent.

## Saloon awnings at 1080p

[Before](canvas-before.png) · [During the fall](canvas-fall.png) · [After](canvas-torn.png) · [Restored from disk](canvas-restored.png) · [From the street](canvas-below.png)

The first four views hold the camera over the same three bays of the New Occidental. Follow the stripes above the Lager Beer sign, then compare the height of the front roller with the one next to it. The surrounding town and street traffic are outside this close-up study.

| Before the fall | Partway through |
| --- | --- |
| ![Green and cream canvas over the boardwalk](canvas-before.png) | ![Ragdoll going through the middle awning](canvas-fall.png) |
| **After the tear** | **After loading the saved awning** |
| ![Torn strip above the Lager Beer sign](canvas-torn.png) | ![Hole and bent front roller restored from disk](canvas-restored.png) |

**Looking up from the street**

![Loose striped fabric under the front roller](canvas-below.png)

[Reproduce the shots in Godot](../../../tools/occidental/README.md#canvas-fall-test) · [Recover the five original PNGs as a ZIP](../../../README.md#recover-the-work-on-another-computer)

## Canvas fall test

[Small MP4](motion/awning.mp4?raw=true) · [Original 720p clip](canvas-drop.mp4?raw=true) · [Try it in the valley](../../../tools/occidental/README.md#canvas-fall-test)

Watch the green stripe under the falling man's shoulder. The fabric dips, the iron arms tip down and the stripe splits between the wall and the roller. The neighbouring awnings stay up.

![A ragdoll goes through the middle saloon awning and leaves two hanging flaps](canvas-drop.gif)

This cutaway uses the saloon's three awnings and the game's ragdoll. Godot handles the fall and the tear after release. The camera follows the fall and returns to the hole. Playback runs at 40% speed.

## Foothills and afternoon shade

[Walk the block](../../../tools/occidental/README.md#foothills-and-afternoon-shade) · [Backyard reference](https://github.com/RezAIT00/backyard/blob/main/docs/pictures/store_front.jpg)

Both passes use full-size textures and the same seven Godot cameras at 1920 × 1080. The sun direction and wind time match. Each picture comes straight from the viewport. Expand the previous view under each picture to compare it with the shopfront pass.

Start on Main Street and look past the wagon to the foothills. From the trough, follow the branches up from the trunk. On the boardwalk, compare the shade around the window frames and the light on the bench.

**Main Street**

![The road east between the saloon and jail](foothills-main.png)

<details>
<summary>Show the previous 1080p view</summary>

![The road east between the saloon and jail in the shopfront pass](shopfront-main.png)

</details>

**Across the street**

![The New Occidental and the land beyond its west porch](foothills-saloon.png)

<details>
<summary>Show the previous 1080p view</summary>

![The New Occidental and the land beyond its west porch in the shopfront pass](shopfront-saloon.png)

</details>

**Saloon corner**

![The entrance, steps and horses under the street trees](foothills-front.png)

<details>
<summary>Show the previous 1080p view</summary>

![The entrance, steps and horses under the street trees in the shopfront pass](shopfront-front.png)

</details>

**By the trough**

![The cottonwood between the trough and hotel](foothills-yard.png)

<details>
<summary>Show the previous 1080p view</summary>

![The cottonwood between the trough and hotel in the shopfront pass](shopfront-yard.png)

</details>

**Along the boardwalk**

![Windows along the shaded boardwalk](foothills-gallery.png)

<details>
<summary>Show the previous 1080p view</summary>

![Windows along the shaded boardwalk in the shopfront pass](shopfront-gallery.png)

</details>

**At the window**

![Dance and supper notices above the window lettering](foothills-bills.png)

<details>
<summary>Show the previous 1080p view</summary>

![Dance and supper notices above the window lettering in the shopfront pass](shopfront-bills.png)

</details>

**The carpenter’s bench**

![Saw and ginger beer bottle on the bench under the window](foothills-bench.png)

<details>
<summary>Show the previous 1080p view</summary>

![Saw and ginger beer bottle on the bench under the window in the shopfront pass](shopfront-bench.png)

</details>

## Saloon windows and the boardwalk

[Walk the block](../../../tools/occidental/README.md#saloon-windows-and-the-boardwalk) · [Backyard reference](https://github.com/RezAIT00/backyard/blob/main/docs/pictures/store_front.jpg)

Godot 4.7.2 rendered these seven PNGs directly at 1920 × 1080 in Forward+ with full-size texture imports, 4× MSAA, SMAA and 16× anisotropic filtering. The previous set used 720p and smaller texture imports. Five camera positions carry over. The window and bench close-ups are new.

Start at the corner, then move under the awning. Look for the bottle shelves through the lower panes and the reflections in the glass above the notices. The saloon uses a static street reflection. These stills show the furnished room without townspeople.

**At the saloon corner**

![The New Occidental from the corner of the porch](shopfront-front.png)

**Along the boardwalk**

![An oblique view of the street windows and projecting sills](shopfront-gallery.png)

**At the window**

![Dance and supper notices on either side of a framed slate menu](shopfront-bills.png)

**The carpenter’s bench**

![A handsaw and ginger beer bottle on the bench](shopfront-bench.png)

**Across the street**

![The saloon frontage from across the road](shopfront-saloon.png)

**Main Street**

![Looking along Main Street toward the hotel and jail](shopfront-main.png)

**Beside the trough**

![The trough and hotel yard](shopfront-yard.png)

## Siding, leaves and daylight

[Walk the block](../../../tools/occidental/README.md#siding-leaves-and-daylight) · [Backyard reference](https://github.com/RezAIT00/backyard/blob/main/docs/pictures/store_front.jpg)

Start at the saloon corner. Follow the lettering along the awning and look at the wood grain on the shaded posts. In the trough view, check the white siding between the hotel windows. On Main Street, check the wires against the sky and the gaps between leaves.

The new `detail` views use 4× MSAA, SMAA and 16× anisotropic filtering. Expand each comparison for the previous `horizon` capture with 2× MSAA. Both runs used the same seven cameras, sun direction and wind time at 1280 × 720 with reduced texture imports. These stills show the combined changes to light, materials and filtering.

**At the corner**

![Painted boards and the sunlit corner of the porch](detail-front.jpg)

<details>
<summary>Show the same view in the horizon pass</summary>

![Painted boards and the sunlit corner of the porch in the previous pass](horizon-front.jpg)

</details>

**Beside the trough**

![White hotel siding behind the tree and trough](detail-yard.jpg)

<details>
<summary>Show the same view in the horizon pass</summary>

![White hotel siding behind the tree and trough in the previous pass](horizon-yard.jpg)

</details>

**Main Street**

![Wires crossing the sky above the wagon road](detail-main.jpg)

<details>
<summary>Show the same view in the horizon pass</summary>

![Wires crossing the sky above the wagon road in the previous pass](horizon-main.jpg)

</details>

**Across from the jail**

![Cottonwoods framing the saloon balcony](detail-saloon.jpg)

<details>
<summary>Show the same view in the horizon pass</summary>

![Cottonwoods framing the saloon balcony in the previous pass](horizon-saloon.jpg)

</details>

**At the steps**

![Worn planks and grass beside the steps](detail-steps.jpg)

<details>
<summary>Show the same view in the horizon pass</summary>

![Worn planks and grass beside the steps in the previous pass](horizon-steps.jpg)

</details>

**On the porch**

![Window lettering and light on the floorboards](detail-gallery.jpg)

<details>
<summary>Show the same view in the horizon pass</summary>

![Window lettering and light on the floorboards in the previous pass](horizon-gallery.jpg)

</details>

**Across the wheel tracks**

![Low view across the shaded road and hitching rail](detail-rut.jpg)

<details>
<summary>Show the same view in the horizon pass</summary>

![Low view across the shaded road and hitching rail in the previous pass](horizon-rut.jpg)

</details>

## Cottonwoods, distant ridges and shadows

[Walk the block](../../../tools/occidental/README.md#cottonwoods-distant-ridges-and-shadows) · [Backyard reference](https://github.com/RezAIT00/backyard/blob/main/docs/pictures/store_front.jpg)

Look east along Main Street. Follow the outlines of the cottonwoods and the gaps where daylight reaches the road. Compare the lower slopes with the higher peaks, then check the shadows beneath the balcony and the hitching rail.

The `horizon` and `relief` views use the same cameras, sun direction and wind time. Godot rendered both at 1280 × 720 with software Vulkan and reduced texture imports. The study includes the saloon, jail and hotel, with townspeople switched off.

The Main Street and yard comparisons use the original `relief` captures because the reflection probes were still updating on those two retakes. The other five retakes matched the earlier views pixel for pixel.

**Main Street**

![Trees framing the road and the eastern ridges](horizon-main.jpg)

<details>
<summary>Show the same view in the relief pass</summary>

![Trees framing the road and the eastern ridges in the previous pass](horizon-main-before.jpg)

</details>

**Beside the trough**

![The cottonwood at the trough with the hotel beyond](horizon-yard.jpg)

<details>
<summary>Show the same view in the relief pass</summary>

![The cottonwood at the trough with the hotel beyond in the previous pass](horizon-yard-before.jpg)

</details>

**Across from the jail**

![The saloon in sunlight between two cottonwoods](horizon-saloon.jpg)

<details>
<summary>Show the same view in the relief pass</summary>

![The saloon in sunlight between two cottonwoods in the previous pass](horizon-saloon-before.jpg)

</details>

**Across the wheel tracks**

![Horses and the ridge beyond the road from ground level](horizon-rut.jpg)

<details>
<summary>Show the same view in the relief pass</summary>

![Horses and the ridge beyond the road from ground level in the previous pass](horizon-rut-before.jpg)

</details>

**At the corner**

![Sun and shadow on the saloon entrance](horizon-front.jpg)

<details>
<summary>Show the same view in the relief pass</summary>

![Sun and shadow on the saloon entrance in the previous pass](horizon-front-before.jpg)

</details>

**On the porch**

![The shaded walk and the tree shadow on the hotel](horizon-gallery.jpg)

<details>
<summary>Show the same view in the relief pass</summary>

![The shaded walk and the tree shadow on the hotel in the previous pass](horizon-gallery-before.jpg)

</details>

**At the steps**

![The treads and the hitching rail in the shade](horizon-steps.jpg)

<details>
<summary>Show the same view in the relief pass</summary>

![The treads and the hitching rail in the shade in the previous pass](horizon-steps-before.jpg)

</details>

## Board edges, ground displacement and vegetation

[Walk the block](../../../tools/occidental/README.md#board-edges-ground-displacement-and-vegetation) · [Backyard reference](https://github.com/RezAIT00/backyard/blob/main/docs/pictures/store_front.jpg)

Start at the steps. Follow the worn line along the front of each tread, then look for seed heads above the shorter leaves beside the rail. The low view puts the camera 32 cm above the road so you can see the ridges left by wagon wheels. The high views show how much carries from the far side of the street.

These pictures compare `relief` with `surface` at the same sun angle, wind time and camera positions. Each pair was captured in Godot at 1280 × 720 with software Vulkan and reduced texture imports. The saloon, jail and hotel are present. Townspeople are off.

**At the saloon steps**

![Worn edges on the treads, ground ridges and low leaves by the hitching rail](relief-steps.jpg)

<details>
<summary>Show the previous surface pass</summary>

![Worn edges on the treads, ground ridges and low leaves by the hitching rail in the previous pass](relief-steps-before.jpg)

</details>

**At ground level**

![The dirt road and wheel tracks seen from just above the ground](relief-rut.jpg)

<details>
<summary>Show the previous surface pass</summary>

![The dirt road and wheel tracks seen from just above the ground in the previous pass](relief-rut-before.jpg)

</details>

**Beside the trough**

![Cottonwood bark, leaves and seed heads around the trough](relief-yard.jpg)

<details>
<summary>Show the previous surface pass</summary>

![Cottonwood bark, leaves and seed heads around the trough in the previous pass](relief-yard-before.jpg)

</details>

**On the porch**

![Board ends and painted siding along the walk](relief-gallery.jpg)

<details>
<summary>Show the previous surface pass</summary>

![Board ends and painted siding along the walk in the previous pass](relief-gallery-before.jpg)

</details>

**At the corner**

![The saloon porch from the street](relief-front.jpg)

<details>
<summary>Show the previous surface pass</summary>

![The saloon porch from the street in the previous pass](relief-front-before.jpg)

</details>

**Main Street**

![The road through the shaded crossing toward the hotel](relief-main.jpg)

<details>
<summary>Show the previous surface pass</summary>

![The road through the shaded crossing toward the hotel in the previous pass](relief-main-before.jpg)

</details>

**Looking back from the jail**

![Siding, trees and the saloon entrance across Main Street](relief-saloon.jpg)

<details>
<summary>Show the previous surface pass</summary>

![Siding, trees and the saloon entrance across Main Street in the previous pass](relief-saloon-before.jpg)

</details>

## Ground, timber and indirect light

[Play this pass](../../../tools/occidental/README.md#ground-timber-and-indirect-light) · [Backyard reference](https://github.com/RezAIT00/backyard/blob/main/docs/pictures/store_front.jpg)

Compare the cracked earth and gravel where they meet the stairs. Look along the boards for cupping at the edges, worn paint and rain streaks. In the yard, the trough darkens toward the ground. The saloon has seen more wear than the hotel.

The direct light and trees stay fixed. The new pass increases sky fill and the range and strength of screen-space indirect light. Both versions were captured again after ten warm-up frames for the reflection probes. They show the saloon, hotel and jail on valley terrain without townspeople. Godot rendered them with reduced texture imports on software Vulkan. Each picture opens at 1280 × 720.

**At the corner**

![New Occidental entrance with worn siding and open shade around the steps](surface-front.jpg)

<details>
<summary>Show the same camera with the canopy pass</summary>

![At the corner in the canopy pass](surface-front-before.jpg)

</details>

**By the steps**

![Close view of the soil and the treads at the foot of the saloon steps](surface-steps.jpg)

<details>
<summary>Show the same camera with the canopy pass</summary>

![By the steps in the canopy pass](surface-steps-before.jpg)

</details>

**On the porch**

![Timber and glass along the sheltered saloon frontage](surface-gallery.jpg)

<details>
<summary>Show the same camera with the canopy pass</summary>

![On the porch in the canopy pass](surface-gallery-before.jpg)

</details>

**Delivery yard**

![Damp pine at the base of the trough and hotel siding beyond the yard](surface-yard.jpg)

<details>
<summary>Show the same camera with the canopy pass</summary>

![Delivery yard in the canopy pass](surface-yard-before.jpg)

</details>

**Looking back from the jail**

![Painted boards and trim on the sunlit upper storey](surface-saloon.jpg)

<details>
<summary>Show the same camera with the canopy pass</summary>

![Looking back from the jail in the canopy pass](surface-saloon-before.jpg)

</details>

**Main Street from the crossroads**

![Gravel and wheel tracks under the cottonwoods](surface-main.jpg)

<details>
<summary>Show the same camera with the canopy pass</summary>

![Main Street from the crossroads in the canopy pass](surface-main-before.jpg)

</details>

## Canopy

[Play the canopy pass](../../../tools/occidental/README.md#canopy) · [Backyard reference](https://github.com/RezAIT00/backyard/blob/main/docs/pictures/store_front.jpg)

Start with the shadow across the wagon tracks, then look beyond the jail wall and into the yard beside the saloon. Nine additional cottonwoods shade the crossing and yards. The sky fill is cooler and less dust hangs between the camera and the buildings. The foreground shade runs dark, especially under the horses.

These four views use the same cameras, sun direction and three buildings as the east block captures. The study runs on valley terrain without townspeople, with reduced texture imports and software Vulkan. Each image opens at 1280 × 720.

**Main Street from the crossroads**

![Shade over the wagon tracks and cottonwoods behind the jail wall](canopy-main.jpg)

<details>
<summary>Show the previous east block view</summary>

![Main Street from the crossroads before the canopy pass](block-main.jpg)

</details>

**Looking back from the jail**

![The New Occidental from across the road with cottonwoods at the crossing](canopy-saloon.jpg)

<details>
<summary>Show the previous east block view</summary>

![Looking back from the jail before the canopy pass](block-saloon.jpg)

</details>

**Delivery yard**

![Sage and tall grass around the tree by the trough](canopy-yard.jpg)

<details>
<summary>Show the previous east block view</summary>

![Delivery yard before the canopy pass](block-yard.jpg)

</details>

**At the corner**

![Saloon steps and the bay horses under the striped awnings](canopy-front.jpg)

<details>
<summary>Show the previous east block view</summary>

![At the corner before the canopy pass](block-front.jpg)

</details>

## East block

[Play the east block](../../../tools/occidental/README.md#east-block) · [Backyard reference](https://github.com/RezAIT00/backyard/blob/main/docs/pictures/store_front.jpg)

Look along the telegraph wires toward the hotel, then back at the three canvas shades over the saloon windows. The delivery yard has feed by the trough and freight stacked clear of the wagon lane.

Each pair compares the previous coat and timber pass with the new block under the same sun. These 1280 × 720 captures use reduced texture imports and show the saloon, hotel and jail on valley terrain without townspeople. Hardware performance is unmeasured.

**Main Street from the crossroads**

![Main Street with cottonwoods and the telegraph line running toward the hotel](block-main.jpg)

<details>
<summary>Show previous view</summary>

![Main Street from the crossroads before the east block changes](block-main-before.jpg)

</details>

**Looking back from the jail**

![The New Occidental with striped awnings over the hitching rail](block-saloon.jpg)

<details>
<summary>Show previous view</summary>

![Looking back from the jail before the east block changes](block-saloon-before.jpg)

</details>

**Delivery yard**

![West end of the delivery yard with feed beside the trough](block-yard.jpg)

<details>
<summary>Show previous view</summary>

![Delivery yard before the east block changes](block-yard-before.jpg)

</details>

**At the corner**

![The saloon entrance and canvas shades from the corner](block-front.jpg)

<details>
<summary>Show previous view</summary>

![At the corner before the east block changes](block-front-before.jpg)

</details>

## Coat, timber and dirt

[Play this pass](../../../tools/occidental/README.md#coat-timber-and-dirt) · [Backyard reference](https://github.com/RezAIT00/backyard/blob/main/docs/pictures/store_front.jpg)

**Across the street**

![The New Occidental with weathered stairs and ground at the rail](patina-front.jpg)

<details>
<summary>Show previous street view</summary>

![Previous street view from the same camera](threshold-front.jpg)

</details>

**At the hitching rail**

![A bay with a darker coat, worn leather and individual locks of tail hair](patina-rail.jpg)

<details>
<summary>Show previous horse</summary>

![Previous horse from the same camera](threshold-rail.jpg)

</details>

**At the entrance**

![Stacked timbers under the stair treads and dirt along the porch](patina-entry.jpg)

<details>
<summary>Show previous entrance</summary>

![Previous entrance from the same camera](threshold-entry.jpg)

</details>

**Along the side**

![The side walk and balcony at the New Occidental](patina-side.jpg)

<details>
<summary>Show previous side view</summary>

![Previous side view from the same camera](threshold-side.jpg)

</details>

The finest tail hairs show jagged edges at this resolution. The four previous views come from the previous entrance study. The camera positions, daylight and standard lighting settings are unchanged. These 1280 × 720 captures use reduced texture imports and omit townspeople. Use `lab.py ground patina` for four before-and-after sliders.

## The saloon entrance

[Backyard storefront reference](https://github.com/RezAIT00/backyard/blob/main/docs/pictures/store_front.jpg) · [Play the experiment](../../../tools/occidental/README.md#entrance-and-hitching-rail)

**New entrance**

![The saloon at street level with a suspended sign and delivery casks](threshold-front.jpg)

**Previous storefront**

![The same furnished saloon from the same position before the entrance changes](frontage-front.jpg)

Both views include the same room, camera, sun and sky. The three returning controls come from the previous storefront capture. All views use reduced texture imports. The fixed scene leaves out the townspeople and most of the neighbouring buildings.

### Up close at the rail

**New near mesh**

![Close view of the bay and its tack](threshold-rail.jpg)

**Previous mesh**

![The original low-poly horse at the rail](threshold-rail-before.jpg)

The near coat has 46,400 triangles, up from 2,900. It uses the same horse, rig and painted texture. The saddle, blanket and bags have their own higher-detail meshes. The silhouette is smoother, but the painted patches on the flank and the solid tail remain visible.

### At the foot of the stairs

**New entrance**

![A closer view of the front steps, handbills and porch](threshold-entry.jpg)

**Previous storefront**

![The steps and doorway before the new study](frontage-entry.jpg)

### Bounce light

Both images use the same new geometry and camera. The first comes from the entrance pass. The second image adds Godot’s signed distance field global illumination (SDFGI). The deeper porch shadow obscures some of the window trim. This is a still comparison. Check for stutter when walking before adopting it.

**Standard lighting**

![New entrance with screen-space bounce](threshold-entry.jpg)

**Experimental lighting**

![New entrance with SDFGI enabled](threshold-bounce.jpg)

<details>
<summary>Compare the side walk</summary>

**New entrance**

![Post detail and scanned plants along the side walk](threshold-side.jpg)

**Previous storefront**

![The same side of the saloon before the new study](frontage-side.jpg)

</details>

## Storefront study

[Backyard reference](https://github.com/RezAIT00/backyard/blob/main/docs/pictures/store_front.jpg) · [Run this study in Godot](../../../tools/occidental/README.md#storefront-realism-study)

### Across the street

**New study**

![The Occidental in daylight with the bar visible through the lower panes](frontage-front.jpg)

**Round 7 settings**

![The same saloon with pale glass and the furnishings hidden](frontage-front-before.jpg)

The camera and sun direction match in each pair. The new views use weathered paint, clearer glass, gold lettering and finer cottonwood leaves. The capture also shows the saloon furnishings and enables local reflection probes hidden in the earlier study. The playable valley already furnished the saloon.

### At the steps

**New study**

![Entry with the tables in shade behind the doors](frontage-entry.jpg)

**Round 7 settings**

![Entry with the room empty](frontage-entry-before.jpg)

### On the side walk

**New study**

![Side windows with gold lettering behind a cottonwood](frontage-side.jpg)

**Round 7 settings**

![Side windows behind the previous trunk and branches](frontage-side-before.jpg)

These fixed views use reduced texture imports and omit people and most neighbouring lots. The straight edges on the stairs, the horses’ angular silhouettes and the empty stretch beyond the boardwalk are still visible at walking height.

## Round 7 · Open country

### Leaving Salt Creek on the East Road

The new camera stands just beyond the last town lots, about 140 metres east of the crossroads. The study shows the same strip of terrain on both sides of the comparison.

**Round 6**

![East Road before the landscape pass](landscape-east-before.jpg)

**Round 7**

![Dry grasses, sagebrush and rocks along the East Road beneath the new ridges](landscape-east.jpg)

### Back on Main Street

**Round 6**

![The low eastern skyline past the horses and covered wagon](road-main.jpg)

**Round 7**

![Eastern ridges framed by the hotel and jail](landscape-main.jpg)

<details>
<summary>Compare the view from the corner and the saloon yard</summary>

**Corner · Round 6**

![The saloon and the old horizon](road-corner.jpg)

**Corner · Round 7**

![The saloon with the new skyline](landscape-corner.jpg)

**Yard · Round 6**

![The yard looking past the trough](road-yard.jpg)

**Yard · Round 7**

![The new ridges beyond the trough and hotel](landscape-yard.jpg)

</details>

The ridges sit beyond the playable ground. The grass and shrubs use the game's existing scans and load with nearby terrain. The fixed study omits much of the town and the valley's usual distant vegetation. These captures use reduced texture imports.

## Round 6 · Wagon tracks

### Looking east from the crossroads

**Round 5**

![The orange dirt road between the saloon and jail](street-main.jpg)

**Round 6**

![Worn wheel lanes and patches of loose soil on Main Street](road-main.jpg)

### A metre above the dirt

**Round 5**

![The original surface at the height of a wagon wheel](road-track-before.jpg)

**Round 6**

![Hoofprints in the dirt between wagon ruts](road-track.jpg)

The wheel marks follow the existing traffic lanes. The hoofprints and stones stay in place as you move. They add surface detail only. Horses and wagons still travel over the same terrain.

<details>
<summary>Compare the corner, the steps and the trough</summary>

**Street corner · Round 5**

![The saloon from across the original road](street-corner.jpg)

**Street corner · Round 6**

![The saloon across the worn road](road-corner.jpg)

**At the steps · Round 5**

![Packed dirt leading to the saloon steps](street-entry.jpg)

**At the steps · Round 6**

![Gravel on the shoulder alongside the approach to the steps](road-entry.jpg)

**At the trough · Round 5**

![The original surface by the trough](street-yard.jpg)

**At the trough · Round 6**

![Dirt and gravel between the trough and the street](road-yard.jpg)

</details>

## Round 5 · Main Street

![Three horses at the rail outside the New Occidental with the hotel beyond](street-corner.jpg)

### At the hitching rail

Watch the three horses shift their weight and move their heads. The reins follow the bits. This four-second excerpt plays at 10 fps.

![Godot capture beside the hitching rail](street-rail.gif)

### Looking east

The hotel stands beyond the cottonwood on the left. The stone wall on the right belongs to the jail.

![Main Street from the crossroads, with horses and wagons on the road](street-main.jpg)

### The saloon yard

![View past the trough toward the barrels, kegs and wagons](street-yard.jpg)

### At the steps

**Before** · Round 4

![Steps and boardwalk beneath the cottonwoods](grove-entry.jpg)

**After** · Round 5

![A horse at the rail beside the clear approach to the door](street-entry.jpg)

<details>
<summary>Compare the street corner, road and yard with the same cameras</summary>

**Corner before**

![The stand-alone saloon](grove-corner.jpg)

**Corner after**

![The saloon with its neighbours and horses](street-corner.jpg)

**Road before**

![The street looking east without the neighbouring buildings or traffic](street-main-before.jpg)

**Road after**

![The same road with the hotel, jail, horses and wagons](street-main.jpg)

**Yard before**

![The yard without the street props](street-yard-before.jpg)

**Yard after**

![The drinking trough in front of the boardwalk and the freight beyond](street-yard.jpg)

</details>

The full game already has the hotel, jail, horses and street freight. The new playable changes are a plank bench, a fire barrel with a pail, a broom and individual coats and idle timing for the three horses at the saloon. Compare `python3 tools/occidental/lab.py play grove` with `python3 tools/occidental/lab.py play street`.

The fixed study uses the game's lots and street layout. It omits people, interiors and the rest of town. Some preview textures were limited to 512 pixels. The corner and entrance “before” frames match the published Round 4 views.

## Round 4 · Cottonwoods and wind

Two cottonwoods frame the saloon. Look for the shade on the side walk, bunchgrass around the posts and dust blowing across the road. The red siding has a little chalking and grime.

![Cottonwoods framing the New Occidental, with a clear approach to the stairs](grove-corner.jpg)

### Four seconds on the corner

The camera and sun stay fixed. Watch the leaves and the moving patches of light on the wall to the left of the door.

![A breeze moving the cottonwoods and their shadows on the saloon](grove-wind.gif)

### At walking height

**Before** · Round 3 daylight

![The original approach to the saloon under Round 3 daylight](light-entry-trial.jpg)

**After** · Round 4 under the same sun

![Bunchgrass and shade beside the stairs, leaving the walkway clear](grove-entry.jpg)

### Across the street

**Before** · Round 3 daylight

![The street before planting](light-corner-trial.jpg)

**After** · Round 4

![Matching camera with the new cottonwoods and roadside details](grove-corner.jpg)

Both new control captures matched the Round 3 frames exactly. The smaller exterior scene omits the street props, people, furnishings and interior lighting. Some preview textures were limited to 512 pixels. The loop uses 40 frames from Godot and plays at 10 fps.

Run `python3 tools/occidental/lab.py play grove` to see the corner in the valley, or `python3 tools/occidental/lab.py play light` to compare. The live scene checks both tree sites against the town's paths and props.

## Round 3 · Saloon daylight

The valley builder placed the New Occidental on its Salt Creek lot. Both shots keep the ground and wood from the first two rounds. The sun stays in the same position.

### From the street

**Before** · Fixed daylight

![The saloon from the street under the original study light](light-corner-control.jpg)

**After** · Softer sunlight, a warmer haze and a small lift in exposure

![The same view of the saloon with the daylight trial](light-corner-trial.jpg)

### At the steps

**Before**

![Original shade under the balcony and on the entry steps](light-entry-control.jpg)

**After** · Look at the shadow edges on the boards and the shade at the foot of the stairs.

![The same entrance with contact shading and indirect light](light-entry-trial.jpg)

These exterior studies use the game’s sky shader and distant ridges. Furnishings, lamps and reflection probes are off. Some textures were limited to 512 pixels for the preview. Screen-space indirect light uses only what the camera sees.

To compare in the full valley, run `python3 tools/occidental/lab.py play porch` and then `python3 tools/occidental/lab.py play light`. The valley already has a moving sun and indirect light, so the change can look different in play.

## Round 1 · Ground

**Before** · Original dirt beside the boardwalk

![Original dirt alongside the posts](ground-verge-before.jpg)

**After** · Coarser soil, scattered stones and dry grass around the posts

![Ground trial with dry grass and small stones at the edge of the walk](ground-verge-after.jpg)

<details>
<summary>See the stairs before and after the ground pass</summary>

**Before**

![Bare ground at the steps](ground-steps-before.jpg)

**After**

![The approach to the steps stays clear](ground-steps-after.jpg)

</details>

## Round 2 · Wood

Both views keep the improved ground. This round uses higher-resolution wood textures in both captures.

**Before** · Original steps and decking

![Original stairs with the improved ground](wood-steps-before.jpg)

**After** · Scanned pine, worn treads and a shadow under each projecting edge

![Weathered pine steps with recessed risers](wood-steps-after.jpg)

<details>
<summary>See the boardwalk before and after the wood pass</summary>

**Before**

![Original planks and posts](wood-verge-before.jpg)

**After**

![Scanned wood on the planks and posts](wood-verge-after.jpg)

</details>
