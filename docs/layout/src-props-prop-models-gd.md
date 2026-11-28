## src/props/prop_models.gd

- `src/props/prop_models.gd` (`PropModels`): every manifest prop modelled in code (lathe, loft +
  boxes, UVs in metres, on `PixelArt.material()`); `PropLibrary` uses them where there's no .glb;
  `OilLamp` draws `PropModels.lamp()`. `loft(rings)` skins rings of points (flat-shaded quads,
  `_ring` ellipses tilted square to a path, `_arc` a part of one, `_limb` a tapered bar between
  two points): the **horse** (docs/ART_REVIEW.md §3.5: a lofted body, an arched neck and long
  head on tilted rings, a mane, tail, legs with knees and hocks, a blanket and stock saddle on
  arcs over the barrel, a headstall; ~900 faces) and the **hay bale** (a bulging rounded block,
  twine bands, loose straws). `tools/prop_views.gd out.png [--close]` shows the manifest props;
  `--street` the street's code models (horse from three sides, hay, crate).
- `PropModels.mirror()` (`prop:mirror`, the back bar's glass): `src/props/mirror.gdshader`, the room in
  front of the glass painted from the reflected view ray (haze, lamps, posts, gallery, beams), no probe.
