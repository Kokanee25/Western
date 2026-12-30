class_name RoomLightTuning
extends Resource
## RoomLight's dials (issue #608 part 1, structure-aware indoor light): the lamps' bounce, each
## room's own fill, the openings' sky and the room's haze. config/room_light.tres; the lab's
## variants (experiments/light_lab/) try others.

@export_group("Bounce")
## A bounce light's energy over what its patch is given back (the lamp's energy x the patch's
## share x the surface's lightness): over 1 is art's (the painting's warm rooms), 1 the physics.
@export var bounce_gain := 1.5
## The bounce's half angle (degrees): under 90, so it never lights the surface it comes off (that
## surface has the lamp's own light: no double counting).
@export var bounce_spread := 78.0
## Its reach, over the lamp's range (never under bounce_reach_min metres): short, so a floor's
## bounce stays low and the roof stays dark (round 1's 0.9 lit the roof as bright as the floor).
@export var bounce_reach := 0.6
@export var bounce_reach_min := 2.0
## Off the surface into the room (metres): far enough that a wall beside a floor bounce isn't
## burnt by it (trial 1's red blotches at 0.08; the lab's results/2026-11-03_r1/).
@export var bounce_offset := 0.25
@export var bounce_attenuation := 0.5
@export var bounce_angle_attenuation := 1.2
## Bounces light the haze this much (the lamps' own light does the pools).
@export var bounce_haze := 0.0
## Bounces of different lamps nearer than this (and facing the same way) are one light.
@export var bounce_merge := 1.2
## The most bounce lights a room keeps (the strongest).
@export var max_bounces_per_room := 24
## Weaker than this, no light.
@export var min_bounce_energy := 0.01
## How much of the surface's own hue the bounce takes (0 the lamp's colour, 1 lamp x surface: the
## saloon's red-brown walls bounced a hot red at 1).
@export var tint := 0.0
## A surface with no texture to read (props, the ground): this colour.
@export var default_albedo := Color(0.42, 0.3, 0.2)

@export_group("Room fill")
## The room's flat fill at night with the bounces on, over what it was (they do its work now).
@export var ambient_scale := 0.5
## And its colour: dark amber, not the flat gold.
@export var ambient_colour := Color(0.95, 0.6, 0.32)
## The fill follows the room's lamps: put half out and the night fill halves.
@export var ambient_follows_lamps := true
## The fill from the room's own light (docs/briefs/bounce-light.md B2; a building whose spec's
## `light.bounce.fill` asks): 1 on, 0 the constant fills above (the lab's before).
@export var bounce_fill := 1.0
## The fill from the light in the room: what its lamps put on its surfaces (their rays' flux) x the
## room's mean albedo over (1 - it) (the sum of every bounce after the first, Sillion & Puech's
## "ambient term"), over the room's surface, x its enclosure (1 - its open share). 1 is the physics; 4 is
## art's (#1611 on the GPU: at 1 and 2 the real look's grade still swallowed the fill, the cellar's walls
## facing away from its lamps black; at 4 they show their stone, darker than the pools, and nothing reads flat).
@export var fill_gain := 4.0
## The same for the sky through its windows by day (their spots' light at full daylight, over the spots'
## cones, as it's spread in them: RoomLight.lobe): 3.33, for the sun's patches and the sky that comes in wider than
## the spots (the doctor's noon fill 0.13 against the 0.1 it was approved at, the undertaker's 0.14 against 0.14;
## 2 while the cone was counted as evenly lit, the same level).
@export var fill_window_gain := 3.33
## The least fill, over the building's own night / day constants (`night_ambient`, `day_ambient`,
## a cellar's `cellar_fill`): a room with every lamp out is dark but never black.
## A spec's rooms with their own fill (`light.fills`, RoomLight._room_zones): off, the house's one fill in them
## (the lab's before).
@export var room_fills := true
@export var fill_floor := 0.15
@export var fill_day_floor := 0.5
## The most a room's mean albedo counts for (the sum's 1 / (1 - it) runs away near 1).
@export var fill_albedo_max := 0.7

