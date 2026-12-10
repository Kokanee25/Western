class_name Footfall
extends RefCounted
## Footfall (#1760): where feet have worn each building's floors, from the town lived, not a guess.
##
## **The recorder** (off by default; `on` costs a static bool's test where a body plants a foot):
## a grid a building floor (10 cm, the wear context's plan map's, in the building's own x, z), keyed
## "<spec name>|<level>". It's fed two ways, one grid:
## - **a body's foot plants** (HumanBody's gait, `plant_world`): a walking man in the running game, each
##   foot as it comes down, found in a watched building (`watch`) by its floor;
## - **the walks where bodies sleep** (tools/footfall.gd): the town's days run headless (the social lab:
##   the game's own schedules), each man's time inside a building walked from its door to his place on the
##   building's own floor (its walls and furniture) and stood, sat or leant there (`walk`, `dwell`).
##
## **The bake** (`bake_floor`): plants a day a cell, spread to a boot's width, over the building's years
## (its spec's `use.years`, else the dials'), eased to 0-1 (`1 - exp(-(plants / plants_full)^ease_power)`): an old
## saloon deeper than a new store. Written to assets/textures/footfall/<spec>_<level>.png (8-bit grey);
## WearContext reads the ground floor's in place of the guessed ways (`feet_of`). The dials:
## config/footfall.json. docs/layout/src-render.md "Footfall".

const PX := 0.1
const DIR := "res://assets/textures/footfall/"
const DIALS_PATH := "res://config/footfall.json"

## On for a recording run (`-- --footfall`, or set by tools/footfall.gd); off, nothing is kept.
static var on := OS.get_cmdline_user_args().has("--footfall")
## key -> {w, h, size: Vector2, cells: PackedFloat32Array}
static var grids := {}
## The buildings a body's plants are looked for in: [{node, spec, levels: {name: y}, size}].
static var watched: Array = []
static var _dials := {}


static func dials() -> Dictionary:
	if _dials.is_empty():
		var f := FileAccess.open(DIALS_PATH, FileAccess.READ)
		var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
		_dials = d if d is Dictionary else {"_none": true}
	return _dials


static func dial(k: String, default: float) -> float:
	return float(dials().get(k, default))


static func clear() -> void:
	grids.clear()
	watched.clear()


static func key(spec: String, level: String) -> String:
	return "%s|%s" % [spec, level]


## A floor's grid (made the first time), `size` its plan in metres.
static func grid(spec: String, level: String, size: Vector2) -> Dictionary:
	var k := key(spec, level)
	if not grids.has(k):
		var w := maxi(2, ceili(size.x / PX))
		var h := maxi(2, ceili(size.y / PX))
		var c := PackedFloat32Array()
		c.resize(w * h)
		c.fill(0.0)
		grids[k] = {"w": w, "h": h, "size": size, "cells": c}
	return grids[k]


## A foot's weight at a point of a floor (building x, z).
static func add(spec: String, level: String, size: Vector2, xz: Vector2, weight := 1.0) -> void:
	var g := grid(spec, level, size)
	var i := floori(xz.x / PX)
	var j := floori(xz.y / PX)
	if i < 0 or j < 0 or i >= int(g.w) or j >= int(g.h):
		return
	var c: PackedFloat32Array = g.cells
	c[j * int(g.w) + i] += weight
	g.cells = c


# --- From bodies ------------------------------------------------------------------------------

## A spec building whose floors a body's plants count on (its spec's name, its levels' floor heights).
static func watch(b: Node3D) -> void:
	var sp: Variant = b.get(&"spec")
	if not sp is Dictionary or not b.has_method(&"traffic_ways"):
		return
	var lv: Dictionary = (sp as Dictionary).get("levels", {})
	var levels := {}
	for n: String in ["cellar", "ground", "upper"]:
		if lv.get(n) is Dictionary:
			levels[n] = float((lv[n] as Dictionary).get("top", (lv[n] as Dictionary).get("floor", 0.0)))
	var tw: Dictionary = b.call(&"traffic_ways")
	watched.append({"node": b, "spec": spec_name(String(b.get(&"spec_path"))), "levels": levels, "size": tw.size})


## A body's foot coming down at `at` (the world): counted on the floor of the watched building it's in.
static func plant_world(at: Vector3, weight := 1.0) -> void:
	for e: Dictionary in watched:
		var b: Node3D = e.node
		if not is_instance_valid(b):
			continue
		var p := b.global_transform.affine_inverse() * at
		var size: Vector2 = e.size
		if p.x < 0.0 or p.z < 0.0 or p.x > size.x or p.z > size.y:
			continue
		var lv := ""
		for n: String in e.levels:
			if absf(p.y - float(e.levels[n])) < 0.35:
				lv = n
		if lv != "":
			add(String(e.spec), lv, size, Vector2(p.x, p.z), weight)
			return


