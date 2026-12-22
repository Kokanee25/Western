## Fire (art draws it; gameplay's `FireSystem` and `FireFX` spread and place it)

| Part | Where it lives | Proven by | Status |
| --- | --- | --- | --- |
| How every fire looks, in three batches: flames, smoke by fuel lit from six sides, embers, shaking air, and a light that keeps step with the flames (#2166) | `src/fire/fire_look.gd` (`FireLook`), `fire_cards`/`embers`/`shimmer.gdshader`, dials `config/fire_look.tres` | `tests/test_fire_look.gd`, `perf_bench --scene=west_fire`, a blind critic (`docs/briefs/flames.md`) | in the game (the only fire) |
| The fire library: a lamp spill, a board, a window, a roof, a burning man and a billow of smoke, each 64 looping frames of 256 off our own Mantaflow fires, with motion vectors | `assets/textures/fire/`, made by `tools/blender/fire/` (`bake_sims.py`, `render_sheets.py`, `sims.json`) | `tests/test_fire_look.gd` (whole, the seam like a step, motion better than a fade), `tools/fire_stage.gd` | in the game |
| Char: cracked black blocks with the heat in their cracks | `src/fire/char.gdshaderinc`, `assets/textures/fire/char_map.png` (`tools/textures/char_map.py`) | `tests/test_fire_core.gd` (its depth), the valley's fire stills | in the game |
| Where flames stand: walls from 30% up, rafters from their middle, the roof and openings first | `FireFX.fire_of` (`WALL_FOOT`), `FireSystem._update_fx` (`FLAME_FIRST`) | `tests/test_fire_fx.gd`, the fire goldens (re-approved 2026-10-22) | in the game |
| Something small and loose alight that moves (a rag): `FireSystem.small_fire` (a spill's patch, `heating` times as hot, moved by its owner, `move_small_fire`, ended by `end_small_fire`) | `src/fire/fire_system.gd` (gameplay's) | `tests/test_barkeep_rag.gd` | on a branch (`claude/gameplay-barkeep-rag`, PR #260) |