@export_group("Openings")
## Sky through an opening by day: its energy for a metre square at full daylight, and colour.
@export var opening_day_energy := 0.35
## What the sky gives of that with the sun low (`RoomLight.sky_level`: all of it with the sun over ~37 degrees,
## this with it on the horizon). The sky's own light falls with the sun (a clear sky gives a third at ten degrees
## of what it gives at noon), and it's the low sun that lights a room then: #2163, saloon B at 17:36 with every
## window's sky still at noon's strength was flat and pale, median 45%; without them it was the look bible's
## rule 5, "a low sun's long shadows, the rest in warm dark".
@export var day_window_low_sun := 0.25
## What a window gives through the twilight, of its noon light (`RoomLight.dusk_level`, #2163): this from the low
## sun down to the sun 1 degree under, then down with the sky to nothing at 12 under, as the street's own light
## goes (RealSky's twilight: the eye opens as the day fails, so the sky is still a light to it). A window's light
## went by DayCycle's `daylight`, a tenth at sunset and nothing 13 minutes after: a room's windows were dark
## under a sky that lit the street for fifty minutes. 0: as it was.
@export var day_window_dusk := 0.25
## And its colour by then: the dusk sky's soft grey-blue (the sun's warmth goes with the sun).
@export var dusk_window_colour := Color(0.72, 0.8, 1.0)
@export var opening_day_colour := Color(0.82, 0.88, 1.0)
## By night the moon's (DayCycleConfig moon_window_*), for a metre square over a front window's.
@export var opening_night_gain := 1.0
## The night sky's own light through an opening with no moon up (#1801: starlight and the sky's glow, so
## a moonless room's darks read as night, not murk), as a share of a high full moon's. 0 none.
@export var opening_night_sky := 0.0
## By night a daylight room's openings aimed this many degrees down, just under their heads, so the sky's
## light falls as a cool pool on the floor by each window (#1801; the night rule: the moon an accent), not
## the day's level wash across the room. 0: the day's aim kept at night.
@export var opening_night_tilt := 0.0
## The most a single opening lets in, over a metre square's (m2; its light grows with the square
## root of its area up to this). 12 since #1053: a storefront's show window (3.4 x 3 m) lets in more
## than a house window; at 2.5 bigger glass added 2% (#1052).
@export var opening_max_area := 12.0
## Smaller holes than this (m2) let in nothing worth a light.
@export var hole_min_area := 0.03
## The grid a broken wall is probed on (metres), and the most cells a region is probed in.
@export var hole_cell := 0.12
@export var hole_max_cells := 144
## Rays a physics tick, at most, probing holes.
@export var hole_rays_per_tick := 48
## Wait this long after a break before probing (the pieces fly clear).
@export var hole_delay := 0.4
## Looked at again this long after the first (B3, #1629: a blown-out wall's boards were still in it at
## 0.4 s and gone by 1, and the fill waited for the look at 2.5 s), and once more `hole_settle` after that,
## with the rubble down.
@export var hole_recheck := 0.3
@export var hole_settle := 2.5

