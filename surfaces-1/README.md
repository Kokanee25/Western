# Salt Creek · Surfaces 1

## Saloon window bay

[Open the glass and lighting comparison](./saloon.jpg) · [Earlier timber comparison](https://github.com/Kokanee25/Western/blob/554b5f2b2e0857677fe7dea623ac4c9793ced741/surfaces-1/saloon.jpg) · [Texture layout](#saloon-map-layout) · [Other surfaces](#review)

Each pair shows the same window. The left frame comes from the scanned timber study. The right frame changes the four panes and the lighting. The geometry, timber textures, lens, sun direction and AgX exposure of 1.16 match. The two changes are shown together.

[![Previous and revised saloon glass at noon, in late afternoon and under overcast skies](./saloon.jpg)](./saloon.jpg)

The first pair is a detail from the 3 m noon view. Nine full pairs follow, grouped by distance. At 3 m, look for the porch post in the reflection and the stair treads behind it. At 1 m, check the lower edge of the pane and the grain below the sill. The 10 m view uses a 23° vertical field of view to keep the window in frame. Each Godot 4.7.2 source frame is 636 × 452.

### What changed

* **Glass.** A mirror camera behind the window captures the existing porch and ground separately for each view and time of day. A transparent background lets the glass reflect sky colour and cloud variation from the project's [sky texture](../assets/textures/sky/sky_away.jpg). The interior comes from the main camera. Fine ripples disturb the reflection, and dust softens the edges.
* **Light.** Less uniform ambient light reaches the room. Two broad spotlights approximate cool sky fill and warm ground bounce on the porch. Only this window uses the new glass. The light also reaches nearby surfaces.
* **Scope.** This is a texture study. The material, mirror camera and light settings were temporary. The game does not automatically use them. The updated files are the saloon sheet, the packed texture and this README. The glass data uses a previously empty channel. The wood maps match the earlier version byte for byte.

### Capture settings

| Setting | Noon | Late afternoon | Overcast |
| --- | ---: | ---: | ---: |
| Sun energy | 3.48 | 2.88 | 0.22 |
| Sun colour | #FFF9ED | #FFD7AA | #F3F6FC |
| Shadow opacity | 0.986 | 0.984 | 0.38 |
| Ambient energy | 0.182 | 0.135 | 0.32 |
| Ambient colour | #C6D8F4 | #C7D5F0 | #E0E9F6 |
| Sky fill energy | 4.1 | 2.3 | 6.4 |
| Sky fill colour | #CDDFFC | #D1DFFB | #EDF5FF |
| Bounce energy | 2.05 | 1.55 | 1.85 |
| Bounce colour | #FFCC93 | #FFBB7F | #E6D6C2 |

The sky fill sits at (11.6, 4.17, −6.9) and aims at (11.4, 2.20, −10.12) with a 65° angle and 5.6 m range. The bounce sits at (12.1, 1.28, −7.6) and aims at (11.4, 2.38, −10.12) with a 68° angle and 4.5 m range. Both use spot attenuation 1.25 and specular 0.12 with shadows off. The mirror camera uses a 2.92 m high off-axis frustum at the glass. Reflections use a separate linear capture at 0.25 exposure with a matching factor of four on playback. The mirror plane sits midway between the two sashes at Z = −10.121 m.

## Saloon map layout

[Saloon bay](./saloon-bay.png) is one 832 × 8064 lossless RGB texture. It contains three matching 832 × 2688 panels. Split the panels before generating mipmaps or sample the atlas with separate colour and data reads. Treat pixel ranges as inclusive and count from the upper left.

| File rows | Contents | Import |
| --- | --- | --- |
| 0–2687 | Base colour | sRGB |
| 2688–5375 | Tangent-space normal, positive green points up | Linear OpenGL normal |
| 5376–8063 | Red holds ambient occlusion, green holds roughness, blue holds the glass maps below | Linear data, nonmetal |

Set the import size limit to at least 8192 or leave it unlimited. Use the same local coordinates for all three wood panels. For the glass, use the separate layout below. Each rectangle has three pixels of edge padding on all sides. Sample from the centre of the fourth pixel to the centre of the fourth pixel from the end. Keep vertical wood upright and run horizontal grain across the sill and head.

| Local rows | Columns | Assignment on the existing saloon |
| --- | --- | --- |
| 0–1919 | 0–383 | Three 128 px strips for front boards c28–c30. The bottom is deck level and the top is 3.685 m above the deck. |
| 0–1919 | 384–703 | Four 80 px faces of street post 3, in +Z, +X, −Z, −X order. Map across the full 4.385 m post from its foot. |
| 0–1919 | 704–831 | Two 64 px strips for the jambs of window 808_154 and the vertical sash members. |
| 1920–2239 | 0–767 | Six 128 px strips for c31–c36, deck to 60 cm. |
| 2240–2559 | 0–383 | Three 128 px strips for c37–c39, deck to 60 cm. |
| 2240–2559 | 384–767 | Three 128 px strips cycled across c31–c39 above the window. |
| 2560–2623 | 0–831 | Sill |
| 2624–2687 | 0–831 | Window head and horizontal sash members |

The [Poly Haven Rough Wood scan](https://polyhaven.com/a/rough_wood) is CC0. The bake uses the 1K diffuse, OpenGL normal, roughness, AO and displacement maps with the same grain placement. The height information shapes surface normals and wear only. Dirt thins out within the first 40 cm, paint loss increases around hand height and runoff follows the sill ends. Ambient occlusion follows cracks and joints. The directional light and porch shade are evaluated by Godot.

### Glass maps

Read only the **blue channel** of the bottom panel as linear data. These are the absolute file rows. Each band is 832 × 672 and holds four tiles, 416 × 336 each, arranged as the panes appear from the street. The top row is the upper sash. In each row the tile on the right corresponds to pane0_0 and the tile on the left to pane1_0. Leave a 1.5 pixel inset to prevent bleeding between panes.

| File rows | Glass data |
| --- | --- |
| 5376–6047 | Horizontal slope |
| 6048–6719 | Vertical slope |
| 6720–7391 | Dust coverage and fine streaks |
| 7392–8063 | Light reaching the pane near the frame. White is open. |

For each slope, subtract 0.5 from the normalized sample and divide by 12. Blend 82% toward a five-tap horizontal average with taps spaced 1.75 pixels apart, then multiply by 0.18. Use a normal-incidence reflectance of 0.078, increasing toward grazing angles. The capture uses a 1.14 reflection gain and linear transmission multipliers of (0.385, 0.47, 0.455). Increase blur toward the dusty perimeter and multiply by the last band's light mask. The reflection changes with the camera and is not stored in the wood colour.

The folder contains seven texture files and five review sheets. Material assignments were temporary for the captures. Checking out this branch leaves the game unchanged. The original [saloon study](https://github.com/Kokanee25/Western/blob/16cb7cab19faec1c713af0e55bf34ad7771b4079/surfaces-1/saloon.jpg) and [three-building post study](https://github.com/Kokanee25/Western/blob/16cb7cab19faec1c713af0e55bf34ad7771b4079/surfaces-1/posts.jpg) remain available at the earlier commit.

## Review

The hotel, store and horse sheets use three columns for noon, late afternoon and overcast daylight. For horses, 1 m frames the face, 3 m shows the near side and 10 m uses a longer lens to check the markings. For buildings, the lower group shows a post foot at 1 m and stairs at 3 and 10 m.

[Window bay](#saloon-window-bay) · [Hotel](#hotel) · [General store](#general-store) · [Sorrel and buckskin](#sorrel-and-buckskin) · [Dapple grey and pinto](#dapple-grey-and-pinto)

### Hotel

[![Hotel in three lighting conditions from 1, 3 and 10 metres](./hotel.jpg)](./hotel.jpg)

[Open full size](./hotel.jpg) · [Back to review](#review)

### General store

[![General store in three lighting conditions from 1, 3 and 10 metres](./store.jpg)](./store.jpg)

[Open full size](./store.jpg) · [Back to review](#review)

### Sorrel and buckskin

[![Sorrel and buckskin in three lighting conditions from 1, 3 and 10 metres](./coats-01.jpg)](./coats-01.jpg)

[Open full size](./coats-01.jpg) · [Back to review](#review)

### Dapple grey and pinto

[![Dapple grey and pinto in three lighting conditions from 1, 3 and 10 metres](./coats-02.jpg)](./coats-02.jpg)

[Open full size](./coats-02.jpg) · [Back to review](#review)

## Photographic checks

The references are photographs of surviving 1880s buildings. The present-day wear is an upper limit for a working town.

* At [Bodie’s 1882 church](https://www.bodie.com/history/structures/methodist-church/), the [sunlit wall](https://commons.wikimedia.org/wiki/File:Bodie_CA_-_church.jpg) has pale board lips, darker seams and uneven colour even along the same course. In the [front view](https://commons.wikimedia.org/wiki/File:Church_in_Bodie,_CA.jpg) the lowest stair edges are lighter than the risers. The Salt Creek boards retain more paint and the stair edges have less contrast. Wear follows the grain and concentrates along edges and at hand height.
* The [window detail at Bodie](https://commons.wikimedia.org/wiki/File:Bodie_-_Church_window.JPG) shows a pale projecting sill over dark, warm boards. The runoff texture breaks into individual trails below the two ends of a sill.
* At the [1880s commercial building in Fairbank, Arizona](https://commons.wikimedia.org/wiki/File:Commercial_Building_Fairbank_Historic_Townsite_Arizona_2014.JPG), sun catches the post faces while the recesses keep their colour. Compare the left storefront and the foot of the porch supports. The Salt Creek porch shade is lighter than the deep doorways in Fairbank so the grain and chips stay visible.

The reference photographs do not appear on the buildings.

## Original building textures

Both building atlases are 832 pixels wide. Pixel rows below are inclusive, counted from the top. Read RGB as sRGB base colour and alpha as linear coverage. Sample inside each strip, clamping to its bounds. Use separate crops or padded mipmaps when filtering at distance.

### [siding.png](siding.png) · 832 × 7680 RGB

| Finish | Sheltered rows | Sun-faded rows |
| --- | ---: | ---: |
| Saloon · iron red | 0–1279 | 1280–2559 |
| Hotel · ivory | 2560–3839 | 3840–5119 |
| Store · buff | 5120–6399 | 6400–7679 |

Each panel covers 4 m of wall height above the boardwalk, with its foot at the bottom of the panel. In the saloon, divide the width into ten equal strips and fit one strip across each vertical plank. For the other two façades each 32-pixel row covers one 10 cm clapboard. Vary the horizontal start along each course, repeating over 2.6 m. The rubbed area is centred near 1.05 m above the deck. Keep that height consistent across different plank lengths.

Blend the two versions according to how much sun a face receives over time. Favour the sheltered copy under the balcony and the faded copy on exposed upper and south-facing boards. Keep this mix fixed as the lighting changes. The study uses roughly 14% of the faded finish at the foot of each wall, 55% at 1.8 m and 98% above 4.5 m. The change is strongest on the saloon red and most subtle on the hotel ivory.

### [timber.png](timber.png) · 832 × 6144 RGBA

| Rows | Use |
| --- | --- |
| 0–3199 | 26 tall post faces in two rows of thirteen. Each strip is 64 × 1600. Saloon 0–9, hotel 10–18, store 19–25. |
| 3200–4799 | Short supports in four rows of thirteen. Each strip is 64 × 400. Saloon 0–20, store 21–44. Seven spares. |
| 4800–5311 | Four 128-pixel strips of bare wood for steps, risers and deck boards. Run the grain along the board. |
| 5312–5535 | Dust, dried splash and specks. Repeat every 1.6 m along the surface. |
| 5536–5951 | Four 208 × 416 runoff patches. Place the top at the underside of the sill and centre each patch on a sill end. |
| 5952–6143 | Three 64-pixel trim strips in saloon, hotel and store order. The green store trim also covers the panels below the display windows. |

Count post slots across, then down from zero within each group. Fit the strip across the face. Read up from the foot at 360 pixels per metre, cropping at the top. Keep each slot with its own post. The timber changes from bare wood near the base to broken paint above, with wear at reaching height relative to each walk.

Use the splash and runoff strips as colour overlays on opaque wood. At ground or walk level, start at row 5535 and move up to row 5312 at 40 cm. Leave everything higher clear of splash. On the stairs, measure from local grade across the whole flight to avoid a new dirt band at every tread. The sill trails are independent of the splash band. One patch is 52 cm wide and 1.04 m tall. Use the runoff alpha to darken the underlying grain, keeping the ends of the trails soft.

The wood grain uses the existing ambientCG CC0 scans Wood014, Wood048, Wood059 and Wood087 from the project’s [scan library](../assets/textures/scans/). The finish, wear, runoff and ground-contact patterns are baked into the maps.

## Horse coats

Use one square 832 × 832 sRGB colour map on the existing `coat` surface of [horse.glb](../assets/creatures/horse/horse.glb), UV set 0, scale 1, offset 0. These maps follow the 2,900-triangle near mesh. The far mesh has its own UV layout. Leave its map and all tack alone. The base coat detail comes from the project’s [horse_coat.png](../assets/creatures/horse/horse_coat.png). The markings follow the horse in its rest pose. Each UV island has colour padding at the edges.

At 1 m a few thin seams are visible around the ears and muzzle. All three distances use the same detailed mesh, so the 10 m images show how the markings read at distance without a mesh change.

| Texture | Markings |
| --- | --- |
| [Sorrel](sorrel.png) | Flaxen mane and tail, broad blaze and four white socks of uneven height |
| [Buckskin](buckskin.png) | Black points, star, narrow stripe, snip and one hind sock |
| [Dapple grey](dapple.png) | Dark legs, lighter dapples, narrow blaze and three socks |
| [Dark pinto](pinto.png) | Irregular white patches, broad blaze and high white legs |

## Capture conditions

The study used the game’s existing saloon B, hotel, general store, boardwalks, terrain and untacked horse. Only material bindings and capture settings were temporary. The shots use a fixed exposure and AgX with sky fill in the porch shade. The sun sits about 67° above the horizon at noon and 20° in late afternoon. The overcast setup uses a weak directional light and stronger ambient fill. AgX exposure stays at 1.16. The previous wood finish uses roughness 0.84. The window study varies roughness per texel and the horse coats use 0.73. The sheets record material checks under controlled lighting. On the original sheets each 528 × 404 source frame is reduced to 250 × 191 on the sheet. Interior furnishings are hidden in the building study.
