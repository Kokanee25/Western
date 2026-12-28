class_name SunShafts
extends Node
## Dust in the sunlight indoors (#1576, Sean 2026-12-04): where the sun really comes into a room
## (a window, a door, the gaps between the boards, a hole a ball made) a shaft of it hangs in the
## room's air, with motes drifting through it. On with RoomLight (the real look) and
## `Settings.sun_dust` (off / low / full).
##
## Why geometry and not the volumetric fog: the engine's froxel fog is 64 cells across the screen
## and smeared over frames, so a 12 mm board gap never shows in it, and a finer grid costs the whole
## frame's GPU. So each shaft is built from the building's own data:
## - **Apertures.** RoomLight's openings (a spec's `light_openings`: every outer door and window;
##   the old buildings' door and front windows; every hole a break makes, as RoomLight probes it)
##   and the siding's board gaps, found from the members (`*/siding/cNN_*`: between neighbouring
##   columns, a missing board a wide gap). A gap with a lining behind it lets nothing in (a ray
##   straight through it says so, once).
## - **Casting.** Each aperture is cut into cells; a cell is lit if a ray from it back toward the sun
##   is clear (a porch roof, a neighbour, a sash bar shades it) and the way through the wall is open,
##   and a ray on into the room says how far it runs. Lit cells are merged into rectangles, each pushed
##   along the sun into the room: an oblique box. A building's boxes are one mesh (one draw;
##   sun_shaft.gdshader sums the dust along each pixel's ray inside them). Cast again when the sun
##   has moved `recast_degrees`, or a break changed the walls; rays spread over physics ticks.
## - **Motes.** One GPUParticles3D a building, emitted only from points inside the lit boxes, drawn
##   lit by the lights alone (dust_mote.gdshader): bright in a shaft, dark once out of it. Stirred
##   (more of them up, and turbulence) by footsteps, people walking in, crashes, shots and blasts.
## - **Dust.** `dust_of`: the building's age and how clean it's kept, as the wear context of
##   docs/briefs/material-layers.md names them (#1631 M1 builds that context; then it reads it there).
## - **Bullet holes (#2176).** A ball's hole breaks nothing, so it's no opening of RoomLight's: each member holed
##   through is remembered (`Events.bullet_hit`; a save's holes found once, as a building comes near), and once its
##   carved shape is in, rays down the sun's own line through each hole say whether the sun gets through and where
##   it lands (a hole the line doesn't truly run through has it too, where the wall itself is all that stands in
##   the way: film's way, `hole_wall_reach`). Each that does is a pencil of dust (the same
##   shader, its own dials: `hole_*`) and a spot where it lands (the sun's image through a pinhole, a decal in the
##   landing's own colour), and the landings give a little light back to the room (`hole_bounce_*`: a few
##   shadowless spots, as RoomLight's day bounces). By day only, the newest `holes_max`; looked at again as the
##   sun moves.
## Gone with the sun off the wall, behind cloud (the sun's energy) or under the horizon.
## By night the moon's (#1831, Sean 2026-12-10): with the sun down and the moon up the same shafts and motes
## are cast and lit by the moon (its direction, colour and energy, times `moon_gain`; 0 none).

const TUNING := "res://config/sun_shafts.tres"
const GROUP := &"sun_shafts"
const SHAFT_SHADER := preload("res://src/render/sun_shaft.gdshader")
const MOTE_SHADER := preload("res://src/render/dust_mote.gdshader")
const HOLE_MOTE_SHADER := preload("res://src/render/hole_mote.gdshader")
## The casting looks at the walls round the opening from just outside its face and just inside the
## studs (FalseFrontBuilding.STUD_D).
const OUTSIDE := 0.06
const INSIDE := FalseFrontBuilding.STUD_D + 0.1
## The sun's half angle (radians; 0.267 degrees, its mean semidiameter: Meeus, Astronomical Algorithms): what a
## pinhole's beam widens by a metre, each side.
const SUN_HALF := 0.00465
## A hole is looked through from this far outside it, up the sun's line (m), and its spot's decal is this deep.
const HOLE_BACK := 0.8
## A hole's mouth is taken this far (m) clear of the board's face.
const HOLE_MOUTH := 0.012
const HOLE_SPOT_DEPTH := 0.3

## How often a drawn building's dials go to its shaders (s), and the buildings near are looked for again, and the
## people walking in them.
const DIALS_S := 0.25
const LOOK_S := 0.5

static var tuning: SunShaftTuning
static var active := false
## For a trial: `-- --sun-dust-parts=shafts|motes` draws only those; `debug` the shafts' boxes in flat colour.
static var parts := &"both"

## building -> House
var _houses := {}
## The near ones, and the look that found them: from where, how far the camera may move before one could come or
## go, how long ago, in whose viewport.
var _near: Array[House] = []
var _looked_from := Vector3.INF
var _look_slack := 0.0
var _since_look := INF
var _walk_check := 0.0
var _view: Viewport
var _looks := 0
## This frame's light: any, the moon's, its colour (linear, by its energy and gain), its way.
var _shown := false
var _moon := false
var _light := Vector3.ZERO
## The dust's share of its gain this frame (`low_sun`): less with the sun low, 1 under the moon.
var _low := 1.0
var _way := Vector3.DOWN


class Aperture:
	## In the building's space: where along starts, which way along, which way in.
	var origin := Vector3.ZERO
	var along := Vector3.RIGHT
	var inward := Vector3.BACK
	var rect := Rect2()
	var kind := &"window"


class House:
	var building: FalseFrontBuilding
	var dust := 0.0
	var gaps: Array[Aperture] = []
	var gaps_due := true
	## The openings RoomLight had when last cast (a new hole casts again).
	var openings_seen := -1
	var sun_was := Vector3.ZERO
	## The casting under way: [{ap, nx, ny, next, lit: PackedFloat32Array (run length, -1 shaded)}], its sun.
	var jobs: Array = []
	var job_sun := Vector3.ZERO
	## Cast from the moon (#1838: its board gaps left out, `moon_gaps`).
	var job_moon := false
	var done: Array = []
	## The boxes now: [{a, u, v, e (world), lit}]
	var boxes: Array = []
	var mesh: MeshInstance3D
	var material: ShaderMaterial
	var motes: GPUParticles3D
	var process: ParticleProcessMaterial
	var mote_material: ShaderMaterial
	var volume := 0.0
	## The sunlit floor's tint (RoomLight's sun patches, their light's share; white with none).
	var tint := Color.WHITE
	var stir := 0.0
	var near := false
	## From the camera (metres; 0 with none) at the last look.
	var dist := 0.0
	## What its shaders were last sent: the light, its way, the turbulence, the motes' share; the dials (every
	## DIALS_S, for a look being tuned).
	var sent_light := Vector3.INF
	var sent_dir := Vector3.INF
	var sent_ratio := -1.0
	var dials_in := 0.0
	## Bullet holes (#2176): the members holed through (in the order last hit), whether they're to be looked at
	## and in how many seconds, how far a first look for holes made before has got (-1: done), the look under way
	## (world points, and what's been found), and what the sun gets through now:
	## [{from, run, to, normal, colour, lands}] (world), its mesh, material and spots, and what they were last sent.
	var holed := {}
	var holes_due := false
	var holes_in := 0.0
	var hole_scan := 0
	var hole_jobs: Array = []
	var hole_found: Array = []
	var hole_sun := Vector3.ZERO
	var hole_lines: Array = []
	var hole_mesh: MeshInstance3D
	var hole_material: ShaderMaterial
	var hole_spots: Array[Decal] = []
	## The holes' sun given back to the room (`hole_bounce_*`): its spots.
	var hole_lights: Array[SpotLight3D] = []
	var hole_sent := -1.0
	var hole_sent_light := Vector3.INF
	## The pencils' motes (`hole_motes_per_m`: a MultiMesh, placed by its shader), and the air's clock they and
	## the pencils' clumps go by (s; quicker while the room is stirred).
	var hole_motes: MultiMeshInstance3D
	var hole_mote_material: ShaderMaterial
	var hole_clock := 0.0


static func tune() -> SunShaftTuning:
	if tuning == null:
		tuning = load(TUNING)
	return tuning


static func find(tree: SceneTree) -> SunShafts:
	return tree.get_first_node_in_group(GROUP) as SunShafts if tree else null


## How dusty a building's rooms are (0-1): its wear context's `dust` (WearContext, #1631: its age, else the
## spec's `use.years`, and how clean it's kept, `use.clean`; the hotel's public rooms high).
static func dust_of(b: Node) -> float:
	return WearContext.of(b).dust


func _ready() -> void:
	add_to_group(GROUP)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--sun-dust-parts="):
			parts = StringName(arg.substr(17))
	tune()
	Events.member_broken.connect(_on_member_broken)
	Events.bullet_hit.connect(_on_bullet_hit)
	Events.shot_fired.connect(func(origin: Vector3, _d: Vector3, _s: Node) -> void: stir_at(origin, tune().stir_shot))
	Events.exploded.connect(func(at: Vector3, kg: float) -> void: stir_at(at, tune().stir_blast_kg * kg))
	Events.noise.connect(_on_noise)


