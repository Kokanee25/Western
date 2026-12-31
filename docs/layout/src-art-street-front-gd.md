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
  sheet, valance and iron frame in one mesh (`awning_canvas.gdshader`; the iron by its colour's alpha), painted
  words; the ones still up cast as one shadow-only mesh, `StreetFront.shade`, a fallen one its own; touching its beam alone, so
  `Fittings` drops it when that beam breaks, at its own weight (`fitting_mass`)); `glass` (gilt words on the
  panes inside a box: children of the pane, gone with it); `slate` (a member on the wall's boards, drawn by
  its child `FareSlate`); `porch` (the shade under the walk's roof: a **`PorchShade`** a box,
  `src/render/porch_shade.gd`: a reflection probe that mirrors and draws nothing (`intensity` 0, no layers
  taken) and holds `under` of the open fill, eased to the open over `blend` at its faces, so a box stands
  `blend` into the wall behind and the deck over it; its fill follows the environment's every frame
  (`open_fill`: the flat part by its energy, the sky's part as the low sky, the fog's light); never on
  `VIS_GLASS`; not a room, so the eye's exposure stays the street's). All of it is freed and made again on
  a rebuild (meta `street_front`).

Not yet (PR 2 of #2305): canvas that tears, takes a ball, burns and is saved.
