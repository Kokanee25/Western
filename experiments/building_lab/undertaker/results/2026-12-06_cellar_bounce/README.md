# #1574 B1: the cellar bounced by room (lavapipe 960x540; the GPU, `requests/render/undertaker-cellar-bounce.txt` on `gpu-renders`, sheet_gpu.jpg, $0.06 with a first run that sent no game)

renders/ the six cellar views after; sheet.jpg main (2026-12-04's light) beside them; dark_corners.md the brief's measure
(`tools/dark_corners.py`); critic.md the one blind round.

What changed: RoomLight takes a spec building's rooms as bounce pools (`light.bounce` in make_spec.py: `rooms`, `levels`
["cellar"], `rays` 10, `cap` 10, `tint` 0.5). A cellar lamp casts ten rays (a ring in the building's axes, up, down), each hit
a patch at the surface's drawn albedo (the scan's `mean_linear` times its tint, the rubble's `wall_mean`), merged a room at a
time; a spot is nudged off its room's partitions and its reach clipped so its cone stops at them (rooms don't light each other).
Upstairs is as before (three rays, one pool a building): ten there put showroom_coffins over main's render CPU.

The measure (before → after): the texture in the darkest 20% rose in rack 1.02 → 1.36, embalming 1.26 → 1.47, coffins 0.38 →
0.41, embalming_shelves 1.39 → 1.42; the share under 0.02 fell 1-5 points (the graded cellar sits mostly under 0.02 either way).
The ice room's two views fell a little (its lamp lit it already; the embalming room's bounce no longer comes through its wall).

The critic: larger indie, low end, 65% (2026-12-04: small indie, 70%). Still crushed: the walls facing away from the lamps
(coffins' and embalming_shelves' left walls, rack's post, ice's right planks): B2's (each room's fill from its own light).

Render CPU at Sean's (x0.65), the same views in the same order (showroom_coffins, rack, embalming_shelves, ice_bin; the order
moves the lamps' shadow modes, so draws and ms differ run to run): main 7.01, 2.20, 10.56, 1.74; B1 7.33, 2.44, 10.20, 1.83.
coffins 2.28 → 2.56, embalming 2.84 → 2.90, ice 1.91 → 2.01.
