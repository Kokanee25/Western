# Salt Creek: the parts list

Sean, 2026-10-21: **labs measure; parts live in the game.** A lab may build anything to test with,
but nothing it makes counts as done until it's **promoted**: written into the game's shared code
or assets, where every lab, building and scene can use it. This list is every part that has been
promoted, or is waiting to be.

- **Read it before building anything new.** If a part exists, use it; never make a second one.
  If it nearly fits, extend it (and say so here).
- **The test saloon (the Systems Playground) uses only parts marked "in the game"**, never a
  lab's fixtures.
- **A lab's merge updates its rows here:** what it promoted, where it lives, and what proved it.
  A part still inside a lab is listed as "waiting to be promoted", with what promoting it needs.
- Since 2026-11-28 (#1328) each `##` section is its own file in `docs/parts/`; update your rows in the section's file.
- Owners are the lane whose files it lives in (CLAUDE.md "How we work").

Status words: **in the game** (on main, used by the game) · **on a branch** (built, not merged) ·
**waiting to be promoted** (a lab fixture or lab set) · **waiting on Sean** (needs his pick).

## Sections (one file each; read the one you need)

- [Structures (gameplay)](parts/structures.md)
- [Bodies and people (gameplay; characters for the men)](parts/bodies-and-people.md)
- [Guns (the gun lab)](parts/guns.md)
- [Materials and look (art)](parts/materials-and-look.md)
- [Fire (art draws it; gameplay's `FireSystem` and `FireFX` spread and place it)](parts/fire.md)
- [Props (the prop lab, `docs/briefs/prop-lab.md`)](parts/props.md)
- [Sound (the sound lab, `docs/briefs/sound-lab.md`)](parts/sound.md)
- [The train (gameplay; the train lab, `docs/briefs/train.md`)](parts/the-train.md)
- [The Systems Playground](parts/the-systems-playground.md)
