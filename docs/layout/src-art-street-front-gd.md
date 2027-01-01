## src/art/street_front.gd (a building's front from the street)

Art's, #2305 (the New Occidental; `tests/test_street_front.gd`). Four parts, each asked for in a building's spec
and each rebuilt as our own code (nothing from a `chatgpt/` branch or from the Backyard repository is in them).
Saloon B (`config/buildings/saloon_b.json`) is the one building that asks.

- **The coat on the scan** (`materials.finishes.<role>.want.set`: a finish's own dials, so the store, jail,
  barber and hotel that share the library's entries are as they were). `scan_wood.gdshader`'s `paint_scan`
  turns the one paint block to follow the weathered scan's relief: chips run in slivers along the grain and
  off the ridges, cracks open at board joints and ends, the film thins at hand height and low at the walk
  (`paint_walk`, set by `SpecBuilding._lib_material` from the ground floor), each board its own value and hue.
  Off indoors (`wl_indoors`) unless `paint_scan_rooms`; broken and cut faces stay raw as before.
- **`FrontEdges.marks(building, dials)`** (`materials.edges`): which members are drawn to a profile past
  their boxes, read by `SpecBuilding._library_finishes` and drawn by `PropKit.lib_profile_mesh` (`grow`: out
  of the box one way; `longer`; `stops`: a chamfer that runs between a foot and a head stop). Window and door
  heads get `Profiles.head_cap`, sills `Profiles.sill` (with an apron under it: the casing's legs end behind
  that), jambs a bead, `posts.prefix` posts a stopped chamfer (saloon B asks for none: its posts stay instanced
  boards). A casing's material has the meta `no_shadow` (`SpecBuilding._lib_material(..., casts)`), and
  `Structure`'s batch of it casts none: a merged batch is one more caster in every lamp's pass.
  It returns the marks; nothing is kept on a member (a Dictionary meta stops a member resting as a row).
  The boxes, their collision, support and breaking are untouched.
- **`StreetGlass.dress`** (`materials.glass.look: "street"`): each pane's mesh on `Layers.VIS_GLASS` with
  `street_glass.gdshader` (thin dusty glass, rippled, more mirror at a glancing angle); the rooms' probes leave
  that layer out; `mirrors` (a box and an eye point in the building's space) each make a **`StreetMirror`**
  (`src/render/street_mirror.gd`): a reflection probe only panes take, taken from the walk under the porch
  roof once the world is there and again on the hour while the camera is within 45 m (`take`: a face a frame, each about 12 ms longer on the pod;
  with no shadows of its own: with them a take drew every lamp's and window light's shadow in reach again,
  120 ms frames on the pod). It leaves people and `Layers.VIS_AIR` out: the screen's own full-frame passes (`LightFinish`, the mosaics, `Outline`) are on that
  layer because, drawn into a probe's faces, they black it out. A pane gives back `face` of the street square
  on and `glance` along it (more than glass's own 8%: the rooms are lit to be seen into). **`InteriorFillPart`** (`src/render/interior_fill_part.gd`): a
  spec's corner cut is left out of the room's indoor fill (`RealLook.inside_building` reads both).
- **`StreetFront.dress`** (`front.street`): `sign` (a member `street/sign` hung under a named beam, in the
  top band so it rests on what it touches: the beam gone, it has no load path; the board is drawn by its
  child `HangingSign`, letters from `SignArt.letters`); `awnings` (a **`StreetAwning`** a named beam: canvas
  sheet, valance and iron frame in one mesh (`awning_canvas.gdshader`; the iron by its colour's alpha), its words
  painted in the cloth's shader from a mask (`SignArt.type_mask`); they cast as one shadow-only mesh, `StreetFront.shade`, each
  its own only while it moves); `glass` (gilt words on the
  panes inside a box: children of the pane, gone with it); `slate` (a member on the wall's boards, drawn by
  its child `FareSlate`); `porch` (the shade under the walk's roof: a **`PorchShade`** a box,
  `src/render/porch_shade.gd`: a reflection probe that mirrors and draws nothing (`intensity` 0, no layers
  taken) and holds `under` of the open fill, eased to the open over `blend` at its faces, so a box stands
  `blend` into the wall behind and the deck over it; its fill follows the environment's every frame
  (`open_fill`: the flat part by its energy, the sky's part as the low sky, the fog's light); never on
  `VIS_GLASS`; not a room, so the eye's exposure stays the street's). All of it is freed and made again on
  a rebuild (meta `street_front`).

**An awning's canvas** (#2312; `src/art/street_awning.gd`, numbers in `config/canvas.tres`): one still mesh until
something happens to it, and no physics body until it falls.

- **`ThinCloth`** (`src/art/thin_cloth.gd`) is the one interface for cloth stretched on something. The rest of the game asks it in a
  line each: `Ballistics.step` (`ball`: holes it, returns the joules lost), `BucketViewmodel._fly` (`met`: a splash
  stops at it), `Structure` (`state`, `changed`, `restore`: key `cloths` in a building's save). `Fittings` passes it by.
  A new cloth (a tent, a wagon's cover) extends it and answers `near`, `take_ball`, `meets`, `save_dict`, `load_dict`.
- **Holes** (`CanvasHoles`): every ball's, in the weave's metres, kept for good; the shader reads a table of 12 cm cells, 8 holes a
  cell (a full one joins its two nearest).
- **Tears** (`CanvasSheet`): a grid (13 cm) whose lines are cut; only the points at a cut are parted, then the garments' solver
  (`ClothCore`, native) is made again from what's left. What's on it is found by an `Area3D` and pushed back by `give` and `drag`; over
  `strength` newtons it tears a cross and goes on, slowed. One awning tears or is remade a tick. The lacing by a tear pulls
  out (`unlace`; the seam round the bar, `unseam`, only as it falls: let go on a hung one, the cloth sags through the iron) and the cloth is made a little longer than its frame (`slack`): that is what lets it hang.
- **Its iron bends** (`bend`: at most four, `bent(point)` in the script and the same sum in the shader's `vertex`; the bar and arms are built in
  lengths so there are points to move): the front bar bows where something goes through, and folds away from the ground where it lands (`_land`).
  The cloth's pins and the shared shadow (`cast_now`) go with it. Bends are in the save.
- **Fire**: flame within `catch_reach` for `catch_seconds` lights it; the burnt edge is the same sum in the script (`burnt`) and the
  shader (`burn_way` must be `burn_up`, `burn_down`); up to `flames` of `FireSystem`'s own small fires ride the edge, and those light the beam and
  the next awning. `Events.doused` puts it out by the litre. All burnt, its iron stands (`spent`).
- **Its beam gone** (`held`, looked at four times a second; a cut beam's pieces count) it comes down itself, a light body turning
  as it falls, most of its lacing and a length of its seam gone (`falls_off`).
- Still again, a torn one's cloth is in the one shadow mesh as it hangs.

Traps: its loose cloth has the whole one's vertex layout, so the first tear compiles no pipeline; a render script that remakes a mesh each
tick with `render_loop_enabled` off hangs Vulkan (nothing flushes the uploads): `disable_3d` instead.

**The valley has no fire** (`FireSystem.in_play`, #458; #1129), so in play nothing lights an awning there yet: `tools/stage_awnings.gd`
(`look_cost.gd --stage=`) adds a fire system of its own, and prints any tick an awning spends over 1 ms beside a fixed sum timed on the same
tick (both slow: the machine, not the awning).

Not yet: a sound for the tear; the bucket line doesn't aim at canvas (it goes for burning members).