func _exit_tree() -> void:
	if active:
		_stop()


func _wanted() -> bool:
	return Settings.sun_dust != &"off" and RoomLight.active


func _process(delta: float) -> void:
	var on := _wanted()
	if on != active:
		if on:
			_start()
		else:
			_stop()
	if not active:
		return
	var t := Prof.start()
	var clock := get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	var sun := shaft_light(clock)
	var tn := tune()
	_since_look += delta
	_walk_check -= delta
	var walkers := _walk_check <= 0.0
	if walkers:
		_walk_check = LOOK_S
	# (The game's camera is in its SubViewport, the buildings' own viewport, not this node's.)
	var cam := _view.get_camera_3d() if is_instance_valid(_view) else null
	if walkers or cam == null or cam.global_position.distance_to(_looked_from) >= _look_slack:
		_look(tn)
	# This frame's light, the same for every building (its floor's tint its own).
	_shown = sun != null and sun.visible and sun.light_energy > 0.001
	_moon = clock != null and sun != null and sun == clock.moon
	if _shown:
		# (the moon's light isn't the sunlit floor's colour: no warm tint, and its own gain)
		var c := sun.light_color.srgb_to_linear() * sun.light_energy * (tn.moon_gain if _moon else 1.0)
		_light = Vector3(c.r, c.g, c.b)
		_way = -sun.global_basis.z
		_low = 1.0 if _moon else low_sun(tn, -_way.y)
	for h: House in _near:
		if not is_instance_valid(h.building):
			continue
		if walkers:
			_walkers(h)
			# (RoomLight finds its sun patches after the shafts are cast, and again as the sun moves.)
			h.tint = floor_tint(RoomLight.find(get_tree()), h.building)
		_settle(h, delta)
		_draw(h, delta)
		_draw_holes(h, delta)
	Prof.stop(&"sun_shafts", t)


## The dust's share of its gain by the sun's height (`height`: the y of the way to the sun; SunShaftTuning.low_sun_gain,
## #2163): 1 with the sun high, the dial with it on the horizon (DayCycle's own low-sun curve, as RoomLight.sky_level).
static func low_sun(tn: SunShaftTuning, height: float) -> float:
	return lerpf(1.0, tn.low_sun_gain, 1.0 - smoothstep(0.1, 0.6, height))


## Which buildings are near enough for shafts (#2169: once the camera has moved far enough for one to come or go,
## and every LOOK_S; it was every building in the valley, every frame), and a far one's hidden and settling.
func _look(tn: SunShaftTuning) -> void:
	var gone := _since_look
	_since_look = 0.0
	_look_slack = INF
	_near.clear()
	var cam: Camera3D = null
	_view = null
	for b: FalseFrontBuilding in _live():
		var h: House = _houses[b]
		var vp := b.get_viewport() if b.is_inside_tree() else null
		if vp and vp != _view:
			if _view:
				_look_slack = 0.0  # (two views of buildings, a lab's: looked at every frame)
			_view = vp
			cam = vp.get_camera_3d()
			if cam:
				_looked_from = cam.global_position
		h.dist = _distance(b, cam.global_position) if vp and cam else 0.0
		h.near = vp == null or cam == null or h.dist < tn.near
		_look_slack = minf(_look_slack, absf(h.dist - tn.near))
		if h.near:
			_near.append(h)
		else:
			_settle(h, gone)
			_draw(h, gone)
			_draw_holes(h, gone)


## The air stirred in a building settling.
func _settle(h: House, delta: float) -> void:
	if h.stir > 0.0:
		h.stir *= pow(0.5, delta / maxf(tune().stir_half_life, 0.01))
		if h.stir < 0.002:
			h.stir = 0.0


func _physics_process(delta: float) -> void:
	if not active:
		return
	var t := Prof.start()
	var clock := get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	var sun := shaft_light(clock)
	if sun == null:
		Prof.stop(&"sun_shafts", t)
		return
	var l := -sun.global_basis.z
	var moon := sun == clock.moon
	var tn := tune()
	var rays := tn.rays_per_tick
	var room := RoomLight.find(get_tree())
	# The nearest first: the rays go to the room you're in before the street's.
	# (Only those with something to cast: most ticks, none.)
	var order: Array[House] = []
	for h: House in _near:
		var b := h.building
		if not is_instance_valid(b) or not b.is_inside_tree():
			continue
		if h.holes_due:
			h.holes_in -= delta
		if h.gaps_due or not h.jobs.is_empty() or _cast_due(h, l, moon, room.openings_of(b).size() if room else 0) \
				or h.hole_scan >= 0 or (h.holes_due and h.holes_in <= 0.0) or not h.hole_jobs.is_empty():
			order.append(h)
	if order.size() > 1:
		order.sort_custom(func(p: House, q: House) -> bool: return p.dist < q.dist)
	for h: House in order:
		var b := h.building
		if h.gaps_due:
			h.gaps_due = false
			h.gaps = board_gaps(b)
		var seen := room.openings_of(b).size() if room else 0
		if h.jobs.is_empty() and _cast_due(h, l, moon, seen):
			h.openings_seen = seen
			h.sun_was = l
			_begin_cast(h, l, room, moon)
			if not h.holed.is_empty() and not h.holes_due:
				h.holes_due = true  # (the sun has moved: its holes' turn too)
				h.holes_in = 0.0
		if rays > 0 and not h.jobs.is_empty():
			rays = _cast_step(h, rays)
		if h.hole_scan >= 0:
			_hole_scan(h)
		if h.holes_due and h.holes_in <= 0.0 and h.hole_jobs.is_empty():
			_begin_holes(h, l, moon)
		if rays > 0 and not h.hole_jobs.is_empty():
			rays = _hole_step(h, rays)
	Prof.stop(&"sun_shafts", t)


## Its shafts aren't those of this light (its way `l`, the moon's or the sun's) and its `seen` openings.
static func _cast_due(h: House, l: Vector3, moon: bool, seen: int) -> bool:
	return h.openings_seen != seen or h.sun_was == Vector3.ZERO or h.job_moon != moon \
			or rad_to_deg(l.angle_to(h.sun_was)) >= tune().recast_degrees


func _start() -> void:
	active = true
	for s in get_tree().get_nodes_in_group(&"structures"):
		if s is FalseFrontBuilding:
			_house(s as FalseFrontBuilding)


func _stop() -> void:
	active = false
	for h: House in _houses.values():
		for n: Node in [h.mesh, h.motes, h.hole_mesh, h.hole_motes] + (h.hole_spots as Array) + (h.hole_lights as Array):
			if is_instance_valid(n):
				n.queue_free()
	_houses.clear()
	_near.clear()
	_since_look = INF


func _house(b: FalseFrontBuilding) -> House:
	if _houses.has(b):
		return _houses[b]
	var h := House.new()
	h.building = b
	h.dust = dust_of(b)
	_houses[b] = h
	return h


func _live() -> Array[FalseFrontBuilding]:
	var out: Array[FalseFrontBuilding] = []
	for key: Variant in _houses.keys():
		if is_instance_valid(key):
			out.append(key as FalseFrontBuilding)
		else:
			_houses.erase(key)
	# A building added since (the valley streams them in).
	_looks += 1
	if out.size() < 64 and _looks % 4 == 0:
		for s in get_tree().get_nodes_in_group(&"structures"):
			if s is FalseFrontBuilding and not _houses.has(s):
				_house(s as FalseFrontBuilding)
				out.append(s as FalseFrontBuilding)
	return out


static func _distance(b: FalseFrontBuilding, at: Vector3) -> float:
	var local := b.to_local(at)
	var box := AABB(Vector3.ZERO, Vector3(b.width, b.wall_height + 2.0, b.depth))
	var c := Vector3(clampf(local.x, box.position.x, box.end.x), clampf(local.y, box.position.y, box.end.y),
			clampf(local.z, box.position.z, box.end.z))
	return c.distance_to(local)


## Inside the building's box (its own space).
static func _inside(b: FalseFrontBuilding, at: Vector3) -> bool:
	var local := b.to_local(at)
	return local.x > 0.0 and local.x < b.width and local.z > 0.0 and local.z < b.depth \
			and local.y > -3.0 and local.y < b.wall_height + 2.0


# --- apertures ------------------------------------------------------------------------------------

