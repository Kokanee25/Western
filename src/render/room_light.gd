class_name RoomLight
extends Node
## Indoor light that knows the building (issue #608 part 1; Settings.room_light, on under the real look
## (B4), `-- --room-light=off`, LookPreset `settings.room_light`). Godot's own GI doesn't suit a saloon
## built at run time and broken in play (baked light can't follow it; SDFGI is coarse and leaks
## indoors), so this uses what the game knows: every room, wall, opening and broken board.
##
## - **Bounce.** Each lit OilLamp in a building sends three rays (down, up, the nearest wall in
##   the building's own axes) and a soft shadowless spot sits where each lands, facing into the
##   room: the light that floor, ceiling and wall give back (the idea is instant radiosity's
##   "virtual point lights", Keller 1997). Its energy is the lamp's, by the engine's own omni
##   falloff to that surface, times the surface's lightness (its wood's texture, averaged once);
##   its colour the lamp's times the wood's. A spot's half angle is under 90 degrees, so it never
##   lights the surface it comes off, which already has the lamp's direct light. Near bounces of
##   different lamps are merged, a room keeps its strongest few, and they follow the flicker.
##   Lamps are looked at every refresh_seconds: a lamp carried, knocked over, put out or smashed
##   re-casts its rays (a few lamps a physics tick); the rest is cached.
## - **Each room's own fill.** The building's interior probe (FalseFrontBuilding.InteriorAmbient)
##   at night goes dark amber and down to ambient_scale of what it was (the bounces do the rest of
##   its work), scaled again by the share of the room's lamps still lit (DayCycle reads the meta
##   `room_light_scale`). A spec whose `light.bounce.fill` asks (B2, #1611) has each probe's fill from the
##   light actually in it instead: its lamps' light on its surfaces (and its windows' by day) x its mean
##   albedo over (1 - it), over its surface, x its enclosure; the building's constants are only its floors.
##   It follows breaks and fire (B3, #1629): a member broken or burnt away re-casts the lamps that saw it
##   and its hole opens the room (its enclosure); a charred member gives back at char's albedo (the
##   char overlay's black, `charred_albedo`); the fire's own lights (FireSystem's) in the room count in
##   its light like its lamps.
## - **Openings.** The front door and windows (as MoonWindows has them), or every outer door and
##   window of a building that names its own (`light_openings`: a spec building's, #824), and every hole a break
##   makes in a wall let the sky in: a soft spot just inside, sized to the opening, moonlight by
##   night (the round-2 MoonWindows' numbers, which it then stands in for) and skylight by day
##   (the sun comes through on its own, shadowed). A hole is found from the structure's own
##   data: Events.member_broken names the member, its box says which wall and where, and a grid
##   of rays through that patch of wall says how much of it is open now. Only that patch is
##   probed, on a ray budget; nothing is rebuilt.
## - **Daylight with shape** (#829, a building with its own `light`, a spec's: RoomLightTuning
##   "Daylight"). Its windows' sky spots run across the room to the far wall and fall off (the
##   window side bright, the far side dim), and the sun through a window lights the room round the
##   patch it lands on: a soft spot off each sunlit patch, found by rays through the window toward
##   the sun (a porch roof shades it) and on into the room, recast as the sun moves.
## - **Haze.** The room's own fog volume (FalseFrontBuilding.RoomHaze) thickens with every shot
##   fired and every blast inside, and clears over a minute or two: gunsmoke hanging in the
##   lamps' pools (GunSmoke's own clouds are the first seconds).
##
## - **Rooms of a spec building** (docs/briefs/bounce-light.md B1, #1574; a spec whose `light.bounce`
##   names it, the undertaker's first). Each of the spec's rooms (its cellar's too, partitions on its
##   flags) keeps its own bounces, and a lamp belongs to the room it hangs in, below the floor too. A
##   lamp casts a ring of rays (`bounce.rays`: eight round, up and down), so its far walls and the
##   coffins' sides give light back, not only the wall behind it; each hit at the albedo its surface is
##   drawn in (the library scan's mean, its tint or paint; the rubble's stone), and a spot's reach
##   stops at its room's partitions (shadowless, it would light the next room through the boards).
##
## - **By day, told by the structure** (#2176, Sean's A on #2175: RoomLight kept, its daytime faults fixed). A
##   window is a wide soft source (`day_window_size`: its spot's shadows spread, no razor-edged patch on a wall);
##   where its light lands, on the floor partway across and on the far wall, a soft spot faces back into the room
##   in the surface's own hue (`day_bounce_*`: furniture keeps its wood on its shaded side); and every door and
##   window is looked at for how open it stands (`open_*`: a grid of rays through it, glass let through), so
##   boards nailed over a window, a shutter or a door shut stop its light, the sun's patch with it.
##
## Off, it takes everything it made away and puts back what it changed: the old look exactly.

const TUNING := "res://config/room_light.tres"
const GROUP := &"room_light"
## A front window's area (MoonWindows' openings): an opening this size lets in what its spot did.
const WINDOW_AREA := 1.1 * 1.35
## The rays: the flame's own hitbox and prop aside, from just off the flame.
const RAY_START := 0.04
## The share of a lamp's light one ray's patch stands for, as a diffuse surface gives it back:
## (4 pi / 6) / pi.
const PATCH_SHARE := 2.0 / 3.0
## A room with none of its light in view takes its turn this often (s, not every third frame), and at once as it
## comes into view (#2169): its lamps' flicker, its fill and its windows are only worked out for someone to see.
const UNSEEN_S := 0.5
## How often the buildings whose windows cast shadows are chosen again (`_shadow_set`).
const SHADOW_SET_S := 0.25
## How far a building's cellar goes under it, for the ball `_sees` tests (m).
const CELLAR_M := 4.0
## The cone each building's `window_day` was set through (62 degrees, its edge 1.5: `lobe`): a daylight window
## gives this much light whatever its cone's dials are now.
const DAY_LOBE := 0.318
## An opening is looked through from this far outside its wall's face to this far inside its studs (m): the
## boards nailed over it, a shutter, a door's leaf, a wardrobe against it (#2176).
const OPEN_OUT := 0.3
## A door's leaf is its opening's within this of its middle (m, the building's space).
const DOOR_NEAR := 1.2
const OPEN_IN := FalseFrontBuilding.STUD_D + 0.35
## How long after a member breaks its building's doors and windows are looked at again (s): once for a wall
## coming down over many ticks, not once a board.
const OPEN_AFTER_BREAK := 0.25
## A swinging door's opening is looked at every this many physics ticks (20 times a second: a look is 16 rays,
## about 0.1 ms, and the saloon's batwings are seldom still of an evening).
const DOOR_LOOK_TICKS := 3

static var tuning: RoomLightTuning
## On now (MoonWindows stands its spots down while it is).
static var active := false

## Every building with a room: building -> Room.
var _rooms := {}
## Every lamp seen: lamp -> Lamp.
var _lamps := {}
## Buildings added to the tree since it started (a lab's, a mission's, a region built later: B4, #1638),
## taken on at the next refresh, once they've built their probe.
var _arrived: Array[FalseFrontBuilding] = []
var _since := 0.0
## A lamp may be waiting to cast its rays (Lamp.dirty): else no tick looks through them all.
var _any_dirty := false
## What a refresh has to do beyond looking at the lamps (#2169), so a quiet one does only that: the rooms' lists of
## lamps made again, the rooms' lit shares worked out again.
var _lists_due := true
var _shares_due := true
## The lamps in no room (the street's), and which of them take this frame's turn.
var _street: Array[Lamp] = []
## Real time since it started (s): each lamp's turn is its time since its last.
var _now := 0.0
var _shadows_at := 0.0
var _refreshes := 0
var _was_burning := false
## A member broke since the last tick (`_recast_broken`).
var _any_broke := false
## The sun was up at the last frame: its coming or going is every room's turn at once.
var _sun_was_up := false
## The sun's light's way at the last tick.
var _sun_tick := Vector3.INF
## The doors seen on the swing last tick (DoorLeaf -> true): each looked at once more as it stops (`_doors_step`).
var _swinging := {}
## The town's doors (found once; looked for again in `_doors_wait` ticks while there are none).
var _doors: Doors
var _doors_wait := 0
var _doors_tick := 0
## Mean colour of each wood's texture (look or wood -> Color).
static var _albedo := {}


class Lamp:
	## The OilLamp (untyped: it can be freed under us).
	var node: Variant
	## Its light's energy at its last turn (0 out or broken), and when that was: what the bounces follow.
	var out := 0.0
	var turned := 0.0
	## The refresh that last found it.
	var found := 0
	var pos := Vector3.INF
	var shines := false
	var energy := 0.0
	var range_ := 0.0
	var falloff := 0.0
	var room: FalseFrontBuilding
	## Its room's pool in the building (a spec room's id; &"" the building's own).
	var pool := &""
	## [{pos, normal, gain (per unit of the lamp's light energy), colour, met (`_met`: what it came off), ...}]
	var hits: Array = []
	## What its light puts on the room's surfaces, per unit of its energy (4 pi x the rays' mean falloff x
	## d^2: a ray that leaves the room or its range puts nothing), and their mean albedo (linear; B2's fill).
	var flux := 0.0
	var rho := 0.0
	## Every ray's surface for the flux (B3: re-weighed as it chars): [[what it met (`_met`), weight, sound albedo], ...]
	var seen: Array = []
	## The members its rays hit (member id -> `_met`): a break there re-casts it (B3).
	var touches := {}
	var dirty := true


## One room's bounces: the building's own (id &""), or a spec room's (B1).
class Pool:
	var id := &""
	var spots: Array[SpotLight3D] = []
	## Per spot: [[Lamp, gain], ...], and the energy it was last given.
	var feeds: Array = []
	var sent := PackedFloat32Array()
	var merge_due := true
	## A spec room's box in the building's space, and its partitions: [axis (0 x, 2 z), at, out (+1/-1)].
	var box := AABB()
	var walls: Array = []


## A probe's fill from the light in it (B2): the house's (InteriorAmbient), a cellar's (CellarAmbient).
class Zone:
	var probe: ReflectionProbe
	## Its box in the building's space: the probe's, or what the probe says is its room (`fill_box`: a cellar's probe
	## covers the whole underfloor, #2163).
	var box := AABB()
	## The building's own constants (its probe's `night_ambient`, `day_ambient`; -1 the DayCycle's), the floors' base.
	var night_base := -1.0
	var day_base := -1.0
	## A room's own (a spec's `light.fills`, #2163): its dict there, whose `gain`, `window_gain`, `floor` and
	## `day_floor` stand before the house's. Its light counts in the house's zone too: the house's fill is as it
	## was wherever no room has its own.
	var room := false
	var dials := {}
	## The fill now (absolute probe energy), by night (its lamps) and by full day (its windows too).
	var night := -1.0
	var day := -1.0
	## The day's parts (`_zone_day`): the least by night and by day, how much of its openings let light in, the
	## lamps' fill and the windows', and the eye the lamps' was last taken at (OilLamp.eye).
	var night_least := 0.0
	var day_floor := 0.0
	var lit := 1.0
	var lamps := 0.0
	var windows := 0.0
	var eye := 1.0
	## What the sky gives of its noon light (`sky_level`): the windows' fill and the day's least by it.
	var sky := 1.0
	## And under the twilight (`dusk_level`): the windows' share of the night's fill.
	var dusk := 0.0
	## What went into it (the lab and the tests): the lamps' flux, the windows', the mean albedo, the
	## surface (m2), the enclosure.
	var lamp_flux := 0.0
	var window_flux := 0.0
	## Of lamp_flux, the fire's (B3: its burning members' light, FireSystem's own lights in the zone).
	var fire_flux := 0.0
	var rho := 0.0
	var area := 0.0
	var enclosure := 1.0


class Room:
	var building: FalseFrontBuilding
	## Its fills from its own light (B2: a spec's `light.bounce.fill`), else empty: the constant fill.
	var zones: Array[Zone] = []
	## Its pools of bounces: id -> Pool (&"" always; a spec room's each when the spec asks, B1).
	var pools := {}
	## The spec's `light.bounce` ({} the old way: three rays, one pool, the palette's albedo).
	var bounce := {}
	## The openings: {wall, rect (along, up), kind (door/window/hole), spot}
	var openings: Array = []
	## Walls waiting to be probed for holes: {wall, rect, wait}
	var pending: Array = []
	## Being probed: {wall, rect, cell, cells: PackedVector2Array, open: PackedVector2Array, next}
	var probing: Array = []
	## Its members broken since the last physics tick (B3): the lamps that saw one re-cast, once a tick.
	var broke := {}
	var haze_extra := 0.0
	## When its last turn was (`_now`; `_process` gives each room every third frame, or UNSEEN_S out of view).
	var turned := 0.0
	## Its lamps.
	var lamps: Array[Lamp] = []
	## A pool of its waits to merge; its fill has to be worked out again (a lamp, an opening or its char changed).
	var merge_due := true
	var fill_due := true
	## Out of view at its last look (#2169), by a ball round the building and all its lights reach: its
	## middle in the world, the building's half diagonal, the farthest any light of its reaches past it.
	var unseen := false
	var centre := Vector3.ZERO
	var half := 0.0
	var reach := 0.0
	var viewport: Viewport
	## Something just happened in it (a shot's smoke): its turn is the next frame, whichever it is.
	var now := false
	## Its windows' reaches still to cast (`_daylight_step`: an opening new, moved or turned), and its
	## sun patches known dark (`_sun_light`: no sun up, each one off).
	var reach_due := true
	var sun_dark := false
	var haze_base := -1.0
	var haze_written := -1.0
	var colour_was := Color()
	var probe: ReflectionProbe
	var haze: FogVolume
	## The share of its lamps lit (by energy), and the sky last lit its openings by.
	var share := 1.0
	var sky_was := Vector2(-1.0, -1.0)
	var cool_was := -1.0
	## Its windows light the room by day (#829: a building with its own `light`).
	var daylight := false
	## The eye is in it or near it (`eye_near`): its windows cast their shadows by day.
	var shadows_near := true
	## The sun's light direction its patches were last cast for (zero: cast again).
	var sun_was := Vector3.ZERO
	## Its windows' bounces by day (#2176): their spots, each one's [[opening, gain], ...] and what it was last
	## given; made again when a window's landing places change.
	var day_spots: Array[SpotLight3D] = []
	var day_feeds: Array = []
	var day_sent := PackedFloat32Array()
	var day_due := false
	## Its day spots' energies are to be worked out again (the sky's light moved on, an opening's, a merge).
	var day_light_due := false
	## How open its doors and windows stand (#2176): how many are still to be looked at a first time, whose turn
	## is next and in how long, and whether any is still easing to what was found.
	var open_unknown := 0
	var open_next := 0
	var open_wait := 0.0
	## Every door and window is looked at again in this long (a member broke; under 0: none asked).
	var look_in := -1.0
	var easing := false
	## An opening's sun patch is to be cast again (it stands otherwise than it did).
	var patch_due := false


static func tune() -> RoomLightTuning:
	if tuning == null:
		tuning = load(TUNING) as RoomLightTuning if ResourceLoader.exists(TUNING) else RoomLightTuning.new()
	return tuning


static func find(tree: SceneTree) -> RoomLight:
	return tree.get_first_node_in_group(GROUP) as RoomLight if tree else null


## On now (MoonWindows asks: it can't name this class, the -s tools compile it).
func running() -> bool:
	return active


func _ready() -> void:
	add_to_group(GROUP)
	tune()
	Events.member_broken.connect(_on_member_broken)
	Events.shot_fired.connect(func(origin: Vector3, _d: Vector3, _s: Node) -> void: _add_haze(origin, tune().haze_per_shot))
	Events.exploded.connect(func(at: Vector3, kg: float) -> void: _add_haze(at, tune().haze_per_blast_kg * kg))


func _exit_tree() -> void:
	if active:
		_stop()


