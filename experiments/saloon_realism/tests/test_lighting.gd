extends SceneTree
## Exercise the real rig against disposable Godot lights, without importing the game.
const Rig := preload("res://experiments/saloon_realism/lighting/rig.gd")


class Fixture extends Node3D:
	var _light := OmniLight3D.new()


func _initialize() -> void:
	_test.call_deferred()


func _test() -> void:
	var house := Node3D.new()
	root.add_child(house)
	for i in 17:
		var f := Fixture.new()
		house.add_child(f)
		f.add_child(f._light)
		f.add_to_group(&"oil_lamps")
		f._light.omni_attenuation = 2.0
		f._light.omni_range = 3.0
		if i < 8:
			f.set_meta(&"dress_id", "foot_%d" % i)
		elif i < 10:
			f.set_meta(&"on_bar", true)
			f.position.z = 9.65 if i == 8 else 5.25
		elif i == 10:
			f.set_meta(&"dress_id", "hanging_lamp_5")
		else:
			f.position = Vector3(9.39, 5.635, 9.14)
	var ambient := ReflectionProbe.new()
	ambient.name = "InteriorAmbient"
	ambient.ambient_color_energy = 0.3
	house.add_child(ambient)
	var bounce := SpotLight3D.new()
	var window := SpotLight3D.new()
	house.add_child(bounce)
	house.add_child(window)
	var rig := Rig.new()
	rig.collect(house, {"zones": [{"probe": ambient, "night": 0.04}], "day_spots": [bounce],
			"openings": [{"kind": &"window", "spot": window}]})
	var before := rig.inventory()
	assert(before.foot.size() == 8 and before.wheel.size() == 6 and before.near.size() == 1)
	var checks := 0
	paused = true
	for h: float in [12.0, 16.0, 17.6, 21.5]:
		for label: String in Rig.cases(h):
			var count := rig.apply(label, h)
			await process_frame
			assert(rig.held())
			assert((count == 0) == (label in ["base", "reset"]))
			if label == "reach":
				assert(count == 8 and is_equal_approx(rig.groups.foot[0].omni_range, 1.29))
			if label == "shade":
				assert(count == 1 and rig.groups.overhead[0].shadow_enabled)
			if h == 21.5:
				assert(rig.inventory().bounce == before.bounce and rig.inventory().windows == before.windows)
			if h < 17.0:
				assert(rig.inventory().foot == before.foot and rig.inventory().bar == before.bar)
			rig.restore()
			assert(before == rig.inventory())
			checks += 1
	paused = false
	print("LIGHTING PASS ", checks, " reversible states")
	quit()