## The siding's board gaps (building space): between each column and the next one standing, where
## their pieces overlap in height. A missing board is a wide gap.
static func board_gaps(b: FalseFrontBuilding) -> Array[Aperture]:
	var tn := tune()
	var walls := {}  # wall's path -> {column -> [AABB]}
	for e: Array in b.boxes_with("/siding/c"):  # (read from the rows of those resting, #2200: none made)
		var id := String(e[0])
		var at := id.find("/siding/c")
		var tail := id.substr(at + 9)
		var col := int(tail.get_slice("_", 0))
		var key := id.substr(0, at)
		if not walls.has(key):
			walls[key] = {}
		var cols: Dictionary = walls[key]
		if not cols.has(col):
			cols[col] = []
		(cols[col] as Array).append(e[1])
	var out: Array[Aperture] = []
	var mid := Vector3(b.width * 0.5, 0.0, b.depth * 0.5)
	for key: String in walls:
		var cols: Dictionary = walls[key]
		var order: Array = cols.keys()
		order.sort()
		if order.is_empty():
			continue
		var first: AABB = cols[order[0]][0]
		# The wall runs along x if its boards are thin in z.
		var along_x := first.size.z < first.size.x or first.size.z < 0.06
		var ax := 0 if along_x else 2
		var nx := 2 if along_x else 0
		for i in order.size() - 1:
			for p: AABB in cols[order[i]]:
				for q: AABB in cols[order[i + 1]]:
					var x0 := p.end[ax]
					var x1 := q.position[ax]
					var gap := x1 - x0
					if gap < tn.gap_min or gap > tn.gap_max:
						continue
					var y0 := maxf(p.position.y, q.position.y)
					var y1 := minf(p.end.y, q.end.y)
					if y1 - y0 < 0.08:
						continue
					var a := Aperture.new()
					var plane := (p.get_center()[nx] + q.get_center()[nx]) * 0.5
					a.along = Vector3.RIGHT if along_x else Vector3.BACK
					a.origin = Vector3(0.0, 0.0, plane) if along_x else Vector3(plane, 0.0, 0.0)
					var inward := Vector3.ZERO
					inward[nx] = signf(mid[nx] - plane)
					a.inward = inward
					a.rect = Rect2(x0, y0, gap, y1 - y0)
					a.kind = &"gap"
					out.append(a)
	return out


## Every aperture of a building now: RoomLight's openings and its board gaps.
func apertures(h: House, room: RoomLight) -> Array[Aperture]:
	var out: Array[Aperture] = []
	if room:
		for o: Dictionary in room.openings_of(h.building):
			var w: Dictionary = o.get("frame", {})
			if w.is_empty():
				w = RoomLight._wall_frame(h.building, o.wall)
			var a := Aperture.new()
			a.origin = w.origin
			a.along = w.along
			a.inward = w.inward
			a.rect = o.rect
			a.kind = o.kind
			out.append(a)
	out.append_array(h.gaps)
	return out


# --- casting --------------------------------------------------------------------------------------

func _begin_cast(h: House, l: Vector3, room: RoomLight, moon := false) -> void:
	var tn := tune()
	h.jobs.clear()
	h.done.clear()
	h.job_sun = l
	h.job_moon = moon
	var basis := h.building.global_basis
	if l.y > -0.02:
		_finish_cast(h)  # the sun is down: no shafts
		return
	for a: Aperture in apertures(h, room):
		if moon and a.kind == &"gap" and not tn.moon_gaps:
			continue  # (#1838) no board gaps' shafts by the moon
		var inward := (basis * a.inward).normalized()
		if l.dot(inward) < 0.05:
			continue  # the sun is off this wall
		var cw := tn.cell
		var ch := tn.slit_cell if a.kind == &"gap" else tn.cell
		var nx := maxi(1, ceili(a.rect.size.x / cw)) if a.kind != &"gap" else 1
		var ny := maxi(1, ceili(a.rect.size.y / ch))
		while nx * ny > tn.max_cells:
			if nx >= ny and nx > 1:
				nx = ceili(nx * 0.75)
			else:
				ny = ceili(ny * 0.75)
		var lit := PackedFloat32Array()
		lit.resize(nx * ny)
		h.jobs.append({"ap": a, "nx": nx, "ny": ny, "next": 0, "lit": lit, "inward": inward})
	if h.jobs.is_empty():
		_finish_cast(h)


## Casts cells until the rays run out; returns what's left.
func _cast_step(h: House, rays: int) -> int:
	var space := World.space(h.building)
	if space == null:
		return rays
	var xf := h.building.global_transform
	var l := h.job_sun
	var tn := tune()
	while rays > 0 and not h.jobs.is_empty():
		var job: Dictionary = h.jobs[0]
		var a: Aperture = job.ap
		var nx: int = job.nx
		var ny: int = job.ny
		var lit: PackedFloat32Array = job.lit
		var cos_in: float = l.dot(job.inward)
		while rays > 0 and int(job.next) < nx * ny:
			var k: int = job.next
			job.next = k + 1
			var c := Vector2(lerpf(a.rect.position.x, a.rect.end.x, (k % nx + 0.5) / nx),
					lerpf(a.rect.position.y, a.rect.end.y, (floorf(float(k) / nx) + 0.5) / ny))
			var p := xf * (a.origin + a.along * c.x + Vector3.UP * c.y)
			lit[k] = _cell(space, p, l, cos_in, a.kind)
			rays -= 3
		job.lit = lit
		if int(job.next) >= nx * ny:
			h.done.append(h.jobs.pop_front())
	if h.jobs.is_empty():
		_finish_cast(h)
	return rays


## One cell: how far the sun through it runs into the room (-1: none).
static func _cell(space: PhysicsDirectSpaceState3D, p: Vector3, l: Vector3, cos_in: float, kind: StringName) -> float:
	var tn := tune()
	var out := p - l * (OUTSIDE / cos_in)
	# Toward the sun from outside the siding: a porch roof or a neighbour shades it.
	if not _ray(space, out, -l, 60.0).is_empty():
		return -1.0
	# Through the wall: a sash bar, a lining or a stud behind a gap. (A gap is cast along its middle,
	# where the boards either side aren't.)
	var inner := p + l * (INSIDE / cos_in)
	if not _ray(space, out, l, out.distance_to(inner)).is_empty():
		return -1.0
	var hit := _ray(space, inner, l, tn.max_length)
	var run := (inner.distance_to(hit.position) if not hit.is_empty() else tn.max_length) + INSIDE / cos_in
	return run if kind == &"gap" or run > 0.2 else -1.0


## A ray that passes through glass (a pane lets the sun in; its sash bars don't).
static func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, dir: Vector3, reach: float) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * reach, Layers.WORLD)
	var skip: Array[RID] = []
	for i in 4:
		q.exclude = skip
		var hit := space.intersect_ray(q)
		if hit.is_empty() or not (hit.collider is StructureMember and (hit.collider as StructureMember).kind == &"glass"):
			return hit
		skip.append(hit.rid)
	return {}


## The lit cells to boxes: runs along each row, rows with the same run merged; each box as long as
## its longest cell's run. Cells merge only while their runs agree (`runs_agree`): a window whose
## lower cells stop on a gallery floor and upper ones fly on past its edge is two boxes, not one long
## one through the floor (#1669: the haze over saloon B's gallery).
func _finish_cast(h: House) -> void:
	var tn := tune()
	var xf := h.building.global_transform
	var l := h.job_sun
	h.boxes.clear()
	for job: Dictionary in h.done:
		var a: Aperture = job.ap
		var nx: int = job.nx
		var ny: int = job.ny
		var cw := a.rect.size.x / nx
		var ch := a.rect.size.y / ny
		for r: Array in cell_rects(job.lit, nx, ny):
			var x0 := a.rect.position.x + cw * float(r[3])
			var x1 := a.rect.position.x + cw * float(r[4])
			var y0 := a.rect.position.y + ch * float(r[0])
			var y1 := a.rect.position.y + ch * float(r[1])
			var corner := xf * (a.origin + a.along * x0 + Vector3.UP * y0)
			var u := xf.basis * (a.along * (x1 - x0))
			var v := xf.basis * (Vector3.UP * (y1 - y0))
			var e := l * minf(float(r[2]) + tn.overrun, tn.max_length)
			h.boxes.append({"a": corner, "u": u, "v": v, "e": e, "kind": a.kind})
	h.done.clear()
	_build(h)


## The hue of a building's sunlit floors (brightest channel 1): its RoomLight sun patches' tints
## (each the lit floor's own hue at RoomLight's `sun_patch_tint`, taken back to the whole hue), by
## their light. White with none.
static func floor_tint(room: RoomLight, b: FalseFrontBuilding) -> Color:
	if room == null:
		return Color.WHITE
	var sum := Color(0, 0, 0)
	var w := 0.0
	for o: Dictionary in room.openings_of(b):
		var patch: Dictionary = o.get("patch", {})
		if patch.is_empty() or float(patch.get("gain", 0.0)) <= 0.0:
			continue
		var g := float(patch.gain)
		sum += (patch.tint as Color) * g
		w += g
	if w <= 0.0:
		return Color.WHITE
	var c := sum / w
	var share := maxf(RoomLight.tune().sun_patch_tint, 0.05)
	var hue := Color(1, 1, 1).lerp(Color(c.r, c.g, c.b), 1.0 / share)
	return Color(clampf(hue.r, 0.0, 1.0), clampf(hue.g, 0.0, 1.0), clampf(hue.b, 0.0, 1.0))