func _process(delta: float) -> void:
	# On under the real look unless switched off (B4, #1638: on for good; docs/briefs/red-dead.md R1:
	# its bounce carries the saloon's pools of lamplight). The painted look keeps its own light.
	var on: bool = Settings.room_light and Settings.real_look
	if on != active:
		if on:
			_start()
		else:
			_stop()
	if not active:
		return
	var t := Prof.start()
	_now += delta
	_since += delta
	if _since >= tune().refresh_seconds:
		_since = 0.0
		_refresh()
	var clock := get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	var up := _sun_up(clock)
	var turned := up != _sun_was_up
	_sun_was_up = up
	var sky := _sky_now(clock)
	var level := sky_level(clock)
	var dusk := dusk_level(clock)
	var frame := Engine.get_process_frames()
	var n := frame
	var purged := false
	var gone := false
	var vp: Viewport = null
	var planes: Array[Plane] = []
	if _now >= _shadows_at:
		_shadows_at = _now + SHADOW_SET_S
		_shadow_set()
	for key: Variant in _rooms:
		if not is_instance_valid(key):
			gone = true
			continue
		var r: Room = _rooms[key]
		if r.merge_due:
			if not purged:
				purged = true
				_drop_freed_lamps()  # (else they wait for the refresh: 0.2 ms a frame of looking, #2145)
			r.merge_due = false
			for pool: Pool in r.pools.values():
				if not pool.merge_due:
					continue
				if _lamps_ready(r, pool):
					_merge(r, pool)
				else:
					r.merge_due = true
		# Each room's light a third of the frames, in turn, as its lamps' flicker (OilLamp.FLICKER_FRAMES); one
		# with none of its light in view, twice a second (#2169), and the frame it comes into view.
		n += 1
		if not r.now and not turned:
			var its_turn := n % OilLamp.FLICKER_FRAMES == 0
			if not r.unseen and not its_turn:
				continue
			if r.viewport != vp:
				vp = r.viewport
				planes = _view_planes(vp)
			r.unseen = not _sees(planes, r)
			if r.unseen and _now - r.turned < UNSEEN_S:
				continue
		r.now = false
		var dt := _now - r.turned
		r.turned = _now
		for l: Lamp in r.lamps:
			_turn(l)
		_flicker(r)
		_fill(r, sky.y, level, dusk)
		if r.easing:
			_ease_opens(r, dt)
		_openings_light(r, clock, Vector2(sky.x, maxf(sky.y * level, dusk)))
		if r.daylight:
			_sun_light(r, clock)
			if r.day_due:
				_day_merge(r)
			if r.day_light_due:
				_day_light(r)
		_haze(r, dt)
	if gone:
		_live_rooms()
	# The street's lamps, a third of them a frame.
	for i in range(frame % OilLamp.FLICKER_FRAMES, _street.size(), OilLamp.FLICKER_FRAMES):
		_turn(_street[i])
	Prof.stop(&"room_light", t)


## One lamp's turn: its flicker (and its shadow's look at the camera), and what it gives now.
func _turn(l: Lamp) -> void:
	l.out = (l.node as OilLamp).turn(_now - l.turned) if is_instance_valid(l.node) else 0.0
	l.turned = _now


## What a camera of `vp` sees, as its frustum's planes ([] no camera: everything's looked at).
static func _view_planes(vp: Viewport) -> Array[Plane]:
	var cam := vp.get_camera_3d() if is_instance_valid(vp) else null
	return cam.get_frustum() if cam else ([] as Array[Plane])


## How far the eye stands outside a building's walls, on the ground (0 in it or over it).
static func eye_out(b: FalseFrontBuilding, eye: Vector3) -> float:
	var at := (b.global_transform if b.is_inside_tree() else b.transform).affine_inverse() * eye
	return Vector2(maxf(maxf(-at.x, at.x - b.width), 0.0), maxf(maxf(-at.z, at.z - b.depth), 0.0)).length()


## Is the eye in a building or within RoomLightTuning.day_shadow_near of its walls (`day_shadow_slack` further once it
## is, so it doesn't flicker at the edge)? Yes with no eye to ask (a headless run), and with the dial at 0.
static func eye_near(b: FalseFrontBuilding, eye: Vector3, was := false) -> bool:
	var tn := tune()
	if eye == Vector3.INF or tn.day_shadow_near <= 0.0 or not is_instance_valid(b):
		return true
	return eye_out(b, eye) < tn.day_shadow_near + (tn.day_shadow_slack if was else 0.0)


## Which of these buildings' windows cast shadows (#2163): `near` is each one's [how far out the eye stands, its
## windows, was it casting]. The nearest always (the one you're in), then the next nearest while they all fit in
## `most` windows: the viewport's shadow atlas holds 64 lights, and past it the ones that go without are anyone's
## (in the doctor's by the hotel, 14 windows and the hotel's 44 and a third's left the room you stood in flat).
static func shadow_set(near: Array, reach: float, slack: float, most: int) -> Array[bool]:
	var order: Array = []
	for i in near.size():
		if float(near[i][0]) < reach + (slack if near[i][2] else 0.0):
			order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return float(near[a][0]) < float(near[b][0]))
	var on: Array[bool] = []
	on.resize(near.size())
	on.fill(false)
	var sum := 0
	for i: int in order:
		if sum > 0 and sum + int(near[i][1]) > most:
			break
		sum += int(near[i][1])
		on[i] = true
	return on


## The daylight buildings whose windows cast shadows now, by where each one's viewport's eye stands (four times a
## second: `shadow_set`). With no eye to ask (a headless run) or the dial at 0, all of them.
func _shadow_set() -> void:
	var tn := tune()
	var by_view := {}
	for key: Variant in _rooms:
		var r: Room = _rooms[key]
		if not is_instance_valid(key) or not r.daylight or not is_instance_valid(r.building):
			continue
		if not by_view.has(r.viewport):
			by_view[r.viewport] = []
		(by_view[r.viewport] as Array).append(r)
	for vp: Variant in by_view:
		var cam := (vp as Viewport).get_camera_3d() if is_instance_valid(vp) else null
		var rooms: Array = by_view[vp]
		var on: Array[bool] = []
		if cam == null or tn.day_shadow_near <= 0.0:
			on.resize(rooms.size())
			on.fill(true)
		else:
			var near: Array = []
			for r: Room in rooms:
				var windows := 0
				for o: Dictionary in r.openings:
					if o.kind == &"window":
						windows += 1
				near.append([eye_out(r.building, cam.global_position), windows, r.shadows_near])
			on = shadow_set(near, tn.day_shadow_near, tn.day_shadow_slack, tn.day_shadows_most)
		for i in rooms.size():
			var r: Room = rooms[i]
			if on[i] != r.shadows_near:
				r.shadows_near = on[i]
				r.sky_was = Vector2(-1.0, -1.0)  # (its openings' lights written again, with their shadows or without)
				r.now = true


## Could any of a room's light be in view: is the ball round its building and all its lights reach not wholly past
## one of the frustum's planes (they face out)? Never no for a light that shows; a yes may be for one that doesn't.
static func _sees(planes: Array[Plane], r: Room) -> bool:
	var ball := r.half + r.reach
	for p: Plane in planes:
		if p.distance_to(r.centre) > ball:
			return false
	return true


## Where a room is and how far its light goes, for `_sees` (on a refresh).
func _place(r: Room) -> void:
	var b := r.building
	var tall := b.wall_height + b.width * 0.5 * tan(deg_to_rad(b.roof_pitch_degrees)) + CELLAR_M
	r.centre = b.global_transform * Vector3(b.width * 0.5, tall * 0.5 - CELLAR_M, b.depth * 0.5)
	r.half = Vector3(b.width, tall, b.depth).length() * 0.5
	r.viewport = b.get_viewport()


## The sky its openings are lit by: the moon's share of its most, and the daylight.
static func _sky_now(clock: DayCycle) -> Vector2:
	if clock == null or clock.config == null:
		return Vector2.ZERO
	var moon := 0.0
	if clock.moon and clock.config.moon_max_energy > 0.0 and clock.moon.visible:
		moon = clock.moon.light_energy / clock.config.moon_max_energy
	return Vector2(moon, clock.get_daylight())


## What the sky gives a window of its noon light, by the sun's height (RoomLightTuning.day_window_low_sun, #2163):
## 1 with the sun high, the dial's share with it on the horizon (DayCycle's own low-sun curve).
static func sky_level(clock: DayCycle) -> float:
	if clock == null or clock.config == null:
		return 1.0
	var low := 1.0 - smoothstep(0.1, 0.6, clock.get_sun_direction().y)
	return lerpf(1.0, tune().day_window_low_sun, low)


## What a window gives under the twilight, of its noon light (RoomLightTuning.day_window_dusk, #2163): the dial
## till the sun is a degree under, then down with the sky to nothing at 12 under (RealSky.TWILIGHT_HOLDS). The
## windows' light is the greater of this and the day's (`daylight` x `sky_level`), so it never rises as the sun
## goes.
static func dusk_level(clock: DayCycle) -> float:
	if clock == null or clock.config == null:
		return 0.0
	return tune().day_window_dusk * dusk_share(clock.get_sun_direction().y)


static func dusk_share(sun_y: float) -> float:
	return smoothstep(-sin(RealSky.TWILIGHT_HOLDS), -0.0175, sun_y)


## How far a window's light has gone from the day's colour to the dusk sky's: 0 with the sun 3 degrees up, 1
## with it 3 under.
static func dusk_cool(sun_y: float) -> float:
	return 1.0 - smoothstep(-0.0523, 0.0523, sun_y)


func _physics_process(delta: float) -> void:
	if not active:
		return
	var t := Prof.start()
	if _any_broke:
		_any_broke = false
		_recast_broken()
	var budget := tune().lamps_per_tick
	if _any_dirty:
		_any_dirty = false
		for key: Variant in _lamps.keys():
			var l: Lamp = _lamps[key]
			if not l.dirty:
				continue
			if budget <= 0:
				_any_dirty = true
				break
			if is_instance_valid(key) and is_instance_valid(l.room):
				_cast(key as OilLamp, l)
				budget -= 1
	_doors_step()
	var rays := tune().hole_rays_per_tick
	var opens := tune().open_probes
	var clock := get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	var sun := -clock.sun.global_basis.z if clock and clock.sun else Vector3.INF
	var sun_turned := sun != _sun_tick
	_sun_tick = sun
	for key: Variant in _rooms:
		if not is_instance_valid(key):
			continue
		var r: Room = _rooms[key]
		r.open_wait -= delta
		if r.look_in >= 0.0:
			r.look_in -= delta
			if r.look_in < 0.0:
				_look_at_openings(r)
		if opens > 0 and (r.open_unknown > 0 or (r.open_wait <= 0.0 and not r.unseen)):
			opens = _open_step(r, opens)
		if r.daylight and (r.reach_due or r.patch_due or (sun_turned and _sun_moved(r, sun))):
			_daylight_step(r, sun)
		if r.pending.is_empty() and r.probing.is_empty():
			continue
		for p: Dictionary in r.pending.duplicate():
			p.wait -= delta
			if p.wait <= 0.0:
				r.pending.erase(p)
				_begin_probe(r, p.wall, p.rect)
				# Again soon (what a blast broke still going), then once more when the rubble's down (a board
				# still leaning in the hole hides it).
				var again := int(p.get("again", 0))
				if again > 0:
					var wait := tune().hole_recheck if again > 1 else tune().hole_settle
					r.pending.append({"wall": p.wall, "rect": p.rect, "wait": wait, "again": again - 1})
		while rays > 0 and not r.probing.is_empty():
			rays = _probe_step(r, r.probing[0], rays)
			if r.probing[0].next >= (r.probing[0].cells as PackedVector2Array).size():
				_end_probe(r, r.probing.pop_front())
	Prof.stop(&"room_light", t)


# --- on and off ----------------------------------------------------------------------------------

func _start() -> void:
	active = true
	_since = tune().refresh_seconds
	for s in get_tree().get_nodes_in_group(&"structures"):
		if s is FalseFrontBuilding:
			_room_for(s as FalseFrontBuilding)
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)


func _on_node_added(n: Node) -> void:
	if n is FalseFrontBuilding:
		_arrived.append(n as FalseFrontBuilding)


## The buildings added since it started, taken on (on a refresh); the lamps no room held looked at again.
func _take_arrived() -> void:
	if _arrived.is_empty():
		return
	var took := false
	var waiting: Array[FalseFrontBuilding] = []
	for b: FalseFrontBuilding in _arrived:
		if not is_instance_valid(b) or not b.is_inside_tree() or _rooms.has(b):
			continue
		if not b.is_node_ready():
			waiting.append(b)
			continue
		_room_for(b)
		took = true
	_arrived = waiting
	if took:
		for l: Lamp in _lamps.values():
			if l.room == null:
				l.pos = Vector3.INF


func _stop() -> void:
	active = false
	_arrived.clear()
	if get_tree() and get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)
	for r: Room in _rooms.values():
		if not is_instance_valid(r.building):
			continue
		for pool: Pool in r.pools.values():
			for s in pool.spots:
				s.queue_free()
		for o: Dictionary in r.openings:
			if is_instance_valid(o.spot):
				(o.spot as Node).queue_free()
			if is_instance_valid(o.get("sun")):
				(o.sun as Node).queue_free()
		for s in r.day_spots:
			if is_instance_valid(s):
				s.queue_free()
		if is_instance_valid(r.probe):
			r.probe.remove_meta(&"room_light_scale")
			r.probe.ambient_color = r.colour_was
		_zones_off(r)
		if is_instance_valid(r.haze) and r.haze_base >= 0.0 and r.haze.material is FogMaterial:
			# Put back what it was, unless something else set it since.
			var fm := r.haze.material as FogMaterial
			if is_equal_approx(fm.density, r.haze_written):
				fm.density = r.haze_base
	_rooms.clear()
	for l: Lamp in _lamps.values():
		if is_instance_valid(l.node):
			(l.node as OilLamp).driven = false
	_lamps.clear()
	_street.clear()


## The rooms whose buildings are still here (a freed one's dropped, with its lamps).
func _live_rooms() -> Array[FalseFrontBuilding]:
	var out: Array[FalseFrontBuilding] = []
	for key: Variant in _rooms.keys():
		if is_instance_valid(key):
			out.append(key as FalseFrontBuilding)
		else:
			_rooms.erase(key)
	_drop_freed_lamps()
	return out


## The lamps freed, or whose building was, forgotten (one still here is found again on the next refresh).
func _drop_freed_lamps() -> void:
	for key: Variant in _lamps.keys():
		var l: Lamp = _lamps[key]
		if not is_instance_valid(key) or (l.room != null and not is_instance_valid(l.room)):
			_lamps.erase(key)
			_lists_due = true
			_shares_due = true


func _room_for(b: FalseFrontBuilding) -> Room:
	if _rooms.has(b):
		return _rooms[b]
	var r := Room.new()
	r.building = b
	r.probe = b.get_node_or_null(^"InteriorAmbient") as ReflectionProbe
	if r.probe:
		r.colour_was = r.probe.ambient_color
		r.probe.ambient_color = fill_colour(b)
	r.haze = b.get_node_or_null(^"RoomHaze") as FogVolume
	r.daylight = b.has_meta(&"room_window_gain")
	r.pools[&""] = Pool.new()
	_spec_pools(r)
	_fill_zones(r)
	_rooms[b] = r
	_shares_due = true
	r.turned = _now
	r.reach = maxf(tune().day_window_reach_max, tune().sun_patch_reach)
	_place(r)
	# A building that knows its own openings (a spec building's every outer door and window, #824)
	# gives them; else the door and, if it has them, the front windows (MoonWindows').
	if b.has_method(&"light_openings"):
		for o: Dictionary in b.call(&"light_openings"):
			var ao := _add_opening(r, StringName(o.wall), o.rect, StringName(o.kind), o.get("frame", {}))
			if o.has("area"):  # (#1794) a window with its drapes drawn lets in its open share
				ao["area"] = o.area
		return r
	var rects: Array[Rect2] = [b.door_rect]
	if b.front_windows:
		var f := b.floor_top
		rects.append_array([Rect2(0.55, f + 0.67, 1.1, 1.35), Rect2(b.width - 1.65, f + 0.67, 1.1, 1.35)])
	for i in rects.size():
		_add_opening(r, &"front", rects[i], &"door" if i == 0 else &"window")
	return r


## The room's fill colour: the building's own (a spec's `light.fill`, its meta `room_fill`: near
## neutral, so the windows and lamps give the room its shape, #824) or the tuning's.
static func fill_colour(b: Node) -> Color:
	if b and b.has_meta(&"room_fill"):
		return b.get_meta(&"room_fill")
	return tune().ambient_colour


# --- the lamps' bounce -----------------------------------------------------------------------------

