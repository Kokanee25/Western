extends RefCounted
## Street face of the New Occidental. Run after the detail pass, when the
## porch, sash members, glass lettering and street props are all present.
const Trim := preload("res://src/art/occidental_threshold.gd")
const Glass := preload("res://src/art/occidental_glass.gdshader")
const BILLS := {
	"808": ["SATURDAY NIGHT", "DANCE", "FIDDLE & PIANO", "Eight o’clock", "Admission  25¢"],
	"488": ["SERVED HOT", "SUPPER", "BEEF STEW", "Bread & Coffee", "Served till nine"],
	"151": ["UPSTAIRS", "ROOMS", "BY THE NIGHT", "Clean linen", "Enquire at the bar"],
}
var afternoon := "--occidental-afternoon" in OS.get_cmdline_user_args()
var bone := Trim._wood(Color("e3c69c"))
var green := Trim._wood(Color("4b5547"))
var brown := Trim._wood(Color("624736"))
var iron := Trim._metal(Color("50423a"), 0.73)


func dress(saloon: Node3D, street: ValleyStreetDressing) -> void:
	var probe := saloon.get_node_or_null("StreetReflections") as ReflectionProbe
	if not probe or probe.has_meta(&"shopfront"):
		return
	probe.set_meta(&"shopfront", true)
	probe.intensity = 1.24 if afternoon else 1.85
	if afternoon:
		preload("res://src/art/occidental_light.gd").place_fill(saloon)
	var materials := {}
	for member: StructureMember in saloon.get_members():
		var id := String(member.member_id).trim_prefix(String(saloon.structure_id) + "/")
		if id.begins_with("front/trim_"):
			_casing(member, id)
		elif member.kind == &"glass" and (id.begins_with("front/window_") or id.begins_with("side/window_")):
			var pane := member.drawn_node()
			if not pane or not pane.material_override is ShaderMaterial:
				continue
			var original := pane.material_override as ShaderMaterial
			if original.get_shader_parameter(&"frontage") != true:
				continue
			if not materials.has(original):
				var glass := ShaderMaterial.new()
				glass.shader = Glass
				glass.set_shader_parameter(&"clean_glass", afternoon)
				glass.set_shader_parameter(&"half_size", member.size * 0.5)
				materials[original] = glass
			pane.material_override = materials[original]
			var bill := pane.get_node_or_null("WindowBill") as Node3D
			if bill and BILLS.has(id.get_slice("_", 1)):
				_bill(bill, id.get_slice("_", 1))
	_bench_and_barrel(street)


## Each moulding rides the member beneath it, including when it comes
## away from the building. The glass and the collision boxes stay put.
func _casing(m: StructureMember, id: String) -> void:
	var part := id.get_slice("/", 2)
	if part not in ["jamb0", "jamb1", "head", "stool"]:
		return
	var root := Node3D.new()
	root.name = "Casing"
	m.add_child(root)
	root.global_transform = Transform3D(Basis.IDENTITY, m.global_position + Vector3.BACK * m.size.z * 0.5)
	var width := m.size.x
	if part == "head":
		# Boxed lintel, a shadow line and a pitched drip cap.
		Trim._piece(root, Vector3(width + 0.06, 0.117, 0.068), Vector3(0, 0.003, 0.033), bone)
		Trim._piece(root, Vector3(width + 0.086, 0.026, 0.095), Vector3(0, 0.046, 0.047), green)
		Trim._piece(root, Vector3(width + 0.134, 0.038, 0.158), Vector3(0, 0.084, 0.076), bone).rotation.x = 0.09
		Trim._piece(root, Vector3(width, 0.019, 0.088), Vector3(0, -0.058, 0.043), brown)
	elif part == "stool":
		Trim._piece(root, Vector3(width, 0.062, 0.14), Vector3(0, -0.017, 0.052), bone).rotation.x = 0.08
		Trim._piece(root, Vector3(width - 0.16, 0.113, 0.08), Vector3(0, -0.093, -0.009), green)
		Trim._piece(root, Vector3(width - 0.10, 0.023, 0.103), Vector3(0, -0.136, 0.002), bone)
	else:
		var hand := 1.0 if part == "jamb0" else -1.0
		var h := m.size.y
		Trim._piece(root, Vector3(0.103, h, 0.048), Vector3(0, 0, 0.023), bone)
		Trim._piece(root, Vector3(0.026, h, 0.073), Vector3(hand * 0.046, 0, 0.035), green)
		Trim._piece(root, Vector3(0.013, h, 0.06), Vector3(-hand * 0.038, 0, 0.029), brown)
		for y: float in [-0.41, 0.0, 0.41]:
			Trim._piece(root, Vector3(0.009, 0.009, 0.004), Vector3(0.012 * hand, h * y, 0.049), iron)
	Trim._join(root)
	if id == "front/trim_808_154/jamb0":
		_board(root)