## Two runs (metres) close enough to share a box: within `run_tolerance` plus `run_tolerance_share`
## of the longer.
static func runs_agree(lo: float, hi: float) -> bool:
	var tn := tune()
	return hi - lo <= tn.run_tolerance + tn.run_tolerance_share * hi


## An opening's lit cells (row-major, nx x ny, a run each, -1 shaded) as rectangles of cells:
## [[j0, j1, longest run, i0, i1, shortest run]]. Runs along a row, then rows with the same span
## stacked, each only while its cells' runs agree.
static func cell_rects(lit: PackedFloat32Array, nx: int, ny: int) -> Array:
	var open := {}  # "i0:i1" -> [j0, j1, far, i0, i1, near]
	var rects: Array = []
	for j in ny:
		var runs: Array = []
		var i := 0
		while i < nx:
			var r0 := lit[j * nx + i]
			if r0 < 0.0:
				i += 1
				continue
			var i0 := i
			var far := r0
			var near := r0
			i += 1
			while i < nx:
				var r := lit[j * nx + i]
				if r < 0.0 or not runs_agree(minf(near, r), maxf(far, r)):
					break
				far = maxf(far, r)
				near = minf(near, r)
				i += 1
			runs.append([i0, i, far, near])
		var still := {}
		for r: Array in runs:
			var key := "%d:%d" % [r[0], r[1]]
			if open.has(key) and runs_agree(minf(open[key][5], r[3]), maxf(open[key][2], r[2])):
				var o: Array = open[key]
				o[1] = j + 1
				o[2] = maxf(o[2], r[2])
				o[5] = minf(o[5], r[3])
				still[key] = o
				open.erase(key)
			else:
				still[key] = [j, j + 1, r[2], r[0], r[1], r[3]]
		for key: String in open:
			rects.append(open[key])
		open = still
	for key: String in open:
		rects.append(open[key])
	return rects


# --- bullet holes (#2176) ---------------------------------------------------------------------------

## A ball went through a member of a building: its wall's holes are looked at once the carved shape is in.
func _on_bullet_hit(info: Dictionary) -> void:
	if not active or not info.get("penetrated", false):
		return
	var m := info.get("collider") as StructureMember
	var h: House = _houses.get(m.get_parent()) if m else null
	if h == null:
		return
	h.holed.erase(m)  # (the newest last)
	h.holed[m] = true
	h.holes_due = true
	h.holes_in = tune().hole_wait
	h.stir = minf(h.stir + tune().stir_hit, 1.5)  # (its dust and splinters, thrown into the room)


## A building's holes made before it was watched (a save's, or shot from far off): its members looked through
## once, a share a tick.
func _hole_scan(h: House) -> void:
	var members := h.building.get_members()
	var end := mini(h.hole_scan + 1500, members.size())
	var found := false
	for i in range(h.hole_scan, end):
		var m := members[i]
		if not m.holes.is_empty() and not h.holed.has(m):
			h.holed[m] = true
			found = true
	h.hole_scan = end if end < members.size() else -1
	if found and not h.holes_due:
		h.holes_due = true
		h.holes_in = 0.0


## The look begun: every hole through a standing member, the newest hole_tests_max. Put off while a carved shape
## is still on its worker.
func _begin_holes(h: House, l: Vector3, moon: bool) -> void:
	var tn := tune()
	h.hole_jobs.clear()
	h.hole_found.clear()
	h.hole_sun = l
	h.holes_due = false
	if moon or l.y > -0.02 or tn.holes_max <= 0:
		_finish_holes(h)  # by day only
		return
	var at: Array = []
	for m: StructureMember in h.holed.keys():
		if not is_instance_valid(m) or m.broken or m.consumed or m.get_parent() != h.building:
			h.holed.erase(m)
			continue
		if m.voxels != null and m.voxels.busy():
			h.holes_due = true  # (its carved shape still on its worker: soon)
			h.holes_in = 0.05
			return
		var xf := m.global_transform
		for hole: Dictionary in m.holes:
			if hole.get("through", false):
				var mid := xf * (((hole.entry as Vector3) + (hole.exit as Vector3)) * 0.5)
				at.append([Vector4(mid.x, mid.y, mid.z, float(hole.get("radius", 0.0))), hole_mouth(xf * (hole.entry as Vector3), xf * (hole.exit as Vector3), l)])
	if at.size() > tn.hole_tests_max:
		at = at.slice(at.size() - tn.hole_tests_max)
	at.reverse()  # (the newest first: they're the ones kept)
	h.hole_jobs = at
	if at.is_empty():
		_finish_holes(h)


## Looks through holes until the rays run out; returns what's left.
func _hole_step(h: House, rays: int) -> int:
	var space := World.space(h.building)
	if space == null:
		return rays
	var tn := tune()
	var l := h.hole_sun
	var u := l.cross(Vector3.UP).normalized()
	var v := l.cross(u).normalized()
	while rays > 0 and not h.hole_jobs.is_empty():
		var job: Array = h.hole_jobs.pop_front()
		var at: Vector4 = job[0]
		if h.hole_found.size() >= tn.holes_max:
			h.hole_jobs.clear()
			break
		# Down a line the sun already has (a lined wall's two skins, or a second ball through the first's hole): one.
		var twin := false
		for f: Dictionary in h.hole_found:
			var d: Vector3 = Vector3(at.x, at.y, at.z) - (f.from as Vector3)
			if (d - l * d.dot(l)).length() < tn.hole_width * 0.5:
				twin = true
				break
		if twin:
			continue
		var line := hole_line(space, Vector3(at.x, at.y, at.z), l, u, v, job[1])
		line["radius"] = at.w
		rays -= int(line.rays)
		if line.has("from"):
			h.hole_found.append(line)
	if h.hole_jobs.is_empty():
		_finish_holes(h)
	return rays


## A hole's mouth on the side the sun (its way `l`) leaves it by, a little clear of the board: the ball's way out
## if it went with the sun, its way in if it went against it (a shot out of the room).
static func hole_mouth(entry: Vector3, exit: Vector3, l: Vector3) -> Vector3:
	var way := (exit - entry).normalized()
	return exit + way * HOLE_MOUTH if way.dot(l) >= 0.0 else entry - way * HOLE_MOUTH


## Does the sun (its way `l`) get through the hole at `at` (world; `u`, `v` across it)? {rays} if not; else
## {rays, from, run, to, normal, colour}: where it starts, how far it runs and what it lands on (white: nothing in
## reach). A grid of rays across the hole from outside the wall: one that runs on into the room, with open sky
## behind it. Failing that, film's way (`hole_wall_reach`): from the hole's `mouth` on the room's side the line
## runs on into the room, and up it only the wall itself stands in the way.
static func hole_line(space: PhysicsDirectSpaceState3D, at: Vector3, l: Vector3, u: Vector3, v: Vector3, mouth := Vector3.INF) -> Dictionary:
	var tn := tune()
	var used := 0
	for k in 9:
		var o := at + (u * float(k % 3 - 1) + v * float(k / 3 - 1)) * tn.hole_probe
		var out := o - l * HOLE_BACK
		used += 1
		var hit := _ray(space, out, l, HOLE_BACK + tn.max_length)
		var run := tn.max_length if hit.is_empty() else out.distance_to(hit.position) - HOLE_BACK
		if run < tn.hole_run_min:
			continue
		# Toward the sun from outside the wall: a porch roof or a neighbour shades it.
		used += 1
		if not _ray(space, out, -l, 60.0).is_empty():
			return {"rays": used}
		var colour := Color.WHITE
		if not hit.is_empty() and hit.collider is Node:
			colour = RoomLight.hit_albedo(Structure.look(hit))  # (a resting board is a row: #2262)
		return {"rays": used, "from": o, "run": run, "to": o + l * run, "normal": hit.get("normal", -l),
				"colour": colour, "lands": not hit.is_empty()}
	if tn.hole_wall_reach <= 0.0 or not mouth.is_finite():
		return {"rays": used}
	used += 1
	var on := _ray(space, mouth, l, tn.max_length)
	var far := tn.max_length if on.is_empty() else mouth.distance_to(on.position)
	if far < maxf(tn.hole_run_min, tn.hole_wall_reach):
		return {"rays": used}  # (the outer skin's hole: its mouth is in the wall)
	var outside := mouth - l * HOLE_BACK
	used += 1
	var wall := _ray(space, outside, l, HOLE_BACK)
	if not wall.is_empty() and outside.distance_to(wall.position) < HOLE_BACK - tn.hole_wall_reach:
		return {"rays": used}  # (something out past the wall stands in the sun's line)
	used += 1
	if not _ray(space, outside, -l, 60.0).is_empty():
		return {"rays": used}
	var tint := Color.WHITE
	if not on.is_empty() and on.collider is Node:
		tint = RoomLight.hit_albedo(Structure.look(on))
	return {"rays": used, "from": mouth, "run": far, "to": mouth + l * far, "normal": on.get("normal", -l),
			"colour": tint, "lands": not on.is_empty()}