## Every lamp looked at: new ones, moved ones, lit or put out, their light's reach changed.
func _refresh() -> void:
	_take_arrived()
	_refreshes += 1
	var here := 0
	for n in get_tree().get_nodes_in_group(&"oil_lamps"):
		var lamp := n as OilLamp
		if lamp == null or lamp._light == null:
			continue
		here += 1
		var light := lamp._light
		var pos := light.global_position
		var shines := lamp.lit and not lamp.broken and light.visible
		var l: Lamp = _lamps.get(lamp)
		if l == null:
			l = Lamp.new()
			l.node = lamp
			l.turned = _now
			_lamps[lamp] = l
			_lists_due = true
			lamp.driven = true  # its turns are its room's from here
		l.found = _refreshes
		if pos == l.pos and shines == l.shines and lamp.energy == l.energy and light.omni_range == l.range_ \
				and light.omni_attenuation == l.falloff:
			continue  # (nearly every lamp, nearly every time)
		var moved := pos.distance_to(l.pos) > tune().lamp_moved
		var changed := shines != l.shines or not is_equal_approx(light.omni_range, l.range_) \
				or not is_equal_approx(light.omni_attenuation, l.falloff) or not is_equal_approx(lamp.energy, l.energy)
		if moved or changed:
			var was: Variant = l.room if is_instance_valid(l.room) else null
			var was_pool := l.pool
			l.room = _building_at(pos) if moved else l.room
			if moved:
				l.pool = _pool_at(l.room, pos)
			_lists_due = _lists_due or l.room != was
			_shares_due = true
			l.pos = pos
			l.shines = shines
			l.energy = lamp.energy
			l.range_ = light.omni_range
			l.falloff = light.omni_attenuation
			l.dirty = shines and l.room != null
			_any_dirty = _any_dirty or l.dirty
			if not l.dirty:
				l.hits.clear()
			_merge_due(was, was_pool)
			_merge_due(l.room, l.pool)
	if here != _lamps.size():  # (every lamp here is in it: one more is one gone)
		for lamp: Variant in _lamps.keys():
			var l: Lamp = _lamps[lamp]
			if l.found != _refreshes:
				_merge_due(l.room, l.pool)
				_lamps.erase(lamp)
				_lists_due = true
				_shares_due = true
	if _lists_due:
		_lists()
	if _shares_due:
		_shares_due = false
		_shares()
	_char_step()
	# Each room's fill when something in it changed (every one while a fire's lit), and one room a refresh whatever
	# did: every room's, from every lamp in the valley, five times a second was most of this (#2169).
	var fs := FireSystem.find(get_tree())
	var lit := fs != null and fs.lights().any(func(fl: OmniLight3D) -> bool: return is_instance_valid(fl) and fl.visible)
	var burning := lit or _was_burning  # (and once more as it goes out)
	_was_burning = lit
	var rooms := _live_rooms()
	for i in rooms.size():
		var r: Room = _rooms[rooms[i]]
		_place(r)
		if r.fill_due or burning or i == _refreshes % rooms.size():
			r.fill_due = false
			_zone_fills(r)


## Each room's lamps, and the street's.
func _lists() -> void:
	_lists_due = false
	_street.clear()
	for r: Room in _rooms.values():
		r.lamps.clear()
	for l: Lamp in _lamps.values():
		if l.room != null and is_instance_valid(l.room) and _rooms.has(l.room):
			var r: Room = _rooms[l.room]
			r.lamps.append(l)
			r.reach = maxf(r.reach, l.range_)
		else:
			_street.append(l)


## The building whose room holds `at` (inside its walls, floor to ridge), or null.
func _building_at(at: Vector3) -> FalseFrontBuilding:
	for b: FalseFrontBuilding in _live_rooms():
		var local := b.global_transform.affine_inverse() * at
		var ridge := b.wall_height + b.width * 0.5 * tan(deg_to_rad(b.roof_pitch_degrees))
		if local.x > 0.0 and local.x < b.width and local.z > 0.0 and local.z < b.depth and local.y > -0.5 and local.y < ridge:
			return b
		# A spec room under the floor (B1: a cellar's lamps hang below the building's 0, its flags at -1.5).
		var r: Room = _rooms[b]
		for pool: Pool in r.pools.values():
			if pool.id != &"" and pool.box.has_point(local):
				return b
	return null


## The openings' lights (windows, doors, holes) of the building that holds `at`, lit ones only: what
## FaceLight looks along for the light on a man's face (#2127). None outdoors or with this off.
static func windows_at(tree: SceneTree, at: Vector3) -> Array[Light3D]:
	var out: Array[Light3D] = []
	var rl := find(tree) if active else null
	var b := rl._building_at(at) if rl else null
	if b:
		for o: Dictionary in (rl._rooms[b] as Room).openings:
			if is_instance_valid(o.spot) and (o.spot as Light3D).visible:
				out.append(o.spot)
	return out


## The pool (a spec room's id, else the building's own) that holds `at`.
func _pool_at(b: FalseFrontBuilding, at: Vector3) -> StringName:
	if b == null or not _rooms.has(b):
		return &""
	var local := b.global_transform.affine_inverse() * at
	for pool: Pool in (_rooms[b] as Room).pools.values():
		if pool.id != &"" and pool.box.has_point(local):
			return pool.id
	return &""


func _merge_due(b: Variant, id: StringName) -> void:
	if b == null or not is_instance_valid(b) or not _rooms.has(b):
		return
	var r: Room = _rooms[b]
	var pool: Pool = r.pools.get(id, r.pools[&""])
	pool.merge_due = true
	r.merge_due = true
	r.fill_due = true


## A spec building's `light.bounce` when it names none (B4, #1638: on for good): its fill from its own
## light, its lamps bouncing as before (rooms pooled only where a spec asks: they cost render CPU).
## `"bounce": false` keeps the building's constant fills.
const SPEC_BOUNCE := {"rooms": false, "fill": true}


## A spec building's rooms as pools (B1: when its spec's `light.bounce` asks): each room's box from its
## rect and its level's floor to the next's, and the sides it shares with a room beside it on its level
## (a partition, within 0.35 m), where its bounces' reach stops.
func _spec_pools(r: Room) -> void:
	var spec: Variant = r.building.get(&"spec")
	if not spec is Dictionary:
		return
	var light: Variant = (spec as Dictionary).get("light")
	if not light is Dictionary:
		return
	var bounce: Variant = (light as Dictionary).get("bounce", SPEC_BOUNCE)
	if not bounce is Dictionary:
		return
	r.bounce = bounce
	if not bool(r.bounce.get("rooms", true)):
		return
	var lv: Dictionary = (spec as Dictionary).get("levels", {})
	var tops := {}
	for k: String in ["cellar", "ground", "upper"]:
		if lv.get(k) is Dictionary and (lv[k] as Dictionary).has("top"):
			tops[k] = float(lv[k].top)
	var b := r.building
	var ridge := b.wall_height + b.width * 0.5 * tan(deg_to_rad(b.roof_pitch_degrees)) + 2.0
	var rooms: Array = (spec as Dictionary).get("rooms", [])
	# `levels`: the levels whose rooms pool their bounces (all when it's not given); the rest stay the
	# building's own, three rays a lamp, as before (B1 the cellar's only: more spots upstairs cost the
	# showroom's render CPU, already over budget).
	var levels: Array = r.bounce.get("levels", ["cellar", "ground", "upper"])
	for room: Dictionary in rooms:
		var level := String(room.get("level", "ground"))
		if not tops.has(level) or not levels.has(level):
			continue
		var y0: float = tops[level]
		var y1 := ridge
		for k: String in ["cellar", "ground", "upper"]:
			if tops.has(k) and float(tops[k]) > y0 + 0.5 and float(tops[k]) < y1:
				y1 = tops[k]
		var rc: Array = room.rect
		var pool := Pool.new()
		pool.id = StringName(room.id)
		pool.box = AABB(Vector3(float(rc[0]), y0 - 0.2, float(rc[1])), Vector3(float(rc[2]) - float(rc[0]), y1 - y0, float(rc[3]) - float(rc[1])))
		for other: Dictionary in rooms:
			if other == room or String(other.get("level", "ground")) != level:
				continue
			var oc: Array = other.rect
			# [axis, this side, out, the other's facing side, along lo, hi, the other's along lo, hi]
			for side: Array in [[0, rc[0], -1.0, oc[2], rc[1], rc[3], oc[1], oc[3]], [0, rc[2], 1.0, oc[0], rc[1], rc[3], oc[1], oc[3]],
					[2, rc[1], -1.0, oc[3], rc[0], rc[2], oc[0], oc[2]], [2, rc[3], 1.0, oc[1], rc[0], rc[2], oc[0], oc[2]]]:
				var gap := (float(side[3]) - float(side[1])) * float(side[2])
				var overlap := minf(float(side[5]), float(side[7])) - maxf(float(side[4]), float(side[6]))
				if gap > -0.05 and gap < 0.35 and overlap > 0.3:
					var wall := [int(side[0]), float(side[1]), float(side[2])]
					if not pool.walls.has(wall):
						pool.walls.append(wall)
		r.pools[pool.id] = pool


func _lamps_ready(r: Room, pool: Pool) -> bool:
	for l: Lamp in _lamps.values():
		if l.room == r.building and l.pool == pool.id and l.dirty:
			return false
	return true


## A lamp's three rays (physics frame): the floor under it, what's over it, the nearest wall.
func _cast(lamp: OilLamp, l: Lamp) -> void:
	l.dirty = false
	if _rooms.has(l.room):
		(_rooms[l.room] as Room).fill_due = true
	l.hits.clear()
	l.seen.clear()
	l.touches.clear()
	var b := l.room
	if b == null or not is_instance_valid(b):
		return
	var space := World.space(b)
	if space == null:
		return
	var from := lamp.light_position()
	var reach := l.range_
	var exclude: Array[RID] = []
	var own := lamp.hitbox_rid()
	if own.is_valid():
		exclude.append(own)
	var holder := lamp.get_parent()
	for i in 3:  # a lamp prop's own body (a sconce's bracket, a lamp's foot)
		if holder is CollisionObject3D and not holder is StructureMember:
			exclude.append((holder as CollisionObject3D).get_rid())
		holder = holder.get_parent() if holder else null
	var axes := b.global_transform.basis
	var ups: Array[Vector3] = [Vector3.DOWN, Vector3.UP]
	var rays := int((_rooms[b] as Room).bounce.get("rays", 3)) if _rooms.has(b) and l.pool != &"" else 3
	if rays > 3:
		# B1: a ring (rays - 2 round, in the building's axes) and up and down, each a 1/rays share of the
		# lamp's light: its far walls and what stands round it give light back, not only the wall behind it.
		var share := 4.0 / float(rays)
		var dirs: Array[Vector3] = ups.duplicate()
		var n := rays - 2
		for k in n:
			var a := TAU * float(k) / float(n)
			dirs.append((axes.x.normalized() * cos(a) + axes.z.normalized() * sin(a)).normalized())
		var seen: Array = []
		for dir in dirs:
			var hit := _ray(space, from, dir, reach, exclude)
			seen.append(hit)
			if not hit.is_empty():
				l.hits.append(_bounce(lamp, l, from, hit, share, true))
		_flux(l, from, seen, true)
		return
	var seen: Array = []
	for dir in ups:
		var hit := _ray(space, from, dir, reach, exclude)
		seen.append(hit)
		if not hit.is_empty():
			l.hits.append(_bounce(lamp, l, from, hit))
	var wall := {}
	for dir: Vector3 in [axes.x, -axes.x, axes.z, -axes.z]:
		var hit := _ray(space, from, dir.normalized(), reach, exclude)
		seen.append(hit)
		if not hit.is_empty() and (wall.is_empty() or from.distance_to(hit.position) < from.distance_to(wall.position)):
			wall = hit
	if not wall.is_empty():
		l.hits.append(_bounce(lamp, l, from, wall))
	_flux(l, from, seen, false)


## A lamp's light on its room's surfaces (B2), from every ray it cast (the old way's six: up, down and the
## four walls): 4 pi x their mean of the engine's falloff x d^2 (a ray that left the room put nothing in it),
## and the mean albedo (linear) of what they hit.
func _flux(l: Lamp, from: Vector3, seen: Array, drawn: bool) -> void:
	for hit: Dictionary in seen:
		if hit.is_empty():
			continue
		var met := _met(l, hit)
		# A ray out through a hole or a blown-out wall lands outside: it put nothing in the room (B3).
		if is_instance_valid(l.room) and not _holds(l.room, hit.position):
			continue
		# The engine's falloff x d^2: what the lamp puts on a patch of the sphere at that distance (its
		# d^-attenuation falls slower than the inverse square, so a far wall takes more than a near one).
		var d := from.distance_to(hit.position)
		var win := omni_falloff(d, l.range_, l.falloff) * d * d
		var albedo := hit_albedo(hit) if drawn else hit_colour(hit)
		l.seen.append([met, win, albedo])
	l.flux = 0.0
	if not seen.is_empty():
		var w := 0.0
		for s: Array in l.seen:
			w += float(s[1])
		l.flux = 4.0 * PI * w / float(seen.size())
	_weigh(l)


## A lamp's mean albedo (linear) from what its rays hit, each at its char now (B3).
func _weigh(l: Lamp) -> void:
	var w := 0.0
	var rho := 0.0
	for s: Array in l.seen:
		var a := charred_albedo(s[2], met_char(s[0]))
		w += float(s[1])
		rho += float(s[1]) * a.get_luminance()
	l.rho = rho / w if w > 0.0 else 0.0


## Is `at` (world) in the building: its walls' box, a little past them, floor to ridge, or a spec room below.
func _holds(b: FalseFrontBuilding, at: Vector3) -> bool:
	var local := b.global_transform.affine_inverse() * at
	var ridge := b.wall_height + b.width * 0.5 * tan(deg_to_rad(b.roof_pitch_degrees)) + 0.5
	var pad := 0.4
	if local.x > -pad and local.x < b.width + pad and local.z > -pad and local.z < b.depth + pad and local.y > -0.8 and local.y < ridge:
		return true
	if _rooms.has(b):
		for pool: Pool in (_rooms[b] as Room).pools.values():
			if pool.id != &"" and pool.box.grow(pad).has_point(local):
				return true
	return false


static func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, dir: Vector3, reach: float, exclude: Array[RID]) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from + dir * RAY_START, from + dir * reach, Layers.WORLD)
	q.exclude = exclude
	return Structure.look(space.intersect_ray(q))  # (a resting building's board: its row to read, none made, #2262)


## What a ray met, as its lamp keeps hold of it (gameplay's, #2262): [the member or null, its structure, its
## id], one a member a lamp (its `touches`); empty for what isn't a member. By its id, for a resting board
## has no member, and one that rests later loses the one it had.
static func _met(l: Lamp, hit: Dictionary) -> Array:
	var id: StringName
	var met: Array
	if hit.has("row"):
		id = (hit.rows as MemberRows).ids[hit.row]
		met = [null, hit.structure, id]
	elif hit.collider is StructureMember:
		var m := hit.collider as StructureMember
		id = m.member_id
		met = [m, m.get_parent(), id]
	else:
		return []
	if not l.touches.has(id):
		l.touches[id] = met
	return l.touches[id]


## How charred what a ray met is now (`char_of`): 0 for a board at rest (nothing's been done to it, or it
## couldn't rest) and for what isn't a member; -1 once it's gone.
static func met_char(met: Array) -> float:
	if met.is_empty():
		return 0.0
	if not is_instance_valid(met[0]):
		met[0] = null
		if not is_instance_valid(met[1]) or not met[1] is Structure:
			return -1.0
		var s := met[1] as Structure
		if s.sleep != null and s.sleep.rows != null and s.sleep.rows.resting(met[2]) >= 0:
			return 0.0
		met[0] = s.members.get(met[2])  # (made a node since)
		if met[0] == null:
			return -1.0
	return char_of(met[0])


## What one ray's surface gives back, per unit of its lamp's light energy.
func _bounce(lamp: OilLamp, l: Lamp, from: Vector3, hit: Dictionary, share := PATCH_SHARE, drawn := false) -> Dictionary:
	var tn := tune()
	var d := from.distance_to(hit.position)
	var albedo := hit_albedo(hit) if drawn else hit_colour(hit)
	# How much it gives back: its lightness as it looks (sRGB), the painted look's, not linear's.
	var lightness := albedo.linear_to_srgb().get_luminance()
	var hue := albedo / maxf(maxf(albedo.r, albedo.g), maxf(albedo.b, 0.001))
	# Its colour bleed: the tuning's (none: the painted look's), or the building's own (B1: warm off wood, grey off stone).
	var tint := tn.tint
	if is_instance_valid(l.room) and _rooms.has(l.room):
		tint = float((_rooms[l.room] as Room).bounce.get("tint", tint)) if l.pool != &"" else tint
	var colour := Color.WHITE.lerp(Color(hue.r, hue.g, hue.b), tint) * lamp._light.light_color
	# A ray stands for a sixth of the lamp's light (4 pi / 6 sr): what falls on that patch, as
	# a diffuse surface gives it back (over pi), the same near or far (a far patch is bigger and
	# dimmer) but inside the lamp's range (the engine's window).
	var met := _met(l, hit)
	var per := tn.bounce_gain * share * omni_window(d, l.range_)
	var burnt := met_char(met)
	if burnt > 0.0:
		lightness = charred_albedo(albedo, burnt).linear_to_srgb().get_luminance()
	return {"pos": hit.position, "normal": hit.normal, "colour": colour, "gain": per * lightness,
			"member": hit.collider, "met": met, "sound": albedo, "per": per, "char": burnt}


