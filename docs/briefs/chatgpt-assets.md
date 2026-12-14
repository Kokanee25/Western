# Brief: assets made by ChatGPT (#1931, Sean 2026-12-14)

Numbers come from the repo (`docs/briefs/prop-factory.md`, `prop-lab.md`, `src/props/prop_library.gd`, `tools/blender/props/common.py`, `metal.py`, `config/frame_budget.tres`). Where the repo has none: **proposed**. ChatGPT can't read the repo, so the paste-ready part says everything; the checking part is ours.

## Paste this into ChatGPT (Sean)

**You are making game assets for Salt Creek**, a first-person Western set in Colorado in 1882, in Godot 4.7.2. Grounded and gritty, with humour. Things break: wood cracks along its grain, glass shatters, men are thrown into furniture. Players stand a metre from a counter, so close-ups matter. Nothing may be anachronistic (a few years past 1882 is fine).

**Conventions.** Metres. +Y up. The prop's front faces +Z (glTF's own front). Origin: on the floor at the centre of the base (a wall prop: centre of its back; a hinged part: at its hinge). Real-world size, taken from a period catalogue, not guessed. Export GLB (glTF 2.0, +Y up, materials embedded, no cameras or lights, applied transforms). Meshes: one object per part, named for the part (`Body`, `Hopper`, `Handle`, `Drawer`, ...). UVs unwrapped, no overlap, and texture density near 32 texels a metre at least (props are seen close): one 1024 px atlas for a small prop. Maps: **albedo** (sRGB, no baked lighting or shadows) and **ORM** (R occlusion, G roughness, B metallic; linear), PNG; normal map only if needed (OpenGL, +Y). No vertex-colour dependence. Folders: `<id>/<id>.blend`, `<id>.glb`, `<id>_albedo.png`, `<id>_orm.png`, `previews/`, `README.md`; ids are lowercase with underscores. Collision: we build it from the parts; don't deliver any. LODs *(proposed)*: LOD0 only for hand-held and counter-top things; furniture and larger get LOD1 (~40% of the triangles, used past 10 m) named `<id>_LOD1.glb`.

**Budgets** (triangles for LOD0; texture memory: a 1024 px map is about 4 MB uncompressed, so albedo + ORM at 1024 for small things, 2048 only for large): hand-held 0.5-1.5 k; counter-top 1-3 k; furniture 3-6 k; large piece 6-10 *(proposed)*. A prop placed many times shares one material and one atlas, so don't give copies their own textures; the game draws them together. A prop that wastes triangles on what a texture shows from 3 m will be sent back.

**Things that break.** A breakable thing is a kit of separate solid pieces, never one fused mesh: wood as its own piece with its **grain direction marked** (an empty named `Grain_X`/`Y`/`Z`, *proposed*; carving and trim as a thin layer on its piece); brass, iron, glass and mirror as their own parts. What doesn't break (cast iron, stone, a tin) may be one piece, or a few for moving parts.

**Never.** No paid or licensed assets in anything you deliver (the Western Bundle trap: the earlier coats were fitted to its paid sheriff; none of its files, meshes, textures or skeletons may appear, even in preview renders). No real brand names or logos, no copied models, no reused stock textures. Credit every source and its licence (CC0, CC-BY, MIT, Apache-2.0 only).

**Deliver one zip per asset:** the .blend, the GLB, the textures, previews (front, side, three-quarter, close-up; each at 1, 3 and 10 m in a neutral grey scene), and a short README: real size in metres, triangles and texture sizes per LOD, the references used (photos and catalogue pages, with links), and what is documented versus your artistic licence.

**Job 1: the coffee grinder.** A period counter-top store mill (1880s: cast iron frame painted red or green and worn, two iron wheels either side, a japanned or brass-banded hopper on top, a crank handle, a small drawer below, a bolt-down base). Size from a real catalogue page (Enterprise or Arcade-type mills of the time are the sort; make it your own shape, no brand). One piece for the body, wheels and hopper; the handle and the drawer may be separate. Budget 2-3 k triangles, one 1024 atlas. Sits on the general store's counter, seen from 0.5-3 m.

**Job 2: the general store's printed art.** Five to seven *made-up* brands (coffee, flour, tobacco, whiskey, soap, baking powder, and the store itself), period typography and chromolithograph colours (vermilion, chrome yellow, emerald, Prussian blue, cream, maroon). Check each name against real 1880s companies so none is real; note the check in the README. PNGs at the sizes we use (*proposed*): can and box labels 512x768, tin lids 256, crate stencils 1024x512, one wall sign 1024x512 (and 2048x1024 if lettering is small), each with its layered source (PSD/XCF/SVG). Lettering readable at 1 m.

## How we judge it (ours)

A Claude session imports the zip, places it on the general store's counter in the valley (`assets/props/models/<id>.glb`, a kit file drawn from it: `"model": "glb:<id>"`), renders it beside our own props by day and lamplight (`tools/prop_views.gd`, the valley render), and checks: scale and pivot, triangle and draw cost against `config/frame_budget.tres` (everything not people, physics, structures, fire or render ≤ 1 ms; a prop in the shop is batched), no files from the bundle, credits in `CREDITS.md`. A fresh critic with only the references and the renders lists the five biggest differences; Sean sees the sheet. **Pass, fix (what to change), or fail (why).**

## Already in the game (a hero replaces it)

`coffee_mill` (G2, `tools/props/store_g2.py`, baked; not yet in the game) is the stand-in the grinder replaces: the new one must look better beside the store's tins and sacks, or it isn't taken.
