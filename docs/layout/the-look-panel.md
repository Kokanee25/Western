## The look panel

- **The look panel** (`src/debug/look_panel.gd`, `LookPanel`, in every build; **N**, controller
  Back + Start): sliders for every look setting, laid out by `config/look_panel.json` (from the art
  session's list, `docs/briefs/look_settings.md`; add a row there: address, label, range, `what`),
  a time-of-day slider, Save (`user://looks/<name>.json`), Export (the preset to the clipboard),
  Load, Reset. `LookPreset` (`src/debug/look_preset.gd`) sets and reads every value by address
  (`day.`, `env.`, `sun.`/`moon.`, `sky.`/`ground.`/`backdrop.` shader uniforms, `lamps.<all|street|
  saloon>[_hanging|_wall].<energy|light_range|haze|attenuation>` multipliers, `building.<id>.night_ambient|room_haze`,
  `mosaic.`, `paint.`, `grade.`, `finish.`, `settings.`, `global.`, `hour`); a preset is `{"name", "hour", "values":
  {address: value}}`. **`--look=FILE`** after `--` applies one to any run of the main scene (the
  game, `tools/screenshots.gd`, the dev bridge): `xvfb-run -a godot --path . --rendering-driver
  vulkan -s res://tools/screenshots.gd -- --look=sean.json --only=shot_match`.
