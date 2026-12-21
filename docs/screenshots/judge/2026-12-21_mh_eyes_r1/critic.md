# Blind critic: 2026-12-21_mh_eyes_r1 (A vs B)

## 1. Verdict

Neither version reads clearly more like a real man. The difference is **slight**. In the four lamplight shots A and B are almost pixel-identical (mean luma difference 0.7–2.2 / 255). The only visible gain there is A's: in barman_right, A's eye has a sharper catchlight. B's barman_day and street_sun differ mostly in pose and lighting, not in rendering quality. If forced to pick, **A by a hair** for the eyes under the lamp, but at 960×540 this could go either way.

## 2. Per item

### Eyes
- **barman_right (lamplight):** both eyes have a small highlight from the lamp, so they are not dead. A's is crisper: peak luma 241 against B's 171, and it reads as a wet point on the cornea, where B's reads as a dull smear. → `critic/8_right_eyes.jpg`, `critic/6_right_face.jpg`
- **barman_left:** the near eye is the same in A and B. It has no clear catchlight from this angle and looks dark and flat. → `critic/9_left_eye.jpg`, `critic/7_left_face.jpg`
- **barman_day:** A's eyes are dark slits under the brows with no readable highlight. B's eyes are a little more open, and B's lower lid has a faint light rim that could be lid-line moisture, but no catchlight shows. At this size the whites read as flat grey-beige in both. → `critic/3_day_eyes.jpg`
- **barman_face:** the hat brim hides the eyes in both. No comparison is possible.
- **street_sun:** A's eyes sit in the hat's shadow and are dark with no highlight. B is in profile and the eye is a dark slit. Neither shows a sun catchlight. → `critic/11_street_face.jpg`

### Beard edge
- **Cheek line:** in both, the beard's upper edge on the cheek is fairly soft and feathered, with no hard stencil and no halo, and it is identical in A and B in the lamplight shots. → `critic/10_left_cheek_edge.jpg`. The hard stencilled edge in these crops is the **hair/sideburn block at the temple**, which is cut cleanly against the skin in every shot of both versions. It is the most artificial edge on the head.
- **Pale holes:** both barman_day versions have two flat, pale, skin-bright patches under the corners of the lower lip. They read as holes punched in the beard, not as natural sparse growth. B's are a little larger and more visible, partly because of the angle. → `critic/4_day_beard_lip.jpg`
- **Jaw/chin against shirt or air:** both are soft, with stray strands and no halo (barman_face, `critic/1_face_overview.jpg`). In street_sun, B's beard is lit by the sun and reads as dense, stranded hair with a soft edge on the cheek. A's is in shade and reads thin and stubbly, with skin showing through on the chin. The difference is mostly the lighting. → `critic/12_street_beard_outline.jpg`

### Brows
- Identical in the lamplight shots. Close up they read as dark, slightly clumped hair strokes with some direction, which is acceptable but a bit coarse (`critic/9_left_eye.jpg`). In barman_day they read as hair in A and B alike, slightly smudgy at the inner ends (`critic/5_day_brow_A_vs_B.jpg`). At street distance under the brim, both read as a dark smudge. There is no difference between A and B.

### Other
- **Hair band:** in both versions the hair under the hat is a hard-edged dark block with a jagged edge against the forehead or temple. This is worst in A's barman_day forehead (`critic/5`) and B's street_sun temple (`critic/11`), and it breaks realism more than anything above.
- **B's street_sun skin:** the sunlit cheek is pale and close to flat, with little sign of subsurface scattering.

## 3. What the better version still needs (most important first)
1. **The hair/sideburn edge under the hat:** soften or strand it. It is a hard stencilled block in every shot.
2. **Fill the pale chin holes under the lip corners:** raise the groom density or darken the skin under them so they read as sparse growth, not bare skin.
3. **A catchlight that survives every angle and the day shot:** a sharper, brighter cornea specular. It shows only in barman_right now, and it is missing in barman_day and street_sun. The whites should also be a little less grey.
4. **Brows: finer strands at the inner ends**, so that at 3 m and more they don't merge into a smudge.