## The window the engine puts on an omni light's reach: (1 - (d/range)^4)^2.
static func omni_window(d: float, reach: float) -> float:
	var w := maxf(1.0 - pow(d / maxf(reach, 0.001), 4.0), 0.0)
	return w * w


## The engine's own omni falloff: Godot's (1 - (d/range)^4)^2 window over d^-attenuation.
static func omni_falloff(d: float, reach: float, attenuation: float) -> float:
	var nd := pow(d / maxf(reach, 0.001), 4.0)
	var w := maxf(1.0 - nd, 0.0)
	return w * w * pow(maxf(d, 0.0001), -attenuation)


## How charred a surface is now (B3): its member's char as its structure draws it (FireSystem's
## `show_fire`, 0 sound to 1 charred through); 0 for anything else.
static func char_of(collider: Object) -> float:
	var m := collider as StructureMember
	if m == null or not is_instance_valid(m):
		return 0.0
	var s := m.get_parent() as Structure
	return s.fire_look(m).x if s else 0.0


## The mean albedo (linear) of a surface `sound` charred `amount` as the char overlay draws it
## (src/fire/char.gdshaderinc's char_look: a place chars once the amount passes its lead, scorched brown, then
## black, over the sound wood), averaged over the places' leads (spread evenly).
const CHAR_BROWN := Color(0.22, 0.12, 0.06)
const CHAR_BLACK := Color(0.04, 0.032, 0.03)
const CHAR_STEPS := 32
static func charred_albedo(sound: Color, amount: float) -> Color:
	if amount <= 0.0:
		return sound
	var sum := Color(0, 0, 0, 0)
	for i in CHAR_STEPS:
		var lead := (float(i) + 0.5) / float(CHAR_STEPS)
		var depth := clampf((amount * 1.3 - (1.0 - lead)) * 2.2, 0.0, 1.0)
		sum += sound.lerp(CHAR_BROWN.lerp(CHAR_BLACK, smoothstep(0.1, 0.7, depth)), smoothstep(0.0, 0.55, depth))
	var c := sum / float(CHAR_STEPS)
	return Color(c.r, c.g, c.b)


## Each lamp's bounces and albedo as what they light chars (B3, a refresh): a bounce off a member whose
## char moved gives back at its new albedo, and its pool merges again.
func _char_step() -> void:
	# Only while the fire's at work (its members hot or burning: char only moves then), and only the lamps
	# of the buildings it's in (the valley's hundreds of lamps every refresh were ~1.5 ms).
	var fs := FireSystem.find(get_tree()) if is_inside_tree() else null
	if fs == null or fs.active.is_empty():
		return
	var at := {}
	for m: Variant in fs.active:
		if is_instance_valid(m):
			at[(m as Node).get_parent()] = true
	for key: Variant in _lamps.keys():
		var l: Lamp = _lamps[key]
		if not l.shines or l.dirty or not at.has(l.room):
			continue
		var moved := false
		for h: Dictionary in l.hits:
			var burnt := met_char(h.get("met", []))
			if burnt < 0.0 or absf(burnt - float(h.char)) < 0.02:
				continue
			moved = true
			h.char = burnt
			var albedo: Color = charred_albedo(h.sound, burnt)
			h.gain = float(h.per) * albedo.linear_to_srgb().get_luminance()
		var weigh := moved
		if not weigh:
			for sn: Array in l.seen:
				if met_char(sn[0]) > 0.0:
					weigh = true
					break
		if weigh:
			_weigh(l)
			(_rooms[l.room] as Room).fill_due = true
		if moved:
			_merge_due(l.room, l.pool)


## A surface's colour: its wood's texture averaged (a member's look or wood), else the default.
static func surface_colour(collider: Object) -> Color:
	var m := collider as StructureMember
	return wood_colour(m.look if m.look != &"" else m.wood) if m != null else tune().default_albedo


## `surface_colour` of what a ray met (`_ray`'s hit): a resting board's read from its row (gameplay's, #2262).
static func hit_colour(hit: Dictionary) -> Color:
	return wood_colour((hit.rows as MemberRows).drawn_wood_of(hit.row)) if hit.has("row") else surface_colour(hit.collider)


## A wood's texture averaged (linear).
static func wood_colour(wood: StringName) -> Color:
	if _albedo.has(wood):
		return _albedo[wood]
	var c := tune().default_albedo
	var tex := WoodMaterials.texture_for(wood)
	var img: Image = tex.get_image() if tex else null
	if img and not img.is_empty():
		img = img.duplicate()
		if img.is_compressed():
			img.decompress()
		img.resize(4, 4, Image.INTERPOLATE_BILINEAR)
		var sum := Color(0, 0, 0, 0)
		for y in 4:
			for x in 4:
				sum += img.get_pixel(x, y).srgb_to_linear()
		c = Color(sum.r / 16.0, sum.g / 16.0, sum.b / 16.0)
	_albedo[wood] = c
	return c


## A surface's colour as it's drawn (B1, linear): its member's (or prop's) material, the library's mean
## for it (a scan's `mean_linear` by its tint at its age, or its paint; the rubble's stone, a flag's face
## from above), cached by material; else the palette's (surface_colour).
static func drawn_albedo(collider: Object, normal: Vector3) -> Color:
	var mi: MeshInstance3D = null
	# (Gameplay's, #2209: a member's material read as it rests, its nodes and its mesh not made for a look.)
	var m: Material = (collider as StructureMember).drawn_material() if collider is StructureMember else null
	if collider is StructureMember:
		mi = (collider as StructureMember).drawn_node() if m == null else null
	elif collider is Node:
		for c in (collider as Node).get_children():
			if c is MeshInstance3D:
				mi = c
				break
	if mi:
		m = mi.material_override
		if m == null and mi.mesh and mi.mesh.get_surface_count() > 0:
			m = mi.get_active_material(0)
	return _drawn_mean(m, normal, {"collider": collider})


## `drawn_albedo` of what a ray met (`_ray`'s hit): a resting board's material read from its row.
static func hit_albedo(hit: Dictionary) -> Color:
	if not hit.has("row"):
		return drawn_albedo(hit.collider, hit.normal)
	return _drawn_mean((hit.rows as MemberRows).drawn_material_of(hit.row), hit.normal, hit)


# A material's mean by which way its face looks, kept; `hit`'s palette's where there's none to tell.
static func _drawn_mean(m: Material, normal: Vector3, hit: Dictionary) -> Color:
	if m == null:
		return hit_colour(hit)
	var up := normal.y > 0.7
	var key := "%d/%s" % [m.get_instance_id(), up]
	if _albedo.has(key):
		return _albedo[key]
	var c: Variant = material_albedo(m, up)
	var out: Color = c if c is Color else hit_colour(hit)
	_albedo[key] = out
	return out


## A material's mean albedo (linear), or null when it can't be told.
static func material_albedo(m: Material, up := false) -> Variant:
	if m is StandardMaterial3D:
		var sm := m as StandardMaterial3D
		var c := sm.albedo_color.srgb_to_linear()
		if sm.albedo_texture:
			c *= _texture_mean(sm.albedo_texture)
		return c
	if not m is ShaderMaterial:
		return null
	var s := m as ShaderMaterial
	var wm: Variant = s.get_shader_parameter(&"wall_mean")
	if wm is Vector3:
		# The rubble's (rubble_stone.gdshader): its stone's mean, a flag's dressed face from above.
		var mean: Vector3 = wm
		var fm: Variant = s.get_shader_parameter(&"face_mean")
		if up and bool(s.get_shader_parameter(&"has_face")) and fm is Vector3:
			mean = fm
		var tint: Variant = s.get_shader_parameter(&"wall_tint")
		var t := (tint as Color).srgb_to_linear() if tint is Color else Color.WHITE
		return Color(mean.x * t.r, mean.y * t.g, mean.z * t.b)
	var tex: Variant = s.get_shader_parameter(&"albedo_a")
	if tex is Texture2D and (tex as Texture2D).resource_path != "":
		# A library wood (scan_wood.gdshader): the scan's mean by its tint at its age, under its paint.
		var dir := (tex as Texture2D).resource_path.get_base_dir()
		var mean: Variant = _scan_mean(dir)
		if mean == null:
			mean = _texture_mean(tex as Texture2D)
		var age := float(s.get_shader_parameter(&"age")) if s.get_shader_parameter(&"age") != null else 0.0
		var tn := _param_colour(s, &"tint_new")
		var tm := _param_colour(s, &"tint_mid")
		var to := _param_colour(s, &"tint_old")
		var tint := tn.lerp(tm, clampf(age * 2.0, 0.0, 1.0)) if age < 0.5 else tm.lerp(to, clampf(age * 2.0 - 1.0, 0.0, 1.0))
		var c: Color = (mean as Color) * tint
		var paint: Variant = s.get_shader_parameter(&"paint")
		if paint != null and float(paint) > 0.0:
			c = c.lerp(_param_colour(s, &"paint_color"), clampf(float(paint), 0.0, 1.0))
		return c
	return null


static func _param_colour(s: ShaderMaterial, name: StringName) -> Color:
	var v: Variant = s.get_shader_parameter(name)
	if v is Color:
		return (v as Color).srgb_to_linear()
	if v is Vector3:
		return Color((v as Vector3).x, (v as Vector3).y, (v as Vector3).z).srgb_to_linear()
	return Color.WHITE


## A scan's own mean (its meta.json `mean_linear`), or null.
static func _scan_mean(dir: String) -> Variant:
	var f := FileAccess.open(dir + "/meta.json", FileAccess.READ)
	if f == null:
		return null
	var meta: Variant = JSON.parse_string(f.get_as_text())
	if meta is Dictionary and (meta as Dictionary).get("mean_linear") is Array and (meta.mean_linear as Array).size() == 3:
		var a: Array = meta.mean_linear
		return Color(float(a[0]), float(a[1]), float(a[2]))
	return null


static func _texture_mean(tex: Texture2D) -> Color:
	var img: Image = tex.get_image() if tex else null
	if img == null or img.is_empty():
		return Color(0.5, 0.5, 0.5)
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.resize(4, 4, Image.INTERPOLATE_BILINEAR)
	var sum := Color(0, 0, 0, 0)
	for y in 4:
		for x in 4:
			sum += img.get_pixel(x, y).srgb_to_linear()
	return Color(sum.r / 16.0, sum.g / 16.0, sum.b / 16.0)


## The room's bounces merged into its spots: near ones facing the same way are one light, the
## strongest max_bounces_per_room kept.
func _merge(r: Room, pool: Pool) -> void:
	pool.merge_due = false
	var tn := tune()
	var clusters: Array = []  # {pos, normal, weight, colour, feeds}
	for key: Variant in _lamps.keys():
		var l: Lamp = _lamps[key]
		if l.room != r.building or l.pool != pool.id or not l.shines or not is_instance_valid(key):
			continue
		var lamp := key as OilLamp
		for h: Dictionary in l.hits:
			var w: float = h.gain * lamp.energy
			if w <= 0.0:
				continue
			var into: Dictionary = {}
			for c: Dictionary in clusters:
				if (c.pos as Vector3).distance_to(h.pos) < tn.bounce_merge and (c.normal as Vector3).dot(h.normal) > 0.7:
					into = c
					break
			if into.is_empty():
				clusters.append({"pos": h.pos, "normal": h.normal, "weight": w, "colour": h.colour * w, "feeds": [[l, h.gain]]})
			else:
				var total: float = into.weight + w
				into.pos = (into.pos * into.weight + h.pos * w) / total
				into.normal = ((into.normal as Vector3) * into.weight + (h.normal as Vector3) * w).normalized()
				into.weight = total
				into.colour = (into.colour as Color) + h.colour * w
				(into.feeds as Array).append([l, h.gain])
	clusters.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.weight > b.weight)
	clusters = clusters.filter(func(c: Dictionary) -> bool: return c.weight >= tn.min_bounce_energy)
	var to_local := r.building.global_transform.affine_inverse()
	if not pool.walls.is_empty():
		# A spec room's (B1): a floor's or ceiling's bounce by a partition sits a little into the room (the
		# lit patch lies this side of the boards), and each spot's reach stops at the partitions; one whose
		# cone would cross one within REACH_LEAST is dropped (it lit nothing), its place in the cap to the next.
		var kept: Array = []
		for c: Dictionary in clusters:
			var ln := (to_local.basis * (c.normal as Vector3)).normalized()
			var lp := nudged(to_local * ((c.pos as Vector3) + (c.normal as Vector3) * tn.bounce_offset), ln, pool)
			c.local = lp
			c.reach = clipped_reach(lp, ln, tn.bounce_spread, pool.walls)
			if c.reach >= REACH_LEAST:
				kept.append(c)
		clusters = kept
	clusters.resize(mini(clusters.size(), int(r.bounce.get("cap", tn.max_bounces_per_room)) if pool.id != &"" else tn.max_bounces_per_room))
	while pool.spots.size() > clusters.size():
		pool.spots.pop_back().queue_free()
	while pool.spots.size() < clusters.size():
		var s := SpotLight3D.new()
		s.name = "Bounce%s%d" % ["" if pool.id == &"" else String(pool.id).to_pascal_case(), pool.spots.size()]
		s.shadow_enabled = false
		s.light_specular = 0.0
		s.add_to_group(&"room_light_bounce")
		r.building.add_child(s)
		pool.spots.append(s)
	pool.feeds.clear()
	for i in clusters.size():
		var c: Dictionary = clusters[i]
		var s := pool.spots[i]
		var n: Vector3 = c.normal
		var up := Vector3.UP if absf(n.y) < 0.9 else Vector3.FORWARD
		s.global_transform = Transform3D(Basis.looking_at(n, up), (c.pos as Vector3) + n * tn.bounce_offset)
		var col: Color = c.colour / maxf(c.weight, 0.0001)
		s.light_color = col
		s.spot_angle = tn.bounce_spread
		s.spot_range = maxf(tn.bounce_reach_min, tn.bounce_reach * _reach_of(c.feeds))
		if c.has("local"):
			s.global_position = r.building.global_transform * (c.local as Vector3)
			s.spot_range = minf(s.spot_range, float(c.reach))
		s.spot_attenuation = tn.bounce_attenuation
		s.spot_angle_attenuation = tn.bounce_angle_attenuation
		s.light_volumetric_fog_energy = tn.bounce_haze
		s.light_energy = 0.0
		r.reach = maxf(r.reach, s.spot_range)
		pool.feeds.append(c.feeds)
	_flicker_pool(pool, true)


## A spot facing along a partition (a floor's, a ceiling's) moved at least NUDGE off it, into its room
## (never past the room's middle).
const NUDGE := 1.2
## The least reach a spec room's bounce keeps after its partitions stop it (m).
const REACH_LEAST := 1.0
static func nudged(at: Vector3, n: Vector3, pool: Pool) -> Vector3:
	for w: Array in pool.walls:
		var axis := int(w[0])
		if absf(n[axis]) >= 0.5:
			continue
		var out := float(w[2])
		var want := minf(NUDGE, pool.box.size[axis] * 0.5)
		if (float(w[1]) - at[axis]) * out < want:
			at[axis] = float(w[1]) - out * want
	return at


## How far a shadowless spot at `at` facing `n` (half angle `spread` degrees, the building's space) may
## reach before its cone crosses one of its room's partitions (B1): for a wall `h` in front whose
## outward normal is `theta` from the spot's axis, the nearest point past it in the cone is
## h / cos(max(0, theta - spread)); none if theta - spread >= 90 (the wall is behind the cone).
static func clipped_reach(at: Vector3, n: Vector3, spread: float, walls: Array) -> float:
	var reach := INF
	for w: Array in walls:
		var axis := int(w[0])
		var out := float(w[2])
		var h := maxf((float(w[1]) - at[axis]) * out, 0.05)
		var u := Vector3.ZERO
		u[axis] = out
		var theta := rad_to_deg(acos(clampf(n.dot(u), -1.0, 1.0)))
		var off := theta - spread
		if off >= 90.0:
			continue
		reach = minf(reach, h / cos(deg_to_rad(maxf(off, 0.0))))
	return reach


