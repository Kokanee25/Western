# Brief: bounce light that survives broken walls (#1579; Sean, 2026-12-05)

Sean's plan on #953 (2026-12-05): one building a week toward near-AAA interiors, every building held to the
undertaker's; first, two shared systems that lift them all. This is one (the other: `material-layers.md`).
**Goal:** lamp, window and sun light bounces off floors, walls and ceilings, so a room's shadows keep their
texture and take the wood's colour, and it stays right when the player holes a wall, blows one out or burns
the place. First user: the undertaker's cellar (#1574); then every interior (#608 folds in here).

## Why rooms read flat or crush to black today

What lights an interior now (`docs/layout/src-render.md`, "Indoor light that knows the building"):
- **The fill:** one `InteriorAmbient` ReflectionProbe a building (taken once at noon, again when the room's
  light changes), a fixed ambient colour and energy; a spec's `light.fill` / `room_fill`. The cellar has its
  own (`CellarAmbient`, `light.cellar_fill` 0.035, #1502). A constant: as bright in the corner behind the
  coffins as under the lamp. Raised, the room goes flat (#829, #1502's fault 3); lowered, the corners crush.
- **SSIL** (`real_dials.json`: radius 3 m, intensity 0.6): bounce in screen space. Only from what's on screen
  and within 3 m of it; nothing from a lit wall behind the camera or round a partition.
- **SDFGI is off** (#643: its cascades scroll and re-voxelise every ~0.8 m walked, the lurch Sean felt).
- **RoomLight** (#608 part 1, `src/render/room_light.gd`, `config/room_light.tres`): virtual point lights
  (Keller 1997). Each lit OilLamp casts three rays (down, up, the nearest wall); a shadowless spot faces into
  the room from each hit, its energy the lamp's falloff x the wood's lightness x `bounce_gain` (1.5), tinted
  by the wood; merged, capped at 24 a room; openings and holes (`Events.member_broken`, a ray grid through
  the broken patch) let the sky or the moon in. It is the right idea, and three things keep it from working:
  1. **It's off.** `Settings.room_light` is false by default; nothing turns it on in the game or in the
     building lab's renders (the undertaker's `render_valley.gd` only calls `redo` if it exists). The
     #1502 critic's "crushed to black" is the look without any bounce at all.
  2. **A cellar isn't a room to it.** `_building_at` takes a lamp only between 0.5 m under the floor and the
     ridge: the cellar's lamps (the lantern, the coffin store's wall lamp) belong to no building, so they
     bounce nothing. One room a building: the parlour's lamps and the embalming room's share one fill.
  3. **Three rays a lamp.** A lamp lights the floor under it, the ceiling and one wall; the far walls, the
     coffins' sides, a partition's back get nothing, and the room's fill doesn't know how much light is in it.

## What bounce light has to do

1. **Shadows keep texture:** a corner a lamp doesn't reach directly still shows its stone, boards or
   coffins' sides, darker by how far round the light has to go (not one flat floor of fill).
2. **Colour bleed:** light off fir and pine goes warm; off whitewash, near white; off dark stone, little and
   grey. From each surface's own library material (and, once `material-layers.md` lands, its soot and dirt).
3. **Follows the light:** a lamp carried, knocked over, put out or smashed; the sun moving across a window;
   a door opened. RoomLight already does this for its bounces.
4. **Survives breaks** (the game breaks buildings): a hole lets light in and lets the room's bounce out; a
   blown-out wall makes the room half outdoors (its fill falls toward the street's); a burnt wall is black
   (bounces almost nothing) and, while burning, is itself a light that bounces. Never a rebake hitch.
5. **No double counting** with direct light, SSIL or the probe; no light through a wall (a shadowless
   bounce spot must stay inside its room).
6. **In budget:** CPU in render CPU's 4.0 ms (rays on the physics tick, spread over frames); GPU measured on
   the runner (`tools/gpu_render.py bench`) and on Sean's PC; no per-board GPU work.

## The options in Godot 4.7

| Option | Breaks and fire | Cost | Verdict |
| --- | --- | --- | --- |
| **LightmapGI** | baked in the editor only; our buildings are built at run time | none at run time | no |
| **VoxelGI** a building | light changes are live, geometry isn't: a break means `bake()` again, synchronous, ~0.1-1 s a room (a hitch) | a 3D texture a building on the GPU (MBs at 128 subdivisions), cone tracing ~1-2 ms at 1080p | no as the system; at most the yardstick for B1 if it fails twice |
| **SDFGI** | follows geometry and fire | the cascade scroll's lurch (#643); leaks and is coarse indoors (0.2 m cells, light through thin board walls) | stays off |
| **ReflectionProbes** updated by area | re-taken when a room changes (`UPDATE_ONCE` on demand; `ALWAYS` is six renders a frame) | a re-take ~ms, spread over frames | as today, for reflections and the base fill, not the bounce |
| **SSIL** (on) | free of breaks | in the budget already | keeps the near, on-screen bounce and contact |
| **A per-room bounce estimate** (RoomLight grown) | the game knows every room, wall, opening and broken member | rays on the physics tick; clustered shadowless lights on the GPU | **the pick** |

Check at B1 whether 4.7 has added anything (a new GI node, probe volumes): if one beats the pick on the
table's columns, say so in the PR before building on.

## The pick: RoomLight grown into each room's bounce

Keep RoomLight (it already follows lamps, openings and holes) and give it what it lacks:
- **On by default under the real look**, and in every building lab render (the switch stays, for the before).
- **Rooms, not buildings:** a spec building's rooms (and its cellar's, the partitions on its flags) each a room with its
  own box; a lamp belongs to the room it's in, below the floor too. A non-spec FalseFrontBuilding stays one room.
- **More rays, clustered:** each lamp a ring of rays (8 round, up, down: 10) on the physics tick, a few lamps
  a tick; hits clustered into the room's few strongest spots (the cap and merge as now). Each spot's colour
  and lightness from the material it hit (the library entry's mean albedo at its age: wood, paint, stone,
  plaster), not the wood's average alone.
- **Each room's fill from its own light:** the room's ambient (its probe's ambient energy, or the spec's own
  fill node) set from the light actually in it: the sum of its bounce spots' power x the room's mean albedo,
  over its surface area, x its enclosure (1 - its open share). A lit room's corners get a little warm
  light; a dark one gets almost none; a holed one leaks. This replaces the constant `cellar_fill` and the
  night fill, which become floors (a minimum) rather than the light.
- **Breaks:** `member_broken` and blasts already re-probe the patch; add the enclosure (each wall's open
  share, from the same ray grid) so the fill falls as walls go; a member charred by fire (`src/fire/char.gdshaderinc`'s
  overlay) bounces at char's albedo; a burning member is a light source the room's bounce counts (fire's own light, not a new one).
- **Sun and windows** (#829's patches) feed the same room total by day.

Spots stay shadowless and face into the room from inside its box, with reach clipped to the room (the
partition stops them). Cost to hold: the room's spots at most `max_bounces_per_room`; the GPU's clustered
light cost grows with spots a pixel, so the bench says where the cap sits.

## The steps (a session each; Opus medium unless it says)

**B1. The cellar (#1574), RoomLight in the undertaker's rooms.** RoomLight on in the undertaker's renders;
spec rooms and the cellar's rooms as rooms (a lamp under the floor found); the cellar's lamps' bounce off the
stone and flags at the scans' own albedo; ten rays a lamp. `cellar_fill` held (#928's whitewash will bounce
more: headroom). **Judged:** the four cellar views (coffins, embalming_shelves, ice, the rack) on software,
before and after; a measure of the dark third (the share of pixels under 0.02 luminance, and the high-pass
energy in the darkest 20%: texture kept); the blind critic's "crushed to black" gone; one GPU sheet for Sean.
`test_room_light.gd`: a lamp in a cellar room bounces; a lamp in one room lights none of the next.

**B2. Each room's fill from its own light.** The room's ambient from its bounce total and enclosure;
the constant fills become floors. **Judged:** saloon B's bar room, the store and the doctor's at night and by
day, beside the undertaker's benchmark; render CPU on every interior view (`perf_bench`'s budget line); GPU
bench on the runner; tests: a room with its lamps out goes dark, a room with two lamps is brighter than one.

**B3. Breaks and fire.** The enclosure from each wall's open share; char's albedo; a burning member's light
counted. **Judged:** a short film (GPU) of saloon B's back wall shot through, blown out, then burning, the
room's light following with no hitch (`tools/walk_frames.gd`-style frame times, no frame over 1.25x the
median from RoomLight); tests: blow a wall out and the fill falls by its open share within a second.

**B4. On for good.** RoomLight on by default under the real look; every interior golden looked at view by
view and re-approved in the same merge (never a blanket approve; the lane file's 69 stale views are their own
fault); `real.sdfgi_indoor` and the night fills retuned or removed. **Judged:** the cheap judge on the
interior views against the AAA references; Sean on his PC (what to try: walk the saloon at night, shoot a
lamp out, blow the back wall).

Not planned: VoxelGI or a custom GPU pass. If B1 fails twice (CLAUDE.md: two targeted fixes, then report),
a one-session VoxelGI spike in the cellar shows what engine GI would give, as the yardstick for the call.

## How it's judged overall

A room reads lit by its lamps and windows, not filled: dark corners darker than the lamp's pool yet still
textured; warm off wood, grey off stone. It holds when a wall goes. Two judge rounds a session at most, then
Sean. Software renders for working rounds; the GPU for night interiors and each step's final sheet (#1565),
each job's cost in the status entry.

## Links

#608 (room light, part 1's history: #618, #829), #1574 (the cellar), #1502 (`experiments/building_lab/
undertaker/results/2026-12-04_cellar_light/`), #643 (SDFGI off), #953 (Sean's plan), `material-layers.md`
(the albedo a bounce takes from a surface), `docs/briefs/red-dead.md` (R1, light with shape).
