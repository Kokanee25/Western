# Blind critic: 2026-12-21_face_look_r1 (A against B)

## 1. Verdict

**A reads slightly more like real skin; the difference is slight overall, clear only in the close bar-lamp shots, and none at talk distance and 3 m.** B has the right idea, a warm red turn where light falls into shadow, but it overshoots: under the hard bar lamp the terminator becomes a narrow, saturated crimson stripe down the side of the nose and into the brow corner that reads as smeared blood or paint, not blood under skin. Elsewhere B is a touch drier and flatter than A. A's falloff is more believable but still too brown-grey and dead in the shadow; neither yet has the soft warm glow of a lit face going into umber.

## 2. Per item

**Terminator and shadow: A wins (clear at close range).** In the bar-lamp eye shots B's shadow edge is a hard red band (crop 1, crop 2). Measured on that band (shot 03): A mean RGB 63/35/24, B 104/51/35, saturation 0.62 against 0.66, 95th percentile 0.82 against 0.88: B's band is about two-thirds brighter in red and more saturated, and it sits as a stripe rather than a gradient. A shows a faint version of the same red fleck at the brow corner. At face framing (crop 5) B's red still shows on the shadow cheek under the hat. In the bounce and talk-fill light (crops 6, 8) B's warmer edge is mild and arguably nicer than A's. Under the overhead lamp (crops 4, 10) both faces below the light are violet-grey (cheeks about 15/13/15, almost neutral with a blue-purple lean): this fails the bible's brown-umber shadow in both, B by a hair less.

**Sheen and highlights: A wins (slight).** At noon and afternoon (crops 3, 7) A has a slightly broader, livelier highlight on the nose and forehead (nose peak luminance 203 against 195 at noon); it reads as a little natural oil on weathered skin. B's is drier and more powdery, and the face looks a shade flatter. Neither looks plastic or wet. Highlights roll off without clipping in both.

**Pores close up: tie, B marginally crisper.** In crop 3 B's nose pores read a little sharper and pinker; A's are softened by its sheen. Both show the same rippled, wavy normal detail on the shadowed cheek and nose side in the bar-lamp eye shots (crops 1, 2), which looks like melted wax or a stretched texture rather than skin; B's brighter terminator makes it more visible.

**Artefacts: A wins.** B's crimson terminator stripe is the main artefact. Both share a lavender cast in the shadow under the hat brim and the rippled normals above. (Same in both, so not judged: a hard-cut fringe of hair cards and a blue-white striped hair band at noon.)

**Distance (talk, 3 m): none.** Shots 02, 09 and 12 are the same to the eye (crop 9, crop 10; mean pixel difference about 0.07). The skin change shows only at 0.85 m and closer.

Crops (A left, B right) in `critic/`: 1_terminator_nose_eye_barlamp, 2_terminator_cheek_eye_barlamp_nohat, 3_nose_sheen_pores_afternoon, 4_overhead_face, 5_barlamp_face_hat, 6_bounce_face, 7_noon_face, 8_talkfill_face, 9_afternoon_3m, 10_overhead_talk.

## 3. What the better one still needs (most important first)

1. **A warmer, wider terminator, but not B's.** Keep B's direction (red-orange in the falloff) but spread it over a wider band and cut its saturation by about half, so the lit gold grades through warm orange into umber with no visible stripe. Test it on the nose side and brow corner in the bar-lamp eye shot.
2. **Umber shadows, not lavender.** The faces in shadow under the brim (overhead, talk fill) are violet-grey. The deep side of the face should be brown-black and keep its shape, per the bible.
3. **Fix the rippled normal detail** on the shadowed cheek and the side of the nose; it reads as wax or a stretched texture at 0.5 m. Fade the normal strength in the falloff, or check the map's scale there.
4. **Keep A's oily lift on the nose and forehead**, but tie it to the T-zone so the cheeks stay drier; that contrast is what reads as real.
5. **Make the change visible at conversation distance.** At talk and 3 m nothing changes; the skin's warmth in the falloff should still read there, since that's where the player meets most people.
