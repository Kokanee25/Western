# Locomotion, layers 1-5 first pass: films A, B and C (#1927)

The same path and inputs (`experiments/locomotion/film_2_{a,b,c}.txt`), the valley at 10:00 with no townsfolk, 60 fps,
1280x720, sound from the movie writer, normal speed; about 46 s each. Only the arms' dials and the weapon differ:

- `film_a.mp4`: **A, no arms** (`loco arms_walk 0`, `arms_jog 0`, `arms_sprint 0`, empty-handed): the base, layers 1-5.
- `film_b.mp4`: **B, holstered arms visible** (walk 0.6, jog 1, sprint 1): phase 1's empty arms (#1911) on the new base.
- `film_c.mp4`: **C, carried gun** (the Winchester, arms dials 0): phase 1's carry on the new base.

Where to look (film seconds): 1.9 walk off, **4.2 a stop from a walk**; 5.5 walk, 6.7 jog, 9.0 sprint, **11.6 a
stop from a sprint**; 13.2 walk, **14.3 a reversal**, 15.4 a step left, 16.2 right; 17.6 a run, **19.7-21.8 a running
90° corner**, 22.0 its stop; 23.3 saloon B's outside stair, **up 24.2-29.0**, stop on the landing, turn, **down
32.1-35.8**; 36.9 the ground by the rail yard: an embankment at a walk, **40.5 a jog**, 44.7 a stop. (40-43 s: a
train's rumble from the yard masks the steps.)

`head_path.png`: the eyes' height and the head's carry over a walk, a run and their stops (the headless player, 60 Hz).

GPU: `locomotion-1927-a` failed ($0.24: the pod's upload stalled 115 min; the upload now has a 20-minute limit),
`-a2` $0.10, `-b2` $0.10, `-c2` $0.09.