func _reach_of(feeds: Array) -> float:
	var most := 0.0
	for f: Array in feeds:
		most = maxf(most, (f[0] as Lamp).range_)
	return most


## Each spot's energy from its lamps' light at their last turn (their flicker; a lamp gone out gives none
## till the next refresh merges it away).
func _flicker(r: Room) -> void:
	for pool: Pool in r.pools.values():
		_flicker_pool(pool)


## `force`: spots just made or moved (their lamps' light read again, every spot written).
func _flicker_pool(pool: Pool, force := false) -> void:
	if force:
		pool.sent.resize(pool.spots.size())
		for feed: Array in pool.feeds:
			for f: Array in feed:
				var l: Lamp = f[0]
				l.out = (l.node as OilLamp).gives() if is_instance_valid(l.node) else 0.0
	for i in pool.spots.size():
		var e := 0.0
		for f: Array in pool.feeds[i]:
			e += (f[0] as Lamp).out * float(f[1])
		var was := pool.sent[i]
		if not force and absf(was - e) <= 0.005 * maxf(e, 0.01) and (was > 0.0) == (e > 0.0):
			continue
		pool.sent[i] = e
		var s := pool.spots[i]
		s.light_energy = e
		s.visible = e > 0.0


# --- the room's own fill -------------------------------------------------------------------------

## Each room's share of its lamps lit (on a refresh: lamps only change then).
func _shares() -> void:
	var all := {}
	var lit := {}
	for key: Variant in _lamps.keys():
		var l: Lamp = _lamps[key]
		if l.room == null or not is_instance_valid(l.room):
			continue
		all[l.room] = float(all.get(l.room, 0.0)) + l.energy
		if l.shines:
			lit[l.room] = float(lit.get(l.room, 0.0)) + l.energy
	for b: FalseFrontBuilding in _live_rooms():
		var a: float = all.get(b, 0.0)
		(_rooms[b] as Room).share = float(lit.get(b, 0.0)) / a if a > 0.0 else 1.0


func _fill(r: Room, day: float, level := 1.0, dusk := 0.0) -> void:
	if not is_instance_valid(r.probe):
		return
	var tn := tune()
	for z: Zone in r.zones:
		if z.room and is_instance_valid(z.probe) and z.probe.visible != tn.room_fills:
			z.probe.visible = tn.room_fills
	if _zones_on(r):
		_zones_light(r, day, level, dusk)
	var scale := tn.ambient_scale * (r.share if tn.ambient_follows_lamps else 1.0)
	if not is_equal_approx(float(r.probe.get_meta(&"room_light_scale", -1.0)), scale):
		r.probe.set_meta(&"room_light_scale", scale)
	var c := fill_colour(r.building)
	if r.probe.ambient_color != c:
		r.probe.ambient_color = c


## A building's fills from its own light (B2, a spec whose `light.bounce.fill` asks): its probes, each a zone.
func _fill_zones(r: Room) -> void:
	var fill: Variant = r.bounce.get("fill", false)
	if not (fill is Dictionary or (fill is bool and fill)):
		return
	for name: String in ["InteriorAmbient", "CellarAmbient"]:
		var probe := r.building.get_node_or_null(NodePath(name)) as ReflectionProbe
		if probe == null:
			continue
		var z := Zone.new()
		z.probe = probe
		# (a cellar's probe covers the whole underfloor; its zone is the cellar: SpecBuilding's `fill_box`, #2163)
		z.box = probe.get_meta(&"fill_box", AABB(probe.position - probe.size * 0.5, probe.size))
		z.night_base = float(probe.get_meta(&"night_ambient", -1.0))
		z.day_base = float(probe.get_meta(&"day_ambient", -1.0))
		r.zones.append(z)
	_room_zones(r)


## How far a room's fill probe stands past its rooms' rects toward a room beside them (m: the middle of a
## partition), how near the house's own probe's face it takes that face instead (an outside wall), and the
## distance its fill is full from its faces (a partition's face is ROOM_FILL_PAST inside it).
const ROOM_FILL_PAST := 0.05
const ROOM_FILL_SNAP := 0.4
const ROOM_FILL_EDGE := 0.02


## A spec's rooms with their own fill (#2163; `light.fills`: [{id, rooms: [ids], and any of the fill's dials}]):
## a probe each inside the house's, over its rooms' rects from their floor to the boards over them. Of two
## probes at one point Godot gives the smaller one's fill, fading to the larger's only over the smaller's own
## blend distance from its faces (measured, 4.7.2: no mean, no order of making), so a room's probe stands for
## the house's inside its box and the house's is untouched round it. One fill a house set a dim room and a lit
## one against each other only by their windows: the doctor's dispensary could not rise without paling his
## front office (the critic chose the new light in every dim room and the old in every lit one). Each is a
## reflection probe of the atlas's 64: name the rooms that need one, not every room.
func _room_zones(r: Room) -> void:
	var b := r.building
	var spec: Variant = b.get(&"spec")
	var hp := r.probe
	if not is_instance_valid(hp) or r.zones.is_empty() or not spec is Dictionary or not (spec as Dictionary).get("light") is Dictionary:
		return
	var fills: Variant = ((spec as Dictionary).light as Dictionary).get("fills")
	if not fills is Array:
		return
	var lv: Dictionary = (spec as Dictionary).get("levels", {})
	var tops := {}
	for k: String in ["cellar", "ground", "upper"]:
		if lv.get(k) is Dictionary and (lv[k] as Dictionary).has("top"):
			tops[k] = float(lv[k].top)
	var hbox := AABB(hp.position - hp.size * 0.5, hp.size)
	for f: Variant in fills:
		if not f is Dictionary or not (f as Dictionary).get("rooms") is Array:
			continue
		var box := room_fill_box((spec as Dictionary).get("rooms", []), (f as Dictionary).rooms, tops, hbox)
		if box.size.x <= 0.0:
			continue
		var name := "RoomAmbient_%s" % String((f as Dictionary).get("id", (f as Dictionary).rooms[0]))
		var probe := b.get_node_or_null(NodePath(name)) as ReflectionProbe
		if probe == null:
			probe = ReflectionProbe.new()
			probe.name = name
			probe.interior = true
			probe.box_projection = true
			probe.intensity = hp.intensity
			probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
			probe.update_mode = ReflectionProbe.UPDATE_ONCE
			probe.add_to_group(&"interior_ambient")
			b.add_child(probe)
		probe.size = box.size
		probe.position = box.get_center()
		probe.blend_distance = ROOM_FILL_EDGE
		probe.ambient_color = hp.ambient_color
		probe.ambient_color_energy = hp.ambient_color_energy
		# (DayCycle's, with RoomLight's fill off: the house's own constants, or the room's)
		probe.set_meta(&"night_ambient", float((f as Dictionary).get("night_fill", hp.get_meta(&"night_ambient", 0.04))))
		if (f as Dictionary).has("day_fill") or hp.has_meta(&"day_ambient"):
			probe.set_meta(&"day_ambient", float((f as Dictionary).get("day_fill", hp.get_meta(&"day_ambient", 0.45))))
		var z := Zone.new()
		z.probe = probe
		z.box = box
		z.room = true
		z.dials = f
		z.night_base = float(probe.get_meta(&"night_ambient", -1.0))
		z.day_base = float(probe.get_meta(&"day_ambient", -1.0))
		r.zones.append(z)


## The box of a room fill's probe, in the building's space: its rooms' rects together, ROOM_FILL_PAST past them
## (to a partition's middle), a side within ROOM_FILL_SNAP of the house's probe's taking the house's (an outside
## wall: the house's fill is full from the wall line in); from the house's floor, or for rooms upstairs from
## just under their own boards' top, to just under the top of the boards over them, or the house's top.
static func room_fill_box(rooms: Array, ids: Array, tops: Dictionary, house: AABB) -> AABB:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var level := ""
	for room: Variant in rooms:
		if not room is Dictionary or not ids.has((room as Dictionary).get("id")):
			continue
		var rc: Array = (room as Dictionary).rect
		lo = Vector2(minf(lo.x, float(rc[0])), minf(lo.y, float(rc[1])))
		hi = Vector2(maxf(hi.x, float(rc[2])), maxf(hi.y, float(rc[3])))
		level = String((room as Dictionary).get("level", "ground"))
	if lo.x == INF or not tops.has(level):
		return AABB()
	var he := house.end
	var x0 := house.position.x if lo.x - house.position.x < ROOM_FILL_SNAP else lo.x - ROOM_FILL_PAST
	var x1 := he.x if he.x - hi.x < ROOM_FILL_SNAP else hi.x + ROOM_FILL_PAST
	var z0 := house.position.z if lo.y - house.position.z < ROOM_FILL_SNAP else lo.y - ROOM_FILL_PAST
	var z1 := he.z if he.z - hi.y < ROOM_FILL_SNAP else hi.y + ROOM_FILL_PAST
	var floor_y: float = tops[level]
	var y0 := house.position.y
	var y1 := he.y
	for k: String in tops:
		var t: float = tops[k]
		if t < floor_y - 0.5 and house.position.y < floor_y - 0.5:
			y0 = floor_y - ROOM_FILL_EDGE - 0.002  # (a storey under it: from its own boards' top down that far)
		if t > floor_y + 0.5 and t - 0.002 < y1:
			y1 = t - 0.002
	return AABB(Vector3(x0, y0, z0), Vector3(x1 - x0, y1 - y0, z1 - z0))


func _zones_on(r: Room) -> bool:
	return not r.zones.is_empty() and tune().bounce_fill > 0.5


## The zone that holds `local` (the building's space): the one whose box does, else the nearest in height.
static func _zone_of(r: Room, local: Vector3) -> Zone:
	var best: Zone = null
	var gap := INF
	for z: Zone in r.zones:
		if z.room:
			continue
		if z.box.grow(0.3).has_point(local):
			return z
		var d := absf(local.y - z.box.get_center().y)
		if d < gap:
			gap = d
			best = z
	return best


## The zones a light at `local` counts in: the house's or the cellar's (`_zone_of`), and each room's own that holds it.
static func _zones_of(r: Room, local: Vector3) -> Array[Zone]:
	var out: Array[Zone] = [_zone_of(r, local)]
	for z: Zone in r.zones:
		if z.room and z.box.has_point(local):
			out.append(z)
	return out


## Each zone's fill from the light in it now (on a refresh): its lamps' flux on its surfaces, and by day its
## windows' too, x the mean albedo over (1 - it), over its surface, x its enclosure; never under its floors.
## Written to its probe's metas `room_fill_night` / `room_fill_day` (DayCycle's, and _zones_light's).
func _zone_fills(r: Room) -> void:
	if not _zones_on(r):
		if not r.zones.is_empty() and is_instance_valid(r.zones[0].probe) and r.zones[0].probe.has_meta(&"room_fill_night"):
			_zones_off(r)
		return
	var tn := tune()
	var b := r.building
	var fill: Dictionary = r.bounce.fill if r.bounce.get("fill") is Dictionary else {}
	var to_local := b.global_transform.affine_inverse()
	var cfg: DayCycleConfig = null
	var clock := get_tree().get_first_node_in_group(&"day_cycle") as DayCycle if is_inside_tree() else null
	if clock:
		cfg = clock.config
	for z: Zone in r.zones:
		z.lamp_flux = 0.0
		z.window_flux = 0.0
		z.fire_flux = 0.0
		z.rho = 0.0
		z.enclosure = 1.0
	for l: Lamp in _lamps.values():
		if l.room != b or not l.shines or l.flux <= 0.0:
			continue
		var f := l.energy * l.flux
		for z: Zone in _zones_of(r, to_local * l.pos):
			z.lamp_flux += f
			z.rho += f * l.rho
	# The fire's own light (B3): each of FireSystem's lights in a zone, on its box's surfaces, at the
	# albedo its lamps found (charring as it burns), else the default's.
	var fs := FireSystem.find(get_tree()) if is_inside_tree() else null
	if fs:
		for fl: OmniLight3D in fs.lights():
			if not is_instance_valid(fl) or not fl.visible:
				continue
			var local := to_local * fl.global_position
			var housed := false
			for z: Zone in r.zones:
				if (z.room or not housed) and z.box.grow(0.5).has_point(local):
					var f := float(fl.get_meta(&"energy", fl.light_energy)) * box_flux(local, z.box, fl.omni_range, fl.omni_attenuation)
					z.fire_flux += f
					housed = housed or not z.room
	var open := {}
	var built := {}
	for o: Dictionary in r.openings:
		var rect: Rect2 = o.rect
		var mid: Vector3 = r.zones[0].box.get_center()
		var its: Array[Zone] = [_zone_of(r, Vector3(mid.x, rect.get_center().y, mid.z))]
		# (a room's own: by where the opening is, a step in from its wall)
		var w: Dictionary = o.get("frame", {})
		if w.has("origin"):
			var c := rect.get_center()
			var at: Vector3 = (w.origin as Vector3) + (w.along as Vector3) * c.x + Vector3.UP * c.y + (w.inward as Vector3) * 0.4
			for rz: Zone in r.zones:
				if rz.room and rz.box.has_point(at):
					its.append(rz)
		for z: Zone in its:
			if o.kind != &"hole":
				built[z] = float(built.get(z, 0.0)) + float(o.get("area", rect.get_area()))
		var area := let_in(o)  # (shut or boarded, it's wall again: #2176)
		if area <= 0.0:
			continue
		for z: Zone in its:
			open[z] = float(open.get(z, 0.0)) + area
		# The sky through it at full daylight: its spot's energy (as _openings_light gives it) over its cone.
		var size := clampf(sqrt(area / WINDOW_AREA), 0.15, sqrt(tn.opening_max_area / WINDOW_AREA))
		var e := tn.opening_day_energy * float(b.get_meta(&"room_window_gain", 1.0)) * size
		# (over its cone as its light is spread in it: a daylight window's DAY_LOBE whatever its dials, as its energy is)
		var spread := (o.spot as SpotLight3D).spot_angle if is_instance_valid(o.spot) else 45.0
		for z: Zone in its:
			z.window_flux += e * TAU * (DAY_LOBE if r.daylight and o.kind != &"hole" else lobe(spread, 1.5))
	for z: Zone in r.zones:
		var s := z.box.size
		z.area = 2.0 * (s.x * s.y + s.y * s.z + s.x * s.z)
		z.rho = z.rho / z.lamp_flux if z.lamp_flux > 0.0 else tn.default_albedo.get_luminance()
		z.lamp_flux += z.fire_flux
		var walls := 2.0 * (s.x + s.z) * s.y
		z.enclosure = clampf(1.0 - float(open.get(z, 0.0)) / maxf(walls, 0.01), 0.0, 1.0)
		var own: Dictionary = z.dials
		var lamps := fill_level(z.lamp_flux * float(own.get("gain", fill.get("gain", tn.fill_gain))), z.rho, z.area, z.enclosure)
		var windows := fill_level(z.window_flux * float(own.get("window_gain", fill.get("window_gain", tn.fill_window_gain))), z.rho, z.area, z.enclosure)
		var nb := z.night_base if z.night_base >= 0.0 else (cfg.interior_ambient_night if cfg else 0.04)
		var db := z.day_base if z.day_base >= 0.0 else (cfg.interior_ambient_day if cfg else 0.45)
		z.night_least = nb * float(own.get("floor", fill.get("floor", tn.fill_floor)))
		# (#2176) The day's least is the daylight its doors and windows let in, so it follows them: every one of
		# them shut or boarded, the room's least is the night's (a shuttered room by day was lit by nothing).
		var lit := clampf(float(open.get(z, 0.0)) / float(built[z]), 0.0, 1.0) if float(built.get(z, 0.0)) > 0.0 else 1.0
		z.day_floor = db * float(own.get("day_floor", fill.get("day_floor", tn.fill_day_floor)))
		z.lit = lit
		z.lamps = lamps
		z.windows = windows
		z.eye = OilLamp.eye
		z.night = _zone_night(z)
		z.day = _zone_day(z)
		if not is_equal_approx(float(z.probe.get_meta(&"room_fill_night", -1.0)), z.night):
			z.probe.set_meta(&"room_fill_night", z.night)
		if not is_equal_approx(float(z.probe.get_meta(&"room_fill_day", -1.0)), z.day):
			z.probe.set_meta(&"room_fill_day", z.day)


