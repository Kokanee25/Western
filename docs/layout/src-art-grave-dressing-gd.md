## src/art/grave_dressing.gd

`GraveDressing` (art's, #2163, the funeral at dawn; `tests/test_grave_dressing.gd`): the dug earth at a grave,
drawn only, all in one material whose colour is in the vertices (`DAMP` to `DRY`; `YARD` for settled earth).

- `heap(size, seed)`: the spoil at a new grave's head, a ridge at the angle of repose with barrow-load wander,
  lumps and grit, a spill that thins out past its foot in crumbs (the mesh dips under the ground between them)
  and its own `Clods`. The funeral's (`src/missions/funeral.gd` `_make_place`: its solid `GraveEarth` box stays
  under it, undrawn).
- `rim(size, width, seed)`: the hole's lip, a ragged bank from a hand to two hands wide that crumbles up to 5 cm
  in over the hole's edge, with clods. The funeral's `OpenGrave`.
- `clods(spots, seed)`: loose lumps, 4 to 12 cm, one MultiMesh.
- `mound(shape, tone)`: an old grave's settled mound, six shapes each made once, a unit across and high (scale
  it). `Cemetery._graves` lays one a grave.
- `spade(length)`: the gravedigger's spade stood in the heap.

**Not the ground's own earth.** `Ground.take` and `Ground.put` dig and heap real earth in the ground's own
material (a blast's crater, a dug-up grave), but a take is a round bowl: a grave is a box 2.3 by 0.95 m with
upright sides, and the funeral's hole is still a dark patch on undug ground. A box-shaped take and the funeral
dug with it are gameplay's; the heap and the lip here are the dressing until then.
