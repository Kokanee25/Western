# Salt Creek · Surfaces 1

Six texture maps and six review sheets. Godot 4.7.2 rendered the existing Salt Creek buildings and the game's detailed horse mesh for these sheets. No game files, geometry, UVs or lighting settings have been changed in this branch. The textures are ready to assign. Checking out the branch alone leaves the game as it was.

## Review

The six sheets contain 117 views. Each row holds the camera fixed from left to right. The columns show noon, late afternoon and overcast daylight. The distance is measured from the lens to the detail in focus. For horses, 1 m frames the face, 3 m shows the near side and 10 m uses a longer lens to check the markings at a distance. The building sheets separate wall wear from ground contact. In the lower group the 1 m row shows a post foot and the 3 m and 10 m rows show the stairs. The separate post sheet shows wear at hand height.

[Saloon](#saloon) · [Hotel](#hotel) · [General store](#general-store) · [Porch posts](#porch-posts) · [Sorrel and buckskin](#sorrel-and-buckskin) · [Dapple grey and pinto](#dapple-grey-and-pinto)

### Saloon

[![Saloon in three lighting conditions from 1, 3 and 10 metres](./saloon.jpg)](./saloon.jpg)

[Open full size](./saloon.jpg) · [Back to review](#review)

### Hotel

[![Hotel in three lighting conditions from 1, 3 and 10 metres](./hotel.jpg)](./hotel.jpg)

[Open full size](./hotel.jpg) · [Back to review](#review)

### General store

[![General store in three lighting conditions from 1, 3 and 10 metres](./store.jpg)](./store.jpg)

[Open full size](./store.jpg) · [Back to review](#review)

### Porch posts

[![Porch posts in three lighting conditions from 1, 3 and 10 metres](./posts.jpg)](./posts.jpg)

[Open full size](./posts.jpg) · [Back to review](#review)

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

The reference images are linked only. No photograph was used as a background or pasted onto the buildings.

## Building textures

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

The study used the game’s existing saloon B, hotel, general store, boardwalks, terrain and untacked horse. Only material bindings and capture settings were temporary. The shots use a fixed exposure and AgX with sky fill in the porch shade. The sun sits about 67° above the horizon at noon and 20° in late afternoon. The overcast setup uses a weak directional light and stronger ambient fill. AgX exposure stays at 1.16. Wood uses roughness 0.84 and the horse coats use 0.73. The sheets record material checks under controlled lighting. Each 528 × 404 source frame is reduced to 250 × 191 on the sheet. Interior furnishings are hidden in the building study.