## A zone's fill by full day: its least (the night's with every opening shut, #2176) or its lamps' and windows'
## together, the lamps' share as the eye has it by day (OilLamp.eye, #2163: a lamp lit by day isn't brighter for
## the eye having opened to a dim room, and neither is what it gives the room), the windows' and the day's least
## as the sky gives them (`sky_level`: less with the sun low).
## A zone's fill with no daylight: its least or its lamps', and under the twilight its windows' too
## (`dusk_level`: what DayCycle's blend toward the day's fill no longer gives once `daylight` is gone).
static func _zone_night(z: Zone) -> float:
	return maxf(z.night_least, z.lamps + z.windows * z.dusk)


static func _zone_day(z: Zone) -> float:
	var lamps := z.lamps * z.eye
	return maxf(lerpf(maxf(z.night_least, lamps), z.day_floor * z.sky, z.lit), lamps + z.windows * z.sky)


## What a light at `at` puts on the surfaces of `box` (both in the building's space), per unit of its energy
## (B3, the fire's): its six rays along the axes to the box's sides, as a lamp's flux (4 pi x their mean of
## the engine's falloff x d^2), without casting them; a light at a wall puts little on it.
static func box_flux(at: Vector3, box: AABB, reach: float, attenuation: float) -> float:
	var p := at.clamp(box.position, box.end)
	var w := 0.0
	for axis in 3:
		for d: float in [p[axis] - box.position[axis], box.end[axis] - p[axis]]:
			w += omni_falloff(d, reach, attenuation) * d * d
	return 4.0 * PI * w / 6.0


## A room's fill (probe energy) from the light put on its surfaces (`flux`), their mean albedo `rho`, its
## surface `area` (m2) and its `enclosure` (1 - its open share): every bounce after the first, spread evenly,
## flux x rho / (1 - rho) / area, and what leaves by its openings doesn't come back.
static func fill_level(flux: float, rho: float, area: float, enclosure: float) -> float:
	var a := clampf(rho, 0.0, tune().fill_albedo_max)
	return flux * a / (1.0 - a) * clampf(enclosure, 0.0, 1.0) / maxf(area, 0.01)


## Each zone's probe at its fill now (DayCycle sets it too when its clock runs; the labs hold it).
func _zones_light(r: Room, day: float, level := 1.0, dusk := 0.0) -> void:
	for z: Zone in r.zones:
		if z.night < 0.0 or not is_instance_valid(z.probe):
			continue
		if absf(OilLamp.eye - z.eye) > 0.01 or absf(level - z.sky) > 0.01:
			z.eye = OilLamp.eye
			z.sky = level
			z.day = _zone_day(z)
			z.probe.set_meta(&"room_fill_day", z.day)
		if absf(dusk - z.dusk) > 0.002:
			z.dusk = dusk
			z.night = _zone_night(z)
			z.probe.set_meta(&"room_fill_night", z.night)
		var e := lerpf(z.night, z.day, day)
		if absf(z.probe.ambient_color_energy - e) > 0.001 * maxf(e, 0.01):
			z.probe.ambient_color_energy = e


## The constant fills back (bounce_fill off, or RoomLight off).
func _zones_off(r: Room) -> void:
	for z: Zone in r.zones:
		z.night = -1.0
		z.day = -1.0
		if is_instance_valid(z.probe):
			z.probe.remove_meta(&"room_fill_night")
			z.probe.remove_meta(&"room_fill_day")
	var clock := get_tree().get_first_node_in_group(&"day_cycle") as DayCycle if is_inside_tree() else null
	if clock:
		clock.apply_visuals()


# --- openings ------------------------------------------------------------------------------------

## `frame` (optional): the wall's own {origin, along, inward} in the building's space, for a wall
## that isn't one of the box's four sides.
func _add_opening(r: Room, wall: StringName, rect: Rect2, kind: StringName, frame := {}) -> Dictionary:
	var s := SpotLight3D.new()
	s.name = "Opening%d" % r.openings.size()
	s.shadow_enabled = false
	# Shadowed by day (`day_window_shadows`), it's cast as the sun's is: by the batches, not the far
	# lamps' copies of them (Layers.VIS_WALLS: each structure's and PropBatch cell's shadow meshes,
	# the same boards again, a draw each in every one of its passes; #2105).
	# Nor the tree outside that sways (Layers.VIS_LEAVES): the spot shines in from the opening.
	s.shadow_caster_mask = Layers.ROOM_CASTERS
	# A soft fill from the sky, so no highlight of its own: on a varnished floor each window's spot
	# showed as a cold blue dot at night (the doctor's, #824 round 1). The old rooms keep MoonWindows'.
	s.light_specular = 0.0 if r.building.has_meta(&"room_window_gain") else 0.2
	s.light_volumetric_fog_energy = 0.6  # a shaft in the room's haze (MoonWindows')
	s.light_energy = 0.0
	s.visible = false
	s.add_to_group(&"room_light_opening")
	r.building.add_child(s)
	var w := frame if not frame.is_empty() else _wall_frame(r.building, wall)
	var o := {"wall": wall, "rect": rect, "kind": kind, "spot": s, "frame": w}
	if kind != &"hole":
		o["open_known"] = false  # (looked at on the next physics ticks: `_open_step`)
		r.open_unknown += 1
	_place_opening(r, o)
	r.openings.append(o)
	r.sky_was = Vector2(-1.0, -1.0)  # lit on the next frame
	r.sun_was = Vector3.ZERO
	r.fill_due = true
	return o


## An opening's spot just inside it: under its head, 38 degrees down (the old rooms': the wall and
## floor by it), or, in a daylight room, partway up the window and nearly level, across the room.
func _place_opening(r: Room, o: Dictionary) -> void:
	var s := o.spot as SpotLight3D
	var w: Dictionary = o.frame
	var rect: Rect2 = o.rect
	var tn := tune()
	var night: bool = o.get("night", false)
	var day: bool = r.daylight and o.kind != &"hole" and not night
	# By day it stands where the opening is open (#2163: a shut door's light is its transom's, not a lamp at
	# the middle of its leaf, which it lit from a hand away).
	var part: Rect2 = o.get("open_part", rect) if day else rect
	var up := part.position.y + part.size.y * tn.day_window_height if day else rect.end.y - 0.1
	var tilt := deg_to_rad(day_axis(tn.day_window_tilt) if day else tn.opening_night_tilt if night else 38.0)
	var inward: Vector3 = w.inward
	var at: Vector3 = (w.origin as Vector3) + (w.along as Vector3) * part.get_center().x + Vector3.UP * up + inward * (FalseFrontBuilding.STUD_D + 0.05)
	var dir := (inward * cos(tilt) + Vector3.DOWN * sin(tilt)).normalized()
	s.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), at)
	o["shaped"] = false
	o.erase("reach")
	o.erase("tilt")
	r.reach_due = true


## A wall in the building's own space: where along it starts, which way along, which way in.
static func _wall_frame(b: FalseFrontBuilding, wall: StringName) -> Dictionary:
	match wall:
		&"back":
			return {"origin": Vector3(0, 0, b.depth), "along": Vector3.RIGHT, "inward": Vector3.FORWARD}
		&"left":
			return {"origin": Vector3.ZERO, "along": Vector3.BACK, "inward": Vector3.RIGHT}
		&"right":
			return {"origin": Vector3(b.width, 0, 0), "along": Vector3.BACK, "inward": Vector3.LEFT}
	return {"origin": Vector3.ZERO, "along": Vector3.RIGHT, "inward": Vector3.BACK}


## Every opening's spot to the sky now: the moon's by night, the day's sky by day.
func _openings_light(r: Room, clock: DayCycle, sky: Vector2) -> void:
	if clock == null or clock.config == null:
		return
	# Only when the sky has moved on, or an opening is new (a hole).
	var cool := dusk_cool(clock.get_sun_direction().y)
	if sky.distance_to(r.sky_was) < 0.002 and absf(cool - r.cool_was) < 0.02:
		return
	r.sky_was = sky
	r.cool_was = cool
	r.fill_due = true
	r.day_light_due = true
	var tn := tune()
	var cfg := clock.config
	r.reach = maxf(r.reach, cfg.moon_window_reach)
	var moon := sky.x
	var day := sky.y
	for o: Dictionary in r.openings:
		var s := o.spot as SpotLight3D
		if not is_instance_valid(s):
			continue
		var rect: Rect2 = o.rect
		var lets := let_in(o)
		var size := clampf(sqrt(lets / WINDOW_AREA), 0.15, sqrt(tn.opening_max_area / WINDOW_AREA)) if lets > 0.0 else 0.0
		# (#1801) the moon's, or the night sky's own glow with none up
		var night_e := cfg.moon_window_energy * maxf(moon, tn.opening_night_sky * (1.0 - day)) * tn.opening_night_gain
		# A building's own daylight gain (a spec's `light.window_day`, #824: its rooms lit by their
		# windows, not a tint).
		var day_e := tn.opening_day_energy * day * float(r.building.get_meta(&"room_window_gain", 1.0))
		if r.daylight and o.kind != &"hole":
			# The same light whatever its cone (each building's `window_day` was set through DAY_LOBE's).
			day_e *= DAY_LOBE / maxf(lobe(tn.day_window_spread, tn.day_window_angle_attenuation), 0.01)
			day_e *= lerpf(1.0, day_steep(float(o.get("tilt", tn.day_window_tilt))), tn.day_window_steep_keep)
		var e := (night_e + day_e) * size
		var shown := e > 0.001
		o["day_e"] = day_e * size if shown else 0.0  # (its bounce by day: `_day_light`)
		if s.visible != shown:
			s.visible = shown
		if not shown:
			continue
		# Written only when it's moved on (each write wakes the render thread when it's on).
		var day_colour := tn.day_window_colour if r.daylight and o.kind != &"hole" else tn.opening_day_colour
		day_colour = day_colour.lerp(tn.dusk_window_colour, cool)
		# A daylight room's windows cast shadows by day (the moon's light is too faint to show one,
		# and each shadowed light costs render CPU: the night view 2.0 -> 3.2 ms with them on).
		var shadows: bool = r.daylight and r.shadows_near and tn.day_window_shadows and o.kind == &"window" and day_e > night_e
		if s.shadow_enabled != shadows:
			s.shadow_enabled = shadows
		var colour := cfg.moon_window_colour.lerp(day_colour, day_e / maxf(night_e + day_e, 0.0001))
		# (#1801) a daylight room's openings turned down onto the floor while the night's light leads
		var night: bool = r.daylight and o.kind != &"hole" and tn.opening_night_tilt > 0.0 and night_e > day_e
		if bool(o.get("night", false)) != night:
			o["night"] = night
			_place_opening(r, o)
		if absf(s.light_energy - e) > 0.002 * e or not s.light_color.is_equal_approx(colour):
			s.light_energy = e
			s.light_color = colour
		if r.daylight and o.kind != &"hole" and not night:
			# Across the room to its far wall, falling off (#829); the reach is cast in a physics
			# frame (moon_window_reach till then).
			var reach: float = o.get("reach", cfg.moon_window_reach)
			if not o.get("shaped", false) or s.spot_range != reach:
				o["shaped"] = o.has("reach")
				s.spot_range = reach
				s.spot_angle = day_spread(day_axis(float(o.get("tilt", tn.day_window_tilt))))
				s.spot_attenuation = tn.day_window_attenuation
				s.spot_angle_attenuation = tn.day_window_angle_attenuation
				# A wide soft source (#2176): its shadows' edges spread with how far they fall.
				s.light_size = tn.day_window_size * minf(rect.size.x, rect.size.y)
		elif not o.get("shaped", false) or s.spot_range != cfg.moon_window_reach:
			o["shaped"] = true
			s.light_size = 0.0
			s.spot_range = cfg.moon_window_reach
			s.spot_angle = clampf(rad_to_deg(atan2(rect.size.x * 0.6, 2.0)) + 34.0, 15.0, 80.0)
			s.spot_attenuation = 0.8
			s.spot_angle_attenuation = 5.0


## A day window's cone for its spot's tilt (degrees): day_window_spread, less whatever of it would point back past
## straight down at its own wall by more than day_window_back. The spot stands a hand in front of its wall, so
## what it threw back fell on the sash, the door and the boards under it from centimetres off, in the shape of
## the cone (#2163, the barber's blind critic: "spot lamps, which 1882 did not have"). A window can't light its
## own wall. Its energy on its axis is as it was and nothing is gathered in, so a tilted window gives the room
## less than it did: the cone's profile is squeezed with it, and the floor at the window's foot loses light as
## well as the sash (a window seen from under itself gives none). At a tilt of 31 (the church's lancets) the
## cone was 63 degrees and held 0.69 of what it held at 78; its pews and floor went about 30% darker. The tilt
## here is the cone's own (`day_axis`), which by its dials is now never steep enough to be squeezed.
static func day_spread(tilt: float) -> float:
	var tn := tune()
	return clampf(90.0 + tn.day_window_back - tilt, 20.0, tn.day_window_spread)


## How far down a day window's cone itself leans (degrees), for where its light is aimed (`tilt`, at the floor
## partway across the room): no further than day_window_axis_max. The two were one, and a high window in a short
## room (the church's side lancets, 31 degrees down) had its cone squeezed to 63 degrees to keep it off its own
## wall: the cone's edge then fell on the end wall as a curve, a compass arc of light starting a metre from the
## corner (#2163, the church's blind critic: "a spotlight's edge, which a window does not have"). A window is a
## flat patch of sky: it lights everything in front of its wall and nothing behind it, with no edge between. So
## the cone leans no more than the wall allows it whole (90 + day_window_back - day_window_spread), where the
## engine's cosine profile is all but out at the rim, and only the bounce off the floor (`_day_bounce`) follows
## the aim. Its light is what it was (`day_steep`).
static func day_axis(tilt: float) -> float:
	return minf(tilt, tune().day_window_axis_max)


## What a window aimed `tilt` degrees down gave of a level one's light when its cone was squeezed to its aim
## (`day_spread(tilt)` against the cone it has now): 1 up to day_window_axis_max, 0.69 at 31.
static func day_steep(tilt: float) -> float:
	var edge := tune().day_window_angle_attenuation
	return lobe(day_spread(tilt), edge) / maxf(lobe(day_spread(day_axis(tilt)), edge), 0.01)


## What a spot's cone holds of a sphere's light, over 2 pi: its profile (the engine's 1 - rim^edge, the rim by
## cosine) summed over a cone of `spread` degrees.
static func lobe(spread: float, edge: float) -> float:
	return (1.0 - cos(deg_to_rad(spread))) * edge / (edge + 1.0)


# --- how open an opening stands (#2176) ----------------------------------------------------------

## What an opening lets in now (m2): its area (a window's with its drapes drawn, a hole's open cells) x how open
## it stands, as the structure tells it (`_open_step`): all of it from open_full up, nothing under open_least.
static func let_in(o: Dictionary) -> float:
	var area := float(o.get("area", (o.rect as Rect2).get_area()))
	var open := float(o.get("open_now", 1.0))
	var tn := tune()
	if open < tn.open_least:
		return 0.0
	return area * minf(open / maxf(tn.open_full, 0.01), 1.0)


## A ray that passes through glass (a pane lets the light in; its sash bars don't).
static func ray_past_glass(space: PhysicsDirectSpaceState3D, from: Vector3, dir: Vector3, reach: float) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * reach, Layers.WORLD)
	var skip: Array[RID] = []
	for i in 4:
		q.exclude = skip
		var hit := space.intersect_ray(q)
		if hit.is_empty() or not (hit.collider is StructureMember and (hit.collider as StructureMember).kind == &"glass"):
			return hit
		skip.append(hit.rid)
	return {}


## The share of an opening that stands open now (physics frame): a grid of rays straight through it, from
## outside its wall's face to inside its studs, glass let through. It notes which part (`open_part`, in the wall's
## own measures; none when all of it or none of it is open) and moves its day spot there when that changes.
func open_share(r: Room, o: Dictionary, space: PhysicsDirectSpaceState3D) -> float:
	var n := maxi(tune().open_cells, 1)
	var w: Dictionary = o.frame
	var rect: Rect2 = o.rect
	var xf := r.building.global_transform
	var inward := (xf.basis * (w.inward as Vector3)).normalized()
	var through := 0
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in n:
		for j in n:
			var at := Vector2(lerpf(rect.position.x, rect.end.x, (i + 0.5) / n), lerpf(rect.position.y, rect.end.y, (j + 0.5) / n))
			var on := xf * ((w.origin as Vector3) + (w.along as Vector3) * at.x + Vector3.UP * at.y)
			if ray_past_glass(space, on - inward * OPEN_OUT, inward, OPEN_OUT + OPEN_IN).is_empty():
				through += 1
				lo = lo.min(at)
				hi = hi.max(at)
	# The part of it that stands open (the cells the rays got through, boxed): where its light stands by day.
	var was: Variant = o.get("open_part")
	var part: Variant = null
	if through > 0 and through < n * n:
		var cell := rect.size / float(n)
		part = Rect2(lo - cell * 0.5, hi - lo + cell)
	if part != was:
		if part == null:
			o.erase("open_part")
		else:
			o["open_part"] = part
		if is_instance_valid(o.get("spot")) and r.daylight and o.kind != &"hole" and not o.get("night", false):
			_place_opening(r, o)
	return float(through) / float(n * n)


