# Blind critic: covered wagon, X vs Y (2026-12-21)

(Blind: X is the new cover, Y the old. X = `../wagon_*_after.jpg` and `X_stand_*.jpg`, Y = `../wagon_*_before.jpg`. The stand views here were rendered before the fixes made after this round: more light through the cloth, uneven gathers, softer patches, slimmer bows, the brake.)

## 1. Canvas cover, per view

- **Golden, sun behind (valley):** X better. X has bow ridges, a puckered front, dun colour, a patch. Y reads as a stained plaster tube: a repeating blotch tile with a hard grey rim at the front bow.
- **Noon side (valley):** X better. X is dirty cream with gathered ends and a patch. Y is near bone white with a wallpaper-like repeat of stains and no fold at all.
- **Inside, golden:** X better. X has a slight sag between bows, a stitched seam and a gathered rear end. Y looks like stained wallpaper in a tunnel. **Neither glows with light coming through.**

On the X-only stand views, the cover reads as one taut, inflated loaf: no sag between bows, no hem, no tie-downs.

## 2. X: the five biggest remaining differences

1. **No light through the cloth** (X_wagon_golden_inside, X_stand_inside_side_sun; X_wagon_golden_backlit). With the sun behind, real duck glows warm amber, with the bows and seams showing as dark bands. Here the inside is murky grey-brown and the sunward wall is barely brighter. Likely cause: the cloth is opaque, with no transmission term or with the shadow mask applied to the back face. Cheapest fix: a thin-surface translucency (backlight/transmission ~0.3–0.5, tinted warm) on the cover's material.
2. **A taut, inflated shell with no sag between bows** (X_wagon_noon_side, X_stand_noon_side). Real covers hang in scallops between bows and wrinkle along the top. Cause: the mesh is a smooth surface swept over the bows. Cheapest fix: pull vertices midway between bows inward 2–4 cm, plus a few long diagonal wrinkle normals.
3. **No hem, ties or drawn rope where the cloth meets the box** (all side views). The cover just stops at the box top. Real covers lap over the sideboards and are tied to staples every 1–2 ft, with a visible thick doubled hem. Cause: missing geometry. Cheapest fix: a 3–4 cm hem strip lapping 10 cm over the box, a darker roped edge and small tie loops at each stake.
4. **The gathered ends are a regular sawtooth** (X_wagon_golden_inside, the rear opening; X_stand_backlit). They read as a cog or spiky crown, not as cloth drawn up on a rope. Cheapest fix: randomise the pucker spacing and depth, round the tips and let a rope loop show.
5. **Patch and dust read as decals and tiles** (X_wagon_noon_side: the square patch with hard edges, plus a faint checkerboard in the lower half). Road dust should be a soft ochre gradient on the bottom third, darker at the hem and splashed behind the wheels. Cheapest fix: a vertex-colour or world-height dust gradient, and a patch with stitched, slightly raised, irregular edges.

## 3. Box, wheels and running gear

The wheels are good. There are dished-looking spokes, iron tyres, a smaller front pair and dark weathered wood. Wrong for the period:
- The bows are thick, near-black square sections. Real ones were slim bent hickory, about 2" wide, and paler.
- The bed has no flare: it is a plain deep box with no seat, no brake lever or brake shoes on the rear wheels, no jockey or feed box, and no tar bucket or water keg hung on the sides. Brakes and the seat are what a player reads first.
- Inside, the bed looks over-long, about seven bows deep.
- The tongue has no doubletree or neck yoke.
- In the valley, the horses stand beside the wagon in saddles, not in harness on the tongue.
- The box is nearly uniform dark brown. Painted Schuttler or Studebaker boxes were blue-green or red with lettering, faded.

## 4. Verdict on X's cover

**CLOSE**