## The holes the sun gets through to their pencils (one mesh) and their spots.
func _finish_holes(h: House) -> void:
	var tn := tune()
	h.hole_lines = h.hole_found.duplicate()
	h.hole_found.clear()
	h.hole_sent = -1.0
	h.hole_sent_light = Vector3.INF
	var l := h.hole_sun
	var boxes: Array = []
	if l != Vector3.ZERO and not h.hole_lines.is_empty():
		var u := l.cross(Vector3.UP).normalized()
		var v := l.cross(u).normalized()
		for line: Dictionary in h.hole_lines:
			# The sun's image through the hole: a box as wide as it gets by its far end (the shader's disc inside it).
			var r := hole_radius(line)
			var wide := 2.0 * (r + SUN_HALF * float(line.run)) + 0.004
			boxes.append({"a": (line.from as Vector3) - (u + v) * (wide * 0.5), "u": u * wide, "v": v * wide,
					"e": l * float(line.run), "kind": &"hole", "strength": r})
			# The dust's glow round the beam: a wider box of its own (strength 1 + the radius), to where it's gone.
			if tn.hole_halo > 0.0 and tn.hole_halo_size > 0.0:
				var glow := 4.4 * (r + SUN_HALF * float(line.run) + tn.hole_halo_size)
				boxes.append({"a": (line.from as Vector3) - (u + v) * (glow * 0.5), "u": u * glow, "v": v * glow,
						"e": l * float(line.run), "kind": &"hole", "strength": 1.0 + r})
			# The dust lit round its mouth: a soft ball just inside the wall.
			if tn.hole_aureole > 0.0 and tn.hole_aureole_size > 0.0:
				var side := tn.hole_aureole_size * 5.0
				boxes.append({"a": (line.from as Vector3) + l * tn.hole_aureole_size - (u + v + l) * (side * 0.5), "u": u * side,
						"v": v * side, "e": l * side, "kind": &"hole", "strength": -tn.hole_aureole_size})
	var made := shaft_mesh(boxes)
	if made.is_empty():
		if is_instance_valid(h.hole_mesh):
			h.hole_mesh.visible = false
	else:
		if not is_instance_valid(h.hole_mesh):
			h.hole_material = ShaderMaterial.new()
			h.hole_material.shader = SHAFT_SHADER
			h.hole_mesh = MeshInstance3D.new()
			h.hole_mesh.name = "HoleShafts"
			h.hole_mesh.top_level = true
			h.hole_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			h.hole_mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			h.hole_mesh.material_override = h.hole_material
			h.hole_mesh.add_to_group(&"sun_shaft_hole")
			h.building.add_child(h.hole_mesh)
			h.hole_mesh.global_transform = Transform3D.IDENTITY
		h.hole_mesh.mesh = made[0]
	_build_hole_motes(h)
	# The spots: the newest that land on something, each the sun's image through its hole.
	var spots := 0
	for line: Dictionary in h.hole_lines:
		if spots >= tn.hole_spots_max or not line.get("lands", false):
			continue
		if spots >= h.hole_spots.size():
			var d := Decal.new()
			d.name = "HoleSpot%d" % spots
			d.texture_emission = _spot_texture()
			d.albedo_mix = 0.0
			d.normal_fade = 0.0
			d.top_level = true
			d.add_to_group(&"sun_shaft_spot")
			h.building.add_child(d)
			h.hole_spots.append(d)
		var spot := h.hole_spots[spots]
		spots += 1
		var across := maxf(2.0 * hole_radius(line), tn.hole_spot_size) + 2.0 * SUN_HALF * float(line.run)
		spot.size = Vector3(across * 2.0, HOLE_SPOT_DEPTH, across * 2.0)  # (the disc is half the texture's width)
		var x := l.cross(Vector3.UP).normalized()
		spot.global_transform = Transform3D(Basis(x, -l, x.cross(-l)).orthonormalized(), line.to)
		# Its light: the sun's through the hole spread over its image (dimmer the further it's thrown), by how
		# squarely it lands.
		var square := clampf(-l.dot(line.normal as Vector3), 0.15, 1.0)
		spot.set_meta(&"share", minf((maxf(2.0 * hole_radius(line), tn.hole_spot_size) / across) ** 2.0 * 4.0, 1.0) * square)
		spot.set_meta(&"colour", line.colour)
	for i in range(spots, h.hole_spots.size()):
		h.hole_spots[i].visible = false
		h.hole_spots[i].set_meta(&"share", 0.0)
	_hole_bounces(h)


## The pencils' motes (`hole_motes_per_m`; hole_mote.gdshader): one MultiMesh a building, an instance a mote.
func _build_hole_motes(h: House) -> void:
	var tn := tune()
	var quality := 1.0 if Settings.sun_dust == &"full" else tn.low_motes
	var data := hole_mote_data(h.hole_lines, tn.hole_motes_per_m * quality, tn.hole_motes_max) if h.hole_sun != Vector3.ZERO else PackedFloat32Array()
	if data.is_empty():
		if is_instance_valid(h.hole_motes):
			h.hole_motes.visible = false
			h.hole_motes.multimesh.instance_count = 0
		return
	if not is_instance_valid(h.hole_motes):
		h.hole_mote_material = ShaderMaterial.new()
		h.hole_mote_material.shader = HOLE_MOTE_SHADER
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE  # (unit: the shader sizes it)
		quad.material = h.hole_mote_material
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = quad
		h.hole_motes = MultiMeshInstance3D.new()
		h.hole_motes.name = "HoleMotes"
		h.hole_motes.multimesh = mm
		h.hole_motes.top_level = true
		h.hole_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.hole_motes.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		h.hole_motes.add_to_group(&"sun_shaft_hole_motes")
		h.building.add_child(h.hole_motes)
		h.hole_motes.global_transform = Transform3D.IDENTITY
	var mm := h.hole_motes.multimesh
	mm.instance_count = data.size() / 16
	mm.buffer = data
	# (the shader places them along the pencils: the instances' own bounds are only the holes' mouths)
	var all := AABB(h.hole_lines[0].from as Vector3, Vector3.ZERO)
	for line: Dictionary in h.hole_lines:
		all = all.expand(line.from as Vector3).expand(line.to as Vector3)
	h.hole_motes.custom_aabb = all.grow(0.5)
	h.hole_sent = -1.0  # (its dials sent with the pencils')


## A pencil's motes as a building has them, for the shader warm-up (ShaderWarmup): one mote of a short pencil, its
## material lit, so its pipeline (a MultiMesh with custom data) is made in the load and not at the first shot
## through a wall.
static func hole_motes_warm() -> MultiMeshInstance3D:
	var line := {"from": Vector3.ZERO, "to": Vector3.DOWN * 0.05, "run": 0.05, "radius": 0.01}
	var mat := ShaderMaterial.new()
	mat.shader = HOLE_MOTE_SHADER
	mat.set_shader_parameter(&"gain", 1.0)
	mat.set_shader_parameter(&"sun_light", Vector3.ONE)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	var data := hole_mote_data([line], 20.0, 1)
	mm.instance_count = data.size() / 16
	mm.buffer = data
	var mi := MultiMeshInstance3D.new()
	mi.name = "HoleMotesWarm"
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -0.1, Vector3.ONE * 0.2)
	return mi