## A room's doors and windows looked at for how open they stand (physics frame; `left` of the tick's looks, what's
## left returned): each new one at once and taken as found; then, in view, one every open_recheck seconds over
## their count, its light easing to what's found (a door on the swing has its own looks: `_doors_step`).
func _open_step(r: Room, left: int) -> int:
	var b := r.building
	var space := World.space(b) if b.is_inside_tree() else null
	if space == null:
		return left
	var tn := tune()
	var n := r.openings.size()
	while left > 0 and r.open_unknown > 0:
		var found := false
		for o: Dictionary in r.openings:
			if o.get("open_known", true):
				continue
			found = true
			left -= 1
			r.open_unknown -= 1
			var share := open_share(r, o, space)
			o["open_known"] = true
			if not o.has("open") or absf(share - float(o.open)) > 0.01 or float(o.get("open_now", share)) != share:
				o["open"] = share
				o["open_now"] = share
				_open_changed(r, o)
			break
		if not found:
			r.open_unknown = 0
	if left <= 0 or r.open_unknown > 0 or r.open_wait > 0.0 or r.unseen or n == 0:
		return left
	r.open_wait = tn.open_recheck / float(n)
	r.open_next = (r.open_next + 1) % n
	var o: Dictionary = r.openings[r.open_next]
	if o.kind == &"hole":
		return left
	var share := open_share(r, o, space)
	if absf(share - float(o.get("open", 1.0))) > 0.01:
		o["open"] = share
		o["patch_due"] = true  # (the sun's patch is what gets through now; its light eases with the rest)
		r.patch_due = true
		r.easing = true
	return left - 1


## Every door and window of a room looked at again on the next ticks, and taken as found (a board torn off one).
func _look_at_openings(r: Room) -> void:
	for o: Dictionary in r.openings:
		if o.kind != &"hole" and o.get("open_known", true):
			o["open_known"] = false
			r.open_unknown += 1


## The doors on the swing (physics frame): each one's opening looked at every DOOR_LOOK_TICKS while its leaf moves
## and once more as it stops, and taken as found: the light follows the leaf, with no ease of its own.
func _doors_step() -> void:
	if not is_instance_valid(_doors):
		_doors_wait -= 1
		if _doors_wait > 0:
			return
		_doors_wait = 60  # (looked for once a second till the town has them)
		_doors = Doors.find(get_tree())
		if _doors == null:
			return
	var doors := _doors
	if doors.moving().is_empty() and _swinging.is_empty():
		return
	_doors_tick += 1
	if _doors_tick % DOOR_LOOK_TICKS != 0:
		return
	var look := {}
	for d: DoorLeaf in doors.moving():
		look[d] = true
	for d: DoorLeaf in _swinging:
		if not look.has(d):
			look[d] = false  # (stopped since the last look: where it came to rest)
	_swinging.clear()
	# Each opening once, however many leaves it has (a pair of batwings): [room, opening, a leaf still moves].
	var found := {}
	for d: DoorLeaf in look:
		if look[d]:
			_swinging[d] = true
		var r: Room = _rooms.get(d.building)
		if r == null or r.unseen or not is_instance_valid(d.building) or not d.building.is_inside_tree():
			continue
		var at := d.hinge + d.shut_dir * d.width * 0.5
		at.y = d.y0 + d.height * 0.5
		for i in r.openings.size():
			var o: Dictionary = r.openings[i]
			if o.kind != &"door":
				continue
			var w: Dictionary = o.frame
			var mid: Vector3 = (w.origin as Vector3) + (w.along as Vector3) * (o.rect as Rect2).get_center().x + Vector3.UP * (o.rect as Rect2).get_center().y
			if mid.distance_to(at) > DOOR_NEAR:
				continue
			var key := r.get_instance_id() * 256 + i
			if found.has(key):
				(found[key] as Array)[2] = (found[key] as Array)[2] or look[d]
			else:
				found[key] = [r, o, look[d]]
	for key: int in found:
		var r: Room = (found[key] as Array)[0]
		var o: Dictionary = (found[key] as Array)[1]
		var moving: bool = (found[key] as Array)[2]
		var space := World.space(r.building)
		if space == null:
			continue
		var share := open_share(r, o, space)
		if not o.get("open_known", true):
			o["open_known"] = true
			r.open_unknown = maxi(r.open_unknown - 1, 0)
		if absf(share - float(o.get("open_now", 1.0))) > 0.01 or not moving:
			o["open"] = share
			o["open_now"] = share
			if moving:
				_open_moved(r)
			else:
				_open_changed(r, o)


## An opening's light has moved on: its spot (and its bounces with it) and the room's fill written again.
func _open_moved(r: Room) -> void:
	r.sky_was = Vector2(-1.0, -1.0)
	r.fill_due = true


## An opening stands otherwise than it did, and has come to rest there: besides its light, its sun patch cast
## again and the room's day bounces merged again.
func _open_changed(r: Room, o: Dictionary) -> void:
	_open_moved(r)
	o["patch_due"] = true
	r.patch_due = true
	r.day_due = true


## Each opening's light eased to how open it was last found (a shutter closed, a board nailed up).
func _ease_opens(r: Room, dt: float) -> void:
	var step := dt / maxf(tune().open_ease, 0.001)
	r.easing = false
	for o: Dictionary in r.openings:
		var want := float(o.get("open", 1.0))
		var now := float(o.get("open_now", 1.0))
		if now == want:
			continue
		now = move_toward(now, want, step)
		o["open_now"] = now
		r.easing = r.easing or now != want
	_open_moved(r)
	if not r.easing:
		r.day_due = true


# --- the windows' bounce by day (#2176) ----------------------------------------------------------

## A spot's cone on a point `off` degrees from its axis (the engine's: 1 - rim^attenuation, the rim the share of
## the way to the cone's edge by cosine).
static func spot_cone(off: float, spread: float, attenuation: float) -> float:
	var cut := cos(deg_to_rad(spread))
	var c := maxf(cos(deg_to_rad(off)), cut)
	return 1.0 - pow(maxf((1.0 - c) / maxf(1.0 - cut, 0.0001), 0.0001), attenuation)


## The wall a window looks at across its room: the longest of a few level rays through it (its middle, a third of
## its width either side, and the same again higher up), so a thing standing in the window isn't taken for the
## room's far wall (the undertaker's coffins on show, 0.6 m in: its big window reached `day_window_reach_min` and
## its bounce sat on a coffin's back, facing the glass; critic round 1's black coffin sides). {hit (empty: nothing
## within 14 m), depth (m), from (that ray's start)}.
func _far_wall(space: PhysicsDirectSpaceState3D, o: Dictionary, from: Vector3, level: Vector3) -> Dictionary:
	var rect: Rect2 = o.rect
	var side := level.cross(Vector3.UP).normalized()
	var best := {"hit": {}, "depth": -1.0, "from": from}
	for up: float in [0.0, 0.3]:
		for across: float in [0.0, -0.33, 0.33]:
			var at := from + side * (rect.size.x * across) + Vector3.UP * (rect.size.y * up)
			var hit := _ray(space, at, level, 14.0, [])
			# (A ray that meets nothing went out by a door or a window across the room: no wall to take.)
			if not hit.is_empty() and at.distance_to(hit.position) > float(best.depth) + 0.05:
				best = {"hit": hit, "depth": at.distance_to(hit.position), "from": at}
	return best


## Where a window's light lands by day, for its bounce (physics frame, with its reach): the far wall, level
## across the room (`far`, the reach's own ray), and the floor or what stands on it along its aim (the opening's
## `tilt`, steeper than its cone's axis: `day_axis`). Each
## {pos, normal, gain (per unit of its spot's energy), colour, reach}: its spot's own falloff there x the
## surface's lightness as drawn, its hue by day_bounce_tint.
func _day_bounce(r: Room, o: Dictionary, space: PhysicsDirectSpaceState3D, level: Vector3, far: Dictionary, clear := Vector3.INF) -> Array:
	var tn := tune()
	var out: Array = []
	if tn.day_bounce_gain <= 0.0 or not o.has("reach"):
		return out
	var s := o.spot as SpotLight3D
	var from := s.global_position
	var reach: float = o.reach
	# Its aim, at the floor partway across; its cone's own axis leans less (`day_axis`).
	var axis := -s.global_basis.z
	var tilt := deg_to_rad(float(o.get("tilt", tn.day_window_tilt)))
	var aim := (level * cos(tilt) + Vector3.DOWN * sin(tilt)).normalized()
	var spread := day_spread(rad_to_deg(asin(clampf(-axis.y, -1.0, 1.0))))
	var depth := from.distance_to(far.position) if not far.is_empty() else reach
	var lit := clampf(depth * tn.day_bounce_reach, tn.day_bounce_reach_min, tn.day_bounce_reach_max)
	var hits: Array = [far]
	if aim.angle_to(level) > 0.05:
		# (From the clear part of the window, where its far wall was found: not into what stands in its middle.)
		hits.append(_ray(space, clear if clear != Vector3.INF else from, aim, reach, []))
	for hit: Dictionary in hits:
		if hit.is_empty() or not _holds(r.building, hit.position):
			continue
		var to: Vector3 = (hit.position as Vector3) - from
		var d := maxf(to.length(), 0.3)
		var fall := omni_falloff(d, reach, tn.day_window_attenuation) \
				* spot_cone(rad_to_deg(axis.angle_to(to)), spread, tn.day_window_angle_attenuation)
		var albedo := hit_albedo(hit)
		var lightness := albedo.linear_to_srgb().get_luminance()
		var hue := albedo / maxf(maxf(albedo.r, albedo.g), maxf(albedo.b, 0.001))
		var gain := minf(tn.day_bounce_gain * fall, tn.day_bounce_most) * lightness
		if gain > 0.0:
			out.append({"pos": hit.position, "normal": hit.normal, "gain": gain, "reach": lit,
					"colour": Color.WHITE.lerp(Color(hue.r, hue.g, hue.b), tn.day_bounce_tint)})
	return out


## A room's windows' bounces merged into its day spots (as the lamps' are): near ones facing the same way one
## light, the strongest day_bounces_max kept, each fed by its windows.
func _day_merge(r: Room) -> void:
	r.day_due = false
	var tn := tune()
	var clusters: Array = []  # {pos, normal, weight, colour, reach, feeds}
	for o: Dictionary in r.openings:
		var lets := sqrt(let_in(o))
		if lets <= 0.0 or o.get("night", false):
			continue
		for h: Dictionary in o.get("bounce", []):
			var w: float = float(h.gain) * lets
			var into: Dictionary = {}
			for c: Dictionary in clusters:
				if (c.pos as Vector3).distance_to(h.pos) < tn.day_bounce_merge and (c.normal as Vector3).dot(h.normal) > 0.7:
					into = c
					break
			if into.is_empty():
				clusters.append({"pos": h.pos, "normal": h.normal, "weight": w, "colour": (h.colour as Color) * w,
						"reach": h.reach, "feeds": [[o, h.gain]]})
			else:
				var total: float = into.weight + w
				into.pos = (into.pos * into.weight + h.pos * w) / total
				into.normal = ((into.normal as Vector3) * into.weight + (h.normal as Vector3) * w).normalized()
				into.weight = total
				into.colour = (into.colour as Color) + (h.colour as Color) * w
				into.reach = maxf(into.reach, h.reach)
				(into.feeds as Array).append([o, h.gain])
	clusters.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.weight > b.weight)
	clusters.resize(mini(clusters.size(), tn.day_bounces_max))
	while r.day_spots.size() > clusters.size():
		var gone: SpotLight3D = r.day_spots.pop_back()
		if is_instance_valid(gone):
			gone.queue_free()
	while r.day_spots.size() < clusters.size():
		var s := SpotLight3D.new()
		s.name = "DayBounce%d" % r.day_spots.size()
		s.shadow_enabled = false
		s.light_specular = 0.0
		s.light_volumetric_fog_energy = 0.0
		s.light_energy = 0.0
		s.visible = false
		s.add_to_group(&"room_light_day")
		r.building.add_child(s)
		r.day_spots.append(s)
	r.day_light_due = true
	r.day_feeds.clear()
	r.day_sent.resize(clusters.size())
	r.day_sent.fill(-1.0)
	for i in clusters.size():
		var c: Dictionary = clusters[i]
		var s := r.day_spots[i]
		var n: Vector3 = c.normal
		var up := Vector3.UP if absf(n.y) < 0.9 else Vector3.FORWARD
		s.global_transform = Transform3D(Basis.looking_at(n, up), (c.pos as Vector3) + n * tn.day_bounce_offset)
		var col: Color = (c.colour as Color) / maxf(c.weight, 0.0001)
		s.light_color = Color(col.r, col.g, col.b) * tn.day_window_colour
		s.spot_angle = tn.day_bounce_spread
		s.spot_range = c.reach
		s.spot_attenuation = tn.day_bounce_attenuation
		s.spot_angle_attenuation = tn.day_bounce_angle_attenuation
		r.reach = maxf(r.reach, s.spot_range)
		r.day_feeds.append(c.feeds)


## Each day spot's energy from its windows' daylight now (none by night: the lamps' bounces do the night).
func _day_light(r: Room) -> void:
	r.day_light_due = false
	for i in r.day_spots.size():
		var e := 0.0
		for f: Array in r.day_feeds[i]:
			e += float((f[0] as Dictionary).get("day_e", 0.0)) * float(f[1])
		var was := r.day_sent[i]
		if absf(was - e) <= 0.005 * maxf(e, 0.01) and (was > 0.0) == (e > 0.0):
			continue
		r.day_sent[i] = e
		var s := r.day_spots[i]
		if not is_instance_valid(s):
			continue
		s.light_energy = e
		s.visible = e > 0.001


# --- daylight with shape (#829) ------------------------------------------------------------------

## A daylight room's rays (physics frame): each window's reach to the far wall, once; the sun's
## patches when the sun has moved.
func _daylight_step(r: Room, l: Vector3) -> void:
	var b := r.building
	var space := World.space(b)
	if space == null or not b.is_inside_tree():
		return
	var tn := tune()
	var due: Array = r.openings if r.reach_due else []
	r.reach_due = false  # (each cast below; `_place_opening` asks again)
	for o: Dictionary in due:
		if o.kind == &"hole" or o.has("reach") or o.get("night", false) or not is_instance_valid(o.spot):
			continue
		var s := o.spot as SpotLight3D
		var level := -s.global_basis.z
		level.y = 0.0
		level = level.normalized()
		var look := _far_wall(space, o, s.global_position, level)
		var hit: Dictionary = look.hit
		var d: float = look.depth if not hit.is_empty() else tn.day_window_reach_max
		o["reach"] = clampf(d * tn.day_window_reach_over, tn.day_window_reach_min, tn.day_window_reach_max)
		if tn.day_window_aim > 0.0:
			# At the floor partway across: its height under the spot over that distance.
			var down := _floor_under(space, s.global_position)
			if not down.is_empty():
				var h: float = s.global_position.y - (down.position as Vector3).y
				var tilt := clampf(rad_to_deg(atan2(h, d * tn.day_window_aim)), tn.day_window_tilt_min, tn.day_window_tilt_max)
				var lean := deg_to_rad(day_axis(tilt))
				var dir := level * cos(lean) + Vector3.DOWN * sin(lean)
				s.global_basis = Basis.looking_at(dir, Vector3.UP)
				o["tilt"] = tilt  # (its aim, for its bounce; the cone leans `day_axis` of it)
		o["bounce"] = _day_bounce(r, o, space, level, hit, look.from)
		r.day_due = true
		r.sky_was = Vector2(-1.0, -1.0)  # shaped on the next frame
	var moved := _sun_moved(r, l)
	var asked := r.patch_due
	r.patch_due = false
	if l == Vector3.INF or not (moved or asked):
		return
	if moved:
		r.sun_was = l
	for o: Dictionary in r.openings:
		if o.kind != &"hole" and (moved or o.get("patch_due", false)):
			o["patch_due"] = false
			_sun_patch(r, o, l, space)


