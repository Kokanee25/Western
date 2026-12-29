class_name ValleyRegion
extends RefCounted
## Where a render builds the valley (#1615): `-- --region=<place>[,radius]` (or a render tool's
## `ValleyRegion.set_to`) builds only what stands within `radius` m (default MARGIN) of the place: its
## spec buildings, homesteads, the cemetery, the farmhouse, the railway, the street's dressing and the
## folk's men. What's outside is simply not built; the ground, its scatter (already made by the camera),
## the sky, the sun and the grey-box blocks stay whole. Off (the whole valley) unless asked: the game
## never sets it (the game's own region loading is after the slice). `--region=all` turns it off.
##
## A place is a town lot (`undertaker`, `saloon`), a valley place (`church`, `harlan_homestead`) or
## `x:z` in metres. The margin covers the neighbours a view needs: light through a window and shadows
## from next door (Main Street is ~20 m across, a lot ~10 m wide).

## The default radius (m) round the place's middle: a building's own lot, the spec buildings next
## door and across Main Street (seen through the windows, their shadows) but not the next but one.
## A thing counts when its middle less its own half-size is within it.
const MARGIN := 30.0
## For a render whose views include an outside one (it sees farther: down the street, the roofs).
const OUTSIDE := 60.0
## How far a thing's own size reaches past its middle when it's asked about (a spec building's
## half diagonal, roughly): one whose middle is within radius + this is built.
const REACH := 20.0

static var on := false
static var centre := Vector2.ZERO
static var radius := 0.0
static var place := ""
## `--region-men=all` or `--region-men=wife+doctor+preacher` (#2163: a film's moment that gathers the
## town, the funeral on the cemetery hill): these men of the folk are kept whatever their day
## (ValleyFolk._keep_region), so a moment can take them. All 39 cost about 4 GB under lavapipe: name them.
static var all_men := false
static var men: PackedStringArray = []


## Set from the command line's `--region=` (if any); true if it set something (on or off).
static func from_args(args: PackedStringArray = OS.get_cmdline_user_args()) -> bool:
	all_men = false
	men = PackedStringArray()
	for a: String in args:
		if a.begins_with("--region-men="):
			all_men = a.substr(13) == "all"
			men = a.substr(13).split("+", false)
	for a: String in args:
		if a.begins_with("--region="):
			return set_from(a.substr(9))
	return false


## `place[,radius]`, `x:z[,radius]` or `all`. The radius may follow a `/` too (`-100:-190/70`): the dev
## bridge's `--game-args=` are split at their commas.
static func set_from(spec: String) -> bool:
	if spec == "all" or spec == "":
		off()
		return true
	var parts := spec.replace("/", ",").split(",")
	var r := MARGIN if parts.size() < 2 else float(parts[1])
	var at: Variant = where(parts[0])
	if at == null:
		push_error("ValleyRegion: no place %s in the valley (a lot, a place or x:z)" % parts[0])
		return false
	set_to(at, r, parts[0])
	return true


## A render tool's region (the building lab's render_valley.gd and its kin): the command line's
## `--region=` if it has one (`all`: the whole valley), else the lot `lot_id`'s building with MARGIN
## when every camera asked (in the building's space: x along its front, z back from it) stands inside
## its walls, OUTSIDE when one doesn't.
static func for_render(lot_id: String, cameras: Array) -> void:
	if from_args():
		return
	var inside := not cameras.is_empty()
	var size := _spec_size(lot_id)
	for c: Vector3 in cameras:
		if size == Vector2.ZERO or c.x < -0.2 or c.z < -0.2 or c.x > size.x + 0.2 or c.z > size.y + 0.2:
			inside = false
	set_from("%s,%.0f" % [lot_id, MARGIN if inside else OUTSIDE])


## A lot's building's width (along its front) and depth, from its spec (zero if it has none).
static func _spec_size(lot_id: String) -> Vector2:
	var lot := ValleyLayout.main().lot(lot_id)
	if not lot.has("spec") or not FileAccess.file_exists(String(lot.spec)):
		return Vector2.ZERO
	var sp: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(lot.spec)))
	if not sp is Dictionary or not (sp as Dictionary).has("lot"):
		return Vector2.ZERO
	return Vector2(float(sp.lot.get("width", 0.0)), float(sp.lot.get("depth", 0.0)))


