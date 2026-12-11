# The field-of-view lab (#1851)

Sean (2026-12-10): "are the NPCs looking smaller in our game than typical games?" The camera is 75° vertical
(`scenes/player.tscn`), about 107° across at 16:9; most first-person games sit near 59° vertical (90° across).
This lab shoots the same player-eye views at 75 / 65 / 60 / 55° so he can pick.

- `bridge.gd`: the bridge's `fov [DEG]` (the player's camera, and the held gun's rest FOV), `fov_hud on|off`
  (every CanvasLayer, for clean shots), `fov_hold PERSON X Y Z FX FY FZ | over` (a valley man stood still at a
  spot, FolkRoster.seize, so the doctor is at his door in every shot).
- `request.txt`: the GPU runner's job (`python3 tools/gpu_render.py run experiments/fov/request.txt
  --name=fov-sheet-1851`): one valley game at 1920x1080: the doctor at his door from 2 m, Main Street, the bar
  room from its door, a man across the card table (you sat in its north chair), the sheriff on the road from 4 m.
- `make_sheet.py`: the runner's JPEGs into `docs/screenshots/fov/` (a row a view, a column a setting).

Degrees across at 16:9 for a vertical FOV v: `2·atan(tan(v/2)·16/9)`: 75→107.5, 65→97.1, 60→91.5, 55→85.6, 90→121.3.
The software renderer (lavapipe) aborts drawing the valley in this container, hence the GPU.
