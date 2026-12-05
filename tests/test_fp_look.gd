extends TestCase
## The look of the Colt in your hands (#1557): the held gun wears its worn maps (colour, wear in the
## roughness, relief, the bake's own shade where parts meet), the view's fill stays a whisper so the
## scene lights it, and the sleeve's sway is a spring that lags the arm, is capped and comes to rest.

var _amount := 1.0


func before_each() -> void:
	_amount = SleeveSway.amount


func after_each() -> void:
	SleeveSway.amount = _amount


func test_the_held_colt_wears_its_worn_maps() -> void:
	var colt := ColtModel.new()
	colt.held = true
	add_child(colt)
	var seen := 0
	for mi: MeshInstance3D in colt.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s) as StandardMaterial3D
			if m == null or m.albedo_texture == null:
				continue
			if not m.albedo_texture.resource_path.ends_with("colt_saa_held_albedo.jpg"):
				continue
			seen += 1
			check(m.normal_enabled and m.normal_texture != null, "relief on %s" % mi.name)
			check(m.ao_enabled and m.ao_texture != null, "the bake's shade on %s" % mi.name)
			check(m.roughness_texture != null, "wear in the roughness on %s" % mi.name)
	check(seen > 0, "the held Colt is drawn with its held maps")
	colt.queue_free()


func test_the_view_s_own_lights_stay_quiet() -> void:
	check(WeaponViewmodel.FILL_ENERGY <= 0.15, "the fill is a whisper: the scene lights the gun")
	check(WeaponViewmodel.GLINT_ENERGY * WeaponViewmodel.GLINT_SPECULAR <= 0.2, "no glossy rim")


func test_the_sleeve_lags_the_arm_and_settles() -> void:
	var s := SleeveSway.new()
	var dt := 1.0 / 60.0
	var most := 0.0
	var off := Vector3.ZERO
	for i in 30:
		off = s.step(Vector3(2.0, 0.0, 0.0), dt)
		most = maxf(most, off.length())
	check(off.x < -0.004, "the hem trails a moving arm (%.4f)" % off.x)
	check(most <= SleeveSway.limit * 1.5 + 1e-5, "never past its limit (%.4f)" % most)
	for i in 120:
		off = s.step(Vector3.ZERO, dt)
	check(off.length() < 0.0005, "it settles when the arm stops (%.5f)" % off.length())
	SleeveSway.amount = 0.0
	for i in 30:
		off = s.step(Vector3(2.0, 0.0, 0.0), dt)
	check(off.length() < 1e-5, "the dial at 0: a stiff sleeve")
	s.free()


## The three fingers on the grip (Sean, #1557): each has its own bends and a sideways turn that closes
## it against the one above; the lower the finger, the more it turns.
func test_the_grip_s_three_fingers_close_together() -> void:
	var c: Dictionary = HeldHand.holds().get("colt.grip_curl", {})
	for f: String in ["middle", "ring", "little"]:
		check(c.has(f) and (c[f] as Array).size() == 4, "%s: knuckle, middle, last, sideways" % f)
		if c.has(f):
			check(float(c[f][1]) >= 80.0, "%s wraps onto the far panel (%.0f at its middle joint)" % [f, float(c[f][1])])
	if c.size() == 3:
		check(float(c["little"][3]) > float(c["ring"][3]) and float(c["ring"][3]) > float(c["middle"][3]),
				"squeezed together: the lower fingers turned up most")