static func spec_name(path: String) -> String:
	return path.get_file().get_basename()


# --- The walks where bodies sleep --------------------------------------------------------------

## A walk along `pts` (building x, z) on a floor: a plant a stride, left and right of the line by half
## a stance, from a seeded `rng` (each man walks his own line).
static func walk(spec: String, level: String, size: Vector2, pts: PackedVector2Array, rng: RandomNumberGenerator, weight := 1.0) -> void:
	var stride := dial("stride_m", 0.72)
	var stance := dial("stance_m", 0.11)
	var at := rng.randf() * stride
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	for s in range(pts.size() - 1):
		var a := pts[s]
		var b := pts[s + 1]
		var l := a.distance_to(b)
		if l < 1e-4:
			continue
		var d := (b - a) / l
		var n := Vector2(-d.y, d.x)
		while at <= l:
			add(spec, level, size, a + d * at + n * side * stance, weight)
			side = -side
			at += stride
		at -= l


## His own line along a way (#1789): a walker's lane, not the way's centre line. Held over the walk, a
## lane offset (a Gaussian, `sway_m`) and a slow wander (two sines, `wander_m`, 1.5-8 m long); his ends
## his own too (`ends_spread_m` round the door or the place, faded in over `ends_m`). Where `room`
## (a Callable(Vector2) -> bool: can a man stand there) says no, the offset is squeezed back toward the
## way: lanes bunch where furniture and doors pinch them and spread across open floor. After the trail
## pictures of pedestrian-trail work (Helbing, Keltsch & Molnár 1997, "Modelling the evolution of human
## trail systems": walkers spread round a way's line, a trail is the sum); no attraction to old trails here.
static func own_line(pts: PackedVector2Array, rng: RandomNumberGenerator, room := Callable()) -> PackedVector2Array:
	if pts.size() < 2:
		return pts
	var sway := dial("sway_m", 0.3)
	var off := clampf(rng.randfn(0.0, sway), -2.2 * sway, 2.2 * sway)
	var wander := dial("wander_m", 0.2)
	var amp := [rng.randf() * wander, rng.randf() * wander * 0.6]
	var lam := [rng.randf_range(3.0, 8.0), rng.randf_range(1.5, 3.0)]
	var ph := [rng.randf() * TAU, rng.randf() * TAU]
	var es := dial("ends_spread_m", 0.15)
	var e0 := Vector2(rng.randfn(0.0, es), rng.randfn(0.0, es))
	var e1 := Vector2(rng.randfn(0.0, es), rng.randfn(0.0, es))
	var ends_m := maxf(dial("ends_m", 0.8), 0.05)
	var total := 0.0
	for i in range(1, pts.size()):
		total += pts[i - 1].distance_to(pts[i])
	var out := PackedVector2Array()
	var s := 0.0
	var last := pts.size() - 2
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var l := a.distance_to(b)
		var d := (b - a) / maxf(l, 1e-4)
		var n := Vector2(-d.y, d.x)
		var t := 0.0
		while true:
			if t >= l and i != last:
				break
			t = minf(t, l)
			var at := minf(s + t, total)
			var u0 := smoothstep(0.0, ends_m, at)
			var u1 := smoothstep(0.0, ends_m, total - at)
			var lat := off + float(amp[0]) * sin(at / float(lam[0]) * TAU + float(ph[0])) + float(amp[1]) * sin(at / float(lam[1]) * TAU + float(ph[1]))
			var base := a + d * t
			var shift := n * lat * minf(u0, u1) + e0 * (1.0 - u0) + e1 * (1.0 - u1)
			var p := base + shift
			if room.is_valid():
				var k := 0
				while k < 5 and not bool(room.call(p)):
					shift *= 0.5
					p = base + shift
					k += 1
				if k == 5:
					p = base
			out.append(p)
			if t >= l:
				break
			t += 0.25
		s += l
	return out


## Time stood, sat or leant at a point (`minutes`, game time): weight shifts and turns in place, spread
## round where his feet are (a Gaussian, `dwell_spread_m`), `rate` plants a minute (the dials' per kind).
## Each stay stands a little off the last (`dwell_shift_m`) and a share of its plants reach further
## (`dwell_reach_m`): the hollow at a counter is a soft dish, not a dot.
static func dwell(spec: String, level: String, size: Vector2, at: Vector2, minutes: float, rate: float, rng: RandomNumberGenerator) -> void:
	var n := minutes * rate
	if n <= 0.0:
		return
	var spread := dial("dwell_spread_m", 0.22)
	var sh := dial("dwell_shift_m", 0.0)
	at += Vector2(rng.randfn(0.0, sh), rng.randfn(0.0, sh))
	# Not every plant drawn (a long evening at the bar is hundreds): as many points as make the spread,
	# each carrying its share.
	# A share of them a step or two out and back (`dwell_reach_m`): the dish's skirt, so its edge fades.
	var reach := dial("dwell_reach_m", spread)
	var share := clampf(dial("dwell_reach_share", 0.0), 0.0, 1.0)
	var k := clampi(ceili(n), 1, 48)
	for i in k:
		var r := reach if rng.randf() < share else spread
		add(spec, level, size, at + Vector2(rng.randfn(0.0, r), rng.randfn(0.0, r)), n / float(k))