static func set_to(at: Vector2, r: float, name := "") -> void:
	on = true
	centre = at
	radius = r
	place = name
	print("ValleyRegion: %s (%.0f, %.0f), %.0f m: only what's within it is built" % [name, at.x, at.y, r])


static func off() -> void:
	on = false
	all_men = false
	men = PackedStringArray()
	centre = Vector2.ZERO
	radius = 0.0
	place = ""


## Where a place is (xz), or null: `x:z`, a town lot (its frontage's middle, its depth back), a place.
static func where(id: String, l: ValleyLayout = null) -> Variant:
	if id.contains(":"):
		var p := id.split(":")
		return Vector2(float(p[0]), float(p[1]))
	if l == null:
		l = ValleyLayout.main()
	var lot := l.lot(id)
	if not lot.is_empty():
		if lot.has("spec") and FileAccess.file_exists(String(lot.spec)):
			var sp: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(lot.spec)))
			if sp is Dictionary and (sp as Dictionary).has("lot"):
				var m := spec_middle(sp)
				return Vector2(m.x, m.y)
		if lot.has("at"):
			return ValleyLayout.xz(lot.at)
		if lot.has("x0") and lot.has("x1"):
			return _lot_middle(l, lot)
	if l.has_place(id):
		return l.place_at(id)
	return null


## A spec building's middle (x, z) and half its diagonal (as z): its lot's `at` is its front corner,
## x along the front, z back from it, turned by `facing`.
static func spec_middle(sp: Dictionary) -> Vector3:
	var lot: Dictionary = sp.lot
	var at: Array = lot.at
	var w := float(lot.get("width", 12.0))
	var d := float(lot.get("depth", 15.0))
	var mid := Basis(Vector3.UP, deg_to_rad(float(lot.get("facing", 0.0)))) * Vector3(w * 0.5, 0.0, d * 0.5)
	return Vector3(float(at[0]) + mid.x, float(at[2]) + mid.z, Vector2(w, d).length() * 0.5)


## A Main Street lot's middle: its frontage's middle, half its depth back from the street's edge.
static func _lot_middle(l: ValleyLayout, lot: Dictionary) -> Vector2:
	var x := (float(lot.x0) + float(lot.x1)) * 0.5
	var ms: Dictionary = l.town().get("main_street", {})
	var half := float(ms.get("width_between_fronts", 20.1)) * 0.5
	var z0 := float(ms.get("z", 0.0))
	var depth := float(lot.get("depth", 20.0))
	var north := false
	for n: Dictionary in l.lots("north"):
		if n.id == lot.id:
			north = true
	# (north of Main Street is -z: the street runs west to east along x)
	return Vector2(x, z0 - half - depth * 0.5) if north else Vector2(x, z0 + half + depth * 0.5)


## Is xz (with `reach` m of its own size) within the region? Always, when it's off.
static func has(xz: Vector2, reach := REACH) -> bool:
	return not on or xz.distance_to(centre) <= radius + reach


static func has3(p: Vector3, reach := REACH) -> bool:
	return has(Vector2(p.x, p.z), reach)


## What a render's memory is (#1615): the process's resident (now and its peak, from /proc), Godot's
## own and the renderer's (lavapipe's buffers and textures live in the same RAM). One line, `tag` first.
static func memory_line(tag: String) -> String:
	var rss := 0
	var hwm := 0
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	while f and not f.eof_reached():
		var line := f.get_line()
		if line.begins_with("VmRSS:"):
			rss = int(line.split(":")[1].strip_edges().split(" ")[0]) / 1024
		elif line.begins_with("VmHWM:"):
			hwm = int(line.split(":")[1].strip_edges().split(" ")[0]) / 1024
	var mb := 1.0 / 1048576.0
	var ri := func(i: RenderingServer.RenderingInfo) -> int: return RenderingServer.get_rendering_info(i)
	return "memory %s: resident %d MB (peak %d), Godot's %.0f MB, renderer's: textures %.0f MB, buffers %.0f MB, video %.0f MB; pipelines compiled: %d mesh, %d surface, %d draw, %d specialisation" % [
		tag, rss, hwm, OS.get_static_memory_usage() * mb,
		ri.call(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) * mb,
		ri.call(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) * mb,
		ri.call(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) * mb,
		ri.call(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH),
		ri.call(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE),
		ri.call(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW),
		ri.call(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION)]
