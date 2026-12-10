# Saloon B by moonlight (#1838, 2026-12-10)

GPU jobs (`gpu-renders` branch): `moon-x4b` (the real x4 render, $0.04, A5000; `moon-x4` got no pod), `moon-sheet-1838`
(the sheet, $0.06, A4500). Variants of `render_frame.gd`, grade 4 (Remington soft); columns of `sheet.jpg`:
no dust | x4 with the board gaps off by the moon (this PR) | x2 | the moon x2 everywhere (`look.skylight.moon_energy=1.6`) with
its shafts x2 | x4 with the gaps (the before).

- **The window on the gallery wall:** the moon's own DirectionalLight3D (shadowed, PSSM 4 to 60 m) already lands the
  window's shape with its crossbar, and the gallery rail's balusters in its shadow, on the far wall at 19:00 (the gallery
  view's hour; the moon 4.9 deg up, the yard windows' light running 8-12 m across the hall to the offices' partitions):
  `gallery_patch_contrast.jpg` (top no dust, bottom x4, contrast stretched). No projector needed. The smear is the shafts
  in front of it: seen almost head-on (forward scattering ~4.5x at g 0.5) and x4 over the wall's x1. At 21:30 (36.5 deg
  up) that light lands on the dance floor 1-2.4 m inside the yard wall, out of the gallery's sight. `gallery_walls.jpg`:
  rows 19:00 then 21:30, each [no dust | x4] over [x2 | moon x2 + shafts x2]. Sean's pick: the issue linked in the PR.
- **The ceiling blobs** (`bar_night_blobs_and_men.jpg`, top right): the board gaps' shafts, 3-4 cm slits in the top
  0.3 m of each storey's siding (y 4.9 and 8.4), running 2-7 m down into the bar room; narrower than the shaft's soft edge
  and cut into patches by the dust's clumps. Left out by the moon (`SunShaftTuning.moon_gaps` false); at 19:00 the low moon
  was casting 171 of them in the gallery view.
- **The pale men** (same picture, bottom): Sarge and Loudmouth, the two MakeHuman `*_factory` bodies (`oldtimer_factory`,
  `heavy_factory`), bald and grey-white with or without the moon; every Studio man in the room is right. Handed to the
  characters lane.
- Render CPU, bar_room_night (moon-x4b, an A5000 pod whose CPU is ~3x slower than #1831's): 5.58 ms no shafts, 5.89 x4
  at Sean's (x0.65), within the run's noise (the first variant, the same dials as no shafts, 5.92); #1831's pod: 1.69 / 1.73.
