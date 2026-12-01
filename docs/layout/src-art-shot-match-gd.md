## src/art/shot_match.gd (the saloon painting's shot)

- `src/art/shot_match.gd` — the painting's shot staged in the saloon (`ShotMatch.stage()`, view
  `shot_match_saloon`); `tools/side_by_side.py render.png` puts a render next to the painting.
  Stage a camera with `ShotMatch.frame_camera()` / `hands_off_camera()`: a gun left in hand drives
  the camera's fov and pitch back to the game's (75°, level). `tools/fit_shot.gd` fits his SEAT,
  TURN and pose offsets to the painting's man (outline, eyes, cup, palm in front of the mug).
  `src/render/outline.gd` (+ `.gdshader`) is a trial of line work (dark lines on silhouettes and
  creases from depth/normals, a full-screen quad on a camera): off everywhere, `--outlines` in
  the lab. **The voxel trial** (`src/art/voxel_trial.gd`, `VoxelTrial`, 2026-10-03; off
  everywhere, `screenshots.gd --voxel=props,hat,eyes|all --cubes=64`): the shot's mug, lamp
  (not its glass), bottle, ashtray and the seated man's hat as cube-built copies
  (`tools/voxel_export.gd` writes the props' parts as OBJ; `tools/blender/voxelise.py` makes a
  shell of cubes along each surface, 1/128 or 1/64 m, every face carrying the smooth surface's
  normal, the hat's faces the texel under them in an atlas → `assets/props/voxel/`,
  `assets/people/voxel/`), on the same grid material mapped triplanar with `cube_faces` (the
  light stays at the fragment: a texel's centre is off a face far smaller than it); and smooth
  eyeballs on his painted irises (`EYES`, measured per model). Verdict in the status entry;
  `docs/screenshots/voxel_trial/compare.png` (`tools/voxel_compare.py`). `tools/character_lab.gd` judges the man on his own: ShotMatch's table and man in an empty world
  (`tools/lab_stage.gd`), the fitted camera, light tuned to the painting's (not the saloon's),
  rendered with him and with him shadow-only; the pixels that differ are his, pasted over the
  painting (`in_painting.png`). **Painting him from the painting:** `tools/paint_bake.gd guides`
  renders him in grey clay from the painting's view and five round him, only him in the side
  views (`assets/people/paint/<id>_<view>_guide.png` + `_mask.png`); `tools/paint/paint_views.py`
  (Actions: People workflow, inputs `paint_views: all`, `paint_sheet`, `paint_model`; default
  FLUX.2 [max] on OpenRouter, the painting's man + his face as references on every call, even
  light, no pixelating) paints each view (`_painted.png`) and, with `--sheet`, all six in one
  turnaround picture cut back into `_tile.png` (the sheet follows our outline far better);
  `tools/paint/align.py [--source=tile]` fits each painting's outline onto the guide's (scale +
  shift), matches its colours to the painting's man (the whites of his eyes keep theirs), bends
  his face so its landmarks land on the guide's (`face_warp`: MediaPipe's face landmarker, `pip
  install mediapipe` + `apt-get install libegl1`, model fetched into build/; reports `face_fit`
  and `face_mismatch`, a face painted where the guide shows the back of his head) and writes
  `_aligned.png` (alpha = his outline) plus `<id>_shot_painting.png` (the painting itself, masked
  to its man by a hand-traced outline, face bent the same way); `paint_bake.gd bake` projects
  every source into each shape's UV space (depth-tested, needs Forward+; shapes in
  `HumanBody.DOUBLE_SIDED` are taken from either side; writes where the eyes are in the head's
  texture); `tools/paint/finish.py` blends them (the best view wins), fills, then makes the
  **squares**: a set size on him per shape (`SQUARES_PER_M`: cloth 160, face 190, hands 150; the
  face's squares are 3×3 texels so its eyes can be drawn finer, `DETAIL`/`square_texels`), each
  the average colour under it, a palette a shape (`SHAPE_COLOURS`, 8–32) → `assets/people/
  <id>_paint_<shape>.png` (one texel per square) + `<id>_paint.json`. **The hybrid finish**
  (`finish.py` `HYBRID`, docs/ART_REVIEW.md §6, since §10.7): the painting's own pixels are left
  out (`VIEW_WEIGHT` shot 0: they were lit and never matched his shape), the squares are plain
  averages (the old dominant-colour rule made noise of the model's shading; the face keeps its
  dark-kept rule and `face_draw.py`), and `body_skin` lights him like everything else
  (`HumanBody.paint_look`: the game's ACES grade undone, self_lit 0, light_steps 0,
  `paint_ambient` 1, paint_gain 2.2 as the model paints him in even mid light, limit 4, wrap 0.3;
  the old look's numbers are in the comment there) and lights each square as one (the light's
  position and the normal at the texel's centre, `LIGHT_VERTEX`). `HumanBody.use_paint` off (the
  townsfolk, the shot's extras) = the same body in code-painted cloth of his own colours and his
  own code-painted face, so the street and the room aren't one man many times.
