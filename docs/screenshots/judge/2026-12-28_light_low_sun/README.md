# The low sun (#2163), 2026-12-28

The street's two blind critic rounds are used (`../2026-12-27_light_street/critic.md`), so this is checked by
measure and by eye, not by a critic. It takes up what the second critic left for art: no gold faces and no long
shadows with the sun 4 degrees up (rule 5), no dust in the air into a low sun and the evening the same as the
dawn (rules 6 and 9), too many stars half an hour after sunset.

`before_now.jpg`: Main Street from the crossroads (the valley), before (job `light-low-1`) and now
(`light-low-3`): the last sun looking east and west, dawn looking west and east, and half an hour after sunset.

**What was wrong.** The sun's own strength at 4 degrees is right by the sky's model (36% of the zenith's
beam). The ground's twilight fill came in from 8 degrees up and was six and a half times the sky's own with
the sun at 4, so the sun's light on the road was under half of what lay on it and its shadows were lost.

**What changed** (`config/looks/real_sky.json`; the sets tried are `tools/lighting_bakeoff/variants/low_sun.json`):
- the fill comes in from 6 degrees up (`sky.twilight_fill_from` 0.1), a fifth of it at 4;
- the eye opens from 11.5 degrees (`sky.twilight_eye_from` 0.2, from 7), so the road keeps its level;
- the street's haze has dust with the sun low (`light.dust_low_sun` 0.003 a metre, `dust_dawn` 0.4 of it at
  dawn), lit toward the sun in the sun's colour (`dust_sun_scatter` 0.8);
- the stars come out the brightest first (`sky.stars_few` 2).

**The road, looking east** (display-linear, the lower middle of the frame), six in the evening to the end of
the twilight:

| hour | 18.0 | 18.5 | 19.0 (4 degrees) | 19.3 (sunset) | 19.6 | 19.9 | 20.2 |
|---|---|---|---|---|---|---|---|
| before | | 0.0083 | 0.0107 | 0.0102 | | 0.0038 | |
| now | 0.0125 | 0.0101 | 0.0099 | 0.0102 | 0.0073 | 0.0038 | 0.0025 |

It falls or holds all the way: nothing brightens as the sun goes behind the hills (the critic's other point,
kept). With the fill a fifth where it was half, the shade on the road at 4 degrees is about two fifths of the
sunlit road, where it was over a half.

**By eye:** the walls that face the sun are gold and the walls beside them darker; a man's and a wagon's
shadows run the length of the street; into the sun the street's end is a gold haze, and dawn's is clearer
than the evening's; half an hour after sunset a handful of bright stars stand where the sky was full of faint
ones. **Not changed, and whose:** the fronts along Main Street still take no low sun, because the sun rises and
sets on the street's own line (Sean's call 11 on #2250).
