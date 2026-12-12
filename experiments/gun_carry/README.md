# Carrying a gun on the move (#1885)

The film for Sean: walk, run, stop, aim and kick with the Colt, the Winchester and the coach gun, a
shot from a run (it waits for the gun to come up), then running empty-handed. Out on the farm lane
(no townsfolk to take a drawn gun badly). On the GPU:

    python3 tools/gpu_render.py film experiments/gun_carry/film.txt --name=gun-carry

The poses on the posing stage (software, free): `experiments/viewmodel_rig/game_views.gd
--guns=revolver,winchester,shotgun --only=idle,walk,run,run_swing`. The dials: `config/gun_carry.json`.
