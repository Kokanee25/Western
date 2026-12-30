class_name SunShaftTuning
extends Resource
## SunShafts' dials (#1576: the sun through a room's openings and board gaps, and the dust in it).
## config/sun_shafts.tres.

@export_group("Shafts")
## The shaft's light per metre of air it crosses, per unit of the sun's energy, at full dust.
## 0.35 (#2132, the look audit's blind critic: saloon B's afternoon shafts "grey-white smoky ... over the whole left
## third", the bible's "never grey or white shafts"; was 0.55): thinner, so the tone curve leaves them gold.
@export var shaft_gain := 0.35
## What the dust takes of that with the sun low (`SunShafts.low_sun`: all of it with the sun over ~37 degrees, this
## with it on the horizon; the moon's keeps its own). A low sun's beams lie nearly flat across a whole room, so the
## eye looks through all of them at once: #2163's critic at 17:36 in saloon B, "a pink-gold haze over the left and
## middle of the room, not only where the beams cross; the black stove goes milky and nothing is dark". The sun's
## patches on the floor and walls are the sun's own and keep their strength.
@export var low_sun_gain := 0.5
## The moon's shafts and motes by night (#1831), x its light's energy as the sun's are: 1 as the sun's,
## 0 none (the sun alone). 4 (#1831, GPU moon-shafts-2c): at 1 a moonlit room's dust doesn't show at all
## (the moon is ~1/50 of the sun and the night's exposure is the lamps'); 4 reads as faint cool beams
## across saloon B's gallery, 10 as blue smears. The eye's night seeing, not a second light.
@export var moon_gain := 4.0
## The board gaps' shafts by moonlight too (#1838, Sean 2026-12-10: off). Saloon B's gaps are 3-4 cm slits in the
## top 0.3 m of each storey's siding; by the moon they landed as soft blue blobs on the bar room's ceiling, not lines:
## a slit that thin is narrower than the shaft's own soft edge (`edge_soft` + `penumbra`), so its sheet of light has
## no edge left, and the dust's clumps (`clump_scale` 0.55 m) cut what's left into patches. By day the sun's are
## bright enough to read as lines; the moon's ~1/50 isn't. The windows' and doors' shafts stay.
@export var moon_gaps := false
## Henyey-Greenstein's g for the dust (forward scattering: a shaft is brightest looking toward the
## sun; 0 even all round).
@export var phase_g := 0.5
## The phase's share (0 every way the same, 1 the whole phase): a shaft seen side on still shows.
@export var phase_share := 0.7
## The shaft's edge (metres) where it enters, and how much wider it softens a metre on (the sun's
## half degree: 0.0093 m a metre).
@export var edge_soft := 0.012
@export var penumbra := 0.0093
## It fades in over this much of its length (metres) from the wall, and dims along it by the room's
## dust (half its light gone in `half_length` metres at full dust).
@export var fade_in := 0.12
@export var half_length := 9.0
## The dust hangs in clumps (metres across) this much (0 even, 1 clear air between the clumps).
@export var clump_scale := 0.55
@export var clump := 0.8
## How much of the sunlit floor's hue the shaft takes (RoomLight's sun patches: the lit floor's own
## hue, #1669: the air the sun crosses in a room is lit by its floor too, and reads the floor's gold;
## the tone curve bleaches a bright additive light, so the sun's own colour alone read grey-white;
## 0 the sun's own colour, 1 the floor's whole hue).
## 0.95 (#2132; was 0.8): the lit floor's gold nearly whole, the shaft the sun patch's colour.
@export var shaft_warm := 0.95
## Samples along each pixel's ray inside a shaft (full; low takes `low_steps`).
@export var steps := 8
@export var low_steps := 4

