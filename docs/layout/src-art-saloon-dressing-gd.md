## src/art/saloon_dressing.gd

- `src/art/saloon_dressing.gd` (`SaloonDressing.build()`, called by `SaloonBuilding`): plank walls,
  stair and balcony (members), tall mirrors (the game's painted glass, `PropModels.mirror`'s
  `mirror.gdshader`, set to this room by `MIRROR_ROOM`; light pass round 5: as a metal finish on
  the probe they were black at night), `RoomReflections` (`src/art/room_reflections.gd`: the
  room's probe for its brass, glass and tin, taken again when the lamps are lit or put out or the
  sun rises or sets, and the mirrors' painted lamps lit with the room's), piano by the door, stag, pictures, two dozen lamps (sconces, lamps on the
  back bar, lamps hung on rods; no shadows, their chimneys glow), a bottle wall (`_bottle_wall`:
  a few hundred bottles merged into one mesh per material; scenery, not shootable).
  `ShotMatch` turns and places its whole set (`ROOM_YAW`, `TABLE`: beside the bar, the tall front
  door on your left) and stages extras (`EXTRAS`, `CARD_TABLE`) for the shot. The moon has its
  own low arc (`DayCycleConfig.moon_tilt_degrees` -79.3, `moon_azimuth_degrees` 15.5: it crosses
  ~11° up over -Z, since Main Street the saloon's door faces -Z), so from the shot (23:40) it
  stands in the saloon's doorway over the livery across the street; the backdrop's mid ring's
  north panel is turned (`shift` 14) clear of it, `ShotMatch._doorway` swings the batwings open
  for the shot (`BATWINGS_OPEN`), and the livery's west lantern shows lit between them. The sky
  draws the moon in squares with grey-blue seas and a blue glow round it (`moon_radius`,
  `moon_bright`, `moon_glow` in `sky.gdshader`).