@export_group("Daylight (a spec building's rooms, #829)")
## A building that names its openings and its light (a spec's `light`, RoomLight's `daylight`
## rooms) has its windows light the room, not the wall under them: each window's sky spot sits at
## day_window_height of the window up, aimed day_window_tilt degrees down from level, across the
## room (its reach the distance to the far wall times day_window_reach_over, between the two
## limits: the engine's range window, (1 - (d/reach)^4)^2, has a light at a fifth by 0.87 of its
## reach, so the far wall needs about twice its distance), falling off with distance (the window
## side bright, the far side dim). The sky through a
## window is a big soft source low in the wall: its light runs across a room, not down it.
@export var day_window_height := 0.6
@export var day_window_tilt := 18.0
## Or, over 0, aimed at the floor this share of the way to the far wall (a high window steeper, a
## low one flatter: the sky comes down through a window onto the floor in front of it), its tilt
## between day_window_tilt_min and day_window_tilt_max.
@export var day_window_aim := 0.6
## A daylight room's windows cast shadows by day (the desk's on the wall beside it; and a partition stops
## a window's light, so it lights its own room, not the next: judge round 1 of #829, "no shadows,
## nothing shows where the light comes from"). Doors don't (they stand open or shut).
@export var day_window_shadows := true
## Only while the eye is in the building or within this of its walls (0: always), `day_shadow_slack` further once it
## is (#2163). The viewport's shadow atlas holds 64 lights (scenes/main.tscn) and every daylight building's every
## window asked for a place: in saloon B at noon 21 of its own and 57 of its neighbours', and it was the saloon's
## that went without, so the room was shadowless and flat (the blind critic chose the older render for its cast
## shadows). From further off a room is a glimpse through its glass. And of the buildings that near, the nearest
## always (the one you're in), the next while they all fit in `day_shadows_most` windows (48 of the atlas's 64, the
## rest left to the lamps): in the doctor's by the hotel 14 and 44 and a third's asked for 65.
@export var day_shadow_near := 6.0
@export var day_shadow_slack := 2.0
@export var day_shadows_most := 48
## And their colour: the sky's is opening_day_colour (pale blue: the rooms read a blue-grey wash
## to the judge, round 1); a daylight room's windows take this, near white.
@export var day_window_colour := Color(1.0, 0.97, 0.92)
@export var day_window_tilt_min := 12.0
@export var day_window_tilt_max := 50.0
## Its cone, and the cone's edge below: 78 degrees and 1 (#2163's critic, round 1: "a razor-edged diagonal curve"
## on the wall beside a window, the cone's edge at 62 degrees where a window still gives half its light). With an
## edge of 1 the engine's cone is a cosine about the window's axis, which is what a window is (the sky through it
## a diffuse source: Lambert's law), all but gone at 78; the light is the same (RoomLight.DAY_LOBE), spread as a
## window spreads it. Were 62 and 1.5. (85 was tried for the cone's edge, #2163: a shadowed spot's shadow map is
## a perspective of twice its cone, and past 80 it breaks up into blocks on a ceiling; at 89 on the pews.)
@export var day_window_spread := 78.0
## The most a day window's cone itself leans down (degrees), whatever its aim (RoomLight.day_axis): 16, which is
## 90 + day_window_back - day_window_spread, the steepest that keeps the whole cone. Its bounce off the floor
## still lands where it is aimed. 50: the before (the cone followed the aim and was squeezed, and its edge showed
## on the next wall: the church's blind critic).
@export var day_window_axis_max := 16.0
## A steeply aimed window's light, kept as it was (1) or let up to the whole cone's (0): squeezed, its cone held
## less (0.69 of it at the church's 31 degrees), and each building's `window_day` was set and judged with that.
@export var day_window_steep_keep := 1.0
## How far past straight down a day window's cone may point back at its own wall (degrees): the cone is narrowed
## to it as the spot tilts (RoomLight.day_spread). 4 (#2163): at 78 with the spot tilted 45 in a small room the cone
## reached 33 degrees back, and its inverse-square light fell on the lower sash from centimetres off.
@export var day_window_back := 4.0
## 2 and reach_over 1.4 (#2132, the look audit's blind critic, its top gap: the day interiors "lit flat end to end";
## GPU look-audit-2132-diag/-win: saloon B's bar room by day with its windows' sky off goes black, with the day fill
## or SSIL off it doesn't change): the inverse square, as saloon B's lamps (#1768), and the far wall at about 0.7 of
## the reach, so the window side is bright and the room falls off to dark behind (bar room L* median 40 -> 20,
## the 1880s bar-room photograph's 32). Were 1.4 and 2.0.
@export var day_window_attenuation := 2.0
@export var day_window_angle_attenuation := 1.0
@export var day_window_reach_over := 1.4
@export var day_window_reach_min := 3.0
@export var day_window_reach_max := 10.0
## The sun through a window: where its rays land (a grid of sun_patch_rays x sun_patch_rays over
## the window, each tested against the sun outside: a porch roof shades it) a soft spot faces
## back into the room off the patch, the light the sunlit floor gives back (instant radiosity's
## virtual point light, as the lamps' bounces). Its energy is the sun's x the window's area seen
## by the sun x the share that gets in x the patch's lightness x sun_patch_gain (1/pi is a
## Lambertian patch's; more is art's).
## (#1639: 2.5 -> 3.5, the sunlit floor by the reference's door lighting the room round it; off at night)
@export var sun_patch_gain := 3.5
@export var sun_patch_rays := 3
@export var sun_patch_spread := 80.0
@export var sun_patch_reach := 4.5
@export var sun_patch_offset := 0.3
@export var sun_patch_attenuation := 1.0
@export var sun_patch_angle_attenuation := 1.0
## How much of the patch's own hue its bounce takes (0 the sun's colour, 1 sun x surface).
@export var sun_patch_tint := 0.5
## Recast when the sun has moved this much (degrees).
@export var sun_patch_degrees := 0.5
## A window is a wide soft source, not a point (#2176: a window's spot threw razor edges, a door leaf's and a frame's
## shadows as hard patches on walls with nothing to explain them; VoxelGI's picture in #2175 the target). The spot's
## size (m) over the window's shorter side: the engine's soft shadows spread an edge by how far it falls behind what
## casts it (RealLook turns the filter on, `positional_shadows`). 0: a point, as before.
@export var day_window_size := 0.5
## The windows' bounce by day (#2176: furniture went black on its shaded side, lit only by spots that all face
## away from the windows). Where a window's light lands, on the floor partway across and on the far wall, a soft
## shadowless spot faces back into the room, as a lamp's bounce does by night and a sun patch does for the sun: the
## window's light there (its spot's own falloff) x the surface's lightness x this, in the surface's hue by
## day_bounce_tint (wood reads as wood in the shade). 0: none, the before. 2.2: a lit patch of a few square metres
## sends back its light x its area / pi, and the shaded side of a coffin then stands at about a quarter of its lit
## side, as in VoxelGI's picture (round 1 at 0.8 left it a tenth, black under the grade). The tint is under half:
## these stand for every bounce in the room, most of it off cream walls, and at 0.8 the floor's turned them pink.
@export var day_bounce_gain := 2.2
@export var day_bounce_tint := 0.45
## The most of a window's light one bounce sends back (x the surface's lightness): something standing in the
## window (the undertaker's coffins on show, 0.6 m in) takes the light at full strength, and its bounce, a hand
## from the wall, would be brighter than the window.
@export var day_bounce_most := 0.3
## Its cone: a cosine about the surface's normal (89 degrees, its edge 1: Lambert's law, what a lit matt surface
## sends back; at 82 and 0.8 its cone's edge drew a straight-sided shape on the ceiling over it, critic round 2).
@export var day_bounce_spread := 89.0
## Its reach: the room's depth from the window x this, between day_bounce_reach_min and _max (m).
@export var day_bounce_reach := 0.95
@export var day_bounce_reach_min := 2.5
@export var day_bounce_reach_max := 6.0
@export var day_bounce_offset := 0.3
@export var day_bounce_attenuation := 0.6
@export var day_bounce_angle_attenuation := 1.0
## Windows' bounces nearer than this (m) and facing the same way are one light, and the most a building keeps.
@export var day_bounce_merge := 2.2
@export var day_bounces_max := 12
## How open a door or window is, told by the structure (#2176: boards nailed over a window, a shutter or a door
## shut, a wardrobe pushed against it): a grid of open_cells x open_cells rays through it, glass let through. It
## lets in its open share over open_full (a sash's own bars and a batwing's slats stop a few rays), nothing under
## open_least. Each is looked at as it's found, at once when a member of its building breaks (a board shot off) and
## 20 times a second while a door by it swings; besides, the openings of a room in view are looked at in turn, the round
## taking open_recheck seconds (what no event tells: a wardrobe pushed against a window; a round every 1.5 s was
## 0.3 ms a frame in the valley's day, the bench), open_probes a physics tick at most, and a light eases to what
## such a look finds over open_ease seconds.
@export var open_cells := 4
@export var open_full := 0.7
@export var open_least := 0.04
@export var open_recheck := 30.0
@export var open_probes := 2
@export var open_ease := 0.35

@export_group("Haze")
## Room haze (fog density) a shot fired inside adds, and its half-life in seconds.
@export var haze_per_shot := 0.004
@export var haze_per_blast_kg := 0.04
@export var haze_half_life := 60.0
@export var haze_max := 0.06

@export_group("Refresh")
## How often lamps are looked at for moving or going out (seconds), and how far one must move.
@export var refresh_seconds := 0.2
@export var lamp_moved := 0.06
## Lamps re-cast a physics tick, at most.
@export var lamps_per_tick := 6

@export_group("Lamp air")
## Clear air round each lit lamp's flame (m; 0 none): no haze within this of it, so the fog's one moved sample a
## froxel can't land beside the flame and flash the froxel white (#2176, LampAir: the square by saloon B's
## chandelier). 0.12: a lamp's chimney and the hot air over it; the froxel's light is then at most what falls 12 cm
## off the flame, about the mean a froxel that holds a flame should have.
@export var lamp_air_radius := 0.12