@export_group("Apertures")
## The grid each opening is cast in (metres): a cell is lit if the sun reaches it.
@export var cell := 0.12
## A slit (a board gap) is cast in cells this tall.
@export var slit_cell := 0.3
## The most cells one opening is cast in.
@export var max_cells := 120
## Board gaps between these widths (metres) let light in (narrower: shut; wider: a missing board).
@export var gap_min := 0.004
@export var gap_max := 0.3
## A shaft runs at most this far into the room (metres) past where its ray met something.
@export var max_length := 14.0
## Cells share a box only while their runs into the room agree within this (metres) plus this share
## of the longer (#1669: one window's cells stopping on a floor and flying past its edge are two boxes).
@export var run_tolerance := 0.3
@export var run_tolerance_share := 0.15
@export var overrun := 0.25
## The sun moves this far (degrees) before the shafts are cast again.
@export var recast_degrees := 0.5
## Rays a physics tick for all the casting.
@export var rays_per_tick := 240
## Only buildings this near the camera (metres) are cast and drawn.
@export var near := 45.0

@export_group("Dust")
## The least dust in any room, and the most (dustiness 0 and 1).
@export var dust_floor := 0.2
## What a building's dust is with no age known (the spec gives none).
@export var dust_unknown_age := 0.5
## Years at which a room is as dusty as it gets (a spec's `use.years`).
@export var dust_full_years := 25.0

@export_group("Motes")
## Motes a cubic metre of shaft at full dust (low: x `low_motes`).
@export var motes_per_m3 := 140.0
@export var low_motes := 0.35
@export var max_motes := 4000
@export var min_motes := 24
## A mote's size (metres) and how long it lives (seconds); it drifts this fast (m/s).
@export var mote_size := 0.0035
@export var mote_size_spread := 0.6
@export var mote_life := 14.0
@export var mote_drift := 0.012
## It settles this fast (m/s2: dust barely falls).
@export var mote_fall := 0.0015
## Its light: the sun's (shadowed: only in a shaft) x this; a lamp's x `mote_lamp`. (5 since #1669: a mote now spreads
## its light over the pixels it covers, `min_px`, where round 1 drew it as a full-bright dot.)
@export var mote_gain := 5.0
@export var mote_lamp := 0.0
## Each mote's size and light vary (a hash of it): this share are big soft ones (`mote_big` times
## the size, the same light spread wider); the light varies by up to this much either way.
@export var mote_big_share := 0.06
@export var mote_big := 3.5
@export var mote_glint := 0.6
## Out of focus near the eye: a mote nearer than `mote_focus` metres blurs to `mote_blur` of its
## nearness (metres of disc a metre nearer), its light spread over the disc.
@export var mote_focus := 1.6
@export var mote_blur := 0.004
## A mote fades over this much (metres) as it drifts out of its own shaft.
@export var mote_edge := 0.03
## A mote is never drawn smaller than this many pixels (its light spread over what it covers).
@export var mote_min_px := 1.4

@export_group("Stirring")
## What stirs the room (added to its stir, 0-1, which eases away by half in `stir_half_life` s).
@export var stir_footstep := 0.08
@export var stir_walker := 0.05
@export var stir_crash := 0.5
@export var stir_shot := 0.6
## A ball through a board of the house throws its dust and splinters into the room (#2163: the men firing stand
## outside, where their shots stir nothing).
@export var stir_hit := 0.25
@export var stir_blast_kg := 2.0
@export var stir_half_life := 5.0
## The turbulence at rest and fully stirred, and the share of the motes up (more raised).
@export var turbulence_rest := 0.03
@export var turbulence_stirred := 0.45
@export var motes_rest := 0.7

