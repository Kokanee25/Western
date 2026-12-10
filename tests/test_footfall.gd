extends TestCase
## Footfall (#1760; src/render/footfall.gd, tools/footfall.gd): the recorder is off unless asked, a walk
## leaves a plant a stride, the bake is deeper for older floors and none where nobody went, and the wear
## context's plan map takes a building's baked feet in place of the guessed ways.


func before_each() -> void:
	Footfall.clear()


func after_each() -> void:
	Footfall.clear()


func test_the_recorder_is_off_unless_asked() -> void:
	check(not Footfall.on, "off in a game run without --footfall (a body's plants cost one static test)")


func test_a_walk_leaves_a_plant_a_stride() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var size := Vector2(10, 4)
	Footfall.walk("t", "ground", size, PackedVector2Array([Vector2(1, 2), Vector2(9, 2)]), rng)
	var g: Dictionary = Footfall.grids[Footfall.key("t", "ground")]
	var total := 0.0
	var off := 0.0
	var c: PackedFloat32Array = g.cells
	for j in int(g.h):
		for i in int(g.w):
			total += c[j * int(g.w) + i]
			if absf((j + 0.5) * Footfall.PX - 2.0) > 0.3:
				off += c[j * int(g.w) + i]
	var stride := Footfall.dial("stride_m", 0.72)
	check(absf(total - 8.0 / stride) <= 1.5, "about a plant a stride over 8 m (%.0f, %.0f expected)" % [total, 8.0 / stride])
	check(off == 0.0, "all of them by his line")


func test_older_floors_bake_deeper_and_empty_ones_dont() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var size := Vector2(6, 6)
	for n in 40:
		Footfall.walk("t", "ground", size, PackedVector2Array([Vector2(0.5, 3), Vector2(5.5, 3)]), rng)
	var g: Dictionary = Footfall.grids[Footfall.key("t", "ground")]
	var young := Footfall.bake_floor(g, 10.0, 1.0)
	var old := Footfall.bake_floor(g, 10.0, 20.0)
	var y := young.get_pixel(30, 30).r
	var o := old.get_pixel(30, 30).r
	check(y > 0.05 and o > y + 0.1, "the path: a new floor %.2f, an old one deeper %.2f" % [y, o])
	check(old.get_pixel(30, 5).r < 0.02, "nothing where nobody walked (%.3f)" % old.get_pixel(30, 5).r)
	var empty := Footfall.grid("t", "upper", size)
	check(Footfall.bake_floor(empty, 10.0, 20.0) == null, "a floor nobody walked bakes to nothing")


func test_the_plan_map_takes_the_baked_feet() -> void:
	var feet := Image.create(20, 10, false, Image.FORMAT_L8)
	feet.fill(Color(0, 0, 0))
	feet.fill_rect(Rect2i(5, 0, 2, 10), Color(0.8, 0.8, 0.8))
	# A guessed way across the other end: dropped for the baked feet.
	var ways := [[Vector2(1.6, 0.0), Vector2(1.6, 1.0), 1.0]]
	var rooms := [[0.0, 0.0, 2.0, 1.0]]
	var img := MaterialLibrary.traffic_image(Vector2(2, 1), ways, rooms, 0.1, 0.75, 0.5, feet)
	check(absf(img.get_pixel(5, 5).r - 0.8) < 0.02, "R is the baked feet (%.2f)" % img.get_pixel(5, 5).r)
	check(img.get_pixel(16, 5).r < 0.02, "the guessed way is gone (%.2f)" % img.get_pixel(16, 5).r)
	var guessed := MaterialLibrary.traffic_image(Vector2(2, 1), ways, rooms, 0.1)
	check(guessed.get_pixel(16, 5).r > 0.5, "without a bake the guess stands (%.2f)" % guessed.get_pixel(16, 5).r)


