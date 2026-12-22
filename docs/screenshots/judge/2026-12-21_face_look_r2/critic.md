# Blind critic: 2026-12-21_face_look_r2 (A against B)

Judged from the 12 pairs in `build/critic_r2/pairs/` (they are 960x540, not 1280x720) and the five references.
Crops are in `critic/` (A left, B right). Numbers are mean RGB of the stated box in full-frame pixels.

## 1. Verdict

**A, narrowly.** The two are nearly the same skin: mean absolute difference per frame is 0.02 to 0.6 levels
(out of 765) in every frame but the three very close shots (03: 4.2, 09: 10.5, 11: 2.9) and the two-lamp night
close-up (08: 1.1), and at conversation distance and 3 m (04, 05, 12) nothing can be seen (0.02 to 0.13). Where they
part, they part on two things. B breaks the cheek sheen into finer, drier, more pore-like glints than A's streaky
bands, which is a real gain close up (crops 2, 9, 10). But B pushes the shadow edge into saturated crimson under the
warm lamps: a red streak running from the inner eye down the side of the nose in 08 that reads as blood or a wet
tear track at close range (crop 5), a hard red band in the nostril crease at 0.5 m (crop 1), and a thin
red-orange line along the hat-brim shadow at noon (crop 8). B's forehead and nose ridge are also lumpier
(crop 4). A face with a red streak down it fails the look bible more badly than a cheek that is a little too
glossy, so A is the more real of the two, by a small margin that shows only within about 1 m and mostly under
lamplight.

## 2. Per item

**Terminator and shadow: A.** Crimson pixels (R ≥ 50 and R > 2.2×G and 2.2×B) per frame, A against B: 08
596 against 1147, 09 8173 against 13298, 10 26 against 218; the other frames are within 10%. In 08 the streak
box (485,260)-(507,326) is A 75.7/39.0/26.9, B 109.6/55.0/37.9: B is 45% brighter there at the same red-to-green
ratio of about 2:1, so the red edge, which is dark and reads as shadow in A, becomes a lit crimson stripe in B
(crop 5). 09's nose side (720,370)-(760,450): A 86.9/46.9/31.3, B 123.1/65.8/45.6, the same story (crop 1).
At noon, B draws a red-orange line along the brim's shadow edge across the brow that A does not (crop 8). A is
not clean either: its nostril crease and nose side are still crimson (R/G ≈ 1.9 to 2.1), only darker. In the
doorway light and the lamp light, the shadow colour is umber in both: 03 shadow cheek hue 16°, saturation 0.68;
07 shadow jaw hue 15 to 16°, saturation 0.6, identical in A and B. Under the noon hat brim both go mauve-grey:
10 hat-shadow cheek 58/38/35 (hue 8°, saturation 0.40, blue ≈ green), 11 under the eye 34/25/23 (hue 10°,
saturation 0.32), identical in A and B (crops 3, 8). Neither keeps the umber there.

**Sheen and highlights: B.** In 03 the lower cheek of A carries its specular in flowing, streaked bands that
read slightly oily or wet; B's is broken into pore-scale flecks that read drier (crop 10). Under the eye in 01, A
has more bright glints (122 pixels more than 18 levels above the local blur, against B's 91) and the patch
reads as a wet sparkle; B's is duller and better (crop 9). 02 and 11 are effectively the same (149 against 168,
209 against 217; crops 3, 7). Lit skin is gold in both (09 lit cheek hue 40°, A 225/193/129, B 226/195/131); B
runs 1 to 5% brighter on lit skin throughout (03 cheek 106.0 against 111.2 grey), which is not a fault in itself.
Neither has a true T-zone: the nose tip in 11 is glossy in both (full frame), but the
cheeks under the eye are about as shiny as the nose.

**Pores and normal detail close up: split, slight edge to B on the cheek, A on the forehead.** B has more
high-frequency detail (03 cheek box high-frequency std 12.2 in A, 14.0 in B; 09 face 4.35 against 5.08). On the
cheek that reads as finer, more skin-like grain (crop 10). On the broad planes it reads as a lumpy, rippled
surface: B's forehead in 09 is an orange-peel of soft bumps, A's is smoother (crop 4), and B's lit nose ridge
in 09 is smeared into vertical ripples (crop 1). In both, the under-eye and cheek texture is a crackle, like a
glazed pot or crinkled foil, more than pores and fine lines (crops 2, 10).

**Artefacts: A.** B's crimson streak in 08 (crop 5) is the worst artefact of either version. Shared by both,
and not a difference: the hair is a hard-edged cap with a square notch at the hairline and a red fringe where
it meets the forehead (crops 4, 6, 7); the eye whites in the doorway and sun close-ups are pinkish at the inner
corners (crops 2, 3).

**Distance: a draw.** At conversation distance and 3 m (04, 05, 12) the frames differ by 0.02 to 0.13 levels
on average, with at most 101 pixels over 30; no difference is visible. At 0.85 m in the doorway and night light
(01, 02, 06, 07) the difference is 0.4 to 0.6 and invisible without a crop. It shows in 08 at 0.85 m under the
two lamps (B's red streak is plain at full frame) and in the 0.5 m eye shots.

## 3. What the better one (A) still needs

1. **Take the crimson out of the terminator.** The light-to-shadow edge under warm lamps (nose side, nostril
   crease, eye socket in 08 and 09) runs at R/G ≈ 2:1, saturation above 0.6. It should fall off into a warm
   brown (R/G nearer 1.5, the 03 umber at hue 16°) with a soft band, not a red line; at most a faint warmth at
   the very edge.
2. **Keep shadows umber under daylight.** Under the hat brim at noon and in the afternoon the skin goes
   mauve-grey (hue 8 to 10°, blue equal to green, saturation 0.32 to 0.40). Lift it toward brown-umber (blue
   clearly below green) so the shaded face matches the doorway and lamp shadows.
3. **Break the cheek sheen into pores, and give it a T-zone.** A's cheek specular flows in streaky bands and
   sparkles under the eye like wet skin (crops 9, 10); B's finer, drier break-up is the better one to take.
   Keep the nose and forehead a little oilier and the cheeks and under-eyes drier.
4. **Replace the crackle with skin.** Under the eye and across the cheek the detail reads as crinkled foil or a
   glazed crackle (crops 2, 10). It wants pores and fine creases at a smaller scale and lower contrast, and the
   broad planes (forehead, nose ridge) must stay smooth rather than rippled (do not take B's lumpier forehead).
5. **Fix the hairline.** Not the skin, but it breaks every hat-off frame: a hard cap edge with a square notch
   and a red fringe at the forehead (crops 4, 6, 7).