## A framed slate between the first two windows. The menu takes its
## lettering from the same type stock as the sign above the porch.
func _board(jamb: Node3D) -> void:
	var board := Node3D.new()
	board.name = "BillOfFare"
	jamb.add_child(board)
	board.position = Vector3(0.477, -0.25, 0.01)
	var slate := Trim._metal(Color("242f2a"), 0.0)
	slate.roughness = 0.93
	Trim._piece(board, Vector3(0.624, 0.847, 0.042), Vector3.ZERO, slate)
	for side: float in [-1.0, 1.0]:
		Trim._piece(board, Vector3(0.046, 0.91, 0.075), Vector3(0.33 * side, 0, 0), brown)
		Trim._piece(board, Vector3(0.62, 0.044, 0.075), Vector3(0, 0.432 * side, 0), brown)
		Trim._piece(board, Vector3(0.52, 0.005, 0.003), Vector3(0, 0.247 * side, 0.022), bone)
	Trim._piece(board, Vector3(0.68, 0.028, 0.102), Vector3(0, -0.45, 0.023), bone)
	Trim._piece(board, Vector3(0.084, 0.012, 0.012), Vector3(-0.14, -0.43, 0.057), Trim._metal(Color("eee0c9"), 0.0))
	Trim._join(board)
	var chalk := Color("f1ddad")
	Trim._text(board, "BILL OF FARE", Vector3(0, 0.331, 0.025), 0.53, chalk)
	var menu := [["Stew", "25¢"], ["Beans", "10¢"], ["Pie", "10¢"], ["Coffee", "5¢"]]
	# One chalk size, with dishes flush left and prices flush right.
	var scale := 0.291 / Trim.TYPE.get_string_size("Coffee", HORIZONTAL_ALIGNMENT_LEFT, -1, 128).x
	for i in menu.size():
		var line: Array = menu[i]
		var y := 0.16 - i * 0.106
		for col in 2:
			var width := scale * Trim.TYPE.get_string_size(line[col], HORIZONTAL_ALIGNMENT_LEFT, -1, 128).x
			var x := (0.24 - width * 0.5) * (-1.0 if col == 0 else 1.0)
			Trim._text(board, line[col], Vector3(x, y, 0.025), width, chalk)
	Trim._text(board, "HOT BISCUITS", Vector3(0, -0.33, 0.025), 0.432, chalk)


## Keep the existing bill's tilt and anchor to the individual pane.
func _bill(board: Node3D, key: String) -> void:
	for child in board.get_children():
		child.free()
	var words: Array = BILLS[key]
	var cream := Trim._metal(Color("efdaac" if key != "488" else "e6bc86"), 0.0)
	if afternoon:
		cream.albedo_color = Color("fff6da" if key != "488" else "ffddac")
	cream.roughness = 0.98
	var ink := Trim._metal(Color("5b301f"), 0.0)
	Trim._piece(board, Vector3(0.488, 0.65, 0.002), Vector3.ZERO, cream)
	for sign_side: float in [-1.0, 1.0]:
		Trim._piece(board, Vector3(0.45, 0.005, 0.001), Vector3(0, sign_side * 0.302, 0.002), ink)
		Trim._piece(board, Vector3(0.005, 0.605, 0.001), Vector3(sign_side * 0.223, 0, 0.002), ink)
		Trim._piece(board, Vector3(0.355, 0.003, 0.001), Vector3(0, sign_side * 0.056 + 0.088, 0.002), ink)
		Trim._piece(board, Vector3(0.015, 0.015, 0.004), Vector3(sign_side * 0.183, 0.286, 0.003), iron)
	Trim._join(board)
	for i in words.size():
		var colour := Color("8c2314") if i == 1 else Color("382516")
		Trim._text(board, words[i], Vector3(0, [0.212, 0.089, -0.037, -0.14, -0.224][i], 0.004),
				[0.318, 0.39, 0.343, 0.32, 0.30][i], colour)


## Loose props use the same footing checks, breakage and pickup as inside.
## Put them on the actual top surfaces, never in the path up the steps.
static func _bench_and_barrel(street: ValleyStreetDressing) -> void:
	for item in street.made:
		if item.at.x < 5.0 or item.at.x > 20.5 or item.at.z > -6.0:
			continue
		var support := item.node as KitProp
		if not support:
			continue
		if item.what == &"plank_bench":
			_align_seat(support)
			_on_top(street, support, "top", &"handsaw", -0.17, 0, 0.0)
			_on_top(street, support, "top", &"ginger_beer_bottle", 0.49, 0.01, -0.26)
		elif item.what == &"whiskey_barrel_brandauer":
			_on_top(street, support, "head_top1", &"beer_bottle", 0.0, -0.08, 0.35)
			_on_top(street, support, "head_top0", &"tin_cup", 0.0, 0.04, -0.45)


## The kit defines its seat boxes relative to the top, but the box
## builder treats them as relative to the whole bench. Align this one
## drawing with the underside of its collider, preserving the worn patch.
static func _align_seat(bench: KitProp) -> void:
	var top := bench.get_member("%s/top" % bench.structure_id)
	if not top:
		return
	var seat := top.drawn_node()
	var bottom := (seat.transform * seat.get_aabb()).position.y
	var lift := -0.5 * top.size.y - bottom
	if not is_zero_approx(lift):
		bench.unbatch(top)
		top.drawn_node().position.y += lift


static func _on_top(street: ValleyStreetDressing, support: KitProp, part: String, kit: StringName,
		x: float, z: float, yaw: float) -> void:
	var top := support.get_member("%s/%s" % [support.structure_id, part])
	if not top:
		return
	var prop := PropKit.make(kit)
	var xf := top.global_transform * Transform3D(Basis(Vector3.UP, yaw), Vector3(x, top.size.y * 0.5, z))
	prop.transform = street.global_transform.affine_inverse() * xf
	prop.add_to_group(&"occidental_counter")
	street.add_child(prop)