## A test room's lane (#1789): 300 walks down one way, each his own lane (Footfall.own_line), baked: the
## lane is 0.6 m or more wide at half its peak, heaviest in its middle and fading to nothing at its sides;
## where the room pinches it (a doorway's 0.6 m), it narrows.
func test_a_lane_is_wide_soft_and_pinched_by_the_room() -> void:
	var size := Vector2(12, 6)
	var way := PackedVector2Array([Vector2(1, 3), Vector2(11, 3)])
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for n in 300:
		Footfall.walk("t", "ground", size, Footfall.own_line(way, rng), rng)
	var open := _cross(Footfall.bake_floor(Footfall.grids[Footfall.key("t", "ground")], 100.0, 5.0), 60)
	check(float(open.width) >= 0.6, "the lane's half-peak width %.2f m (0.6 m or more)" % open.width)
	check(float(open.width) <= 1.5, "a lane, not the floor (%.2f m)" % open.width)
	check(float(open.edge) >= 0.2, "its sides fade over %.2f m (10%%-90%% of its peak; not a hard edge)" % open.edge)
	check(float(open.peak_at) < 0.25, "heaviest down its middle (the peak %.2f m off the way)" % open.peak_at)
	check(float(open.far) < 0.02, "nothing 1.5 m off (%.3f)" % open.far)
	# A doorway at x 5.5-6.5: 0.6 m wide.
	var door := func(p: Vector2) -> bool: return p.x < 5.5 or p.x > 6.5 or absf(p.y - 3.0) < 0.3
	for n in 300:
		Footfall.walk("t", "pinched", size, Footfall.own_line(way, rng, door), rng)
	var pinch := _cross(Footfall.bake_floor(Footfall.grids[Footfall.key("t", "pinched")], 100.0, 5.0), 60)
	check(float(pinch.width) < float(open.width) - 0.15, "pinched in the doorway (%.2f m against %.2f m open)" % [pinch.width, open.width])


## A stay is a soft dish, not a dot (#1789): a long stand at one spot, baked, is 0.4 m or more across at half
## its peak and still shows 0.5 m out.
func test_a_stay_spreads_into_a_dish() -> void:
	var size := Vector2(6, 6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for d in 100:
		Footfall.dwell("t", "ground", size, Vector2(3, 3), 120.0, 0.6, rng)
	var img := Footfall.bake_floor(Footfall.grids[Footfall.key("t", "ground")], 100.0, 5.0)
	var c := _cross(img, 30)
	check(float(c.width) >= 0.4, "the dish %.2f m across at half its peak" % c.width)
	check(img.get_pixel(35, 30).r > 0.1, "it still shows 0.5 m out (%.2f)" % img.get_pixel(35, 30).r)


## A baked lane's cross-section down column `i` (the lane runs along x at y 3 m): {width (m at half the
## peak), edge (m from 90% to 10% of the peak, the harder side), peak_at (m off y 3), far (R 1.5 m off)}.
func _cross(img: Image, i: int) -> Dictionary:
	var h := img.get_height()
	var v := PackedFloat32Array()
	for j in h:
		var a := 0.0
		for di in range(-3, 4):
			a += img.get_pixel(clampi(i + di, 0, img.get_width() - 1), j).r
		v.append(a / 7.0)
	var pj := 0
	for j in h:
		if v[j] > v[pj]:
			pj = j
	var pk := v[pj]
	var lo := pj
	while lo > 0 and v[lo] >= pk * 0.5:
		lo -= 1
	var hi := pj
	while hi < h - 1 and v[hi] >= pk * 0.5:
		hi += 1
	var edge := INF
	for dir: int in [-1, 1]:
		var a := pj
		while a > 0 and a < h - 1 and v[a] > pk * 0.9:
			a += dir
		var b := a
		while b > 0 and b < h - 1 and v[b] > pk * 0.1:
			b += dir
		edge = minf(edge, absf(b - a) * Footfall.PX)
	return {"width": (hi - lo - 1) * Footfall.PX, "edge": edge, "peak_at": absf((pj + 0.5) * Footfall.PX - 3.0),
			"far": maxf(v[clampi(pj + 15, 0, h - 1)], v[clampi(pj - 15, 0, h - 1)])}


## Every building in the valley with an interior has its ground floor's bake, over its plan map (the same
## 10 cm cells from its corner).
func test_the_town_has_its_footfall() -> void:
	for spec: String in ["saloon_b", "undertaker", "store", "doctor", "church"]:
		var path := "res://config/buildings/%s.json" % spec
		var feet := Footfall.feet_of(path)
		check(feet != null, "%s's ground floor is baked" % spec)
		if feet == null:
			continue
		var b = load("res://src/structures/spec_building.gd").new()
		b.spec = b.load_spec(path)
		b._lv = {"ground": float(b.spec.levels.ground.top)}
		var tw: Dictionary = b.traffic_ways()
		b.free()
		check(feet.get_width() >= ceili(tw.size.x / Footfall.PX) - 1 and feet.get_height() >= ceili(tw.size.y / Footfall.PX) - 1,
				"%s's bake covers its plan map (%dx%d)" % [spec, feet.get_width(), feet.get_height()])
