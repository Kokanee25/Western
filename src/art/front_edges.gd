class_name FrontEdges
## A building's outside woodwork drawn as joinery (#2305, art's): the casings round its openings and
## its walk's posts were plain boxes, every edge flush and razor straight. Here each is drawn to a
## profile instead (`PropKit.lib_profile_mesh`): a head with a cap standing out over the opening, a
## sill with a sloped top and an eased nose out past the casing, a bead down the casing's inner edge,
## a post's arrises chamfered between stops above its foot and under its beam.
##
## Only how they are drawn: each stays the member it was (the same box for a ball, a fire, a fall),
## and each rides and falls with it. A spec asks with `materials.edges`
## {casings: bool, posts: {prefix, chamfer, foot, head}}; the finishes' pass asks `marks` which members
## and how (nothing is kept on a member: one with a Dictionary in its metas can't rest as a row, #2209).

const HEAD_OUT := 0.03   # the head's cap past the casing's face, m
const HEAD_UP := 0.022
const HEAD_LONGER := 0.04  # its horns: 20 mm past the casing at each end
const SILL_OUT := 0.028
const SILL_DOWN := 0.014
const APRON_H := 0.075   # the apron board under a sill: the casing's legs end behind it
const APRON_T := 0.034
const SILL_LONGER := 0.03
const JAMB_OUT := 0.006
const BEAD := 0.0065


## The building's outside casings and posts to be drawn to a profile: {member: its `draw`, as
## PropKit.lib_profile_mesh takes it}.
static func marks(b: Structure, dials: Dictionary) -> Dictionary:
	var w := float(b.get("width"))
	var d := float(b.get("depth"))
	var pre := String(b.structure_id) + "/"
	var out_of := {}
	# The openings' middles, from their two jambs (a bead is run on the edge toward the opening).
	var mids := {}
	var trims := []
	var posts: Dictionary = dials.get("posts", {})
	for m: StructureMember in b.get_members():
		var id := String(m.member_id).trim_prefix(pre)
		if not posts.is_empty() and id.begins_with(String(posts.get("prefix", "?"))) and m.kind == &"post":
			var c := float(posts.get("chamfer", 0.02))
			out_of[m] = {"shape": "profile", "profile": "chamfered", "along": "y", "up": "z", "across": "x", "args": [c],
					"stops": {"foot": float(posts.get("foot", 1.0)), "head": float(posts.get("head", 0.4)), "ease": c * 2.5, "args": [0.0004]}}
			continue
		if not bool(dials.get("casings", false)) or not id.contains("/trim_") or not m.transform.basis.is_equal_approx(Basis.IDENTITY):
			continue
		var cut := id.rfind("/")
		var part := id.substr(cut + 1)
		if not (part == "head" or part == "stool" or part.begins_with("jamb")):
			continue
		trims.append([m, id.substr(0, cut), part])
		if part.begins_with("jamb"):
			mids[id.substr(0, cut)] = (mids.get(id.substr(0, cut), Vector3.ZERO) as Vector3) + m.position * 0.5
	for t: Array in trims:
		var m: StructureMember = t[0]
		# Out of the wall: the member's thin way on the plan, away from the footprint's middle.
		var thin_x: bool = m.size.x < m.size.z
		var out := Vector3.ZERO
		var run := "z" if thin_x else "x"
		if thin_x:
			out.x = 1.0 if m.position.x > w * 0.5 else -1.0
		else:
			out.z = 1.0 if m.position.z > d * 0.5 else -1.0
		var out_axis := ("" if out.x + out.z > 0.0 else "-") + ("x" if thin_x else "z")
		var draw := {}
		match String(t[2]):
			"head":
				draw = {"shape": "profile", "profile": "head_cap", "along": run, "across": out_axis, "up": "y",
						"grow": out * HEAD_OUT + Vector3.UP * HEAD_UP, "longer": HEAD_LONGER}
			"stool":
				draw = {"shape": "profile", "profile": "sill", "along": run, "across": out_axis, "up": "y",
						"grow": out * SILL_OUT + Vector3.DOWN * (SILL_DOWN + APRON_H), "longer": SILL_LONGER,
						"args": [0.012, APRON_H, APRON_T]}
			_:
				if not mids.has(t[1]):
					continue
				var to: Vector3 = (mids[t[1]] as Vector3) - m.position
				var toward := to.z if thin_x else to.x
				draw = {"shape": "profile", "profile": "beaded", "along": "y", "up": out_axis,
						"across": ("" if toward > 0.0 else "-") + run, "args": [BEAD], "grow": out * JAMB_OUT}
		out_of[m] = draw
	return out_of