## The motes' instances for these pencils ([{from, run, radius...}]): `per_m` a metre of each, `most` in all (every
## pencil thinned alike past that), 16 floats a mote: its transform (the hole's mouth) and its custom data (the
## pencil's run, the hole's radius as drawn, the hole's seed, the mote's number). The seed is the hole's own place,
## so a hole's motes stay where they are when another ball comes through.
static func hole_mote_data(lines: Array, per_m: float, most: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if per_m <= 0.0 or most <= 0 or lines.is_empty():
		return out
	var want := 0.0
	for line: Dictionary in lines:
		want += float(line.run) * per_m
	var share := minf(1.0, float(most) / maxf(want, 1.0))
	for line: Dictionary in lines:
		var from: Vector3 = line.from
		var n := int(float(line.run) * per_m * share)
		var seed_ := float(absi(hash(Vector3i((from * 200.0).round()))) % 65536) / 65535.0
		var r := hole_radius(line)
		for k in n:
			out.append_array([1.0, 0.0, 0.0, from.x, 0.0, 1.0, 0.0, from.y, 0.0, 0.0, 1.0, from.z,
					float(line.run), r, seed_, float(k)])
	return out


## The holes' sun given back to the room (`hole_bounce_*`): the landings merged into a few shadowless spots facing
## into the room off what they land on, each carrying how many holes it stands for and their landings' colour.
func _hole_bounces(h: House) -> void:
	var tn := tune()
	var clusters: Array = hole_clusters(h.hole_lines, tn.hole_bounce_merge, tn.hole_bounce_max) if tn.hole_bounce_gain > 0.0 else []
	for i in clusters.size():
		if i >= h.hole_lights.size():
			var s := SpotLight3D.new()
			s.name = "HoleBounce%d" % i
			s.shadow_enabled = false
			s.light_specular = 0.0
			s.light_volumetric_fog_energy = 0.0
			s.light_energy = 0.0
			s.visible = false
			s.top_level = true
			s.add_to_group(&"sun_shaft_bounce")
			h.building.add_child(s)
			h.hole_lights.append(s)
		var c: Dictionary = clusters[i]
		var s := h.hole_lights[i]
		var n: Vector3 = c.normal
		s.global_transform = Transform3D(Basis.looking_at(n, Vector3.UP if absf(n.y) < 0.9 else Vector3.FORWARD), (c.pos as Vector3) + n * 0.3)
		s.spot_angle = 89.0
		s.spot_range = tn.hole_bounce_reach
		s.spot_attenuation = 0.6
		s.spot_angle_attenuation = 1.0
		s.set_meta(&"holes", c.holes)
		s.set_meta(&"colour", c.colour)
	for i in range(clusters.size(), h.hole_lights.size()):
		h.hole_lights[i].visible = false
		h.hole_lights[i].set_meta(&"holes", 0.0)


## The pencils' landings merged: those within `merge` of one another on faces turned the same way are one
## {pos, normal, colour, holes} (their mean, and how many, each by how squarely the sun lands), the `most` with
## the most holes kept.
static func hole_clusters(lines: Array, merge: float, most: int) -> Array:
	var out: Array = []
	for line: Dictionary in lines:
		if not line.get("lands", false):
			continue
		var n: Vector3 = line.normal
		var w := clampf(-((line.to as Vector3) - (line.from as Vector3)).normalized().dot(n), 0.15, 1.0)
		var into: Variant = null
		for c: Dictionary in out:
			if (c.normal as Vector3).dot(n) > 0.7 and ((c.sum as Vector3) / float(c.holes)).distance_to(line.to) < merge:
				into = c
				break
		if into == null:
			into = {"sum": Vector3.ZERO, "normal": n, "tint": Color(0, 0, 0, 0), "holes": 0.0}
			out.append(into)
		into.sum += (line.to as Vector3) * w
		into.tint += (line.colour as Color) * w
		into.holes += w
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.holes > b.holes)
	if out.size() > most:
		out.resize(most)
	for c: Dictionary in out:
		c["pos"] = (c.sum as Vector3) / float(c.holes)
		c["colour"] = (c.tint as Color) / float(c.holes)
	return out


## A hole's radius as its shaft is drawn (m): the ball's own carve, kept between the dials (a splintered exit is
## no pinhole, and a pencil under a pixel wide would shimmer).
static func hole_radius(line: Dictionary) -> float:
	var tn := tune()
	var r := float(line.get("radius", 0.0))
	return clampf(r if r > 0.0 else tn.hole_width * 0.5, tn.hole_radius_min, tn.hole_radius_max)


static var _spot: ImageTexture

## A soft disc: the sun's image (white to half its radius, gone at its rim). An image made here, whole when it's
## first used: a GradientTexture2D is drawn later, and a decal's atlas could take it before (critic round 2: a
## spot landed as a flat rectangle).
static func _spot_texture() -> ImageTexture:
	if _spot == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var d := Vector2(x + 0.5 - 32.0, y + 0.5 - 32.0).length() / 32.0
				var a := 1.0 - smoothstep(0.5, 1.0, d)
				img.set_pixel(x, y, Color(a, a, a, 1.0))
		_spot = ImageTexture.create_from_image(img)
	return _spot


## This frame's sun on a building's hole pencils and spots: out by night, with the sun down or off, or far off.
## Sent only what's changed.
func _draw_holes(h: House, delta := 0.0) -> void:
	var shown := h.near and _shown and not _moon and not h.hole_lines.is_empty()
	var drawn := shown and is_instance_valid(h.hole_mesh) and h.hole_mesh.mesh != null and parts != &"motes"
	if is_instance_valid(h.hole_mesh) and h.hole_mesh.visible != drawn:
		h.hole_mesh.visible = drawn
	var motes := shown and is_instance_valid(h.hole_motes) and h.hole_motes.multimesh.instance_count > 0 and parts != &"shafts"
	if is_instance_valid(h.hole_motes) and h.hole_motes.visible != motes:
		h.hole_motes.visible = motes
	for d: Decal in h.hole_spots:
		var on := shown and float(d.get_meta(&"share", 0.0)) > 0.0
		if d.visible != on:
			d.visible = on
	for s: SpotLight3D in h.hole_lights:
		var lit := shown and float(s.get_meta(&"holes", 0.0)) > 0.0
		if s.visible != lit:
			s.visible = lit
	if not shown:
		return
	var tn := tune()
	# The air's clock (the pencils' clumps and motes drift by it): quicker while the room is stirred.
	h.hole_clock += delta * (1.0 + tn.hole_air_stir * clampf(h.stir, 0.0, 1.0))
	if drawn and tn.hole_fine > 0.0:
		h.hole_material.set_shader_parameter(&"air_clock", h.hole_clock)
	if motes:
		h.hole_mote_material.set_shader_parameter(&"air_clock", h.hole_clock)
	var dusty := maxf(h.dust, tn.hole_dust_min) * (1.0 + tn.hole_stir * clampf(h.stir, 0.0, 1.0))
	var gain := tn.hole_gain * dusty
	if absf(gain - h.hole_sent) <= 0.01 * gain and _light == h.hole_sent_light:
		return
	h.hole_sent = gain
	h.hole_sent_light = _light
	# The spots: the sun's colour on what it lands on.
	var peak := maxf(maxf(_light.x, _light.y), maxf(_light.z, 0.0001))
	var hue := Color(_light.x / peak, _light.y / peak, _light.z / peak)
	for d: Decal in h.hole_spots:
		var share := float(d.get_meta(&"share", 0.0))
		if share <= 0.0:
			continue
		var c: Color = (d.get_meta(&"colour", Color.WHITE) as Color) * hue
		d.modulate = Color(c.r, c.g, c.b).linear_to_srgb()
		d.emission_energy = peak * tn.hole_spot_gain * share
	for s: SpotLight3D in h.hole_lights:
		var holes := float(s.get_meta(&"holes", 0.0))
		if holes <= 0.0:
			continue
		var c: Color = s.get_meta(&"colour", Color.WHITE)
		var light := maxf(maxf(c.r, c.g), maxf(c.b, 0.0001))
		s.light_color = Color.WHITE.lerp(Color(c.r / light, c.g / light, c.b / light), tn.hole_bounce_tint) * hue
		s.light_energy = minf(tn.hole_bounce_gain * holes * peak * light, tn.hole_bounce_most)
	if not is_instance_valid(h.hole_mesh):
		return
	var m := h.hole_material
	m.set_shader_parameter(&"gain", gain)
	m.set_shader_parameter(&"sun_light", _light * Vector3(tn.hole_warm.r, tn.hole_warm.g, tn.hole_warm.b))
	m.set_shader_parameter(&"sun_dir", h.hole_sun)
	m.set_shader_parameter(&"phase_g", tn.phase_g)
	m.set_shader_parameter(&"phase_share", tn.phase_share)
	m.set_shader_parameter(&"edge_soft", tn.hole_edge_soft)
	m.set_shader_parameter(&"penumbra", tn.hole_penumbra)
	m.set_shader_parameter(&"pencil", 1.0)
	m.set_shader_parameter(&"sun_half", SUN_HALF)
	m.set_shader_parameter(&"aureole", tn.hole_aureole)
	m.set_shader_parameter(&"halo", tn.hole_halo)
	m.set_shader_parameter(&"halo_size", tn.hole_halo_size)
	m.set_shader_parameter(&"fade_in", tn.hole_fade_in)
	m.set_shader_parameter(&"extinction", tn.hole_extinction)
	m.set_shader_parameter(&"clump_scale", tn.clump_scale)
	m.set_shader_parameter(&"clump", tn.hole_clump)
	m.set_shader_parameter(&"fine", tn.hole_fine)
	m.set_shader_parameter(&"fine_scale", tn.hole_fine_scale)
	m.set_shader_parameter(&"fine_drift", tn.hole_fine_drift)
	m.set_shader_parameter(&"steps", float(tn.steps if Settings.sun_dust == &"full" else tn.low_steps))
	if not is_instance_valid(h.hole_motes):
		return
	var mm := h.hole_mote_material
	mm.set_shader_parameter(&"gain", tn.hole_mote_gain * dusty)
	mm.set_shader_parameter(&"sun_light", _light * Vector3(tn.hole_warm.r, tn.hole_warm.g, tn.hole_warm.b))
	mm.set_shader_parameter(&"sun_dir", h.hole_sun)
	mm.set_shader_parameter(&"phase_g", tn.phase_g)
	mm.set_shader_parameter(&"phase_share", tn.phase_share)
	mm.set_shader_parameter(&"sun_half", SUN_HALF)
	mm.set_shader_parameter(&"edge_soft", tn.hole_edge_soft)
	mm.set_shader_parameter(&"fade_in", tn.hole_fade_in)
	mm.set_shader_parameter(&"extinction", tn.hole_extinction)
	mm.set_shader_parameter(&"halo", tn.hole_halo)
	mm.set_shader_parameter(&"halo_size", tn.hole_halo_size)
	mm.set_shader_parameter(&"tube", tn.hole_mote_tube)
	mm.set_shader_parameter(&"drift", tn.mote_drift)
	mm.set_shader_parameter(&"fall", tn.mote_fall)
	mm.set_shader_parameter(&"min_px", tn.mote_min_px)
	mm.set_shader_parameter(&"mote_size", tn.mote_size * tn.hole_mote_size)
	mm.set_shader_parameter(&"max_px", tn.hole_mote_most_px)
	mm.set_shader_parameter(&"far", tn.hole_mote_far)
	mm.set_shader_parameter(&"big_share", tn.mote_big_share)
	mm.set_shader_parameter(&"big", tn.mote_big)
	mm.set_shader_parameter(&"glint", tn.mote_glint)
	mm.set_shader_parameter(&"focus", tn.mote_focus)
	mm.set_shader_parameter(&"blur", tn.mote_blur)


