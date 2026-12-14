# Locomotion, round 3: films A, B and C (#1936)

`experiments/locomotion/film_3_{a,b,c}.txt`: the round-2 path with the running corner cut short (it stopped against a wall
instead of vaulting the boardwalk) and the uneven ground moved to `goto church` (away from the rail yard's train; by eye in
A it is ground and a wall, not checked against a map). A: arms 0 everywhere. B: A while walking, arms 0.45 jogging, 1.0
sprinting (refined fingers, wrist roll, elbow, asymmetry). C: the Winchester, run pose 35% nearer the walk's.
Films are on the `gpu-renders` branch (`locomotion-1936-a/film.mp4`, `-b/`, `-c3/`), not in the repo (#1583).
GPU: A $0.13, B $0.13; C needed three pods: no Vulkan device on the first ($0.02), a slow upload on the second ($0.10), the third ($0.18) filmed it (`locomotion-1936-c3`). Total GPU $0.56.
