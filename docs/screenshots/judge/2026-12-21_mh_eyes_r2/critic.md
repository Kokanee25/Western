# Blind critic: 2026-12-21_mh_eyes_r2 (A against B)

Crops are side by side, A left, B right, in `critic/`.

## 1. Verdict

**B reads slightly more like a real man.** Its eyes catch the lamp as a small sharp glint, and its beard has a little more strand detail at the edges with fainter chin holes. The two are otherwise near-identical. Difference: **slight**. Both still have the same pale chin patches and the same hard stepped hairline under the hat.

## 2. Per item

### Eyes: B wins (slight to clear)
- `5_right_eyes`: by lamplight A has a soft, smeared highlight in each eye. B has a small, crisp point catchlight in both eyes, placed consistently with the key light (peak 207 against 188). B's eye reads as wet; A's as glossy plastic.
- `8_left_eye` (3/4 view): A's iris is dead, with no highlight at all. B shows a clear point glint on the cornea. This is the biggest difference in the set.
- `10_profile_beard`, eye at top: B shows a visible glint and A a dull one (measured peaks are similar, 177 against 174, but B's highlight is a sharp point).
- `6_day_eyes`: by day neither has a real catchlight. Both show a pale wet line along the lower lid, slightly more visible in A. The whites are muted beige-grey, not flat grey, and about equal in both.
- `7_street_eyes`: A is in profile with the eye hidden. B's eye is deep in the hat's shade, with only a faint dim glint (peak 70). That is plausible under a brim, but it reads as dark and lifeless at this distance.

### Beard edge: B wins (slight)
- `12_left_cheekline` and `1_left_face`: the cheek line is soft and believable in both, not stencilled. At the back edge by the ear and down the jaw, B breaks into separate dark strands against the skin. A is mushier there, a soft brown blur.
- `10_profile_beard`: the silhouette against the neck and shirt is similar. B has a touch more strand contrast through the mass. Neither has a halo.
- `9_day_chin`: **both have two pale holes below the lower lip**, skin-coloured blobs showing through the beard. They are bright and obvious in A (95th percentile 128) and dimmer in B (112, darker beard overall), but present in both. This is the worst remaining beard fault.

### Brows: tie (A marginally crisper by day)
- `11_day_brows`: in both they read as hair, with directional strokes rather than speckle. A's are slightly darker and more defined by day. B's are a touch softer but still hair. At distance (`4_street_face`, the barman wides) both read as brows, not smudges.

### Other differences and faults
- **Hairline under the hat** (`2_right_face`, `11_day_brows`, `4_street_face` A): a hard, stepped, cut-out edge with a rectangular notch where the hair meets the forehead under the brim. It is the same in A and B and the most artificial thing in the close shots.
- Street: A's raised hand is a stiff block. That is the pose, but its skin looks waxy. B's sunlit face has decent skin, but the beard against the sky-lit jaw is uniformly dark, with little strand light.

## 3. What B still needs, most important first
1. **Fill the pale chin holes** below the lower lip (`9_day_chin`): the beard's density or coverage map has gaps there, so skin shows through as two bright blobs.
2. **Fix the hard stepped hairline under the hat brim** (`2_right_face`, `11_day_brows`): it needs a soft, strand-broken edge, not a cut.
3. **A catchlight by day and in sun**: the sky and sun should give a visible glint and a brighter lid-line wetness (`6_day_eyes`, `7_street_eyes`). At present only the lamp produces one.
4. **Strand-scale light on the beard in sun** (`4_street_face` B): some anisotropic sheen and rim, so it doesn't read as a flat dark mass.