## The sun (its light's way; INF none) has moved on from where a room's patches were last cast for.
static func _sun_moved(r: Room, l: Vector3) -> bool:
	return l != Vector3.INF and (r.sun_was == Vector3.ZERO or rad_to_deg(l.angle_to(r.sun_was)) >= tune().sun_patch_degrees)


## The floor under a point, through what stands on it (a counter under a window).
static func _floor_under(space: PhysicsDirectSpaceState3D, from: Vector3) -> Dictionary:
	var skip: Array[RID] = []
	for i in 4:
		var hit := _ray(space, from, Vector3.DOWN, 6.0, skip)
		if hit.is_empty():
			return hit
		var kind: StringName = &""
		if hit.has("row"):
			kind = (hit.rows as MemberRows).kind_of(hit.row)
		elif hit.collider is StructureMember:
			kind = (hit.collider as StructureMember).kind
		if String(kind).begins_with("floor"):
			return hit
		skip.append(Structure.body_of(hit))  # (the one board's body, where it rested in a cell: #2200)
	return {}


## Where the sun through one window lands, and how much of it: {pos, normal, gain (per unit of the
## sun's energy), colour} in the opening's `patch` (empty: no sun in it).
func _sun_patch(r: Room, o: Dictionary, l: Vector3, space: PhysicsDirectSpaceState3D) -> void:
	var tn := tune()
	var b := r.building
	var xf := b.global_transform
	var w: Dictionary = o.frame
	var rect: Rect2 = o.rect
	var inward := (xf.basis * (w.inward as Vector3)).normalized()
	var cos_in := l.dot(inward)
	o["patch"] = {}
	if cos_in < 0.05 or l.y > -0.02:
		return
	var n := maxi(tn.sun_patch_rays, 1)
	var lit := 0
	var pos := Vector3.ZERO
	var normal := Vector3.ZERO
	var albedo := Color(0, 0, 0)
	for i in n:
		for j in n:
			var at := Vector2(lerpf(rect.position.x, rect.end.x, (i + 0.5) / n), lerpf(rect.position.y, rect.end.y, (j + 0.5) / n))
			var p := xf * ((w.origin as Vector3) + (w.along as Vector3) * at.x + Vector3.UP * at.y)
			# Toward the sun from outside the siding: a porch roof or a neighbour shades it.
			var out := p - l * (0.35 / cos_in)
			if not _ray(space, out, -l, 60.0, []).is_empty():
				continue
			# Through the wall from outside, the glass let through (#2176: it was cast from inside the studs, so
			# the sun's patch glowed on behind boards nailed over the window): a sash bar, a board or a shutter
			# in the way stops this ray's share.
			var hit := ray_past_glass(space, out, l, 14.0 + 0.35 / cos_in)
			if hit.is_empty() or out.distance_to(hit.position) < (0.35 + FalseFrontBuilding.STUD_D + 0.12) / cos_in:
				continue
			lit += 1
			pos += hit.position
			normal += hit.normal
			albedo += hit_colour(Structure.look(hit))  # (a resting building's board is a row, not a node: #2262)
	if lit == 0:
		return
	var share := float(lit) / float(n * n)
	albedo = albedo / float(lit)
	var lightness := albedo.linear_to_srgb().get_luminance()
	var hue := albedo / maxf(maxf(albedo.r, albedo.g), maxf(albedo.b, 0.001))
	o["patch"] = {"pos": pos / float(lit), "normal": normal.normalized(),
			"gain": tn.sun_patch_gain * rect.get_area() * cos_in * share * lightness,
			"tint": Color.WHITE.lerp(Color(hue.r, hue.g, hue.b), tn.sun_patch_tint)}
	o["patch_new"] = true


static func _sun_up(clock: DayCycle) -> bool:
	return clock != null and clock.sun != null and clock.sun.visible and clock.sun.light_energy > 0.0


## Each window's sun-patch light to the sun now.
func _sun_light(r: Room, clock: DayCycle) -> void:
	var sun := clock.sun if clock else null
	var up := _sun_up(clock)
	if not up and r.sun_dark:
		return  # (night: every patch off already)
	r.sun_dark = not up
	var tn := tune()
	for o: Dictionary in r.openings:
		var patch: Dictionary = o.get("patch", {})
		var s := o.get("sun") as SpotLight3D
		var e := 0.0
		if not patch.is_empty() and sun and sun.visible:
			e = float(patch.gain) * sun.light_energy
		if e <= 0.001:
			if s and s.visible:
				s.visible = false
			continue
		if s == null:
			s = SpotLight3D.new()
			s.name = "SunPatch%d" % r.openings.find(o)
			s.shadow_enabled = false
			s.light_specular = 0.0
			s.add_to_group(&"room_light_sun")
			r.building.add_child(s)
			o["sun"] = s
			o["patch_new"] = true
		if o.get("patch_new", false):
			o["patch_new"] = false
			var nrm: Vector3 = patch.normal
			var above := Vector3.UP if absf(nrm.y) < 0.9 else Vector3.FORWARD
			s.global_transform = Transform3D(Basis.looking_at(nrm, above), (patch.pos as Vector3) + nrm * tn.sun_patch_offset)
			s.spot_angle = tn.sun_patch_spread
			s.spot_range = tn.sun_patch_reach
			s.spot_attenuation = tn.sun_patch_attenuation
			s.spot_angle_attenuation = tn.sun_patch_angle_attenuation
			s.light_volumetric_fog_energy = 0.0
		var colour: Color = sun.light_color * (patch.tint as Color)
		if absf(s.light_energy - e) > 0.005 * e or not s.light_color.is_equal_approx(colour):
			s.light_energy = e
			s.light_color = colour
		if not s.visible:
			s.visible = true


## A member broke: if it was in one of a building's walls, that patch of wall is probed for a hole
## once the pieces are clear.
func _on_member_broken(id: StringName) -> void:
	if not active:
		return
	var sid := StringName(String(id).get_slice("/", 0))
	for b: FalseFrontBuilding in _live_rooms():
		if b.structure_id != sid:
			continue
		var m := b.get_member(id)
		if m == null:
			return
		# The lamps that saw it look again (B3), on the next physics tick: _recast_broken.
		(_rooms[b] as Room).broke[id] = true
		_any_broke = true
		if (_rooms[b] as Room).look_in < 0.0:  # (a board torn off a window: its openings looked at again, once)
			(_rooms[b] as Room).look_in = OPEN_AFTER_BREAK
		var found := wall_patch(b, m.transform * AABB(-m.size * 0.5, m.size))
		if found.is_empty():
			return
		var r: Room = _rooms[b]
		# One patch for every break that touches it (a stud, then the boards either side).
		# A wall breaking over many frames (a blast, a collapse) keeps the first break's wait (B3, #1629: each
		# break put it back to hole_delay, and a blown-out wall wasn't probed for seconds); what breaks after
		# its probe began is probed with the hole it found.
		var rect: Rect2 = found.rect
		var wait := tune().hole_delay
		for p: Dictionary in r.pending.duplicate():
			if p.wall == found.wall and (p.rect as Rect2).grow(0.2).intersects(rect):
				rect = rect.merge(p.rect)
				wait = minf(wait, float(p.wait))
				r.pending.erase(p)
		r.pending.append({"wall": found.wall, "rect": rect, "wait": wait, "again": 2})
		return


## The lamps whose rays touched a member broken since the last tick look again (B3): their light now goes on
## past it, or out of the room. Once a tick for a building's breaks (a blast breaks hundreds: each break
## walking every lamp in the valley was a 17 ms frame).
func _recast_broken() -> void:
	for r: Room in _rooms.values():
		if r.broke.is_empty():
			continue
		for l: Lamp in _lamps.values():
			if l.room != r.building or not l.shines or l.dirty:
				continue
			for c: Variant in l.touches:
				if r.broke.has(c):
					l.dirty = true
					_any_dirty = true
					_merge_due(r.building, l.pool)
					break
		r.broke.clear()


## Which wall a member's box (building space) is in, and its patch of it (along, up); empty if none.
static func wall_patch(b: FalseFrontBuilding, box: AABB) -> Dictionary:
	var c := box.get_center()
	var near := 0.25
	var thin := 0.3
	if box.size.y < 0.15 and box.size.y <= minf(box.size.x, box.size.z):
		return {}  # lying down (a floor board, a plate): not a wall's (a siding board, 0.1 tall, stands in it: #1629)
	if box.size.z < thin and absf(c.z) < near and c.x > 0.0 and c.x < b.width:
		return {"wall": &"front", "rect": Rect2(box.position.x, box.position.y, box.size.x, box.size.y)}
	if box.size.z < thin and absf(c.z - b.depth) < near and c.x > 0.0 and c.x < b.width:
		return {"wall": &"back", "rect": Rect2(box.position.x, box.position.y, box.size.x, box.size.y)}
	if box.size.x < thin and absf(c.x) < near and c.z > 0.0 and c.z < b.depth:
		return {"wall": &"left", "rect": Rect2(box.position.z, box.position.y, box.size.z, box.size.y)}
	if box.size.x < thin and absf(c.x - b.width) < near and c.z > 0.0 and c.z < b.depth:
		return {"wall": &"right", "rect": Rect2(box.position.z, box.position.y, box.size.z, box.size.y)}
	return {}


## A patch of wall to probe: it and any hole already found that it touches (that hole is probed
## again with it, and replaced).
func _begin_probe(r: Room, wall: StringName, rect: Rect2) -> void:
	rect = rect.grow(0.1)
	for o: Dictionary in r.openings.duplicate():
		if o.kind == &"hole" and o.wall == wall and (o.rect as Rect2).grow(0.1).intersects(rect):
			rect = rect.merge(o.rect)
			if is_instance_valid(o.spot):
				(o.spot as Node).queue_free()
			r.openings.erase(o)
			r.fill_due = true
	var tn := tune()
	var cell := maxf(tn.hole_cell, sqrt(rect.get_area() / float(tn.hole_max_cells)))
	var cells := PackedVector2Array()
	var y := rect.position.y + cell * 0.5
	while y < rect.end.y:
		var x := rect.position.x + cell * 0.5
		while x < rect.end.x:
			var at := Vector2(x, y)
			if not _in_own_opening(r, wall, at):
				cells.append(at)
			x += cell
		y += cell
	r.probing.append({"wall": wall, "rect": rect, "cell": cell, "cells": cells, "open": PackedVector2Array(), "next": 0})


func _in_own_opening(r: Room, wall: StringName, at: Vector2) -> bool:
	for o: Dictionary in r.openings:
		if o.kind != &"hole" and o.wall == wall and (o.rect as Rect2).has_point(at):
			return true
	return false


## Rays straight through the wall at each cell: nothing in the way is open.
func _probe_step(r: Room, p: Dictionary, rays: int) -> int:
	var b := r.building
	var space := World.space(b)
	var w := _wall_frame(b, p.wall)
	var cells: PackedVector2Array = p.cells
	var open: PackedVector2Array = p.open  # (a packed array is a value: written back below)
	while rays > 0 and p.next < cells.size():
		var c := cells[p.next]
		p.next += 1
		rays -= 1
		var on: Vector3 = (w.origin as Vector3) + (w.along as Vector3) * c.x + Vector3.UP * c.y
		var inward: Vector3 = w.inward
		var from := b.to_global(on - inward * 0.15)
		var to := b.to_global(on + inward * (FalseFrontBuilding.STUD_D + 0.08))
		var q := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)
		if space.intersect_ray(q).is_empty():
			open.append(c)
	p.open = open
	return rays


func _end_probe(r: Room, p: Dictionary) -> void:
	var open: PackedVector2Array = p.open
	var cell: float = p.cell
	var area := open.size() * cell * cell
	if area < tune().hole_min_area:
		return
	var box := Rect2(open[0], Vector2.ZERO)
	for c in open:
		box = box.expand(c)
	box = box.grow(cell * 0.5)
	# A hole found beside one already there (probed apart) is one hole.
	for h: Dictionary in r.openings.duplicate():
		if h.kind == &"hole" and h.wall == p.wall and (h.rect as Rect2).grow(cell).intersects(box):
			box = box.merge(h.rect)
			area += float(h.get("area", 0.0))
			if is_instance_valid(h.spot):
				(h.spot as Node).queue_free()
			r.openings.erase(h)
	var o := _add_opening(r, p.wall, box, &"hole")
	o["area"] = area  # what it lets in is its open area's, not its bounding box's
	_zone_fills(r)  # the room's fill opened now, not at the next refresh (B3)


# --- haze ----------------------------------------------------------------------------------------

func _add_haze(at: Vector3, amount: float) -> void:
	if not active or amount <= 0.0:
		return
	var b := _building_at(at)
	if b and _rooms.has(b):
		var r: Room = _rooms[b]
		r.haze_extra = minf(r.haze_extra + amount, tune().haze_max)
		r.now = true


func _haze(r: Room, delta: float) -> void:
	if not is_instance_valid(r.haze) or not r.haze.material is FogMaterial:
		return
	var fm := r.haze.material as FogMaterial
	if r.haze_base < 0.0 or not is_equal_approx(fm.density, r.haze_written):
		r.haze_base = fm.density  # (set by something else: the look's night haze)
	if r.haze_extra > 0.0:
		r.haze_extra *= pow(0.5, delta / maxf(tune().haze_half_life, 0.01))
		if r.haze_extra < 0.0002:
			r.haze_extra = 0.0
	var want := r.haze_base + r.haze_extra
	if not is_equal_approx(fm.density, want):
		fm.density = want
	r.haze_written = fm.density


# --- for the tests and the lab -------------------------------------------------------------------

func bounces_of(b: FalseFrontBuilding) -> Array[SpotLight3D]:
	var out: Array[SpotLight3D] = []
	if _rooms.has(b):
		for pool: Pool in (_rooms[b] as Room).pools.values():
			out.append_array(pool.spots)
	return out


## One spec room's bounces (B1), or the building's own (&"").
func bounces_in(b: FalseFrontBuilding, room: StringName) -> Array[SpotLight3D]:
	if not _rooms.has(b) or not (_rooms[b] as Room).pools.has(room):
		return [] as Array[SpotLight3D]
	return ((_rooms[b] as Room).pools[room] as Pool).spots


func openings_of(b: FalseFrontBuilding) -> Array:
	return (_rooms[b] as Room).openings if _rooms.has(b) else []


func haze_extra_of(b: FalseFrontBuilding) -> float:
	return (_rooms[b] as Room).haze_extra if _rooms.has(b) else 0.0


func busy() -> bool:
	for l: Lamp in _lamps.values():
		if l.dirty:
			return true
	for r: Room in _rooms.values():
		if not r.pending.is_empty() or not r.probing.is_empty() or r.open_unknown > 0 or r.easing:
			return true
		for pool: Pool in r.pools.values():
			if pool.merge_due:
				return true
	return false


## How many lamps still wait to cast their bounces (a few a physics tick, the whole valley's in one
## queue): a render waits for none before its picture (#1615: the full valley's cellar was taken with
## its lamps still queued behind the town's, a darker room than the same view a minute later).
func lamps_waiting() -> int:
	var n := 0
	for key: Variant in _lamps.keys():
		var l: Lamp = _lamps[key]
		if l.dirty and is_instance_valid(key) and is_instance_valid(l.room):
			n += 1
	return n


## A render's wait before its picture (#1615): until no lamp waits to cast (at most `cap` physics frames).
static func settle(tree: SceneTree, cap := 900) -> void:
	var rl := tree.get_first_node_in_group(GROUP) as RoomLight
	var n := 0
	while rl != null and is_instance_valid(rl) and rl.lamps_waiting() > 0 and n < cap:
		await tree.physics_frame
		n += 1


## Every lamp looked at again now (the lab's dials changed: LookPreset `room.<dial>`).
func redo() -> void:
	for l: Lamp in _lamps.values():
		l.pos = Vector3.INF
	for r: Room in _rooms.values():
		r.sky_was = Vector2(-1.0, -1.0)
		r.sun_was = Vector3.ZERO
		r.fill_due = true
		r.reach = maxf(r.reach, maxf(tune().day_window_reach_max, tune().sun_patch_reach))
		if is_instance_valid(r.building):
			r.open_unknown = 0
			for o: Dictionary in r.openings:
				if is_instance_valid(o.spot):
					_place_opening(r, o)
				if o.kind != &"hole":  # (how open it stands, from the structure as it is now)
					o["open_known"] = false
					r.open_unknown += 1
	_since = tune().refresh_seconds
