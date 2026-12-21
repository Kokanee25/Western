# The face look, step 1: his skin's own light (#2127), round 2: on the fixed rig

Round 1 was judged on the lab's old rig, which Sean found faulty (the night sky's violet in his shadow; see
`../2026-12-21_face_look_rig/`). This round is the same skin, before (Godot's own light, `mh_skin.light=0`) and
after (the skin's own `light()`), on the fixed rig: GPU `face-look-2127s` (RTX A4000, $0.019), 12 pairs, the
door key first.

- `critic.md`, `critic/`: the blind critic, the look bible's references beside it. **A was the after** (seed 2128).
  Verdict: A more real, narrowly. B (Godot's) draws a crimson stripe from the inner eye down the nose under the
  lamps (crimson pixels 596 to 1147) and a hard red band in the nostril crease at 0.5 m; B's cheek glints are finer.
  No visible difference at 1.2 m or 3 m.
- Still wanted (the critic's list, for the next steps): the after's terminator still runs red at the nose and
  eye socket (R:G about 2:1, wanted nearer 1.5); daylight shadow under the brim mauve-grey; the cheek's sheen in
  streaky bands (drier cheeks, an oily T-zone); a crackle in the normal detail under the eye; the hairline (#2133).
