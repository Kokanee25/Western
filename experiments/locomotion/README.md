# First-person locomotion, phase 1 (#1911)

The comparison film for Sean: the same path and inputs before (main, build 7418's movement) and after
(`PlayerTorso`, `config/locomotion.tres`), side by side, in the valley at 10:00 with no townsfolk:
along Main Street by saloon B's hitching rail (walk, run, a running 90° turn, stop, two side steps,
back), then on saloon B's boardwalk (walk, run, stop at a plank, two side steps, back); empty-handed,
the Colt, the Winchester and the coach gun. `film.txt` is the bridge's commands; on the GPU:

    python3 tools/gpu_render.py film experiments/locomotion/film.txt --fps=60 --size=1280x720 \
        --game-args=--world=valley,--no-folk,--crash-watch=120 --name=NAME

Each side is two films, `film_a.txt` (empty hands, the Colt) and `film_b.txt` (the Winchester, the coach
gun), one pod each: the pod draws ~2 frames a second and stops a job at 60 minutes, which the whole
`film.txt` passed. The before was shot from a commit with main's four changed files put back (player_motion.gd,
player_arm_swing.gd, gun_carry.gd, gun_carry.json), the after from the next. Joined side by side
with ffmpeg (`hstack`, labels by `drawtext`). The bridge's commands take a frame or two each on the
pod, so the two runs match to a few frames, not exactly.