# --- drawing --------------------------------------------------------------------------------------

## The boxes to one mesh (each vertex with its box's map into the unit cube), and the motes' points.
func _build(h: House) -> void:
	# (its materials may be new: everything sent again)
	h.sent_light = Vector3.INF
	h.sent_dir = Vector3.INF
	h.sent_ratio = -1.0
	h.dials_in = 0.0
	var b := h.building
	var made := shaft_mesh(h.boxes)
	if made.is_empty():
		h.boxes.clear()
		if is_instance_valid(h.mesh):
			h.mesh.visible = false
		if is_instance_valid(h.motes):
			h.motes.emitting = false
			h.motes.visible = false
		return
	var mesh: ArrayMesh = made[0]
	var volume: float = made[1]
	var cum: PackedFloat32Array = made[2]
	if not is_instance_valid(h.mesh):
		h.material = ShaderMaterial.new()
		h.material.shader = SHAFT_SHADER
		h.mesh = MeshInstance3D.new()
		h.mesh.name = "SunShafts"
		h.mesh.top_level = true
		h.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		h.mesh.material_override = h.material
		h.mesh.add_to_group(&"sun_shaft")
		b.add_child(h.mesh)
		h.mesh.global_transform = Transform3D.IDENTITY
	h.mesh.mesh = mesh
	h.mesh.visible = parts != &"motes"
	h.volume = volume
	if parts == &"shafts":
		return
	_build_motes(h, cum)


## The shafts' mesh (world space): each box's eight corners, its map back to the unit cube in
## CUSTOM0-2 (the inverse's rows) and its sizes in CUSTOM3. [mesh, volume, cumulative volumes], or
## [] with no box.
static func shaft_mesh(boxes: Array) -> Array:
	var verts := PackedVector3Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var c2 := PackedFloat32Array()
	var c3 := PackedFloat32Array()
	var index := PackedInt32Array()
	const FACES := [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]
	var volume := 0.0
	var cum := PackedFloat32Array()
	for box: Dictionary in boxes:
		var a: Vector3 = box.a
		var u: Vector3 = box.u
		var v: Vector3 = box.v
		var e: Vector3 = box.e
		var m := Basis(u, v, e)
		var det := absf(m.determinant())
		if det < 1e-7:
			cum.append(volume)  # (one a box, so a mote's pick is its box's index; never picked)
			continue
		volume += det
		cum.append(volume)
		var inv := m.inverse()
		# Rows of the inverse: unit = inv * (p - a).
		var rows: Array[Vector4] = []
		for r in 3:
			var row := Vector3(inv[0][r], inv[1][r], inv[2][r])
			rows.append(Vector4(row.x, row.y, row.z, -row.dot(a)))
		var base := verts.size()
		for k in 8:
			verts.append(a + (u if k & 1 else Vector3.ZERO) + (v if k & 2 else Vector3.ZERO) + (e if k & 4 else Vector3.ZERO))
			c0.append_array([rows[0].x, rows[0].y, rows[0].z, rows[0].w])
			c1.append_array([rows[1].x, rows[1].y, rows[1].z, rows[1].w])
			c2.append_array([rows[2].x, rows[2].y, rows[2].z, rows[2].w])
			c3.append_array([float(box.get("strength", 1.0)), u.length(), v.length(), e.length()])
		for f: Array in FACES:
			index.append_array([base + f[0], base + f[1], base + f[2], base + f[0], base + f[2], base + f[3]])
	if verts.is_empty():
		return []
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_CUSTOM0] = c0
	arrays[Mesh.ARRAY_CUSTOM1] = c1
	arrays[Mesh.ARRAY_CUSTOM2] = c2
	arrays[Mesh.ARRAY_CUSTOM3] = c3
	arrays[Mesh.ARRAY_INDEX] = index
	var flags := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
			| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
			| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) \
			| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	return [mesh, volume, cum]


func _build_motes(h: House, cum: PackedFloat32Array) -> void:
	var tn := tune()
	var quality := 1.0 if Settings.sun_dust == &"full" else tn.low_motes
	var want := clampi(int(h.volume * tn.motes_per_m3 * h.dust * quality), tn.min_motes, tn.max_motes)
	var points := mote_points(h.boxes, cum, h.volume, hash(h.building.name) ^ int(h.volume * 1000.0), 512)
	var tex := ImageTexture.create_from_image(points[0])
	var homes := ImageTexture.create_from_image(points[1])
	var maps := ImageTexture.create_from_image(box_maps(h.boxes))
	if not is_instance_valid(h.motes):
		h.process = ParticleProcessMaterial.new()
		h.process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINTS
		h.process.direction = Vector3.UP
		h.process.spread = 180.0
		h.process.initial_velocity_min = 0.0
		h.process.initial_velocity_max = tn.mote_drift
		h.process.gravity = Vector3(0.0, -tn.mote_fall, 0.0)
		h.process.damping_min = 0.0
		h.process.damping_max = 0.002
		h.process.scale_min = 1.0 - tn.mote_size_spread
		h.process.scale_max = 1.0 + tn.mote_size_spread
		h.process.turbulence_enabled = true
		h.process.turbulence_noise_strength = 1.0
		h.process.turbulence_noise_scale = 1.6
		h.process.turbulence_noise_speed = Vector3(0.0, 0.0, 0.0)
		h.process.turbulence_noise_speed_random = 0.1
		h.process.turbulence_influence_min = tn.turbulence_rest * 0.5
		h.process.turbulence_influence_max = tn.turbulence_rest
		h.mote_material = ShaderMaterial.new()
		h.mote_material.shader = MOTE_SHADER
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE  # (unit: the shader sizes it, `mote_size`)
		quad.material = h.mote_material
		h.motes = GPUParticles3D.new()
		h.motes.name = "DustMotes"
		h.motes.top_level = true
		h.motes.local_coords = false
		h.motes.process_material = h.process
		h.motes.draw_pass_1 = quad
		h.motes.lifetime = tn.mote_life
		h.motes.preprocess = tn.mote_life
		h.motes.randomness = 1.0
		h.motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.motes.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		h.motes.add_to_group(&"dust_motes")
		h.building.add_child(h.motes)
		h.motes.global_transform = Transform3D.IDENTITY
	h.process.emission_point_texture = tex
	h.process.emission_color_texture = homes
	h.process.emission_point_count = (points[0] as Image).get_width()
	h.mote_material.set_shader_parameter(&"boxes", maps)
	var box_all := AABB(h.boxes[0].a, Vector3.ZERO)
	for box: Dictionary in h.boxes:
		for k in 8:
			box_all = box_all.expand((box.a as Vector3) + (box.u if k & 1 else Vector3.ZERO) + (box.v if k & 2 else Vector3.ZERO) + (box.e if k & 4 else Vector3.ZERO))
	h.motes.visibility_aabb = box_all.grow(1.0)
	# A new count restarts them: only when it's well off.
	if absf(float(h.motes.amount - want)) > 0.3 * float(h.motes.amount) or not h.motes.emitting:
		h.motes.amount = want
		h.motes.restart()
	h.motes.emitting = true
	h.motes.visible = true


