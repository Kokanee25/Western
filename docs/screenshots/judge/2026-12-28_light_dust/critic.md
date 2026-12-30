# The dust in the bullet-hole shafts (#2163): the blind critic

One critic a round, blind, as for the hero shot (`../2026-12-27_light_hero/critic.md`): the look bible
(`docs/concept/look-bible/`: its README, Remington's "Fired On", Russell's "Smoke of a .45" and "The Poker
Game", the Trinidad saloon photograph), the moment in three sentences (inside an undertaker's showroom on a sunny
afternoon, its windows boarded, when men in the alley start shooting through the board wall; the sun on that
wall's far side; the room's one wall lamp lit), the rule of motivated light, and nothing about what changed. It
was told to leave out that there are no people and no sound, and the blocky white shapes and small cubes at the
holes (gameplay's splinters and the daylight seen through the carve). Every frame is the valley's undertaker's
on the GPU at 1280x720.

- **Pairs**, the take before this piece and the take with it from the same camera at the same instant, as A and
  B in an order it wasn't told: three stills after the firing (wide; close along the beams; along the shot wall)
  and two frames of the film (12 s and 19 s).
- **Eight frames in order from each film**: the room's lamp turned low (film 1) and at its full light (film 2).

## Round 1 (2026-12-28; the films of jobs `light-dust-1f`, lamp low, and `light-dust-1b`, lamp at full): the dust in four pairs of five, and the beams a narrow FAIL

`pairs_r1.jpg`, `film_r1.jpg`. The key, kept from the critic: the take with the dust was B in pairs 1 and 4, A
in 2, 3 and 5. The take before it is the film of job `light-hero-5`.

- **It chose the dust in four of the five pairs** (2 "fairly sure": "both read as sunlight in dusty air: soft,
  widening, the wall seen through them. A's sparse motes make the air"; 3 and 4 weakly; 5 a toss-up) and the take
  before it in pair 1, weakly: from across the room the specks "cut the far, thin beams into dashes (dotted
  lines, strings of beads)". Without the dust the beams read as "taut glowing wires", "ruled neon tubes", "a
  flawless glowing bar".
- **The beams alone: FAIL, narrowly.** "Colour, geometry and landing patches are right. The value order, the
  ruled width with halo, and specks that are too big near and chop the beam far are wrong":
  1. **The air outshines the sunlit wood** (rules 6 and 10): the beams' cores measure 213 to 228 of 255, the
     patches they land on 135 to 187, no brighter than the lamp-lit post, so the beams read as "emissive rods
     with a bloom halo".
  2. **The motes are too big near the eye and too bright**: "a sparkler more than dust"; they should be "smaller
     and dimmer, sparkling over a continuous faint beam and never cutting it", and fade with distance.
- **Both films FAIL**, on the beams and on two things that are not this piece's:
  - *Rule 11, the darks*: 40 to 54% of each frame under 10 of 255 with the lamp low, 29 to 52% at its full
    light (the saloon photograph 3.2%, "The Poker Game" 0.5%, "Fired On" 0.2%); the darks' hue is right (umber).
    At full light the room can be read before the firing; with it low the near coffin and the left third are
    lost. **From the third frame the two films are the same picture** (measured here too: 1 level apart from
    6.5 s): the first ball goes through the lamp and puts it out. How dark the room is stays Sean's (#2250, call
    13), and the lamp's setting only shows before the first ball.
  - *Motivated light*: the hard warm pool with a crisp arc on the back wall, which it could find no source for
    (the slot over the window boards: RoomLight's window cone, the piece after the low sun), and the slot itself
    near-white with a blue-grey halo. Frames 1 and 2 "read as a night interior, with no daylight leaking between
    the window boards".
  - Also: every hue between 17 and 51 degrees (the desk's red the only colour); the cubes' square shadows on
    the wall as the first ball comes through (gameplay's debris).
- Within the rules, by its measure: the beams' colour (hue 40 degrees, not grey), the lamp's gold, nothing
  clipped, the grain.
- Its three changes: a believable daytime source and the darks lifted with it (slivers of sun and sky between
  the window boards and at the door); each sun patch the brightest thing and the beam's core in air well below
  it, softer and without the halo; the motes smaller and dimmer over a continuous faint beam.
- Its blind was whole by its own word: nothing told it which take was which or what was changed.

## After round 1

- **The sunlit patch brighter than the air**: the pencil's light per metre of air about half (`hole_gain` 3.8
  for 7.5), its glow less (`hole_halo` 0.6 for 1.5), its edge softer (9 mm for 6), and the spot it lands on
  twice as bright (`hole_spot_gain` 2).
- **The beam whole**: the clumps cut less of it (`hole_fine` 0.4 for 0.85), so a far pencil is uneven, not dashed.
- **The motes small**: 0.7 of a window's, never drawn over 5 pixels (out of focus near the eye they were discs),
  less than half as bright, and gone by 8 m from the eye (`hole_mote_size`, `hole_mote_most_px`, `hole_mote_far`).
- **Not this piece's**: how dark the room is (Sean's, #2250); the slot's pool and its blue-white bloom
  (RoomLight's window cone, its own piece); the cubes (gameplay's debris).

## Round 2 (2026-12-28, the last; the film of job `light-dust-2`, the lamp at its full light): round 2's take in three pairs of five, and the beams FAIL again, the other way

`pairs_r2.jpg`, `film_r2.jpg`. A fresh critic, the same references and rule; told also that the first ball breaks
the lamp, and to give no verdict on how dark the room is (the director's, decided apart), only its measure. The
pairs: round 1's take (job `light-dust-1b`) against round 2's, the same three stills and two film frames. The
key, kept from the critic: round 2's take was A in pairs 1 and 4, B in 2, 3 and 5.

- **It chose round 2's take in three of the five pairs** (1 weakly, 4 "fairly surely": "clean pencils, wiry near
  the wall and convincing where the big one widens", where round 1's is "a sparkler or tracer: lumpy beaded core,
  large white motes"; 5 weakly: round 1's is "past the limit: fat neon tubes and comet blobs") and round 1's in
  two (2 "fairly surely": "sunlight in dusty air: soft warm bands with fine motes", round 2's "the same thing
  thinner and paler, a faint tan veil, but still sunlight"; 3 weakly: round 1's "light in air, but as glowing
  rods with haloes, brighter than what they strike", round 2's "cream string strung across the room, with no
  dust").
- **The value order, measured**: in round 1's take the air outshines the wood it lands on by 20 to 120 levels;
  in round 2's the wood is the brighter along the beams (212 to 219 against a core of 162) and level along the
  wall, and the air still leads by 20 to 70 from the floor, looking up the beams toward the holes. Colour within
  the rules in both (warm cream, nothing clipped, no grey or blue).
- **The beams: FAIL**, in the takes it preferred. "The colour and the tie from hole to patch pass. They fail on
  dust (the thin takes have none, the dusty ones have glitter and haloes) and on air brighter than the lit
  wood." In the film (round 2's take): "hairlines of constant width and brightness with no dust; they read as
  wires" (frames 3 to 8, rule 6); the first beam crosses the lamp's glow at full strength with no lit patch to
  be seen; one beam three times its neighbours' width; the big central beam fades out in mid-air toward the
  camera; a dim disc in the black left of the leaning lid (a pencil's patch on the unlit wall); the patches
  "tiny crisp decals that throw no bounce".
- Not the beams': the cone-edged pool on the holed wall and the gold lid after the lamp breaks ("an unseen spot
  lamp": the slot over the window boards, RoomLight's window cone); the slot blue-white. Near-black (under 16):
  41 to 60% of the film's frames.
- Its three changes: the patch the brightest thing (the air's cores about half its value; the patches larger,
  soft-edged, throwing a warm bounce); the pencil "a soft-edged body with no halo, as wide as its hole and
  spreading slightly, brightness drifting gently along it" (round 1's softness in pair 3 "without its glow is
  the upper limit"); the motes fine, sun-coloured and only inside the pencil, no beading or dashes.
- Its blind was whole by its own word.

## After round 2 (no third critic: by measure and by eye, and Sean's call)

Two rounds is the limit, and they failed the beams from opposite sides: round 1's take is glitter and glowing
rods, round 2's is wires with no dust. Five sets of dials between them were drawn in the same shot room on the
GPU (`light-dust-3c`: `tools/lighting_bakeoff/variants/hole_dust.json`, the sets `r1`, `between`, `body`, `glow`
beside round 2's), and the dials are now between the two: the beam soft right across (`hole_edge_soft` 16 mm
for 9), a little more of it (`hole_gain` 4.4 for 3.8), its glow drawn in (`hole_halo` 0.6 over 25 mm for 30),
the motes back inside the pencil (`hole_mote_tube` 1.6 for 3) and a little brighter (`hole_mote_gain` 3 for
2.2), the spot `hole_spot_gain` 2.2. A beam with no glow at all (`body`) lost the air round it and read as a
painted line.

The film of it, in the valley's undertaker's (`light-dust-4`, the lamp at full until the first ball breaks it):
https://raw.githubusercontent.com/Kokanee25/Western/gpu-renders/light-dust-4/hero/hero_shot.mp4

Measured in the films at 15 s and 24 s (luma of 255: the brightest thousandth of the frame, which is the beams'
cores, and the brightest hundredth, which is the lit wall and the patches with them):

| take | cores | wall and patches |
|---|---|---|
| A, round 1 (`light-dust-1b`) | 214, 215 | 170, 174 |
| B, round 2 (`light-dust-2`) | 197, 198 | 142, 149 |
| C, between (`light-dust-4`) | 201, 202 | 145, 151 |

By eye (`takes.jpg`: the three films at 9, 15 and 24 s): C's beams are soft-edged and a hand wide near the
camera where B's are hairlines, without A's bloom or its beads; the far beams are still thin and even, and the
cores still outshine the wood they land on from the floor, looking up the beams toward the holes (the second
critic's ask, air at half the patch, would take the dust out of them again). Which of the three is the game's
is Sean's call: 15 on #2250.
