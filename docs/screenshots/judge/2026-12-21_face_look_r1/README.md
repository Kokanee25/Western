# The face look, step 1: his skin's own light (#2127), round 1

The face lab (#2140) on the GPU (`face-look-2127b`, RTX A4000, $0.021): the private cast's MetaHuman, the same
frame before and after. **Before**: Godot's own light on his skin (`mh_skin.light=0`: Burley diffuse, one GGX
lobe, its shadow-map transmittance). **After**: the skin's own `light()` (body_skin.gdshaderinc,
MH_SKIN_LIGHT): the diffuse pre-integrated over his curvature, two specular lobes, the pores' spread.

- `sheet_hat_on.jpg`, `sheet_hat_off.jpg`: a row a light, a column a framing; each tile before left, after right.
- `diff.txt`: each pair's mean and largest difference (0-255).
- `critic.md`, `critic/`: the blind critic, on 12 pairs shuffled as A and B. **A was the after** (seed 2127).
  Verdict: A slightly more real (clear close under the bar lamp, where the before's transmittance draws a
  crimson stripe down his nose; none at talk distance or 3 m).
- `sss_diff.txt`: Godot's built-in screen-space subsurface pass at high quality against the project's low
  (the same request): mean 0.01-0.03 at talk and 3 m, so a second, hand-made separable pass isn't worth it.