## Points inside the boxes, by volume (seeded: the same each cast), and each point's box (its home:
## the mote fades as it drifts out of it, #1669), the index in red and green (low and high byte).
## [positions (RGBF, n x 1), homes (RGBF, n x 1)].
static func mote_points(boxes: Array, cum: PackedFloat32Array, volume: float, seed_: int, n: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var img := Image.create_empty(n, 1, false, Image.FORMAT_RGBF)
	var homes := Image.create_empty(n, 1, false, Image.FORMAT_RGBF)
	for i in n:
		var pick := rng.randf() * volume
		var k := mini(cum.bsearch(pick), boxes.size() - 1)
		var box: Dictionary = boxes[k]
		var p: Vector3 = box.a + (box.u as Vector3) * rng.randf() + (box.v as Vector3) * rng.randf() + (box.e as Vector3) * rng.randf()
		img.set_pixel(i, 0, Color(p.x, p.y, p.z))
		homes.set_pixel(i, 0, Color(float(k % 256) / 255.0, float(k / 256) / 255.0, 1.0))
	return [img, homes]


## Each box's map into its unit cube (rows of the inverse, as shaft_mesh's CUSTOM0-2) and its sizes:
## a box a column, four rows (RGBAF): the motes' shader asks whether a mote is still in its box.
static func box_maps(boxes: Array) -> Image:
	var img := Image.create_empty(maxi(boxes.size(), 1), 4, false, Image.FORMAT_RGBAF)
	for k in boxes.size():
		var box: Dictionary = boxes[k]
		var a: Vector3 = box.a
		var m := Basis(box.u as Vector3, box.v as Vector3, box.e as Vector3)
		if absf(m.determinant()) < 1e-7:
			continue  # never inside (the zero map puts every point at the corner, outside the margin)
		var inv := m.inverse()
		for r in 3:
			var row := Vector3(inv[0][r], inv[1][r], inv[2][r])
			img.set_pixel(k, r, Color(row.x, row.y, row.z, -row.dot(a)))
		img.set_pixel(k, 3, Color((box.u as Vector3).length(), (box.v as Vector3).length(), (box.e as Vector3).length(), 1.0))
	return img


## The light the shafts are cast from now: the sun while it's up, else the moon while it's up (#1831; its
## `moon_gain` 0: the sun alone, as before).
static func shaft_light(clock: DayCycle) -> DirectionalLight3D:
	if clock == null:
		return null
	var s := clock.sun
	if s and s.visible and s.light_energy > 0.001:
		return s
	var m := clock.moon
	if m and tune().moon_gain > 0.0 and m.visible and m.light_energy > 0.001:
		return m
	return s


## This frame's sun (or moon) on a building's shafts and motes.
## Sent only what's changed since the last (#2169: 25 shader values a building a frame, nearly all the same);
## the dials every DIALS_S.
func _draw(h: House, delta: float) -> void:
	var shown := h.near and _shown and not h.boxes.is_empty()
	if is_instance_valid(h.mesh) and h.mesh.visible != (shown and parts != &"motes"):
		h.mesh.visible = shown and parts != &"motes"
	if is_instance_valid(h.motes) and h.motes.visible != shown:
		h.motes.visible = shown
		h.motes.emitting = shown
	if not shown:
		return
	var tn := tune()
	var m := h.material
	var light := _light
	if not _moon:
		var warm := Color.WHITE.lerp(h.tint, tn.shaft_warm)
		light *= Vector3(warm.r, warm.g, warm.b)
	if light != h.sent_light:
		h.sent_light = light
		m.set_shader_parameter(&"sun_light", light)
	if _way != h.sent_dir:
		h.sent_dir = _way
		m.set_shader_parameter(&"sun_dir", _way)
	if is_instance_valid(h.motes):
		var s := clampf(h.stir, 0.0, 1.0)
		var turb := lerpf(tn.turbulence_rest, tn.turbulence_stirred, s)
		if not is_equal_approx(h.process.turbulence_influence_max, turb):
			h.process.turbulence_influence_min = turb * 0.5
			h.process.turbulence_influence_max = turb
		var ratio := lerpf(tn.motes_rest, 1.0, s)
		if ratio != h.sent_ratio:
			h.sent_ratio = ratio
			h.motes.amount_ratio = ratio
	h.dials_in -= delta
	if h.dials_in > 0.0:
		return
	h.dials_in = DIALS_S
	m.set_shader_parameter(&"gain", tn.shaft_gain * h.dust * _low)
	m.set_shader_parameter(&"phase_g", tn.phase_g)
	m.set_shader_parameter(&"phase_share", tn.phase_share)
	m.set_shader_parameter(&"edge_soft", tn.edge_soft)
	m.set_shader_parameter(&"penumbra", tn.penumbra)
	m.set_shader_parameter(&"fade_in", tn.fade_in)
	m.set_shader_parameter(&"extinction", log(2.0) / maxf(tn.half_length, 0.1) * h.dust)
	m.set_shader_parameter(&"clump_scale", tn.clump_scale)
	m.set_shader_parameter(&"clump", tn.clump)
	m.set_shader_parameter(&"debug", 0.3 if parts == &"debug" else (2.0 if parts == &"debug2" else (3.0 if parts == &"debug3" else 0.0)))
	m.set_shader_parameter(&"steps", float(tn.steps if Settings.sun_dust == &"full" else tn.low_steps))
	if is_instance_valid(h.motes):
		var mm := h.mote_material
		mm.set_shader_parameter(&"gain", tn.mote_gain * _low)
		mm.set_shader_parameter(&"lamp_share", tn.mote_lamp)
		mm.set_shader_parameter(&"phase_g", tn.phase_g)
		mm.set_shader_parameter(&"phase_share", tn.phase_share)
		mm.set_shader_parameter(&"min_px", tn.mote_min_px)
		mm.set_shader_parameter(&"mote_size", tn.mote_size)
		mm.set_shader_parameter(&"big_share", tn.mote_big_share)
		mm.set_shader_parameter(&"big", tn.mote_big)
		mm.set_shader_parameter(&"glint", tn.mote_glint)
		mm.set_shader_parameter(&"focus", tn.mote_focus)
		mm.set_shader_parameter(&"blur", tn.mote_blur)
		mm.set_shader_parameter(&"edge", tn.mote_edge)


# --- stirring -------------------------------------------------------------------------------------

## Something stirred the air at `at`: the building it's in gets `amount` of stir.
func stir_at(at: Vector3, amount: float) -> void:
	if not active or amount <= 0.0:
		return
	for h: House in _houses.values():
		if is_instance_valid(h.building) and _inside(h.building, at):
			h.stir = minf(h.stir + amount, 1.5)
			return


func _on_noise(at: Vector3, _loud: float, kind: StringName, _source: Node) -> void:
	var tn := tune()
	match kind:
		&"footsteps":
			stir_at(at, tn.stir_footstep)
		&"crash", &"timber", &"scuffle":
			stir_at(at, tn.stir_crash)


## People walking in a near building stir it (every half second: one who moved since).
func _walkers(h: House) -> void:
	var tn := tune()
	for p in get_tree().get_nodes_in_group(&"people"):
		var n := p as Node3D
		if n == null or not _inside(h.building, n.global_position):
			continue
		var was: Variant = n.get_meta(&"_dust_at") if n.has_meta(&"_dust_at") else null
		n.set_meta(&"_dust_at", n.global_position)
		if was is Vector3 and (was as Vector3).distance_to(n.global_position) > 0.3:
			h.stir = minf(h.stir + tn.stir_walker, 1.5)


func _on_member_broken(id: StringName) -> void:
	if not active:
		return
	var sid := StringName(String(id).get_slice("/", 0))
	for h: House in _houses.values():
		if is_instance_valid(h.building) and h.building.structure_id == sid:
			if String(id).contains("/siding/"):
				h.gaps_due = true
				h.sun_was = Vector3.ZERO
			h.stir = minf(h.stir + tune().stir_crash, 1.5)
			if not h.holed.is_empty():
				h.holes_due = true  # (a holed board gone, or what shaded one)
				h.holes_in = tune().hole_wait
			return


# --- for the tests, the lab and the bench ---------------------------------------------------------

func house_of(b: FalseFrontBuilding) -> House:
	return _houses.get(b)


func busy() -> bool:
	for h: House in _houses.values():
		if h.near and (not h.jobs.is_empty() or h.gaps_due or h.sun_was == Vector3.ZERO
				or h.hole_scan >= 0 or h.holes_due or not h.hole_jobs.is_empty()):
			return true
	return false


## Cast everything again now (a dial changed, the clock jumped).
func redo() -> void:
	_since_look = INF
	for h: House in _houses.values():
		h.sun_was = Vector3.ZERO
		h.jobs.clear()
		h.gaps_due = true
		h.dials_in = 0.0
		h.hole_sent = -1.0
		if not h.holed.is_empty():
			h.holes_due = true
			h.holes_in = 0.0
		if is_instance_valid(h.building):
			h.dust = dust_of(h.building)
