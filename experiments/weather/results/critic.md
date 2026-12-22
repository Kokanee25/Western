# The blind critic on the storm night (#1825)

Two rounds, each a fresh critic, against the look bible. Both FAIL. What was done after each is in the PR; the fixes after round 2 have had no critic.

## Round 1

## Blind critic: night thunderstorm over Main Street

1. **Night rule: PASS.** The street is cool, grey and never vivid, and the saloon lamps are the only warm light (d, e, f).
2. **Darks hold their shapes: FAIL.** The wagon filling the bottom centre of b vanishes into black in a, and in e the whole street is gone.
3. **Flash as real light: FAIL, narrowly.** c nearly passes (blue-white, the post's shadow thrown away from the bolt, nothing clipped), but b lights the walls white while sky and mud stay dull, like a lamp behind the camera.
4. **Rain in the world: FAIL.** It falls thickly in b and c but all but vanishes in a, d and e, even by the lit porch; there are no splashes, and no roof run-off in f.
5. **Ground looks wet: FAIL.** In c it reads as frost or pale gravel, in b as dry dirt, with no puddles or lamp reflections.
6. **Believable violent storm: FAIL.** Only c sells it; between flashes (d, e) it is a dry, still, very dark night.

### Three biggest problems, worst first

1. **The storm switches off between flashes** (a, d, e: whole street). Likely cause: rain lit only by the flash, and too little sky light on the ground. Fix: raise the cool night-sky fill until the wagon and ruts in a just separate from black, and give rain a faint sky-lit level, brighter where it crosses lamplight.
2. **The ground isn't wet, and it's covered in speckle and moiré rings** (c, bottom left and centre; b, lower left). Likely cause: a fine, strong normal map with sharp highlights and no filtering, or a dither pattern. Fix: flatten and filter the normals with distance, darken the mud, and fill the ruts with smooth water that mirrors sky and lamps.
3. **The sky doesn't belong to a storm** (a, d: upper left; b). A moonlit cloud patch and crisp moon-like shadows under the team (a, bottom left) contradict heavy overcast, and b's cloud hardly answers the flash. Likely cause: the clear-night moon is still on, and the cloud glow is too local to the bolt. Fix: fade out the moon and its shadows under storm cloud, use soft sky light instead, and light the cloud on every flash.

**Best thing:** the crossroads flash (c): a convincing bolt, cloud lit around it, long shadows raking the street, one warm lamp holding its own.

**Verdict: FAIL (fix first):** one strong flash frame, but between flashes there is almost no visible rain, street or water.

## Round 2

## Blind critic: thunderstorm at night

Stills only, so no judgement of motion. Causes are guesses.

1. **Night rule: PASS.** `d` is a soft grey-green night with the saloon lamp the only warm light.
2. **Darks hold their shapes: FAIL (narrowly).** In `a` the ruts and skyline carry the street, but the near wagon is a black slab and the horses little more than white socks; Remington's dark horses keep their form.
3. **Flash as real light: FAIL, on `f`.** `c` is right (glowing cloud, shadows thrown away from the bolt, nothing clipped), but in `f` the sky beside the stroke stays dark, and both bolts are cream, not blue-white.
4. **Rain in the world: FAIL.** The slant is believable in `b`, but in `b`, `c` and `f` the far drops gather in round swarms with empty sky between.
5. **Ground looks wet: FAIL.** `a` and `b` are convincing (sky-lit ruts in dark mud), but in `c` and `f` most of the ground turns pale and reads as snow or ice.
6. **Believable violent storm: FAIL.** `c` comes close; `a` is only drizzle, and `f` looks like sleet over snow.

### Three biggest problems, worst first

1. **Mud turns to snow in the flash.** `f`, the whole street and the plain beyond; `c`, centre and right. Likely cause: wetness gives all the ground a broad, pale sheen, not just the standing water. Fix: keep the mud dark and fairly rough; keep the mirror shine to ruts and puddles.
2. **Rain swarms like gnats, plus giant streaks.** Swarms: `f`, upper left and right; `c`, mid-sky. Streaks: a white pole at `c` right of centre and `d` far left. Likely cause: distant drops drawn in clusters, others too near the camera. Fix: spread far drops evenly, fade them into soft rain curtains, and fade out drops within a metre of the eye.
3. **The stroke in `f` is a bent wire.** A few straight segments of even width, no branches or glow, broken where it crosses the hills. Likely cause: too few subdivisions at that distance, and no cloud light tied to the bolt. Fix: use `c`'s jagged, branching bolt at every distance, with a blue-white halo and lit cloud, unbroken to the ground.

Also: `f`'s black horizon band, `b`'s dotted near mud (possibly compression), and `c`'s figure by the post, who seems to stop at the waist.

### Best thing

The saloon porch in `e`: gold lamps on dark boards against cold rain, with real darkness round them.

### Verdict

**FAIL (fix first):** the between-flash mood is sound, but the flashes, the storm's main event, show snow-like ground, clumped rain and, in `f`, a wire for a bolt.