@export_group("Bullet holes")
## The sun through a ball's hole (#2176, Sean's hero moment): a hole the sun gets through has a thin shaft in the
## dust and a spot where it lands, by day only. The most a building shows (the newest holes'), and the most holes
## looked at for them (the newest).
@export var holes_max := 48
@export var hole_tests_max := 160
## A wall's holes are looked at this long (s) after the last ball went through it: their carved shapes come off a
## worker (and are waited for, however long this is). 0.3 until #2163: a slow shot's light came most of a second
## after its ball, the wait and the look both; a burst's still come together.
@export var hole_wait := 0.1
## A hole is looked through across its middle this far apart (m; a 3 x 3 grid of rays down the sun's line), and the
## sun must run at least this far (m) on into the room for a shaft.
@export var hole_probe := 0.003
@export var hole_run_min := 0.25
## A hole the sun's own line doesn't run through still lets it in, as film has it (#2163; Sean's rule of motivated
## light, #2132: the player believes the source, he doesn't measure it). A ball's hole is a tunnel a board thick, or
## a lined wall thick: the sun runs through it only when the shot came within about 25 degrees of the sun's own
## line (5 through a lined wall), so a man shooting level into a room at four in the afternoon made holes and no
## shafts. With this over 0, a hole has its shaft when, from its mouth on the room's side, the sun's line runs on
## into the room, and up that line nothing but the wall itself stands in the way within this far (m): the sun up to
## about 68 degrees off a lined wall's face. Past the wall the line must still be open to the sun (a porch roof or
## a neighbour shades it as before). 0: only a hole the sun truly runs through.
@export var hole_wall_reach := 0.35
## The shaft: the sun's image through a pinhole (critic round 1 of #2163: a box of one width and one brightness
## "read as drawn lines, gold rods"). At the wall it's the hole's own width (the ball's carve, between
## hole_radius_min and hole_radius_max, m), its edge hole_edge_soft; from there it widens by the sun's half degree
## and dims as its area grows, so it's a needle at the wall and a soft beam across the room. Two holes within
## hole_width of one line of the sun are one (a lined wall's two skins). Its fade in from the wall, the light it
## loses a metre and how clumped its dust is.
@export var hole_width := 0.036
@export var hole_radius_min := 0.006
@export var hole_radius_max := 0.016
@export var hole_edge_soft := 0.016
@export var hole_penumbra := 0.002
@export var hole_fade_in := 0.03
@export var hole_extinction := 0.06
@export var hole_clump := 0.6
## The dust lit round the hole's mouth (the bright day through it, scattered forward by the air it has just
## stirred: the aureole round any bright thing in dust): a soft ball this big (m, its radius), this bright beside
## the shaft's own air. 0: none.
@export var hole_aureole := 0.08
@export var hole_aureole_size := 0.028
## Its light per metre of air x the room's dust, never less than hole_dust_min (a pencil crosses only centimetres
## of air, and the air by a wall just shot through hangs with its dust and the powder's smoke), and x 1 + hole_stir
## with the room fully stirred (the shots' own stir, easing off by stir_half_life).
@export var hole_gain := 4.4
@export var hole_dust_min := 0.3
@export var hole_stir := 1.0
## The sun's colour in it, warmed as the room's own shafts are by its sunlit boards (the bible: gold, never grey
## or white).
@export var hole_warm := Color(1.0, 0.76, 0.46)
## The dust's own glow round each pencil (#2163; the blind critic of the hero shot: "rods or arrows stuck in the
## wall: constant width, hard edges, no dust"): hole_halo of the beam's light spread hole_halo_size (m) past its
## edge, light scattered again on its way out of dusty air (a box of its own in the mesh: in the beam's, widened
## to hold it, the march's few steps missed the beam and it drew as beads). 0: the bare beam (as it was, at
## hole_gain 14 and an edge of 3 mm). With the pencil's clumps and motes (hole_fine, below) the beam is gentler
## again, and the spot it lands on brighter (hole_gain 4.4 for 10, hole_halo 0.6 for 1 and 25 mm for 30,
## hole_edge_soft 16 mm for 6: soft right across; hole_spot_gain 2.2 for 1). The dust's first blind critic
## measured the beams' cores at 213 to 228 of 255 and the wood they land on at 135 to 187 (hole_gain 7.5,
## hole_halo 1.5): "the air outshines the sunlit wood", "emissive rods with a bloom halo"; its second, of a
## thinner take (hole_gain 3.8, edge 9 mm, the motes wide of the beam): "hairlines ... no dust; they read as
## wires". These are between the two, by eye on the GPU (docs/screenshots/judge/2026-12-28_light_dust/).
## The sunlit patch is the brightest thing; the air it crosses is seen against the dark.
@export var hole_halo := 0.6
@export var hole_halo_size := 0.025
## A pencil's air (#2163; the hero shot's second critic: "sunlight, but dusty air only by half: each is one
## brightness and width from hole to floor, with no motes, drift"). The dust in finer clumps than a window's
## shafts show (hole_fine_scale, m: a beam a thumb wide crosses one at a time), hole_fine of the way to clear air
## between them, carried on the room's slow air (hole_fine_drift, m/s), so a pencil is bright and faint by turns
## along its length and the turns move. hole_fine 0: one brightness (as it was); at 0.85, tried first, a far
## pencil broke into dashes ("strings of beads", the same critic): the beam stays whole, uneven.
@export var hole_fine := 0.4
@export var hole_fine_scale := 0.22
@export var hole_fine_drift := Vector3(0.012, -0.005, 0.008)
## Its motes (hole_mote.gdshader): this many a metre of pencil (low: x low_motes), a building's at most; each
## wanders a tube hole_mote_tube times the beam's width there, faint in the glow, flaring as it crosses the beam
## (at the windows' motes' pace, size and blur: mote_drift, mote_fall, mote_size...). Its light: the pencil's
## there x hole_mote_gain x the room's dust (as the pencil's own). The air's clock, the clumps' and the motes',
## runs 1 + hole_air_stir times as fast with the room fully stirred. hole_motes_per_m 0: none.
@export var hole_motes_per_m := 80.0
@export var hole_motes_max := 2400
@export var hole_mote_tube := 1.6
@export var hole_mote_gain := 3.0
## A pencil's motes beside a window's (x `mote_size`), the most one is drawn (pixels across, its blur with it) and
## the distance they are gone by (m, fading from half of it): sparkles on the beam near the eye, none to bead a
## far one (the dust's first blind critic, #2163).
@export var hole_mote_size := 0.7
@export var hole_mote_most_px := 5.0
@export var hole_mote_far := 8.0
@export var hole_air_stir := 3.0
## The spot where it lands: the sun's own image through the hole (the hole's width, never under hole_spot_size, m, + 0.0093 m a metre of
## its run: the sun's half degree), in the colour of what it lands on x the sun's energy x hole_spot_gain; the most
## a building shows.
@export var hole_spot_gain := 2.2
@export var hole_spot_size := 0.03
## The holes' sun given back to the room (#2163): where the pencils land, the boards give some of their light
## back, so a wall shot to a sieve lights the room it's shot into (the afternoon sun through a 12 mm hole is some
## 11 lumens; forty holes on boards that give a third back are a lamp's worth, low by the wall). With the room's
## windows boarded the shafts hung in a black frame. The landings, merged by where they lie (within
## hole_bounce_merge, m) and the way they face, are at most hole_bounce_max shadowless spots facing into the room,
## as RoomLight's day bounces are: each hole_bounce_gain a hole x the sun's energy x the landing's lightness,
## never over hole_bounce_most; reaching hole_bounce_reach (m). hole_bounce_gain 0: none. Set by eye under grade
## A's toe (0.02 a hole, the first try, left the room on the black floor with forty holes in its wall; 0.15 and
## 0.45 lit a wall the shafts cross flat and pale once a lamp was lit in the room): one hole lights nothing to
## speak of, ten are a dim lamp's bounce, and a sieve is held at the most.
@export var hole_bounce_gain := 0.1
@export var hole_bounce_most := 0.3
## How far its light takes the landing's own hue (0 the sun's colour, 1 the boards' own): all of it turned a room
## of red fir the colour of oxblood, wood lit by wood's light twice over (as RoomLight's day_bounce_tint).
@export var hole_bounce_tint := 0.45
@export var hole_bounce_max := 3
@export var hole_bounce_merge := 1.6
@export var hole_bounce_reach := 5.0
@export var hole_spots_max := 24