# --- The bake ------------------------------------------------------------------------------------

## A floor's grid baked: plants a day (`days` run) spread by a boot (`boot_sigma_m`), over `years`, eased
## to 0..1. An Image L8, w x h as the grid; null if the floor saw no feet.
static func bake_floor(g: Dictionary, days: float, years: float) -> Image:
	var w := int(g.w)
	var h := int(g.h)
	var c: PackedFloat32Array = _blur(g.cells, w, h, dial("boot_sigma_m", 0.12) / PX)
	var full := dial("plants_full", 1500.0)
	var ease := dial("ease_power", 0.6)
	var k := maxf(years, 0.25) * 365.0 / maxf(days, 1e-3)
	var img := Image.create(w, h, false, Image.FORMAT_L8)
	var any := false
	for j in h:
		for i in w:
			var v := 1.0 - exp(-pow(c[j * w + i] * k / full, ease))
			any = any or v > 0.004
			img.set_pixel(i, j, Color(v, v, v))
	return img if any else null


## A baked floor's plants a cell over its years where feet went (> 1): {p50, p90, max} (the report's, for
## the `plants_full` dial).
static func raw_stats(g: Dictionary, days: float, years: float) -> Dictionary:
	var c: PackedFloat32Array = _blur(g.cells, int(g.w), int(g.h), dial("boot_sigma_m", 0.12) / PX)
	var k := maxf(years, 0.25) * 365.0 / maxf(days, 1e-3)
	var v: Array[float] = []
	for x in c:
		if x * k > 1.0:
			v.append(x * k)
	if v.is_empty():
		return {"p50": 0.0, "p90": 0.0, "max": 0.0}
	v.sort()
	return {"p50": v[v.size() / 2], "p90": v[int(v.size() * 0.9)], "max": v[-1]}


## A separable Gaussian, `sigma` in cells.
static func _blur(src: PackedFloat32Array, w: int, h: int, sigma: float) -> PackedFloat32Array:
	var r := maxi(1, ceili(sigma * 2.5))
	var ker := PackedFloat32Array()
	var sum := 0.0
	for i in range(-r, r + 1):
		var v := exp(-0.5 * float(i * i) / (sigma * sigma))
		ker.append(v)
		sum += v
	for i in ker.size():
		ker[i] /= sum
	var tmp := PackedFloat32Array()
	tmp.resize(w * h)
	var out := PackedFloat32Array()
	out.resize(w * h)
	for j in h:
		for i in w:
			var a := 0.0
			for t in range(-r, r + 1):
				a += src[j * w + clampi(i + t, 0, w - 1)] * ker[t + r]
			tmp[j * w + i] = a
	for j in h:
		for i in w:
			var a := 0.0
			for t in range(-r, r + 1):
				a += tmp[clampi(j + t, 0, h - 1) * w + i] * ker[t + r]
			out[j * w + i] = a
	return out


## A floor's baked feet as a grid (cell (i, j) at PX), or [] if it has none: what WearContext puts in the
## plan map's R in place of the guessed ways.
static func feet_of(spec_path: String, level := "ground") -> Image:
	var path := DIR + "%s_%s.png" % [spec_name(spec_path), level]
	if not ResourceLoader.exists(path):
		return null
	var t := load(path) as Texture2D
	if t == null:
		return null
	var img := t.get_image()
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_L8)
	return img


## The false-colour debug view of a baked floor (the people's yardstick: dark blue none, through green and
## yellow to red where the boots have worn deepest), `scale` px a cell.
static func false_colour(img: Image, scale := 4) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var out := Image.create(w * scale, h * scale, false, Image.FORMAT_RGB8)
	for j in h:
		for i in w:
			var v := img.get_pixel(i, j).r
			var c := _ramp(v)
			out.fill_rect(Rect2i(i * scale, j * scale, scale, scale), c)
	return out


static func _ramp(v: float) -> Color:
	var stops := [Color(0.05, 0.05, 0.2), Color(0.1, 0.25, 0.7), Color(0.1, 0.7, 0.4), Color(0.95, 0.85, 0.15), Color(0.85, 0.1, 0.05)]
	var x := clampf(v, 0.0, 1.0) * float(stops.size() - 1)
	var i := mini(floori(x), stops.size() - 2)
	return (stops[i] as Color).lerp(stops[i + 1], x - float(i))
