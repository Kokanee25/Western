# Blind critic: period grade, round 2 (2026-12-08)

References: the 13 look-bible images (Bierstadt, Remington day and night, Russell, O'Sullivan, Watkins, Jackson, the Trinidad saloon photo, a tintype).
Renders: four views, each as now, A (`_remington`), B (`_albumen`), C (`_bierstadt`). Measurements are on the 960x540 JPEGs (luma percentiles, mean colour of the darkest 10% and brightest 2%, mean saturation).

Crop strips in this folder (left to right: now, A, B, C):
`crop_street_sky.jpg`, `crop_church_left.jpg`, `crop_man_face.jpg`, `crop_bar_shadows.jpg`.

## Headline

The three grades differ from now and from each other only slightly. The biggest gaps to the references are the same in all four versions: **the interiors are extremely saturated orange-red, with red-black shadows** (mean saturation 0.84-0.91 against 0.15-0.53 in the references), and **the street's shadows are near black and brown** where the painters' are lifted and cool. No grade fixes either.

| | Saturation, bar room / man / street / church | Darkest 10% (RGB) bar room | Brightest 2% (RGB) church |
|---|---|---|---|
| now | 0.91 / 0.90 / 0.37 / 0.25 | 0.09 0.01 0.00 | 0.97 0.97 0.93 |
| A | 0.86 / 0.84 / 0.34 / 0.32 | 0.10 0.03 0.01 | 0.95 0.94 0.88 |
| B | 0.72 / 0.70 / 0.23 / 0.23 | 0.11 0.04 0.02 | 0.87 0.86 0.83 |
| C | 0.89 / 0.87 / 0.39 / 0.41 | 0.10 0.02 0.01 | 0.97 0.94 0.77 |
| References | 0.15-0.53 (paintings) | Russell poker 0.30 0.22 0.16; Remington waterhole 0.33 0.31 0.29 | Bierstadt 0.88 0.84 0.61; tintype 0.99 0.94 0.80 |

## A (Remington): five biggest differences from the references

1. **Interior shadows are red-black, not brown or cool** (bar room night, man close). Remington's and Russell's shadows are lifted, earthy or blue-green; here they sit at RGB ~0.10/0.03/0.01. A lifts them a hair over now; it reads the same.
2. **Interior palette is one orange-red** (bar room night, man close): walls, floor, posts, bottles and skin all the same hue, saturation 0.84-0.86. The references never push one hue that hard, even by lamplight.
3. **Street shadows are near black and brown, not violet-blue** (street golden): Remington's waterhole shadows are a lifted blue-violet in a pale field; under the saloon facade A's are almost crushed (2.5% of pixels at black).
4. **Sky is a saturated screen blue** (street golden), not the pale, warm, slightly greyed sky of the paintings. A softens it slightly at the horizon, which helps.
5. **Church is flat, bright and even** (church nave): no light pool and no dark side; pale mint pews on cream walls. A adds a little warmth to the walls, the best of the four here, but the room still has no shape.

Skin (man close): warm, orange-lit, plausible; slightly less red than now.

## B (albumen): five biggest differences

1. **Grey wash on the street sky** (street golden, `crop_street_sky.jpg`, third panel): the blue goes to flat grey with no warmth at the sun. This reads as a faded screen, not an albumen print; albumen's tone is warm brown-cream, not grey.
2. **Milky church** (church nave, `crop_church_left.jpg`): highlights capped at ~0.87 and lifted shadows leave the nave grey-cream and hazy. The worst of the four for a grey wash here.
3. **Interiors come closest to the references' restraint** (bar room night, man close): saturation drops to ~0.70, the shadows gain some brown, and the orange is less of a filter. Still far more saturated than any reference.
4. **Highlights are dull** (all views): the brightest 2% top out at 0.81-0.87, so lamp flames and windows lose sparkle. The Trinidad saloon photo and Watkins keep bright, clean whites beside deep blacks; B compresses both ends.
5. **Fewer tones** (unique colours down about 30% in every view): no visible banding in the crops, but the grade is thinning the tonal range; watch for posterising in the sky.

Skin (man close): the least orange and most natural of the four; nearest the tintype's warm-neutral.

## C (Bierstadt): five biggest differences

1. **The street gains a golden horizon** (street golden): a warm yellow glow at the sun under a softer sky, the nearest of the four to Bierstadt's sunset. Shadows stay near black and brown (3.3% at black), however, where Bierstadt's are lifted and olive.
2. **Yellow film in the church** (church nave, `crop_church_left.jpg`, fourth panel): the left wall and windows go butter-yellow (highlight blue channel 0.77). It reads as a warm filter laid over a flat room more than as light coming in.
3. **Interiors stay hyper-saturated orange** (bar room night, man close: 0.87-0.89), barely changed from now: the single-colour cast remains.
4. **Highlights warm and shadows stay red-black** (all interiors): the split-tone pushes the warm end without cooling the shadows, so there is no colour separation between light and shade. Every reference has that separation.
5. **Sky still a screen blue overhead** (street golden): only the horizon changes.

Skin (man close): as now, orange-red.

## Faults flagged

| Fault | Where |
|---|---|
| Milky haze or grey wash | B street sky (strong); B church (strong); now and A church (mild, a flat cream-white room) |
| Grey or white light shafts | church nave, all versions: a faint grey-white translucent band crosses the front pews on the left (`crop_church_left.jpg`) |
| Flat, even light | church nave, all versions |
| Single-colour (orange) filter | bar room night and man close, all versions (now and C worst, B least); C church (yellow) |
| Posterising | none visible; B loses ~30% of tones: a risk |
| Teal and orange | mild on the street, all versions: blue sky over orange-red facade and lamplit windows; C pushes it most |
| Crushed blacks | street golden under the facade: now 4.0%, C 3.3%, A 2.5%, B 0.2% of pixels at black; red-black interior shadows (not clipped) |
| Clipped whites | none (no pixels clipped); church windows close to it in now and C |

## Ranking (1 = closest to the references)

| View | now | A Remington | B albumen | C Bierstadt |
|---|---|---|---|---|
| street golden | 3 | 2 | 4 | 1 |
| bar room night | 4 | 2 | 1 | 3 |
| man close | 4 | 2 | 1 | 3 |
| church nave | 2 | 1 | 4 | 3 |
| **Overall** | **4** | **1** | **2** | **3** |

I'd pick **A (Remington)**: it is never the worst in any view, it warms the light and softens the sky and saturation without adding a wash or a filter, and it keeps the contrast the paintings and photographs have. B is better on the interiors and skin, but its grey sky and milky church are faults the references never show; the real gap (red-black, over-saturated interiors and black street shadows) is beyond any of these grades and needs fixing in the lighting and materials.
