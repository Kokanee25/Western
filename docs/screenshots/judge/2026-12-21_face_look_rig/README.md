# The face lab's light rig, fixed (#2127, Sean 2026-12-21)

Sean: the lab's portrait lit only his eye sockets and nose tip, the rest purple-black: a lighting bug, not a look.
The same man (the cast's MetaHuman, `private/sean_metahuman_t1_lod1`; hat on and hat off are two of the cast's
looks on the one face), face framing, software (lavapipe) at 960x540: `rig_before_after.jpg`, the face box's
mean colour in `face_means.txt`.

What was wrong, and what changed (`tools/characters/face_lab/face_lab.gd`):
- **Violet:** the lab's room had no interior fill, so the night sky's blue ambient lit his shadow side. Now the
  room's fill is an interior probe as a building's (saloon B's colour 0.62/0.6/0.57; 0.07 by night, 0.32 by day,
  DayCycle's group), and the walls are solid with one doorway. Face box blue 24-25 before, 17-19 after.
- **Key:** new `door` light, the judging key: late-day light through a doorway 45 degrees to his left, at his
  eye height, under the brim; the street bright beyond it. The whole face reads with the hat on.
- **Catchlight:** an omni at the light's low source with `light_cull_mask = Layers.VIS_EYES` (his eye meshes
  alone are on that layer now). At 200x its energy his skin doesn't change (1,685 px change, all on the eyeballs).
- **The eye band and nose tip:** the hung lamp alone, 1.3 m over him and 0.35 m in front, lights under a hat only
  what faces up past the brim (his nose tip, his cheekbones' tops): honest, but no light to judge a face by. It
  and the weak `talk_fill` are out of the default set; `bounce` (the lamp with what the floor gives back, RoomLight's
  rule) lifts the hatted face and is in. Its shadow's normal bias lets a little more of that band through
  (`lamp.normal_bias=0`: band 46 to 24), a property of every hung lamp, not the lab's.

Left for step 1's skin: under the door the lit cheek below the eye shows a wet streak (as strong with Godot's own
light: the MetaHuman's specular map there, not the rig).
