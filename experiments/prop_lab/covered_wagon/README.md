# The covered wagon's cover as cloth (#2149)

The cover was six thin members drawn as smooth sweeps in `prop:canvas`: a pale loaf with ribs. Now
`tools/props/wagon_canvas.py` (run by `tools/props/wagons.py`) writes the sheet, its bows and its paint
(`assets/props/models/covered_wagon_canvas.glb`, `_paint.png`), drawn on the same six members in
`prop:wagon_canvas` (`src/props/canvas_cloth.gdshader`: both faces; the light behind it comes through,
a share of the sun's even when the cover's far side shades it). References in the generator's docstring.

- `stand.gd`: the wagon alone on a plain ground (backlit, noon side-on, inside with the sun behind and
  beside, three-quarter): a minute's check before the valley.
  `xvfb-run -a godot --path . --rendering-driver vulkan -s res://experiments/prop_lab/covered_wagon/stand.gd -- --out=DIR [--kit=ID]`
- `views.json`: the valley views in the street's first covered wagon's own space (town x 32, by the
  saloon annex): golden hour from ahead with the sun behind it, noon side-on, inside toward the tail at
  golden hour. `tools/screenshots.gd -- --views=res://experiments/prop_lab/covered_wagon/views.json`.

Tuning: the sag (`build`'s `0.010 + 0.016 * top`), the folds at the ties, the drawn ends (`k_hem`,
`folds`), the paint's colours (`paint`), and the shader's `transmit` (0.38) and `through_shadow` (0.25).
