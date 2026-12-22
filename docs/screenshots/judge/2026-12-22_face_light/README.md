# The face look, step 3: light on his face (#2127, #2138)

Before (`face=0`, and step 1's softer skin dials: `curve_scale` 4, `blur_r` .8, `blur_g` .45) and after, the same frame.

**These are software (lavapipe) frames, not the GPU's, with the glow off.** Three GPU jobs failed: twice no card of the six
allowed was free (`face-light-r2`, `-r4`), once the pod had no graphics driver and drew in software for its hour
(`face-light-r3`, est. $0.19). **The valley has not been seen drawn with this light**; there it's checked headless only.

- `critic.md`, `critic/`: the one blind round. The after won seven of nine pairs; the door's was a tie (its beam barely
  reaches the bar, so there's nothing to give back) and noon with the hat off went to the before.
- After it, for its notes and not judged again: the rim's shine down (`rim_specular` 1 to .35, the streak down his nose) and
  the fill held nearer level (`fill_drop_max` 32 to 24 degrees, his chin at noon).
- `light_before_after.jpg`: Sean's sheet, with those two in: a lamp on the bar, a second lamp behind him, noon.
- To redo it on the GPU: `python3 tools/gpu_render.py run docs/screenshots/judge/2026-12-22_face_light/gpu_request.txt
  --name=face-light-r5` (the lab's six lights, then saloon B's bar and card tables at night and Main Street at noon, both ways).
  The valley's before is `--mh-face-light=off` alone: the new skin dials are in both.
